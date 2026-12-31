// Makes a PDF of a web page that this program wrote, with WebKit, in a second process of this program (`--make-pdf`). WebKit is loaded only there.
// The page may run nothing and load nothing: its own first lines forbid it, scripts are off, and every other address is refused.
//
// In: 4 bytes with the length of the wishes, the wishes as JSON, and the page until the end.
// Wishes: wide, high, margin (points), numbers, title, heads (for each heading its level and words).
// The page ends with a list of links to its headings on paper of its own, which begins with a link to `about:heads`. Where they lead gives the
// outline, and then that paper is left out.
// Out: the PDF. The end of this program is 0 when it is whole, and 3 when this system has no WebKit.
#import <AppKit/AppKit.h>
#import <CoreText/CoreText.h>
#import <PDFKit/PDFKit.h>
#import <WebKit/WebKit.h>
#include <dlfcn.h>
#include <unistd.h>

enum { MOST_PAGE = 256 * 1024 * 1024, MOST_WAIT = 90 };

static NSData *all_input(void) {
    NSMutableData *in = [NSMutableData data];
    uint8_t part[65536];
    ssize_t n;
    while ((n = read(0, part, sizeof part)) > 0) {
        [in appendBytes:part length:(NSUInteger)n];
        if (in.length > MOST_PAGE) return nil;
    }
    return in;
}

static void give_all(NSData *out) {
    const uint8_t *at = out.bytes;
    for (size_t left = out.length; left > 0;) {
        ssize_t put = write(1, at, left);
        if (put <= 0) exit(1);
        at += put;
        left -= (size_t)put;
    }
}

static double number_in(NSDictionary *d, NSString *key, double low, double high) {
    id n = d[key];
    return MIN(MAX([n isKindOfClass:NSNumber.class] ? [n doubleValue] : low, low), high);
}

// The name of a place that links lead to. Its height is behind the line.
static NSString *place_name(PDFDestination *to) { return [NSString stringWithFormat:@"p%lu-%.0f", (unsigned long)[to.page.document indexForPage:to.page], to.point.y]; }

// Puts the headings into `into` from number `*at` on: each is inside the last one before it with a smaller level.
static void add_heads(PDFDocument *doc, PDFOutline *into, NSArray *heads, NSArray<PDFDestination *> *places, NSUInteger *at, int above) {
    while (*at < heads.count) {
        int level = [heads[*at][@"level"] intValue];
        if (level <= above) break;
        PDFDestination *to = places[*at];
        PDFOutline *one = [NSClassFromString(@"PDFOutline") new];
        one.label = heads[*at][@"words"];
        PDFPage *page = [doc pageAtIndex:[to.page.document indexForPage:to.page]];
        one.destination = [[NSClassFromString(@"PDFDestination") alloc] initWithPage:page atPoint:NSMakePoint(0, to.point.y)];
        one.isOpen = above == 0;
        [into insertChild:one atIndex:into.numberOfChildren];
        *at += 1;
        add_heads(doc, one, heads, places, at, level);
    }
}

static void draw_number(CGContextRef c, NSUInteger n, NSUInteger of, double wide, double margin) {
    NSString *words = [NSString stringWithFormat:@"%lu / %lu", (unsigned long)n, (unsigned long)of];
    NSDictionary *look = @{ NSFontAttributeName: [NSFont systemFontOfSize:9], NSForegroundColorAttributeName: [NSColor colorWithSRGBRed:0.4 green:0.4 blue:0.4 alpha:1] };
    CTLineRef line = CTLineCreateWithAttributedString((__bridge CFAttributedStringRef)[[NSAttributedString alloc] initWithString:words attributes:look]);
    CGContextSetTextMatrix(c, CGAffineTransformIdentity);
    CGContextSetTextPosition(c, (wide - CTLineGetTypographicBounds(line, NULL, NULL, NULL)) / 2, MAX(margin / 2 - 3, 12));
    CTLineDraw(line, c);
    CFRelease(line);
}

