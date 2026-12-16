#import "APFormViewController.h"

@interface APHomeViewController : APFormViewController
// Mo man "Tim anh theo ngay" (dung cho link autopurge://find tu app Anh)
- (void)openFindAlbum:(NSString *)albumID name:(NSString *)name from:(NSDate *)from to:(NSDate *)to run:(BOOL)run;
@end
