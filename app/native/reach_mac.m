// Links that other programs open with this app. The scheme is named in packaging/Info.plist.
#import <AppKit/AppKit.h>
#import <objc/runtime.h>
#include <string.h>

enum { MOST_LINKS = 4, MOST_LENGTH = 400000 };

// Links that nobody took yet, the oldest first. Main thread only.
static NSMutableArray<NSData *> *links;

static void open_urls(id self, SEL name, NSApplication *app, NSArray<NSURL *> *urls) {
    (void)self; (void)name; (void)app;
    if (links == nil) links = [NSMutableArray array];
    for (NSURL *url in urls) {
        if (url.isFileURL || links.count >= MOST_LINKS) continue;
        NSData *text = [url.absoluteString dataUsingEncoding:NSUTF8StringEncoding];
        if (text.length > 0 && text.length <= MOST_LENGTH) [links addObject:text];
    }
}

// The Mac hands links to the app's delegate, and Blood's delegate does not listen. Call it before the first window.
void bloodstone_links_listen(void) {
    Class host = NSClassFromString(@"UiAppDelegate");
    if (host != nil) class_addMethod(host, @selector(application:openURLs:), (IMP)open_urls, "v@:@@");
}

// Without room it only tells the length of the oldest link, and otherwise takes it away.
int64_t bloodstone_links_take(uint8_t *into, size_t cap) {
    NSData *it = links.firstObject;
    if (it == nil) return 0;
    if (cap >= it.length) {
        memcpy(into, it.bytes, it.length);
        [links removeObjectAtIndex:0];
    }
    return (int64_t)it.length;
}

// Asks for a folder or a file to import. Main thread only, after a click. The same answers as bloodstone_choose_folder.
int64_t bloodstone_choose_import(uint8_t *into, size_t cap) {
    if (![NSThread isMainThread]) return -1;
    @autoreleasepool {
        NSOpenPanel *panel = [NSOpenPanel openPanel];
        panel.canChooseFiles = YES;
        panel.canChooseDirectories = YES;
        panel.allowsMultipleSelection = NO;
        panel.message = @"Choose an unpacked Notion export, an .enex file, My Clippings.txt or a Readwise CSV.";
        panel.prompt = @"Look Inside";
        if ([panel runModal] != NSModalResponseOK || panel.URL == nil) return 0;
        const char *path = panel.URL.fileSystemRepresentation;
        if (path == NULL) return -1;
        size_t n = strlen(path);
        if (n > cap) return -1;
        memcpy(into, path, n);
        return (int64_t)n;
    }
}
