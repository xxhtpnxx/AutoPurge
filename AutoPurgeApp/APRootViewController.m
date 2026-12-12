#import "APRootViewController.h"
#import "APCleaner.h"
#import <Photos/Photos.h>

typedef NS_ENUM(NSInteger, APRowType) { APRowSwitch, APRowStepper, APRowText, APRowScan, APRowDelete };

@interface APRootViewController ()
@property (nonatomic, strong) NSArray<NSDictionary *> *sections;
@property (nonatomic, strong) NSArray<PHAsset *> *pending;
@property (nonatomic, assign) BOOL scanning;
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
    ];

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
    [self.tableView reloadSections:[NSIndexSet indexSetWithIndex:3] withRowAnimation:UITableViewRowAnimationNone];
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
    }
    return cell;
}

- (void)tableView:(UITableView *)tv didSelectRowAtIndexPath:(NSIndexPath *)ip {
    [tv deselectRowAtIndexPath:ip animated:YES];
    switch ([[self rowAt:ip][@"type"] integerValue]) {
        case APRowText: [self editAlbums]; break;
        case APRowScan: [self scan]; break;
        case APRowDelete: [self confirmDelete]; break;
        default: break;
    }
}

#pragma mark - actions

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
