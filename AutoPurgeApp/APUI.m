#import "APUI.h"

UIImage *APIconImage(NSString *symbol, UIColor *color) {
    CGSize size = CGSizeMake(30, 30);
    UIGraphicsImageRenderer *r = [[UIGraphicsImageRenderer alloc] initWithSize:size];
    return [r imageWithActions:^(UIGraphicsImageRendererContext *ctx) {
        [color setFill];
        [[UIBezierPath bezierPathWithRoundedRect:CGRectMake(0, 0, 30, 30) cornerRadius:7] fill];
        UIImageSymbolConfiguration *cfg = [UIImageSymbolConfiguration configurationWithPointSize:15 weight:UIImageSymbolWeightSemibold];
        UIImage *sym = [[UIImage systemImageNamed:symbol withConfiguration:cfg] imageWithTintColor:UIColor.whiteColor renderingMode:UIImageRenderingModeAlwaysOriginal];
        if (sym) {
            CGSize s = sym.size;
            [sym drawInRect:CGRectMake((30 - s.width) / 2, (30 - s.height) / 2, s.width, s.height)];
        }
    }];
}

static NSMutableDictionary *Row(NSString *type) { return [@{@"type": type} mutableCopy]; }

NSDictionary *APSwitchRow(NSString *key, NSString *title, NSString *symbol, UIColor *color) {
    NSMutableDictionary *d = Row(@"switch");
    d[@"key"] = key; d[@"title"] = title;
    if (symbol) d[@"symbol"] = symbol;
    if (color) d[@"color"] = color;
    return d;
}

NSDictionary *APStepperRow(NSString *key, NSString *title, double min, double max, double step, NSString *unit) {
    NSMutableDictionary *d = Row(@"stepper");
    d[@"key"] = key; d[@"title"] = title; d[@"min"] = @(min); d[@"max"] = @(max); d[@"step"] = @(step); d[@"unit"] = unit;
    return d;
}

NSDictionary *APTextRow(NSString *key, NSString *title, NSString *message) {
    NSMutableDictionary *d = Row(@"text");
    d[@"key"] = key; d[@"title"] = title; d[@"message"] = message ?: @"";
    return d;
}

NSDictionary *APNavRow(NSString *title, NSString *symbol, UIColor *color, APDetailBlock detail, APActionBlock action) {
    NSMutableDictionary *d = Row(@"nav");
    d[@"title"] = title;
    if (symbol) d[@"symbol"] = symbol;
    if (color) d[@"color"] = color;
    if (detail) d[@"detail"] = [detail copy];
    if (action) d[@"action"] = [action copy];
    return d;
}

NSDictionary *APActionRow(NSString *title, BOOL destructive, APActionBlock action) {
    NSMutableDictionary *d = Row(@"action");
    d[@"title"] = title; d[@"destructive"] = @(destructive);
    if (action) d[@"action"] = [action copy];
    return d;
}

NSDictionary *APDateRow(NSString *key, NSString *title) {
    NSMutableDictionary *d = Row(@"date");
    d[@"key"] = key; d[@"title"] = title;
    return d;
}

NSDictionary *APSegmentRow(NSString *key, NSArray<NSString *> *items) {
    NSMutableDictionary *d = Row(@"segment");
    d[@"key"] = key; d[@"items"] = items;
    return d;
}

NSDictionary *APInfoRow(NSString *title, NSString *symbol, UIColor *color, APDetailBlock detail) {
    NSMutableDictionary *d = Row(@"info");
    d[@"title"] = title;
    if (symbol) d[@"symbol"] = symbol;
    if (color) d[@"color"] = color;
    if (detail) d[@"detail"] = [detail copy];
    return d;
}

@implementation APHeaderView {
    UIView *_card;
    CAGradientLayer *_gradient;
}

