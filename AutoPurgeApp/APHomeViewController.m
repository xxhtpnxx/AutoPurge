#import "APHomeViewController.h"
#import "APPickerViewController.h"
#import "APCleaner.h"
#import "APDupFinder.h"
#import "APAlbumListViewController.h"
#import "APDiag.h"
#import <Photos/Photos.h>

#define C(r, g, b) [UIColor colorWithRed:(r) / 255.0 green:(g) / 255.0 blue:(b) / 255.0 alpha:1]

static NSString *APDays(NSInteger d) { return d > 0 ? [NSString stringWithFormat:@"%ldn", (long)d] : @"tắt"; }

@implementation APHomeViewController

- (instancetype)init {
    self = [super initWithTitle:@"AutoPurge"];
    if (self) self.navigationItem.largeTitleDisplayMode = UINavigationItemLargeTitleDisplayModeNever;
    return self;
}

- (void)viewDidLoad {
    [super viewDidLoad];

    NSString *ver = [NSBundle.mainBundle objectForInfoDictionaryKey:@"CFBundleShortVersionString"] ?: @"";
    UIImage *icon = [UIImage imageNamed:@"AppIcon60x60"] ?: APIconImage(@"photo.on.rectangle", UIColor.systemOrangeColor);
    NSString *foot = [NSString stringWithFormat:@"%@ · iOS %@ · v%@", UIDevice.currentDevice.model, UIDevice.currentDevice.systemVersion, ver];
    self.tableView.tableHeaderView = [[APHeaderView alloc] initWithTitle:@"AutoPurge"
                                                                subtitle:@"Tự dọn · Tìm theo ngày · Ảnh trùng · Thư mục"
                                                                  footer:foot
                                                                    icon:icon];
    [self buildSections];

    [PHPhotoLibrary requestAuthorizationForAccessLevel:PHAccessLevelReadWrite handler:^(PHAuthorizationStatus st) {
        if (st != PHAuthorizationStatusAuthorized) dispatch_async(dispatch_get_main_queue(), ^{
            [self alert:@"Cần quyền Ảnh" message:@"Vào Cài đặt › Quyền riêng tư › Ảnh › AutoPurge và chọn \"Tất cả ảnh\"."];
        });
    }];
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    UIView *h = self.tableView.tableHeaderView;
    if (h && fabs(h.frame.size.width - self.tableView.bounds.size.width) > 0.5) {
        h.frame = CGRectMake(0, 0, self.tableView.bounds.size.width, 196);
        self.tableView.tableHeaderView = h;
    }
}

- (void)openPicker:(NSString *)title loader:(NSArray<PHAsset *> *(^)(void))loader from:(UIViewController *)from {
    APPickerViewController *p = [[APPickerViewController alloc] initWithTitle:title loader:loader];
    [from.navigationController pushViewController:p animated:YES];
}

