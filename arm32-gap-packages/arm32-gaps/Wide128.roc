## I128 and U128 on a 4-byte word: an I128 is four words, so carries,
## borrows, shifts and compares cross three word boundaries.
##
## Every operand reaches the operation through a function argument unless a
## comment says "literal". Expected values: closed forms in the comments, or
## `derive.py` (Wide128 section).

Wide128 :: [].{
	u_mul_wrap : U128, U128 -> U128
	u_mul_wrap = |a, b| a.times_wrap(b)

	i_mul_wrap : I128, I128 -> I128
	i_mul_wrap = |a, b| a.times_wrap(b)

	u_add_wrap : U128, U128 -> U128
	u_add_wrap = |a, b| a.plus_wrap(b)

	i_sub_wrap : I128, I128 -> I128
	i_sub_wrap = |a, b| a.minus_wrap(b)

	i_mul_try : I128, I128 -> Try(I128, [Overflow])
	i_mul_try = |a, b| a.times_try(b)

	i_sub_try : I128, I128 -> Try(I128, [Overflow])
	i_sub_try = |a, b| a.minus_try(b)

	div_trunc : I128, I128 -> I128
	div_trunc = |a, b| a.div_trunc_by(b)

	rem : I128, I128 -> I128
	rem = |a, b| a.rem_by(b)

	div_floor : I128, I128 -> I128
	div_floor = |a, b| a.div_floor_by(b)

	modulo : I128, I128 -> I128
	modulo = |a, b| a.mod_by(b)

	div_try : I128, I128 -> Try(I128, [DivByZero, Overflow])
	div_try = |a, b| a.div_try(b)

	## The divisor is a literal, so the multiply-high rewrite applies.
	floor_quintillion : I128 -> I128
	floor_quintillion = |a| a.div_floor_by(1000000000000000000)

	## The divisor is a literal, so the multiply-high rewrite applies.
	mod_quintillion : I128 -> I128
	mod_quintillion = |a| a.mod_by(1000000000000000000)

	u_shl : U128, U8 -> U128
	u_shl = |x, k| x.shl_wrap(k)

	u_shr : U128, U8 -> U128
	u_shr = |x, k| x.shr_wrap(k)

	u_shr_zf : U128, U8 -> U128
	u_shr_zf = |x, k| x.shr_zf_wrap(k)

	i_shl : I128, U8 -> I128
	i_shl = |x, k| x.shl_wrap(k)

	i_shr : I128, U8 -> I128
	i_shr = |x, k| x.shr_wrap(k)

	i_shr_zf : I128, U8 -> I128
	i_shr_zf = |x, k| x.shr_zf_wrap(k)

	u_gt : U128, U128 -> Bool
	u_gt = |a, b| a > b

	i_gt : I128, I128 -> Bool
	i_gt = |a, b| a > b

	i_lt : I128, I128 -> Bool
	i_lt = |a, b| a < b

	to_i64_wrap : I128 -> I64
	to_i64_wrap = |x| x.to_i64_wrap()

	to_i32_try : I128 -> Try(I32, [OutOfRange])
	to_i32_try = |x| x.to_i32_try()

	to_u32_wrap : I128 -> U32
	to_u32_wrap = |x| x.to_u32_wrap()

	widen_i64 : I64 -> I128
	widen_i64 = |x| x.to_i128()

	widen_i32 : I32 -> I128
	widen_i32 = |x| x.to_i128()

	widen_u64 : U64 -> U128
	widen_u64 = |x| x.to_u128()

	to_f64_bits : I128 -> U64
	to_f64_bits = |x| x.to_f64().to_bits()

	to_dec_try : I128 -> Try(Dec, [OutOfRange])
	to_dec_try = |x| x.to_dec_try()
}

## 0x80000001_80000001_80000001_80000001: bits 31 and 32 of every word
## boundary set.
pattern : U128
pattern = 0x80000001_80000001_80000001_80000001

## `pattern` as an I128 (its top bit is set, so it is negative).
pattern_signed : I128
pattern_signed = -170141183341626987932620681208561401855

# ---- Wrapping and checked arithmetic

# W1 U128 (2^32-1)^2: the carry out of word 0 into words 1 and 2
expect Wide128.u_mul_wrap(4294967295, 4294967295) == 18446744065119617025

# W2 I128 64x64 product fills four words, then wraps negative: 2^128 - 2^65 + 1 - 2^128
expect Wide128.i_mul_wrap(18446744073709551615, 18446744073709551615) == -36893488147419103231

# W3 I128 highest * 2 wraps to -2
expect Wide128.i_mul_wrap(I128.highest, 2) == -2

# W4 U128 (2^96+1)(2^32+1): the partial product out of word 3 is dropped
expect Wide128.u_mul_wrap(79228162514264337593543950337, 4294967297) == 79228162514264337597838917633

# W5 U128 highest^2 wraps to 1
expect Wide128.u_mul_wrap(U128.highest, U128.highest) == 1

# W6 U128 (2^96-1) + 1: the carry ripples through words 0, 1 and 2
expect Wide128.u_add_wrap(79228162514264337593543950335, 1) == 79228162514264337593543950336

