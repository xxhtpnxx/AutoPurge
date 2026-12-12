TARGET := iphone:clang:latest:15.0
ARCHS = arm64 arm64e
THEOS_PACKAGE_SCHEME = rootless
INSTALL_TARGET_PROCESSES = MobileSlideShow AutoPurge

include $(THEOS)/makefiles/common.mk

SUBPROJECTS += AutoPurgeApp AutoPurgeHook

include $(THEOS_MAKE_PATH)/aggregate.mk

# Sua ABI arm64e (toolchain Linux danh dau sai -> app Anh crash) roi ky lai
ifneq ($(MAC_BUILD),1)
before-package::
	@for f in $$(find $(THEOS_STAGING_DIR) -name 'AutoPurgeHook.dylib'); do \
		python3 tools/fix_arm64e.py $$f && $(TARGET_CODESIGN) -S $$f; \
	done
endif