- (APFormViewController *)findForm {
    NSUserDefaults *d = [APCleaner prefs];
    APFormViewController *f = [[APFormViewController alloc] initWithTitle:@"Tìm ảnh theo ngày"];
    __weak APFormViewController *wf = f;
    __weak typeof(self) ws = self;
    f.sections = @[
        @{@"header": @"Tìm trong",
          @"rows": @[APNavRow(@"Album", @"rectangle.stack.fill", UIColor.systemBlueColor, ^NSString *{
                         return [d stringForKey:@"findAlbumName"] ?: @"Tất cả ảnh";
                     }, ^(UIViewController *from) {
                         [from.navigationController pushViewController:[APAlbumListViewController new] animated:YES];
                     })]},
        @{@"header": @"Ngày", @"footer": @"Tìm một ngày: để \"Từ ngày\" và \"Đến ngày\" giống nhau.",
          @"rows": @[APDateRow(@"findFrom", @"Từ ngày"),
                     APDateRow(@"findTo", @"Đến ngày"),
                     APActionRow(@"Chọn nhanh: hôm nay, hôm qua, tháng này…", NO, ^(UIViewController *x) {
                         UIAlertController *a = [UIAlertController alertControllerWithTitle:@"Chọn nhanh" message:nil preferredStyle:UIAlertControllerStyleActionSheet];
                         NSCalendar *cal = NSCalendar.currentCalendar;
                         NSDate *now = [NSDate date];
                         void (^set)(NSDate *, NSDate *) = ^(NSDate *a1, NSDate *b1) {
                             [d setObject:a1 forKey:@"findFrom"]; [d setObject:b1 forKey:@"findTo"]; [wf.tableView reloadData];
                         };
                         [a addAction:[UIAlertAction actionWithTitle:@"Hôm nay" style:UIAlertActionStyleDefault handler:^(UIAlertAction *z) { set(now, now); }]];
                         [a addAction:[UIAlertAction actionWithTitle:@"Hôm qua" style:UIAlertActionStyleDefault handler:^(UIAlertAction *z) {
                             NSDate *y = [cal dateByAddingUnit:NSCalendarUnitDay value:-1 toDate:now options:0]; set(y, y); }]];
                         [a addAction:[UIAlertAction actionWithTitle:@"7 ngày qua" style:UIAlertActionStyleDefault handler:^(UIAlertAction *z) {
                             set([cal dateByAddingUnit:NSCalendarUnitDay value:-6 toDate:now options:0], now); }]];
                         [a addAction:[UIAlertAction actionWithTitle:@"Tháng này" style:UIAlertActionStyleDefault handler:^(UIAlertAction *z) {
                             NSDateComponents *c = [cal components:NSCalendarUnitYear | NSCalendarUnitMonth fromDate:now]; c.day = 1;
                             set([cal dateFromComponents:c], now); }]];
                         [a addAction:[UIAlertAction actionWithTitle:@"Tháng trước" style:UIAlertActionStyleDefault handler:^(UIAlertAction *z) {
                             NSDateComponents *c = [cal components:NSCalendarUnitYear | NSCalendarUnitMonth fromDate:now]; c.day = 1;
                             NSDate *first = [cal dateFromComponents:c];
                             set([cal dateByAddingUnit:NSCalendarUnitMonth value:-1 toDate:first options:0], [cal dateByAddingUnit:NSCalendarUnitDay value:-1 toDate:first options:0]); }]];
                         [a addAction:[UIAlertAction actionWithTitle:@"Năm nay" style:UIAlertActionStyleDefault handler:^(UIAlertAction *z) {
                             NSDateComponents *c = [cal components:NSCalendarUnitYear fromDate:now]; c.month = 1; c.day = 1;
                             set([cal dateFromComponents:c], now); }]];
                         [a addAction:[UIAlertAction actionWithTitle:@"Huỷ" style:UIAlertActionStyleCancel handler:nil]];
                         a.popoverPresentationController.sourceView = x.view;
                         [x presentViewController:a animated:YES completion:nil];
                     })]},
        @{@"header": @"Loại",
          @"rows": @[APSegmentRow(@"findKind", @[@"Tất cả", @"Ảnh", @"Chụp MH", @"Video"])]},
        @{@"footer": @"Kết quả gom theo ngày (hoặc theo thư mục). Bấm để tick, giữ lâu để xem lớn, rồi Chia sẻ hoặc Xoá.",
          @"rows": @[APActionRow(@"🔍  Tìm ảnh", NO, ^(UIViewController *x) { [ws runFindFrom:x]; })]},
        @{@"header": @"Trong app Ảnh", @"footer": @"Hiện nút 📅 nổi trong app Ảnh (kéo để di chuyển). Bấm vào để chọn ngày, AutoPurge sẽ mở kết quả của album bạn đang xem.",
          @"rows": @[APSwitchRow(@"findButton", @"Nút 📅 tìm theo ngày", @"calendar.badge.clock", UIColor.systemIndigoColor)]},
    ];
    return f;
}

