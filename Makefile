
CC = clang
CFLAGS = -O3 -flto -Wno-deprecated-declarations

all: app

# New SwiftUI + Metal GUI (recommended)
app: core
	xcodebuild -project ShoebillApp/ShoebillApp.xcodeproj -scheme ShoebillApp -configuration Release SYMROOT=build/ShoebillApp

# Legacy Cocoa GUI
legacy-gui: core
	xcodebuild -project gui/Shoebill.xcodeproj SYMROOT=build/LegacyGUI

# Core emulator library only
core:
	$(MAKE) -C core -j 4

# SDL2 cross-platform GUI
sdl: core
	cd sdl-gui && ./osx_build.sh

# Debugger
debugger: core
	$(MAKE) -C debugger

clean:
	rm -rf intermediates build gui/build
