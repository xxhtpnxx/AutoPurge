// Inject vao app Anh (Photos). Moi khi mo Photos, neu da qua intervalHours
// ke tu lan don truoc thi tu quet va xoa anh het han theo quy tac.

#import <UIKit/UIKit.h>
#import <Photos/Photos.h>
#import "APCleaner.h"
#import <ImageIO/ImageIO.h>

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

#pragma mark - Nut 📅 tim theo ngay

static NSInteger const kAPButtonTag = 0xA9D1;

static UIWindow *APKeyWindow(void) {
    for (UIScene *s in UIApplication.sharedApplication.connectedScenes) {
        if (![s isKindOfClass:UIWindowScene.class] || s.activationState != UISceneActivationStateForegroundActive) continue;
        for (UIWindow *w in ((UIWindowScene *)s).windows) if (w.isKeyWindow) return w;
    }
    return nil;
}

// Thu doan album dang mo trong app Anh (khong chac co duoc -> nil = tat ca anh)
static PHAssetCollection *APCollectionIn(id obj, int depth) {
    if (!obj || depth > 3) return nil;
    for (NSString *k in @[@"assetCollection", @"collection", @"albumCollection", @"containerCollection"]) {
        @try {
            id v = [obj valueForKey:k];
            if ([v isKindOfClass:PHAssetCollection.class]) return v;
        } @catch (NSException *e) {}
    }
    for (NSString *k in @[@"dataSourceManager", @"dataSource", @"configuration", @"viewModel", @"photosViewModel"]) {
        @try {
            id v = [obj valueForKey:k];
            PHAssetCollection *c = APCollectionIn(v, depth + 1);
            if (c) return c;
        } @catch (NSException *e) {}
    }
    return nil;
}

static PHAssetCollection *APCurrentCollection(void) {
    UIViewController *vc = APTopVC();
    // di xuong nav / tab de toi man hinh dang hien
    for (int i = 0; i < 6 && vc; i++) {
        if ([vc isKindOfClass:UITabBarController.class]) vc = ((UITabBarController *)vc).selectedViewController;
        else if ([vc isKindOfClass:UINavigationController.class]) vc = ((UINavigationController *)vc).topViewController;
        else break;
    }
    UIViewController *cur = vc;
    while (cur) {
        PHAssetCollection *c = APCollectionIn(cur, 0);
        if (c) return c;
        for (UIViewController *child in cur.childViewControllers) {
            c = APCollectionIn(child, 0);
            if (c) return c;
        }
        cur = cur.parentViewController;
    }
    return nil;
}

@interface APDateSheet : UIViewController
@property (nonatomic, strong) UIDatePicker *from;
@property (nonatomic, strong) UIDatePicker *to;
@property (nonatomic, strong) PHAssetCollection *collection;
@end

@implementation APDateSheet

- (UIDatePicker *)picker {
    UIDatePicker *p = [UIDatePicker new];
    p.datePickerMode = UIDatePickerModeDate;
    p.preferredDatePickerStyle = UIDatePickerStyleCompact;
    p.locale = [NSLocale localeWithLocaleIdentifier:@"vi_VN"];
    p.maximumDate = [NSDate date];
    return p;
}

- (UIView *)row:(NSString *)title control:(UIView *)c {
    UILabel *l = [UILabel new];
    l.text = title;
    l.font = [UIFont systemFontOfSize:17];
    UIStackView *h = [[UIStackView alloc] initWithArrangedSubviews:@[l, c]];
    h.axis = UILayoutConstraintAxisHorizontal;
    h.alignment = UIStackViewAlignmentCenter;
    return h;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = UIColor.systemGroupedBackgroundColor;

    UILabel *t = [UILabel new];
    t.text = @"📅 Tìm ảnh theo ngày";
    t.font = [UIFont systemFontOfSize:22 weight:UIFontWeightBold];
    UILabel *sub = [UILabel new];
    sub.text = [NSString stringWithFormat:@"Trong: %@", self.collection.localizedTitle ?: @"Tất cả ảnh"];
    sub.textColor = UIColor.secondaryLabelColor;
    sub.font = [UIFont systemFontOfSize:15];

    self.from = [self picker];
    self.to = [self picker];

    UISegmentedControl *quick = [[UISegmentedControl alloc] initWithItems:@[@"Hôm nay", @"Hôm qua", @"7 ngày", @"Tháng này"]];
    [quick addTarget:self action:@selector(quick:) forControlEvents:UIControlEventValueChanged];

    UIButtonConfiguration *cfg = [UIButtonConfiguration filledButtonConfiguration];
    cfg.cornerStyle = UIButtonConfigurationCornerStyleLarge;
    cfg.title = @"Tìm trong AutoPurge";
    cfg.image = [UIImage systemImageNamed:@"magnifyingglass"];
    cfg.imagePadding = 6;
    UIButton *go = [UIButton buttonWithConfiguration:cfg primaryAction:nil];
    [go addTarget:self action:@selector(go) forControlEvents:UIControlEventTouchUpInside];
    [go.heightAnchor constraintEqualToConstant:50].active = YES;

    UIStackView *v = [[UIStackView alloc] initWithArrangedSubviews:@[t, sub, [self row:@"Từ ngày" control:self.from],
                                                                     [self row:@"Đến ngày" control:self.to], quick, go]];
    v.axis = UILayoutConstraintAxisVertical;
    v.spacing = 14;
    [v setCustomSpacing:4 afterView:t];
    v.translatesAutoresizingMaskIntoConstraints = NO;
    [self.view addSubview:v];
    [NSLayoutConstraint activateConstraints:@[
        [v.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor constant:20],
        [v.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor constant:-20],
        [v.topAnchor constraintEqualToAnchor:self.view.topAnchor constant:24],
    ]];
}

