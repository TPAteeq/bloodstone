// PDFs that stay open while they are looked at. It runs only in the shut-in process of reading_mac.m, which keeps the files; the app
// has no more than the pages on show.
//
// 'o' opens: 4 bytes with a number for the file, and the file. The answer 'o' is JSON: `sizes` has for each page its width and height as it is
//     shown, the corner of its visible box, and how it is turned; `marks` is the outline, each with its depth, page and height on it.
// 'r' draws: the file, the page, how many points of the screen 1000 points of the page get, and x, y, width and height of the wanted part. The answer 's' is a picture as in reading_mac.m.
// 'w' tells the words of a page: the file and the page. The answer 'w': how many letters, how many bytes of text; for each letter the byte where it begins and
//     its x, y, width and height as 4 bytes each; the text; and JSON with the links of the page.
// 't' tells only the text of pages: the file, the first page and how many. The answer 't' is JSON, one text for each page, the same as 'w' has.
// 'c' closes a file. Everything is measured from the top left corner of the page as it is shown.
#import <PDFKit/PDFKit.h>
#include <dlfcn.h>
#include "reading.h"

enum { MOST_OPEN = 8, MOST_SIDE = 6000, MOST_LETTERS = 60000, MOST_MARKS = 5000, MOST_DEEP = 12, MOST_LINKS = 2000, MOST_AT_ONCE = 50 };

static NSMutableDictionary<NSNumber *, PDFDocument *> *open_ones;

bool bloodstone_is_about_pages(uint8_t kind) { return kind == 'o' || kind == 'r' || kind == 'w' || kind == 't' || kind == 'c'; }

// A place without a height has a number that is far too large.
static bool is_set(double y) { return isfinite(y) && fabs(y) < 1e7; }
static double sane(double x) { return isfinite(x) ? MAX(-1e6, MIN(1e6, x)) : 0; }

// The visible box of a page and its quarter turns.
static CGRect box_of(PDFPage *page, int *turns) {
    CGRect b = CGRectStandardize([page boundsForBox:kPDFDisplayBoxCropBox]);
    if (!(b.size.width >= 1 && b.size.height >= 1 && b.size.width <= 20000 && b.size.height <= 20000)) b = CGRectMake(0, 0, 612, 792);
    *turns = (int)((((page.rotation / 90) % 4) + 4) % 4);
    return b;
}

static CGSize shown_size(PDFPage *page) {
    int turns;
    CGRect b = box_of(page, &turns);
    return turns % 2 ? CGSizeMake(b.size.height, b.size.width) : b.size;
}

// From the page's own points to those of the page as it is shown, with y going down.
static CGAffineTransform to_shown(PDFPage *page) {
    int turns;
    CGRect b = box_of(page, &turns);
    double w = b.size.width, h = b.size.height, x = b.origin.x, y = b.origin.y;
    switch (turns) {
        case 1: return CGAffineTransformMake(0, 1, 1, 0, -y, -x);
        case 2: return CGAffineTransformMake(-1, 0, 0, 1, x + w, -y);
        case 3: return CGAffineTransformMake(0, -1, -1, 0, y + h, x + w);
        default: return CGAffineTransformMake(1, 0, 0, -1, -x, y + h);
    }
}

static NSData *json(id what) {
    return [NSJSONSerialization isValidJSONObject:what] ? [NSJSONSerialization dataWithJSONObject:what options:0 error:NULL] : nil;
}

static NSString *short_text(NSString *s) {
    if (s.length <= 300) return s ?: @"";
    return [s substringToIndex:[s rangeOfComposedCharacterSequenceAtIndex:300].location];
}

static void add_marks(PDFDocument *doc, PDFOutline *from, int deep, NSMutableArray *out) {
    if (deep > MOST_DEEP) return;
    NSUInteger all = from.numberOfChildren;
    for (NSUInteger i = 0; i < all && out.count < MOST_MARKS; i++) @autoreleasepool {
        PDFOutline *one = [from childAtIndex:i];
        PDFDestination *to = one.destination;
        if (to == nil && [one.action isKindOfClass:NSClassFromString(@"PDFActionGoTo")]) to = ((PDFActionGoTo *)one.action).destination;
        NSUInteger page = to.page == nil ? NSNotFound : [doc indexForPage:to.page];
        double y = 0;
        if (page != NSNotFound && is_set(to.point.y)) y = CGPointApplyAffineTransform(CGPointMake(0, to.point.y), to_shown(to.page)).y;
        if (one.label.length > 0) [out addObject:@{ @"title": short_text(one.label), @"depth": @(deep), @"page": @(page == NSNotFound ? 0 : page), @"y": @(sane(y)) }];
        add_marks(doc, one, deep + 1, out);
    }
}

