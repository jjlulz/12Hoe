
#import "Headers.h"

#define PREFS_DOMAIN CFSTR("com.ngkhoi.26home")

BOOL g_tweakEnabled = YES;
NSString *g_iconStyle = @"Default";
NSString *g_themeMode = @"Auto";
NSString *g_darkIconMode = @"Always";
NSString *g_tintColor = @"#00FFFF";
NSString *g_menuAppearance = @"iOS26";
NSDictionary *g_excludedApps = nil;
BOOL g_exceptionsNoIconProcessing = YES;
BOOL g_exceptionsApplyOnlyToSolid = YES;

static NSString *PrefString(NSString *key, NSString *fallback) {
    CFPropertyListRef v = CFPreferencesCopyAppValue(
        (__bridge CFStringRef)key,
        PREFS_DOMAIN
    );

    if (v && CFGetTypeID(v) == CFStringGetTypeID()) {
        NSString *s = [(__bridge NSString *)v copy];
        CFRelease(v);
        return s.length ? s : fallback;
    }

    if (v) CFRelease(v);
    return fallback;
}

static BOOL PrefBool(NSString *key, BOOL fallback) {
    Boolean exists = false;

    Boolean b = CFPreferencesGetAppBooleanValue(
        (__bridge CFStringRef)key,
        PREFS_DOMAIN,
        &exists
    );

    return exists ? (b ? YES : NO) : fallback;
}

void Home12ReloadPrefs(void) {
    CFPreferencesAppSynchronize(PREFS_DOMAIN);

    g_tweakEnabled = PrefBool(@"ngkhoi.26home.enabled", YES);
    g_iconStyle = PrefString(@"ngkhoi.26home.iconStyle", @"Default");
    g_themeMode = PrefString(@"ngkhoi.26home.themeMode", @"Auto");
    g_darkIconMode = PrefString(@"ngkhoi.26home.darkIconMode", @"Always");
    g_tintColor = PrefString(@"ngkhoi.26home.tintColor", @"#00FFFF");

    g_exceptionsNoIconProcessing =
        PrefBool(@"ngkhoi.26home.exceptionsNoIconProcessing", YES);

    g_exceptionsApplyOnlyToSolid =
        PrefBool(@"ngkhoi.26home.exceptionsApplyOnlyToSolid", YES);

    CFPropertyListRef ex = CFPreferencesCopyAppValue(
        CFSTR("ngkhoi.26home.excludedApps"),
        PREFS_DOMAIN
    );

    if (ex && CFGetTypeID(ex) == CFDictionaryGetTypeID()) {
        g_excludedApps = [(__bridge NSDictionary *)ex copy];
    } else {
        g_excludedApps = @{};
    }

    if (ex) CFRelease(ex);
}

BOOL isAppInExceptionList(NSString *bundleID) {
    if (!bundleID) return NO;

    id v = g_excludedApps[bundleID];

    return v && ![v isEqual:@NO] && ![v isEqual:@0];
}

BOOL isAppExcluded(NSString *bundleID) {
    if (!bundleID || !isAppInExceptionList(bundleID)) {
        return NO;
    }

    if (g_exceptionsApplyOnlyToSolid) {
        NSString *style = g_iconStyle ?: @"Default";

        if ([style isEqualToString:@"Clear"] ||
            [style isEqualToString:@"Tinted"]) {
            return NO;
        }
    }

    return YES;
}
