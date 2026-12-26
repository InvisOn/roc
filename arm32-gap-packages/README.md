# arm32 gap packages

Two pure Roc packages, run with `roc test`, for what the community
packages barely touch on a 4-byte word: I128/U128, F32, argument and
result placement, Dec, and deep or mutual recursion.

- Design: `incremental-plan/arm32-gap-package-design.md`.
- Testing plan: `incremental-plan/testing-plan.md`, "Coverage gap".
- No platform is needed. On an arm32 `roc`, every expect runs as native
  arm32 code from the dev backend.

## Layout

```
arm32-gaps/          main package: also runs under --opt=interpreter
  main.roc           package [Wide128, Float32, Args, DecEdge, Shallow] {}
  Wide128.roc        56 expects
  Float32.roc        35 expects
  Args.roc           18 expects
  DecEdge.roc        16 expects
  Shallow.roc         8 expects (depth-500 twins of deep cases)
arm32-gaps-deep/     deep package: dev backend only
  main.roc           package [Recur, Mutual, Trees] {}
  Recur.roc           9 expects
  Mutual.roc          6 expects
  Trees.roc           6 expects
derive.py            the expected values, recomputed and asserted
```

154 expects in all: 133 in `arm32-gaps`, 21 in `arm32-gaps-deep`.

## How to run

Use the same `roc` commit on every machine. `--no-cache` makes every run
compile and run every expect.

```sh
# desktop (the reference run)
roc test --no-cache --verbose arm32-gaps/main.roc
roc test --no-cache --verbose arm32-gaps-deep/main.roc
roc test --no-cache --verbose --opt=interpreter arm32-gaps/main.roc

# qemu, with an arm32 roc
qemu-arm-static -cpu cortex-a9 ./roc test --no-cache --verbose --jobs=4 arm32-gaps/main.roc
qemu-arm-static -cpu cortex-a9 ./roc test --no-cache --verbose --jobs=4 arm32-gaps-deep/main.roc
qemu-arm-static -cpu cortex-a9 ./roc test --no-cache --verbose --jobs=4 --opt=interpreter arm32-gaps/main.roc

# expected values
python3 -I derive.py
```

- Keep `--jobs=4` for an arm32 `roc`: more workers can exhaust the 32-bit
  address space.
- Run the deep package with the dev backend only. A Debug compiler's
  interpreter stops at 1024 nested calls, so its deep expects fail there
  with "overflowed its stack memory".
- `--verbose` prints `PASS: File.roc:LINE` per expect, or a failure block
  naming the line. The comment above that line names the case ID.

## Case IDs

Each expect has a comment `# <ID> <what it checks>`. One expect checks one
thing; a case ID with several expects has one expect per value.

### Wide128 (I128 and U128)

- W1-W7: wrapping multiply, add and subtract; carries and borrows across
  words.
- W8-W11: `times_try` and `minus_try` at the exact overflow boundary.
- W12-W15: division by a runtime divisor, all four sign pairs:
  `div_trunc_by` and `rem_by` for each, plus `div_floor_by` and `mod_by`
  where they differ (W13, W14).
- W16: division by a literal (the multiply-high rewrite).
- W17-W19: `lowest` and `highest` as operands; `lowest / -1`.
- W20-W22: shift left, logical right and arithmetic right by 31, 32, 33,
  63, 64, 95, 96 and 127; one expect per direction compares the list of
  eight results. W20 also has a shift-by-0 control.
- W23: single shifts onto and off the sign bit.
- W24-W27: compares with equal high words, and across word boundaries.
- W28-W34: narrowing, widening, to F64 (ties to even) and to Dec.

### Float32

- F1-F4: one rounding per step (F2, F3), division, `sqrt`.
- F5: subnormals, not flushed to zero.
- F6-F10: signed zero, infinity, NaN, NaN compares, `max` with NaN.
- F11-F20: conversions to and from integers and F64.
- F21: a record of F32, F64, F32 and U8 in and out of a function.
- F23: a fold over a `List(F32)`.
- F22 is D6 (in Recur); F24 is A6 and A10 (in Args).

### Args (placement)

- A1-A10: arguments that start at an odd register, go by pointer, or go
  on the stack (twelve U32s, nine F64s, mixed widths, two Strs).