// The printed pages once more, with their links, an outline and numbers, without the list at the end.
static NSData *finished(NSData *printed, NSDictionary *wish) {
    PDFDocument *doc = [[NSClassFromString(@"PDFDocument") alloc] initWithData:printed];
    NSUInteger count = doc.pageCount, end = count;
    NSMutableArray<PDFDestination *> *places = [NSMutableArray array];
    for (NSUInteger i = 0; i < count && end == count; i++) {
        for (PDFAnnotation *a in [doc pageAtIndex:i].annotations) if ([a.URL.absoluteString isEqualToString:@"about:heads"]) end = i;
    }
    for (NSUInteger i = end; i < count; i++) {
        NSMutableArray<PDFAnnotation *> *here = [NSMutableArray array];
        for (PDFAnnotation *a in [doc pageAtIndex:i].annotations) if (a.destination.page != nil && [doc indexForPage:a.destination.page] < end) [here addObject:a];
        [here sortUsingComparator:^NSComparisonResult(PDFAnnotation *a, PDFAnnotation *b) { return a.bounds.origin.y > b.bounds.origin.y ? NSOrderedAscending : a.bounds.origin.y < b.bounds.origin.y ? NSOrderedDescending : NSOrderedSame; }];
        for (PDFAnnotation *a in here) [places addObject:a.destination];
    }
    if (end == 0) return nil;
    NSMutableArray *heads = [NSMutableArray array];
    for (id h in [wish[@"heads"] isKindOfClass:NSArray.class] ? wish[@"heads"] : @[]) if ([h isKindOfClass:NSDictionary.class] && [h[@"words"] isKindOfClass:NSString.class] && [h[@"level"] isKindOfClass:NSNumber.class]) [heads addObject:h];
    NSMutableDictionary *facts = [@{ (id)kCGPDFContextCreator: @"Bloodstone" } mutableCopy];
    if ([wish[@"title"] isKindOfClass:NSString.class]) facts[(id)kCGPDFContextTitle] = wish[@"title"];
    NSMutableData *out = [NSMutableData data];
    CGDataConsumerRef into = CGDataConsumerCreateWithCFData((__bridge CFMutableDataRef)out);
    CGContextRef c = CGPDFContextCreate(into, NULL, (__bridge CFDictionaryRef)facts);
    CGDataConsumerRelease(into);
    if (c == NULL) return nil;
    // Where links lead, by page.
    NSMutableDictionary<NSNumber *, NSMutableSet<NSString *> *> *aims = [NSMutableDictionary dictionary];
    NSMutableArray<PDFDestination *> *all = [NSMutableArray array];
    for (NSUInteger i = 0; i < end; i++) for (PDFAnnotation *a in [doc pageAtIndex:i].annotations) if (a.destination.page != nil) [all addObject:a.destination];
    for (PDFDestination *to in all) {
        NSNumber *page = @([doc indexForPage:to.page]);
        if (aims[page] == nil) aims[page] = [NSMutableSet set];
        [aims[page] addObject:place_name(to)];
    }
    for (NSUInteger i = 0; i < end; i++) @autoreleasepool {
        PDFPage *page = [doc pageAtIndex:i];
        CGRect box = [page boundsForBox:kPDFDisplayBoxMediaBox];
        CGContextBeginPage(c, &box);
        CGContextSaveGState(c);
        CGContextDrawPDFPage(c, page.pageRef);
        CGContextRestoreGState(c);
        if ([wish[@"numbers"] isEqual:@YES]) draw_number(c, i + 1, end, box.size.width, number_in(wish, @"margin", 0, 200));
        for (NSString *name in aims[@(i)]) CGPDFContextAddDestinationAtPoint(c, (__bridge CFStringRef)name, CGPointMake(0, [[name componentsSeparatedByString:@"-"][1] doubleValue]));
        for (PDFAnnotation *a in page.annotations) {
            if (a.destination.page != nil) CGPDFContextSetDestinationForRect(c, (__bridge CFStringRef)place_name(a.destination), a.bounds);
            else if (a.URL != nil) CGPDFContextSetURLForRect(c, (__bridge CFURLRef)a.URL, a.bounds);
        }
        CGContextEndPage(c);
    }
    CGPDFContextClose(c);
    CGContextRelease(c);
    if (heads.count == 0 || heads.count != places.count) return out;
    PDFDocument *whole = [[NSClassFromString(@"PDFDocument") alloc] initWithData:out];
    whole.outlineRoot = [NSClassFromString(@"PDFOutline") new];
    NSUInteger at = 0;
    add_heads(whole, whole.outlineRoot, heads, places, &at, 0);
    return whole.dataRepresentation ?: out;
}

