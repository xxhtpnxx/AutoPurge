#import "APDiag.h"
#import <Metal/Metal.h>
#import <UIKit/UIKit.h>
#import <Photos/Photos.h>
#import <mach/mach.h>

typedef mach_port_t io_object_t;
typedef io_object_t io_service_t;
typedef mach_port_t io_connect_t;
extern const mach_port_t kIOMasterPortDefault;
CFMutableDictionaryRef IOServiceMatching(const char *name);
io_service_t IOServiceGetMatchingService(mach_port_t master, CFDictionaryRef matching);
kern_return_t IOServiceOpen(io_service_t service, task_port_t owningTask, uint32_t type, io_connect_t *connect);
kern_return_t IOServiceClose(io_connect_t connect);
kern_return_t IOObjectRelease(io_object_t object);
int sandbox_check(pid_t pid, const char *operation, int type, ...);

static NSString *APOpen(const char *cls, uint32_t type) {
    io_service_t svc = IOServiceGetMatchingService(kIOMasterPortDefault, IOServiceMatching(cls));
    if (!svc) return @"không thấy";
    io_connect_t c = 0;
    kern_return_t kr = IOServiceOpen(svc, mach_task_self(), type, &c);
    if (c) IOServiceClose(c);
    IOObjectRelease(svc);
    return kr == KERN_SUCCESS ? @"OK ✅" : [NSString stringWithFormat:@"bị chặn 0x%x ❌", kr];
}

NSString *APDiagnostics(void) {
    NSMutableArray *l = [NSMutableArray array];
    id<MTLDevice> d = MTLCreateSystemDefaultDevice();
    [l addObject:[NSString stringWithFormat:@"Metal: %@", d ? [d.name stringByAppendingString:@" ✅"] : @"KHÔNG CÓ ❌"]];
    [l addObject:[NSString stringWithFormat:@"IOGPU: %@", APOpen("IOGPU", 1)]];
    [l addObject:[NSString stringWithFormat:@"AGXAccelerator: %@", APOpen("AGXAccelerator", 1)]];
    [l addObject:[NSString stringWithFormat:@"IOSurfaceRoot: %@", APOpen("IOSurfaceRoot", 0)]];
    [l addObject:[NSString stringWithFormat:@"Giải mã HEVC (AppleAVD): %@", APOpen("AppleAVD", 0)]];
    int sb = sandbox_check(getpid(), NULL, 0);
    [l addObject:[NSString stringWithFormat:@"Sandbox: %@", sb ? @"CÓ" : @"không"]];
    [l addObject:[NSString stringWithFormat:@"Thư mục nhà: %@", NSHomeDirectory()]];

    // thu giai ma 1 anh HEIC moi nhat (file goc) xem co ra den khong
    PHFetchOptions *o = [PHFetchOptions new];
    o.predicate = [NSPredicate predicateWithFormat:@"mediaType == %d", (int)PHAssetMediaTypeImage];
    o.sortDescriptors = @[[NSSortDescriptor sortDescriptorWithKey:@"creationDate" ascending:NO]];
    o.fetchLimit = 1;
    PHAsset *a = [PHAsset fetchAssetsWithOptions:o].firstObject;
    if (a) {
        PHImageRequestOptions *ro = [PHImageRequestOptions new];
        ro.synchronous = YES;
        ro.deliveryMode = PHImageRequestOptionsDeliveryModeHighQualityFormat;
        __block UIImage *img = nil;
        [[PHImageManager defaultManager] requestImageForAsset:a targetSize:CGSizeMake(200, 200) contentMode:PHImageContentModeAspectFill
                                                      options:ro resultHandler:^(UIImage *i, NSDictionary *info) { img = i; }];
        [l addObject:[NSString stringWithFormat:@"Ảnh mới nhất: %@", !img ? @"không tải được" : (img.CGImage ? @"có điểm ảnh ✅" : @"ảnh ảo (cần GPU) ❌")]];
    }
    NSString *ver = [NSBundle.mainBundle objectForInfoDictionaryKey:@"CFBundleShortVersionString"];
    [l addObject:[NSString stringWithFormat:@"Bản: %@", ver]];
    return [l componentsJoinedByString:@"\n"];
}
