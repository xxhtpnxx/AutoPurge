#import <UIKit/UIKit.h>
#import "APUI.h"

// Man hinh cai dat dang danh sach. Moi section: @{header, footer, rows}
@interface APFormViewController : UITableViewController
@property (nonatomic, copy) NSArray<NSDictionary *> *sections;
- (instancetype)initWithTitle:(NSString *)title;
- (void)alert:(NSString *)title message:(NSString *)message;
@end
