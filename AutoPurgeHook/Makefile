TARGET := iphone:clang:latest:15.0
ARCHS = arm64 arm64e

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = AutoPurgeHook
AutoPurgeHook_FILES = Tweak.x ../Shared/APCleaner.m
AutoPurgeHook_FRAMEWORKS = UIKit Photos ImageIO
AutoPurgeHook_CFLAGS = -fobjc-arc -I../Shared

include $(THEOS_MAKE_PATH)/tweak.mk