@interface BloodstonePaper : NSObject <WKNavigationDelegate>
@property NSDictionary *wish;
@property NSString *file;
@property (strong) NSWindow *window;
@property bool begun;
@end

@implementation BloodstonePaper
- (void)webView:(WKWebView *)view decidePolicyForNavigationAction:(WKNavigationAction *)action decisionHandler:(void (^)(WKNavigationActionPolicy))answer {
    (void)view; (void)action;
    answer(self.begun ? WKNavigationActionPolicyCancel : WKNavigationActionPolicyAllow);
    self.begun = true;
}
- (void)webView:(WKWebView *)view didFinishNavigation:(WKNavigation *)navigation {
    (void)navigation;
    double wide = number_in(self.wish, @"wide", 200, 3000), high = number_in(self.wish, @"high", 200, 3000), margin = number_in(self.wish, @"margin", 0, 200);
    NSPrintInfo *info = [[NSPrintInfo alloc] initWithDictionary:@{ NSPrintJobDisposition: NSPrintSaveJob, NSPrintJobSavingURL: [NSURL fileURLWithPath:self.file] }];
    info.paperSize = NSMakeSize(wide, high);
    info.topMargin = info.bottomMargin = info.leftMargin = info.rightMargin = margin;
    info.horizontalPagination = NSPrintingPaginationModeFit;
    info.verticalPagination = NSPrintingPaginationModeAutomatic;
    info.horizontallyCentered = info.verticallyCentered = NO;
    NSPrintOperation *work = [view printOperationWithPrintInfo:info];
    work.showsPrintPanel = work.showsProgressPanel = NO;
    work.canSpawnSeparateThread = YES;
    work.view.frame = NSMakeRect(0, 0, wide, high);
    [work runOperationModalForWindow:self.window delegate:self didRunSelector:@selector(printed:well:about:) contextInfo:NULL];
}
- (void)printed:(NSPrintOperation *)work well:(BOOL)well about:(void *)about {
    (void)work; (void)about;
    NSData *made = well ? [NSData dataWithContentsOfFile:self.file] : nil;
    unlink(self.file.fileSystemRepresentation);
    NSData *out = nil;
    @try { out = made == nil ? nil : finished(made, self.wish); } @catch (NSException *e) { (void)e; }
    if (out.length == 0) exit(1);
    give_all(out);
    exit(0);
}
- (void)webView:(WKWebView *)view didFailNavigation:(WKNavigation *)navigation withError:(NSError *)error { (void)view; (void)navigation; (void)error; exit(1); }
- (void)webView:(WKWebView *)view didFailProvisionalNavigation:(WKNavigation *)navigation withError:(NSError *)error { (void)view; (void)navigation; (void)error; exit(1); }
- (void)webViewWebContentProcessDidTerminate:(WKWebView *)view { (void)view; exit(1); }
@end

