## F32 on arm32: scalar VFP single precision. Every check compares bit
## patterns (`F32.to_bits`, `F64.to_bits`), so -0.0, +0.0 and NaN are told
## apart and no float `==` is needed.
##
## Expected bits come from `derive.py` (Float32 section): one `+ - * /` or
## `sqrt` on two F32 values, done in F64 and rounded once to F32, is
## correctly rounded.

Float32 :: [].{
	add : F32, F32 -> F32
	add = |a, b| a + b

	sub : F32, F32 -> F32
	sub = |a, b| a - b

	mul : F32, F32 -> F32
	mul = |a, b| a * b

	div : F32, F32 -> F32
	div = |a, b| a / b

	sqrt : F32 -> F32
	sqrt = |a| a.sqrt()

	negate : F32 -> F32
	negate = |a| -a

	less : F32, F32 -> Bool
	less = |a, b| a < b

	at_least : F32, F32 -> Bool
	at_least = |a, b| a >= b

	## A tail call, so a loop: this tests per-step rounding, not depth.
	sum_tenths : U64, F32 -> F32
	sum_tenths = |n, acc| if n == 0 { acc } else { sum_tenths(n - 1, acc + 0.1) }

	bigger : F32, F32 -> F32
	bigger = |a, b| F32.max(a, b)

	from_i32 : I32 -> F32
	from_i32 = |x| x.to_f32()

	from_u32 : U32 -> F32
	from_u32 = |x| x.to_f32()

	from_u8 : U8 -> F32
	from_u8 = |x| x.to_f32()

	to_i32_wrap : F32 -> I32
	to_i32_wrap = |x| x.to_i32_wrap()

	to_i32_try : F32 -> Try(I32, [OutOfRange])
	to_i32_try = |x| x.to_i32_try()

	widen : F32 -> F64
	widen = |x| x.to_f64()

	narrow : F64 -> F32
	narrow = |x| x.to_f32_wrap()

	narrow_try : F64 -> Try(F32, [OutOfRange])
	narrow_try = |x| x.to_f32_try()

	floor_to_i32_try : F32 -> Try(I32, [OutOfRange])
	floor_to_i32_try = |x| x.floor_to_i32_try()

	## Roc orders fields by alignment, so the F32s, the F64 and the U8 sit at
	## offsets unlike the source order.
	swap : { x : F32, w : F64, y : F32, tag : U8 } -> { x : F32, w : F64, y : F32, tag : U8 }
	swap = |r| { x: r.y, w: r.w, y: r.x, tag: r.tag + 1 }

	sum_list : List(F32) -> F32
	sum_list = |xs| xs.fold(0.0, |acc, x| acc + x)
}

## -0.0 from its bits, so no literal parsing or folding is involved.
neg_zero : F32
neg_zero = F32.from_bits(2147483648)

# ---- Arithmetic and rounding per step

# F1 0.1 + 0.2 in F32: bits 0x3e99999a
expect Float32.add(0.1, 0.2).to_bits() == 1050253722

# F2 (2^24 + 1) - 2^24: each F32 step rounds to single precision (F64 between steps gives 1)
expect Float32.add(Float32.add(16777216.0, 1.0), -16777216.0).to_bits() == 0

# F3 1000 additions of 0.1 in F32 give 99.99905 (0x42c7ff83); F64 accumulation would give 100.0
expect Float32.sum_tenths(1000, 0.0).to_bits() == 1120403331

# F4 1 / 3: bits 0x3eaaaaab
expect Float32.div(1.0, 3.0).to_bits() == 1051372203

# F4 sqrt(2) (vsqrt.f32): bits 0x3fb504f3
expect Float32.sqrt(2.0).to_bits() == 1068827891

# ---- Subnormals: must not be flushed to zero

# F5 the smallest subnormal doubles
expect Float32.mul(F32.from_bits(1), 2.0).to_bits() == 2

# F5 the smallest normal halves to a subnormal: 0x00400000
expect Float32.div(F32.from_bits(8388608), 2.0).to_bits() == 4194304

# F5 the smallest subnormal halves to a tie that rounds to even: 0
expect Float32.div(F32.from_bits(1), 2.0).to_bits() == 0

# F5 three ulps halve to 1.5 ulps, which rounds to even: 2
expect Float32.div(F32.from_bits(3), 2.0).to_bits() == 2

