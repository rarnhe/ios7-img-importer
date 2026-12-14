#import "USBScanner.h"
#import <ImageIO/ImageIO.h>

@implementation USBScanner
+ (NSArray *)candidateRoots {
    NSMutableArray *roots = [NSMutableArray array];
    // Use a plain text override in the app's writable sandbox (editable using iFile).
    NSString *config = [NSHomeDirectory() stringByAppendingPathComponent:@"Documents/USBRoot.txt"];
    NSString *custom = [NSString stringWithContentsOfFile:config encoding:NSUTF8StringEncoding error:NULL];
    custom = [custom stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if ([custom hasPrefix:@"/"]) [roots addObject:custom];
    [roots addObjectsFromArray:@[@"/var/mnt/mount1", @"/private/var/mnt/mount1",
                                 @"/var/mnt/USB", @"/mnt/USB", @"/Volumes/USB"]];
    return roots;
}
+ (NSArray *)foldersAtRoot:(NSString *)root error:(NSError **)error {
    NSFileManager *fm = [NSFileManager defaultManager];
    BOOL dir = NO;
    if (![fm fileExistsAtPath:root isDirectory:&dir] || !dir || ![fm isReadableFileAtPath:root]) {
        if (error) *error = [NSError errorWithDomain:@"USBImporter" code:1 userInfo:@{NSLocalizedDescriptionKey:@"USB 目录不可访问"}];
        return nil;
    }
    NSArray *entries = [fm contentsOfDirectoryAtPath:root error:error];
    if (!entries) return nil;
    NSMutableArray *folders = [NSMutableArray array];
    for (NSString *entry in entries) {
        if ([entry hasPrefix:@"."]) continue;
        NSString *path = [root stringByAppendingPathComponent:entry];
        BOOL isDir = NO;
        if ([fm fileExistsAtPath:path isDirectory:&isDir] && isDir && [self sortedImagesInFolder:path].count) {
            [folders addObject:path];
        }
    }
    [folders sortUsingComparator:^NSComparisonResult(NSString *a, NSString *b) {
        return [[a lastPathComponent] localizedStandardCompare:[b lastPathComponent]];
    }];
    return folders;
}
+ (NSArray *)sortedImagesInFolder:(NSString *)folder {
    NSArray *names = [[NSFileManager defaultManager] contentsOfDirectoryAtPath:folder error:NULL];
    NSMutableArray *images = [NSMutableArray array];
    for (NSString *name in names) {
        NSString *ext = [[name pathExtension] lowercaseString];
        if (![@[@"png", @"jpg", @"jpeg"] containsObject:ext] || [name hasPrefix:@"."]) continue;
        NSString *path = [folder stringByAppendingPathComponent:name];
        BOOL isDir = NO;
        if ([[NSFileManager defaultManager] fileExistsAtPath:path isDirectory:&isDir] && !isDir) [images addObject:path];
    }
    [images sortUsingComparator:^NSComparisonResult(NSString *a, NSString *b) {
        return [[a lastPathComponent] localizedStandardCompare:[b lastPathComponent]];
    }];
    return images;
}
+ (BOOL)isValidImageAtPath:(NSString *)path {
    CGImageSourceRef source = CGImageSourceCreateWithURL((__bridge CFURLRef)[NSURL fileURLWithPath:path], NULL);
    if (!source) return NO;
    BOOL valid = CGImageSourceGetCount(source) > 0;
    if (valid) {
        // Decode a tiny thumbnail instead of a full-size page (iPad Air 1 has 1 GB RAM).
        NSDictionary *options = @{(id)kCGImageSourceCreateThumbnailFromImageAlways:@YES,
                                  (id)kCGImageSourceThumbnailMaxPixelSize:@16,
                                  (id)kCGImageSourceShouldCache:@NO};
        CGImageRef thumbnail = CGImageSourceCreateThumbnailAtIndex(source, 0, (__bridge CFDictionaryRef)options);
        valid = thumbnail != NULL;
        if (thumbnail) CGImageRelease(thumbnail);
    }
    CFRelease(source);
    return valid;
}
@end