- (instancetype)initWithTitle:(NSString *)title subtitle:(NSString *)subtitle footer:(NSString *)footer icon:(UIImage *)icon {
    self = [super initWithFrame:CGRectMake(0, 0, 375, 196)];
    if (!self) return nil;

    _card = [UIView new];
    _card.translatesAutoresizingMaskIntoConstraints = NO;
    _card.layer.cornerRadius = 22;
    _card.layer.cornerCurve = kCACornerCurveContinuous;
    _card.clipsToBounds = YES;
    [self addSubview:_card];

    _gradient = [CAGradientLayer layer];
    _gradient.colors = @[(id)[UIColor colorWithRed:1.00 green:0.37 blue:0.23 alpha:1].CGColor,
                         (id)[UIColor colorWithRed:0.86 green:0.16 blue:0.47 alpha:1].CGColor];
    _gradient.startPoint = CGPointMake(0, 0);
    _gradient.endPoint = CGPointMake(1, 1);
    [_card.layer insertSublayer:_gradient atIndex:0];

    UIImageView *iv = [[UIImageView alloc] initWithImage:icon];
    iv.translatesAutoresizingMaskIntoConstraints = NO;
    iv.layer.cornerRadius = 16;
    iv.layer.cornerCurve = kCACornerCurveContinuous;
    iv.clipsToBounds = YES;
    iv.layer.borderColor = [UIColor colorWithWhite:1 alpha:0.35].CGColor;
    iv.layer.borderWidth = 1;

    UILabel *t = [UILabel new];
    t.text = title;
    t.font = [UIFont systemFontOfSize:30 weight:UIFontWeightHeavy];
    t.textColor = UIColor.whiteColor;
    t.adjustsFontSizeToFitWidth = YES;

    UILabel *s = [UILabel new];
    s.text = subtitle;
    s.font = [UIFont systemFontOfSize:14 weight:UIFontWeightMedium];
    s.textColor = [UIColor colorWithWhite:1 alpha:0.88];
    s.numberOfLines = 2;

    UIStackView *texts = [[UIStackView alloc] initWithArrangedSubviews:@[t, s]];
    texts.axis = UILayoutConstraintAxisVertical;
    texts.spacing = 4;
    texts.translatesAutoresizingMaskIntoConstraints = NO;

    UILabel *f = [UILabel new];
    f.text = footer;
    f.font = [UIFont monospacedSystemFontOfSize:13 weight:UIFontWeightRegular];
    f.textColor = [UIColor colorWithWhite:1 alpha:0.8];
    f.translatesAutoresizingMaskIntoConstraints = NO;

    [_card addSubview:iv];
    [_card addSubview:texts];
    [_card addSubview:f];

    [NSLayoutConstraint activateConstraints:@[
        [_card.leadingAnchor constraintEqualToAnchor:self.leadingAnchor constant:16],
        [_card.trailingAnchor constraintEqualToAnchor:self.trailingAnchor constant:-16],
        [_card.topAnchor constraintEqualToAnchor:self.topAnchor constant:8],
        [_card.bottomAnchor constraintEqualToAnchor:self.bottomAnchor constant:-12],

        [iv.leadingAnchor constraintEqualToAnchor:_card.leadingAnchor constant:18],
        [iv.topAnchor constraintEqualToAnchor:_card.topAnchor constant:22],
        [iv.widthAnchor constraintEqualToConstant:72],
        [iv.heightAnchor constraintEqualToConstant:72],

        [texts.leadingAnchor constraintEqualToAnchor:iv.trailingAnchor constant:16],
        [texts.trailingAnchor constraintEqualToAnchor:_card.trailingAnchor constant:-16],
        [texts.centerYAnchor constraintEqualToAnchor:iv.centerYAnchor],

        [f.leadingAnchor constraintEqualToAnchor:_card.leadingAnchor constant:20],
        [f.trailingAnchor constraintEqualToAnchor:_card.trailingAnchor constant:-20],
        [f.bottomAnchor constraintEqualToAnchor:_card.bottomAnchor constant:-16],
    ]];
    return self;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    _gradient.frame = _card.bounds;
    [CATransaction commit];
}

@end