- R1-R3: results in r0-r3, through a hidden result pointer, I128 results.
- A11-A14: a U64 index with a high word set, reaching list builtins.
- R4 is D7 (in Recur).

### DecEdge (Dec)

The design names the module but lists no cases; these were written here.

- DE1-DE2: runtime multiply (the general C call), truncation toward zero.
- DE3-DE5: multiply by a literal: the rewritten fast path, the exact
  bound where the fast path ends, one past it (the cold general
  multiply), and a negative literal factor.
- DE6-DE7: runtime divide (truncating) and `rem_by` of `Dec.lowest`.
- DE8: `plus_try` and `minus_try` one atto past the range.
- DE9: a compare with equal high words.
- DE10-DE11: `to_str` of `Dec.lowest` and of -1 atto; `to_i128`.

### Shallow (depth 500)

- S1-S8: the functions of D1, D2, D3, D6, D7, D8, M1 and T1 at depth
  500, copied so each package stands alone. They give the interpreter
  run something to compare.

### Recur, Mutual, Trees (deep)

- D1-D9: non-tail self recursion carrying I64, I128, a four-field record,
  Str, List, a tuple, ten mixed arguments, a closure, Dec.
- M1-M5: two-way and three-way cycles, Hofstadter's nested calls, even/odd
  counting, a record passed both ways.
- T1-T4: a left spine, a full tree, an expression tree with mutually
  recursive `eval` and `eval_pair`, a tree with Str and F32 payloads.

## How the expected values were derived

- Never from `roc` output. Each value is a closed form written in the
  comment above its expect, or a value from `derive.py`, or both.
- `derive.py` recomputes every non-trivial value with Python integers and
  `struct`, prints it with its case ID, and asserts every closed form the
  comments quote. Run it with `python3 -I derive.py`.
- Integer rules are taken from the Builtin.roc docs: `div_trunc_by` and
  `rem_by` truncate toward zero; `div_floor_by` and `mod_by` floor
  (Python `//` and `%`).
- Dec is an I128 count of 10^-18 units; `times` and `div_by` truncate the
  exact result toward zero. Dec results are compared as attos
  (`Dec.to_attos`).
- F32 results are compared as bits. A single `+ - * /` or `sqrt` on two
  F32 values, done in F64 and rounded once to F32, is correctly rounded,
  so Python's `struct` is an independent oracle for each step.
- DE4's bound is the rewrite's own formula
  (`src/lir/constant_operands.zig`, `decFactor`), recomputed in Python.
- M3 uses the same nested recursion as the Roc code, memoized, and checks
  the first ten terms against OEIS A005378 and A005379.

## Frame sizes and depths

Measured, not assumed. An app calling every deep procedure with a runtime
depth was built for arm32 by the dev backend
(`roc build --target=arm32musl --opt=dev`, the Boxy lowering `roc test`
also uses) and disassembled. Each procedure's prologue is:

```
mov ip, sp ; bic sp, ip, #15 ; sub sp, sp, #8 ; str ip, [sp]
push {fp, lr} ; mov fp, sp ; sub sp, sp, #N
```

So one frame costs `16 + N` bytes, and the next frame's realignment
rounds that up to 16 bytes: `16 + roundup16(N)`.

| procedure                 | N (bytes)   | per frame | depth  | stack    |
|---------------------------|-------------|-----------|--------|----------|
| D1 `sum_to`               | 64          | 80 B      | 10,000 | 781 KiB  |
| D2 `wide_sum`             | 128         | 144 B     | 2,000  | 281 KiB  |
| D3 `stats`                | 256         | 272 B     | 2,000  | 531 KiB  |
| D4 `digits`               | 160         | 176 B     | 2,000  | 344 KiB  |
| D5 `grow`                 | 128         | 144 B     | 2,000  | 281 KiB  |
| D6 `trip`                 | 192         | 208 B     | 2,000  | 406 KiB  |
| D7 `spill`                | 256         | 272 B     | 1,000  | 266 KiB  |
| D8 `apply_n`              | 176         | 192 B     | 3,000  | 562 KiB  |
| D9 `sum_thousandths`      | 192         | 208 B     | 2,000  | 406 KiB  |
| M1 `a`/`b`                | 64-72       | 80-96 B   | 10,000 | 938 KiB  |
| M2 `f`/`g`/`h`            | 72, 72, 64  | 96, 96, 80 B | 9,000 | 844 KiB |
| M3 `hof_f`/`hof_m`        | 64          | 80 B      | 42     | 3 KiB    |
| M4 `ev`/`od`              | 64-72       | 80-96 B   | 10,000 | 938 KiB  |
| M5 `ping`/`pong`          | 256, 272    | 272, 288 B | 5,000 | 1.37 MiB |
| T1 `total`                | 208-224     | 224-240 B | 2,000  | 469 KiB  |
| T2 `full`, `count`        | 256, 208-224 | 272 B    | 16     | 4 KiB    |
| T3 `eval` + `eval_pair`   | 288 + 208   | 528 B a level | 1,000 | 516 KiB |
| T4 `longest`, `weights`   | 256, 224    | 272, 240 B | 2,000 | 531 KiB  |

