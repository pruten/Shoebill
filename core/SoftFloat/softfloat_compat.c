/*
 * SoftFloat 2b -> 3e compatibility shim.
 * Provides the old Release 2b API using the new Release 3e implementation.
 * This allows fpu.c to remain unchanged while using the improved 3e library.
 */

#include <stdbool.h>
#include <stdint.h>

#define SOFTFLOAT_FAST_INT64
#include "../SoftFloat3e/platform.h"
#include "../SoftFloat3e/include/softfloat.h"
#include "../SoftFloat3e/include/internals.h"

/* Old 2b types */
typedef unsigned int float32_2b;
typedef unsigned long long float64_2b;
typedef struct { unsigned long long low; unsigned short high; } floatx80_2b;
typedef struct { unsigned long long low, high; } float128_2b;

/* Rounding mode mapping: 2b -> 3e */
static const uint8_t rm_2b_to_3e[] = {
    softfloat_round_near_even, /* 0: nearest_even */
    softfloat_round_min,       /* 1: down */
    softfloat_round_max,       /* 2: up */
    softfloat_round_minMag     /* 3: to_zero */
};
static const uint8_t rm_3e_to_2b[] = {
    0, /* near_even -> nearest_even */
    3, /* minMag -> to_zero */
    1, /* min -> down */
    2, /* max -> up */
};

/* Exception flag mapping */
/* 2b: invalid=1, divbyzero=4, overflow=8, underflow=16, inexact=32 */
/* 3e: inexact=1, underflow=2, overflow=4, infinite=8, invalid=16 */
static uint8_t flags_3e_to_2b(uint8_t f3) {
    uint8_t f2 = 0;
    if (f3 & softfloat_flag_invalid)   f2 |= 1;
    if (f3 & softfloat_flag_infinite)  f2 |= 4;
    if (f3 & softfloat_flag_overflow)  f2 |= 8;
    if (f3 & softfloat_flag_underflow) f2 |= 16;
    if (f3 & softfloat_flag_inexact)   f2 |= 32;
    return f2;
}
static uint8_t flags_2b_to_3e(uint8_t f2) {
    uint8_t f3 = 0;
    if (f2 & 1)  f3 |= softfloat_flag_invalid;
    if (f2 & 4)  f3 |= softfloat_flag_infinite;
    if (f2 & 8)  f3 |= softfloat_flag_overflow;
    if (f2 & 16) f3 |= softfloat_flag_underflow;
    if (f2 & 32) f3 |= softfloat_flag_inexact;
    return f3;
}

/* Sync rounding/flags from 2b globals to 3e before each operation */
signed char float_rounding_mode = 0;
signed char float_exception_flags = 0;
signed char float_detect_tininess = 0;
signed char floatx80_rounding_precision = 80;

static inline void sync_to_3e(void) {
    softfloat_roundingMode = rm_2b_to_3e[(unsigned)float_rounding_mode & 3];
    softfloat_exceptionFlags = flags_2b_to_3e((uint8_t)float_exception_flags);
    softfloat_detectTininess = float_detect_tininess
        ? softfloat_tininess_beforeRounding : softfloat_tininess_afterRounding;
    extF80_roundingPrecision = (uint_fast8_t)floatx80_rounding_precision;
}
static inline void sync_from_3e(void) {
    float_exception_flags = (signed char)flags_3e_to_2b(softfloat_exceptionFlags);
}

/* Type conversion helpers */
static inline float32_t to_f32(float32_2b a) { float32_t r; r.v = a; return r; }
static inline float32_2b from_f32(float32_t a) { return a.v; }
static inline float64_t to_f64(float64_2b a) { float64_t r; r.v = a; return r; }
static inline float64_2b from_f64(float64_t a) { return a.v; }

static inline extFloat80_t to_extF80(floatx80_2b a) {
    extFloat80_t r; r.signif = a.low; r.signExp = a.high; return r;
}
static inline floatx80_2b from_extF80(extFloat80_t a) {
    floatx80_2b r; r.low = a.signif; r.high = a.signExp; return r;
}
static inline float128_t to_f128(float128_2b a) {
    float128_t r; r.v[0] = a.low; r.v[1] = a.high; return r;
}
static inline float128_2b from_f128(float128_t a) {
    float128_2b r; r.low = a.v[0]; r.high = a.v[1]; return r;
}

/* --- The old 2b API, implemented via 3e --- */

void float_raise(signed char flags) {
    float_exception_flags |= flags;
    sync_to_3e();
    softfloat_exceptionFlags |= flags_2b_to_3e((uint8_t)flags);
}

