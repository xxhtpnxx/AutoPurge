#import "APRootViewController.h"
#import "APCleaner.h"
#import <Photos/Photos.h>

typedef NS_ENUM(NSInteger, APRowType) { APRowSwitch, APRowStepper, APRowText, APRowScan, APRowDelete, APRowDate, APRowKind, APRowRangeScan, APRowRangeDelete };

#define AP_RANGE_SECTION 4

@interface APRootViewController ()
@property (nonatomic, strong) NSArray<NSDictionary *> *sections;
@property (nonatomic, strong) NSArray<PHAsset *> *pending;
@property (nonatomic, assign) BOOL scanning;
@property (nonatomic, strong) NSDate *rangeFrom;
@property (nonatomic, strong) NSDate *rangeTo;
@property (nonatomic, assign) NSInteger rangeKind;
@property (nonatomic, strong) NSArray<PHAsset *> *rangePending;
@property (nonatomic, assign) BOOL rangeScanning;
@end

@implementation APRootViewController

static NSDictionary *SW(NSString *k, NSString *t) { return @{@"type": @(APRowSwitch), @"key": k, @"title": t}; }
static NSDictionary *ST(NSString *k, NSString *t, double min, double max, double step, NSString *unit) {
    return @{@"type": @(APRowStepper), @"key": k, @"title": t, @"min": @(min), @"max": @(max), @"step": @(step), @"unit": unit};
}

- (instancetype)init {
    return [super initWithStyle:UITableViewStyleInsetGrouped];
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"AutoPurge";
    self.sections = @[
        @{@"header": @"Chung", @"footer": @"Tự dọn chạy khi bạn mở app Ảnh, tối đa 1 lần mỗi khoảng thời gian đã chọn.",
          @"rows": @[SW(@"enabled", @"Bật AutoPurge"),
                     SW(@"autoClean", @"Tự dọn khi mở Ảnh"),
                     ST(@"intervalHours", @"Mỗi", 1, 72, 1, @"giờ")]},
        @{@"header": @"Xoá khi cũ hơn (0 = tắt)",
          @"rows": @[ST(@"screenshotDays", @"Ảnh chụp màn hình", 0, 365, 1, @"ngày"),
                     ST(@"photoDays", @"Ảnh thường", 0, 3650, 30, @"ngày"),
                     ST(@"videoDays", @"Video", 0, 3650, 30, @"ngày")]},
        @{@"header": @"Bảo vệ", @"footer": @"Ảnh bị xoá nằm trong \"Đã xoá gần đây\" 30 ngày, có thể khôi phục.",
          @"rows": @[SW(@"skipFavorites", @"Giữ ảnh Yêu thích"),
                     SW(@"skipHidden", @"Giữ ảnh Ẩn"),
                     @{@"type": @(APRowText), @"key": @"protectedAlbums", @"title": @"Album được giữ"},
                     ST(@"maxPerRun", @"Tối đa mỗi lần tự dọn", 50, 5000, 50, @"ảnh")]},
        @{@"header": @"Dọn ngay",
          @"rows": @[@{@"type": @(APRowScan)}, @{@"type": @(APRowDelete)}]},
        @{@"header": @"Xoá theo khoảng ngày", @"footer": @"Tính trọn ngày (từ 0:00 ngày bắt đầu đến 23:59 ngày kết thúc). Vẫn giữ ảnh Yêu thích / Ẩn / album được giữ nếu đã bật.",
          @"rows": @[@{@"type": @(APRowDate), @"key": @"from", @"title": @"Từ ngày"},
                     @{@"type": @(APRowDate), @"key": @"to", @"title": @"Đến ngày"},
                     @{@"type": @(APRowKind)},
                     @{@"type": @(APRowRangeScan)},
                     @{@"type": @(APRowRangeDelete)}]},
    ];
    NSDate *today = [NSDate date];
    self.rangeTo = today;
    self.rangeFrom = [today dateByAddingTimeInterval:-30 * 86400.0];

    [PHPhotoLibrary requestAuthorizationForAccessLevel:PHAccessLevelReadWrite handler:^(PHAuthorizationStatus status) {
        if (status != PHAuthorizationStatusAuthorized) {
            dispatch_async(dispatch_get_main_queue(), ^{
                [self alert:@"Cần quyền Ảnh" msg:@"Vào Cài đặt > Quyền riêng tư > Ảnh > AutoPurge và chọn \"Tất cả ảnh\"."];
            });
        }
    }];
}

