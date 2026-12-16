#import "APAlbumListViewController.h"
#import "APCleaner.h"
#import <Photos/Photos.h>

@interface APAlbumListViewController ()
@property (nonatomic, strong) NSArray<NSDictionary *> *sections; // @{title, items:[@{id, name, count, cover}]}
@end

@implementation APAlbumListViewController

- (instancetype)init {
    self = [super initWithStyle:UITableViewStyleInsetGrouped];
    if (self) {
        self.title = @"Chọn album";
        self.navigationItem.largeTitleDisplayMode = UINavigationItemLargeTitleDisplayModeNever;
    }
    return self;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.tableView.rowHeight = 64;
    UIActivityIndicatorView *spin = [UIActivityIndicatorView new];
    spin.activityIndicatorViewStyle = UIActivityIndicatorViewStyleMedium;
    [spin startAnimating];
    self.tableView.backgroundView = spin;

    dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
        NSArray *secs = [self load];
        dispatch_async(dispatch_get_main_queue(), ^{
            self.tableView.backgroundView = nil;
            self.sections = secs;
            [self.tableView reloadData];
        });
    });
}

- (NSDictionary *)itemFor:(PHAssetCollection *)col {
    PHFetchOptions *o = [APCleaner fetchOptions];
    o.sortDescriptors = @[[NSSortDescriptor sortDescriptorWithKey:@"creationDate" ascending:NO]];
    PHFetchResult *r = [PHAsset fetchAssetsInAssetCollection:col options:o];
    if (!r.count) return nil;
    return @{@"id": col.localIdentifier, @"name": col.localizedTitle ?: @"Album", @"count": @(r.count), @"cover": r.firstObject};
}

- (NSArray *)load {
    NSMutableArray *secs = [NSMutableArray array];

    PHFetchOptions *o = [APCleaner fetchOptions];
    o.sortDescriptors = @[[NSSortDescriptor sortDescriptorWithKey:@"creationDate" ascending:NO]];
    PHFetchResult *all = [PHAsset fetchAssetsWithOptions:o];
    NSMutableArray *sys = [NSMutableArray array];
    [sys addObject:@{@"id": @"", @"name": @"Tất cả ảnh", @"count": @(all.count), @"cover": all.firstObject ?: [NSNull null]}];

    NSArray *subtypes = @[@(PHAssetCollectionSubtypeSmartAlbumFavorites), @(PHAssetCollectionSubtypeSmartAlbumScreenshots),
                          @(PHAssetCollectionSubtypeSmartAlbumVideos), @(PHAssetCollectionSubtypeSmartAlbumSelfPortraits),
                          @(PHAssetCollectionSubtypeSmartAlbumLivePhotos), @(PHAssetCollectionSubtypeSmartAlbumPanoramas),
                          @(PHAssetCollectionSubtypeSmartAlbumBursts)];
    for (NSNumber *st in subtypes) {
        PHAssetCollection *c = [PHAssetCollection fetchAssetCollectionsWithType:PHAssetCollectionTypeSmartAlbum
                                                                        subtype:st.integerValue
                                                                        options:[APCleaner fetchOptions]].firstObject;
        NSDictionary *it = c ? [self itemFor:c] : nil;
        if (it) [sys addObject:it];
    }
    [secs addObject:@{@"title": @"Hệ thống", @"items": sys}];

    NSMutableArray *mine = [NSMutableArray array];
    [[PHAssetCollection fetchAssetCollectionsWithType:PHAssetCollectionTypeAlbum subtype:PHAssetCollectionSubtypeAny options:[APCleaner fetchOptions]]
        enumerateObjectsUsingBlock:^(PHAssetCollection *c, NSUInteger i, BOOL *stop) {
        NSDictionary *it = [self itemFor:c];
        if (it) [mine addObject:it];
    }];
    [mine sortUsingComparator:^NSComparisonResult(NSDictionary *a, NSDictionary *b) { return [a[@"name"] localizedCaseInsensitiveCompare:b[@"name"]]; }];
    if (mine.count) [secs addObject:@{@"title": @"Album của bạn", @"items": mine}];
    return secs;
}

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tv { return self.sections.count; }
- (NSInteger)tableView:(UITableView *)tv numberOfRowsInSection:(NSInteger)s { return [self.sections[s][@"items"] count]; }
- (NSString *)tableView:(UITableView *)tv titleForHeaderInSection:(NSInteger)s { return self.sections[s][@"title"]; }