/* int-to-float conversions */
float32_2b int32_to_float32(int a) { sync_to_3e(); float32_2b r = from_f32(i32_to_f32(a)); sync_from_3e(); return r; }
float64_2b int32_to_float64(int a) { sync_to_3e(); float64_2b r = from_f64(i32_to_f64(a)); sync_from_3e(); return r; }
floatx80_2b int32_to_floatx80(int a) { sync_to_3e(); floatx80_2b r = from_extF80(i32_to_extF80(a)); sync_from_3e(); return r; }
float128_2b int32_to_float128(int a) { sync_to_3e(); float128_2b r = from_f128(i32_to_f128(a)); sync_from_3e(); return r; }
float32_2b int64_to_float32(long long a) { sync_to_3e(); float32_2b r = from_f32(i64_to_f32(a)); sync_from_3e(); return r; }
float64_2b int64_to_float64(long long a) { sync_to_3e(); float64_2b r = from_f64(i64_to_f64(a)); sync_from_3e(); return r; }
floatx80_2b int64_to_floatx80(long long a) { sync_to_3e(); floatx80_2b r = from_extF80(i64_to_extF80(a)); sync_from_3e(); return r; }
float128_2b int64_to_float128(long long a) { sync_to_3e(); float128_2b r = from_f128(i64_to_f128(a)); sync_from_3e(); return r; }

/* float32 conversions */
int float32_to_int32(float32_2b a) { sync_to_3e(); int r = (int)f32_to_i32(to_f32(a), softfloat_roundingMode, true); sync_from_3e(); return r; }
int float32_to_int32_round_to_zero(float32_2b a) { sync_to_3e(); int r = (int)f32_to_i32_r_minMag(to_f32(a), true); sync_from_3e(); return r; }
long long float32_to_int64(float32_2b a) { sync_to_3e(); long long r = (long long)f32_to_i64(to_f32(a), softfloat_roundingMode, true); sync_from_3e(); return r; }
long long float32_to_int64_round_to_zero(float32_2b a) { sync_to_3e(); long long r = (long long)f32_to_i64_r_minMag(to_f32(a), true); sync_from_3e(); return r; }
float64_2b float32_to_float64(float32_2b a) { sync_to_3e(); float64_2b r = from_f64(f32_to_f64(to_f32(a))); sync_from_3e(); return r; }
floatx80_2b float32_to_floatx80(float32_2b a) { sync_to_3e(); floatx80_2b r = from_extF80(f32_to_extF80(to_f32(a))); sync_from_3e(); return r; }
float128_2b float32_to_float128(float32_2b a) { sync_to_3e(); float128_2b r = from_f128(f32_to_f128(to_f32(a))); sync_from_3e(); return r; }

/* float32 ops */
float32_2b float32_round_to_int(float32_2b a) { sync_to_3e(); float32_2b r = from_f32(f32_roundToInt(to_f32(a), softfloat_roundingMode, true)); sync_from_3e(); return r; }
float32_2b float32_add(float32_2b a, float32_2b b) { sync_to_3e(); float32_2b r = from_f32(f32_add(to_f32(a), to_f32(b))); sync_from_3e(); return r; }
float32_2b float32_sub(float32_2b a, float32_2b b) { sync_to_3e(); float32_2b r = from_f32(f32_sub(to_f32(a), to_f32(b))); sync_from_3e(); return r; }
float32_2b float32_mul(float32_2b a, float32_2b b) { sync_to_3e(); float32_2b r = from_f32(f32_mul(to_f32(a), to_f32(b))); sync_from_3e(); return r; }
float32_2b float32_div(float32_2b a, float32_2b b) { sync_to_3e(); float32_2b r = from_f32(f32_div(to_f32(a), to_f32(b))); sync_from_3e(); return r; }
float32_2b float32_rem(float32_2b a, float32_2b b) { sync_to_3e(); float32_2b r = from_f32(f32_rem(to_f32(a), to_f32(b))); sync_from_3e(); return r; }
float32_2b float32_sqrt(float32_2b a) { sync_to_3e(); float32_2b r = from_f32(f32_sqrt(to_f32(a))); sync_from_3e(); return r; }
char float32_eq(float32_2b a, float32_2b b) { sync_to_3e(); char r = f32_eq(to_f32(a), to_f32(b)); sync_from_3e(); return r; }
char float32_le(float32_2b a, float32_2b b) { sync_to_3e(); char r = f32_le(to_f32(a), to_f32(b)); sync_from_3e(); return r; }
char float32_lt(float32_2b a, float32_2b b) { sync_to_3e(); char r = f32_lt(to_f32(a), to_f32(b)); sync_from_3e(); return r; }
char float32_eq_signaling(float32_2b a, float32_2b b) { sync_to_3e(); char r = f32_eq_signaling(to_f32(a), to_f32(b)); sync_from_3e(); return r; }
char float32_le_quiet(float32_2b a, float32_2b b) { sync_to_3e(); char r = f32_le_quiet(to_f32(a), to_f32(b)); sync_from_3e(); return r; }
char float32_lt_quiet(float32_2b a, float32_2b b) { sync_to_3e(); char r = f32_lt_quiet(to_f32(a), to_f32(b)); sync_from_3e(); return r; }
char float32_is_signaling_nan(float32_2b a) { return f32_isSignalingNaN(to_f32(a)); }

