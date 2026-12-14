#import "PhotoImporter.h"
#import "USBScanner.h"
#import <AssetsLibrary/AssetsLibrary.h>
#import <ImageIO/ImageIO.h>

@interface PhotoImporter ()
@property (nonatomic, strong) ALAssetsLibrary *library;
@property (nonatomic, copy) NSArray *folders;
@property (nonatomic, copy) NSArray *images;
@property (nonatomic, copy) USBFolderCompletion folderCompletion;
@property (nonatomic, copy) USBImportCompletion completion;
@property (nonatomic, strong) ALAssetsGroup *album;
@property (nonatomic, assign) NSUInteger folderIndex;
@property (nonatomic, assign) NSUInteger imageIndex;
@property (nonatomic, assign) NSUInteger imported;
@property (nonatomic, assign) NSUInteger failed;
@end

@implementation PhotoImporter
- (id)init {
    if ((self = [super init])) _library = [[ALAssetsLibrary alloc] init];
    return self;
}
- (void)importFolders:(NSArray *)folders folderCompletion:(USBFolderCompletion)folderCompletion completion:(USBImportCompletion)completion {
    self.folders = folders;
    self.folderCompletion = folderCompletion;
    self.completion = completion;
    self.folderIndex = 0;
    [self beginFolder];
}
- (void)beginFolder {
    if (self.folderIndex >= self.folders.count) {
        if (self.completion) self.completion();
        self.folders = nil; self.images = nil; self.album = nil;
        self.folderCompletion = nil; self.completion = nil;
        return;
    }
    NSString *folder = [self.folders objectAtIndex:self.folderIndex];
    self.images = [USBScanner sortedImagesInFolder:folder];
    self.imageIndex = 0; self.imported = 0; self.failed = 0;
    NSString *name = [folder lastPathComponent];
    __block BOOL found = NO;
    [self.library enumerateGroupsWithTypes:ALAssetsGroupAlbum usingBlock:^(ALAssetsGroup *group, BOOL *stop) {
        if (group && !found && [[group valueForProperty:ALAssetsGroupPropertyName] isEqualToString:name]) {
            found = YES;
            self.album = group;
            *stop = YES;
            [self importNextImage];
        } else if (!group && !found) {
            [self createAlbum:name];
        }
    } failureBlock:^(NSError *error) {
        NSLog(@"Album enumeration failed: %@", error);
        self.failed = self.images.count;
        [self finishFolder];
    }];
}
- (void)createAlbum:(NSString *)name {
    ALAssetsLibrary *library = self.library;
    [library addAssetsGroupAlbumWithName:name resultBlock:^(ALAssetsGroup *group) {
        if (!group) { self.failed = self.images.count; [self finishFolder]; return; }
        self.album = group;
        [self importNextImage];
    } failureBlock:^(NSError *error) {
        NSLog(@"Album creation failed: %@", error);
        self.failed = self.images.count;
        [self finishFolder];
    }];
}
- (void)importNextImage {
    if (self.imageIndex >= self.images.count) { [self finishFolder]; return; }
    NSString *path = [self.images objectAtIndex:self.imageIndex++];
    @autoreleasepool {
        if (![USBScanner isValidImageAtPath:path]) {
            self.failed++; [self importNextImage]; return;
        }
        NSData *data = [NSData dataWithContentsOfFile:path options:NSDataReadingMappedIfSafe error:NULL];
        if (!data.length) { self.failed++; [self importNextImage]; return; }
        CGImageSourceRef imageSource = CGImageSourceCreateWithData((__bridge CFDataRef)data, NULL);
        NSDictionary *metadata = nil;
        if (imageSource) {
            metadata = CFBridgingRelease(CGImageSourceCopyPropertiesAtIndex(imageSource, 0, NULL));
            CFRelease(imageSource);
        }
        [self.library writeImageDataToSavedPhotosAlbum:data metadata:metadata completionBlock:^(NSURL *url, NSError *writeError) {
            if (writeError || !url) { self.failed++; [self importNextImage]; return; }
            [self.library assetForURL:url resultBlock:^(ALAsset *asset) {
                if (asset && [self.album addAsset:asset]) self.imported++;
                else self.failed++;
                [self importNextImage];
            } failureBlock:^(NSError *error) {
                NSLog(@"Asset lookup failed: %@", error);
                self.failed++;
                [self importNextImage];
            }];
        }];
    }
}
- (void)finishFolder {
    NSString *name = [[self.folders objectAtIndex:self.folderIndex] lastPathComponent];
    if (self.folderCompletion) self.folderCompletion(name, self.imported, self.failed);
    self.album = nil; self.images = nil;
    self.folderIndex++;
    [self beginFolder];
}
@end
