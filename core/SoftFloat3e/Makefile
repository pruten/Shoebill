SOURCE_DIR = source
SPECIALIZE_TYPE = 8086

CC = clang
CFLAGS = -arch arm64 -O3 -mmacosx-version-min=14.0
SF_OPTS = -DSOFTFLOAT_FAST_INT64 -DSOFTFLOAT_ROUND_ODD -DINLINE_LEVEL=5 \
  -DSOFTFLOAT_FAST_DIV32TO16 -DSOFTFLOAT_FAST_DIV64TO32
INCLUDES = -I. -I$(SPECIALIZE_TYPE) -Iinclude

BUILDDIR = build
COMPILE = $(CC) -c $(CFLAGS) $(SF_OPTS) $(INCLUDES) -o $@ $<

SRCS_PRIMS = s_eq128 s_le128 s_lt128 s_shortShiftLeft128 s_shortShiftRight128 \
  s_shortShiftRightJam64 s_shortShiftRightJam64Extra s_shortShiftRightJam128 \
  s_shortShiftRightJam128Extra s_shiftRightJam32 s_shiftRightJam64 \
  s_shiftRightJam64Extra s_shiftRightJam128 s_shiftRightJam128Extra \
  s_shiftRightJam256M s_countLeadingZeros8 s_countLeadingZeros16 \
  s_countLeadingZeros32 s_countLeadingZeros64 s_add128 s_add256M s_sub128 \
  s_sub256M s_mul64ByShifted32To128 s_mul64To128 s_mul128By32 s_mul128To256M \
  s_approxRecip_1Ks s_approxRecip32_1 s_approxRecipSqrt_1Ks s_approxRecipSqrt32_1

SRCS_SPEC = softfloat_raiseFlags s_f32UIToCommonNaN s_commonNaNToF32UI \
  s_propagateNaNF32UI s_f64UIToCommonNaN s_commonNaNToF64UI s_propagateNaNF64UI \
  extF80M_isSignalingNaN s_extF80UIToCommonNaN s_commonNaNToExtF80UI \
  s_propagateNaNExtF80UI f128M_isSignalingNaN s_f128UIToCommonNaN \
  s_commonNaNToF128UI s_propagateNaNF128UI

SRCS_OTHER = s_roundToUI32 s_roundToUI64 s_roundToI32 s_roundToI64 \
  s_normSubnormalF32Sig s_roundPackToF32 s_normRoundPackToF32 \
  s_addMagsF32 s_subMagsF32 s_mulAddF32 \
  s_normSubnormalF64Sig s_roundPackToF64 s_normRoundPackToF64 \
  s_addMagsF64 s_subMagsF64 s_mulAddF64 \
  s_normSubnormalExtF80Sig s_roundPackToExtF80 s_normRoundPackToExtF80 \
  s_addMagsExtF80 s_subMagsExtF80 \
  s_normSubnormalF128Sig s_roundPackToF128 s_normRoundPackToF128 \
  s_addMagsF128 s_subMagsF128 s_mulAddF128 \
  softfloat_state \
  ui32_to_f32 ui32_to_f64 ui32_to_extF80 ui32_to_f128 \
  ui64_to_f32 ui64_to_f64 ui64_to_extF80 ui64_to_f128 \
  i32_to_f32 i32_to_f64 i32_to_extF80 i32_to_f128 \
  i64_to_f32 i64_to_f64 i64_to_extF80 i64_to_f128 \
  f32_to_ui32 f32_to_ui64 f32_to_i32 f32_to_i64 \
  f32_to_ui32_r_minMag f32_to_ui64_r_minMag f32_to_i32_r_minMag f32_to_i64_r_minMag \
  f32_to_f64 f32_to_extF80 f32_to_f128 \
  f32_roundToInt f32_add f32_sub f32_mul f32_mulAdd f32_div f32_rem f32_sqrt \
  f32_eq f32_le f32_lt f32_eq_signaling f32_le_quiet f32_lt_quiet f32_isSignalingNaN \
  f64_to_ui32 f64_to_ui64 f64_to_i32 f64_to_i64 \
  f64_to_ui32_r_minMag f64_to_ui64_r_minMag f64_to_i32_r_minMag f64_to_i64_r_minMag \
  f64_to_f32 f64_to_extF80 f64_to_f128 \
  f64_roundToInt f64_add f64_sub f64_mul f64_mulAdd f64_div f64_rem f64_sqrt \
  f64_eq f64_le f64_lt f64_eq_signaling f64_le_quiet f64_lt_quiet f64_isSignalingNaN \
  extF80_to_ui32 extF80_to_ui64 extF80_to_i32 extF80_to_i64 \
  extF80_to_ui32_r_minMag extF80_to_ui64_r_minMag extF80_to_i32_r_minMag extF80_to_i64_r_minMag \
  extF80_to_f32 extF80_to_f64 extF80_to_f128 \
  extF80_roundToInt extF80_add extF80_sub extF80_mul extF80_div extF80_rem extF80_sqrt \
  extF80_eq extF80_le extF80_lt extF80_eq_signaling extF80_le_quiet extF80_lt_quiet \
  extF80_isSignalingNaN \
  f128_to_ui32 f128_to_ui64 f128_to_i32 f128_to_i64 \
  f128_to_ui32_r_minMag f128_to_ui64_r_minMag f128_to_i32_r_minMag f128_to_i64_r_minMag \
  f128_to_f32 f128_to_f64 f128_to_extF80 \
  f128_roundToInt f128_add f128_sub f128_mul f128_mulAdd f128_div f128_rem f128_sqrt \
  f128_eq f128_le f128_lt f128_eq_signaling f128_le_quiet f128_lt_quiet f128_isSignalingNaN

ALL_SRCS = $(SRCS_PRIMS) $(SRCS_SPEC) $(SRCS_OTHER)
OBJS = $(addprefix $(BUILDDIR)/,$(addsuffix .o,$(ALL_SRCS)))

all: libsoftfloat3e.a

$(BUILDDIR):
	mkdir -p $(BUILDDIR)

libsoftfloat3e.a: $(BUILDDIR) $(OBJS)
	ar crs $@ $(OBJS)

SPEC_SRCS_LIST = softfloat_raiseFlags extF80M_isSignalingNaN f128M_isSignalingNaN \
  s_commonNaNToExtF80UI s_commonNaNToF128UI s_commonNaNToF32UI s_commonNaNToF64UI \
  s_extF80UIToCommonNaN s_f128UIToCommonNaN s_f32UIToCommonNaN s_f64UIToCommonNaN \
  s_propagateNaNExtF80UI s_propagateNaNF128UI s_propagateNaNF32UI s_propagateNaNF64UI
SPEC_OBJS = $(addprefix $(BUILDDIR)/,$(addsuffix .o,$(SPEC_SRCS_LIST)))

$(SPEC_OBJS): $(BUILDDIR)/%.o: $(SPECIALIZE_TYPE)/%.c | $(BUILDDIR)
	$(CC) -c $(CFLAGS) $(SF_OPTS) $(INCLUDES) -o $@ $<

$(BUILDDIR)/softfloat_state.o: $(SOURCE_DIR)/softfloat_state.c | $(BUILDDIR)
	$(CC) -c $(CFLAGS) $(SF_OPTS) $(INCLUDES) -o $@ $<

$(BUILDDIR)/%.o: $(SOURCE_DIR)/%.c | $(BUILDDIR)
	$(CC) -c $(CFLAGS) $(SF_OPTS) $(INCLUDES) -o $@ $<

clean:
	rm -rf $(BUILDDIR) libsoftfloat3e.a

.PHONY: all clean
