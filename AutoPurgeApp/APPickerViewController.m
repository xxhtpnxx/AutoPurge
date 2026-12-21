#import "APPickerViewController.h"
#import "APCleaner.h"
#import "APStb.h"
#import <AVFoundation/AVFoundation.h>
#import <Metal/Metal.h>
#import <ImageIO/ImageIO.h>

#pragma mark - Cell

@interface APAssetCell : UICollectionViewCell
@property (nonatomic, strong) UIImageView *imageView;
@property (nonatomic, strong) UIImageView *check;
@property (nonatomic, strong) UIView *dim;
@property (nonatomic, strong) UILabel *badge;
@property (nonatomic, strong) UILabel *timeLabel;
@property (nonatomic, strong) UILabel *statusLabel;
@property (nonatomic, copy) NSString *assetID;
- (void)setStatus:(NSString *)t;
@property (nonatomic, assign) PHImageRequestID requestID;
- (void)setChecked:(BOOL)on;
@end

@implementation APAssetCell

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (!self) return nil;
    self.contentView.backgroundColor = UIColor.secondarySystemFillColor;
    self.contentView.clipsToBounds = YES;
    self.contentView.layer.cornerRadius = 4;

    _imageView = [[UIImageView alloc] initWithFrame:self.contentView.bounds];
    _imageView.contentMode = UIViewContentModeScaleAspectFill;
    _imageView.clipsToBounds = YES;
    _imageView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [self.contentView addSubview:_imageView];

    _dim = [[UIView alloc] initWithFrame:self.contentView.bounds];
    _dim.backgroundColor = [UIColor colorWithWhite:0 alpha:0.28];
    _dim.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [self.contentView addSubview:_dim];

    _badge = [UILabel new];
    _badge.font = [UIFont systemFontOfSize:11 weight:UIFontWeightSemibold];
    _badge.textColor = UIColor.whiteColor;
    _badge.shadowColor = [UIColor colorWithWhite:0 alpha:0.6];
    _badge.shadowOffset = CGSizeMake(0, 1);
    _badge.translatesAutoresizingMaskIntoConstraints = NO;
    _badge.layer.cornerRadius = 4;
    _badge.layer.masksToBounds = YES;
    [self.contentView addSubview:_badge];

    _timeLabel = [UILabel new];
    _timeLabel.font = [UIFont monospacedDigitSystemFontOfSize:11 weight:UIFontWeightBold];
    _timeLabel.textColor = UIColor.whiteColor;
    _timeLabel.backgroundColor = [UIColor colorWithWhite:0 alpha:0.55];
    _timeLabel.textAlignment = NSTextAlignmentCenter;
    _timeLabel.layer.cornerRadius = 5;
    _timeLabel.layer.masksToBounds = YES;
    _timeLabel.translatesAutoresizingMaskIntoConstraints = NO;
    _timeLabel.hidden = YES;
    [self.contentView addSubview:_timeLabel];
    [NSLayoutConstraint activateConstraints:@[
        [_timeLabel.leadingAnchor constraintEqualToAnchor:self.contentView.leadingAnchor constant:4],
        [_timeLabel.topAnchor constraintEqualToAnchor:self.contentView.topAnchor constant:4],
        [_timeLabel.heightAnchor constraintEqualToConstant:17],
        [_timeLabel.widthAnchor constraintGreaterThanOrEqualToConstant:40],
    ]];

    _statusLabel = [UILabel new];
    _statusLabel.font = [UIFont systemFontOfSize:10 weight:UIFontWeightSemibold];
    _statusLabel.textColor = UIColor.systemYellowColor;
    _statusLabel.numberOfLines = 3;
    _statusLabel.textAlignment = NSTextAlignmentCenter;
    _statusLabel.translatesAutoresizingMaskIntoConstraints = NO;
    [self.contentView addSubview:_statusLabel];
    [NSLayoutConstraint activateConstraints:@[
        [_statusLabel.centerXAnchor constraintEqualToAnchor:self.contentView.centerXAnchor],
        [_statusLabel.centerYAnchor constraintEqualToAnchor:self.contentView.centerYAnchor],
        [_statusLabel.widthAnchor constraintEqualToAnchor:self.contentView.widthAnchor constant:-6],
    ]];

    _check = [UIImageView new];
    _check.translatesAutoresizingMaskIntoConstraints = NO;
    _check.layer.shadowColor = UIColor.blackColor.CGColor;
    _check.layer.shadowOpacity = 0.35;
    _check.layer.shadowRadius = 2;
    _check.layer.shadowOffset = CGSizeZero;
    [self.contentView addSubview:_check];

    [NSLayoutConstraint activateConstraints:@[
        [_check.trailingAnchor constraintEqualToAnchor:self.contentView.trailingAnchor constant:-5],
        [_check.bottomAnchor constraintEqualToAnchor:self.contentView.bottomAnchor constant:-5],
        [_check.widthAnchor constraintEqualToConstant:24],
        [_check.heightAnchor constraintEqualToConstant:24],
        [_badge.leadingAnchor constraintEqualToAnchor:self.contentView.leadingAnchor constant:5],
        [_badge.bottomAnchor constraintEqualToAnchor:self.contentView.bottomAnchor constant:-5],
    ]];
    return self;
}

- (void)setStatus:(NSString *)t {
    if (t && self.imageView.image) t = nil; // da co anh -> khong hien chu chan doan
    self.statusLabel.text = t;
    self.statusLabel.hidden = (t == nil);
}

- (void)showProblem:(NSString *)symbol text:(NSString *)text {
    UIImageSymbolConfiguration *cfg = [UIImageSymbolConfiguration configurationWithPointSize:22 weight:UIImageSymbolWeightSemibold];
    UIImage *icon = [[UIImage systemImageNamed:symbol withConfiguration:cfg] imageWithTintColor:UIColor.secondaryLabelColor renderingMode:UIImageRenderingModeAlwaysOriginal];
    CGSize sz = self.contentView.bounds.size;
    UIGraphicsImageRenderer *r = [[UIGraphicsImageRenderer alloc] initWithSize:sz];
    self.imageView.image = [r imageWithActions:^(UIGraphicsImageRendererContext *ctx) {
        [UIColor.tertiarySystemFillColor setFill];
        UIRectFill(CGRectMake(0, 0, sz.width, sz.height));
        CGSize is = icon.size;
        [icon drawInRect:CGRectMake((sz.width - is.width) / 2, sz.height / 2 - is.height - 2, is.width, is.height)];
        NSDictionary *at = @{NSFontAttributeName: [UIFont systemFontOfSize:11 weight:UIFontWeightSemibold], NSForegroundColorAttributeName: UIColor.secondaryLabelColor};
        CGSize ts = [text sizeWithAttributes:at];
        [text drawAtPoint:CGPointMake((sz.width - ts.width) / 2, sz.height / 2 + 4) withAttributes:at];
    }];
}

- (void)setChecked:(BOOL)on {
    UIImageSymbolConfiguration *cfg = [UIImageSymbolConfiguration configurationWithPointSize:22 weight:UIImageSymbolWeightBold];
    if (on) {
        UIImageSymbolConfiguration *pal = [UIImageSymbolConfiguration configurationWithPaletteColors:@[UIColor.whiteColor, UIColor.systemRedColor]];
        _check.image = [UIImage systemImageNamed:@"checkmark.circle.fill" withConfiguration:[cfg configurationByApplyingConfiguration:pal]];
    } else {
        _check.image = [[UIImage systemImageNamed:@"circle" withConfiguration:cfg] imageWithTintColor:UIColor.whiteColor renderingMode:UIImageRenderingModeAlwaysOriginal];
    }
    _dim.hidden = !on;
    _imageView.alpha = on ? 1.0 : 0.55; // muc bo chon nhin mo di -> de thay se giu lai
}

- (void)prepareForReuse {
    [super prepareForReuse];
    // khong huy request: ket qua cu se bi bo qua nho kiem tra assetID
    self.requestID = 0;
    self.imageView.image = nil;
    self.badge.text = nil;
    self.badge.backgroundColor = nil;
    self.timeLabel.text = nil;
    self.timeLabel.hidden = YES;
    [self setStatus:nil];
}

@end

#pragma mark - Header

@interface APGroupHeader : UICollectionReusableView
@property (nonatomic, strong) UIButton *checkButton;
@property (nonatomic, strong) UILabel *title;
@property (nonatomic, strong) UILabel *count;
@property (nonatomic, strong) UIImageView *chevron;
@property (nonatomic, copy) void (^onToggleSelect)(void);
@property (nonatomic, copy) void (^onToggleCollapse)(void);
@end

@implementation APGroupHeader

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (!self) return nil;
    self.backgroundColor = UIColor.systemBackgroundColor;

    _checkButton = [UIButton buttonWithType:UIButtonTypeSystem];
    _checkButton.translatesAutoresizingMaskIntoConstraints = NO;
    [_checkButton addTarget:self action:@selector(tapCheck) forControlEvents:UIControlEventTouchUpInside];

    _title = [UILabel new];
    _title.font = [UIFont systemFontOfSize:17 weight:UIFontWeightBold];
    _title.translatesAutoresizingMaskIntoConstraints = NO;

    _count = [UILabel new];
    _count.font = [UIFont systemFontOfSize:13 weight:UIFontWeightMedium];
    _count.textColor = UIColor.secondaryLabelColor;
    _count.translatesAutoresizingMaskIntoConstraints = NO;

    _chevron = [UIImageView new];
    _chevron.tintColor = UIColor.tertiaryLabelColor;
    _chevron.translatesAutoresizingMaskIntoConstraints = NO;
    _chevron.contentMode = UIViewContentModeCenter;

    [self addSubview:_checkButton];
    [self addSubview:_title];
    [self addSubview:_count];
    [self addSubview:_chevron];

    [NSLayoutConstraint activateConstraints:@[
        [_checkButton.leadingAnchor constraintEqualToAnchor:self.leadingAnchor constant:8],
        [_checkButton.centerYAnchor constraintEqualToAnchor:self.centerYAnchor],
        [_checkButton.widthAnchor constraintEqualToConstant:40],
        [_checkButton.heightAnchor constraintEqualToConstant:40],
        [_title.leadingAnchor constraintEqualToAnchor:_checkButton.trailingAnchor constant:4],
        [_title.topAnchor constraintEqualToAnchor:self.topAnchor constant:9],
        [_title.trailingAnchor constraintLessThanOrEqualToAnchor:_chevron.leadingAnchor constant:-8],
        [_count.leadingAnchor constraintEqualToAnchor:_title.leadingAnchor],
        [_count.topAnchor constraintEqualToAnchor:_title.bottomAnchor constant:1],
        [_chevron.trailingAnchor constraintEqualToAnchor:self.trailingAnchor constant:-16],
        [_chevron.centerYAnchor constraintEqualToAnchor:self.centerYAnchor],
        [_chevron.widthAnchor constraintEqualToConstant:24],
    ]];

    UITapGestureRecognizer *tap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(tapHeader)];
    [self addGestureRecognizer:tap];
    return self;
}

