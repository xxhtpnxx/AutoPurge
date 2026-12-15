#import <Foundation/Foundation.h>
#import <Photos/Photos.h>

typedef void (^APProgressBlock)(NSUInteger done, NSUInteger total);

// Tim anh trung bang "dHash" (dau van tay 64-bit tu anh thu nho 9x8 xam).
// level: 0 = y het (hash trung + cung kich thuoc), 1 = rat giong, 2 = giong
// scope: 0 = tat ca, 1 = 30 ngay gan day, 2 = khoang ngay (rangeFrom / rangeTo)
// Tra ve @{ @"groups": NSArray<@{title, assets}>, @"keep": NSSet<assetID> }
// "keep" = anh tot nhat moi nhom + anh duoc bao ve -> khong tick san.
@interface APDupFinder : NSObject
+ (NSDictionary *)findWithLevel:(NSInteger)level scope:(NSInteger)scope progress:(APProgressBlock)progress;
@end