#pragma mark - helpers

- (NSDictionary *)rowAt:(NSIndexPath *)ip { return self.sections[ip.section][@"rows"][ip.row]; }

- (NSString *)valueText:(NSDictionary *)row {
    NSInteger v = [[APCleaner prefs] integerForKey:row[@"key"]];
    if (v == 0 && [row[@"unit"] isEqualToString:@"ngày"]) return @"Tắt";
    return [NSString stringWithFormat:@"%ld %@", (long)v, row[@"unit"]];
}

- (void)alert:(NSString *)title msg:(NSString *)msg {
    UIAlertController *a = [UIAlertController alertControllerWithTitle:title message:msg preferredStyle:UIAlertControllerStyleAlert];
    [a addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleDefault handler:nil]];
    [self presentViewController:a animated:YES completion:nil];
}

- (void)settingsChanged {
    [[APCleaner prefs] synchronize];
    self.pending = nil; // quy tac doi -> phai quet lai
    self.rangePending = nil;
    [self.tableView reloadSections:[NSIndexSet indexSetWithIndex:3] withRowAnimation:UITableViewRowAnimationNone];
    [self reloadRange];
}

#pragma mark - table

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tv { return self.sections.count; }
- (NSInteger)tableView:(UITableView *)tv numberOfRowsInSection:(NSInteger)s { return [self.sections[s][@"rows"] count]; }
- (NSString *)tableView:(UITableView *)tv titleForHeaderInSection:(NSInteger)s { return self.sections[s][@"header"]; }
- (NSString *)tableView:(UITableView *)tv titleForFooterInSection:(NSInteger)s { return self.sections[s][@"footer"]; }

