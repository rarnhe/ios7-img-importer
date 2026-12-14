#import <Foundation/Foundation.h>

@interface USBScanner : NSObject
+ (NSArray *)candidateRoots;
+ (NSArray *)foldersAtRoot:(NSString *)root error:(NSError **)error;
+ (NSArray *)sortedImagesInFolder:(NSString *)folder;
+ (BOOL)isValidImageAtPath:(NSString *)path;
@end
