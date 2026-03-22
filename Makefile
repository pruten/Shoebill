
CC = clang
CFLAGS = -O3 -flto -Wno-deprecated-declarations
NPROC = $(shell sysctl -n hw.ncpu 2>/dev/null || echo 4)

all: app

# New SwiftUI + Metal GUI (recommended)
app: core
	@if command -v xcodebuild >/dev/null 2>&1 && xcodebuild -version >/dev/null 2>&1; then \
		xcodebuild -project ShoebillApp/ShoebillApp.xcodeproj -scheme ShoebillApp -configuration Release SYMROOT=build/ShoebillApp; \
	else \
		ShoebillApp/build.sh; \
	fi

# Legacy Cocoa GUI
legacy-gui: core
	xcodebuild -project gui/Shoebill.xcodeproj SYMROOT=build/LegacyGUI

# Core emulator library only
core:
	$(MAKE) -C core -j $(NPROC)

# SDL2 cross-platform GUI
sdl: core
	cd sdl-gui && ./osx_build.sh

# Debugger
debugger: core
	$(MAKE) -C debugger

clean:
	rm -rf intermediates build gui/build
