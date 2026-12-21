## Argument and result placement for Roc-to-Roc calls on arm32.
##
## Each function prints every argument it gets, so an argument read from the
## wrong register or stack word gives a different string. The expected string
## is the arguments written out by hand. Floats use values with short exact
## decimals.
##
## Placements named below are what the arm32 dev backend's code gives
## (r0-r3 in order, one word per 4 bytes; a multi-word value that does not
## fit in the registers left goes by pointer; a result over two words goes
## through a hidden result pointer in r0).

Args :: [].{
	## U8 in r0, F64 in r1-r2 (an odd start register), U8 in r3.
	odd_f64 : U8, F64, U8 -> Str
	odd_f64 = |a, b, c| "${a.to_str()} ${b.to_str()} ${c.to_str()}"

	## The F64 does not fit in r3 alone, so it goes by pointer in r3.
	f64_last : U32, U32, U32, F64 -> Str
	f64_last = |a, b, c, d| "${a.to_str()} ${b.to_str()} ${c.to_str()} ${d.to_str()}"

	## Registers full; the I64 goes by pointer in a stack word.
	i64_on_stack : U32, U32, U32, U32, I64 -> Str
	i64_on_stack = |a, b, c, d, e| "${a.to_str()} ${b.to_str()} ${c.to_str()} ${d.to_str()} ${e.to_str()}"

	## The I128 needs four words, three are left: by pointer in r1.
	i128_second : I16, I128 -> Str
	i128_second = |a, b| "${a.to_str()} ${b.to_str()}"

	## The I128 fills r0-r3; the U8 is a stack word.
	i128_first : I128, U8 -> Str
	i128_first = |a, b| "${a.to_str()} ${b.to_str()}"

	## U8, I16, U32 in r0-r2; I64 by pointer in r3; the rest in stack words.
	mix : U8, I16, U32, I64, I128, F32, F64, Dec -> Str
	mix = |a, b, c, d, e, f, g, h|
		"${a.to_str()} ${b.to_str()} ${c.to_str()} ${d.to_str()} ${e.to_str()} ${f.to_str()} ${g.to_str()} ${h.to_str()}"

	## The first Str in r0-r2, the second (three words) by pointer in r3.
	two_strs : Str, Str -> Str
	two_strs = |a, b| "${a}|${b}"

	## Four registers and eight stack words, each weighted by a power of two.
	twelve : U32, U32, U32, U32, U32, U32, U32, U32, U32, U32, U32, U32 -> U32
	twelve = |a, b, c, d, e, f, g, h, i, j, k, l|
		a + 2 * b + 4 * c + 8 * d + 16 * e + 32 * f + 64 * g + 128 * h + 256 * i + 512 * j + 1024 * k + 2048 * l

	## Nine F64s: eighteen words, mostly on the stack.
	nine_f64 : F64, F64, F64, F64, F64, F64, F64, F64, F64 -> Str
	nine_f64 = |a, b, c, d, e, f, g, h, i|
		"${a.to_str()} ${b.to_str()} ${c.to_str()} ${d.to_str()} ${e.to_str()} ${f.to_str()} ${g.to_str()} ${h.to_str()} ${i.to_str()}"

	## An F32 as one word between others.
	f32_between : U8, F32, F64, F32 -> Str
	f32_between = |a, b, c, d| "${a.to_str()} ${b.to_str()} ${c.to_str()} ${d.to_str()}"

	## A four-word result, through the hidden result pointer in r0.
	four_ret : U32, U32 -> { a : U32, b : U32, c : U32, d : U32 }
	four_ret = |x, y| { a: x, b: y, c: x + y, d: y - x }

	## A five-word result: the hidden result pointer takes r0 and the
	## arguments move to r1-r3.
	wide_ret : U32, U32, U32 -> { a : U32, b : U32, c : U32, d : U32, e : U32 }
	wide_ret = |x, y, z| { a: x, b: y, c: z, d: x + y, e: y + z }

	i128_ret : I64, I64 -> I128
	i128_ret = |hi, lo| hi.to_i128() * 18446744073709551616 + lo.to_i128()

	## 32 bytes with padding: through a result pointer.
	big_small_ret : I128, U8 -> { big : I128, small : U8 }
	big_small_ret = |big, small| { big: big - 1, small: small + 1 }

	get_at : List(U64), U64 -> Try(U64, [OutOfBounds])
	get_at = |xs, i| xs.get(i)

	drop_first : List(U64), U64 -> List(U64)
	drop_first = |xs, n| List.drop_first(xs, n)

	take_first : List(U64), U64 -> List(U64)
	take_first = |xs, n| List.take_first(xs, n)

	sublist : List(U64), U64, U64 -> List(U64)
	sublist = |xs, start, len| List.sublist(xs, { start, len })
}