- (void)quick:(UISegmentedControl *)seg {
    NSCalendar *cal = NSCalendar.currentCalendar;
    NSDate *now = [NSDate date];
    NSDate *a = now, *b = now;
    switch (seg.selectedSegmentIndex) {
        case 1: a = b = [cal dateByAddingUnit:NSCalendarUnitDay value:-1 toDate:now options:0]; break;
        case 2: a = [cal dateByAddingUnit:NSCalendarUnitDay value:-6 toDate:now options:0]; break;
        case 3: { NSDateComponents *c = [cal components:NSCalendarUnitYear | NSCalendarUnitMonth fromDate:now]; c.day = 1; a = [cal dateFromComponents:c]; break; }
    }
    [self.from setDate:a animated:YES];
    [self.to setDate:b animated:YES];
}

- (void)go {
    NSDateFormatter *f = [NSDateFormatter new];
    f.dateFormat = @"yyyy-MM-dd";
    f.locale = [NSLocale localeWithLocaleIdentifier:@"en_US_POSIX"];
    NSDate *a = self.from.date, *b = self.to.date;
    if ([a compare:b] == NSOrderedDescending) { NSDate *t = a; a = b; b = t; }
    NSURLComponents *c = [NSURLComponents componentsWithString:@"autopurge://find"];
    NSMutableArray *items = [NSMutableArray arrayWithArray:@[[NSURLQueryItem queryItemWithName:@"from" value:[f stringFromDate:a]],
                                                             [NSURLQueryItem queryItemWithName:@"to" value:[f stringFromDate:b]]]];
    if (self.collection) {
        [items addObject:[NSURLQueryItem queryItemWithName:@"album" value:self.collection.localIdentifier]];
        [items addObject:[NSURLQueryItem queryItemWithName:@"name" value:self.collection.localizedTitle ?: @"Album"]];
    }
    c.queryItems = items;
    NSURL *url = c.URL;
    [self dismissViewControllerAnimated:YES completion:^{
        [UIApplication.sharedApplication openURL:url options:@{} completionHandler:nil];
    }];
}

@end

@interface APFloatTarget : NSObject
@end
@implementation APFloatTarget
+ (void)tap:(UIButton *)b {
    PHAssetCollection *col = nil;
    @try { col = APCurrentCollection(); } @catch (NSException *e) {}
    APDateSheet *sheet = [APDateSheet new];
    sheet.collection = col;
    UISheetPresentationController *sp = sheet.sheetPresentationController;
    sp.detents = @[UISheetPresentationControllerDetent.mediumDetent];
    sp.prefersGrabberVisible = YES;
    [APTopVC() presentViewController:sheet animated:YES completion:nil];
}
+ (void)drag:(UIPanGestureRecognizer *)g {
    UIView *v = g.view;
    UIView *sv = v.superview;
    CGPoint t = [g translationInView:sv];
    CGPoint c = CGPointMake(v.center.x + t.x, v.center.y + t.y);
    CGFloat r = v.bounds.size.width / 2;
    UIEdgeInsets in = sv.safeAreaInsets;
    c.x = MAX(r + 6, MIN(sv.bounds.size.width - r - 6, c.x));
    c.y = MAX(in.top + r + 6, MIN(sv.bounds.size.height - in.bottom - r - 6, c.y));
    v.center = c;
    [g setTranslation:CGPointZero inView:sv];
    if (g.state == UIGestureRecognizerStateEnded) {
        // hut ve canh gan nhat
        CGFloat x = c.x < sv.bounds.size.width / 2 ? r + 10 : sv.bounds.size.width - r - 10;
        [UIView animateWithDuration:0.25 animations:^{ v.center = CGPointMake(x, c.y); }];
        [[NSUserDefaults standardUserDefaults] setObject:NSStringFromCGPoint(CGPointMake(x, c.y)) forKey:@"APFloatCenter"];
    }
}
@end

