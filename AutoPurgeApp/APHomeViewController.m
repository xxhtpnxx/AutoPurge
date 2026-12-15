#import "APHomeViewController.h"
#import "APPickerViewController.h"
#import "APCleaner.h"
#import "APDupFinder.h"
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
                                                                subtitle:@"Tự dọn · Ảnh trùng · Khoảng ngày · Thư mục"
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
            @{@"footer": @"Mỗi nhóm tự giữ lại 1 ảnh tốt nhất (Yêu thích → nét nhất → cũ nhất), các ảnh còn lại được tick sẵn. Lần quét sau nhanh hơn nhờ bộ nhớ đệm.",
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
              APNavRow(@"Mã nguồn", @"chevron.left.forwardslash.chevron.right", C(28, 28, 30), ^NSString *{ return @"GitHub"; }, ^(UIViewController *from) {
                  [UIApplication.sharedApplication openURL:[NSURL URLWithString:@"https://github.com/xxhtpnxx/AutoPurge"] options:@{} completionHandler:nil];
              }),
          ]},
    ];
}

@end