- The stack column is the worst case: the larger frame size of a pair
  times the depth. `derive.py` recomputes it and asserts each is under
  4 MiB. M3's depth is the deepest nesting of the unmemoized calls.
- `M1` and `M4` are the two two-way cycles; the binary does not name its
  procedures, so the pair sizes are given as a range.
- `T1` `total` and T2 `count` are the two 208/224-byte tree folds.
- Budget: at most 4 MiB per expect. The largest is M5 at 1.37 MiB, so the
  design's depths are kept unchanged: every expect stays under a third of
  the budget, and the assumed bounds (256 B, 1 KiB, 2 KiB a frame) were
  2-8x larger than the real frames.
- `roc` runs compiled code on a 64 MiB evaluation stack, lazily committed,
  so the deep package touches at most about 1.4 MiB of it per worker.
- x86_64 frames are larger (8-byte words), still far under 64 MiB.
- T4's depth is also bounded by exactness: the F32 sum `0.25 * n(n+1)/2`
  stays exact only while it is below 2^22, so n must stay at or below
  5792.

## Changes from the design

- Expect count: 154, not about 136. The design counts about one expect per
  case ID; here each listed value is its own expect, except the shift
  sweeps (W20-W22), which compare a list of eight results each.
- W20-W22: one list compare per shift direction instead of one expect per
  count. A failure names the expect, not the count; rerun the eight
  shifts separately to find which one.
- DecEdge: the design has no case list; DE1-DE11 are new.
- M5, T3, T4: the design names them without exact shapes; the shapes are
  defined in the code comments and in `derive.py`.
- Shallow: eight twins (D1, D2, D3, D6, D7, D8, M1, T1), not six.
- F6 and F18 build their inputs with `from_bits`, so no float literal
  parsing or folding stands between the test and the operation.
- A7: the first string is exactly 30 bytes.
- `I128.lowest % -1` is not pinned (owner's decision).

## Results

First run, 2026-12-16. All 154 expects pass on every run below; no
expected value needed a recheck.

| run                         | compiler                         | arm32-gaps | arm32-gaps-deep |
|-----------------------------|----------------------------------|------------|-----------------|
| desktop dev                 | x86_64, Debug, 3f9e850a5f        | 133/133    | 21/21           |
| desktop interpreter         | x86_64, Debug, 3f9e850a5f        | 133/133    | not run         |
| qemu `-cpu cortex-a9` dev   | arm32, ReleaseSafe, 6a73bdaa72   | 133/133    | 21/21           |
| qemu interpreter            | arm32, ReleaseSafe, 6a73bdaa72   | 133/133    | not run         |

- 6a73bdaa72 differs from 3f9e850a5f only in test files.
- A negative control (two expected values changed by hand) failed both
  expects on the desktop, so a wrong value does fail.
- `ROC_LIR_DUMP` on the desktop shows the literal rewrites in the run
  program: DE3's multiply by 1.5 has the fast path and the cold general
  multiply; W16's division by 10^18 is a multiply-high.
- Rerun 2026-12-17 at `fb7384cee9`: all 154 pass again, natively and under
  qemu, dev and interpreter.
- Not yet run on the Pis (2026-12-26), and not rerun at the head of the
  arm32 PR, `7b22a23dff` (upstream PR 14096, open for review).
