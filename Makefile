ARCHS = arm64 arm64e
TARGET = iphone:clang:16.5:16.0
THEOS_PACKAGE_SCHEME = rootless
INSTALL_TARGET_PROCESSES = Reddit

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = RedditADRemover
RedditADRemover_FILES = Tweak.xm
RedditADRemover_CFLAGS = -fobjc-arc
RedditADRemover_FRAMEWORKS = Foundation

include $(THEOS_MAKE_PATH)/tweak.mk
