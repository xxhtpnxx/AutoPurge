#import "APFormViewController.h"
#import "APCleaner.h"

@implementation APFormViewController

- (instancetype)initWithTitle:(NSString *)title {
    self = [super initWithStyle:UITableViewStyleInsetGrouped];
    if (self) {
        self.title = title;
        self.navigationItem.largeTitleDisplayMode = UINavigationItemLargeTitleDisplayModeNever;
    }
    return self;
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    [self.tableView reloadData]; // cap nhat cac dong mo ta khi quay lai
}

- (void)setSections:(NSArray<NSDictionary *> *)sections {
    _sections = [sections copy];
    if (self.isViewLoaded) [self.tableView reloadData];
}

- (NSDictionary *)rowAt:(NSIndexPath *)ip { return self.sections[ip.section][@"rows"][ip.row]; }
- (NSIndexPath *)ipForTag:(NSInteger)tag { return [NSIndexPath indexPathForRow:tag % 1000 inSection:tag / 1000]; }

- (void)alert:(NSString *)title message:(NSString *)message {
    UIAlertController *a = [UIAlertController alertControllerWithTitle:title message:message preferredStyle:UIAlertControllerStyleAlert];
    [a addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleDefault handler:nil]];
    [self presentViewController:a animated:YES completion:nil];
}

- (NSString *)stepperText:(NSDictionary *)row {
    NSInteger v = [[APCleaner prefs] integerForKey:row[@"key"]];
    if (v == 0 && [row[@"unit"] isEqualToString:@"ngày"]) return @"Tắt";
    return [NSString stringWithFormat:@"%ld %@", (long)v, row[@"unit"]];
}

#pragma mark - table

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tv { return self.sections.count; }
- (NSInteger)tableView:(UITableView *)tv numberOfRowsInSection:(NSInteger)s { return [self.sections[s][@"rows"] count]; }
- (NSString *)tableView:(UITableView *)tv titleForHeaderInSection:(NSInteger)s { return self.sections[s][@"header"]; }
- (NSString *)tableView:(UITableView *)tv titleForFooterInSection:(NSInteger)s { return self.sections[s][@"footer"]; }

- (UITableViewCell *)tableView:(UITableView *)tv cellForRowAtIndexPath:(NSIndexPath *)ip {
    UITableViewCell *cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleValue1 reuseIdentifier:nil];
    NSDictionary *row = [self rowAt:ip];
    NSString *type = row[@"type"];
    NSUserDefaults *d = [APCleaner prefs];
    NSInteger tag = ip.section * 1000 + ip.row;
    cell.selectionStyle = UITableViewCellSelectionStyleNone;
    cell.textLabel.text = row[@"title"];
    if (row[@"symbol"]) cell.imageView.image = APIconImage(row[@"symbol"], row[@"color"] ?: UIColor.systemBlueColor);

    if ([type isEqualToString:@"switch"]) {
        UISwitch *sw = [UISwitch new];
        sw.on = [d boolForKey:row[@"key"]];
        sw.tag = tag;
        [sw addTarget:self action:@selector(switchChanged:) forControlEvents:UIControlEventValueChanged];
        cell.accessoryView = sw;
    } else if ([type isEqualToString:@"stepper"]) {
        cell.detailTextLabel.text = [self stepperText:row];
        UIStepper *st = [UIStepper new];
        st.minimumValue = [row[@"min"] doubleValue];
        st.maximumValue = [row[@"max"] doubleValue];
        st.stepValue = [row[@"step"] doubleValue];
        st.value = [d integerForKey:row[@"key"]];
        st.tag = tag;
        [st addTarget:self action:@selector(stepperChanged:) forControlEvents:UIControlEventValueChanged];
        cell.accessoryView = st;
    } else if ([type isEqualToString:@"text"]) {
        NSString *v = [d stringForKey:row[@"key"]];
        cell.detailTextLabel.text = v.length ? v : @"Không có";
        cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
        cell.selectionStyle = UITableViewCellSelectionStyleDefault;
    } else if ([type isEqualToString:@"nav"]) {
        APDetailBlock detail = row[@"detail"];
        cell.detailTextLabel.text = detail ? detail() : nil;
        cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
        cell.selectionStyle = UITableViewCellSelectionStyleDefault;
    } else if ([type isEqualToString:@"info"]) {
        APDetailBlock detail = row[@"detail"];
        cell.detailTextLabel.text = detail ? detail() : nil;
    } else if ([type isEqualToString:@"action"]) {
        cell.textLabel.textColor = [row[@"destructive"] boolValue] ? UIColor.systemRedColor : self.view.tintColor;
        cell.selectionStyle = UITableViewCellSelectionStyleDefault;
    } else if ([type isEqualToString:@"date"]) {
        UIDatePicker *dp = [UIDatePicker new];
        dp.datePickerMode = UIDatePickerModeDate;
        dp.preferredDatePickerStyle = UIDatePickerStyleCompact;
        dp.locale = [NSLocale localeWithLocaleIdentifier:@"vi_VN"];
        dp.maximumDate = [NSDate date];
        NSDate *v = [d objectForKey:row[@"key"]];
        dp.date = [v isKindOfClass:NSDate.class] ? v : [NSDate date];
        dp.tag = tag;
        [dp addTarget:self action:@selector(dateChanged:) forControlEvents:UIControlEventValueChanged];
        [dp sizeToFit];
        cell.accessoryView = dp;
    } else if ([type isEqualToString:@"segment"]) {
        cell.textLabel.text = nil;
        UISegmentedControl *seg = [[UISegmentedControl alloc] initWithItems:row[@"items"]];
        seg.selectedSegmentIndex = [d integerForKey:row[@"key"]];
        seg.tag = tag;
        [seg addTarget:self action:@selector(segmentChanged:) forControlEvents:UIControlEventValueChanged];
        seg.translatesAutoresizingMaskIntoConstraints = NO;
        [cell.contentView addSubview:seg];
        [NSLayoutConstraint activateConstraints:@[
            [seg.leadingAnchor constraintEqualToAnchor:cell.contentView.layoutMarginsGuide.leadingAnchor],
            [seg.trailingAnchor constraintEqualToAnchor:cell.contentView.layoutMarginsGuide.trailingAnchor],
            [seg.topAnchor constraintEqualToAnchor:cell.contentView.topAnchor constant:8],
            [seg.bottomAnchor constraintEqualToAnchor:cell.contentView.bottomAnchor constant:-8],
            [seg.heightAnchor constraintGreaterThanOrEqualToConstant:32],
        ]];
    }
    return cell;
}