static NSData *open_file(NSNumber *name, NSData *file) {
    PDFDocument *doc = [[NSClassFromString(@"PDFDocument") alloc] initWithData:file];
    if (doc == nil) return nil;
    if (doc.isLocked) return json(@{ @"locked": @YES });
    if (open_ones == nil) open_ones = [NSMutableDictionary dictionary];
    if (open_ones.count >= MOST_OPEN && open_ones[name] == nil) return nil;
    NSMutableArray *sizes = [NSMutableArray array], *marks = [NSMutableArray array];
    for (NSUInteger i = 0; i < doc.pageCount; i++) @autoreleasepool {
        PDFPage *page = [doc pageAtIndex:i];
        int turns;
        CGRect b = box_of(page, &turns);
        CGSize s = shown_size(page);
        for (NSNumber *n in @[@(s.width), @(s.height), @(sane(b.origin.x)), @(sane(b.origin.y)), @(turns)]) [sizes addObject:n];
    }
    if (sizes.count == 0) return nil;
    if (doc.outlineRoot != nil) add_marks(doc, doc.outlineRoot, 0, marks);
    open_ones[name] = doc;
    return json(@{ @"sizes": sizes, @"marks": marks });
}

static NSData *draw_part(PDFPage *page, const uint8_t *at) {
    double scale = bloodstone_number_at(at) / 1000.0;
    uint32_t x = bloodstone_number_at(at + 4), y = bloodstone_number_at(at + 8), w = bloodstone_number_at(at + 12), h = bloodstone_number_at(at + 16);
    if (scale <= 0 || scale > 40 || w < 1 || h < 1 || w > MOST_SIDE || h > MOST_SIDE || (size_t)w * h > 24 * 1000 * 1000) return nil;
    NSMutableData *out = [NSMutableData dataWithLength:16 + (size_t)w * h * 4];
    uint8_t *to = out.mutableBytes;
    CGColorSpaceRef space = CGColorSpaceCreateWithName(kCGColorSpaceSRGB);
    CGContextRef into = to == NULL ? NULL : CGBitmapContextCreate(to + 16, w, h, 8, (size_t)w * 4, space, kCGImageAlphaNoneSkipLast | kCGBitmapByteOrder32Big);
    CGColorSpaceRelease(space);
    if (into == NULL) return nil;
    CGContextSetRGBFillColor(into, 1, 1, 1, 1);
    CGContextFillRect(into, CGRectMake(0, 0, w, h));
    CGContextSetInterpolationQuality(into, kCGInterpolationHigh);
    // The context begins at the lower left corner, and so does what PDFKit draws.
    CGSize all = shown_size(page);
    CGContextTranslateCTM(into, -(double)x, (double)h + y - all.height * scale);
    CGContextScaleCTM(into, scale, scale);
    [page drawWithBox:kPDFDisplayBoxCropBox toContext:into];
    CGContextRelease(into);
    // The byte for alpha is left as it was.
    for (uint8_t *p = to + 16, *end = p + (size_t)w * h * 4; p < end; p += 4) p[3] = 255;
    bloodstone_number(to, w); bloodstone_number(to + 4, h); bloodstone_number(to + 8, w); bloodstone_number(to + 12, h);
    return out;
}

static void put_float(uint8_t *at, double x) {
    float f = (float)sane(x);
    uint32_t bits;
    memcpy(&bits, &f, 4);
    bloodstone_number(at, bits);
}

static NSArray *links_of(PDFDocument *doc, PDFPage *page, CGAffineTransform turn) {
    NSMutableArray *out = [NSMutableArray array];
    for (PDFAnnotation *a in page.annotations) {
        if (out.count >= MOST_LINKS) break;
        if (![a.type isEqualToString:@"Link"]) continue;
        CGRect r = CGRectApplyAffineTransform(a.bounds, turn);
        NSMutableDictionary *one = [@{ @"x": @(sane(r.origin.x)), @"y": @(sane(r.origin.y)), @"w": @(sane(r.size.width)), @"h": @(sane(r.size.height)) } mutableCopy];
        PDFDestination *to = a.destination;
        if (to == nil && [a.action isKindOfClass:NSClassFromString(@"PDFActionGoTo")]) to = ((PDFActionGoTo *)a.action).destination;
        if (a.URL != nil) one[@"url"] = a.URL.absoluteString ?: @"";
        else if (to.page != nil) {
            NSUInteger n = [doc indexForPage:to.page];
            if (n == NSNotFound) continue;
            one[@"page"] = @(n + 1);
            if (is_set(to.point.y)) one[@"down"] = @(sane(CGPointApplyAffineTransform(CGPointMake(0, to.point.y), to_shown(to.page)).y));
        } else continue;
        [out addObject:one];
    }
    return out;
}

