// What the app needs from macOS beyond Blood's own window: memory, its own path, the folder picker and copied pictures.
// Every function that returns bytes fills `into` and returns the length, 0 for nothing, or -1 when it did not fit or failed.
#import <AppKit/AppKit.h>
#include <mach-o/dyld.h>
#include "turn.h"
#include <malloc/malloc.h>
#include <stdlib.h>
#include <string.h>

// There is no mallopt here, and large blocks go back by themselves. Ask every zone for the rest.
void bloodstone_heap_keep_small(void) {}
void bloodstone_heap_give_back(void) { malloc_zone_pressure_relief(NULL, 0); }

static int64_t put(const void *from, size_t n, uint8_t *into, size_t cap) {
    if (n > cap) return -1;
    memcpy(into, from, n);
    return (int64_t)n;
}

// A key that is held down repeats. Blood cannot take back the letter that the Mac's list of accents would replace.
__attribute__((constructor)) static void bloodstone_hold_repeats(void) {
    @autoreleasepool { [[NSUserDefaults standardUserDefaults] registerDefaults:@{@"ApplePressAndHoldEnabled": @NO}]; }
}

int64_t bloodstone_program_path(uint8_t *into, size_t cap) {
    char raw[4096];
    uint32_t size = sizeof raw;
    if (_NSGetExecutablePath(raw, &size) != 0) return -1;
    char *real = realpath(raw, NULL);
    if (real == NULL) return -1;
    int64_t n = put(real, strlen(real), into, cap);
    free(real);
    return n;
}

// Main thread only. It also runs before the first window is open.
static int64_t choose(NSString *message, NSString *prompt, uint8_t *into, size_t cap) {
    if (![NSThread isMainThread]) return -1;
    @autoreleasepool {
        [NSApplication sharedApplication];
        [NSApp setActivationPolicy:NSApplicationActivationPolicyRegular];
        [NSApp activateIgnoringOtherApps:YES];
        NSOpenPanel *panel = [NSOpenPanel openPanel];
        panel.canChooseFiles = NO;
        panel.canChooseDirectories = YES;
        panel.canCreateDirectories = YES;
        panel.allowsMultipleSelection = NO;
        panel.message = message;
        panel.prompt = prompt;
        if ([panel runModal] != NSModalResponseOK || panel.URL == nil) return 0;
        const char *path = panel.URL.fileSystemRepresentation;
        return path == NULL ? -1 : put(path, strlen(path), into, cap);
    }
}

int64_t bloodstone_choose_folder(uint8_t *into, size_t cap) { return choose(@"Choose your Obsidian vault, or any folder of Markdown notes.", @"Open Vault", into, cap); }
int64_t bloodstone_choose_plugin(uint8_t *into, size_t cap) { return choose(@"Choose the folder of a plugin. It has a manifest.json and a main.js. It is copied, and does not run before you allow it.", @"Add Plugin", into, cap); }

// 1 when the Mac shows its dark look now, 0 when it shows the light one.
int64_t bloodstone_is_dark(void) {
    if (![NSThread isMainThread]) return -1;
    @autoreleasepool {
        [NSApplication sharedApplication];
        NSString *one = [NSApp.effectiveAppearance bestMatchFromAppearancesWithNames:@[NSAppearanceNameAqua, NSAppearanceNameDarkAqua]];
        return [one isEqualToString:NSAppearanceNameDarkAqua] ? 1 : 0;
    }
}

// The first day of the week, as set under Language & Region: 1 is Sunday.
int64_t bloodstone_first_weekday(void) {
    @autoreleasepool { return (int64_t)NSCalendar.currentCalendar.firstWeekday; }
}

// Main thread only: the input method forgets its unfinished letters, and so does Blood's view. 1 when there were any.
int64_t bloodstone_end_letters(void) {
    if (![NSThread isMainThread]) return -1;
    @autoreleasepool {
        NSTextInputContext *now = NSTextInputContext.currentInputContext;
        if (now == nil || !now.client.hasMarkedText) return 0;
        [now discardMarkedText];
        [now.client unmarkText];
        return 1;
    }
}

// Main thread only: the copied picture as PNG. With cap 0 it only returns the length.
static NSData *copied_png(void) {
    NSPasteboard *pb = NSPasteboard.generalPasteboard;
    NSData *png = [pb dataForType:NSPasteboardTypePNG];
    if (png.length > 0) return png;
    NSData *tiff = [pb dataForType:NSPasteboardTypeTIFF];
    if (tiff.length == 0) return nil;
    return [[NSBitmapImageRep imageRepWithData:tiff] representationUsingType:NSBitmapImageFileTypePNG properties:@{}];
}

// Main thread only: the copied part of a web page as HTML. With cap 0 it only returns the length.
int64_t bloodstone_copied_html(uint8_t *into, size_t cap) {
    if (![NSThread isMainThread]) return -1;
    @autoreleasepool {
        NSData *html = [NSPasteboard.generalPasteboard dataForType:NSPasteboardTypeHTML];
        if (html == nil) return 0;
        return cap == 0 ? (int64_t)html.length : put(html.bytes, html.length, into, cap);
    }
}

int64_t bloodstone_copied_png(uint8_t *into, size_t cap) {
    if (![NSThread isMainThread]) return -1;
    @autoreleasepool {
        NSData *png = copied_png();
        if (png == nil) return 0;
        return cap == 0 ? (int64_t)png.length : put(png.bytes, png.length, into, cap);
    }
}
