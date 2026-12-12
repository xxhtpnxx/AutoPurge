// Inject vao app Anh (Photos). Moi khi mo Photos, neu da qua intervalHours
// ke tu lan don truoc thi tu quet va xoa anh het han theo quy tac.

#import <UIKit/UIKit.h>
#import <Photos/Photos.h>
#import "APCleaner.h"

static BOOL gRunning = NO;

// Lay thu vien anh ma app Anh dang dung. Tuyet doi khong goi sharedPhotoLibrary
// (app Anh o che do multi-library -> goi la crash).
static PHPhotoLibrary *APFindLibrary(void) {
    Class C = PHPhotoLibrary.class;
    #pragma clang diagnostic push
    #pragma clang diagnostic ignored "-Warc-performSelector-leaks"
    for (NSString *name in @[@"px_deprecated_appPhotoLibrary", @"px_systemPhotoLibrary", @"systemPhotoLibrary"]) {
        SEL sel = NSSelectorFromString(name);
        if (![C respondsToSelector:sel]) continue;
        @try {
            id lib = [C performSelector:sel];
            if ([lib isKindOfClass:C]) return lib;
        } @catch (NSException *e) {}
    }
    SEL urlSel = NSSelectorFromString(@"systemPhotoLibraryURL");
    SEL initSel = NSSelectorFromString(@"initWithPhotoLibraryURL:");
    if ([C respondsToSelector:urlSel] && [C instancesRespondToSelector:initSel]) {
        @try {
            NSURL *url = [C performSelector:urlSel];
            id lib = url ? [[C alloc] performSelector:initSel withObject:url] : nil;
            if ([lib isKindOfClass:C]) return lib;
        } @catch (NSException *e) {}
    }
    #pragma clang diagnostic pop
    return nil;
}

static UIViewController *APTopVC(void) {
    UIWindow *win = nil;
    for (UIScene *s in UIApplication.sharedApplication.connectedScenes) {
        if (![s isKindOfClass:UIWindowScene.class]) continue;
        for (UIWindow *w in ((UIWindowScene *)s).windows) {
            if (w.isKeyWindow) { win = w; break; }
        }
        if (win) break;
    }
    UIViewController *vc = win.rootViewController;
    while (vc.presentedViewController) vc = vc.presentedViewController;
    return vc;
}

static void APShow(NSString *msg) {
    UIViewController *top = APTopVC();
    if (!top) return;
    UIAlertController *a = [UIAlertController alertControllerWithTitle:@"AutoPurge"
                                                               message:msg
                                                        preferredStyle:UIAlertControllerStyleAlert];
    [a addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleDefault handler:nil]];
    [top presentViewController:a animated:YES completion:nil];
}

static void APMaybeRun(void) {
    NSUserDefaults *d = [APCleaner prefs];
    if (![d boolForKey:@"enabled"] || ![d boolForKey:@"autoClean"]) return;
    if (gRunning) return;

    NSUserDefaults *local = [NSUserDefaults standardUserDefaults];
    NSTimeInterval now = [NSDate date].timeIntervalSince1970;
    NSTimeInterval interval = MAX((NSInteger)1, [d integerForKey:@"intervalHours"]) * 3600.0;
    if (now - [local doubleForKey:@"APLastRun"] < interval) return;

    gRunning = YES;
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_UTILITY, 0), ^{
        if ([PHPhotoLibrary authorizationStatusForAccessLevel:PHAccessLevelReadWrite] != PHAuthorizationStatusAuthorized) {
            gRunning = NO;
            return;
        }
        PHPhotoLibrary *lib = APFindLibrary();
        if (!lib) {
            NSLog(@"[AutoPurge] khong lay duoc thu vien anh trong app Anh -> bo qua");
            [local setDouble:now forKey:@"APLastRun"];
            dispatch_async(dispatch_get_main_queue(), ^{
                gRunning = NO;
                APShow(@"Chưa tự dọn được trong app Ảnh trên máy này.\nHãy mở app AutoPurge và bấm \"Quét\" → \"Xoá\".");
            });
            return;
        }
        APCleaner.library = lib;
        NSArray<PHAsset *> *list = nil;
        @try {
            list = [APCleaner candidates];
        } @catch (NSException *e) {
            NSLog(@"[AutoPurge] loi khi quet: %@", e);
            [local setDouble:now forKey:@"APLastRun"];
            gRunning = NO;
            return;
        }
        NSInteger cap = [d integerForKey:@"maxPerRun"];
        if (cap > 0 && (NSInteger)list.count > cap) list = [list subarrayWithRange:NSMakeRange(0, cap)];
        [local setDouble:now forKey:@"APLastRun"];

        if (!list.count) { gRunning = NO; return; }
        NSUInteger count = list.count;
        @try {
        [APCleaner deleteAssets:list completion:^(BOOL ok, NSError *err) {
            dispatch_async(dispatch_get_main_queue(), ^{
                gRunning = NO;
                if (ok) {
                    APShow([NSString stringWithFormat:@"Đã dọn %lu ảnh/video hết hạn.\nCó thể khôi phục trong \"Đã xoá gần đây\".", (unsigned long)count]);
                }
            });
        }];
        } @catch (NSException *e) {
            NSLog(@"[AutoPurge] loi khi xoa: %@", e);
            gRunning = NO;
        }
    });
}

%ctor {
    [[NSNotificationCenter defaultCenter] addObserverForName:UIApplicationDidBecomeActiveNotification
                                                      object:nil
                                                       queue:[NSOperationQueue mainQueue]
                                                  usingBlock:^(NSNotification *n) {
        // doi Photos load xong giao dien
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.5 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
            APMaybeRun();
        });
    }];
}