# W7 I128 0 - 2^64: the borrow ripples into words 2 and 3
expect Wide128.i_sub_wrap(0, 18446744073709551616) == -18446744073709551616

# W8 I128 2^64 * 2^63 = 2^127 does not fit
expect Wide128.i_mul_try(18446744073709551616, 9223372036854775808) == Err(Overflow)

# W9 I128 -2^64 * 2^63 = -2^127 is exactly I128.lowest
expect Wide128.i_mul_try(-18446744073709551616, 9223372036854775808) == Ok(I128.lowest)

# W10 I128 -2^126 - 2^126 is exactly I128.lowest
expect Wide128.i_sub_try(-85070591730234615865843651857942052864, 85070591730234615865843651857942052864) == Ok(I128.lowest)

# W11 I128 -2^126 - (2^126 + 1) is one past I128.lowest
expect Wide128.i_sub_try(-85070591730234615865843651857942052864, 85070591730234615865843651857942052865) == Err(Overflow)

# ---- Division by a runtime divisor: A = 2^100 + 12345, B = 2^40 + 3,
# ---- Q = A // B = 1152921504603701248, R = A % B = 9449529 (derive.py)

# W12 +A div_trunc_by +B == Q
expect Wide128.div_trunc(1267650600228229401496703217721, 1099511627779) == 1152921504603701248

# W12 +A rem_by +B == R
expect Wide128.rem(1267650600228229401496703217721, 1099511627779) == 9449529

# W13 +A div_trunc_by -B == -Q
expect Wide128.div_trunc(1267650600228229401496703217721, -1099511627779) == -1152921504603701248

# W13 +A rem_by -B == R (sign of the dividend)
expect Wide128.rem(1267650600228229401496703217721, -1099511627779) == 9449529

# W13 +A div_floor_by -B == -Q - 1
expect Wide128.div_floor(1267650600228229401496703217721, -1099511627779) == -1152921504603701249

# W13 +A mod_by -B == R - B (sign of the divisor)
expect Wide128.modulo(1267650600228229401496703217721, -1099511627779) == -1099502178250

# W14 -A div_trunc_by +B == -Q
expect Wide128.div_trunc(-1267650600228229401496703217721, 1099511627779) == -1152921504603701248

# W14 -A rem_by +B == -R
expect Wide128.rem(-1267650600228229401496703217721, 1099511627779) == -9449529

# W14 -A div_floor_by +B == -Q - 1
expect Wide128.div_floor(-1267650600228229401496703217721, 1099511627779) == -1152921504603701249

# W14 -A mod_by +B == B - R
expect Wide128.modulo(-1267650600228229401496703217721, 1099511627779) == 1099502178250

# W15 -A div_trunc_by -B == Q
expect Wide128.div_trunc(-1267650600228229401496703217721, -1099511627779) == 1152921504603701248

# W15 -A rem_by -B == -R
expect Wide128.rem(-1267650600228229401496703217721, -1099511627779) == -9449529

# ---- Division by a literal, and the edges of the range

# W16 literal divisor (multiply-high rewrite): -(10^30 + 7) div_floor_by 10^18
expect Wide128.floor_quintillion(-1000000000000000000000000000007) == -1000000000001

# W16 literal divisor (multiply-high rewrite): -(10^30 + 7) mod_by 10^18
expect Wide128.mod_quintillion(-1000000000000000000000000000007) == 999999999999999993

# W17 lowest rem_by highest: lowest = -highest - 1, so the remainder is -1
expect Wide128.rem(I128.lowest, I128.highest) == -1

# W17 lowest mod_by highest == highest - 1
expect Wide128.modulo(I128.lowest, I128.highest) == 170141183460469231731687303715884105726

# W17 lowest div_floor_by highest == -2
expect Wide128.div_floor(I128.lowest, I128.highest) == -2

# W18 highest div_trunc_by a runtime -1 == lowest + 1
expect Wide128.div_trunc(I128.highest, -1) == -170141183460469231731687303715884105727

# W19 lowest / -1 does not fit (documented at I128.div_try)
expect Wide128.div_try(I128.lowest, -1) == Err(Overflow)

# ---- Shifts by counts at and next to each word boundary (derive.py)

# W20 U128 shl of pattern by 0: the control
expect Wide128.u_shl(pattern, 0) == 170141183579311475530753926223206809601

# W20 U128 shl of pattern by 31, 32, 33, 63, 64, 95, 96, 127
expect
	[
		Wide128.u_shl(pattern, 31),
		Wide128.u_shl(pattern, 32),
		Wide128.u_shl(pattern, 33),
		Wide128.u_shl(pattern, 63),
		Wide128.u_shl(pattern, 64),
		Wide128.u_shl(pattern, 95),
		Wide128.u_shl(pattern, 96),
		Wide128.u_shl(pattern, 127),
	]
	== [
		255211775250124969497064266826413768704,
		170141183579311475530753926221059325952,
		237684487598133245010350440448,
		255211775250124969492452580805838897152,
		170141183579311475521530554179909582848,
		255211775230317928854663124370598133760,
		170141183539697394245951641309428056064,
		170141183460469231731687303715884105728,
	]