- (UITableViewCell *)tableView:(UITableView *)tv cellForRowAtIndexPath:(NSIndexPath *)ip {
    UITableViewCell *cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleValue1 reuseIdentifier:nil];
    NSDictionary *row = [self rowAt:ip];
    NSUserDefaults *d = [APCleaner prefs];
    NSInteger tag = ip.section * 100 + ip.row;
    cell.selectionStyle = UITableViewCellSelectionStyleNone;

    switch ([row[@"type"] integerValue]) {
        case APRowSwitch: {
            cell.textLabel.text = row[@"title"];
            UISwitch *sw = [UISwitch new];
            sw.on = [d boolForKey:row[@"key"]];
            sw.tag = tag;
            [sw addTarget:self action:@selector(switchChanged:) forControlEvents:UIControlEventValueChanged];
            cell.accessoryView = sw;
            break;
        }
        case APRowStepper: {
            cell.textLabel.text = row[@"title"];
            cell.detailTextLabel.text = [self valueText:row];
            UIStepper *st = [UIStepper new];
            st.minimumValue = [row[@"min"] doubleValue];
            st.maximumValue = [row[@"max"] doubleValue];
            st.stepValue = [row[@"step"] doubleValue];
            st.value = [d integerForKey:row[@"key"]];
            st.tag = tag;
            [st addTarget:self action:@selector(stepperChanged:) forControlEvents:UIControlEventValueChanged];
            cell.accessoryView = st;
            break;
        }
        case APRowText: {
            cell.textLabel.text = row[@"title"];
            NSString *v = [d stringForKey:row[@"key"]];
            cell.detailTextLabel.text = v.length ? v : @"Không có";
            cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
            cell.selectionStyle = UITableViewCellSelectionStyleDefault;
            break;
        }
        case APRowScan: {
            cell.textLabel.text = self.scanning ? @"Đang quét…" : @"Quét ảnh hết hạn";
            cell.textLabel.textColor = self.view.tintColor;
            if (self.pending) cell.detailTextLabel.text = [NSString stringWithFormat:@"%lu mục", (unsigned long)self.pending.count];
            cell.selectionStyle = UITableViewCellSelectionStyleDefault;
            break;
        }
        case APRowDelete: {
            BOOL can = self.pending.count > 0;
            cell.textLabel.text = can ? [NSString stringWithFormat:@"Xoá %lu mục", (unsigned long)self.pending.count] : @"Xoá (quét trước)";
            cell.textLabel.textColor = can ? UIColor.systemRedColor : UIColor.secondaryLabelColor;
            cell.selectionStyle = can ? UITableViewCellSelectionStyleDefault : UITableViewCellSelectionStyleNone;
            break;
        }
        case APRowDate: {
            cell.textLabel.text = row[@"title"];
            UIDatePicker *dp = [UIDatePicker new];
            dp.datePickerMode = UIDatePickerModeDate;
            dp.preferredDatePickerStyle = UIDatePickerStyleCompact;
            dp.maximumDate = [NSDate date];
            dp.date = [row[@"key"] isEqualToString:@"from"] ? self.rangeFrom : self.rangeTo;
            dp.tag = [row[@"key"] isEqualToString:@"from"] ? 0 : 1;
            [dp addTarget:self action:@selector(dateChanged:) forControlEvents:UIControlEventValueChanged];
            [dp sizeToFit];
            cell.accessoryView = dp;
            break;
        }
        case APRowKind: {
            UISegmentedControl *seg = [[UISegmentedControl alloc] initWithItems:@[@"Tất cả", @"Ảnh", @"Chụp MH", @"Video"]];
            seg.selectedSegmentIndex = self.rangeKind;
            [seg addTarget:self action:@selector(kindChanged:) forControlEvents:UIControlEventValueChanged];
            seg.translatesAutoresizingMaskIntoConstraints = NO;
            [cell.contentView addSubview:seg];
            [NSLayoutConstraint activateConstraints:@[
                [seg.leadingAnchor constraintEqualToAnchor:cell.contentView.layoutMarginsGuide.leadingAnchor],
                [seg.trailingAnchor constraintEqualToAnchor:cell.contentView.layoutMarginsGuide.trailingAnchor],
                [seg.topAnchor constraintEqualToAnchor:cell.contentView.topAnchor constant:8],
                [seg.bottomAnchor constraintEqualToAnchor:cell.contentView.bottomAnchor constant:-8],
            ]];
            break;
        }
        case APRowRangeScan: {
            cell.textLabel.text = self.rangeScanning ? @"Đang quét…" : @"Quét khoảng ngày";
            cell.textLabel.textColor = self.view.tintColor;
            if (self.rangePending) cell.detailTextLabel.text = [NSString stringWithFormat:@"%lu mục", (unsigned long)self.rangePending.count];
            cell.selectionStyle = UITableViewCellSelectionStyleDefault;
            break;
        }
        case APRowRangeDelete: {
            BOOL can = self.rangePending.count > 0;
            cell.textLabel.text = can ? [NSString stringWithFormat:@"Xoá %lu mục trong khoảng", (unsigned long)self.rangePending.count] : @"Xoá (quét trước)";
            cell.textLabel.textColor = can ? UIColor.systemRedColor : UIColor.secondaryLabelColor;
            cell.selectionStyle = can ? UITableViewCellSelectionStyleDefault : UITableViewCellSelectionStyleNone;
            break;
        }
    }
    return cell;
}

