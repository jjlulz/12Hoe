// 26Home for iOS 12 (rootful). Icon customization only.
// Hooks SpringBoard's iOS 12 icon image methods and runs the images through
// the original LGCustomIconGenerator2 (Dark / Clear / Tinted / icon packs).
#import <UIKit/UIKit.h>
#import <objc/runtime.h>
#import <objc/message.h>
#import <notify.h>
#import "Headers.h"
#import "LGCustomIconGenerator2.h"

@interface SBIcon : NSObject
- (NSString *)applicationBundleID;
- (UIImage *)generateIconImage:(int)format;
- (UIImage *)getIconImage:(int)format;
- (UIImage *)getCachedIconImage:(int)format;
@end

@interface SBIconImageView : UIView
- (id)icon;
- (void)updateImageAnimated:(BOOL)animated;
@end

static const void *kStyledMarker = &kStyledMarker;
static __thread int tHookDepth = 0;

static BOOL Home12IsStyled(UIImage *img) {
    return objc_getAssociatedObject(img, kStyledMarker) != nil;
}

// Returns an image with the same point size as `orig`, sharing the styled pixels.
static UIImage *Home12Fit(UIImage *styled, UIImage *orig) {
    if (!styled || !orig || orig.size.width <= 0) return styled;
    CGFloat pxW = styled.size.width * styled.scale;
    CGFloat scale = pxW / orig.size.width;
    UIImage *out = styled;
    if (styled.CGImage && fabs(scale - styled.scale) > 0.01) {
        out = [UIImage imageWithCGImage:styled.CGImage scale:scale orientation:UIImageOrientationUp];
    }
    objc_setAssociatedObject(out, kStyledMarker, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    return out;
}

static UIImage *Home12Style(SBIcon *icon, UIImage *orig, BOOL isFreshOriginal) {
    if (!g_tweakEnabled || !orig || Home12IsStyled(orig)) return orig;
    if (![icon respondsToSelector:@selector(applicationBundleID)]) return orig;
    NSString *bid = [icon applicationBundleID];
    if (![bid isKindOfClass:[NSString class]] || bid.length == 0) return orig;
    if (orig.size.width < 20.0) return orig;           // tiny glyph formats: leave alone
    if (isAppExcluded(bid)) return orig;

    LGCustomIconGenerator2 *gen = [LGCustomIconGenerator2 sharedGenerator];
    if (isFreshOriginal) [gen saveOriginalImage:orig forBundleID:bid];

    UIImage *cached = [gen fastCachedIconForBundleID:bid];
    if (cached) return Home12Fit(cached, orig);

    // Not ready yet: generate on a background queue, we refresh the views when done.
    [gen requestIconAsyncForImage:orig bundleID:bid completion:nil];
    return orig;
}

%hook SBIcon

- (UIImage *)generateIconImage:(int)format {
    UIImage *orig = %orig;
    if (tHookDepth > 0) return orig;
    tHookDepth++;
    UIImage *out = Home12Style(self, orig, YES);
    tHookDepth--;
    return out;
}

- (UIImage *)getIconImage:(int)format {
    tHookDepth++;
    UIImage *orig = %orig;           // may call generateIconImage: internally (left unstyled)
    tHookDepth--;
    if (tHookDepth > 0) return orig;
    tHookDepth++;
    UIImage *out = Home12Style(self, orig, NO);
    tHookDepth--;
    return out;
}

- (UIImage *)getCachedIconImage:(int)format {
    tHookDepth++;
    UIImage *orig = %orig;
    tHookDepth--;
    if (tHookDepth > 0) return orig;
    tHookDepth++;
    UIImage *out = Home12Style(self, orig, NO);
    tHookDepth--;
    return out;
}

%end

#pragma mark - Refreshing visible icons

static void Home12WalkViews(UIView *v, Class imgCls, NSSet *ids) {
    if ([v isKindOfClass:imgCls]) {
        SBIconImageView *iv = (SBIconImageView *)v;
        id icon = [iv respondsToSelector:@selector(icon)] ? [iv icon] : nil;
        NSString *bid = [icon respondsToSelector:@selector(applicationBundleID)] ? [icon applicationBundleID] : nil;
        if (bid && (!ids || [ids containsObject:bid])) {
            if (!ids && [icon respondsToSelector:@selector(reloadIconImagePurgingImageCache:)]) {
                ((void (*)(id, SEL, BOOL))objc_msgSend)(icon, @selector(reloadIconImagePurgingImageCache:), YES);
            }
            if ([iv respondsToSelector:@selector(updateImageAnimated:)]) {
                [iv updateImageAnimated:NO];
            }
        }
        return;
    }
    for (UIView *s in v.subviews) Home12WalkViews(s, imgCls, ids);
}

static void Home12Refresh(NSSet *ids) {
    Class cls = NSClassFromString(@"SBIconImageView");
    if (!cls) return;
    for (UIWindow *w in [UIApplication sharedApplication].windows) {
        Home12WalkViews(w, cls, ids);
    }
}

static NSMutableSet *sPendingIDs = nil;
static BOOL sRefreshScheduled = NO;

static void Home12QueueRefresh(NSString *bid) {
    if (!sPendingIDs) sPendingIDs = [NSMutableSet set];
    if (bid) [sPendingIDs addObject:bid];
    if (sRefreshScheduled) return;
    sRefreshScheduled = YES;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.15 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        sRefreshScheduled = NO;
        NSSet *ids = [sPendingIDs copy];
        [sPendingIDs removeAllObjects];
        Home12Refresh(ids);
    });
}