- (void)setState:(NSInteger)state collapsed:(BOOL)collapsed {
    // state: 0 = khong chon, 1 = chon mot phan, 2 = chon het
    UIImageSymbolConfiguration *cfg = [UIImageSymbolConfiguration configurationWithPointSize:24 weight:UIImageSymbolWeightSemibold];
    NSString *name = state == 2 ? @"checkmark.circle.fill" : (state == 1 ? @"minus.circle.fill" : @"circle");
    UIColor *color = state == 0 ? UIColor.tertiaryLabelColor : UIColor.systemRedColor;
    [_checkButton setImage:[[UIImage systemImageNamed:name withConfiguration:cfg] imageWithTintColor:color renderingMode:UIImageRenderingModeAlwaysOriginal]
                  forState:UIControlStateNormal];
    UIImageSymbolConfiguration *c2 = [UIImageSymbolConfiguration configurationWithPointSize:14 weight:UIImageSymbolWeightSemibold];
    _chevron.image = [UIImage systemImageNamed:collapsed ? @"chevron.right" : @"chevron.down" withConfiguration:c2];
}

- (void)tapCheck { if (self.onToggleSelect) self.onToggleSelect(); }
- (void)tapHeader { if (self.onToggleCollapse) self.onToggleCollapse(); }

@end

#pragma mark - Picker

@interface APPickerViewController () <UICollectionViewDataSource, UICollectionViewDelegateFlowLayout, UIGestureRecognizerDelegate>
@property (nonatomic, copy) NSArray<PHAsset *> *(^loader)(void);
@property (nonatomic, copy) NSDictionary *(^groupLoader)(void (^)(NSUInteger, NSUInteger));
@property (nonatomic, strong) NSArray<NSDictionary *> *fixedGroups;
@property (nonatomic, strong) NSSet<NSString *> *keepIDs;
@property (nonatomic, strong) NSArray<PHAsset *> *assets;
@property (nonatomic, strong) NSDictionary<NSString *, NSString *> *folderOf; // assetID -> ten thu muc
@property (nonatomic, strong) NSArray<NSDictionary *> *groups;               // @{title, assets}
@property (nonatomic, strong) NSMutableSet<NSString *> *selected;
@property (nonatomic, strong) NSMutableSet<NSString *> *collapsed;
@property (nonatomic, assign) NSInteger groupMode; // 0 = thu muc, 1 = ngay
@property (nonatomic, strong) UICollectionView *collectionView;
@property (nonatomic, strong) UIActivityIndicatorView *spinner;
@property (nonatomic, strong) UILabel *emptyLabel;
@property (nonatomic, strong) UIVisualEffectView *bar;
@property (nonatomic, strong) UILabel *barLabel;
@property (nonatomic, strong) UIButton *deleteButton;
@property (nonatomic, strong) UIButton *shareButton;
@property (nonatomic, strong) UIButton *dupButton;
@property (nonatomic, strong) UIButton *pasteCopyButton;
@property (nonatomic, strong) UISegmentedControl *modeControl;
@property (nonatomic, strong) PHCachingImageManager *imageManager;
@property (nonatomic, strong) NSCache<NSString *, UIImage *> *thumbCache;
// keo de chon nhieu
@property (nonatomic, strong) NSIndexPath *panStart;
@property (nonatomic, assign) BOOL panMode;
@property (nonatomic, strong) NSSet<NSString *> *panSnapshot;
@end

// Anh thu nho gan nhu den hoan toan? (do bo giai ma hong, hoac anh that su den)
static int gAPLastBlackReason = 0; // 1 = khong ve duoc, 2 = toan den
static BOOL APLooksBlack(UIImage *img) {
    gAPLastBlackReason = 0;
    if (!img) return YES;
    if (!img.CGImage) { gAPLastBlackReason = 1; return YES; }
    uint32_t px[8 * 8];
    memset(px, 0xAB, sizeof(px));
    CGColorSpaceRef cs = CGColorSpaceCreateDeviceRGB();
    CGContextRef ctx = CGBitmapContextCreate(px, 8, 8, 8, 8 * 4, cs, kCGImageAlphaNoneSkipLast | kCGBitmapByteOrder32Big);
    CGColorSpaceRelease(cs);
    if (!ctx) { gAPLastBlackReason = 1; return YES; }
    CGContextDrawImage(ctx, CGRectMake(0, 0, 8, 8), img.CGImage);
    CGContextRelease(ctx);
    BOOL untouched = YES, dark = YES;
    for (int i = 0; i < 64; i++) {
        uint8_t *p = (uint8_t *)&px[i];
        if (px[i] != 0xABABABAB) untouched = NO;
        if (p[0] > 12 || p[1] > 12 || p[2] > 12) dark = NO;
    }
    if (untouched) { gAPLastBlackReason = 1; return YES; }
    if (dark) { gAPLastBlackReason = 2; return YES; }
    return NO;
}

// Ve lai anh vao bo nho thuong cua app (CPU). Neu anh goc nam trong bo nho phan cung bi chan
// thi ban ve lai se den -> phat hien chinh xac.
static UIImage *APRasterize(UIImage *img, CGSize px) {
    if (!img.CGImage || px.width < 1) return nil;
    UIGraphicsImageRendererFormat *f = [UIGraphicsImageRendererFormat preferredFormat];
    f.scale = 1; f.opaque = YES;
    CGFloat k = MAX(px.width / img.size.width, px.height / img.size.height);
    CGSize sz = CGSizeMake(MIN(px.width, img.size.width * k), MIN(px.height, img.size.height * k));
    UIGraphicsImageRenderer *r = [[UIGraphicsImageRenderer alloc] initWithSize:sz format:f];
    return [r imageWithActions:^(UIGraphicsImageRendererContext *c) {
        [UIColor.blackColor setFill];
        UIRectFill(CGRectMake(0, 0, sz.width, sz.height));
        CGSize d = CGSizeMake(img.size.width * k, img.size.height * k);
        [img drawInRect:CGRectMake((sz.width - d.width) / 2, (sz.height - d.height) / 2, d.width, d.height)];
    }];
}

// Giai ma anh bang CPU (tat phan cung - app bi chan dung phan cung giai ma/GPU)
static NSString *const APNoHW = @"kCGImageSourceUseHardwareAcceleration";
static UIImage *APDecodeSoftware(NSData *data, CGFloat maxPx, BOOL embeddedFirst) {
    if (!data.length) return nil;
    CGImageSourceRef src = CGImageSourceCreateWithData((__bridge CFDataRef)data, (__bridge CFDictionaryRef)@{APNoHW: @NO});
    if (!src) return nil;
    UIImage *img = nil;
    NSArray *modes = embeddedFirst ? @[(id)kCGImageSourceCreateThumbnailFromImageIfAbsent, (id)kCGImageSourceCreateThumbnailFromImageAlways]
                                   : @[(id)kCGImageSourceCreateThumbnailFromImageAlways, (id)kCGImageSourceCreateThumbnailFromImageIfAbsent];
    for (NSString *mode in modes) {
        NSDictionary *opts = @{mode: @YES, APNoHW: @NO,
                               (id)kCGImageSourceCreateThumbnailWithTransform: @YES,
                               (id)kCGImageSourceShouldCacheImmediately: @YES,
                               (id)kCGImageSourceThumbnailMaxPixelSize: @(maxPx)};
        CGImageRef cg = CGImageSourceCreateThumbnailAtIndex(src, 0, (__bridge CFDictionaryRef)opts);
        if (!cg) continue;
        UIImage *u = APRasterize([UIImage imageWithCGImage:cg], CGSizeMake(maxPx, maxPx));
        CGImageRelease(cg);
        if (u && !APLooksBlack(u)) { img = u; break; }
    }
    CFRelease(src);
    return img;
}

// Anh xem truoc JPEG ma app Anh da luu san cho tung anh:
// /var/mobile/Media/PhotoData/Thumbnails/V2/<directory>/<filename>/5005.JPG ...
// Doc bang CPU, khong can GPU / bo giai ma HEIC.
static NSString *APPhotosThumbPath(PHAsset *a) {
    NSString *dir = nil, *name = nil;
    @try { dir = [a valueForKey:@"directory"]; name = [a valueForKey:@"filename"]; } @catch (NSException *e) {}
    NSFileManager *fm = NSFileManager.defaultManager;
    NSString *root = @"/var/mobile/Media/PhotoData/Thumbnails/V2";
    NSMutableArray *folders = [NSMutableArray array];
    if (dir.length && name.length) [folders addObject:[[root stringByAppendingPathComponent:dir] stringByAppendingPathComponent:name]];
    if (!name.length) name = [PHAssetResource assetResourcesForAsset:a].firstObject.originalFilename;
    if (name.length && !folders.count) {
        // khong biet thu muc -> do trong DCIM/*
        NSString *dcim = [root stringByAppendingPathComponent:@"DCIM"];
        for (NSString *sub in [fm contentsOfDirectoryAtPath:dcim error:nil])
            [folders addObject:[[dcim stringByAppendingPathComponent:sub] stringByAppendingPathComponent:name]];
    }
    NSMutableArray<NSDictionary *> *found = [NSMutableArray array];
    for (NSString *f in folders) {
        for (NSString *file in [fm contentsOfDirectoryAtPath:f error:nil]) {
            NSString *ext = file.pathExtension.lowercaseString;
            if (![ext isEqualToString:@"jpg"] && ![ext isEqualToString:@"jpeg"]) continue;
            NSString *full = [f stringByAppendingPathComponent:file];
            [found addObject:@{@"p": full, @"s": @([[fm attributesOfItemAtPath:full error:nil] fileSize])}];
        }
        if (found.count) break;
    }
    [found sortUsingDescriptors:@[[NSSortDescriptor sortDescriptorWithKey:@"s" ascending:NO]]];
    return found.count ? [[found valueForKey:@"p"] componentsJoinedByString:@"\n"] : nil;
}