- (void)runFindFrom:(UIViewController *)from {
    NSUserDefaults *d = [APCleaner prefs];
    NSDate *a = [d objectForKey:@"findFrom"], *b = [d objectForKey:@"findTo"];
    if ([a compare:b] == NSOrderedDescending) { NSDate *t = a; a = b; b = t; } // nguoc thi tu dao
    NSString *album = [d stringForKey:@"findAlbumID"] ?: @"";
    NSInteger kind = [d integerForKey:@"findKind"];
    NSDateFormatter *f = [NSDateFormatter new];
    f.dateFormat = @"dd/MM";
    NSString *title = [NSCalendar.currentCalendar isDate:a inSameDayAsDate:b] ? [f stringFromDate:a]
                                                                             : [NSString stringWithFormat:@"%@–%@", [f stringFromDate:a], [f stringFromDate:b]];
    APPickerViewController *p = [[APPickerViewController alloc] initWithTitle:title loader:^NSArray<PHAsset *> *{
        return [APCleaner findInAlbum:album from:a to:b type:kind];
    }];
    p.browseMode = YES;
    p.albumID = album;
    [from.navigationController pushViewController:p animated:YES];
}

- (void)openFindAlbum:(NSString *)albumID name:(NSString *)name from:(NSDate *)from to:(NSDate *)to run:(BOOL)run {
    NSUserDefaults *d = [APCleaner prefs];
    [d setObject:albumID ?: @"" forKey:@"findAlbumID"];
    [d setObject:name.length ? name : @"Tất cả ảnh" forKey:@"findAlbumName"];
    if (from) [d setObject:from forKey:@"findFrom"];
    if (to) [d setObject:to forKey:@"findTo"];
    [self dismissViewControllerAnimated:NO completion:nil];
    [self.navigationController popToRootViewControllerAnimated:NO];
    APFormViewController *f = [self findForm];
    [self.navigationController pushViewController:f animated:NO];
    if (run) [self runFindFrom:f];
}

