# Builds Ghostpoint.app with SwiftPM, using Xcode's toolchain (needed for SwiftUI
# macros and String Catalogs). Override DEVELOPER_DIR to use another Xcode.
export DEVELOPER_DIR ?= /Applications/Xcode.app/Contents/Developer

VERSION ?= $(shell /usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' Support/Info.plist)
BUILD   := $(shell date +%Y%m%d%H%M)
APP     := build/Ghostpoint.app
ARCHS   := --arch arm64 --arch x86_64
BIN      = $(shell swift build -c release $(ARCHS) --show-bin-path)

.PHONY: all build app run test zip dmg release clean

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

zip: app
	rm -f "build/Ghostpoint-$(VERSION).zip"
	ditto -c -k --keepParent "$(APP)" "build/Ghostpoint-$(VERSION).zip"

# Disk image with the app next to an Applications shortcut, for drag-to-install.
dmg: app
	rm -rf build/dmg "build/Ghostpoint-$(VERSION).dmg"
	mkdir -p build/dmg
	cp -R "$(APP)" build/dmg/
	ln -s /Applications build/dmg/Applications
	hdiutil create -quiet -volname "Ghostpoint" -srcfolder build/dmg -fs HFS+ -format UDZO -ov "build/Ghostpoint-$(VERSION).dmg"
	rm -rf build/dmg

release: zip dmg
	@echo "Upload build/Ghostpoint-$(VERSION).dmg and .zip to a GitHub Release (tag v$(VERSION))."

clean:
	rm -rf .build build
