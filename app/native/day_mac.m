// The Mac's calendar, its reminders and its notifications. The frameworks are loaded only after the user turned one of them on. macOS is
// asked for leave only when a question says `may_ask`, which is only right after turning it on. Nothing here changes a calendar.
//
// Questions come as JSON, answers wait in one list, as JSON too. See app/mac/mac.blood for their fields.
#import <AppKit/AppKit.h>
#import <EventKit/EventKit.h>
#import <UserNotifications/UserNotifications.h>
#include <dlfcn.h>
#include <pthread.h>

static pthread_mutex_t gate = PTHREAD_MUTEX_INITIALIZER;
static NSMutableArray<NSData *> *said;

// Any thread may add an answer.
void bloodstone_mac_say(NSDictionary *what) {
    NSData *d = [NSJSONSerialization dataWithJSONObject:what options:0 error:NULL];
    if (d == nil) return;
    pthread_mutex_lock(&gate);
    if (said == nil) said = [NSMutableArray array];
    if (said.count < 256) [said addObject:d];
    pthread_mutex_unlock(&gate);
}

// The oldest answer. With cap 0 it only returns the length.
int64_t bloodstone_mac_take(uint8_t *into, size_t cap) {
    pthread_mutex_lock(&gate);
    NSData *d = said.firstObject;
    int64_t n = (int64_t)d.length;
    if (cap > 0) {
        if (d.length > cap) n = -1; else if (d != nil) memcpy(into, d.bytes, d.length);
        if (d != nil) [said removeObjectAtIndex:0];
    }
    pthread_mutex_unlock(&gate);
    return n;
}

static dispatch_queue_t line_up(void) {
    static dispatch_queue_t q;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ q = dispatch_queue_create("bloodstone.day", DISPATCH_QUEUE_SERIAL); });
    return q;
}

static NSString *word(NSDictionary *ask, NSString *name) {
    NSString *s = ask[name];
    return [s isKindOfClass:NSString.class] ? s : @"";
}

static long long number(NSDictionary *ask, NSString *name) {
    NSNumber *n = ask[name];
    return [n isKindOfClass:NSNumber.class] ? n.longLongValue : 0;
}

// Only on `line_up`.
static EKEventStore *store(void) {
    static EKEventStore *s;
    if (s == nil && NSBundle.mainBundle.bundleIdentifier != nil && dlopen("/System/Library/Frameworks/EventKit.framework/EventKit", RTLD_LAZY) != NULL) s = [[NSClassFromString(@"EKEventStore") alloc] init];
    return s;
}

// Goes on with "", or with the reason why not: `ask` when macOS was not asked yet, `no` when the user refused.
static void with_leave(EKEntityType kind, bool may_ask, void (^then)(NSString *why)) {
    EKEventStore *s = store();
    if (s == nil) return then(@"none");
    EKAuthorizationStatus now = [NSClassFromString(@"EKEventStore") authorizationStatusForEntityType:kind];
    if (now == EKAuthorizationStatusFullAccess) return then(@"");
    if (now != EKAuthorizationStatusNotDetermined) return then(@"no");
    if (!may_ask) return then(@"ask");
    void (^heard)(BOOL, NSError *) = ^(BOOL yes, NSError *e) {
        (void)e;
        dispatch_async(line_up(), ^{ then(yes ? @"" : @"no"); });
    };
    if (kind == EKEntityTypeEvent) [s requestFullAccessToEventsWithCompletion:heard]; else [s requestFullAccessToRemindersWithCompletion:heard];
}

static NSDateComponents *parts_of_day(long long y, long long m, long long d) {
    NSDateComponents *c = [NSDateComponents new];
    c.year = y; c.month = m; c.day = d;
    return c;
}

static long long minutes(NSCalendar *cal, NSDate *at, NSDate *from, NSDate *to) {
    if ([at compare:from] != NSOrderedDescending) return 0;
    if ([at compare:to] != NSOrderedAscending) return 1440;
    NSDateComponents *c = [cal components:NSCalendarUnitHour | NSCalendarUnitMinute fromDate:at];
    return c.hour * 60 + c.minute;
}

