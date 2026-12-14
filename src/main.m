#import <UIKit/UIKit.h>
#import "USBScanner.h"
#import "PhotoImporter.h"

@interface ImportAppDelegate : UIResponder <UIApplicationDelegate, UIAlertViewDelegate>
@property (nonatomic, strong) UIWindow *window;
@property (nonatomic, strong) PhotoImporter *importer;
@property (nonatomic, strong) NSMutableArray *pendingMessages;
@property (nonatomic, assign) BOOL displayingAlert;
@end

@implementation ImportAppDelegate
- (BOOL)application:(UIApplication *)application didFinishLaunchingWithOptions:(NSDictionary *)options {
    self.window = [[UIWindow alloc] initWithFrame:[[UIScreen mainScreen] bounds]];
    UIViewController *controller = [[UIViewController alloc] init];
    controller.view.backgroundColor = [UIColor whiteColor];
    self.window.rootViewController = controller;
    [self.window makeKeyAndVisible];
    self.pendingMessages = [NSMutableArray array];
    self.importer = [[PhotoImporter alloc] init];
    [self startImport];
    return YES;
}
- (void)showNextAlert {
    if (self.displayingAlert || !self.pendingMessages.count) return;
    self.displayingAlert = YES;
    NSString *message = [self.pendingMessages objectAtIndex:0];
    [self.pendingMessages removeObjectAtIndex:0];
    UIAlertView *alert = [[UIAlertView alloc] initWithTitle:@"相册导入完成" message:message delegate:self cancelButtonTitle:@"确定" otherButtonTitles:nil];
    [alert show];
}
- (void)alertView:(UIAlertView *)alertView didDismissWithButtonIndex:(NSInteger)buttonIndex {
    self.displayingAlert = NO;
    [self showNextAlert];
}
- (void)notifyName:(NSString *)name imported:(NSUInteger)count failed:(NSUInteger)failed {
    NSString *message = [NSString stringWithFormat:@"%@：成功 %lu 张，失败 %lu 张", name, (unsigned long)count, (unsigned long)failed];
    NSLog(@"%@", message);
    dispatch_async(dispatch_get_main_queue(), ^{
        if ([UIApplication sharedApplication].applicationState == UIApplicationStateActive) {
            [self.pendingMessages addObject:message];
            [self showNextAlert];
        } else {
            UILocalNotification *notice = [[UILocalNotification alloc] init];
            notice.alertBody = message;
            notice.soundName = UILocalNotificationDefaultSoundName;
            [[UIApplication sharedApplication] presentLocalNotificationNow:notice];
        }
    });
}
- (void)startImport {
    NSString *root = nil;
    NSArray *folders = nil;
    for (NSString *candidate in [USBScanner candidateRoots]) {
        NSArray *result = [USBScanner foldersAtRoot:candidate error:NULL];
        if (result && result.count) { root = candidate; folders = result; break; }
    }
    if (!root) {
        [self notifyName:@"未发现可读取的 USB 图片文件夹" imported:0 failed:0];
        return;
    }
    NSLog(@"Import root: %@", root);
    [self.importer importFolders:folders folderCompletion:^(NSString *name, NSUInteger imported, NSUInteger failed) {
        [self notifyName:name imported:imported failed:failed];
    } completion:^{ NSLog(@"Import finished"); }];
}
@end

int main(int argc, char *argv[]) {
    @autoreleasepool { return UIApplicationMain(argc, argv, nil, NSStringFromClass([ImportAppDelegate class])); }
}
