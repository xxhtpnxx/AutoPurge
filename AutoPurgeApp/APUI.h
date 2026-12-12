#import <UIKit/UIKit.h>

typedef NSString *(^APDetailBlock)(void);
typedef void (^APActionBlock)(UIViewController *from);

// Icon vuong bo goc (kieu Cai dat) voi SF Symbol trang
UIImage *APIconImage(NSString *symbol, UIColor *color);

// Mo ta tung hang trong form
NSDictionary *APSwitchRow(NSString *key, NSString *title, NSString *symbol, UIColor *color);
NSDictionary *APStepperRow(NSString *key, NSString *title, double min, double max, double step, NSString *unit);
NSDictionary *APTextRow(NSString *key, NSString *title, NSString *message);
NSDictionary *APNavRow(NSString *title, NSString *symbol, UIColor *color, APDetailBlock detail, APActionBlock action);
NSDictionary *APActionRow(NSString *title, BOOL destructive, APActionBlock action);
NSDictionary *APDateRow(NSString *key, NSString *title);
NSDictionary *APSegmentRow(NSString *key, NSArray<NSString *> *items);
NSDictionary *APInfoRow(NSString *title, NSString *symbol, UIColor *color, APDetailBlock detail);

// The tieu de gradient o dau man hinh chinh
@interface APHeaderView : UIView
- (instancetype)initWithTitle:(NSString *)title subtitle:(NSString *)subtitle footer:(NSString *)footer icon:(UIImage *)icon;
@end
