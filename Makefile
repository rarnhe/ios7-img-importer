TARGET := iphone:clang:10.3:7.0
ARCHS := arm64
THEOS_PACKAGE_FORMAT := ipa

include $(THEOS)/makefiles/common.mk

APPLICATION_NAME := USBPhotoImporter
USBPhotoImporter_FILES := src/main.m src/USBScanner.m src/PhotoImporter.m
USBPhotoImporter_FRAMEWORKS := UIKit Foundation AssetsLibrary ImageIO
USBPhotoImporter_CFLAGS := -fobjc-arc -Wall -Wextra
USBPhotoImporter_RESOURCE_DIRS := Resources

include $(THEOS_MAKE_PATH)/application.mk
