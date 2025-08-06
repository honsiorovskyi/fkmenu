BINARY  ?= fkmenu
SOURCES ?= main.c mouse.c
HEADERS ?= mouse.h

# Cocoa app variables
APP_NAME = FKMenu
BUILD_DIR = build
APP_BUNDLE = $(BUILD_DIR)/$(APP_NAME).app
APP_CONTENTS = $(APP_BUNDLE)/Contents
APP_MACOS = $(APP_CONTENTS)/MacOS
APP_RESOURCES = $(APP_CONTENTS)/Resources

PREFIX  ?= /usr/local
BINPATH ?= $(PREFIX)/bin

ARCH ?= $(shell uname -m)

.PHONY: all app cross-compile run install clean help

all: $(BINARY)

# Build Cocoa app bundle
app: $(APP_BUNDLE)

$(APP_BUNDLE): main.m FKMenuApp.m FKMenuApp.h mouse.c mouse.h Info.plist icon-app.svg icon-tray.svg
	@echo "Creating app bundle..."
	mkdir -p $(APP_MACOS)
	mkdir -p $(APP_RESOURCES)
	
	@echo "Compiling Objective-C sources..."
	clang -arch $(ARCH) \
		-framework Cocoa \
		-framework Carbon \
		-o $(APP_MACOS)/$(BINARY) \
		main.m FKMenuApp.m mouse.c
	
	@echo "Copying Info.plist..."
	cp Info.plist $(APP_CONTENTS)/
	
	@echo "Converting SVG icon to iconset..."
	mkdir -p $(BUILD_DIR)/AppIcon.iconset
	
	# Check for rsvg-convert dependency first
	@if ! command -v rsvg-convert >/dev/null 2>&1; then \
		echo "ERROR: rsvg-convert is required to build the app icon."; \
		echo ""; \
		echo "To install rsvg-convert, run:"; \
		echo "  brew install librsvg"; \
		echo ""; \
		echo "If you don't have Homebrew installed, visit: https://brew.sh"; \
		rm -rf $(BUILD_DIR)/AppIcon.iconset; \
		exit 1; \
	fi
	
	# Convert app SVG to PNG using rsvg-convert (using icon-app.svg for main app icon)
	@echo "Using rsvg-convert for high-quality conversion..."
	rsvg-convert -w 1024 -h 1024 icon-app.svg -o $(BUILD_DIR)/AppIcon.iconset/icon_512x512@2x.png
	rsvg-convert -w 512 -h 512 icon-app.svg -o $(BUILD_DIR)/AppIcon.iconset/icon_512x512.png
	rsvg-convert -w 512 -h 512 icon-app.svg -o $(BUILD_DIR)/AppIcon.iconset/icon_256x256@2x.png
	rsvg-convert -w 256 -h 256 icon-app.svg -o $(BUILD_DIR)/AppIcon.iconset/icon_256x256.png
	rsvg-convert -w 256 -h 256 icon-app.svg -o $(BUILD_DIR)/AppIcon.iconset/icon_128x128@2x.png
	rsvg-convert -w 128 -h 128 icon-app.svg -o $(BUILD_DIR)/AppIcon.iconset/icon_128x128.png
	rsvg-convert -w 64 -h 64 icon-app.svg -o $(BUILD_DIR)/AppIcon.iconset/icon_32x32@2x.png
	rsvg-convert -w 32 -h 32 icon-app.svg -o $(BUILD_DIR)/AppIcon.iconset/icon_32x32.png
	rsvg-convert -w 32 -h 32 icon-app.svg -o $(BUILD_DIR)/AppIcon.iconset/icon_16x16@2x.png
	rsvg-convert -w 16 -h 16 icon-app.svg -o $(BUILD_DIR)/AppIcon.iconset/icon_16x16.png
	
	@echo "Creating icns file..."
	iconutil -c icns $(BUILD_DIR)/AppIcon.iconset -o $(APP_RESOURCES)/AppIcon.icns
	
	@echo "Creating menu bar icons..."
	rsvg-convert -w 18 -h 18 icon-tray.svg -o $(APP_RESOURCES)/icon-tray.png
	rsvg-convert -w 36 -h 36 icon-tray.svg -o $(APP_RESOURCES)/icon-tray@2x.png
	
	@echo "Cleaning up temporary files..."
	rm -rf $(BUILD_DIR)/AppIcon.iconset
	
	@echo "App bundle created successfully: $(APP_BUNDLE)"
	@echo "You can now run: open $(APP_BUNDLE)"

cross-compile:
	ARCH=arm64 BINARY=$(BINARY)-arm64 $(MAKE) 
	ARCH=x86_64 BINARY=$(BINARY)-x86_64 $(MAKE) 

run: $(BINARY)
	./$(BINARY)

run-app: app
	open $(APP_BUNDLE)

install: all
	install -m755 $(BINARY) $(BINPATH)

clean:
	rm -f $(BINARY)
	rm -f $(BINARY)-arm64
	rm -f $(BINARY)-x86_64
	rm -rf $(BUILD_DIR)

$(BINARY): *.c *.h
	clang \
		-arch $(ARCH) \
		-framework Carbon \
		-o $@ \
		$(SOURCES)

help:
	@echo "Available targets:"
	@echo "  all       - Build the command-line binary (original C version)"
	@echo "  app       - Build the macOS app bundle (Cocoa version with tray icon)"
	@echo "  run       - Run the command-line binary"
	@echo "  run-app   - Run the Cocoa app bundle"
	@echo "  install   - Install the binary to $(BINPATH)"
	@echo "  clean     - Remove all build artifacts"
	@echo "  help      - Show this help message"


