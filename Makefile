# Builds Ghostpoint.app with SwiftPM, using Xcode's toolchain (needed for SwiftUI
# macros and String Catalogs). Override DEVELOPER_DIR to use another Xcode.
export DEVELOPER_DIR ?= /Applications/Xcode.app/Contents/Developer

VERSION ?= $(shell /usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' Support/Info.plist)
BUILD   := $(shell date +%Y%m%d%H%M)
APP     := build/Ghostpoint.app
ARCHS   := --arch arm64 --arch x86_64
BIN      = $(shell swift build -c release $(ARCHS) --show-bin-path)

.PHONY: all build app run test release clean

all: app

build:
	swift build -c release $(ARCHS)

test:
	swift test

app: build
	rm -rf "$(APP)"
	mkdir -p "$(APP)/Contents/MacOS" "$(APP)/Contents/Resources/en.lproj" "$(APP)/Contents/Resources/it.lproj"
	cp "$(BIN)/Ghostpoint" "$(APP)/Contents/MacOS/Ghostpoint"
	cp Support/Info.plist "$(APP)/Contents/Info.plist"
	/usr/libexec/PlistBuddy -c "Set :CFBundleVersion $(BUILD)" "$(APP)/Contents/Info.plist"
	# SwiftPM resource bundles (our strings + KeyboardShortcuts') live in Contents/Resources.
	cp -R "$(BIN)"/*.bundle "$(APP)/Contents/Resources/"
	# Ad-hoc signature (no Developer ID yet).
	codesign --force --deep --sign - "$(APP)"
	@echo "Built $(APP)"

run: app
	-pkill -x Ghostpoint
	open "$(APP)"

release: app
	rm -f "build/Ghostpoint-$(VERSION).zip"
	ditto -c -k --keepParent "$(APP)" "build/Ghostpoint-$(VERSION).zip"
	@echo "Upload build/Ghostpoint-$(VERSION).zip to a GitHub Release (tag v$(VERSION))."

clean:
	rm -rf .build build