static void events(NSDictionary *ask) {
    long long day = number(ask, @"day");
    with_leave(EKEntityTypeEvent, number(ask, @"may_ask") != 0, ^(NSString *why) {
        NSMutableArray *out = [NSMutableArray array];
        if (why.length == 0) {
            NSCalendar *cal = [NSCalendar calendarWithIdentifier:NSCalendarIdentifierGregorian];
            NSDate *from = [cal dateFromComponents:parts_of_day(number(ask, @"y"), number(ask, @"m"), number(ask, @"d"))];
            NSDate *to = [cal dateByAddingUnit:NSCalendarUnitDay value:1 toDate:from options:0];
            NSArray<EKEvent *> *all = [store() eventsMatchingPredicate:[store() predicateForEventsWithStartDate:from endDate:to calendars:nil]];
            for (EKEvent *e in [all sortedArrayUsingSelector:@selector(compareStartDateWithEvent:)]) {
                if (e.status == EKEventStatusCanceled || out.count >= 100) continue;
                // One that ended at midnight belongs to the day before.
                if (!e.allDay && [e.endDate compare:from] != NSOrderedDescending && [e.startDate compare:from] == NSOrderedAscending) continue;
                [out addObject:@{ @"title": e.title ?: @"", @"place": e.location ?: @"", @"from": @(minutes(cal, e.startDate, from, to)), @"to": @(minutes(cal, e.endDate, from, to)), @"whole": e.allDay ? @1 : @0 }];
            }
        }
        bloodstone_mac_say(@{ @"kind": @"events", @"day": @(day), @"why": why, @"events": out });
    });
}

static void remind(NSDictionary *ask) {
    NSString *title = word(ask, @"title");
    with_leave(EKEntityTypeReminder, number(ask, @"may_ask") != 0, ^(NSString *why) {
        if (why.length == 0 && title.length > 0) {
            EKReminder *r = [NSClassFromString(@"EKReminder") reminderWithEventStore:store()];
            r.title = title;
            r.notes = word(ask, @"text");
            r.calendar = store().defaultCalendarForNewReminders;
            if (number(ask, @"y") > 0) {
                NSDateComponents *c = parts_of_day(number(ask, @"y"), number(ask, @"m"), number(ask, @"d"));
                long long at = number(ask, @"at");
                if (at >= 0) { c.hour = at / 60; c.minute = at % 60; }
                r.dueDateComponents = c;
                NSDate *when = at >= 0 ? [NSCalendar.currentCalendar dateFromComponents:c] : nil;
                if (when != nil) [r addAlarm:[NSClassFromString(@"EKAlarm") alarmWithAbsoluteDate:when]];
            }
            if (r.calendar == nil || ![store() saveReminder:r commit:YES error:NULL]) why = @"bad";
        }
        bloodstone_mac_say(@{ @"kind": @"remind", @"why": why, @"title": title });
    });
}

@interface BloodstoneBells : NSObject <UNUserNotificationCenterDelegate>
@end
@implementation BloodstoneBells
- (void)userNotificationCenter:(UNUserNotificationCenter *)c willPresentNotification:(UNNotification *)n withCompletionHandler:(void (^)(UNNotificationPresentationOptions))done {
    (void)c; (void)n;
    done(UNNotificationPresentationOptionBanner | UNNotificationPresentationOptionSound | UNNotificationPresentationOptionList);
}
- (void)userNotificationCenter:(UNUserNotificationCenter *)c didReceiveNotificationResponse:(UNNotificationResponse *)r withCompletionHandler:(void (^)(void))done {
    (void)c;
    NSString *id_ = r.notification.request.content.userInfo[@"id"];
    if ([id_ isKindOfClass:NSString.class] && ![r.actionIdentifier isEqualToString:@"com.apple.UNNotificationDismissActionIdentifier"]) bloodstone_mac_say(@{ @"kind": @"click", @"id": id_ });
    done();
}
@end