static NSString *gAPThumbReason;
static UIImage *APPhotosThumb(PHAsset *a, CGFloat maxPx) {
    NSString *path = APPhotosThumbPath(a);
    if (!path) { gAPThumbReason = @"ko thấy JPEG"; return nil; }
    gAPThumbReason = @"JPEG đen";
    // thu tung file JPEG (lon -> nho) cho toi khi ra anh khong den
    for (NSString *one in [path componentsSeparatedByString:@"\n"]) {
        NSData *d = [NSData dataWithContentsOfFile:one];
        if (!d.length) { gAPThumbReason = @"JPEG rỗng"; continue; }
        UIImage *img = APDecodeJPEGCPU(d); // giai ma bang C thuan, khong phan cung
        if (!img) { gAPThumbReason = @"JPEG hỏng"; continue; }
        UIImage *r = APRasterize(img, CGSizeMake(maxPx, maxPx));
        if (r && !APLooksBlack(r)) return r;
        gAPThumbReason = [NSString stringWithFormat:@"JPEG đen (%@)", one.lastPathComponent];
    }
    return nil;
}

// Nho SpringBoard (duoc dung phan cung) chuyen HEIC -> JPEG day du do phan giai.
// inputs: du lieu anh goc. Tra ve mang JPEG (NSNull neu that bai) cung thu tu.
static dispatch_semaphore_t gAPConvertSem;
static void APConvertedCB(CFNotificationCenterRef c, void *o, CFStringRef n, const void *obj, CFDictionaryRef info) {
    if (gAPConvertSem) dispatch_semaphore_signal(gAPConvertSem);
}
static NSArray *APConvertViaSpringBoard(NSArray<NSData *> *inputs) {
    NSString *dir = @"/var/mobile/Library/AutoPurge/convert";
    NSFileManager *fm = NSFileManager.defaultManager;
    [fm removeItemAtPath:dir error:nil];
    [fm createDirectoryAtPath:dir withIntermediateDirectories:YES attributes:nil error:nil];
    for (NSUInteger i = 0; i < inputs.count; i++)
        [inputs[i] writeToFile:[dir stringByAppendingPathComponent:[NSString stringWithFormat:@"%03lu.heic", (unsigned long)i]] atomically:YES];

    static dispatch_once_t once;
    dispatch_once(&once, ^{
        CFNotificationCenterAddObserver(CFNotificationCenterGetDarwinNotifyCenter(), NULL, APConvertedCB,
                                        CFSTR("com.xxhtpn.autopurge.converted"), NULL, CFNotificationSuspensionBehaviorDeliverImmediately);
    });
    gAPConvertSem = dispatch_semaphore_create(0);
    CFNotificationCenterPostNotification(CFNotificationCenterGetDarwinNotifyCenter(), CFSTR("com.xxhtpn.autopurge.convert"), NULL, NULL, true);
    long w = dispatch_semaphore_wait(gAPConvertSem, dispatch_time(DISPATCH_TIME_NOW, (int64_t)(60 * NSEC_PER_SEC)));
    gAPConvertSem = nil;

    NSMutableArray *out = [NSMutableArray array];
    for (NSUInteger i = 0; i < inputs.count; i++) {
        NSData *j = w ? nil : [NSData dataWithContentsOfFile:[dir stringByAppendingPathComponent:[NSString stringWithFormat:@"%03lu.jpg", (unsigned long)i]]];
        [out addObject:j.length ? j : (id)[NSNull null]];
    }
    [fm removeItemAtPath:dir error:nil];
    return out;
}

// Doc file GOC (chua chinh sua) qua PHAssetResourceManager roi tu thu nho bang ImageIO
static NSOperationQueue *APDecodeQueue(void) {
    static NSOperationQueue *q;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        q = [NSOperationQueue new];
        q.maxConcurrentOperationCount = 3; // it luong -> khong ket nhau
        q.qualityOfService = NSQualityOfServiceUserInitiated;
        q.name = @"AutoPurge.decode";
    });
    return q;
}

static NSString *gAPOrigReason;
static UIImage *APThumbFromOriginalEx(PHAsset *a, CGFloat maxPx, BOOL preferFull);
static UIImage *APThumbFromOriginal(PHAsset *a, CGFloat maxPx) { return APThumbFromOriginalEx(a, maxPx, maxPx > 600); }

static UIImage *APThumbFromOriginalEx(PHAsset *a, CGFloat maxPx, BOOL preferFull) {
    UIImage *pt = APPhotosThumb(a, maxPx);
    if (pt) return pt;
    PHAssetResource *res = nil;
    for (PHAssetResource *r in [PHAssetResource assetResourcesForAsset:a])
        if (r.type == PHAssetResourceTypePhoto) { res = r; break; }
    if (!res) { gAPOrigReason = @"ko có tệp"; return nil; }
    PHAssetResourceRequestOptions *o = [PHAssetResourceRequestOptions new];
    o.networkAccessAllowed = YES;
    NSMutableData *buf = [NSMutableData data];
    dispatch_semaphore_t sem = dispatch_semaphore_create(0);
    [[PHAssetResourceManager defaultManager] requestDataForAssetResource:res options:o
        dataReceivedHandler:^(NSData *chunk) { [buf appendData:chunk]; }
        completionHandler:^(NSError *e) { dispatch_semaphore_signal(sem); }];
    long w = dispatch_semaphore_wait(sem, dispatch_time(DISPATCH_TIME_NOW, (int64_t)(20 * NSEC_PER_SEC)));
    if (!buf.length) { gAPOrigReason = w ? @"hết giờ" : @"tệp rỗng"; return nil; }
    // 1) giai ma bang CPU -> chac chan hien duoc
    UIImage *sw = APDecodeSoftware(buf, maxPx, !preferFull);
    if (sw) return sw;
    gAPOrigReason = [NSString stringWithFormat:@"%@ / CPU lỗi", gAPThumbReason ?: @"?"];
    return nil;
}

@implementation APPickerViewController

- (instancetype)initWithTitle:(NSString *)title loader:(NSArray<PHAsset *> *(^)(void))loader {
    self = [super init];
    if (self) {
        self.title = title;
        _loader = [loader copy];
        _selected = [NSMutableSet set];
        _collapsed = [NSMutableSet set];
        _imageManager = [PHCachingImageManager new];
        _thumbCache = [NSCache new];
        _thumbCache.countLimit = 1500;
        self.navigationItem.largeTitleDisplayMode = UINavigationItemLargeTitleDisplayModeNever;
    }
    return self;
}

- (instancetype)initWithTitle:(NSString *)title groupLoader:(NSDictionary *(^)(void (^)(NSUInteger, NSUInteger)))loader {
    self = [self initWithTitle:title loader:nil];
    if (self) _groupLoader = [loader copy];
    return self;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = UIColor.systemBackgroundColor;

    _modeControl = [[UISegmentedControl alloc] initWithItems:self.browseMode ? @[@"Thư mục", @"Ngày", @"Giờ"] : @[@"Thư mục", @"Ngày"]];
    _modeControl.selectedSegmentIndex = self.browseMode ? 1 : 0;
    self.groupMode = _modeControl.selectedSegmentIndex;
    [_modeControl addTarget:self action:@selector(modeChanged) forControlEvents:UIControlEventValueChanged];
    self.navigationItem.titleView = _modeControl;
    _modeControl.enabled = NO;

    UICollectionViewFlowLayout *layout = [UICollectionViewFlowLayout new];
    layout.minimumInteritemSpacing = 3;
    layout.minimumLineSpacing = 3;
    layout.sectionInset = UIEdgeInsetsMake(2, 6, 14, 6);
    layout.sectionHeadersPinToVisibleBounds = YES;

    _collectionView = [[UICollectionView alloc] initWithFrame:self.view.bounds collectionViewLayout:layout];
    _collectionView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    _collectionView.backgroundColor = UIColor.systemBackgroundColor;
    _collectionView.dataSource = self;
    _collectionView.delegate = self;
    _collectionView.alwaysBounceVertical = YES;
    [_collectionView registerClass:APAssetCell.class forCellWithReuseIdentifier:@"c"];
    [_collectionView registerClass:APGroupHeader.class forSupplementaryViewOfKind:UICollectionElementKindSectionHeader withReuseIdentifier:@"h"];
    [self.view addSubview:_collectionView];

    UIPanGestureRecognizer *pan = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(pan:)];
    pan.delegate = self;
    [_collectionView addGestureRecognizer:pan];

    [self buildBar];

    _spinner = [[UIActivityIndicatorView alloc] initWithFrame:CGRectZero]; _spinner.activityIndicatorViewStyle = UIActivityIndicatorViewStyleLarge;
    _spinner.translatesAutoresizingMaskIntoConstraints = NO;
    [self.view addSubview:_spinner];
    _emptyLabel = [UILabel new];
    _emptyLabel.translatesAutoresizingMaskIntoConstraints = NO;
    _emptyLabel.textColor = UIColor.secondaryLabelColor;
    _emptyLabel.textAlignment = NSTextAlignmentCenter;
    _emptyLabel.numberOfLines = 0;
    _emptyLabel.text = @"Đang quét…";
    [self.view addSubview:_emptyLabel];
    [NSLayoutConstraint activateConstraints:@[
        [_spinner.centerXAnchor constraintEqualToAnchor:self.view.centerXAnchor],
        [_spinner.centerYAnchor constraintEqualToAnchor:self.view.centerYAnchor constant:-30],
        [_emptyLabel.topAnchor constraintEqualToAnchor:_spinner.bottomAnchor constant:14],
        [_emptyLabel.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor constant:30],
        [_emptyLabel.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor constant:-30],
    ]];
    [_spinner startAnimating];

    if (self.groupLoader) { [self loadGroups]; return; }

    dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
        NSArray<PHAsset *> *list = self.loader ? self.loader() : @[];
        NSDictionary *folders = [self buildFolderMap:list];
        dispatch_async(dispatch_get_main_queue(), ^{
            self.assets = list;
            self.folderOf = folders;
            if (!self.browseMode) for (PHAsset *a in list) [self.selected addObject:a.localIdentifier];
            [self.spinner stopAnimating];
            self.emptyLabel.hidden = list.count > 0;
            self.emptyLabel.text = self.browseMode ? @"Không có ảnh nào trong ngày đã chọn."
                                                   : @"Không có mục nào khớp.\nẢnh Yêu thích / Ẩn / album được giữ đã được bỏ qua.";
            self.modeControl.enabled = list.count > 0;
            [self regroup];
        });
    });
}

#pragma mark - thumbnail du phong

