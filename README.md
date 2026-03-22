<h1><img align=right src="https://github.com/pruten/pruten.github.io/raw/master/web/stork_tiny_head3.jpg"/>Shoebill</h1>

A Macintosh II emulator that runs A/UX (and A/UX only).

Shoebill is a BSD-licensed Macintosh II emulator designed from the ground up with the singular goal of running A/UX.

Shoebill requires a Macintosh II, IIx or IIcx ROM, and a disk image with A/UX installed.

See the [getting started] wiki for setup instructions.

## What's New (v0.1.0)

This fork modernizes Shoebill for current macOS:

- **Apple Silicon (ARM64) support** — native builds for M1/M2/M3/M4 Macs (universal binary with x86_64)
- **New SwiftUI + Metal GUI** — modern macOS interface replacing the legacy Objective-C/OpenGL app, with HiDPI/Retina display support
- **Bug fixes** from community issues:
  - Fixed `memset()` argument swap in FPU initialization ([#20])
  - Fixed K&R-style function declaration causing build errors on modern compilers ([#15])
  - Renamed `HACKY_MATH_X86` to `HACKY_MATH_NATIVE` (the `double` math path works on all architectures)
- **Build system** updated: dropped i386, targets macOS 14.0+

Based on ARM64 build support from [PR #19] by [@calmsacibis995], with bug fixes reported by [@mitchblank].

## Requirements

- macOS 14.0 (Sonoma) or later
- Xcode 15+ (for building the SwiftUI app) or Command Line Tools (for building the core library)
- A Macintosh II/IIx/IIcx ROM image
- An A/UX disk image (1.1.1 through 3.1)

## Building

### SwiftUI App (recommended, requires Xcode)

```bash
make app
```

The built application will be in `build/ShoebillApp/`.

### Core Library Only (Command Line Tools sufficient)

```bash
make core
```

Produces `intermediates/libshoebill_core.a` (universal: arm64 + x86_64).

### Legacy Cocoa GUI

```bash
make legacy-gui
```

### SDL2 GUI (cross-platform)

```bash
make sdl        # macOS
cd sdl-gui && ./lin_build.sh   # Linux
cd sdl-gui && win_build.bat    # Windows
```

### Debugger

```bash
make debugger
```

## Supports

* A/UX 1.1.1 through 3.1 (and 3.1.1 partially)

## Currently Implements

* 68020 CPU (mostly)
* 68881 FPU (mostly)
* 68851 PMMU (enough to boot A/UX)
* SCSI (NCR 5380)
* ADB (keyboard/mouse)
* PRAM
* Ethernet (via emulated Apple EtherTalk/DP8390 card)
* NuBus video card with 24-bit depth

## Not Yet Implemented

* Sound (ASC chip partially implemented)
* Floppy (IWM)
* Serial ports

## License

BSD 2-Clause. See [LICENSE](LICENSE).

## Credits

- Original author: [Peter Rutenbar](https://github.com/pruten) ([@pruten])
- ARM64/Apple Silicon support: [@calmsacibis995] ([PR #19])
- Bug reports and testing: [@mitchblank] ([#15], [#20])

## See Also

- [QEMU Quadra 800](https://virtuallyfun.com/2021/09/02/qemus-macintosh-quadra-in-alpha-usability-runs-a-ux/) can also run A/UX 3.x

[getting started]:https://github.com/pruten/Shoebill/wiki/Getting-Started
[#15]:https://github.com/pruten/shoebill/issues/15
[#20]:https://github.com/pruten/shoebill/issues/20
[PR #19]:https://github.com/pruten/shoebill/pull/19
[@pruten]:https://github.com/pruten
[@calmsacibis995]:https://github.com/calmsacibis995
[@mitchblank]:https://github.com/mitchblank
