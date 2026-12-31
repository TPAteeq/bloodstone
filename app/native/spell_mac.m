// Spelling, with the dictionaries of the Mac. Every call belongs to the main thread, as NSSpellChecker is part of AppKit. Checking
// itself is done by macOS in the background (requestCheckingOfString): it answers on a thread of its own, and the answer waits here.
// Nothing is sent anywhere: the dictionaries are on this Mac.
#import <AppKit/AppKit.h>
#include <pthread.h>

static pthread_mutex_t gate = PTHREAD_MUTEX_INITIALIZER;
static NSMutableArray<NSData *> *said;

// What the user chose in the settings for the keyboard: a language of their own, or that macOS finds it out for each part.
static NSTextCheckingTypes kinds(NSSpellChecker *k) {
    return NSTextCheckingTypeSpelling | (k.automaticallyIdentifiesLanguages ? NSTextCheckingTypeOrthography : 0);
}

static NSString *text_of(const uint8_t *p, size_t n) { return [[NSString alloc] initWithBytes:p length:n encoding:NSUTF8StringEncoding]; }

static int64_t hand_over(NSData *d, uint8_t *into, size_t cap) {
    if (d.length > cap) return -1;
    memcpy(into, d.bytes, d.length);
    return (int64_t)d.length;
}

// Asks for the unknown words of a text. The answer comes later: the number `id`, and for each word where it starts and ends, in bytes.
int64_t bloodstone_spell_ask(uint64_t id, const uint8_t *text, size_t n) {
    if (![NSThread isMainThread]) return -1;
    @autoreleasepool {
        NSString *s = text_of(text, n);
        if (s == nil) return -1;
        NSSpellChecker *k = NSSpellChecker.sharedSpellChecker;
        [k requestCheckingOfString:s range:NSMakeRange(0, s.length) types:kinds(k) options:nil inSpellDocumentWithTag:0
                 completionHandler:^(NSInteger nth, NSArray<NSTextCheckingResult *> *found, NSOrthography *o, NSInteger words) {
            (void)nth; (void)o; (void)words;
            NSMutableString *out = [NSMutableString stringWithFormat:@"%llu", id];
            NSUInteger at = 0, byte = 0;
            for (NSTextCheckingResult *r in found) {
                if (r.resultType != NSTextCheckingTypeSpelling || r.range.location < at || NSMaxRange(r.range) > s.length) continue;
                byte += [[s substringWithRange:NSMakeRange(at, r.range.location - at)] lengthOfBytesUsingEncoding:NSUTF8StringEncoding];
                NSUInteger end = byte + [[s substringWithRange:r.range] lengthOfBytesUsingEncoding:NSUTF8StringEncoding];
                [out appendFormat:@" %lu %lu", byte, end];
                at = NSMaxRange(r.range);
                byte = end;
            }
            NSData *d = [out dataUsingEncoding:NSUTF8StringEncoding];
            pthread_mutex_lock(&gate);
            if (said == nil) said = [NSMutableArray array];
            [said addObject:d];
            pthread_mutex_unlock(&gate);
        }];
        return 0;
    }
}

// The oldest answer. With cap 0 it only returns the length.
int64_t bloodstone_spell_take(uint8_t *into, size_t cap) {
    @autoreleasepool {
        pthread_mutex_lock(&gate);
        NSData *d = said.firstObject;
        int64_t n = d == nil ? 0 : cap == 0 ? (int64_t)d.length : hand_over(d, into, cap);
        if (d != nil && cap > 0) [said removeObjectAtIndex:0];
        pthread_mutex_unlock(&gate);
        return n;
    }
}

// Up to five words that may be meant by the one at the bytes `from` to `to`, one in each line. The text around it tells the language.
int64_t bloodstone_spell_guess(const uint8_t *text, size_t n, uint64_t from, uint64_t to, uint8_t *into, size_t cap) {
    if (![NSThread isMainThread] || from >= to || to > n) return -1;
    @autoreleasepool {
        NSString *s = text_of(text, n), *before = text_of(text, from), *word = text_of(text + from, to - from);
        if (s == nil || before == nil || word == nil) return -1;
        NSSpellChecker *k = NSSpellChecker.sharedSpellChecker;
        NSRange at = NSMakeRange(before.length, word.length);
        NSString *language = k.automaticallyIdentifiesLanguages ? nil : k.language;
        if (language == nil) {
            NSOrthography *o = nil;
            [k checkString:s range:NSMakeRange(0, s.length) types:kinds(k) options:nil inSpellDocumentWithTag:0 orthography:&o wordCount:NULL];
            language = [k languageForWordRange:at inString:s orthography:o];
        }
        NSArray<NSString *> *all = [k guessesForWordRange:at inString:s language:language inSpellDocumentWithTag:0];
        if (all.count > 5) all = [all subarrayWithRange:NSMakeRange(0, 5)];
        return hand_over([[all componentsJoinedByString:@"\n"] dataUsingEncoding:NSUTF8StringEncoding], into, cap);
    }
}

// The words the user taught the Mac, which count in all apps: 0 asks whether it is one, 1 adds it, 2 takes it out again. 1 for yes.
int64_t bloodstone_spell_word(const uint8_t *word, size_t n, int64_t what) {
    if (![NSThread isMainThread]) return -1;
    @autoreleasepool {
        NSString *w = text_of(word, n);
        if (w.length == 0) return -1;
        NSSpellChecker *k = NSSpellChecker.sharedSpellChecker;
        if (what == 1) [k learnWord:w]; else if (what == 2) [k unlearnWord:w];
        return [k hasLearnedWord:w] ? 1 : 0;
    }
}
