#import "APCleaner.h"

@implementation APCleaner

static PHPhotoLibrary *gLibrary;
+ (PHPhotoLibrary *)library { return gLibrary ?: [PHPhotoLibrary sharedPhotoLibrary]; }
+ (void)setLibrary:(PHPhotoLibrary *)lib { gLibrary = lib; }

+ (PHFetchOptions *)fetchOptions {
    PHFetchOptions *o = [PHFetchOptions new];
    if (gLibrary) {
        // photoLibrary la property private cua PHFetchOptions
        @try { [o setValue:gLibrary forKey:@"photoLibrary"]; } @catch (NSException *e) {}
    }
    return o;
}

+ (NSUserDefaults *)prefs {
    static NSUserDefaults *d;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        d = [[NSUserDefaults alloc] initWithSuiteName:AP_DOMAIN];
        [d registerDefaults:@{
            @"enabled": @YES,
            @"autoClean": @NO,          // mac dinh TAT cho an toan
            @"intervalHours": @6,
            @"screenshotDays": @7,
            @"photoDays": @0,
            @"videoDays": @0,
            @"skipFavorites": @YES,
            @"skipHidden": @YES,
            @"protectedAlbums": @"",
            @"maxPerRun": @300,
        }];
    });
    return d;
}

+ (NSSet<NSString *> *)protectedAssetIDs {
    NSString *raw = [[self prefs] stringForKey:@"protectedAlbums"] ?: @"";
    NSMutableSet *names = [NSMutableSet set];
    for (NSString *part in [raw componentsSeparatedByString:@","]) {
        NSString *n = [[part stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet] lowercaseString];
        if (n.length) [names addObject:n];
    }
    NSMutableSet *ids = [NSMutableSet set];
    if (!names.count) return ids;

    PHFetchResult<PHAssetCollection *> *albums =
        [PHAssetCollection fetchAssetCollectionsWithType:PHAssetCollectionTypeAlbum
                                                 subtype:PHAssetCollectionSubtypeAny
                                                 options:[self fetchOptions]];
    [albums enumerateObjectsUsingBlock:^(PHAssetCollection *col, NSUInteger i, BOOL *stop) {
        if (![names containsObject:col.localizedTitle.lowercaseString]) return;
        PHFetchResult<PHAsset *> *assets = [PHAsset fetchAssetsInAssetCollection:col options:[self fetchOptions]];
        [assets enumerateObjectsUsingBlock:^(PHAsset *a, NSUInteger j, BOOL *s) {
            [ids addObject:a.localIdentifier];
        }];
    }];
    return ids;
}

+ (NSArray<PHAsset *> *)candidates {
    NSUserDefaults *d = [self prefs];
    NSInteger ss = [d integerForKey:@"screenshotDays"];
    NSInteger ph = [d integerForKey:@"photoDays"];
    NSInteger vd = [d integerForKey:@"videoDays"];

    NSInteger minDays = NSIntegerMax;
    for (NSNumber *n in @[@(ss), @(ph), @(vd)]) {
        if (n.integerValue > 0 && n.integerValue < minDays) minDays = n.integerValue;
    }
    if (minDays == NSIntegerMax) return @[];

    NSDate *now = [NSDate date];
    NSDate *cutoff = [now dateByAddingTimeInterval:-(NSTimeInterval)minDays * 86400.0];
    NSSet *protectedIDs = [self protectedAssetIDs];
    BOOL skipFav = [d boolForKey:@"skipFavorites"];

    PHFetchOptions *opt = [self fetchOptions];
    opt.includeHiddenAssets = ![d boolForKey:@"skipHidden"];
    opt.predicate = [NSPredicate predicateWithFormat:@"creationDate < %@", cutoff];
    opt.sortDescriptors = @[[NSSortDescriptor sortDescriptorWithKey:@"creationDate" ascending:YES]];

    NSMutableArray *out = [NSMutableArray array];
    PHFetchResult<PHAsset *> *res = [PHAsset fetchAssetsWithOptions:opt];
    [res enumerateObjectsUsingBlock:^(PHAsset *a, NSUInteger i, BOOL *stop) {
        if (!a.creationDate) return;
        if (skipFav && a.favorite) return;
        if ([protectedIDs containsObject:a.localIdentifier]) return;

        NSInteger days = 0;
        if (a.mediaType == PHAssetMediaTypeVideo) {
            days = vd;
        } else if (a.mediaType == PHAssetMediaTypeImage) {
            BOOL shot = (a.mediaSubtypes & PHAssetMediaSubtypePhotoScreenshot) != 0;
            days = (shot && ss > 0) ? ss : ph;
        }
        if (days <= 0) return;
        if ([now timeIntervalSinceDate:a.creationDate] >= (NSTimeInterval)days * 86400.0) {
            [out addObject:a];
        }
    }];
    return out;
}

+ (void)deleteAssets:(NSArray<PHAsset *> *)assets completion:(void (^)(BOOL, NSError *))completion {
    if (!assets.count) { if (completion) completion(YES, nil); return; }
    // Anh xoa se vao album "Da xoa gan day" (30 ngay) - co the khoi phuc.
    [[self library] performChanges:^{
        [PHAssetChangeRequest deleteAssets:assets];
    } completionHandler:^(BOOL success, NSError *error) {
        if (completion) completion(success, error);
    }];
}

@end
