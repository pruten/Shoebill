# Changelog

## [0.1.0] - 2026-03-21

### Added
- Apple Silicon (ARM64) native support — universal binary (arm64 + x86_64)
- New SwiftUI + Metal GUI application (`ShoebillApp/`)
  - Modern macOS 14+ interface with SwiftUI Settings, toolbar controls
  - Metal-based framebuffer rendering replacing deprecated OpenGL
  - Proper HiDPI/Retina display scaling
  - Mouse capture/release (click to capture, right-click to release)
  - Full ADB keyboard mapping
  - PRAM persistence via Application Support directory
- C bridge helper (`shoebill_swift_helpers.h`) for Swift interop with anonymous C struct fields
- Xcode project for the SwiftUI app with "Build Core Library" script phase

### Changed
- `core/Makefile`: replaced i386 target with arm64; builds universal library
- `gui/Shoebill.xcodeproj`: updated to macOS 14.0 deployment target, `SDKROOT = macosx`, `VALID_ARCHS = x86_64 arm64`
- `core/fpu.c`: renamed `HACKY_MATH_X86` to `HACKY_MATH_NATIVE` — the `double`/`math.h` path is architecture-independent
- Top-level `Makefile`: new targets (`app`, `core`, `sdl`, `legacy-gui`, `debugger`)
- `README.md`: rewritten with updated build instructions and credits
- Version bumped to 0.1.0

### Fixed
- `core/fpu.c`: corrected `memset()` argument order in `fpu_initialize()` (issue [#20])
- `core/fpu.c`: fixed K&R-style `_native_tentox(a)` declaration to `_native_tentox(double a)` (issue [#15])
- `README.md`: fixed broken relative image URL (from PR [#19])

### Credits
- ARM64 build support based on [PR #19](https://github.com/pruten/shoebill/pull/19) by [@calmsacibis995](https://github.com/calmsacibis995)
- Bug reports by [@mitchblank](https://github.com/mitchblank) ([#15](https://github.com/pruten/shoebill/issues/15), [#20](https://github.com/pruten/shoebill/issues/20))

## [0.0.5] - 2015-09-13

Last release by original author Peter Rutenbar.
