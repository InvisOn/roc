## Depth-500 twins of deep cases in the arm32-gaps-deep package (same
## functions, copied so each package stands alone). They are shallow enough
## for the interpreter (`--opt=interpreter`), which a Debug compiler stops
## at 1024 nested calls, so this package can be compared dev against
## interpreter as well as against the desktop.
##
## Expected values: closed forms in the comments, checked by `derive.py`
## ("shallow" lines).

Tree := [Leaf, Node(Tree, I64, Tree)]

Shallow :: [].{
	sum_to : I64 -> I64
	sum_to = |n| if n == 0 { 0 } else { n + sum_to(n - 1) }

	wide_sum : U64 -> I128
	wide_sum = |n| if n == 0 { 0 } else { wide_sum(n - 1) + n.to_i128().shl_wrap(64) }

	stats : U64 -> { count : U64, total : I128, half : F64, label : Str }
	stats = |n|
		if n == 0 {
			{ count: 0, total: 0, half: 0.0, label: "" }
		} else {
			rest = stats(n - 1)
			{ count: rest.count + 1, total: rest.total + n.to_i128(), half: rest.half + n.to_f64() * 0.5, label: Str.concat(rest.label, "x") }
		}

	trip : U64 -> (I128, F32, U8)
	trip = |n|
		if n == 0 {
			(0, 0.0, 0)
		} else {
			rest = trip(n - 1)
			(rest.0 + n.to_i128().shl_wrap(90), rest.1 + 0.5, rest.2.plus_wrap(1))
		}

	spill : U32, U8, I16, U32, I64, I128, F32, F64, Dec, Str -> I128
	spill = |n, b, c, d, e, big, f, g, h, s| {
		here = b.to_i128() + c.to_i128() + d.to_i128() + e.to_i128() + big + f.to_i64_wrap().to_i128() + g.to_i64_wrap().to_i128() + h.to_i128() + Str.count_utf8_bytes(s).to_i128()
		if n == 0 {
			0
		} else {
			rest = spill(n - 1, b, c, d, e, big + 18446744073709551616, f, g, h, s)
			rest + here * n.to_i128()
		}
	}

	step_by : I128 -> (U64 -> I128)
	step_by = |k| |m| k * m.to_i128() - 3

	apply_n : (U64 -> I128), U64 -> I128
	apply_n = |f, n| if n == 0 { 0 } else { f(n) + apply_n(f, n - 1) }

	cycle_a : I64 -> I64
	cycle_a = |n| if n == 0 { 0 } else { n + cycle_b(n - 1) }

	cycle_b : I64 -> I64
	cycle_b = |n| if n == 0 { 0 } else { 2 * n + cycle_a(n - 1) }

	spine : I64, Tree -> Tree
	spine = |n, acc| if n == 0 { acc } else { spine(n - 1, Tree.Node(acc, n, Tree.Leaf)) }

	total : Tree -> I64
	total = |tree|
		match tree {
			Leaf => 0
			Node(left, v, right) => total(left) + v + total(right)
		}
}

# S1 (D1 at 500) non-tail frames: n(n+1)/2
expect Shallow.sum_to(500) == 125250

# S2 (D2 at 500) an I128 through each frame: 125250 * 2^64
expect Shallow.wide_sum(500) == 2310454695232121339904000

# S3 (D3 at 500) a record with U64, I128, F64 and Str from each frame; half is 62625.0
expect {
	s = Shallow.stats(500)
	s.count == 500 and s.total == 125250 and s.half.to_bits() == 4678839928044388352 and Str.count_utf8_bytes(s.label) == 500
}

# S4 (D6 at 500) a tuple (I128, F32, U8) from each frame: (125250 * 2^90, 250.0, 500 mod 256)
expect {
	t = Shallow.trip(500)
	t.0 == 155051989920493879431115309056000 and t.1.to_bits() == 1132068864 and t.2 == 244
}

# S5 (D7 at 500) ten mixed-width arguments:
# sum over n = 1..500 of n * (K + 2^100 + (500 - n) * 2^64), K = -2000000098
expect Shallow.spill(500, 200, -300, 3000000000, -5000000000, 1267650600228229401496703205376, 2.5, -7.75, 1.5, "héllo") == 158773238062891363510821092665101500

# S6 (D8 at 500) a closure capturing k = 2^70: k * 500 * 501 / 2 - 3 * 500
expect Shallow.apply_n(Shallow.step_by(1180591620717411303424), 500) == 147869100494855765753854500

# S7 (M1 at 500) two-way mutual recursion
expect Shallow.cycle_a(500) == 187750

# S8 (T1 at 500) fold a 500-deep left spine: n(n+1)/2
expect Shallow.total(Shallow.spine(500, Tree.Leaf)) == 125250
