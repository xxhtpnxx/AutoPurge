#import "APDupFinder.h"
#import "APCleaner.h"
#import <UIKit/UIKit.h>
#import <stdatomic.h>

static uint64_t APDHash(CGImageRef img) {
    uint8_t px[9 * 8];
    memset(px, 0, sizeof(px));
    CGColorSpaceRef cs = CGColorSpaceCreateDeviceGray();
    CGContextRef ctx = CGBitmapContextCreate(px, 9, 8, 8, 9, cs, kCGImageAlphaNone);
    CGColorSpaceRelease(cs);
    if (!ctx) return 0;
    CGContextSetInterpolationQuality(ctx, kCGInterpolationMedium);
    CGContextDrawImage(ctx, CGRectMake(0, 0, 9, 8), img);
    CGContextRelease(ctx);
    uint64_t h = 0;
    for (int y = 0; y < 8; y++)
        for (int x = 0; x < 8; x++)
            h = (h << 1) | (px[y * 9 + x] > px[y * 9 + x + 1] ? 1 : 0);
    return h;
}

static NSInteger UFFind(NSInteger *p, NSInteger i) {
    while (p[i] != i) { p[i] = p[p[i]]; i = p[i]; }
    return i;
}

static NSString *APCachePath(void) {
    NSString *dir = NSSearchPathForDirectoriesInDomains(NSCachesDirectory, NSUserDomainMask, YES).firstObject;
    return [dir stringByAppendingPathComponent:@"com.xxhtpn.autopurge.dhash.plist"];
}

@implementation APDupFinder