- (void)fallbackThumbFor:(PHAsset *)a size:(CGSize)size completion:(void (^)(UIImage *img, NSString *reason))done {
    PHImageRequestOptions *o = [PHImageRequestOptions new];
    o.networkAccessAllowed = YES;
    o.version = PHImageRequestOptionsVersionCurrent;
    o.deliveryMode = PHImageRequestOptionsDeliveryModeHighQualityFormat;
    if (a.mediaType == PHAssetMediaTypeVideo) {
        // video: lay khung hinh dau
        [self.imageManager requestAVAssetForVideo:a options:nil resultHandler:^(AVAsset *av, AVAudioMix *mix, NSDictionary *info) {
            UIImage *img = nil;
            if (av) {
                AVAssetImageGenerator *g = [AVAssetImageGenerator assetImageGeneratorWithAsset:av];
                g.appliesPreferredTrackTransform = YES;
                g.maximumSize = size;
                CGImageRef cg = [g copyCGImageAtTime:kCMTimeZero actualTime:NULL error:nil];
                if (cg) { img = [UIImage imageWithCGImage:cg]; CGImageRelease(cg); }
            }
            dispatch_async(dispatch_get_main_queue(), ^{ done(img, img ? nil : @"Video lỗi"); });
        }];
        return;
    }
    [APDecodeQueue() addOperationWithBlock:^{
        gAPOrigReason = nil;
        UIImage *img = APThumbFromOriginal(a, MAX(size.width, size.height));
        NSString *why = gAPOrigReason ?: @"?";
        dispatch_async(dispatch_get_main_queue(), ^{ done(img, img ? nil : why); });
    }];
}

// Tai truoc anh thu nho quanh vung dang xem
- (void)scrollViewDidScroll:(UIScrollView *)sv {
    if (!self.groups.count) return;
    NSArray *vis = self.collectionView.indexPathsForVisibleItems;
    if (!vis.count) return;
    NSIndexPath *last = [vis valueForKeyPath:@"@max.self"];
    NSMutableArray *ahead = [NSMutableArray array];
    NSInteger sec = last.section, item = last.item + 1;
    while (ahead.count < 24 && sec < (NSInteger)self.groups.count) {
        NSInteger cnt = [self.collectionView numberOfItemsInSection:sec];
        if (item < cnt) { [ahead addObject:[self assetAt:[NSIndexPath indexPathForItem:item inSection:sec]]]; item++; }
        else { sec++; item = 0; }
    }
    if (!ahead.count) return;
    CGFloat scale = UIScreen.mainScreen.scale;
    CGSize size = [self collectionView:self.collectionView layout:self.collectionView.collectionViewLayout sizeForItemAtIndexPath:last];
    PHImageRequestOptions *o = [PHImageRequestOptions new];
    o.resizeMode = PHImageRequestOptionsResizeModeFast;
    o.networkAccessAllowed = YES;
    [self.imageManager startCachingImagesForAssets:ahead targetSize:CGSizeMake(size.width * scale, size.height * scale)
                                       contentMode:PHImageContentModeAspectFill options:o];
}

#pragma mark - data

- (void)loadGroups {
    self.navigationItem.titleView = nil;
    self.emptyLabel.text = @"Đang phân tích ảnh…";
    __weak typeof(self) ws = self;
    __block CFAbsoluteTime last = 0;
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
        NSDictionary *r = ws.groupLoader(^(NSUInteger done, NSUInteger total) {
            CFAbsoluteTime now = CFAbsoluteTimeGetCurrent();
            if (now - last < 0.1 && done < total) return;
            last = now;
            dispatch_async(dispatch_get_main_queue(), ^{
                ws.emptyLabel.text = [NSString stringWithFormat:@"Đang phân tích ảnh…\n%lu / %lu  (%.0f%%)",
                                      (unsigned long)done, (unsigned long)total, total ? 100.0 * done / total : 0];
            });
        });
        dispatch_async(dispatch_get_main_queue(), ^{
            ws.fixedGroups = r[@"groups"];
            ws.keepIDs = r[@"keep"] ?: [NSSet set];
            NSMutableArray *all = [NSMutableArray array];
            for (NSDictionary *g in ws.fixedGroups) [all addObjectsFromArray:g[@"assets"]];
            ws.assets = all;
            for (PHAsset *a in all) if (![ws.keepIDs containsObject:a.localIdentifier]) [ws.selected addObject:a.localIdentifier];
            [ws.spinner stopAnimating];
            ws.emptyLabel.hidden = all.count > 0;
            ws.emptyLabel.text = @"Không tìm thấy ảnh trùng 🎉";
            [ws regroup];
        });
    });
}

// Moi anh gan vao 1 thu muc: album nguoi dung (Facebook, Zalo, ...) neu co,
// neu khong thi theo loai: Anh chup man hinh / Video / Thu vien.
- (NSDictionary *)buildFolderMap:(NSArray<PHAsset *> *)list {
    NSMutableSet *ids = [NSMutableSet set];
    for (PHAsset *a in list) [ids addObject:a.localIdentifier];
    NSMutableDictionary *map = [NSMutableDictionary dictionary];
    if (!ids.count) return map;

    PHFetchResult<PHAssetCollection *> *albums =
        [PHAssetCollection fetchAssetCollectionsWithType:PHAssetCollectionTypeAlbum subtype:PHAssetCollectionSubtypeAny options:[APCleaner fetchOptions]];
    [albums enumerateObjectsUsingBlock:^(PHAssetCollection *col, NSUInteger i, BOOL *stop) {
        NSString *name = col.localizedTitle.length ? col.localizedTitle : @"Album";
        [[PHAsset fetchAssetsInAssetCollection:col options:[APCleaner fetchOptions]] enumerateObjectsUsingBlock:^(PHAsset *a, NSUInteger j, BOOL *s) {
            if ([ids containsObject:a.localIdentifier] && !map[a.localIdentifier]) map[a.localIdentifier] = name;
        }];
    }];
    for (PHAsset *a in list) {
        if (map[a.localIdentifier]) continue;
        if (a.mediaType == PHAssetMediaTypeVideo) map[a.localIdentifier] = @"Video";
        else if (a.mediaSubtypes & PHAssetMediaSubtypePhotoScreenshot) map[a.localIdentifier] = @"Ảnh chụp màn hình";
        else map[a.localIdentifier] = @"Thư viện (không thuộc album)";
    }
    return map;
}

- (void)regroup {
    if (self.fixedGroups) {
        NSMutableSet *alive = [NSMutableSet set];
        for (PHAsset *a in self.assets) [alive addObject:a.localIdentifier];
        NSMutableArray *groups = [NSMutableArray array];
        for (NSDictionary *g in self.fixedGroups) {
            NSMutableArray *left = [NSMutableArray array];
            for (PHAsset *a in g[@"assets"]) if ([alive containsObject:a.localIdentifier]) [left addObject:a];
            if (left.count >= 2) [groups addObject:@{@"title": g[@"title"], @"assets": left}];
        }
        self.groups = groups;
        [self.collectionView reloadData];
        [self updateBar];
        return;
    }
    NSMutableDictionary<NSString *, NSMutableArray *> *buckets = [NSMutableDictionary dictionary];
    NSMutableArray<NSString *> *order = [NSMutableArray array];
    NSDateFormatter *f = [NSDateFormatter new];
    f.locale = [NSLocale localeWithLocaleIdentifier:@"vi_VN"];
    f.dateFormat = @"EEEE, dd/MM/yyyy";

    NSDateFormatter *hf = [NSDateFormatter new];
    hf.locale = [NSLocale localeWithLocaleIdentifier:@"vi_VN"];
    hf.dateFormat = @"EEEE dd/MM · HH:00";
    NSArray *sorted = self.groupMode >= 1
        ? [self.assets sortedArrayUsingDescriptors:@[[NSSortDescriptor sortDescriptorWithKey:@"creationDate" ascending:NO]]]
        : self.assets;
    for (PHAsset *a in sorted) {
        NSString *key;
        if (self.groupMode == 0) key = self.folderOf[a.localIdentifier] ?: @"Khác";
        else if (!a.creationDate) key = @"Không rõ ngày";
        else if (self.groupMode == 2) {
            NSDateComponents *c = [NSCalendar.currentCalendar components:NSCalendarUnitHour fromDate:a.creationDate];
            key = [NSString stringWithFormat:@"%@–%02ld:59", [hf stringFromDate:a.creationDate].capitalizedString, (long)c.hour];
        } else key = [f stringFromDate:a.creationDate].capitalizedString;
        if (!buckets[key]) { buckets[key] = [NSMutableArray array]; [order addObject:key]; }
        [buckets[key] addObject:a];
    }
    if (self.groupMode == 0) {
        // thu muc nhieu anh len truoc
        [order sortUsingComparator:^NSComparisonResult(NSString *x, NSString *y) {
            return [@(buckets[y].count) compare:@(buckets[x].count)];
        }];
    }
    if (self.browseMode && self.groupMode >= 1) {
        // trong moi ngay / moi gio: xep tu som den muon (sang -> toi)
        for (NSString *k in order)
            [buckets[k] sortUsingDescriptors:@[[NSSortDescriptor sortDescriptorWithKey:@"creationDate" ascending:YES]]];
    }
    NSMutableArray *groups = [NSMutableArray array];
    for (NSString *k in order) [groups addObject:@{@"title": k, @"assets": buckets[k]}];
    self.groups = groups;
    [self.collectionView reloadData];
    [self updateBar];
}

- (void)modeChanged {
    self.groupMode = self.modeControl.selectedSegmentIndex;
    [self.collapsed removeAllObjects];
    [self regroup];
}

- (PHAsset *)assetAt:(NSIndexPath *)ip { return self.groups[ip.section][@"assets"][ip.item]; }

- (NSInteger)stateForGroup:(NSInteger)s {
    NSUInteger n = 0, total = 0;
    for (PHAsset *a in self.groups[s][@"assets"]) {
        BOOL sel = [self.selected containsObject:a.localIdentifier];
        if ([self.keepIDs containsObject:a.localIdentifier] && !sel) continue; // anh "Giu lai" khong tinh
        total++;
        if (sel) n++;
    }
    return n == 0 ? 0 : (n == total ? 2 : 1);
}

#pragma mark - bottom bar