static void APEnsureButton(void) {
    UIWindow *w = APKeyWindow();
    if (!w) return;
    UIView *old = [w viewWithTag:kAPButtonTag];
    BOOL want = YES;
    @try { want = [[APCleaner prefs] boolForKey:@"findButton"]; } @catch (NSException *e) {}
    if (!want) { [old removeFromSuperview]; return; }
    if (old) { [w bringSubviewToFront:old]; return; }

    UIButton *b = [UIButton buttonWithType:UIButtonTypeSystem];
    b.tag = kAPButtonTag;
    b.frame = CGRectMake(0, 0, 50, 50);
    b.layer.cornerRadius = 25;
    b.backgroundColor = [UIColor.systemBackgroundColor colorWithAlphaComponent:0.92];
    b.layer.shadowColor = UIColor.blackColor.CGColor;
    b.layer.shadowOpacity = 0.25;
    b.layer.shadowRadius = 6;
    b.layer.shadowOffset = CGSizeMake(0, 2);
    UIImageSymbolConfiguration *cfg = [UIImageSymbolConfiguration configurationWithPointSize:20 weight:UIImageSymbolWeightSemibold];
    [b setImage:[UIImage systemImageNamed:@"calendar.badge.clock" withConfiguration:cfg] forState:UIControlStateNormal];
    b.tintColor = UIColor.systemIndigoColor;
    [b addTarget:APFloatTarget.class action:@selector(tap:) forControlEvents:UIControlEventTouchUpInside];
    [b addGestureRecognizer:[[UIPanGestureRecognizer alloc] initWithTarget:APFloatTarget.class action:@selector(drag:)]];

    NSString *saved = [[NSUserDefaults standardUserDefaults] stringForKey:@"APFloatCenter"];
    CGPoint c = saved ? CGPointFromString(saved) : CGPointMake(w.bounds.size.width - 35, w.bounds.size.height - 170);
    c.x = MAX(31, MIN(w.bounds.size.width - 31, c.x));
    c.y = MAX(80, MIN(w.bounds.size.height - 110, c.y));
    b.center = c;
    [w addSubview:b];
}

#pragma mark - SpringBoard: chuyen HEIC -> JPEG cho AutoPurge (app AutoPurge khong duoc dung phan cung giai ma)

#define AP_CONVERT_DIR @"/var/mobile/Library/AutoPurge/convert"

static void APConvertAll(void) {
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
        @autoreleasepool {
            @try {
                NSFileManager *fm = NSFileManager.defaultManager;
                for (NSString *f in [fm contentsOfDirectoryAtPath:AP_CONVERT_DIR error:nil]) {
                    NSString *ext = f.pathExtension.lowercaseString;
                    if ([ext isEqualToString:@"jpg"] || [ext isEqualToString:@"tmp"]) continue;
                    NSString *inPath = [AP_CONVERT_DIR stringByAppendingPathComponent:f];
                    NSString *outPath = [[inPath stringByDeletingPathExtension] stringByAppendingPathExtension:@"jpg"];
                    if ([fm fileExistsAtPath:outPath]) continue;
                    @autoreleasepool {
                        CGImageSourceRef src = CGImageSourceCreateWithURL((__bridge CFURLRef)[NSURL fileURLWithPath:inPath], NULL);
                        if (!src) continue;
                        NSString *tmp = [outPath stringByAppendingString:@".tmp"];
                        CGImageDestinationRef dst = CGImageDestinationCreateWithURL((__bridge CFURLRef)[NSURL fileURLWithPath:tmp],
                                                                                   CFSTR("public.jpeg"), 1, NULL);
                        if (dst) {
                            // giu nguyen do phan giai, huong xoay, EXIF
                            CGImageDestinationAddImageFromSource(dst, src, 0,
                                (__bridge CFDictionaryRef)@{(id)kCGImageDestinationLossyCompressionQuality: @0.92});
                            BOOL ok = CGImageDestinationFinalize(dst);
                            CFRelease(dst);
                            if (ok) [fm moveItemAtPath:tmp toPath:outPath error:nil];
                            else [fm removeItemAtPath:tmp error:nil];
                        }
                        CFRelease(src);
                    }
                }
            } @catch (NSException *e) {
                NSLog(@"[AutoPurge] convert error %@", e);
            }
            CFNotificationCenterPostNotification(CFNotificationCenterGetDarwinNotifyCenter(),
                                                 CFSTR("com.xxhtpn.autopurge.converted"), NULL, NULL, true);
        }
    });
}

static void APConvertRequested(CFNotificationCenterRef c, void *o, CFStringRef n, const void *obj, CFDictionaryRef info) {
    APConvertAll();
}

%ctor {
    if ([NSBundle.mainBundle.bundleIdentifier isEqualToString:@"com.apple.springboard"]) {
        // SpringBoard chi lam viec chuyen anh, khong dung gi khac
        CFNotificationCenterAddObserver(CFNotificationCenterGetDarwinNotifyCenter(), NULL, APConvertRequested,
                                        CFSTR("com.xxhtpn.autopurge.convert"), NULL, CFNotificationSuspensionBehaviorDeliverImmediately);
        return;
    }
    [[NSNotificationCenter defaultCenter] addObserverForName:UIApplicationDidBecomeActiveNotification
                                                      object:nil
                                                       queue:[NSOperationQueue mainQueue]
                                                  usingBlock:^(NSNotification *n) {
        // doi Photos load xong giao dien
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.5 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
            APMaybeRun();
            @try { APEnsureButton(); } @catch (NSException *e) {}
        });
    }];
}