# W21 U128 shr (logical) of pattern by 31, 32, 33, 63, 64, 95, 96, 127
expect
	[
		Wide128.u_shr(pattern, 31),
		Wide128.u_shr(pattern, 32),
		Wide128.u_shr(pattern, 33),
		Wide128.u_shr(pattern, 63),
		Wide128.u_shr(pattern, 64),
		Wide128.u_shr(pattern, 95),
		Wide128.u_shr(pattern, 96),
		Wide128.u_shr(pattern, 127),
	]
	== [
		79228162569604569827557507075,
		39614081284802284913778753537,
		19807040642401142456889376768,
		18446744086594453507,
		9223372043297226753,
		4294967299,
		2147483649,
		1,
	]

# W22 I128 shr (arithmetic) of the negative pattern by 31, 32, 33, 63, 64, 95, 96, 127
expect
	[
		Wide128.i_shr(pattern_signed, 31),
		Wide128.i_shr(pattern_signed, 32),
		Wide128.i_shr(pattern_signed, 33),
		Wide128.i_shr(pattern_signed, 63),
		Wide128.i_shr(pattern_signed, 64),
		Wide128.i_shr(pattern_signed, 95),
		Wide128.i_shr(pattern_signed, 96),
		Wide128.i_shr(pattern_signed, 127),
	]
	== [
		-79228162458924105359530393597,
		-39614081229462052679765196799,
		-19807040614731026339882598400,
		-18446744060824649725,
		-9223372030412324863,
		-4294967293,
		-2147483647,
		-1,
	]

# W23 I128 shl 1 by 127 lands on the sign bit: I128.lowest
expect Wide128.i_shl(1, 127) == I128.lowest

# W23 I128 shr (arithmetic) of lowest by 64 is a pure word move with sign fill: -2^63
expect Wide128.i_shr(I128.lowest, 64) == -9223372036854775808

# W23 I128 shr_zf of -1 by 127 fills with zeros: 1
expect Wide128.i_shr_zf(-1, 127) == 1

# W23 U128 shr_zf of highest by 96 leaves word 3 in word 0: 2^32 - 1
expect Wide128.u_shr_zf(U128.highest, 96) == 4294967295

# ---- Comparisons across word boundaries

# W24 U128 2^64 + 2^63 > 2^64 + 1: equal high words; the low word's top bit must compare unsigned
expect Wide128.u_gt(27670116110564327424, 18446744073709551617)

# W25 I128 2^64 + 2^31 > 2^64 + 1: the same at the 32-bit boundary
expect Wide128.i_gt(18446744075857035264, 18446744073709551617)

# W26 I128 -2^64 < -1: the low words of -1 are larger
expect Wide128.i_lt(-18446744073709551616, -1)

# W27 I128 lowest < highest
expect Wide128.i_lt(I128.lowest, I128.highest)

# W27 U128 2^32 > 2^32 - 1
expect Wide128.u_gt(4294967296, 4294967295)

# W27 U128 2^96 > 2^96 - 1
expect Wide128.u_gt(79228162514264337593543950336, 79228162514264337593543950335)

# ---- Conversions

# W28 I128 2^64 + 5 to_i64_wrap keeps word 0 and 1: 5
expect Wide128.to_i64_wrap(18446744073709551621) == 5

# W28 I128 2^63 to_i64_wrap: -2^63
expect Wide128.to_i64_wrap(9223372036854775808) == -9223372036854775808

# W29 I128 2^31 to_i32_try does not fit
expect Wide128.to_i32_try(2147483648) == Err(OutOfRange)

# W29 I128 -2^31 to_i32_try fits exactly
expect Wide128.to_i32_try(-2147483648) == Ok(-2147483648)

# W30 I128 -1 to_u32_wrap: 2^32 - 1
expect Wide128.to_u32_wrap(-1) == 4294967295

# W31 I64 -1 to_i128 sign-extends into words 2 and 3
expect Wide128.widen_i64(-1) == -1

# W31 I32 lowest to_i128 sign-extends into words 1, 2 and 3
expect Wide128.widen_i32(I32.lowest) == -2147483648

# W31 U64 highest to_u128 zero-extends into words 2 and 3
expect Wide128.widen_u64(U64.highest) == 18446744073709551615

# W32 I128 2^53 + 1 to_f64 ties to even: bits 0x4340000000000000
expect Wide128.to_f64_bits(9007199254740993) == 4845873199050653696

# W33 I128 -(2^100) to_f64: bits 0xc630000000000000
expect Wide128.to_f64_bits(-1267650600228229401496703205376) == 14280914418391842816

# W34 I128 170141183460469231731 (the largest whole Dec) to_dec_try fits
expect Wide128.to_dec_try(170141183460469231731) == Ok(170141183460469231731.0)

# W34 I128 170141183460469231732 to_dec_try does not fit
expect Wide128.to_dec_try(170141183460469231732) == Err(OutOfRange)