+ (NSDictionary *)findWithLevel:(NSInteger)level scope:(NSInteger)scope progress:(APProgressBlock)progress {
    NSUserDefaults *d = [APCleaner prefs];

    // ---- 1. lay danh sach anh trong pham vi ----
    PHFetchOptions *opt = [APCleaner fetchOptions];
    opt.includeHiddenAssets = ![d boolForKey:@"skipHidden"];
    opt.sortDescriptors = @[[NSSortDescriptor sortDescriptorWithKey:@"creationDate" ascending:YES]];
    NSPredicate *type = [NSPredicate predicateWithFormat:@"mediaType == %d", (int)PHAssetMediaTypeImage];
    if (scope == 1) {
        NSDate *from = [NSDate dateWithTimeIntervalSinceNow:-30 * 86400.0];
        opt.predicate = [NSCompoundPredicate andPredicateWithSubpredicates:@[type, [NSPredicate predicateWithFormat:@"creationDate >= %@", from]]];
    } else if (scope == 2) {
        NSCalendar *cal = NSCalendar.currentCalendar;
        NSDate *a = [d objectForKey:@"rangeFrom"], *b = [d objectForKey:@"rangeTo"];
        NSDate *start = [cal startOfDayForDate:a ?: [NSDate date]];
        NSDate *end = [cal dateByAddingUnit:NSCalendarUnitDay value:1 toDate:[cal startOfDayForDate:b ?: [NSDate date]] options:0];
        opt.predicate = [NSCompoundPredicate andPredicateWithSubpredicates:@[type,
            [NSPredicate predicateWithFormat:@"creationDate >= %@ AND creationDate < %@", start, end]]];
    } else {
        opt.predicate = type;
    }
    PHFetchResult<PHAsset *> *res = [PHAsset fetchAssetsWithOptions:opt];
    NSUInteger n = res.count;
    NSMutableArray<PHAsset *> *assets = [NSMutableArray arrayWithCapacity:n];
    [res enumerateObjectsUsingBlock:^(PHAsset *a, NSUInteger i, BOOL *stop) { [assets addObject:a]; }];
    if (n < 2) return @{@"groups": @[], @"keep": [NSSet set]};

    // ---- 2. tinh hash (co cache theo ngay sua anh) ----
    NSMutableDictionary *cache = [[NSDictionary dictionaryWithContentsOfFile:APCachePath()] mutableCopy] ?: [NSMutableDictionary dictionary];
    uint64_t *hashes = calloc(n, sizeof(uint64_t));
    BOOL *valid = calloc(n, sizeof(BOOL));
    NSMutableDictionary *fresh = [NSMutableDictionary dictionary];
    __block atomic_uint done = 0;

    PHImageManager *mgr = [PHImageManager defaultManager];
    PHImageRequestOptions *ro = [PHImageRequestOptions new];
    ro.synchronous = YES;
    ro.deliveryMode = PHImageRequestOptionsDeliveryModeFastFormat;
    ro.resizeMode = PHImageRequestOptionsResizeModeFast;
    ro.networkAccessAllowed = NO; // anh chi co tren iCloud thi bo qua

    dispatch_apply(n, dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^(size_t i) {
        @autoreleasepool {
            PHAsset *a = assets[i];
            NSString *key = [NSString stringWithFormat:@"%@|%.0f", a.localIdentifier, a.modificationDate.timeIntervalSince1970];
            NSNumber *cached = nil;
            @synchronized (cache) { cached = cache[key]; }
            if (cached) {
                hashes[i] = cached.unsignedLongLongValue;
                valid[i] = YES;
            } else {
                __block UIImage *thumb = nil;
                [mgr requestImageForAsset:a targetSize:CGSizeMake(64, 64) contentMode:PHImageContentModeAspectFit options:ro
                            resultHandler:^(UIImage *img, NSDictionary *info) { thumb = img; }];
                if (thumb.CGImage) {
                    hashes[i] = APDHash(thumb.CGImage);
                    valid[i] = YES;
                    @synchronized (fresh) { fresh[key] = @(hashes[i]); }
                }
            }
            unsigned int k = atomic_fetch_add(&done, 1) + 1;
            if (progress && (k % 25 == 0 || k == n)) progress(k, n);
        }
    });
    [cache addEntriesFromDictionary:fresh];
    [cache writeToFile:APCachePath() atomically:YES];

    // ---- 3. gom nhom (union-find) ----
    int threshold = level == 0 ? 0 : (level == 1 ? 6 : 12);
    NSInteger *parent = malloc(n * sizeof(NSInteger));
    for (NSUInteger i = 0; i < n; i++) parent[i] = i;
    double *ratio = malloc(n * sizeof(double));
    for (NSUInteger i = 0; i < n; i++) {
        PHAsset *a = assets[i];
        ratio[i] = a.pixelHeight ? (double)a.pixelWidth / a.pixelHeight : 1;
    }

    if (level == 0) {
        NSMutableDictionary<NSString *, NSNumber *> *first = [NSMutableDictionary dictionary];
        for (NSUInteger i = 0; i < n; i++) {
            if (!valid[i]) continue;
            PHAsset *a = assets[i];
            NSString *k = [NSString stringWithFormat:@"%llx_%ldx%ld", hashes[i], (long)a.pixelWidth, (long)a.pixelHeight];
            NSNumber *f = first[k];
            if (f) parent[UFFind(parent, i)] = UFFind(parent, f.integerValue);
            else first[k] = @(i);
        }
    } else {
        for (NSUInteger i = 0; i < n; i++) {
            if (!valid[i] || hashes[i] == 0) continue; // hash 0 = anh trang tron -> de nham
            for (NSUInteger j = i + 1; j < n; j++) {
                if (!valid[j]) continue;
                if (fabs(ratio[i] - ratio[j]) > 0.04 * ratio[i]) continue;
                if (__builtin_popcountll(hashes[i] ^ hashes[j]) <= threshold) {
                    NSInteger ri = UFFind(parent, i), rj = UFFind(parent, j);
                    if (ri != rj) parent[rj] = ri;
                }
            }
        }
    }

    NSMutableDictionary<NSNumber *, NSMutableArray<PHAsset *> *> *buckets = [NSMutableDictionary dictionary];
    for (NSUInteger i = 0; i < n; i++) {
        if (!valid[i]) continue;
        NSNumber *r = @(UFFind(parent, i));
        if (!buckets[r]) buckets[r] = [NSMutableArray array];
        [buckets[r] addObject:assets[i]];
    }
    free(parent); free(ratio); free(hashes); free(valid);

    // ---- 4. chon anh giu lai moi nhom ----
    BOOL skipFav = [d boolForKey:@"skipFavorites"];
    NSSet *protectedIDs = [APCleaner protectedAssetIDs];
    NSMutableSet *keep = [NSMutableSet set];
    NSMutableArray *groupLists = [NSMutableArray array];
    for (NSMutableArray<PHAsset *> *g in buckets.allValues) {
        if (g.count < 2) continue;
        // Giu anh CU NHAT (ban goc), cac anh moi hon duoc tick san de xoa
        [g sortUsingComparator:^NSComparisonResult(PHAsset *x, PHAsset *y) {
            NSDate *dx = x.creationDate ?: [NSDate distantFuture], *dy = y.creationDate ?: [NSDate distantFuture];
            NSComparisonResult r = [dx compare:dy];
            if (r != NSOrderedSame) return r;
            long long px = (long long)x.pixelWidth * x.pixelHeight, py = (long long)y.pixelWidth * y.pixelHeight;
            return px > py ? NSOrderedAscending : (px < py ? NSOrderedDescending : NSOrderedSame);
        }];
        [keep addObject:g.firstObject.localIdentifier];
        for (PHAsset *a in g) {
            if ((skipFav && a.favorite) || [protectedIDs containsObject:a.localIdentifier]) [keep addObject:a.localIdentifier];
        }
        [groupLists addObject:g];
    }
    [groupLists sortUsingComparator:^NSComparisonResult(NSArray *x, NSArray *y) {
        return [@(y.count) compare:@(x.count)];
    }];

    NSDateFormatter *f = [NSDateFormatter new];
    f.dateFormat = @"dd/MM/yyyy";
    NSMutableArray *groups = [NSMutableArray array];
    NSInteger idx = 1;
    for (NSArray<PHAsset *> *g in groupLists) {
        PHAsset *best = g.firstObject;
        NSString *title = [NSString stringWithFormat:@"Nhóm %ld · %@", (long)idx++, best.creationDate ? [f stringFromDate:best.creationDate] : @"?"];
        [groups addObject:@{@"title": title, @"assets": g}];
    }
    return @{@"groups": groups, @"keep": keep};
}

@end