- (void)buildBar {
    _bar = [[UIVisualEffectView alloc] initWithEffect:[UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemChromeMaterial]];
    _bar.translatesAutoresizingMaskIntoConstraints = NO;
    [self.view addSubview:_bar];

    _barLabel = [UILabel new];
    _barLabel.font = [UIFont systemFontOfSize:14 weight:UIFontWeightMedium];
    _barLabel.textColor = UIColor.secondaryLabelColor;
    _barLabel.translatesAutoresizingMaskIntoConstraints = NO;

    UIButtonConfiguration *cfg = [UIButtonConfiguration filledButtonConfiguration];
    cfg.baseBackgroundColor = UIColor.systemRedColor;
    cfg.cornerStyle = UIButtonConfigurationCornerStyleLarge;
    cfg.image = [UIImage systemImageNamed:@"trash.fill"];
    cfg.imagePadding = 6;
    _deleteButton = [UIButton buttonWithConfiguration:cfg primaryAction:nil];
    [_deleteButton addTarget:self action:@selector(confirmDelete) forControlEvents:UIControlEventTouchUpInside];

    UIButtonConfiguration *scfg = [UIButtonConfiguration filledButtonConfiguration];
    scfg.baseBackgroundColor = UIColor.systemBlueColor;
    scfg.cornerStyle = UIButtonConfigurationCornerStyleLarge;
    scfg.image = [UIImage systemImageNamed:@"square.and.arrow.up"];
    scfg.imagePadding = 6;
    _shareButton = [UIButton buttonWithConfiguration:scfg primaryAction:nil];
    [_shareButton addTarget:self action:@selector(shareSelected) forControlEvents:UIControlEventTouchUpInside];
    _shareButton.hidden = !self.browseMode;

    UIButtonConfiguration *dcfg = [UIButtonConfiguration filledButtonConfiguration];
    dcfg.baseBackgroundColor = UIColor.systemIndigoColor;
    dcfg.cornerStyle = UIButtonConfigurationCornerStyleLarge;
    dcfg.image = [UIImage systemImageNamed:@"plus.square.on.square"];
    dcfg.imagePadding = 5;
    _dupButton = [UIButton buttonWithConfiguration:dcfg primaryAction:nil];
    [_dupButton addTarget:self action:@selector(duplicateSelected) forControlEvents:UIControlEventTouchUpInside];
    _dupButton.hidden = !self.browseMode;

    UIButtonConfiguration *ccfg = [UIButtonConfiguration filledButtonConfiguration];
    ccfg.baseBackgroundColor = UIColor.systemTealColor;
    ccfg.cornerStyle = UIButtonConfigurationCornerStyleLarge;
    ccfg.image = [UIImage systemImageNamed:@"doc.on.doc"];
    _pasteCopyButton = [UIButton buttonWithConfiguration:ccfg primaryAction:nil];
    [_pasteCopyButton addTarget:self action:@selector(copySelected) forControlEvents:UIControlEventTouchUpInside];
    _pasteCopyButton.hidden = !self.browseMode;

    UIStackView *buttons = [[UIStackView alloc] initWithArrangedSubviews:@[_shareButton, _pasteCopyButton, _dupButton, _deleteButton]];
    buttons.axis = UILayoutConstraintAxisHorizontal;
    buttons.spacing = self.browseMode ? 6 : 8;
    buttons.distribution = UIStackViewDistributionFillEqually;
    buttons.translatesAutoresizingMaskIntoConstraints = NO;

    UIButton *all = [UIButton buttonWithType:UIButtonTypeSystem];
    all.translatesAutoresizingMaskIntoConstraints = NO;
    [all setTitle:@"Chọn / bỏ tất cả" forState:UIControlStateNormal];
    all.titleLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightSemibold];
    [all addTarget:self action:@selector(toggleAll) forControlEvents:UIControlEventTouchUpInside];

    [_bar.contentView addSubview:_barLabel];
    [_bar.contentView addSubview:all];
    [_bar.contentView addSubview:buttons];

    [NSLayoutConstraint activateConstraints:@[
        [_bar.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor],
        [_bar.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor],
        [_bar.bottomAnchor constraintEqualToAnchor:self.view.bottomAnchor],
        [all.leadingAnchor constraintEqualToAnchor:_bar.contentView.leadingAnchor constant:16],
        [all.topAnchor constraintEqualToAnchor:_bar.contentView.topAnchor constant:10],
        [_barLabel.trailingAnchor constraintEqualToAnchor:_bar.contentView.trailingAnchor constant:-16],
        [_barLabel.centerYAnchor constraintEqualToAnchor:all.centerYAnchor],
        [buttons.leadingAnchor constraintEqualToAnchor:_bar.contentView.leadingAnchor constant:16],
        [buttons.trailingAnchor constraintEqualToAnchor:_bar.contentView.trailingAnchor constant:-16],
        [buttons.topAnchor constraintEqualToAnchor:all.bottomAnchor constant:8],
        [buttons.heightAnchor constraintEqualToConstant:self.browseMode ? 58 : 50],
        [buttons.bottomAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.bottomAnchor constant:-8],
    ]];
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    UIEdgeInsets inset = self.collectionView.contentInset;
    inset.bottom = self.bar.frame.size.height - self.view.safeAreaInsets.bottom + 8;
    self.collectionView.contentInset = inset;
    self.collectionView.verticalScrollIndicatorInsets = inset;
}

- (void)setButton:(UIButton *)b title:(NSString *)title {
    UIButtonConfiguration *cfg = b.configuration;
    cfg.attributedTitle = [[NSAttributedString alloc] initWithString:title
                                                          attributes:@{NSFontAttributeName: [UIFont systemFontOfSize:self.browseMode ? 13 : 17 weight:UIFontWeightBold]}];
    cfg.imagePlacement = self.browseMode ? NSDirectionalRectEdgeTop : NSDirectionalRectEdgeLeading;
    cfg.imagePadding = self.browseMode ? 2 : 6;
    b.configuration = cfg;
}

- (void)updateBar {
    NSUInteger n = self.selected.count;
    if (self.browseMode) {
        self.barLabel.text = [NSString stringWithFormat:@"Tìm thấy %lu · chọn %lu", (unsigned long)self.assets.count, (unsigned long)n];
        [self setButton:self.shareButton title:@"Chia sẻ"];
        [self setButton:self.dupButton title:@"Nhân bản"];
        [self setButton:self.pasteCopyButton title:@"Sao chép"];
        self.pasteCopyButton.enabled = n > 0;
        [self setButton:self.deleteButton title:n ? [NSString stringWithFormat:@"Xoá %lu", (unsigned long)n] : @"Xoá"];
        self.shareButton.enabled = n > 0;
        self.dupButton.enabled = n > 0;
    } else {
        self.barLabel.text = [NSString stringWithFormat:@"Đã chọn %lu / %lu", (unsigned long)n, (unsigned long)self.assets.count];
        [self setButton:self.deleteButton title:n ? [NSString stringWithFormat:@"Xoá %lu mục đã chọn", (unsigned long)n] : @"Chưa chọn mục nào"];
    }
    self.deleteButton.enabled = n > 0;
}

- (NSArray<PHAsset *> *)selectedAssets {
    NSMutableArray<PHAsset *> *list = [NSMutableArray array];
    for (PHAsset *a in self.assets) if ([self.selected containsObject:a.localIdentifier]) [list addObject:a];
    return list;
}

- (UIAlertController *)showHUD:(NSString *)title {
    UIAlertController *hud = [UIAlertController alertControllerWithTitle:title message:@" " preferredStyle:UIAlertControllerStyleAlert];
    [self presentViewController:hud animated:YES completion:nil];
    return hud;
}

// Dong HUD an toan (ke ca khi HUD chua hien xong) roi chay tiep
- (void)closeHUD:(UIAlertController *)hud then:(void (^)(void))then {
    if (hud.presentingViewController) [hud dismissViewControllerAnimated:YES completion:then];
    else dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.3 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        if (hud.presentingViewController) [hud dismissViewControllerAnimated:YES completion:then];
        else if (then) then();
    });
}

// Lay du lieu anh (ban da chinh sua neu co) - goi o background
static NSData *APImageData(PHAsset *a, NSString **uti) {
    PHImageRequestOptions *o = [PHImageRequestOptions new];
    o.synchronous = YES;
    o.networkAccessAllowed = YES;
    o.version = PHImageRequestOptionsVersionCurrent;
    o.deliveryMode = PHImageRequestOptionsDeliveryModeHighQualityFormat;
    __block NSData *data = nil;
    __block NSString *type = nil;
    [[PHImageManager defaultManager] requestImageDataAndOrientationForAsset:a options:o
        resultHandler:^(NSData *d, NSString *u, CGImagePropertyOrientation ori, NSDictionary *info) { data = d; type = u; }];
    if (uti) *uti = type;
    return data;
}

// Lay file video (URL tren may) - goi o background
static NSURL *APVideoURL(PHAsset *a) {
    PHVideoRequestOptions *o = [PHVideoRequestOptions new];
    o.networkAccessAllowed = YES;
    o.version = PHVideoRequestOptionsVersionCurrent;
    o.deliveryMode = PHVideoRequestOptionsDeliveryModeHighQualityFormat;
    __block NSURL *url = nil;
    dispatch_semaphore_t sem = dispatch_semaphore_create(0);
    [[PHImageManager defaultManager] requestAVAssetForVideo:a options:o resultHandler:^(AVAsset *av, AVAudioMix *mix, NSDictionary *info) {
        if ([av isKindOfClass:AVURLAsset.class]) url = ((AVURLAsset *)av).URL;
        dispatch_semaphore_signal(sem);
    }];
    dispatch_semaphore_wait(sem, dispatch_time(DISPATCH_TIME_NOW, (int64_t)(120 * NSEC_PER_SEC)));
    return url;
}

static NSString *APExt(NSString *uti) {
    if ([uti containsString:@"heic"] || [uti containsString:@"heif"]) return @"heic";
    if ([uti containsString:@"png"]) return @"png";
    if ([uti containsString:@"gif"]) return @"gif";
    return @"jpg";
}

- (void)shareSelected {
    NSArray<PHAsset *> *list = [self selectedAssets];
    if (!list.count) return;
    if (list.count > 100) { [self showAlert:@"Nhiều quá" message:@"Chia sẻ tối đa 100 mục mỗi lần."]; return; }
    UIAlertController *hud = [self showHUD:@"Đang chuẩn bị…"];

    NSString *dir = [NSSearchPathForDirectoriesInDomains(NSCachesDirectory, NSUserDomainMask, YES).firstObject stringByAppendingPathComponent:@"AutoPurgeShare"];
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
        NSMutableArray *items = [NSMutableArray array];
        @try {
            NSFileManager *fm = NSFileManager.defaultManager;
            [fm removeItemAtPath:dir error:nil];
            BOOL dirOK = [fm createDirectoryAtPath:dir withIntermediateDirectories:YES attributes:nil error:nil];
            NSUInteger i = 0;
            for (PHAsset *a in list) {
                i++;
                NSString *msg = [NSString stringWithFormat:@"%lu / %lu", (unsigned long)i, (unsigned long)list.count];
                dispatch_async(dispatch_get_main_queue(), ^{ hud.message = msg; });
                @autoreleasepool {
                    if (a.mediaType == PHAssetMediaTypeVideo) {
                        NSURL *u = APVideoURL(a);
                        if (u) [items addObject:u];
                    } else {
                        NSString *uti = nil;
                        NSData *data = APImageData(a, &uti);
                        if (!data) continue;
                        NSURL *u = [NSURL fileURLWithPath:[dir stringByAppendingPathComponent:
                                    [NSString stringWithFormat:@"IMG_%03lu.%@", (unsigned long)i, APExt(uti)]]];
                        if (dirOK && [data writeToURL:u atomically:YES]) [items addObject:u];
                        else { UIImage *img = [UIImage imageWithData:data]; if (img) [items addObject:img]; }
                    }
                }
            }
        } @catch (NSException *e) {
            NSLog(@"[AutoPurge] share error %@", e);
        }
        dispatch_async(dispatch_get_main_queue(), ^{
            [self closeHUD:hud then:^{
                if (!items.count) { [self showAlert:@"Lỗi" message:@"Không lấy được ảnh (ảnh trên iCloud chưa tải?)."]; return; }
                UIActivityViewController *av = [[UIActivityViewController alloc] initWithActivityItems:items applicationActivities:nil];
                // Neu khong co GPU (Metal), icon AirDrop lam crash Core Image -> an AirDrop cho an toan
                id<MTLDevice> gpu = MTLCreateSystemDefaultDevice();
                if (!gpu) av.excludedActivityTypes = @[UIActivityTypeAirDrop];
                av.popoverPresentationController.sourceView = self.shareButton;
                av.popoverPresentationController.sourceRect = self.shareButton.bounds;
                [self presentViewController:av animated:YES completion:nil];
            }];
        });
    });
}

