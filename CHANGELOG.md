# Changelog

## [0.2.0] - 2026-03-21

### Core Emulation Overhaul
- **Event-driven timer scheduler**: VIA timer checks are now inline with the CPU loop (every 512 steps), eliminating the dedicated VIA clock thread and `via_cpu_lock` contention in normal mode. Debug mode retains the legacy thread for compatibility.
- **CPU dispatch optimization**: Single direct 64K function pointer dispatch table (`inst_direct_dispatch[]`) replaces the two-level `inst_opcode_map` + `inst_instruction_to_pointer` indirection. `cpu_step()` marked `__attribute__((hot))`.
- **4-way set-associative PMMU cache**: Upgraded from direct-mapped to 4-way set-associative TLB, reducing conflict misses for workloads with aliased page addresses. Pseudo-LRU eviction per set.
- **SoftFloat 2b upgraded to 3e**: Berkeley SoftFloat library upgraded from version 2b to 3e with full backward-compatible API shim (`softfloat_compat.h`). Improved accuracy and ARM64 performance.
- **Core Audio sound output**: Apple Sound Chip (ASC) now outputs audio via Core Audio AudioQueue API — 22254 Hz stereo 8-bit unsigned PCM with proper FIFO ring buffer management and thread-safe access.

### Modernized APIs
- Replaced all `gettimeofday()` with `clock_gettime(CLOCK_MONOTONIC)` across `core_api.c`, `via.c`, `ethernet.c`
- Replaced `sys_errlist[errno]` with `strerror(errno)` in SDL GUI
- Replaced `bzero()` with `memset()` in debugger
- Ethernet receiver: replaced busy-polling `usleep(50)` with `pthread_cond_timedwait` on a dedicated condition variable, signaled when `bnry` register is updated

### SDL GUI Modernization
- Replaced all deprecated immediate-mode OpenGL rendering (`glDrawPixels`, etc.) with SDL_Renderer + SDL_Texture (`SDL_PIXELFORMAT_ABGR8888`, `SDL_TEXTUREACCESS_STREAMING`)
- Removed OpenGL dependency entirely from SDL GUI

### Debugger Rewrite
- Migrated from deprecated GLUT to SDL2 for windowing and rendering
- Fixed GLUT init order bug (display mode was set after window creation)
- Replaced hardcoded ROM/disk paths with configurable sources: command-line arguments, environment variables (`SHOEBILL_ROM`, `SHOEBILL_DISK`), and defaults
- Replaced deprecated OpenGL rendering with SDL_Renderer + SDL_Texture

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
