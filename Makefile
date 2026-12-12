TARGET := iphone:clang:latest:15.0
ARCHS = arm64 arm64e
THEOS_PACKAGE_SCHEME = rootless
INSTALL_TARGET_PROCESSES = MobileSlideShow AutoPurge

include $(THEOS)/makefiles/common.mk

SUBPROJECTS += AutoPurgeApp AutoPurgeHook

include $(THEOS_MAKE_PATH)/aggregate.mk