// Sao chep vao bo nho tam: dan duoc vao Facebook, Zalo, Messenger, Ghi chu...
- (void)copySelected {
    NSArray<PHAsset *> *list = [self selectedAssets];
    if (!list.count) return;
    if (list.count > 30) { [self showAlert:@"Nhiều quá" message:@"Sao chép tối đa 30 mục mỗi lần (bộ nhớ tạm có giới hạn)."]; return; }
    UIAlertController *hud = [self showHUD:@"Đang sao chép…"];
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
        NSMutableArray<NSDictionary *> *items = [NSMutableArray array];
        NSUInteger i = 0, videos = 0;
        for (PHAsset *a in list) {
            i++;
            NSString *msg = [NSString stringWithFormat:@"%lu / %lu", (unsigned long)i, (unsigned long)list.count];
            dispatch_async(dispatch_get_main_queue(), ^{ hud.message = msg; });
            @autoreleasepool {
                @try {
                    if (a.mediaType == PHAssetMediaTypeVideo) {
                        NSURL *u = APVideoURL(a);
                        NSData *d = u ? [NSData dataWithContentsOfURL:u options:NSDataReadingMappedIfSafe error:nil] : nil;
                        if (d) {
                            NSString *type = [u.pathExtension.lowercaseString isEqualToString:@"mp4"] ? @"public.mpeg-4" : @"com.apple.quicktime-movie";
                            [items addObject:@{type: d}];
                            videos++;
                        }
                    } else {
                        NSString *uti = nil;
                        NSData *d = APImageData(a, &uti);
                        if (!d) continue;
                        if ([uti containsString:@"jpeg"] || [uti containsString:@"png"]) {
                            [items addObject:@{([uti containsString:@"png"] ? @"public.png" : @"public.jpeg"): d}];
                        } else {
                            // HEIC: de cho, lat nua nho SpringBoard chuyen sang JPEG day du
                            [items addObject:[@{uti ?: @"public.heic": d, @"_asset": a} mutableCopy]];
                        }
                    }
                } @catch (NSException *e) {}
            }
        }
        // Chuyen tat ca HEIC sang JPEG day du qua SpringBoard
        NSMutableArray *heicIdx = [NSMutableArray array], *heicData = [NSMutableArray array];
        for (NSUInteger k = 0; k < items.count; k++) {
            NSMutableDictionary *it = (NSMutableDictionary *)items[k];
            if (!it[@"_asset"]) continue;
            for (NSString *key in it.allKeys) if (![key isEqualToString:@"_asset"]) { [heicData addObject:it[key]]; break; }
            [heicIdx addObject:@(k)];
        }
        BOOL sbOK = YES;
        if (heicData.count) {
            dispatch_async(dispatch_get_main_queue(), ^{ hud.message = @"Đang chuyển sang JPEG gốc…"; });
            NSArray *jpgs = APConvertViaSpringBoard(heicData);
            for (NSUInteger k = 0; k < heicIdx.count; k++) {
                NSMutableDictionary *it = (NSMutableDictionary *)items[[heicIdx[k] unsignedIntegerValue]];
                PHAsset *a = it[@"_asset"];
                [it removeObjectForKey:@"_asset"];
                id j = jpgs[k];
                if ([j isKindOfClass:NSData.class]) {
                    it[@"public.jpeg"] = j;
                } else {
                    sbOK = NO; // du phong: anh xem truoc cua app Anh (nho hon)
                    NSString *tp = [APPhotosThumbPath(a) componentsSeparatedByString:@"\n"].firstObject;
                    NSData *t = tp ? [NSData dataWithContentsOfFile:tp] : nil;
                    if (t.length) it[@"public.jpeg"] = t;
                }
            }
        }
        dispatch_async(dispatch_get_main_queue(), ^{
            [self closeHUD:hud then:^{
                if (!items.count) { [self showAlert:@"Lỗi" message:@"Không lấy được ảnh (ảnh trên iCloud chưa tải?)."]; return; }
                UIPasteboard.generalPasteboard.items = items;
                [[UINotificationFeedbackGenerator new] notificationOccurred:UINotificationFeedbackTypeSuccess];
                [self showAlert:sbOK ? @"Đã sao chép" : @"Đã sao chép (chất lượng thấp)"
                        message:[NSString stringWithFormat:@"%lu mục%@ đã vào bộ nhớ tạm.\nMở Facebook / Zalo / Messenger rồi giữ ô nhập → Dán.%@",
                                 (unsigned long)items.count, videos ? [NSString stringWithFormat:@" (%lu video)", (unsigned long)videos] : @"",
                                 sbOK ? @"" : @"\n\n⚠️ Chưa chuyển được sang JPEG gốc nên ảnh bị nhỏ. Hãy respring (hoặc khởi động lại userspace) rồi thử lại."]];
            }];
        });
    });
}

// Nhan ban: tao ban sao moi, giu nguyen ngay chup + vi tri, them vao album dang tim (neu la album cua ban)
- (void)duplicateSelected {
    NSArray<PHAsset *> *list = [self selectedAssets];
    if (!list.count) return;
    if (list.count > 200) { [self showAlert:@"Nhiều quá" message:@"Nhân bản tối đa 200 mục mỗi lần."]; return; }
    UIAlertController *hud = [self showHUD:@"Đang nhân bản…"];
    NSString *albumID = self.albumID;

    dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
        PHAssetCollection *album = nil;
        if (albumID.length) {
            PHAssetCollection *c = [PHAssetCollection fetchAssetCollectionsWithLocalIdentifiers:@[albumID] options:[APCleaner fetchOptions]].firstObject;
            if (c.assetCollectionType == PHAssetCollectionTypeAlbum && [c canPerformEditOperation:PHCollectionEditOperationAddContent]) album = c;
        }
        NSUInteger ok = 0, i = 0;
        NSString *lastErr = nil;
        for (PHAsset *a in list) {
            i++;
            NSString *msg = [NSString stringWithFormat:@"%lu / %lu", (unsigned long)i, (unsigned long)list.count];
            dispatch_async(dispatch_get_main_queue(), ^{ hud.message = msg; });
            @autoreleasepool {
                @try {
                    NSData *data = nil;
                    NSURL *video = nil;
                    if (a.mediaType == PHAssetMediaTypeVideo) video = APVideoURL(a);
                    else data = APImageData(a, NULL);
                    if (!data && !video) { lastErr = @"Không đọc được ảnh gốc."; continue; }
                    NSError *err = nil;
                    BOOL done = [[APCleaner library] performChangesAndWait:^{
                        PHAssetCreationRequest *req = [PHAssetCreationRequest creationRequestForAsset];
                        if (video) {
                            PHAssetResourceCreationOptions *ro = [PHAssetResourceCreationOptions new];
                            ro.shouldMoveFile = NO;
                            [req addResourceWithType:PHAssetResourceTypeVideo fileURL:video options:ro];
                        } else {
                            [req addResourceWithType:PHAssetResourceTypePhoto data:data options:nil];
                        }
                        req.creationDate = a.creationDate;
                        req.location = a.location;
                        if (album && req.placeholderForCreatedAsset) {
                            [[PHAssetCollectionChangeRequest changeRequestForAssetCollection:album] addAssets:@[req.placeholderForCreatedAsset]];
                        }
                    } error:&err];
                    if (done) ok++; else lastErr = err.localizedDescription;
                } @catch (NSException *e) {
                    lastErr = e.reason;
                }
            }
        }
        dispatch_async(dispatch_get_main_queue(), ^{
            [self closeHUD:hud then:^{
                [[UINotificationFeedbackGenerator new] notificationOccurred:ok ? UINotificationFeedbackTypeSuccess : UINotificationFeedbackTypeError];
                NSString *m = [NSString stringWithFormat:@"Đã nhân bản %lu / %lu mục.%@", (unsigned long)ok, (unsigned long)list.count,
                               lastErr ? [NSString stringWithFormat:@"\nLỗi: %@", lastErr] : @""];
                [self showAlert:ok ? @"Xong" : @"Không nhân bản được" message:m];
                if (ok) [self reloadFromLoader];
            }];
        });
    });
}

// Quet lai (sau khi nhan ban) de ban sao hien trong ket qua
- (void)reloadFromLoader {
    if (!self.loader) return;
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
        NSArray<PHAsset *> *list = self.loader();
        NSDictionary *folders = [self buildFolderMap:list];
        dispatch_async(dispatch_get_main_queue(), ^{
            self.assets = list;
            self.folderOf = folders;
            NSMutableSet *alive = [NSMutableSet set];
            for (PHAsset *a in list) [alive addObject:a.localIdentifier];
            [self.selected intersectSet:alive];
            [self regroup];
        });
    });
}

- (void)refreshVisible {
    for (NSIndexPath *ip in self.collectionView.indexPathsForVisibleItems) {
        APAssetCell *c = (APAssetCell *)[self.collectionView cellForItemAtIndexPath:ip];
        [c setChecked:[self.selected containsObject:[self assetAt:ip].localIdentifier]];
    }
    for (NSIndexPath *ip in [self.collectionView indexPathsForVisibleSupplementaryElementsOfKind:UICollectionElementKindSectionHeader]) {
        APGroupHeader *h = (APGroupHeader *)[self.collectionView supplementaryViewForElementKind:UICollectionElementKindSectionHeader atIndexPath:ip];
        [h setState:[self stateForGroup:ip.section] collapsed:[self.collapsed containsObject:self.groups[ip.section][@"title"]]];
    }
    [self updateBar];
}