// The letters of a page. With `boxes`, also where each of them stands.
static NSString *letters_of(PDFPage *page, NSMutableData *boxes, uint32_t *count) {
    NSString *text = page.string ?: @"";
    CGAffineTransform turn = to_shown(page);
    NSUInteger n = MIN(text.length, page.numberOfCharacters);
    NSMutableString *kept = [NSMutableString string];
    size_t bytes = 0;
    *count = 0;
    if (boxes == nil && n == text.length && n <= MOST_LETTERS && [text canBeConvertedToEncoding:NSUTF8StringEncoding]) return text;
    for (NSUInteger i = 0; i < n && *count < MOST_LETTERS;) @autoreleasepool {
        NSRange one = [text rangeOfComposedCharacterSequenceAtIndex:i];
        if (one.location != i) { i = NSMaxRange(one); continue; }
        i = NSMaxRange(one);
        NSString *letter = [text substringWithRange:one];
        // Half a letter, as damaged files have, has no bytes of its own.
        NSUInteger size = [letter dataUsingEncoding:NSUTF8StringEncoding].length;
        if (size == 0) continue;
        if (boxes != nil) {
            // `characterBoundsAtIndex:` does not count the ends of lines, so its places are those of later letters.
            CGRect r = [letter isEqualToString:@"\n"] || [letter isEqualToString:@"\r"] || [letter isEqualToString:@"\r\n"] ? CGRectZero : [[page selectionForRange:one] boundsForPage:page];
            r = CGRectIsNull(r) || r.size.width <= 0 ? CGRectZero : CGRectApplyAffineTransform(r, turn);
            uint8_t item[20];
            bloodstone_number(item, bytes);
            put_float(item + 4, r.origin.x); put_float(item + 8, r.origin.y); put_float(item + 12, r.size.width); put_float(item + 16, r.size.height);
            [boxes appendBytes:item length:20];
        }
        [kept appendString:letter];
        bytes += size;
        *count += 1;
    }
    return kept;
}

static NSData *words_of(PDFDocument *doc, PDFPage *page) {
    NSMutableData *boxes = [NSMutableData data];
    uint32_t count;
    NSData *said = [letters_of(page, boxes, &count) dataUsingEncoding:NSUTF8StringEncoding];
    uint8_t head[8];
    bloodstone_number(head, count); bloodstone_number(head + 4, said.length);
    NSMutableData *out = [NSMutableData dataWithBytes:head length:8];
    [out appendData:boxes];
    [out appendData:said];
    [out appendData:json(links_of(doc, page, to_shown(page))) ?: [NSData data]];
    return out;
}

static NSData *texts_of(PDFDocument *doc, uint32_t from, uint32_t many) {
    NSMutableArray *out = [NSMutableArray array];
    uint32_t count;
    for (NSUInteger i = from; i < doc.pageCount && out.count < MIN(many, MOST_AT_ONCE); i++) @autoreleasepool { [out addObject:letters_of([doc pageAtIndex:i], nil, &count)]; }
    return json(out);
}

NSData *bloodstone_answer_pages(uint8_t kind, NSData *asked, uint8_t *sign) {
    const uint8_t *at = asked.bytes;
    *sign = 'n';
    if (asked.length < 4) return nil;
    if (dlopen("/System/Library/Frameworks/PDFKit.framework/PDFKit", RTLD_LAZY) == NULL) return nil;
    NSNumber *name = @(bloodstone_number_at(at));
    NSData *out = nil;
    if (kind == 'o') {
        out = open_file(name, [asked subdataWithRange:NSMakeRange(4, asked.length - 4)]);
        if (out != nil) *sign = 'o';
        return out;
    }
    if (kind == 'c') {
        [open_ones removeObjectForKey:name];
        *sign = 'c';
        return [NSData data];
    }
    PDFDocument *doc = open_ones[name];
    if (doc == nil || asked.length < 8) return nil;
    if (kind == 't') {
        if (asked.length == 12) out = texts_of(doc, bloodstone_number_at(at + 4), bloodstone_number_at(at + 8));
        if (out != nil) *sign = 't';
        return out;
    }
    PDFPage *page = bloodstone_number_at(at + 4) < doc.pageCount ? [doc pageAtIndex:bloodstone_number_at(at + 4)] : nil;
    if (page == nil) return nil;
    if (kind == 'r' && asked.length == 28) { out = draw_part(page, at + 8); if (out != nil) *sign = 's'; }
    if (kind == 'w') { out = words_of(doc, page); if (out != nil) *sign = 'w'; }
    return out;
}