// Without a bundle this framework stops the program, so it is not even loaded then.
static UNUserNotificationCenter *center(void) {
    static BloodstoneBells *ear;
    if (NSBundle.mainBundle.bundleIdentifier == nil || dlopen("/System/Library/Frameworks/UserNotifications.framework/UserNotifications", RTLD_LAZY) == NULL) return nil;
    UNUserNotificationCenter *c = [NSClassFromString(@"UNUserNotificationCenter") currentNotificationCenter];
    if (ear == nil) ear = [BloodstoneBells new];
    c.delegate = ear;
    return c;
}

static void bells(NSDictionary *ask) {
    UNUserNotificationCenter *c = center();
    if (c == nil) return bloodstone_mac_say(@{ @"kind": @"bells", @"why": @"none" });
    if (number(ask, @"may_ask") == 0) {
        [c getNotificationSettingsWithCompletionHandler:^(UNNotificationSettings *s) {
            UNAuthorizationStatus a = s.authorizationStatus;
            bloodstone_mac_say(@{ @"kind": @"bells", @"why": a == UNAuthorizationStatusNotDetermined ? @"ask" : a == UNAuthorizationStatusDenied ? @"no" : @"" });
        }];
        return;
    }
    [c requestAuthorizationWithOptions:UNAuthorizationOptionAlert | UNAuthorizationOptionSound completionHandler:^(BOOL yes, NSError *e) {
        (void)e;
        bloodstone_mac_say(@{ @"kind": @"bells", @"why": yes ? @"" : @"no" });
    }];
}

// How many notifications macOS has not taken yet.
static pthread_cond_t taken = PTHREAD_COND_INITIALIZER;
static int on_way;

static void went(int by) {
    pthread_mutex_lock(&gate);
    on_way += by;
    if (on_way <= 0) pthread_cond_broadcast(&taken);
    pthread_mutex_unlock(&gate);
}

// The app closes: what was handed over a moment ago gets up to a second to arrive.
static void leave(void) {
    struct timespec end;
    clock_gettime(CLOCK_REALTIME, &end);
    end.tv_sec += 1;
    pthread_mutex_lock(&gate);
    while (on_way > 0 && pthread_cond_timedwait(&taken, &gate, &end) == 0) {}
    pthread_mutex_unlock(&gate);
}

static void ring(NSDictionary *ask) {
    NSString *id_ = word(ask, @"id");
    UNUserNotificationCenter *c = center();
    if (c == nil) return bloodstone_mac_say(@{ @"kind": @"ring", @"why": @"none", @"id": id_ });
    UNMutableNotificationContent *what = [NSClassFromString(@"UNMutableNotificationContent") new];
    what.title = word(ask, @"title");
    what.body = word(ask, @"text");
    what.sound = [NSClassFromString(@"UNNotificationSound") defaultSound];
    what.userInfo = @{ @"id": id_ };
    // The name is made of the task and its time, so the same one from another window takes the place of the first.
    UNNotificationRequest *r = [NSClassFromString(@"UNNotificationRequest") requestWithIdentifier:id_ content:what trigger:nil];
    went(1);
    [c addNotificationRequest:r withCompletionHandler:^(NSError *e) {
        if (e != nil) bloodstone_mac_say(@{ @"kind": @"ring", @"why": @"no", @"id": id_ });
        went(-1);
    }];
}

void bloodstone_desk_ask(NSString *kind, NSDictionary *ask);

// Main thread. What takes time is done elsewhere.
void bloodstone_mac_ask(const uint8_t *json, size_t n) {
    @autoreleasepool {
        NSDictionary *ask = [NSJSONSerialization JSONObjectWithData:[NSData dataWithBytes:json length:n] options:0 error:NULL];
        if (![ask isKindOfClass:NSDictionary.class]) return;
        NSString *kind = word(ask, @"kind");
        if ([kind isEqualToString:@"events"]) dispatch_async(line_up(), ^{ events(ask); });
        else if ([kind isEqualToString:@"remind"]) dispatch_async(line_up(), ^{ remind(ask); });
        else if ([kind isEqualToString:@"bells"]) bells(ask);
        else if ([kind isEqualToString:@"ring"]) ring(ask);
        else if ([kind isEqualToString:@"leave"]) leave();
        else bloodstone_desk_ask(kind, ask);
    }
}