#pragma mark - actions

- (void)toggleAll {
    NSUInteger selectable = 0;
    for (PHAsset *a in self.assets) if (![self.keepIDs containsObject:a.localIdentifier]) selectable++;
    if (self.selected.count >= selectable) [self.selected removeAllObjects];
    else for (PHAsset *a in self.assets) if (![self.keepIDs containsObject:a.localIdentifier]) [self.selected addObject:a.localIdentifier];
    [[UISelectionFeedbackGenerator new] selectionChanged];
    [self refreshVisible];
}

- (void)toggleGroup:(NSInteger)s {
    BOOL selectAll = [self stateForGroup:s] != 2;
    for (PHAsset *a in self.groups[s][@"assets"]) {
        if (selectAll && [self.keepIDs containsObject:a.localIdentifier]) continue; // khong tu tick anh Giu lai
        if (selectAll) [self.selected addObject:a.localIdentifier];
        else [self.selected removeObject:a.localIdentifier];
    }
    [[UISelectionFeedbackGenerator new] selectionChanged];
    [self refreshVisible];
}

- (void)toggleCollapse:(NSInteger)s {
    NSString *t = self.groups[s][@"title"];
    if ([self.collapsed containsObject:t]) [self.collapsed removeObject:t];
    else [self.collapsed addObject:t];
    [UIView performWithoutAnimation:^{
        [self.collectionView reloadSections:[NSIndexSet indexSetWithIndex:s]];
    }];
}

- (void)confirmDelete {
    NSMutableArray<PHAsset *> *list = [NSMutableArray array];
    for (PHAsset *a in self.assets) if ([self.selected containsObject:a.localIdentifier]) [list addObject:a];
    if (!list.count) return;

    UIAlertController *a = [UIAlertController alertControllerWithTitle:[NSString stringWithFormat:@"Xoá %lu mục?", (unsigned long)list.count]
                                                               message:@"Các mục sẽ vào \"Đã xoá gần đây\" và có thể khôi phục trong 30 ngày."
                                                        preferredStyle:UIAlertControllerStyleActionSheet];
    [a addAction:[UIAlertAction actionWithTitle:[NSString stringWithFormat:@"Xoá %lu mục", (unsigned long)list.count] style:UIAlertActionStyleDestructive handler:^(UIAlertAction *x) {
        [APCleaner deleteAssets:list completion:^(BOOL ok, NSError *err) {
            dispatch_async(dispatch_get_main_queue(), ^{
                if (!ok) {
                    if (err) [self showAlert:@"Không xoá được" message:err.localizedDescription];
                    return;
                }
                NSUserDefaults *d = [APCleaner prefs];
                [d setInteger:[d integerForKey:@"totalDeleted"] + list.count forKey:@"totalDeleted"];
                NSSet *gone = [NSSet setWithArray:[list valueForKey:@"localIdentifier"]];
                NSMutableArray *left = [NSMutableArray array];
                for (PHAsset *p in self.assets) if (![gone containsObject:p.localIdentifier]) [left addObject:p];
                self.assets = left;
                [self.selected minusSet:gone];
                [self regroup];
                [[UINotificationFeedbackGenerator new] notificationOccurred:UINotificationFeedbackTypeSuccess];
                if (!left.count) {
                    self.emptyLabel.hidden = NO;
                    self.emptyLabel.text = [NSString stringWithFormat:@"Đã xoá %lu mục ✓", (unsigned long)list.count];
                } else {
                    [self showAlert:@"Xong" message:[NSString stringWithFormat:@"Đã xoá %lu mục. Còn %lu mục bạn giữ lại.", (unsigned long)list.count, (unsigned long)left.count]];
                }
            });
        }];
    }]];
    [a addAction:[UIAlertAction actionWithTitle:@"Huỷ" style:UIAlertActionStyleCancel handler:nil]];
    a.popoverPresentationController.sourceView = self.deleteButton;
    [self presentViewController:a animated:YES completion:nil];
}

- (void)showAlert:(NSString *)t message:(NSString *)m {
    UIAlertController *a = [UIAlertController alertControllerWithTitle:t message:m preferredStyle:UIAlertControllerStyleAlert];
    [a addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleDefault handler:nil]];
    [self presentViewController:a animated:YES completion:nil];
}

#pragma mark - collection

- (NSInteger)numberOfSectionsInCollectionView:(UICollectionView *)cv { return self.groups.count; }

- (NSInteger)collectionView:(UICollectionView *)cv numberOfItemsInSection:(NSInteger)s {
    if ([self.collapsed containsObject:self.groups[s][@"title"]]) return 0;
    return ((NSArray *)self.groups[s][@"assets"]).count;
}

- (CGSize)collectionView:(UICollectionView *)cv layout:(UICollectionViewLayout *)l sizeForItemAtIndexPath:(NSIndexPath *)ip {
    CGFloat w = cv.bounds.size.width - 12;
    CGFloat side = floor((w - 3 * 3) / 4);
    return CGSizeMake(side, side);
}

- (CGSize)collectionView:(UICollectionView *)cv layout:(UICollectionViewLayout *)l referenceSizeForHeaderInSection:(NSInteger)s {
    return CGSizeMake(cv.bounds.size.width, 58);
}

- (UICollectionReusableView *)collectionView:(UICollectionView *)cv viewForSupplementaryElementOfKind:(NSString *)kind atIndexPath:(NSIndexPath *)ip {
    APGroupHeader *h = [cv dequeueReusableSupplementaryViewOfKind:kind withReuseIdentifier:@"h" forIndexPath:ip];
    NSDictionary *g = self.groups[ip.section];
    NSArray<PHAsset *> *list = g[@"assets"];
    NSUInteger photos = 0, videos = 0, sel = 0;
    for (PHAsset *a in list) {
        if (a.mediaType == PHAssetMediaTypeVideo) videos++; else photos++;
        if ([self.selected containsObject:a.localIdentifier]) sel++;
    }
    NSMutableArray *parts = [NSMutableArray array];
    if (photos) [parts addObject:[NSString stringWithFormat:@"%lu ảnh", (unsigned long)photos]];
    if (videos) [parts addObject:[NSString stringWithFormat:@"%lu video", (unsigned long)videos]];
    if (self.browseMode && list.count) {
        NSDate *mn = nil, *mx = nil;
        for (PHAsset *a in list) {
            if (!a.creationDate) continue;
            if (!mn || [a.creationDate compare:mn] == NSOrderedAscending) mn = a.creationDate;
            if (!mx || [a.creationDate compare:mx] == NSOrderedDescending) mx = a.creationDate;
        }
        if (mn) {
            NSDateFormatter *tf = [NSDateFormatter new];
            tf.dateFormat = @"HH:mm";
            [parts addObject:[mn isEqualToDate:mx] ? [tf stringFromDate:mn]
                                                   : [NSString stringWithFormat:@"%@ → %@", [tf stringFromDate:mn], [tf stringFromDate:mx]]];
        }
    }
    [parts addObject:[NSString stringWithFormat:@"chọn %lu", (unsigned long)sel]];

    h.title.text = g[@"title"];
    h.count.text = [parts componentsJoinedByString:@" · "];
    [h setState:[self stateForGroup:ip.section] collapsed:[self.collapsed containsObject:g[@"title"]]];
    __weak typeof(self) ws = self;
    NSInteger s = ip.section;
    h.onToggleSelect = ^{ [ws toggleGroup:s]; [ws.collectionView reloadSections:[NSIndexSet indexSetWithIndex:s]]; };
    h.onToggleCollapse = ^{ [ws toggleCollapse:s]; };
    return h;
}

- (UICollectionViewCell *)collectionView:(UICollectionView *)cv cellForItemAtIndexPath:(NSIndexPath *)ip {
    APAssetCell *c = [cv dequeueReusableCellWithReuseIdentifier:@"c" forIndexPath:ip];
    PHAsset *a = [self assetAt:ip];
    c.assetID = a.localIdentifier;
    [c setChecked:[self.selected containsObject:a.localIdentifier]];

    if (self.browseMode && a.creationDate) {
        static NSDateFormatter *tf;
        static dispatch_once_t once;
        dispatch_once(&once, ^{ tf = [NSDateFormatter new]; tf.dateFormat = @"HH:mm"; });
        c.timeLabel.text = [NSString stringWithFormat:@" %@ ", [tf stringFromDate:a.creationDate]];
        c.timeLabel.hidden = NO;
    }
    if ([self.keepIDs containsObject:a.localIdentifier]) {
        c.badge.text = @" ★ Giữ lại ";
        c.badge.backgroundColor = UIColor.systemGreenColor;
    } else if (a.mediaType == PHAssetMediaTypeVideo) {
        NSInteger sec = (NSInteger)round(a.duration);
        c.badge.text = [NSString stringWithFormat:@"▶︎ %ld:%02ld", (long)(sec / 60), (long)(sec % 60)];
    } else if (a.mediaSubtypes & PHAssetMediaSubtypePhotoScreenshot) {
        c.badge.text = @"Chụp MH";
    }

    CGFloat scale = UIScreen.mainScreen.scale;
    CGSize size = [self collectionView:cv layout:cv.collectionViewLayout sizeForItemAtIndexPath:ip];
    CGSize target = CGSizeMake(size.width * scale, size.height * scale);
    NSString *aid = a.localIdentifier;

    UIImage *cached = [self.thumbCache objectForKey:aid];
    if (cached) { c.imageView.image = cached; return c; }
    [c setStatus:@"⏳"];

    PHImageRequestOptions *o = [PHImageRequestOptions new];
    o.deliveryMode = PHImageRequestOptionsDeliveryModeOpportunistic;
    o.resizeMode = PHImageRequestOptionsResizeModeFast;
    o.networkAccessAllowed = YES;
    __weak APAssetCell *wc = c;
    __weak typeof(self) ws = self;
    // Hen gio: iOS khong tra anh trong 1s (treo vi khong co GPU) -> tu doc file goc
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.0 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        if (![wc.assetID isEqualToString:aid]) return;
        if (wc.imageView.image || [ws.thumbCache objectForKey:aid]) {
            if (!wc.imageView.image) { wc.imageView.image = [ws.thumbCache objectForKey:aid]; [wc setStatus:nil]; }
            return;
        }
        if ([wc.statusLabel.text isEqualToString:@"⏳"]) [wc setStatus:@"⏳ iOS im lặng"];
        if (a.mediaType != PHAssetMediaTypeImage) return;
        [APDecodeQueue() addOperationWithBlock:^{
            if (![wc.assetID isEqualToString:aid]) return; // o da cuon di
            gAPOrigReason = nil;
            UIImage *fb = APThumbFromOriginal(a, MAX(target.width, target.height));
            NSString *why = gAPOrigReason ?: @"?";
            dispatch_async(dispatch_get_main_queue(), ^{
                if (!fb) {
                    if ([wc.assetID isEqualToString:aid] && !wc.imageView.image)
                        [wc setStatus:[NSString stringWithFormat:@"%@\nhẹn giờ: %@", wc.statusLabel.text ?: @"", why]];
                    return;
                }
                [ws.thumbCache setObject:fb forKey:aid];
                if ([wc.assetID isEqualToString:aid] && !wc.imageView.image) { wc.imageView.image = fb; [wc setStatus:nil]; }
            });
        }];
    });
    c.requestID = [self.imageManager requestImageForAsset:a targetSize:target contentMode:PHImageContentModeAspectFill options:o
                                            resultHandler:^(UIImage *img, NSDictionary *info) {
        BOOL degraded = [info[PHImageResultIsDegradedKey] boolValue];
        BOOL cancelled = [info[PHImageCancelledKey] boolValue];
        BOOL hadImg = img != nil, hadCG = img.CGImage != NULL;
        if (img) img = APRasterize(img, target);
        if (img && !APLooksBlack(img)) {
            if (!degraded) [ws.thumbCache setObject:img forKey:aid];
            if ([wc.assetID isEqualToString:aid]) { wc.imageView.image = img; [wc setStatus:nil]; }
            return;
        }
        if (cancelled) return;
        if ([wc.assetID isEqualToString:aid] && !wc.imageView.image)
            [wc setStatus:[NSString stringWithFormat:@"iOS%@: %@", degraded ? @"(nhỏ)" : @"", !hadImg ? @"rỗng" : (!hadCG ? @"ảnh ảo" : @"đen")]];
        if (degraded) return;
        // Bo tai nhanh tra ve rong -> thu cach 2: doc du lieu anh roi tu thu nho (ImageIO)
        BOOL inCloud = [info[PHImageResultIsInCloudKey] boolValue];
        [ws fallbackThumbFor:a size:target completion:^(UIImage *fb, NSString *reason) {
            if (fb) [ws.thumbCache setObject:fb forKey:aid];
            if (![wc.assetID isEqualToString:aid]) return;
            if (fb) { wc.imageView.image = fb; [wc setStatus:nil]; return; }
            [wc setStatus:[NSString stringWithFormat:@"%@\ntệp: %@", wc.statusLabel.text ?: @"", reason ?: @"?"]];
            return;
            [wc showProblem:inCloud ? @"icloud.slash" : @"exclamationmark.triangle.fill" text:inCloud ? @"iCloud" : reason];
        }];
    }];
    return c;
}

