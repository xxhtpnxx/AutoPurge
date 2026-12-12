#import <UIKit/UIKit.h>
#import <Photos/Photos.h>

// Luoi anh sau khi quet: tick chon tung muc / ca ngay / tat ca, vuot ngang de chon nhieu,
// giu lau de xem truoc, roi xoa nhung muc da chon.
@interface APPickerViewController : UIViewController
- (instancetype)initWithTitle:(NSString *)title loader:(NSArray<PHAsset *> *(^)(void))loader;
@end
