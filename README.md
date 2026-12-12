# 26Home for iOS 12 (icons only, rootful)

Port of ngkhoi's 26Home icon customization (Default / Dark / Clear / Tinted, icon packs, specular
highlight). Only the icon engine is ported; liquid-glass menus, edit-mode buttons, widgets, badges and
Spotlight hooks are dropped because they depend on iOS 13+ classes.

UNTESTED: written without access to an iOS 12 device or the Theos toolchain.

## Build
Push this folder to a GitHub repo and run the "Build 26Home12" action (builds arm64 and arm64e),
or locally: `make package FINALPACKAGE=1 ARCHS=arm64`.
Use the **arm64** deb on A7-A11 devices. A12+ devices (XS/XR) need the arm64e build; if it does not
inject, that is the ABI issue (see below).

## Settings
Settings > 26Home (PreferenceLoader). Style/theme/tint/pack changes apply live; if icons look stale, respring.
Pack folders go in /Library/Application Support/26Home/IconPacks/<Name>.

## Debug
- Console/syslog line `[26Home12] SBIcon=... generateIconImage:=1 ...` shows which iOS 12 methods exist.
  A `0` means the hook has nothing to attach to on your build; send me that line.
- Kill switch: `touch /var/mobile/Library/26Home/DISABLE` over SSH, then respring.
- First launch generates icons in the background; icons restyle as they finish. Respring once afterwards.

## Known unknowns
- Method names (`getIconImage:`, `generateIconImage:`, `getCachedIconImage:`) come from iOS 10-12 SpringBoard
  as I know it; not verified on a device.
- arm64e on iOS 12 uses the old arm64e ABI; a modern Xcode may produce a binary that A12 devices on
  iOS 12 will not load.
- No system dark mode on iOS 12: "Auto" theme resolves to light. Pick Dark explicitly.