/* float64 conversions */
int float64_to_int32(float64_2b a) { sync_to_3e(); int r = (int)f64_to_i32(to_f64(a), softfloat_roundingMode, true); sync_from_3e(); return r; }
int float64_to_int32_round_to_zero(float64_2b a) { sync_to_3e(); int r = (int)f64_to_i32_r_minMag(to_f64(a), true); sync_from_3e(); return r; }
long long float64_to_int64(float64_2b a) { sync_to_3e(); long long r = (long long)f64_to_i64(to_f64(a), softfloat_roundingMode, true); sync_from_3e(); return r; }
long long float64_to_int64_round_to_zero(float64_2b a) { sync_to_3e(); long long r = (long long)f64_to_i64_r_minMag(to_f64(a), true); sync_from_3e(); return r; }
float32_2b float64_to_float32(float64_2b a) { sync_to_3e(); float32_2b r = from_f32(f64_to_f32(to_f64(a))); sync_from_3e(); return r; }
floatx80_2b float64_to_floatx80(float64_2b a) { sync_to_3e(); floatx80_2b r = from_extF80(f64_to_extF80(to_f64(a))); sync_from_3e(); return r; }
float128_2b float64_to_float128(float64_2b a) { sync_to_3e(); float128_2b r = from_f128(f64_to_f128(to_f64(a))); sync_from_3e(); return r; }

/* float64 ops */
float64_2b float64_round_to_int(float64_2b a) { sync_to_3e(); float64_2b r = from_f64(f64_roundToInt(to_f64(a), softfloat_roundingMode, true)); sync_from_3e(); return r; }
float64_2b float64_add(float64_2b a, float64_2b b) { sync_to_3e(); float64_2b r = from_f64(f64_add(to_f64(a), to_f64(b))); sync_from_3e(); return r; }
float64_2b float64_sub(float64_2b a, float64_2b b) { sync_to_3e(); float64_2b r = from_f64(f64_sub(to_f64(a), to_f64(b))); sync_from_3e(); return r; }
float64_2b float64_mul(float64_2b a, float64_2b b) { sync_to_3e(); float64_2b r = from_f64(f64_mul(to_f64(a), to_f64(b))); sync_from_3e(); return r; }
float64_2b float64_div(float64_2b a, float64_2b b) { sync_to_3e(); float64_2b r = from_f64(f64_div(to_f64(a), to_f64(b))); sync_from_3e(); return r; }
float64_2b float64_rem(float64_2b a, float64_2b b) { sync_to_3e(); float64_2b r = from_f64(f64_rem(to_f64(a), to_f64(b))); sync_from_3e(); return r; }
float64_2b float64_sqrt(float64_2b a) { sync_to_3e(); float64_2b r = from_f64(f64_sqrt(to_f64(a))); sync_from_3e(); return r; }
char float64_eq(float64_2b a, float64_2b b) { sync_to_3e(); char r = f64_eq(to_f64(a), to_f64(b)); sync_from_3e(); return r; }
char float64_le(float64_2b a, float64_2b b) { sync_to_3e(); char r = f64_le(to_f64(a), to_f64(b)); sync_from_3e(); return r; }
char float64_lt(float64_2b a, float64_2b b) { sync_to_3e(); char r = f64_lt(to_f64(a), to_f64(b)); sync_from_3e(); return r; }
char float64_eq_signaling(float64_2b a, float64_2b b) { sync_to_3e(); char r = f64_eq_signaling(to_f64(a), to_f64(b)); sync_from_3e(); return r; }
char float64_le_quiet(float64_2b a, float64_2b b) { sync_to_3e(); char r = f64_le_quiet(to_f64(a), to_f64(b)); sync_from_3e(); return r; }
char float64_lt_quiet(float64_2b a, float64_2b b) { sync_to_3e(); char r = f64_lt_quiet(to_f64(a), to_f64(b)); sync_from_3e(); return r; }
char float64_is_signaling_nan(float64_2b a) { return f64_isSignalingNaN(to_f64(a)); }