- (void)collectionView:(UICollectionView *)cv didSelectItemAtIndexPath:(NSIndexPath *)ip {
    [cv deselectItemAtIndexPath:ip animated:NO];
    NSString *aid = [self assetAt:ip].localIdentifier;
    if ([self.selected containsObject:aid]) [self.selected removeObject:aid]; else [self.selected addObject:aid];
    [[UISelectionFeedbackGenerator new] selectionChanged];
    [self refreshVisible];
}

// Giu lau: xem anh lon + menu nhanh
- (UIContextMenuConfiguration *)collectionView:(UICollectionView *)cv contextMenuConfigurationForItemAtIndexPath:(NSIndexPath *)ip point:(CGPoint)point {
    PHAsset *a = [self assetAt:ip];
    NSString *aid = a.localIdentifier;
    __weak typeof(self) ws = self;
    return [UIContextMenuConfiguration configurationWithIdentifier:nil previewProvider:^UIViewController *{
        UIViewController *vc = [UIViewController new];
        UIImageView *iv = [UIImageView new];
        iv.contentMode = UIViewContentModeScaleAspectFit;
        iv.backgroundColor = UIColor.blackColor;
        vc.view = iv;
        CGFloat w = MAX(1, a.pixelWidth), h = MAX(1, a.pixelHeight);
        CGFloat maxW = UIScreen.mainScreen.bounds.size.width - 40, maxH = UIScreen.mainScreen.bounds.size.height * 0.6;
        CGFloat k = MIN(maxW / w, maxH / h);
        vc.preferredContentSize = CGSizeMake(w * k, h * k);
        PHImageRequestOptions *o = [PHImageRequestOptions new];
        o.deliveryMode = PHImageRequestOptionsDeliveryModeOpportunistic;
        o.networkAccessAllowed = YES;
        [[PHImageManager defaultManager] requestImageForAsset:a targetSize:CGSizeMake(1200, 1200) contentMode:PHImageContentModeAspectFit options:o resultHandler:^(UIImage *img, NSDictionary *info) {
            if (img) img = APRasterize(img, CGSizeMake(1200, 1200));
        if (img && !APLooksBlack(img)) { iv.image = img; return; }
            if ([info[PHImageResultIsDegradedKey] boolValue]) return;
            [APDecodeQueue() addOperationWithBlock:^{
                UIImage *fb = APThumbFromOriginal(a, 1200);
                dispatch_async(dispatch_get_main_queue(), ^{ if (fb) iv.image = fb; });
            }];
        }];
        return vc;
    } actionProvider:^UIMenu *(NSArray<UIMenuElement *> *suggested) {
        BOOL on = [ws.selected containsObject:aid];
        UIAction *toggle = [UIAction actionWithTitle:on ? @"Bỏ chọn (giữ lại ảnh này)" : @"Chọn để xoá"
                                               image:[UIImage systemImageNamed:on ? @"circle" : @"checkmark.circle"]
                                          identifier:nil handler:^(UIAction *x) {
            if (on) [ws.selected removeObject:aid]; else [ws.selected addObject:aid];
            [ws refreshVisible];
        }];
        UIAction *group = [UIAction actionWithTitle:@"Chọn / bỏ cả nhóm này"
                                              image:[UIImage systemImageNamed:@"folder"]
                                         identifier:nil handler:^(UIAction *x) {
            [ws toggleGroup:ip.section];
        }];
        NSDateFormatter *f = [NSDateFormatter new];
        f.dateFormat = @"HH:mm:ss · dd/MM/yyyy";
        UIAction *info = [UIAction actionWithTitle:[NSString stringWithFormat:@"%@ · %ld×%ld", a.creationDate ? [f stringFromDate:a.creationDate] : @"?", (long)a.pixelWidth, (long)a.pixelHeight]
                                             image:[UIImage systemImageNamed:@"info.circle"] identifier:nil handler:^(UIAction *x) {}];
        info.attributes = UIMenuElementAttributesDisabled;
        PHAssetResource *res = [PHAssetResource assetResourcesForAsset:a].firstObject;
        UIAction *file = [UIAction actionWithTitle:[NSString stringWithFormat:@"%@ · %@", res.originalFilename ?: @"?", res.uniformTypeIdentifier ?: @"?"]
                                             image:[UIImage systemImageNamed:@"doc"] identifier:nil handler:^(UIAction *x) {}];
        file.attributes = UIMenuElementAttributesDisabled;
        NSMutableArray *types = [NSMutableArray array];
        for (PHAssetResource *r in [PHAssetResource assetResourcesForAsset:a]) {
            NSDictionary *names = @{@(PHAssetResourceTypePhoto): @"gốc", @(PHAssetResourceTypeFullSizePhoto): @"đã sửa",
                                    @(PHAssetResourceTypeAdjustmentData): @"chỉnh", @(PHAssetResourceTypePairedVideo): @"live",
                                    @(PHAssetResourceTypeAlternatePhoto): @"phụ", @(PHAssetResourceTypeVideo): @"video"};
            [types addObject:names[@(r.type)] ?: [NSString stringWithFormat:@"%ld", (long)r.type]];
        }
        static NSString *gpuName;
        static dispatch_once_t gonce;
        dispatch_once(&gonce, ^{ id<MTLDevice> d = MTLCreateSystemDefaultDevice(); gpuName = d ? d.name : @"KHÔNG CÓ"; });
        UIAction *diag = [UIAction actionWithTitle:[NSString stringWithFormat:@"GPU: %@ · %@", gpuName, [types componentsJoinedByString:@", "]]
                                             image:[UIImage systemImageNamed:@"stethoscope"] identifier:nil handler:^(UIAction *x) {}];
        diag.attributes = UIMenuElementAttributesDisabled;
        return [UIMenu menuWithTitle:@"" children:@[toggle, group, info, file, diag]];
    }];
}

#pragma mark - keo de chon nhieu

- (BOOL)gestureRecognizerShouldBegin:(UIGestureRecognizer *)g {
    if (![g isKindOfClass:UIPanGestureRecognizer.class]) return YES;
    CGPoint v = [(UIPanGestureRecognizer *)g velocityInView:self.collectionView];
    return fabs(v.x) > fabs(v.y) * 1.2; // chi bat khi vuot ngang, de cuon doc van binh thuong
}

- (NSInteger)flatIndex:(NSIndexPath *)ip {
    NSInteger n = 0;
    for (NSInteger s = 0; s < ip.section; s++) n += [self.collectionView numberOfItemsInSection:s];
    return n + ip.item;
}

- (void)pan:(UIPanGestureRecognizer *)g {
    NSIndexPath *ip = [self.collectionView indexPathForItemAtPoint:[g locationInView:self.collectionView]];
    if (g.state == UIGestureRecognizerStateBegan) {
        if (!ip) return;
        self.panStart = ip;
        self.panMode = ![self.selected containsObject:[self assetAt:ip].localIdentifier];
        self.panSnapshot = [self.selected copy];
    }
    if ((g.state == UIGestureRecognizerStateBegan || g.state == UIGestureRecognizerStateChanged) && ip && self.panStart) {
        NSInteger a = [self flatIndex:self.panStart], b = [self flatIndex:ip];
        NSInteger lo = MIN(a, b), hi = MAX(a, b);
        NSMutableSet *sel = [self.panSnapshot mutableCopy];
        NSInteger idx = 0;
        for (NSInteger s = 0; s < self.groups.count; s++) {
            NSInteger cnt = [self.collectionView numberOfItemsInSection:s];
            for (NSInteger i = 0; i < cnt; i++, idx++) {
                if (idx < lo || idx > hi) continue;
                NSString *aid = [self.groups[s][@"assets"][i] localIdentifier];
                if (self.panMode) [sel addObject:aid]; else [sel removeObject:aid];
            }
        }
        if (![sel isEqualToSet:self.selected]) {
            self.selected = sel;
            [[UISelectionFeedbackGenerator new] selectionChanged];
            [self refreshVisible];
        }
    }
    if (g.state == UIGestureRecognizerStateEnded || g.state == UIGestureRecognizerStateCancelled) {
        self.panStart = nil;
        self.panSnapshot = nil;
    }
}

@end
