## Deep mutual recursion, every call out of tail position.
##
## Expected values: `derive.py` ("deep" lines and M3). Depths: README.md,
## "Depths".

Mutual :: [].{
	a : I64 -> I64
	a = |n| if n == 0 { 0 } else { n + b(n - 1) }

	b : I64 -> I64
	b = |n| if n == 0 { 0 } else { 2 * n + a(n - 1) }

	f : I64 -> I64
	f = |n| if n == 0 { 0 } else { n + g(n - 1) }

	g : I64 -> I64
	g = |n| if n == 0 { 0 } else { 3 * n + h(n - 1) }

	h : I64 -> I64
	h = |n| if n == 0 { 0 } else { 5 * n + f(n - 1) }

	## Hofstadter Female and Male sequences: a call's result is the argument
	## of the next call.
	hof_f : I64 -> I64
	hof_f = |n| if n == 0 { 1 } else { n - hof_m(hof_f(n - 1)) }

	hof_m : I64 -> I64
	hof_m = |n| if n == 0 { 0 } else { n - hof_f(hof_m(n - 1)) }

	ev : U64 -> U64
	ev = |n| if n == 0 { 0 } else { 1 + od(n - 1) }

	od : U64 -> U64
	od = |n| if n == 0 { 0 } else { 1 + ev(n - 1) }

	## A record passed in and returned both ways.
	ping : U64, { steps : U32, acc : I128 } -> { steps : U32, acc : I128 }
	ping = |n, r|
		if n == 0 {
			r
		} else {
			out = pong(n - 1, { steps: r.steps + 1, acc: r.acc + 18446744073709551616 })
			{ steps: out.steps, acc: out.acc + n.to_i128() }
		}

	pong : U64, { steps : U32, acc : I128 } -> { steps : U32, acc : I128 }
	pong = |n, r|
		if n == 0 {
			r
		} else {
			out = ping(n - 1, { steps: r.steps + 1, acc: r.acc - 4294967296 })
			{ steps: out.steps, acc: out.acc - 3 * n.to_i128() }
		}
}

# M1 two-way cycle a(n) = n + b(n-1), b(n) = 2n + a(n-1), 10,000 deep
expect Mutual.a(10000) == 75005000

# M2 three-way cycle f -> g -> h -> f with weights 1, 3, 5, 9000 deep
expect Mutual.f(9000) == 121501500

# M3 Hofstadter F(40) == 25 (OEIS A005378), about 30,000 nested calls
expect Mutual.hof_f(40) == 25

# M3 Hofstadter M(40) == 25 (OEIS A005379)
expect Mutual.hof_m(40) == 25

# M4 non-tail even/odd counting, 10,000 deep
expect Mutual.ev(10000) == 10000

# M5 a { steps : U32, acc : I128 } record passed both ways, 5000 deep
expect {
	r = Mutual.ping(5000, { steps: 0, acc: 0 })
	r.steps == 5000 and r.acc == 46116860173536448302500
}