/* floatx80 conversions */
int floatx80_to_int32(floatx80_2b a) { sync_to_3e(); int r = (int)extF80_to_i32(to_extF80(a), softfloat_roundingMode, true); sync_from_3e(); return r; }
int floatx80_to_int32_round_to_zero(floatx80_2b a) { sync_to_3e(); int r = (int)extF80_to_i32_r_minMag(to_extF80(a), true); sync_from_3e(); return r; }
long long floatx80_to_int64(floatx80_2b a) { sync_to_3e(); long long r = (long long)extF80_to_i64(to_extF80(a), softfloat_roundingMode, true); sync_from_3e(); return r; }
long long floatx80_to_int64_round_to_zero(floatx80_2b a) { sync_to_3e(); long long r = (long long)extF80_to_i64_r_minMag(to_extF80(a), true); sync_from_3e(); return r; }
float32_2b floatx80_to_float32(floatx80_2b a) { sync_to_3e(); float32_2b r = from_f32(extF80_to_f32(to_extF80(a))); sync_from_3e(); return r; }
float64_2b floatx80_to_float64(floatx80_2b a) { sync_to_3e(); float64_2b r = from_f64(extF80_to_f64(to_extF80(a))); sync_from_3e(); return r; }
float128_2b floatx80_to_float128(floatx80_2b a) { sync_to_3e(); float128_2b r = from_f128(extF80_to_f128(to_extF80(a))); sync_from_3e(); return r; }

/* floatx80 ops */
floatx80_2b floatx80_round_to_int(floatx80_2b a) { sync_to_3e(); floatx80_2b r = from_extF80(extF80_roundToInt(to_extF80(a), softfloat_roundingMode, true)); sync_from_3e(); return r; }
floatx80_2b floatx80_add(floatx80_2b a, floatx80_2b b) { sync_to_3e(); floatx80_2b r = from_extF80(extF80_add(to_extF80(a), to_extF80(b))); sync_from_3e(); return r; }
floatx80_2b floatx80_sub(floatx80_2b a, floatx80_2b b) { sync_to_3e(); floatx80_2b r = from_extF80(extF80_sub(to_extF80(a), to_extF80(b))); sync_from_3e(); return r; }
floatx80_2b floatx80_mul(floatx80_2b a, floatx80_2b b) { sync_to_3e(); floatx80_2b r = from_extF80(extF80_mul(to_extF80(a), to_extF80(b))); sync_from_3e(); return r; }
floatx80_2b floatx80_div(floatx80_2b a, floatx80_2b b) { sync_to_3e(); floatx80_2b r = from_extF80(extF80_div(to_extF80(a), to_extF80(b))); sync_from_3e(); return r; }
floatx80_2b floatx80_rem(floatx80_2b a, floatx80_2b b) { sync_to_3e(); floatx80_2b r = from_extF80(extF80_rem(to_extF80(a), to_extF80(b))); sync_from_3e(); return r; }
floatx80_2b floatx80_sqrt(floatx80_2b a) { sync_to_3e(); floatx80_2b r = from_extF80(extF80_sqrt(to_extF80(a))); sync_from_3e(); return r; }
char floatx80_eq(floatx80_2b a, floatx80_2b b) { sync_to_3e(); char r = extF80_eq(to_extF80(a), to_extF80(b)); sync_from_3e(); return r; }
char floatx80_le(floatx80_2b a, floatx80_2b b) { sync_to_3e(); char r = extF80_le(to_extF80(a), to_extF80(b)); sync_from_3e(); return r; }
char floatx80_lt(floatx80_2b a, floatx80_2b b) { sync_to_3e(); char r = extF80_lt(to_extF80(a), to_extF80(b)); sync_from_3e(); return r; }
char floatx80_eq_signaling(floatx80_2b a, floatx80_2b b) { sync_to_3e(); char r = extF80_eq_signaling(to_extF80(a), to_extF80(b)); sync_from_3e(); return r; }
char floatx80_le_quiet(floatx80_2b a, floatx80_2b b) { sync_to_3e(); char r = extF80_le_quiet(to_extF80(a), to_extF80(b)); sync_from_3e(); return r; }
char floatx80_lt_quiet(floatx80_2b a, floatx80_2b b) { sync_to_3e(); char r = extF80_lt_quiet(to_extF80(a), to_extF80(b)); sync_from_3e(); return r; }
char floatx80_is_signaling_nan(floatx80_2b a) { return extF80_isSignalingNaN(to_extF80(a)); }

