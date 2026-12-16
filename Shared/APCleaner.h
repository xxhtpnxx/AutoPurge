#import <Foundation/Foundation.h>
#import <Photos/Photos.h>

#define AP_DOMAIN @"com.xxhtpn.autopurge"

// Cac key cai dat (luu chung trong /var/mobile/Library/Preferences/com.xxhtpn.autopurge.plist)
//  enabled          BOOL   bat/tat toan bo
//  autoClean        BOOL   tu don khi mo app Anh (Photos)
//  intervalHours    int    toi thieu bao nhieu gio giua 2 lan tu don
//  screenshotDays   int    xoa anh chup man hinh cu hon N ngay (0 = tat)
//  photoDays        int    xoa anh thuong cu hon N ngay (0 = tat)
//  videoDays        int    xoa video cu hon N ngay (0 = tat)
//  skipFavorites    BOOL   khong xoa anh Yeu thich
//  skipHidden       BOOL   khong xoa anh An
//  protectedAlbums  string ten album duoc bao ve, cach nhau bang dau phay
//  maxPerRun        int    so anh toi da moi lan tu don (an toan)

@interface APCleaner : NSObject
+ (NSUserDefaults *)prefs;
// Thu vien anh dung de quet/xoa. App AutoPurge: sharedPhotoLibrary.
// Trong app Anh (Photos) KHONG duoc goi sharedPhotoLibrary -> tweak tu dat thu vien rieng.
@property (class, nonatomic, strong) PHPhotoLibrary *library;
+ (PHFetchOptions *)fetchOptions;
// Chay o background thread, khong goi tren main thread.
+ (NSArray<PHAsset *> *)candidates;
+ (NSSet<NSString *> *)protectedAssetIDs;
// Xoa theo khoang ngay (tinh tron ngay: tu 00:00 cua `from` den 23:59 cua `to`).
// type: 0 = tat ca, 1 = anh thuong, 2 = anh chup man hinh, 3 = video
// Van ton trong: giu Yeu thich / An / album bao ve.
+ (NSArray<PHAsset *> *)assetsFrom:(NSDate *)from to:(NSDate *)to type:(NSInteger)type;
// Tim anh trong 1 album (albumID rong = tat ca anh) theo khoang ngay, type nhu tren.
// Khong ap dung bao ve (chi la tim kiem).
+ (NSArray<PHAsset *> *)findInAlbum:(NSString *)albumID from:(NSDate *)from to:(NSDate *)to type:(NSInteger)type;
+ (void)deleteAssets:(NSArray<PHAsset *> *)assets completion:(void (^)(BOOL ok, NSError *error))completion;
@end
