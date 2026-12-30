// Quick capture: one key that works in every app, and a small box for a line. Main thread only.
// RegisterEventHotKey hears this one key and nothing else, so macOS asks for no permission. The box is a panel that takes the
// keyboard without making this app the active one, so that the other app has it again as soon as the box is gone.
#import <AppKit/AppKit.h>
#import <Carbon/Carbon.h>

@interface BloodstoneCapture : NSObject <NSTextFieldDelegate>
@property NSPanel *panel;
@property NSTextField *field, *hint;
@property NSMutableArray<NSData *> *lines;
@end

@implementation BloodstoneCapture
- (instancetype)init {
    self = [super init];
    _lines = [NSMutableArray array];
    _panel = [[NSPanel alloc] initWithContentRect:NSMakeRect(0, 0, 560, 112)
                                        styleMask:NSWindowStyleMaskTitled | NSWindowStyleMaskFullSizeContentView | NSWindowStyleMaskNonactivatingPanel
                                          backing:NSBackingStoreBuffered defer:YES];
    _panel.titleVisibility = NSWindowTitleHidden;
    _panel.titlebarAppearsTransparent = YES;
    _panel.releasedWhenClosed = NO;
    _panel.hidesOnDeactivate = NO;
    _panel.level = NSFloatingWindowLevel;
    _panel.collectionBehavior = NSWindowCollectionBehaviorCanJoinAllSpaces | NSWindowCollectionBehaviorFullScreenAuxiliary | NSWindowCollectionBehaviorIgnoresCycle;
    _field = [NSTextField wrappingLabelWithString:@""];
    _field.frame = NSMakeRect(20, 36, 520, 60);
    _field.editable = _field.selectable = YES;
    _field.font = [NSFont systemFontOfSize:17];
    _field.placeholderString = @"A line for today's note";
    _field.focusRingType = NSFocusRingTypeNone;
    _field.delegate = self;
    _hint = [NSTextField labelWithString:@""];
    _hint.frame = NSMakeRect(20, 12, 520, 16);
    _hint.font = [NSFont systemFontOfSize:12];
    _hint.textColor = NSColor.secondaryLabelColor;
    _hint.lineBreakMode = NSLineBreakByTruncatingTail;
    [_panel.contentView addSubview:_field];
    [_panel.contentView addSubview:_hint];
    return self;
}
- (void)show {
    // On the screen with the pointer, a little above the middle.
    NSRect at = NSScreen.mainScreen.visibleFrame;
    for (NSScreen *s in NSScreen.screens) if (NSMouseInRect(NSEvent.mouseLocation, s.frame, NO)) at = s.visibleFrame;
    [_panel setFrameOrigin:NSMakePoint(NSMidX(at) - NSWidth(_panel.frame) / 2, NSMinY(at) + NSHeight(at) * 0.65)];
    [_panel makeKeyAndOrderFront:nil];
    [_panel makeFirstResponder:_field];
}
// Enter hands the words over. Escape only closes the box: the words are still in it the next time.
- (BOOL)control:(NSControl *)control textView:(NSTextView *)text doCommandBySelector:(SEL)what {
    (void)control;
    if (what == @selector(insertNewline:)) {
        NSData *line = [text.string dataUsingEncoding:NSUTF8StringEncoding];
        if (line.length > 0) [_lines addObject:line];
        text.string = @"";
        _field.stringValue = @"";
    } else if (what != @selector(cancelOperation:)) return NO;
    [_panel orderOut:nil];
    return YES;
}
@end

static BloodstoneCapture *box;
static EventHotKeyRef hot_key;

static OSStatus pressed(EventHandlerCallRef next, EventRef event, void *data) {
    (void)next; (void)event; (void)data;
    [box show];
    return noErr;
}

// Listens for Control, Option, Command and N. `vault` is the name in the box, and an empty one stops it.
// Returns 0, or -1 when another program or window has the key for itself.
int64_t bloodstone_capture_listen(const uint8_t *vault, size_t n) {
    if (![NSThread isMainThread]) return -1;
    if (hot_key != NULL) UnregisterEventHotKey(hot_key);
    hot_key = NULL;
    if (n == 0) { [box.panel orderOut:nil]; return 0; }
    @autoreleasepool {
        static EventHandlerRef handler;
        EventTypeSpec kind = { kEventClassKeyboard, kEventHotKeyPressed };
        if (handler == NULL && InstallApplicationEventHandler(&pressed, 1, &kind, NULL, &handler) != noErr) return -1;
        if (box == nil) box = [BloodstoneCapture new];
        NSString *name = [[NSString alloc] initWithBytes:vault length:n encoding:NSUTF8StringEncoding];
        box.hint.stringValue = [NSString stringWithFormat:@"Enter adds it to today's note in %@. Escape closes.", name ?: @"your vault"];
        EventHotKeyID id_ = { 'BlSt', 1 };
        if (RegisterEventHotKey(kVK_ANSI_N, controlKey | optionKey | cmdKey, id_, GetApplicationEventTarget(), kEventHotKeyExclusive, &hot_key) == noErr) return 0;
        hot_key = NULL;
        return -1;
    }
}

// The oldest line that was not taken yet. With cap 0 it only returns the length.
int64_t bloodstone_capture_take(uint8_t *into, size_t cap) {
    NSData *line = box.lines.firstObject;
    if (line == nil) return 0;
    if (cap == 0) return (int64_t)line.length;
    if (line.length > cap) return -1;
    memcpy(into, line.bytes, line.length);
    [box.lines removeObjectAtIndex:0];
    return (int64_t)line.length;
}

// A line could not be written, and waits in the app's own window: its icon in the Dock jumps until the user comes.
void bloodstone_capture_failed(void) { [NSApp requestUserAttention:NSCriticalRequest]; }
