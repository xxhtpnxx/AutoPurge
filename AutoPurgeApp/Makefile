TARGET := iphone:clang:latest:15.0
ARCHS = arm64

include $(THEOS)/makefiles/common.mk

APPLICATION_NAME = AutoPurge
AutoPurge_FILES = main.m APAppDelegate.m APUI.m APFormViewController.m APHomeViewController.m APPickerViewController.m APDupFinder.m APAlbumListViewController.m APDiag.m APStb.c APStbBridge.m ../Shared/APCleaner.m
AutoPurge_FRAMEWORKS = UIKit Photos AVFoundation CoreLocation Metal ImageIO CoreMedia IOKit
AutoPurge_CFLAGS = -fobjc-arc -I../Shared -Wno-unused-function
AutoPurge_CODESIGN_FLAGS = -Sentitlements.plist

include $(THEOS_MAKE_PATH)/application.mk
APStb.c_CFLAGS = -fno-objc-arc -O2 -w