- (void)tableView:(UITableView *)tv didSelectRowAtIndexPath:(NSIndexPath *)ip {
    [tv deselectRowAtIndexPath:ip animated:YES];
    NSDictionary *row = [self rowAt:ip];
    NSString *type = row[@"type"];
    if ([type isEqualToString:@"nav"] || [type isEqualToString:@"action"]) {
        APActionBlock action = row[@"action"];
        if (action) action(self);
    } else if ([type isEqualToString:@"text"]) {
        [self editText:row at:ip];
    }
}

#pragma mark - controls

- (void)switchChanged:(UISwitch *)sw {
    [[APCleaner prefs] setBool:sw.on forKey:[self rowAt:[self ipForTag:sw.tag]][@"key"]];
}

- (void)stepperChanged:(UIStepper *)st {
    NSIndexPath *ip = [self ipForTag:st.tag];
    NSDictionary *row = [self rowAt:ip];
    [[APCleaner prefs] setInteger:(NSInteger)st.value forKey:row[@"key"]];
    [self.tableView cellForRowAtIndexPath:ip].detailTextLabel.text = [self stepperText:row];
}

- (void)dateChanged:(UIDatePicker *)dp {
    [[APCleaner prefs] setObject:dp.date forKey:[self rowAt:[self ipForTag:dp.tag]][@"key"]];
}

- (void)segmentChanged:(UISegmentedControl *)seg {
    [[APCleaner prefs] setInteger:seg.selectedSegmentIndex forKey:[self rowAt:[self ipForTag:seg.tag]][@"key"]];
}

- (void)editText:(NSDictionary *)row at:(NSIndexPath *)ip {
    UIAlertController *a = [UIAlertController alertControllerWithTitle:row[@"title"] message:row[@"message"] preferredStyle:UIAlertControllerStyleAlert];
    [a addTextFieldWithConfigurationHandler:^(UITextField *tf) {
        tf.text = [[APCleaner prefs] stringForKey:row[@"key"]];
        tf.clearButtonMode = UITextFieldViewModeWhileEditing;
    }];
    [a addAction:[UIAlertAction actionWithTitle:@"Huỷ" style:UIAlertActionStyleCancel handler:nil]];
    [a addAction:[UIAlertAction actionWithTitle:@"Lưu" style:UIAlertActionStyleDefault handler:^(UIAlertAction *x) {
        [[APCleaner prefs] setObject:a.textFields.firstObject.text ?: @"" forKey:row[@"key"]];
        [self.tableView reloadRowsAtIndexPaths:@[ip] withRowAnimation:UITableViewRowAnimationNone];
    }]];
    [self presentViewController:a animated:YES completion:nil];
}

@end
