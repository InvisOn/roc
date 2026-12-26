# `roc build --opt=speed` stops with an ARC "ownership balance grows without bound" error on a valid program

> **Status 2026-12-26:** seen with a Debug compiler on our branch at `d42e0d80ea`, on upstream `main` `7b23e01d28`. Not tried with a release compiler, or on newer `main`, where `src/lir` has changed. Not filed. No existing issue or PR found (searched again 2026-12-26).

> **Upstream or ours:** Upstream. Our branch changes nothing in `src/lir` or `src/postcheck`, and it happens for `x64musl` too.

**What happens**

- `roc build --no-cache --opt=speed app.roc` stops with an internal compiler error:

      ARC: proc=1 stmt=302: ownership balance grows without bound across jumps to join 5: per-iteration accumulation

- `--opt=size` and `--opt=dev` build the same program.
- The cause has not been traced. The message comes from the check that runs after reference counts are inserted.

**Repro** (`app.roc`, no platform needed)

    main! = |args| {
    	z = args.len().to_i64_wrap() - 2
    	go_i8!([-128, -127, 127, 126, 0, 1, 2, 3, 7, -1, -2, -7, 2, 55, -114, 110, -1, -102, -48, -71, 7, 14, -1, 8, -10, -1], z.to_i8_wrap())
    	Ok({})
    }
    go_i8! : List(I8), I8 => {}
    go_i8! = |xs, z| {
    	for a0 in xs {
    		a = a0.bitwise_xor(z)
    		for _i in [0.U8, 1, 7, 8, 15, 31, 32, 33, 63, 64, 100, 127] {
    		}
    		for b in xs {
    			row_i8!(a, b)
    		}
    	}
    }
    row_i8! = |a, b| {
    			q = if b == 0 "z" else if b == -1 "m" else "${(a // b).to_str()} ${(a % b).to_str()}"
    			m = match a.times_try(b) { Ok(v) => v.to_str(), Err(_) => "o" }
    			p = match a.plus_try(b) { Ok(v) => v.to_str(), Err(_) => "o" }
    			d = match a.minus_try(b) { Ok(v) => v.to_str(), Err(_) => "o" }
    			c = if a < b "<" else if a > b ">" else "="
    			echo!(" ${q} ${m} ${p} ${d} ${c}")
    }
