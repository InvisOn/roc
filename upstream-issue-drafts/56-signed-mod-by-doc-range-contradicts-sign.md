# Draft: the signed `mod_by` docs contradict themselves about the result's sign

> **Upstream or ours:** Upstream docs, in `src/build/roc/Builtin.roc`. The code is consistent; only the doc comment's first sentence is wrong. No arm32 code is involved.

> **Relevance to our arm32 work:** none beyond the testing plan: the arm32 gap test package pins `I128.mod_by` with a negative divisor (a negative result), following the code, not the first doc sentence.

Not filed. For roc-lang/roc.

| | |
|---|---|
| Still an issue? | Yes. The same text is on upstream `main` `0107675934` (read 2026-12-16) and at `444f83c5ba`. Behaviour checked at our tip `3f9e850a5f` with `--opt=dev` and `--opt=interpreter`. |
| Already upstream? | No match found. `gh search issues --repo roc-lang/roc` for "mod_by sign divisor" and "mod_by documentation" returned nothing (2026-12-16). |
| Fixed on our stack? | No. Not our code. |
| Before filing | Recheck the line numbers on the newest `main`. |

---

**Title:** Signed `mod_by` docs: "always in the range `0` up to the absolute value of the divisor" contradicts "the sign of the result matches the sign of the divisor"

**What the docs say**

The doc comment on `I8`, `I16`, `I32`, `I64` and `I128` `mod_by` (`src/build/roc/Builtin.roc` lines 8711, 10421, 12204, 14070 and 15975 on `main` `0107675934`):

```roc
## Return the modulus of the first [I8] by the second. The modulus is
## the remainder left after dividing one number by another, and is
## always in the range `0` up to (but not including) the absolute value
## of the divisor. Unlike [I8.rem_by], the sign of the result matches the
## sign of the divisor.
```

- The first sentence says the result is never negative.
- The second says it takes the divisor's sign, so with a negative divisor it is negative or zero.

**What the code does**

It follows the second sentence (floored modulo). With `--opt=dev` and `--opt=interpreter`:

```roc
package [] {}

expect I8.mod_by(7, -3) == -2
expect I128.mod_by(7, -3) == -2
expect I8.mod_by(-7, -3) == -1
```

All 3 pass.

**Possible fix**

- Change the first sentence. For example: "is always between `0` and the divisor, never equal to the divisor: zero or positive for a positive divisor, zero or negative for a negative one."
- Add a negative-divisor example to the doc block, which is also run as a test:
  ```roc
  expect I8.mod_by(7, -3) == -2
  ```
