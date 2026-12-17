#import <UIKit/UIKit.h>
#import <Photos/Photos.h>

// Luoi anh sau khi quet: tick chon tung muc / ca ngay / tat ca, vuot ngang de chon nhieu,
// giu lau de xem truoc, roi xoa nhung muc da chon.
@interface APPickerViewController : UIViewController
// Che do xem/tim: khong tick san, gom theo ngay, co nut Chia se.
@property (nonatomic, assign) BOOL browseMode;
// Album dang tim (de ban nhan ban duoc them vao dung album)
@property (nonatomic, copy) NSString *albumID;
- (instancetype)initWithTitle:(NSString *)title loader:(NSArray<PHAsset *> *(^)(void))loader;
// Che do nhom co san (anh trung): loader tra ve @{groups: [@{title, assets}], keep: NSSet<assetID>}
- (instancetype)initWithTitle:(NSString *)title
                  groupLoader:(NSDictionary *(^)(void (^progress)(NSUInteger done, NSUInteger total)))loader;
@end
