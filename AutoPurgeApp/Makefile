TARGET := iphone:clang:latest:15.0
ARCHS = arm64

include $(THEOS)/makefiles/common.mk

APPLICATION_NAME = AutoPurge
AutoPurge_FILES = main.m APAppDelegate.m APRootViewController.m ../Shared/APCleaner.m
AutoPurge_FRAMEWORKS = UIKit Photos
AutoPurge_CFLAGS = -fobjc-arc -I../Shared
AutoPurge_CODESIGN_FLAGS = -Sentitlements.plist

include $(THEOS_MAKE_PATH)/application.mk
