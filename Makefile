# 26Home for iOS 12 (rootful) - icon customization only.
TARGET := iphone:clang:latest:12.0
ARCHS ?= arm64 arm64e
INSTALL_TARGET_PROCESSES = SpringBoard
THEOS_PACKAGE_SCHEME =
THEOS_PLATFORM_DEB_COMPRESSION_TYPE = gzip

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = 26Home12
26Home12_FILES = Tweak.x Prefs.m LGCustomIconGenerator2.m
26Home12_FRAMEWORKS = UIKit CoreGraphics CoreImage QuartzCore
26Home12_CFLAGS = -fobjc-arc -fvisibility=hidden -O2 -Wno-deprecated-declarations -Wno-unused-function

include $(THEOS_MAKE_PATH)/tweak.mk
