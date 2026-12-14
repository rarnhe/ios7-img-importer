#import <Foundation/Foundation.h>

typedef void (^USBFolderCompletion)(NSString *name, NSUInteger imported, NSUInteger failed);
typedef void (^USBImportCompletion)(void);

@interface PhotoImporter : NSObject
- (void)importFolders:(NSArray *)folders folderCompletion:(USBFolderCompletion)folderCompletion completion:(USBImportCompletion)completion;
@end
