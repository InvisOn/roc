## Dec on arm32: an I128 count of 10^-18 units, so four words, with
## multiply and divide through builtins (C calls) and a literal multiply
## rewritten to a 128-bit multiply and a division by a constant, with a cold
## branch to the general multiply past a bound.
##
## Results are compared as attos (`Dec.to_attos`), exact integers. Expected
## values: `derive.py` (DecEdge section), with Dec `times` and `div_by`
## truncating the exact result toward zero.

DecEdge :: [].{
	mul : Dec, Dec -> Dec
	mul = |a, b| a * b

	div : Dec, Dec -> Dec
	div = |a, b| a / b

	rem : Dec, Dec -> Dec
	rem = |a, b| a.rem_by(b)

	## The factor is a literal, so the multiply is rewritten (digits 15,
	## scale 10).
	times_one_and_half : Dec -> Dec
	times_one_and_half = |x| x * 1.5

	## A negative literal factor (digits 25, scale 100).
	times_minus_quarter : Dec -> Dec
	times_minus_quarter = |x| x * -0.25

	plus_try : Dec, Dec -> Try(Dec, [Overflow])
	plus_try = |a, b| a.plus_try(b)

	minus_try : Dec, Dec -> Try(Dec, [Overflow])
	minus_try = |a, b| a.minus_try(b)

	gt : Dec, Dec -> Bool
	gt = |a, b| a > b

	to_str : Dec -> Str
	to_str = |x| x.to_str()

	to_i128 : Dec -> I128
	to_i128 = |x| x.to_i128()
}

# ---- Multiply

# DE1 runtime multiply (general C call): 2.5 * -4.0 == -10.0
expect DecEdge.mul(2.5, -4.0).to_attos() == -10000000000000000000

# DE2 runtime multiply truncates toward zero: 3e-18 * 0.5 == 1e-18
expect DecEdge.mul(Dec.from_attos(3), 0.5).to_attos() == 1

# DE2 runtime multiply truncates toward zero, not down: -3e-18 * 0.5 == -1e-18
expect DecEdge.mul(Dec.from_attos(-3), 0.5).to_attos() == -1

# DE3 literal multiply, fast path: 2.5 * 1.5 == 3.75
expect DecEdge.times_one_and_half(2.5).to_attos() == 3750000000000000000

# DE4 literal multiply at the fast path's bound (attos 22685491128062564230891640495451214097)
expect DecEdge.times_one_and_half(Dec.from_attos(22685491128062564230891640495451214097)).to_attos() == 34028236692093846346337460743176821145

# DE4 literal multiply one past the bound, negative: the cold general multiply
expect DecEdge.times_one_and_half(Dec.from_attos(-22685491128062564230891640495451214098)).to_attos() == -34028236692093846346337460743176821147

# DE5 negative literal factor: 10.000000000000000007 * -0.25 truncates toward zero
expect DecEdge.times_minus_quarter(10.000000000000000007).to_attos() == -2500000000000000001

# ---- Divide and remainder

# DE6 runtime divide truncates: 1.0 / 3.0
expect DecEdge.div(1.0, 3.0).to_attos() == 333333333333333333

# DE6 runtime divide truncates toward zero: -2.0 / 3.0
expect DecEdge.div(-2.0, 3.0).to_attos() == -666666666666666666

# DE7 rem_by of Dec.lowest by 0.7 keeps the dividend's sign
expect DecEdge.rem(Dec.lowest, 0.7).to_attos() == -687303715884105728

# ---- Range edges and compares

# DE8 highest + 1e-18 overflows
expect DecEdge.plus_try(Dec.highest, Dec.from_attos(1)) == Err(Overflow)

# DE8 lowest - 1e-18 overflows
expect DecEdge.minus_try(Dec.lowest, Dec.from_attos(1)) == Err(Overflow)

# DE9 equal high words; the low word's top bit must compare unsigned: attos 2^64 + 2^63 > 2^64 + 1
expect DecEdge.gt(Dec.from_attos(27670116110564327424), Dec.from_attos(18446744073709551617))

# ---- Conversions

# DE10 Dec.lowest to_str: every digit of all four words
expect DecEdge.to_str(Dec.lowest) == "-170141183460469231731.687303715884105728"

# DE10 -1e-18 to_str
expect DecEdge.to_str(Dec.from_attos(-1)) == "-0.000000000000000001"

# DE11 Dec -7.9 to_i128 truncates toward zero and sign-extends
expect DecEdge.to_i128(-7.9) == -7
