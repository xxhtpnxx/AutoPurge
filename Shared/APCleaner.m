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
            @"rangeFrom": [NSDate dateWithTimeIntervalSinceNow:-30 * 86400.0],
            @"rangeTo": [NSDate date],
            @"rangeKind": @0,
            @"totalDeleted": @0,
            @"dupLevel": @1,
            @"dupScope": @0,
            @"findAlbumID": @"",
            @"findAlbumName": @"Tất cả ảnh",
            @"findFrom": [NSDate date],
            @"findTo": [NSDate date],
            @"findKind": @0,
            @"findButton": @YES,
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

+ (NSArray<PHAsset *> *)assetsFrom:(NSDate *)from to:(NSDate *)to type:(NSInteger)type {
    if (!from || !to) return @[];
    NSCalendar *cal = NSCalendar.currentCalendar;
    NSDate *start = [cal startOfDayForDate:from];
    NSDate *end = [cal dateByAddingUnit:NSCalendarUnitDay value:1 toDate:[cal startOfDayForDate:to] options:0];
    if ([start compare:end] != NSOrderedAscending) return @[];

    NSUserDefaults *d = [self prefs];
    NSSet *protectedIDs = [self protectedAssetIDs];
    BOOL skipFav = [d boolForKey:@"skipFavorites"];

    PHFetchOptions *opt = [self fetchOptions];
    opt.includeHiddenAssets = ![d boolForKey:@"skipHidden"];
    opt.predicate = [NSPredicate predicateWithFormat:@"creationDate >= %@ AND creationDate < %@", start, end];
    opt.sortDescriptors = @[[NSSortDescriptor sortDescriptorWithKey:@"creationDate" ascending:YES]];

    NSMutableArray *out = [NSMutableArray array];
    [[PHAsset fetchAssetsWithOptions:opt] enumerateObjectsUsingBlock:^(PHAsset *a, NSUInteger i, BOOL *stop) {
        if (skipFav && a.favorite) return;
        if ([protectedIDs containsObject:a.localIdentifier]) return;
        BOOL video = a.mediaType == PHAssetMediaTypeVideo;
        BOOL image = a.mediaType == PHAssetMediaTypeImage;
        BOOL shot = image && (a.mediaSubtypes & PHAssetMediaSubtypePhotoScreenshot);
        BOOL ok = NO;
        switch (type) {
            case 0: ok = video || image; break;
            case 1: ok = image && !shot; break;
            case 2: ok = shot; break;
            case 3: ok = video; break;
        }
        if (ok) [out addObject:a];
    }];
    return out;
}

+ (NSArray<PHAsset *> *)findInAlbum:(NSString *)albumID from:(NSDate *)from to:(NSDate *)to type:(NSInteger)type {
    if (!from || !to) return @[];
    NSCalendar *cal = NSCalendar.currentCalendar;
    NSDate *start = [cal startOfDayForDate:from];
    NSDate *end = [cal dateByAddingUnit:NSCalendarUnitDay value:1 toDate:[cal startOfDayForDate:to] options:0];
    if ([start compare:end] != NSOrderedAscending) return @[];

    NSMutableArray *preds = [NSMutableArray arrayWithObject:
        [NSPredicate predicateWithFormat:@"creationDate >= %@ AND creationDate < %@", start, end]];
    if (type == 3) [preds addObject:[NSPredicate predicateWithFormat:@"mediaType == %d", (int)PHAssetMediaTypeVideo]];
    else if (type == 1 || type == 2) [preds addObject:[NSPredicate predicateWithFormat:@"mediaType == %d", (int)PHAssetMediaTypeImage]];

    PHFetchOptions *opt = [self fetchOptions];
    opt.predicate = [NSCompoundPredicate andPredicateWithSubpredicates:preds];
    opt.sortDescriptors = @[[NSSortDescriptor sortDescriptorWithKey:@"creationDate" ascending:NO]];

    PHFetchResult<PHAsset *> *res = nil;
    if (albumID.length) {
        PHAssetCollection *col = [PHAssetCollection fetchAssetCollectionsWithLocalIdentifiers:@[albumID] options:[self fetchOptions]].firstObject;
        if (!col) return @[];
        res = [PHAsset fetchAssetsInAssetCollection:col options:opt];
    } else {
        res = [PHAsset fetchAssetsWithOptions:opt];
    }
    NSMutableArray *out = [NSMutableArray array];
    [res enumerateObjectsUsingBlock:^(PHAsset *a, NSUInteger i, BOOL *stop) {
        BOOL shot = (a.mediaSubtypes & PHAssetMediaSubtypePhotoScreenshot) != 0;
        if (type == 1 && shot) return;
        if (type == 2 && !shot) return;
        [out addObject:a];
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