/* float128 conversions */
int float128_to_int32(float128_2b a) { sync_to_3e(); int r = (int)f128_to_i32(to_f128(a), softfloat_roundingMode, true); sync_from_3e(); return r; }
int float128_to_int32_round_to_zero(float128_2b a) { sync_to_3e(); int r = (int)f128_to_i32_r_minMag(to_f128(a), true); sync_from_3e(); return r; }
long long float128_to_int64(float128_2b a) { sync_to_3e(); long long r = (long long)f128_to_i64(to_f128(a), softfloat_roundingMode, true); sync_from_3e(); return r; }
long long float128_to_int64_round_to_zero(float128_2b a) { sync_to_3e(); long long r = (long long)f128_to_i64_r_minMag(to_f128(a), true); sync_from_3e(); return r; }
float32_2b float128_to_float32(float128_2b a) { sync_to_3e(); float32_2b r = from_f32(f128_to_f32(to_f128(a))); sync_from_3e(); return r; }
float64_2b float128_to_float64(float128_2b a) { sync_to_3e(); float64_2b r = from_f64(f128_to_f64(to_f128(a))); sync_from_3e(); return r; }
floatx80_2b float128_to_floatx80(float128_2b a) { sync_to_3e(); floatx80_2b r = from_extF80(f128_to_extF80(to_f128(a))); sync_from_3e(); return r; }

/* float128 ops */
float128_2b float128_round_to_int(float128_2b a) { sync_to_3e(); float128_2b r = from_f128(f128_roundToInt(to_f128(a), softfloat_roundingMode, true)); sync_from_3e(); return r; }
float128_2b float128_add(float128_2b a, float128_2b b) { sync_to_3e(); float128_2b r = from_f128(f128_add(to_f128(a), to_f128(b))); sync_from_3e(); return r; }
float128_2b float128_sub(float128_2b a, float128_2b b) { sync_to_3e(); float128_2b r = from_f128(f128_sub(to_f128(a), to_f128(b))); sync_from_3e(); return r; }
float128_2b float128_mul(float128_2b a, float128_2b b) { sync_to_3e(); float128_2b r = from_f128(f128_mul(to_f128(a), to_f128(b))); sync_from_3e(); return r; }
float128_2b float128_div(float128_2b a, float128_2b b) { sync_to_3e(); float128_2b r = from_f128(f128_div(to_f128(a), to_f128(b))); sync_from_3e(); return r; }
float128_2b float128_rem(float128_2b a, float128_2b b) { sync_to_3e(); float128_2b r = from_f128(f128_rem(to_f128(a), to_f128(b))); sync_from_3e(); return r; }
float128_2b float128_sqrt(float128_2b a) { sync_to_3e(); float128_2b r = from_f128(f128_sqrt(to_f128(a))); sync_from_3e(); return r; }
char float128_eq(float128_2b a, float128_2b b) { sync_to_3e(); char r = f128_eq(to_f128(a), to_f128(b)); sync_from_3e(); return r; }
char float128_le(float128_2b a, float128_2b b) { sync_to_3e(); char r = f128_le(to_f128(a), to_f128(b)); sync_from_3e(); return r; }
char float128_lt(float128_2b a, float128_2b b) { sync_to_3e(); char r = f128_lt(to_f128(a), to_f128(b)); sync_from_3e(); return r; }
char float128_eq_signaling(float128_2b a, float128_2b b) { sync_to_3e(); char r = f128_eq_signaling(to_f128(a), to_f128(b)); sync_from_3e(); return r; }
char float128_le_quiet(float128_2b a, float128_2b b) { sync_to_3e(); char r = f128_le_quiet(to_f128(a), to_f128(b)); sync_from_3e(); return r; }
char float128_lt_quiet(float128_2b a, float128_2b b) { sync_to_3e(); char r = f128_lt_quiet(to_f128(a), to_f128(b)); sync_from_3e(); return r; }
char float128_is_signaling_nan(float128_2b a) { return f128_isSignalingNaN(to_f128(a)); }

char float128_is_nan(float128_2b a) {
    return (0xFFFE000000000000ULL <= (unsigned long long)(a.high << 1))
        && (a.low || (a.high & 0x0000FFFFFFFFFFFFULL));
}