- (void)tableView:(UITableView *)tv didSelectRowAtIndexPath:(NSIndexPath *)ip {
    [tv deselectRowAtIndexPath:ip animated:YES];
    switch ([[self rowAt:ip][@"type"] integerValue]) {
        case APRowText: [self editAlbums]; break;
        case APRowScan: [self scan]; break;
        case APRowDelete: [self confirmDelete]; break;
        case APRowRangeScan: [self rangeScan]; break;
        case APRowRangeDelete: [self confirmRangeDelete]; break;
        default: break;
    }
}

#pragma mark - actions

- (void)reloadRange {
    [self.tableView reloadSections:[NSIndexSet indexSetWithIndex:AP_RANGE_SECTION] withRowAnimation:UITableViewRowAnimationNone];
}

- (void)dateChanged:(UIDatePicker *)dp {
    if (dp.tag == 0) self.rangeFrom = dp.date; else self.rangeTo = dp.date;
    self.rangePending = nil;
    // reload hang nut, khong reload hang date picker dang mo
    [self.tableView reloadRowsAtIndexPaths:@[[NSIndexPath indexPathForRow:3 inSection:AP_RANGE_SECTION],
                                             [NSIndexPath indexPathForRow:4 inSection:AP_RANGE_SECTION]]
                          withRowAnimation:UITableViewRowAnimationNone];
}

- (void)kindChanged:(UISegmentedControl *)seg {
    self.rangeKind = seg.selectedSegmentIndex;
    self.rangePending = nil;
    [self.tableView reloadRowsAtIndexPaths:@[[NSIndexPath indexPathForRow:3 inSection:AP_RANGE_SECTION],
                                             [NSIndexPath indexPathForRow:4 inSection:AP_RANGE_SECTION]]
                          withRowAnimation:UITableViewRowAnimationNone];
}

- (void)rangeScan {
    if (self.rangeScanning) return;
    if ([self.rangeFrom compare:self.rangeTo] == NSOrderedDescending) {
        [self alert:@"Sai khoảng ngày" msg:@"\"Từ ngày\" phải trước hoặc bằng \"Đến ngày\"."];
        return;
    }
    self.rangeScanning = YES;
    [self reloadRange];
    NSDate *from = self.rangeFrom, *to = self.rangeTo;
    NSInteger kind = self.rangeKind;
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
        NSArray *list = [APCleaner assetsFrom:from to:to type:kind];
        dispatch_async(dispatch_get_main_queue(), ^{
            self.rangeScanning = NO;
            self.rangePending = list;
            [self reloadRange];
        });
    });
}

- (void)confirmRangeDelete {
    NSArray *list = self.rangePending;
    if (!list.count) return;
    NSDateFormatter *f = [NSDateFormatter new];
    f.dateFormat = @"dd/MM/yyyy";
    NSString *msg = [NSString stringWithFormat:@"Xoá %lu mục từ %@ đến %@? Chúng sẽ vào \"Đã xoá gần đây\".",
                     (unsigned long)list.count, [f stringFromDate:self.rangeFrom], [f stringFromDate:self.rangeTo]];
    UIAlertController *a = [UIAlertController alertControllerWithTitle:@"Xác nhận" message:msg preferredStyle:UIAlertControllerStyleAlert];
    [a addAction:[UIAlertAction actionWithTitle:@"Huỷ" style:UIAlertActionStyleCancel handler:nil]];
    [a addAction:[UIAlertAction actionWithTitle:@"Xoá" style:UIAlertActionStyleDestructive handler:^(UIAlertAction *x) {
        [APCleaner deleteAssets:list completion:^(BOOL ok, NSError *err) {
            dispatch_async(dispatch_get_main_queue(), ^{
                self.rangePending = nil;
                [self reloadRange];
                if (ok) [self alert:@"Xong" msg:[NSString stringWithFormat:@"Đã xoá %lu mục.", (unsigned long)list.count]];
                else if (err) [self alert:@"Lỗi" msg:err.localizedDescription];
            });
        }];
    }]];
    [self presentViewController:a animated:YES completion:nil];
}

