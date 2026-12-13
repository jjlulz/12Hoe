#pragma once
#import <UIKit/UIKit.h>

// iOS 12 rootful: no jailbreak root prefix. Kept as a macro so the generator source is unchanged.
#define jbroot(...) (__VA_ARGS__)

#define Home26Log(...) NSLog(@"[26Home12] " __VA_ARGS__)

static inline UIBezierPath *Home26CreateSquirclePath(CGRect rect, CGFloat radius) {
    return [UIBezierPath bezierPathWithRoundedRect:rect cornerRadius:radius];
}

#ifdef __cplusplus
extern "C" {
#endif
extern BOOL g_tweakEnabled;
extern NSString *g_iconStyle;
extern NSString *g_themeMode;
extern NSString *g_darkIconMode;
extern NSString *g_tintColor;
extern NSString *g_menuAppearance;
extern NSDictionary *g_excludedApps;
extern BOOL g_exceptionsNoIconProcessing;
extern BOOL g_exceptionsApplyOnlyToSolid;

BOOL isAppInExceptionList(NSString *bundleID);
BOOL isAppExcluded(NSString *bundleID);
void Home12ReloadPrefs(void);
#ifdef __cplusplus
}
#endif