int64_t bloodstone_make_pdf(void) {
    @autoreleasepool {
        NSData *in = all_input();
        const uint8_t *b = in.bytes;
        if (in.length < 4) return 2;
        NSUInteger n = b[0] | b[1] << 8 | b[2] << 16 | (NSUInteger)b[3] << 24;
        if (n > in.length - 4) return 2;
        NSDictionary *wish = [NSJSONSerialization JSONObjectWithData:[in subdataWithRange:NSMakeRange(4, n)] options:0 error:nil];
        NSString *page = [[NSString alloc] initWithData:[in subdataWithRange:NSMakeRange(4 + n, in.length - 4 - n)] encoding:NSUTF8StringEncoding];
        if (![wish isKindOfClass:NSDictionary.class] || page == nil) return 2;
        if (dlopen("/System/Library/Frameworks/WebKit.framework/WebKit", RTLD_LAZY) == NULL || dlopen("/System/Library/Frameworks/PDFKit.framework/PDFKit", RTLD_LAZY) == NULL) return 3;
        [NSApplication sharedApplication];
        [NSApp setActivationPolicy:NSApplicationActivationPolicyProhibited];
        static BloodstonePaper *paper;
        paper = [BloodstonePaper new];
        paper.wish = wish;
        paper.file = [NSTemporaryDirectory() stringByAppendingPathComponent:[NSString stringWithFormat:@"bloodstone-%@.pdf", NSUUID.UUID.UUIDString]];
        WKWebViewConfiguration *how = [NSClassFromString(@"WKWebViewConfiguration") new];
        how.websiteDataStore = [NSClassFromString(@"WKWebsiteDataStore") nonPersistentDataStore];
        how.defaultWebpagePreferences.allowsContentJavaScript = NO;
        how.preferences.shouldPrintBackgrounds = YES;
        NSRect room = NSMakeRect(0, 0, number_in(wish, @"wide", 200, 3000), number_in(wish, @"high", 200, 3000));
        WKWebView *view = [[NSClassFromString(@"WKWebView") alloc] initWithFrame:room configuration:how];
        view.navigationDelegate = paper;
        // It is never put on the screen; printing asks for one.
        paper.window = [[NSWindow alloc] initWithContentRect:room styleMask:NSWindowStyleMaskBorderless backing:NSBackingStoreBuffered defer:YES];
        paper.window.contentView = view;
        [view loadHTMLString:page baseURL:nil];
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)MOST_WAIT * NSEC_PER_SEC), dispatch_get_main_queue(), ^{ unlink(paper.file.fileSystemRepresentation); exit(1); });
        [NSApp run];
    }
    return 1;
}

static bool printing;

// Shows the Mac's own window for printing. It hangs on this window, which goes on being drawn.
@interface BloodstonePrinting : NSObject
@end
@implementation BloodstonePrinting
- (void)printed:(NSPrintOperation *)work well:(BOOL)well about:(void *)about { (void)work; (void)well; (void)about; printing = false; }
@end

int64_t bloodstone_print_pdf(const uint8_t *bytes, uint64_t n) {
    @autoreleasepool {
        if (printing) return 2;
        if (dlopen("/System/Library/Frameworks/PDFKit.framework/PDFKit", RTLD_LAZY) == NULL) return 1;
        PDFDocument *doc = [[NSClassFromString(@"PDFDocument") alloc] initWithData:[NSData dataWithBytes:bytes length:(NSUInteger)n]];
        NSWindow *window = NSApp.keyWindow ?: NSApp.mainWindow;
        if (doc == nil || window == nil) return 1;
        static BloodstonePrinting *end;
        if (end == nil) end = [BloodstonePrinting new];
        NSPrintInfo *info = [NSPrintInfo.sharedPrintInfo copy];
        info.paperSize = [[doc pageAtIndex:0] boundsForBox:kPDFDisplayBoxMediaBox].size;
        info.topMargin = info.bottomMargin = info.leftMargin = info.rightMargin = 0;
        NSPrintOperation *work = [doc printOperationForPrintInfo:info scalingMode:kPDFPrintPageScaleDownToFit autoRotate:YES];
        if (work == nil) return 1;
        printing = true;
        [work runOperationModalForWindow:window delegate:end didRunSelector:@selector(printed:well:about:) contextInfo:NULL];
        return 0;
    }
}