- (void)switchChanged:(UISwitch *)sw {
    NSDictionary *row = [self rowAt:[NSIndexPath indexPathForRow:sw.tag % 100 inSection:sw.tag / 100]];
    [[APCleaner prefs] setBool:sw.on forKey:row[@"key"]];
    [self settingsChanged];
}

- (void)stepperChanged:(UIStepper *)st {
    NSIndexPath *ip = [NSIndexPath indexPathForRow:st.tag % 100 inSection:st.tag / 100];
    NSDictionary *row = [self rowAt:ip];
    [[APCleaner prefs] setInteger:(NSInteger)st.value forKey:row[@"key"]];
    [self.tableView cellForRowAtIndexPath:ip].detailTextLabel.text = [self valueText:row];
    [self settingsChanged];
}

- (void)editAlbums {
    UIAlertController *a = [UIAlertController alertControllerWithTitle:@"Album được giữ"
                                                               message:@"Nhập tên album, cách nhau bằng dấu phẩy.\nVD: Phòng trọ, Hoá đơn"
                                                        preferredStyle:UIAlertControllerStyleAlert];
    [a addTextFieldWithConfigurationHandler:^(UITextField *tf) {
        tf.text = [[APCleaner prefs] stringForKey:@"protectedAlbums"];
        tf.clearButtonMode = UITextFieldViewModeWhileEditing;
    }];
    [a addAction:[UIAlertAction actionWithTitle:@"Huỷ" style:UIAlertActionStyleCancel handler:nil]];
    [a addAction:[UIAlertAction actionWithTitle:@"Lưu" style:UIAlertActionStyleDefault handler:^(UIAlertAction *x) {
        [[APCleaner prefs] setObject:a.textFields.firstObject.text ?: @"" forKey:@"protectedAlbums"];
        [self settingsChanged];
        [self.tableView reloadSections:[NSIndexSet indexSetWithIndex:2] withRowAnimation:UITableViewRowAnimationNone];
    }]];
    [self presentViewController:a animated:YES completion:nil];
}

- (void)scan {
    if (self.scanning) return;
    self.scanning = YES;
    [self.tableView reloadSections:[NSIndexSet indexSetWithIndex:3] withRowAnimation:UITableViewRowAnimationNone];
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
        NSArray *list = [APCleaner candidates];
        dispatch_async(dispatch_get_main_queue(), ^{
            self.scanning = NO;
            self.pending = list;
            [self.tableView reloadSections:[NSIndexSet indexSetWithIndex:3] withRowAnimation:UITableViewRowAnimationNone];
        });
    });
}

- (void)confirmDelete {
    NSArray *list = self.pending;
    if (!list.count) return;
    NSString *msg = [NSString stringWithFormat:@"Xoá %lu ảnh/video hết hạn? Chúng sẽ vào \"Đã xoá gần đây\".", (unsigned long)list.count];
    UIAlertController *a = [UIAlertController alertControllerWithTitle:@"Xác nhận" message:msg preferredStyle:UIAlertControllerStyleAlert];
    [a addAction:[UIAlertAction actionWithTitle:@"Huỷ" style:UIAlertActionStyleCancel handler:nil]];
    [a addAction:[UIAlertAction actionWithTitle:@"Xoá" style:UIAlertActionStyleDestructive handler:^(UIAlertAction *x) {
        [APCleaner deleteAssets:list completion:^(BOOL ok, NSError *err) {
            dispatch_async(dispatch_get_main_queue(), ^{
                self.pending = nil;
                [self.tableView reloadSections:[NSIndexSet indexSetWithIndex:3] withRowAnimation:UITableViewRowAnimationNone];
                if (ok) [self alert:@"Xong" msg:[NSString stringWithFormat:@"Đã xoá %lu mục.", (unsigned long)list.count]];
                else if (err) [self alert:@"Lỗi" msg:err.localizedDescription];
            });
        }];
    }]];
    [self presentViewController:a animated:YES completion:nil];
}

@end