%ctor {
    @autoreleasepool {
        NSString *bundle = [[NSBundle mainBundle] bundleIdentifier];
        if (![bundle isEqualToString:@"com.apple.springboard"]) return;

        // Kill switch: touch /var/mobile/Library/26Home/DISABLE over SSH to stop loading.
        if ([[NSFileManager defaultManager] fileExistsAtPath:@"/var/mobile/Library/26Home/DISABLE"]) return;

        Home12ReloadPrefs();
        if (!g_tweakEnabled) return;

        // Diagnostics to help if hooks don't take effect (check syslog/console).
        Class ic = NSClassFromString(@"SBIcon");
        NSLog(@"[26Home12] SBIcon=%p generateIconImage:=%d getIconImage:=%d getCachedIconImage:=%d applicationBundleID=%d",
              ic,
              class_getInstanceMethod(ic, @selector(generateIconImage:)) != NULL,
              class_getInstanceMethod(ic, @selector(getIconImage:)) != NULL,
              class_getInstanceMethod(ic, @selector(getCachedIconImage:)) != NULL,
              class_getInstanceMethod(ic, @selector(applicationBundleID)) != NULL);

        %init;

        [[NSNotificationCenter defaultCenter] addObserverForName:@"ngkhoi.26home.IconDidGenerate" object:nil queue:[NSOperationQueue mainQueue]
                                                      usingBlock:^(NSNotification *n) {
            Home12QueueRefresh(n.userInfo[@"bundleID"]);
        }];
        [[NSNotificationCenter defaultCenter] addObserverForName:@"ngkhoi.26home.IconReady" object:nil queue:[NSOperationQueue mainQueue]
                                                      usingBlock:^(NSNotification *n) {
            Home12QueueRefresh(n.userInfo[@"bundleID"]);
        }];

        // Preferences changed (posted by the Settings pane): reload and refresh everything.
        int tok = 0;
        notify_register_dispatch("ngkhoi.26home.UpdateIconStyle", &tok, dispatch_get_main_queue(), ^(int t) {
            Home12ReloadPrefs();
            [[LGCustomIconGenerator2 sharedGenerator] clearCache];
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.2 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
                Home12Refresh(nil);
            });
        });
    }
}
