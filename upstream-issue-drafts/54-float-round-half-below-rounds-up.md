# Draft: `round_to_*_try` rounds the float just below 0.5 up to 1

> **Upstream or ours:** Upstream builtin bug, in `src/build/roc/Builtin.roc`. It reproduces on upstream `main` `b165e7051f` with the interpreter and the dev backend. No arm32 code is involved.

> **Relevance to our arm32 work:** none beyond the testing plan: a test-package design for the arm32 backend expected `Ok(0)` here, and the desktop gave `Ok(1)`. Any arm32 test of float rounding must not pin the current result.

Not filed. For roc-lang/roc.

| | |
|---|---|
| Still an issue? | Yes. 2026-12-15, upstream `main` `b165e7051f`: 3 of the 4 expects below fail with `--opt=interpreter` and with `--opt=dev`. Same code at `444f83c5ba`. |
| Already upstream? | No match found. `gh search issues --repo roc-lang/roc` for "round_to_whole floor 0.5", "F32 round 0.49999997" and "round_to_i32 wrong" returned nothing (2026-12-15). |
| Fixed on our stack? | No. Not our code. |
| Before filing | Not run with `--opt=size`/`speed`. Recheck on the newest `main` if filing much later. |

---

**Title:** `F32`/`F64` `round_to_*_try` rounds the largest float below 0.5 up to 1

**What happens**

- `F32.round_to_i32_try(0.49999997)` returns `Ok(1)`. The value is below 0.5, so the result should be `Ok(0)`.
- The same for the negative value, and for `F64` with `0.49999999999999994`.

**Small program**

```roc
package [] {}

expect F32.round_to_i32_try(0.49999997) == Ok(0)
expect F64.round_to_i64_try(0.49999999999999994) == Ok(0)
expect F32.round_to_i32_try(0.5) == Ok(1)
expect F32.round_to_i32_try(-0.49999997) == Ok(0)
```

`roc test main.roc` (interpreter or `--opt=dev`): 1 passed, 3 failed. Only the `0.5` expect passes.

**Cause**

- `f32_round_to_whole` and `f64_round_to_whole` (`src/build/roc/Builtin.roc`, about line 25162 at `b165e7051f`) compute `floor(x + 0.5)` (and `ceiling(x - 0.5)` below zero):
  ```roc
  f32_round_to_whole = |self| {
  	if self >= 0 {
  		f32_floor_unsafe(self + 0.5)
  	} else {
  		f32_ceiling_unsafe(self - 0.5)
  	}
  }
  ```
- For the largest float below 0.5, `x + 0.5` is not representable and rounds to exactly `1.0`, so the floor is 1.
- Every `F32.round_to_*_try` and `F64.round_to_*_try` goes through these two helpers (for example `round_to_i32_try = |self| F32.to_i32_try(f32_round_to_whole(self))`).

**Possible fix**

- Round half away from zero without the addition: take `t = trunc(x)`, and add the sign when `abs(x - t) >= 0.5`. `x - t` is exact for floats, so the comparison is exact.
- Test: the four expects above.