# ---- Signed zero

# F6 negate(0.0) is -0.0: bits 0x80000000
expect Float32.negate(0.0).to_bits() == 2147483648

# F6 -0.0 + 0.0 is +0.0
expect Float32.add(neg_zero, 0.0).to_bits() == 0

# F6 -0.0 + -0.0 is -0.0
expect Float32.add(neg_zero, neg_zero).to_bits() == 2147483648

# ---- Infinity and NaN

# F7 1.0 / 0.0 is +infinity: bits 0x7f800000
expect Float32.div(1.0, 0.0).to_bits() == 2139095040

# F7 F32.highest * 2 overflows to +infinity
expect Float32.mul(F32.highest, 2.0).to_bits() == 2139095040

# F8 infinity - infinity is NaN: to_bits gives the canonical 0x7fc00000
expect Float32.sub(F32.infinity, F32.infinity).to_bits() == 2143289344

# F8 infinity - infinity is NaN by is_nan
expect Float32.sub(F32.infinity, F32.infinity).is_nan()

# F9 NaN < 1.0 is false (an unordered compare must not pass `lt`)
expect !Float32.less(F32.nan, 1.0)

# F9 NaN >= 1.0 is false
expect !Float32.at_least(F32.nan, 1.0)

# F10 max(NaN, 1.0) is 1.0: max = if a > b then a else b, and NaN > 1.0 is false
expect Float32.bigger(F32.nan, 1.0).to_bits() == 1065353216

# F10 max(1.0, NaN) is NaN: 1.0 > NaN is false, so b
expect Float32.bigger(1.0, F32.nan).is_nan()

# ---- Conversions

# F11 I32 16777217 to F32 ties to even: 2^24, bits 0x4b800000
expect Float32.from_i32(16777217).to_bits() == 1266679808

# F12 U32 4294967295 to F32 uses the unsigned convert: 2^32, bits 0x4f800000
expect Float32.from_u32(4294967295).to_bits() == 1333788672

# F13 I32.lowest to F32: -2^31
expect Float32.from_i32(I32.lowest).to_bits() == 3472883712

# F13 U8 255 to F32
expect Float32.from_u8(255).to_bits() == 1132396544

# F14 F32 3e9 to_i32_wrap wraps the integer part (vcvt saturates): 3000000000 - 2^32
expect Float32.to_i32_wrap(3000000000.0) == -1294967296

# F15 F32 -2.5 to_i32_wrap truncates toward zero
expect Float32.to_i32_wrap(-2.5) == -2

# F16 F32 2^31 to_i32_try does not fit
expect Float32.to_i32_try(2147483648.0) == Err(OutOfRange)

# F16 F32 -2^31 to_i32_try fits exactly
expect Float32.to_i32_try(-2147483648.0) == Ok(-2147483648)

# F17 F32 0.1 widened to F64 exactly: bits 0x3fb99999a0000000
expect Float32.widen(0.1).to_bits() == 4591870180174331904

# F18 F64 1 + 2^-24 to F32 is a tie that rounds to even: 1.0
expect Float32.narrow(F64.from_bits(4607182419068452864)).to_bits() == 1065353216

# F18 F64 1 + 3 * 2^-24 to F32 is a tie that rounds to even, upward: 1 + 2^-22
expect Float32.narrow(F64.from_bits(4607182419605323776)).to_bits() == 1065353218

# F19 F64 1e39 to_f32_try is past F32.highest
expect Float32.narrow_try(1.0e39) == Err(OutOfRange)

# F20 F32 -0.5 floor_to_i32_try is -1
expect Float32.floor_to_i32_try(-0.5) == Ok(-1)

# ---- F32 through data

# F21 a record { x : F32, w : F64, y : F32, tag : U8 } in and out of a function
expect {
	r = Float32.swap({ x: 1.25, w: -2.5, y: 3.75, tag: 7 })
	r.x.to_bits() == 1081081856 and r.w.to_bits() == 13836183955189006336 and r.y.to_bits() == 1067450368 and r.tag == 8
}

# F23 a fold over a List(F32): 0.25 + 0.5 + 0.75 == 1.5
expect Float32.sum_list([0.25, 0.5, 0.75]).to_bits() == 1069547520