- (UITableViewCell *)tableView:(UITableView *)tv cellForRowAtIndexPath:(NSIndexPath *)ip {
    UITableViewCell *cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleValue1 reuseIdentifier:nil];
    NSDictionary *it = self.sections[ip.section][@"items"][ip.row];
    cell.textLabel.text = it[@"name"];
    cell.textLabel.font = [UIFont systemFontOfSize:17 weight:UIFontWeightMedium];
    cell.detailTextLabel.text = [NSString stringWithFormat:@"%@", it[@"count"]];
    NSString *cur = [[APCleaner prefs] stringForKey:@"findAlbumID"] ?: @"";
    cell.accessoryType = [cur isEqualToString:it[@"id"]] ? UITableViewCellAccessoryCheckmark : UITableViewCellAccessoryNone;

    // anh bia vuong bo goc
    UIGraphicsImageRenderer *r = [[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(48, 48)];
    cell.imageView.image = [r imageWithActions:^(UIGraphicsImageRendererContext *c) {
        [UIColor.secondarySystemFillColor setFill];
        [[UIBezierPath bezierPathWithRoundedRect:CGRectMake(0, 0, 48, 48) cornerRadius:8] fill];
    }];
    cell.imageView.layer.cornerRadius = 8;
    cell.imageView.clipsToBounds = YES;
    id cover = it[@"cover"];
    if ([cover isKindOfClass:PHAsset.class]) {
        PHImageRequestOptions *o = [PHImageRequestOptions new];
        o.deliveryMode = PHImageRequestOptionsDeliveryModeOpportunistic;
        o.resizeMode = PHImageRequestOptionsResizeModeFast;
        o.networkAccessAllowed = YES;
        CGFloat sc = UIScreen.mainScreen.scale;
        [[PHImageManager defaultManager] requestImageForAsset:cover targetSize:CGSizeMake(48 * sc, 48 * sc) contentMode:PHImageContentModeAspectFill options:o resultHandler:^(UIImage *img, NSDictionary *info) {
            if (!img) return;
            UIGraphicsImageRenderer *r2 = [[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(48, 48)];
            UIImage *sq = [r2 imageWithActions:^(UIGraphicsImageRendererContext *c) {
                [[UIBezierPath bezierPathWithRoundedRect:CGRectMake(0, 0, 48, 48) cornerRadius:8] addClip];
                CGFloat k = MAX(48 / img.size.width, 48 / img.size.height);
                CGSize s = CGSizeMake(img.size.width * k, img.size.height * k);
                [img drawInRect:CGRectMake((48 - s.width) / 2, (48 - s.height) / 2, s.width, s.height)];
            }];
            UITableViewCell *c = [tv cellForRowAtIndexPath:ip];
            (c ?: cell).imageView.image = sq;
            [(c ?: cell) setNeedsLayout];
        }];
    }
    return cell;
}

- (void)tableView:(UITableView *)tv didSelectRowAtIndexPath:(NSIndexPath *)ip {
    NSDictionary *it = self.sections[ip.section][@"items"][ip.row];
    NSUserDefaults *d = [APCleaner prefs];
    [d setObject:it[@"id"] forKey:@"findAlbumID"];
    [d setObject:it[@"name"] forKey:@"findAlbumName"];
    [self.navigationController popViewControllerAnimated:YES];
}

@end
