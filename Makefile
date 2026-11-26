# Builds Ghostpoint.app with SwiftPM, using Xcode's toolchain (needed for SwiftUI
# macros and String Catalogs). Override DEVELOPER_DIR to use another Xcode.
export DEVELOPER_DIR ?= /Applications/Xcode.app/Contents/Developer

VERSION ?= $(shell /usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' Support/Info.plist)
BUILD   := $(shell date +%Y%m%d%H%M)
APP     := build.noindex/Ghostpoint.app
INSTALLED := /Applications/Ghostpoint.app
ARCHS   := --arch arm64 --arch x86_64
BIN      = $(shell swift build -c release $(ARCHS) --show-bin-path)

.PHONY: all build app run stop install test zip dmg release clean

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
	# App icon (light + dark): Icon Composer file -> Assets.car (macOS 26+) and AppIcon.icns (older macOS).
	xcrun actool Support/AppIcon.icon --compile "$(APP)/Contents/Resources" --platform macosx \
		--minimum-deployment-target 14.0 --app-icon AppIcon \
		--output-partial-info-plist build.noindex/icon-partial.plist > /dev/null
	# Ad-hoc signature (no Developer ID yet).
	codesign --force --deep --sign - "$(APP)"
	@echo "Built $(APP)"

# Quits any running Ghostpoint (including the installed one) and launches this build.
run: app
	-pkill -x Ghostpoint
	open "$(APP)"

# Quits the dev build and goes back to the installed app.
stop:
	-pkill -x Ghostpoint
	@if [ -d "$(INSTALLED)" ]; then open "$(INSTALLED)"; else echo "$(INSTALLED) not found"; fi

# Replaces the installed app with this build and launches it.
install: app
	-pkill -x Ghostpoint
	rm -rf "$(INSTALLED)"
	ditto "$(APP)" "$(INSTALLED)"
	open "$(INSTALLED)"
	@echo "Installed $(INSTALLED)"

zip: app
	rm -f "build.noindex/Ghostpoint-$(VERSION).zip"
	ditto -c -k --keepParent "$(APP)" "build.noindex/Ghostpoint-$(VERSION).zip"

# Disk image with the app next to an Applications shortcut, for drag-to-install.
dmg: app
	rm -rf build.noindex/dmg "build.noindex/Ghostpoint-$(VERSION).dmg"
	mkdir -p build.noindex/dmg
	cp -R "$(APP)" build.noindex/dmg/
	ln -s /Applications build.noindex/dmg/Applications
	hdiutil create -quiet -volname "Ghostpoint" -srcfolder build.noindex/dmg -fs HFS+ -format UDZO -ov "build.noindex/Ghostpoint-$(VERSION).dmg"
	rm -rf build.noindex/dmg

release: zip dmg
	@echo "Upload build.noindex/Ghostpoint-$(VERSION).dmg and .zip to a GitHub Release (tag v$(VERSION))."

clean:
	rm -rf .build build.noindex
