// What the Mac hands to the app, and what the app asks of it: text from the Services menu, files from the Finder, the dictionary, and a
// voice that reads aloud. Everything is on the main thread. Speech is loaded when it is asked for.
#import <AVFoundation/AVFoundation.h>
#import <AppKit/AppKit.h>
#include <dlfcn.h>
#import <objc/runtime.h>

void bloodstone_mac_say(NSDictionary *what);

@interface BloodstoneServices : NSObject
@end
@implementation BloodstoneServices
// The name stands in packaging/Info.plist.
- (void)addToBloodstone:(NSPasteboard *)board userData:(NSString *)data error:(NSString **)why {
    (void)data;
    NSString *text = [board stringForType:NSPasteboardTypeString];
    if (text.length == 0 || text.length > 1000000) {
        if (why != NULL) *why = @"There is no text to add.";
        return;
    }
    bloodstone_mac_say(@{ @"kind": @"text", @"text": text });
}
@end

static void open_urls(id self, SEL name, NSApplication *app, NSArray<NSURL *> *urls) {
    (void)self; (void)name; (void)app;
    NSUInteger n = 0;
    for (NSURL *u in urls) if (u.isFileURL && n++ < 8) bloodstone_mac_say(@{ @"kind": @"open", @"text": u.path ?: @"" });
}

// Call it before the first window. Blood's delegate does not listen to files by itself.
void bloodstone_desk_listen(void) {
    Class host = NSClassFromString(@"UiAppDelegate");
    if (host != nil) class_addMethod(host, @selector(application:openURLs:), (IMP)open_urls, "v@:@@");
}

// Once the window is there.
void bloodstone_desk_serve(void) {
    static BloodstoneServices *ear;
    if (ear != nil || NSApp == nil || NSBundle.mainBundle.bundleIdentifier == nil) return;
    ear = [BloodstoneServices new];
    NSApp.servicesProvider = ear;
}

@interface BloodstoneVoice : NSObject <AVSpeechSynthesizerDelegate>
@end
@implementation BloodstoneVoice
- (void)speechSynthesizer:(AVSpeechSynthesizer *)s didFinishSpeechUtterance:(AVSpeechUtterance *)u { (void)s; (void)u; bloodstone_mac_say(@{ @"kind": @"silent" }); }
- (void)speechSynthesizer:(AVSpeechSynthesizer *)s didCancelSpeechUtterance:(AVSpeechUtterance *)u { (void)s; (void)u; }
@end

static AVSpeechSynthesizer *voice;

static void speak(NSString *text) {
    static BloodstoneVoice *ear;
    if (voice == nil && dlopen("/System/Library/Frameworks/AVFoundation.framework/AVFoundation", RTLD_LAZY) != NULL) {
        voice = [[NSClassFromString(@"AVSpeechSynthesizer") alloc] init];
        ear = [BloodstoneVoice new];
        voice.delegate = ear;
    }
    if (voice == nil) return bloodstone_mac_say(@{ @"kind": @"silent", @"why": @"none" });
    [voice stopSpeakingAtBoundary:AVSpeechBoundaryImmediate];
    AVSpeechUtterance *u = [NSClassFromString(@"AVSpeechUtterance") speechUtteranceWithString:text];
    // The language of the words, when there is a voice for it.
    NSString *lang = CFBridgingRelease(CFStringTokenizerCopyBestStringLanguage((__bridge CFStringRef)text, CFRangeMake(0, (CFIndex)MIN(text.length, 400))));
    AVSpeechSynthesisVoice *own = lang == nil || [NSLocale.currentLocale.languageCode isEqualToString:lang] ? nil : [NSClassFromString(@"AVSpeechSynthesisVoice") voiceWithLanguage:lang];
    if (own != nil) u.voice = own;
    [voice speakUtterance:u];
}

static void look_up(NSString *text, double x, double y) {
    NSView *v = NSApp.keyWindow.contentView;
    if (v == nil || text.length == 0) return;
    NSAttributedString *t = [[NSAttributedString alloc] initWithString:text attributes:@{ NSFontAttributeName: [NSFont systemFontOfSize:16] }];
    [v showDefinitionForAttributedString:t atPoint:NSMakePoint(x, v.isFlipped ? y : v.bounds.size.height - y)];
}

void bloodstone_desk_ask(NSString *kind, NSDictionary *ask) {
    NSString *text = [ask[@"text"] isKindOfClass:NSString.class] ? ask[@"text"] : @"";
    if ([kind isEqualToString:@"look"]) look_up(text, [ask[@"x"] doubleValue], [ask[@"down"] doubleValue]);
    else if ([kind isEqualToString:@"speak"]) speak(text);
    else if ([kind isEqualToString:@"hush"]) [voice stopSpeakingAtBoundary:AVSpeechBoundaryImmediate];
    // The icon in the Dock jumps once.
    else if ([kind isEqualToString:@"nudge"]) [NSApp requestUserAttention:NSInformationalRequest];
}