- (void)buildSections {
    __weak typeof(self) ws = self;
    NSUserDefaults *d = [APCleaner prefs];

    // --- trang con ---
    APActionBlock rules = ^(UIViewController *from) {
        APFormViewController *f = [[APFormViewController alloc] initWithTitle:@"Quy tắc tự dọn"];
        f.sections = @[
            @{@"header": @"Xoá khi cũ hơn", @"footer": @"Đặt 0 để tắt. Ảnh chụp màn hình dùng quy tắc riêng; nếu tắt thì theo quy tắc ảnh thường.",
              @"rows": @[APStepperRow(@"screenshotDays", @"Ảnh chụp màn hình", 0, 365, 1, @"ngày"),
                         APStepperRow(@"photoDays", @"Ảnh thường", 0, 3650, 30, @"ngày"),
                         APStepperRow(@"videoDays", @"Video", 0, 3650, 30, @"ngày")]},
        ];
        [from.navigationController pushViewController:f animated:YES];
    };

    APActionBlock autoClean = ^(UIViewController *from) {
        APFormViewController *f = [[APFormViewController alloc] initWithTitle:@"Tự dọn khi mở Ảnh"];
        f.sections = @[
            @{@"footer": @"Khi bạn mở app Ảnh, AutoPurge tự xoá các mục hết hạn theo Quy tắc tự dọn, tối đa 1 lần mỗi khoảng thời gian bên dưới.",
              @"rows": @[APSwitchRow(@"autoClean", @"Bật tự dọn", nil, nil)]},
            @{@"header": @"Giới hạn",
              @"rows": @[APStepperRow(@"intervalHours", @"Mỗi", 1, 72, 1, @"giờ"),
                         APStepperRow(@"maxPerRun", @"Tối đa mỗi lần", 50, 5000, 50, @"ảnh")]},
        ];
        [from.navigationController pushViewController:f animated:YES];
    };

    APActionBlock protect = ^(UIViewController *from) {
        APFormViewController *f = [[APFormViewController alloc] initWithTitle:@"Bảo vệ"];
        f.sections = @[
            @{@"footer": @"Các mục này không bao giờ bị xoá, kể cả khi quét thủ công.",
              @"rows": @[APSwitchRow(@"skipFavorites", @"Giữ ảnh Yêu thích", @"heart.fill", UIColor.systemPinkColor),
                         APSwitchRow(@"skipHidden", @"Giữ ảnh Ẩn", @"eye.slash.fill", UIColor.systemGrayColor),
                         APTextRow(@"protectedAlbums", @"Album được giữ", @"Nhập tên album, cách nhau bằng dấu phẩy.\nVD: Phòng trọ, Hoá đơn")]},
        ];
        [from.navigationController pushViewController:f animated:YES];
    };

    APActionBlock range = ^(UIViewController *from) {
        APFormViewController *f = [[APFormViewController alloc] initWithTitle:@"Xoá theo khoảng ngày"];
        __weak APFormViewController *wf = f;
        f.sections = @[
            @{@"header": @"Khoảng ngày", @"footer": @"Tính trọn ngày: từ 0:00 ngày bắt đầu đến 23:59 ngày kết thúc.",
              @"rows": @[APDateRow(@"rangeFrom", @"Từ ngày"), APDateRow(@"rangeTo", @"Đến ngày")]},
            @{@"header": @"Loại",
              @"rows": @[APSegmentRow(@"rangeKind", @[@"Tất cả", @"Ảnh", @"Chụp MH", @"Video"])]},
            @{@"footer": @"Sau khi quét, bạn tick chọn theo thư mục hoặc từng ảnh rồi mới xoá.",
              @"rows": @[APActionRow(@"Quét & chọn ảnh", NO, ^(UIViewController *x) {
                  NSDate *a = [d objectForKey:@"rangeFrom"], *b = [d objectForKey:@"rangeTo"];
                  if ([a compare:b] == NSOrderedDescending) { [wf alert:@"Sai khoảng ngày" message:@"\"Từ ngày\" phải trước hoặc bằng \"Đến ngày\"."]; return; }
                  NSInteger kind = [d integerForKey:@"rangeKind"];
                  [ws openPicker:@"Khoảng ngày" loader:^NSArray<PHAsset *> *{ return [APCleaner assetsFrom:a to:b type:kind]; } from:x];
              })]},
        ];
        [from.navigationController pushViewController:f animated:YES];
    };

    APActionBlock dups = ^(UIViewController *from) {
        APFormViewController *f = [[APFormViewController alloc] initWithTitle:@"Tìm ảnh trùng"];
        f.sections = @[
            @{@"header": @"Mức giống", @"footer": @"Y hệt: ảnh lưu lại nhiều lần (cùng kích thước). Rất giống: thêm ảnh nén lại, chụp liên tiếp gần như nhau. Giống: bắt rộng hơn, nên xem kỹ trước khi xoá.",
              @"rows": @[APSegmentRow(@"dupLevel", @[@"Y hệt", @"Rất giống", @"Giống"])]},
            @{@"header": @"Phạm vi quét", @"footer": @"\"Khoảng ngày\" dùng ngày đã chọn ở mục Xoá theo khoảng ngày. Chỉ quét ảnh (không quét video). Ảnh chỉ có trên iCloud sẽ bỏ qua.",
              @"rows": @[APSegmentRow(@"dupScope", @[@"Tất cả", @"30 ngày", @"Khoảng ngày"])]},
            @{@"footer": @"Mỗi nhóm giữ lại ảnh CŨ NHẤT (bản gốc), các ảnh mới hơn được tick sẵn để xoá. Ảnh Yêu thích / album được giữ không bị tick. Lần quét sau nhanh hơn nhờ bộ nhớ đệm.",
              @"rows": @[APActionRow(@"Quét ảnh trùng", NO, ^(UIViewController *x) {
                  NSInteger level = [d integerForKey:@"dupLevel"], scope = [d integerForKey:@"dupScope"];
                  APPickerViewController *p = [[APPickerViewController alloc] initWithTitle:@"Ảnh trùng" groupLoader:^NSDictionary *(void (^progress)(NSUInteger, NSUInteger)) {
                      return [APDupFinder findWithLevel:level scope:scope progress:progress];
                  }];
                  [x.navigationController pushViewController:p animated:YES];
              })]},
        ];
        [from.navigationController pushViewController:f animated:YES];
    };

    self.sections = @[
        @{@"rows": @[APSwitchRow(@"enabled", @"Bật / Tắt toàn bộ AutoPurge", nil, nil)]},
        @{@"header": @"Tính năng",
          @"rows": @[
              APNavRow(@"Dọn ảnh hết hạn", @"sparkles", C(175, 82, 222), nil, ^(UIViewController *from) {
                  [ws openPicker:@"Ảnh hết hạn" loader:^NSArray<PHAsset *> *{ return [APCleaner candidates]; } from:from];
              }),
              APNavRow(@"Tìm ảnh theo ngày", @"magnifyingglass", C(0, 122, 255), ^NSString *{
                  return [d stringForKey:@"findAlbumName"];
              }, ^(UIViewController *from) {
                  [from.navigationController pushViewController:[ws findForm] animated:YES];
              }),
              APNavRow(@"Tìm ảnh trùng", @"square.on.square", C(0, 199, 190), nil, dups),
              APNavRow(@"Xoá theo khoảng ngày", @"calendar", C(255, 59, 48), nil, range),
              APNavRow(@"Quy tắc tự dọn", @"clock.arrow.circlepath", C(255, 149, 0), ^NSString *{
                  return [NSString stringWithFormat:@"MH %@ · Ảnh %@ · Video %@", APDays([d integerForKey:@"screenshotDays"]),
                          APDays([d integerForKey:@"photoDays"]), APDays([d integerForKey:@"videoDays"])];
              }, rules),
              APNavRow(@"Tự dọn khi mở Ảnh", @"bolt.fill", C(255, 204, 0), ^NSString *{
                  return [d boolForKey:@"autoClean"] ? @"Bật" : @"Tắt";
              }, autoClean),
              APNavRow(@"Bảo vệ", @"shield.lefthalf.filled", C(52, 199, 89), nil, protect),
          ]},
        @{@"header": @"Thông tin",
          @"rows": @[
              APInfoRow(@"Đã dọn", @"trash.fill", C(88, 86, 214), ^NSString *{
                  return [NSString stringWithFormat:@"%ld mục", (long)[d integerForKey:@"totalDeleted"]];
              }),
              APNavRow(@"Chẩn đoán GPU", @"stethoscope", C(255, 45, 85), nil, ^(UIViewController *from) {
                  dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
                      NSString *r = APDiagnostics();
                      dispatch_async(dispatch_get_main_queue(), ^{
                          UIAlertController *a = [UIAlertController alertControllerWithTitle:@"Chẩn đoán" message:r preferredStyle:UIAlertControllerStyleAlert];
                          [a addAction:[UIAlertAction actionWithTitle:@"Sao chép" style:UIAlertActionStyleDefault handler:^(UIAlertAction *x) { UIPasteboard.generalPasteboard.string = r; }]];
                          [a addAction:[UIAlertAction actionWithTitle:@"Đóng" style:UIAlertActionStyleCancel handler:nil]];
                          [from presentViewController:a animated:YES completion:nil];
                      });
                  });
              }),
              APNavRow(@"Mã nguồn", @"chevron.left.forwardslash.chevron.right", C(28, 28, 30), ^NSString *{ return @"GitHub"; }, ^(UIViewController *from) {
                  [UIApplication.sharedApplication openURL:[NSURL URLWithString:@"https://github.com/xxhtpnxx/AutoPurge"] options:@{} completionHandler:nil];
              }),
          ]},
    ];
}

@end
