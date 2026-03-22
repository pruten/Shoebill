
/*
 * Platform configuration for SoftFloat 3e
 * Targeting macOS on x86_64 and ARM64 (both little-endian)
 */

#ifndef platform_h
#define platform_h 1

#define LITTLEENDIAN 1

#ifdef __GNUC_STDC_INLINE__
#define INLINE inline
#else
#define INLINE extern inline
#endif

#define SOFTFLOAT_BUILTIN_CLZ 1
#include "include/opts-GCC.h"

#endif
