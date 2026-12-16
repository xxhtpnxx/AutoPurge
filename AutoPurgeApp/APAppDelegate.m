#import "APAppDelegate.h"
#import "APHomeViewController.h"

@implementation APAppDelegate

- (BOOL)application:(UIApplication *)application didFinishLaunchingWithOptions:(NSDictionary *)launchOptions {
    self.window = [[UIWindow alloc] initWithFrame:UIScreen.mainScreen.bounds];
    UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:[APHomeViewController new]];
    nav.navigationBar.prefersLargeTitles = NO;
    self.window.rootViewController = nav;
    [self.window makeKeyAndVisible];
    return YES;
}

// autopurge://find?album=<localIdentifier>&name=<ten>&from=yyyy-MM-dd&to=yyyy-MM-dd
- (BOOL)application:(UIApplication *)app openURL:(NSURL *)url options:(NSDictionary *)options {
    if (![url.scheme isEqualToString:@"autopurge"] || ![url.host isEqualToString:@"find"]) return NO;
    NSURLComponents *c = [NSURLComponents componentsWithURL:url resolvingAgainstBaseURL:NO];
    NSMutableDictionary *q = [NSMutableDictionary dictionary];
    for (NSURLQueryItem *it in c.queryItems) if (it.value) q[it.name] = it.value;
    NSDateFormatter *f = [NSDateFormatter new];
    f.dateFormat = @"yyyy-MM-dd";
    f.locale = [NSLocale localeWithLocaleIdentifier:@"en_US_POSIX"];
    NSDate *from = q[@"from"] ? [f dateFromString:q[@"from"]] : nil;
    NSDate *to = q[@"to"] ? [f dateFromString:q[@"to"]] : from;
    UINavigationController *nav = (UINavigationController *)self.window.rootViewController;
    APHomeViewController *home = (APHomeViewController *)nav.viewControllers.firstObject;
    dispatch_async(dispatch_get_main_queue(), ^{
        [home openFindAlbum:q[@"album"] name:q[@"name"] from:from to:to run:(from != nil)];
    });
    return YES;
}

@end
