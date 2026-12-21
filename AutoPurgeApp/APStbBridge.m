#import "APStb.h"
#include "stb_image.h"

static void APFreeData(void *info, const void *data, size_t size) { stbi_image_free((void *)data); }

UIImage *APDecodeJPEGCPU(NSData *data) {
    if (!data.length) return nil;
    int w = 0, h = 0, comp = 0;
    unsigned char *px = stbi_load_from_memory(data.bytes, (int)data.length, &w, &h, &comp, 4);
    if (!px || w <= 0 || h <= 0) { if (px) stbi_image_free(px); return nil; }
    CGDataProviderRef prov = CGDataProviderCreateWithData(NULL, px, (size_t)w * h * 4, APFreeData);
    CGColorSpaceRef cs = CGColorSpaceCreateDeviceRGB();
    CGImageRef cg = CGImageCreate(w, h, 8, 32, (size_t)w * 4, cs,
                                  kCGImageAlphaNoneSkipLast | kCGBitmapByteOrder32Big, prov, NULL, false, kCGRenderingIntentDefault);
    CGColorSpaceRelease(cs);
    CGDataProviderRelease(prov);
    if (!cg) return nil;
    UIImage *img = [UIImage imageWithCGImage:cg];
    CGImageRelease(cg);
    return img;
}
