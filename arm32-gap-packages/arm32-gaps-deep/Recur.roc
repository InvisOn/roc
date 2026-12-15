## Deep non-tail recursion: every recursive call here is out of tail
## position (its result is used after the call), so it is a real stack
## frame, not a loop. Thousands of frames repeat the prologue's realignment
## and entry-sp save, so a drift of even 4 bytes per frame corrupts results.
##
## Expected values: closed forms in the comments, checked by `derive.py`
## ("deep" lines). Depths: README.md, "Depths".

Recur :: [].{
	sum_to : I64 -> I64
	sum_to = |n| if n == 0 { 0 } else { n + sum_to(n - 1) }

	## Each frame adds n * 2^64, so I128 values pass through every frame.
	wide_sum : U64 -> I128
	wide_sum = |n| if n == 0 { 0 } else { wide_sum(n - 1) + n.to_i128().shl_wrap(64) }

	## A four-field record with a 16-aligned field, returned through a
	## result pointer at every level.
	stats : U64 -> { count : U64, total : I128, half : F64, label : Str }
	stats = |n|
		if n == 0 {
			{ count: 0, total: 0, half: 0.0, label: "" }
		} else {
			rest = stats(n - 1)
			{ count: rest.count + 1, total: rest.total + n.to_i128(), half: rest.half + n.to_f64() * 0.5, label: Str.concat(rest.label, "x") }
		}

	digits : U64 -> Str
	digits = |n| if n == 0 { "" } else { "${digits(n - 1)}${(n % 10).to_str()}" }

	grow : U64 -> List(U64)
	grow = |n| if n == 0 { [] } else { List.append(grow(n - 1), n) }

	## A tuple (I128, F32, U8) returned from each frame.
	trip : U64 -> (I128, F32, U8)
	trip = |n|
		if n == 0 {
			(0, 0.0, 0)
		} else {
			rest = trip(n - 1)
			(rest.0 + n.to_i128().shl_wrap(90), rest.1 + 0.5, rest.2.plus_wrap(1))
		}

	## Ten arguments of mixed width: registers, by-pointer and stack words at
	## every level. Each level passes them on with `big` raised by 2^64 and
	## adds `here * n` after the call.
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

	## A closure that captures an I128, so the step's captures go down
	## every frame with it.
	step_by : I128 -> (U64 -> I128)
	step_by = |k| |m| k * m.to_i128() - 3

	apply_n : (U64 -> I128), U64 -> I128
	apply_n = |f, n| if n == 0 { 0 } else { f(n) + apply_n(f, n - 1) }

	## n * 0.001 multiplies by a Dec literal (the rewritten multiply).
	sum_thousandths : U64 -> Dec
	sum_thousandths = |n| if n == 0 { 0.0 } else { sum_thousandths(n - 1) + n.to_dec() * 0.001 }
}

# D1 10,000 non-tail frames: n(n+1)/2
expect Recur.sum_to(10000) == 50005000

# D2 an I128 through each of 2000 frames: 2001000 * 2^64
expect Recur.wide_sum(2000) == 36911934891492812783616000

# D3 a record with U64, I128, F64 and Str returned from each of 2000 frames;
# half is 1000500.0 (every partial sum is a multiple of 0.5 below 2^53, exact)
expect {
	s = Recur.stats(2000)
	s.count == 2000 and s.total == 2001000 and s.half.to_bits() == 4696841441651982336 and Str.count_utf8_bytes(s.label) == 2000
}

# D4 a Str built by interpolation after each of 2000 calls: 2000 bytes
expect Str.count_utf8_bytes(Recur.digits(2000)) == 2000

# D5 a List appended after each of 2000 calls: sum n(n+1)/2
expect List.sum(Recur.grow(2000)) == 2001000

# D6 (F22) a tuple (I128, F32, U8) from each of 2000 frames:
# (2001000 * 2^90, 2000 * 0.5, 2000 mod 256)
expect {
	t = Recur.trip(2000)
	t.0 == 2477118018610045930073147572224000 and t.1.to_bits() == 1148846080 and t.2 == 208
}

# D7 (R4) ten mixed-width arguments down 1000 frames:
# sum over n = 1..1000 of n * (K + 2^100 + (1000 - n) * 2^64), K = -2000000098
expect Recur.spill(1000, 200, -300, 3000000000, -5000000000, 1267650600228229401496703205376, 2.5, -7.75, 1.5, "héllo") == 634459128488683086609011938649703000

# D8 a closure capturing k = 2^70, called in each of 3000 frames:
# k * 3000 * 3001 / 2 - 3 * 3000
expect Recur.apply_n(Recur.step_by(1180591620717411303424), 3000) == 5314433180659426982363127000

# D9 Dec n * 0.001 added after each of 2000 calls: 2001.0
expect Recur.sum_thousandths(2000).to_attos() == 2001000000000000000000
