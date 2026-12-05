TARGET := iphone:clang:latest:15.0
ARCHS := arm64
INSTALL_TARGET_PROCESSES := Swiftgram
THEOS_PACKAGE_SCHEME = rootless

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = SwiftgramProHack

SwiftgramProHack_FILES = Tweak.x
SwiftgramProHack_CFLAGS = -fobjc-arc
SwiftgramProHack_LIBRARIES = substrate

include $(THEOS_MAKE_PATH)/tweak.mk