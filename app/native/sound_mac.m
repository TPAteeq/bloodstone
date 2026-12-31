// Plays one sound at a time, and makes a picture of a video, in a second process of this program (`--play-sound`). A damaged file can stop only
// that process, which may neither write, nor reach a network, nor start anything. AVFoundation is loaded only there.
//
// Every line in and out has the number of the sound or video that it is about behind its first letter. A command for another sound than the open one
// does nothing.
// In: `o N PATH` opens a sound, `p N` plays, `s N` stops, `t N SECONDS` goes there, `r N RATE` is the speed, `v N PATH` asks for a picture.
// Out: `L N SECONDS` it is open and this long, `T N SECONDS 1` where it is and whether it plays, `F N` it came to its end,
// `E N` it cannot be played, `V N WIDTH HEIGHT SECONDS` and then the points of the picture (red, green, blue, alpha), `N N` no picture.
#import <AVFoundation/AVFoundation.h>
#include <dlfcn.h>
#include <sandbox.h>
#include <stdio.h>
#include <unistd.h>

static AVAudioPlayer *player;
static long long opened;
static bool played;

static void say(NSString *line) {
    const char *t = line.UTF8String;
    fwrite(t, 1, strlen(t), stdout);
    fputc('\n', stdout);
    fflush(stdout);
}

static void tell(void) { if (player != nil) say([NSString stringWithFormat:@"T %lld %.2f %d", opened, player.currentTime, player.playing]); }

static void picture(long long name, NSString *path) {
    AVURLAsset *film = [NSClassFromString(@"AVURLAsset") URLAssetWithURL:[NSURL fileURLWithPath:path] options:@{ @"AVURLAssetReferenceRestrictionsKey": @(AVAssetReferenceRestrictionForbidAll) }];
    AVAssetImageGenerator *maker = [[NSClassFromString(@"AVAssetImageGenerator") alloc] initWithAsset:film];
    maker.appliesPreferredTrackTransform = YES;
    maker.maximumSize = CGSizeMake(1280, 1280);
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wdeprecated-declarations"
    CMTime whole = film.duration;
    // CoreMedia is not linked, so its few sums are done here.
    double seconds = (whole.flags & kCMTimeFlags_Valid) && !(whole.flags & kCMTimeFlags_ImpliedValueFlagsMask) && whole.timescale > 0 ? (double)whole.value / whole.timescale : 0;
    CMTime at = { .value = (int64_t)(MIN(seconds / 10, 5) * 600), .timescale = 600, .flags = kCMTimeFlags_Valid, .epoch = 0 };
    CGImageRef image = [maker copyCGImageAtTime:at actualTime:NULL error:NULL];
#pragma clang diagnostic pop
    size_t w = image == NULL ? 0 : CGImageGetWidth(image), h = image == NULL ? 0 : CGImageGetHeight(image);
    if (w == 0 || h == 0 || w > 1280 || h > 1280) { CGImageRelease(image); say([NSString stringWithFormat:@"N %lld", name]); return; }
    NSMutableData *points = [NSMutableData dataWithLength:w * h * 4];
    CGColorSpaceRef space = CGColorSpaceCreateWithName(kCGColorSpaceSRGB);
    CGContextRef c = CGBitmapContextCreate(points.mutableBytes, w, h, 8, w * 4, space, (CGBitmapInfo)kCGImageAlphaPremultipliedLast);
    CGColorSpaceRelease(space);
    if (c != NULL) CGContextDrawImage(c, CGRectMake(0, 0, w, h), image);
    CGContextRelease(c);
    CGImageRelease(image);
    say([NSString stringWithFormat:@"V %lld %zu %zu %.2f", name, w, h, seconds]);
    fwrite(points.bytes, 1, points.length, stdout);
    fflush(stdout);
}

static void refuse(long long name) { say([NSString stringWithFormat:@"E %lld", name]); }

static void hear(NSString *line) {
    unichar what = line.length > 0 ? [line characterAtIndex:0] : 0;
    NSString *rest = line.length > 2 ? [line substringFromIndex:2] : @"";
    long long name = rest.longLongValue;
    NSRange gap = [rest rangeOfString:@" "];
    rest = gap.location == NSNotFound ? @"" : [rest substringFromIndex:gap.location + 1];
    if (what == 'v') return picture(name, rest);
    if (what == 'o') {
        [player stop];
        opened = name;
        played = false;
        player = [[NSClassFromString(@"AVAudioPlayer") alloc] initWithContentsOfURL:[NSURL fileURLWithPath:rest] error:NULL];
        player.enableRate = YES;
        if (player == nil || ![player prepareToPlay]) { player = nil; return refuse(name); }
        return say([NSString stringWithFormat:@"L %lld %.2f", name, player.duration]);
    }
    if (player == nil || name != opened) return;
    if (what == 'p') { if (![player play]) refuse(name); else played = true; }
    if (what == 's') { [player pause]; played = false; }
    if (what == 't') player.currentTime = MIN(MAX(rest.doubleValue, 0), MAX(player.duration - 0.05, 0));
    if (what == 'r') player.rate = (float)MIN(MAX(rest.doubleValue, 0.5), 2);
    tell();
}

int64_t bloodstone_play_sound(void) {
    char *why = NULL;
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wdeprecated-declarations"
    int bad = sandbox_init("(version 1)(allow default)(deny network*)(deny file-write*)(deny process-exec*)(deny process-fork)", 0, &why);
    if (why != NULL) sandbox_free_error(why);
#pragma clang diagnostic pop
    if (bad != 0 || dlopen("/System/Library/Frameworks/AVFoundation.framework/AVFoundation", RTLD_LAZY) == NULL) return 3;
    static NSMutableData *in;
    in = [NSMutableData data];
    dispatch_source_t ear = dispatch_source_create(DISPATCH_SOURCE_TYPE_READ, 0, 0, dispatch_get_main_queue());
    dispatch_source_set_event_handler(ear, ^{
        uint8_t part[4096];
        ssize_t n = read(0, part, sizeof part);
        if (n <= 0) exit(0);
        [in appendBytes:part length:(NSUInteger)n];
        for (;;) @autoreleasepool {
            const uint8_t *b = in.bytes, *end = in.length == 0 ? NULL : memchr(b, '\n', in.length);
            if (end == NULL) return;
            NSUInteger size = (NSUInteger)(end - b);
            NSString *line = [[NSString alloc] initWithBytes:b length:size encoding:NSUTF8StringEncoding];
            [in replaceBytesInRange:NSMakeRange(0, size + 1) withBytes:NULL length:0];
            @try { hear(line); } @catch (NSException *e) {
                (void)e;
                long long name = line.length > 2 ? [line substringFromIndex:2].longLongValue : 0;
                if ([line hasPrefix:@"v"]) say([NSString stringWithFormat:@"N %lld", name]); else refuse(name);
            }
        }
    });
    dispatch_resume(ear);
    // Four times a second while it plays; a sleeping sound costs nothing worth naming.
    dispatch_source_t beat = dispatch_source_create(DISPATCH_SOURCE_TYPE_TIMER, 0, 0, dispatch_get_main_queue());
    dispatch_source_set_timer(beat, DISPATCH_TIME_NOW, NSEC_PER_SEC / 4, NSEC_PER_SEC / 20);
    dispatch_source_set_event_handler(beat, ^{
        if (player == nil || !played) return;
        if (player.playing) return tell();
        played = false;
        say([NSString stringWithFormat:@"F %lld", opened]);
    });
    dispatch_resume(beat);
    for (;;) CFRunLoopRunInMode(kCFRunLoopDefaultMode, 3600, false);
}