# ---- Arguments

# A1 (U8, F64, U8): the F64 starts at an odd register
expect Args.odd_f64(1, 2.25, 3) == "1 2.25 3"

# A2 (U32, U32, U32, F64): the F64 goes by pointer in r3
expect Args.f64_last(4000000000, 2, 3, -7.75) == "4000000000 2 3 -7.75"

# A3 (U32 x4, I64): the I64 goes by pointer in a stack word
expect Args.i64_on_stack(1, 2, 3, 4, -5000000000) == "1 2 3 4 -5000000000"

# A4 (I16, I128): the I128 goes by pointer in r1
expect Args.i128_second(-300, -170141183460469231731687303715884105728) == "-300 -170141183460469231731687303715884105728"

# A5 (I128, U8): the I128 fills r0-r3, the U8 is a stack word
expect Args.i128_first(170141183460469231731687303715884105727, 255) == "170141183460469231731687303715884105727 255"

# A6 (U8, I16, U32, I64, I128, F32, F64, Dec): registers, by-pointer and stack words interleaved
expect
	Args.mix(200, -300, 3000000000, -5000000000, 170141183460469231731687303715884105727, 2.5, -7.75, 1.5)
	== "200 -300 3000000000 -5000000000 170141183460469231731687303715884105727 2.5 -7.75 1.5"

# A7 (Str, Str): a 30-byte (not small) Str in r0-r2, the second by pointer in r3
expect Args.two_strs("thirty bytes, not a small str.", "second") == "thirty bytes, not a small str.|second"

# A8 twelve U32s, 4 in registers and 8 in stack words: sum of k * 2^(k-1) for k = 1..12
expect Args.twelve(1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12) == 45057

# A9 nine F64s, mostly on the stack
expect Args.nine_f64(0.5, 1.5, 2.5, 3.5, 4.5, 5.5, 6.5, 7.5, 8.5) == "0.5 1.5 2.5 3.5 4.5 5.5 6.5 7.5 8.5"

# A10 (U8, F32, F64, F32): F32 as one word between others (F24)
expect Args.f32_between(9, 2.5, -7.75, 0.25) == "9 2.5 -7.75 0.25"

# ---- Results

# R1 a four-word record through a hidden result pointer
expect {
	r = Args.four_ret(10, 32)
	r.a == 10 and r.b == 32 and r.c == 42 and r.d == 22
}

# R2 a five-word record through a hidden result pointer, arguments in r1-r3
expect {
	r = Args.wide_ret(1, 2, 3)
	r.a == 1 and r.b == 2 and r.c == 3 and r.d == 3 and r.e == 5
}

# R3 an I128 result: -1 * 2^64 + 5
expect Args.i128_ret(-1, 5) == -18446744073709551611

# R3 a { big : I128, small : U8 } result (32 bytes with padding)
expect {
	r = Args.big_small_ret(I128.lowest + 1, 254)
	r.big == I128.lowest and r.small == 255
}

# ---- U64 high words reaching list builtins (C calls)

# A11 get at 2^32 is past the end, not index 0
expect Args.get_at([1, 2, 3], 4294967296) == Err(OutOfBounds)

# A12 drop_first 2^32 drops everything, not nothing
expect Args.drop_first([1, 2, 3], 4294967296) == []

# A13 take_first 2^32 + 1 keeps everything, not one
expect Args.take_first([1, 2, 3], 4294967297) == [1, 2, 3]

# A14 sublist starting at 2^32 + 1 is empty, not [2]
expect Args.sublist([1, 2, 3], 4294967297, 1) == []
