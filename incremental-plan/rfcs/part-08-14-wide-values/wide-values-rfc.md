# 64-bit and 128-bit values on 32-bit registers

- **Now (2026-12-22):**
  - Implemented. It ships in the single arm32 PR: rebased tip
    `831cf1bfae` (local branch `arm32-r7-fix`), for fork branch
    `arm32-ARMv7-A`. That is fork PR 79 and upstream draft PR 14096.
  - The PR is 150 commits on upstream `c77e6c6827`.
  - The PR is dev backend only. On arm32, `roc build` uses `dev` by
    default, and `--opt=size`, `--opt=speed` and `--fuzz` are refused.
    LLVM support for arm32 is the follow-up branch `arm32-llvm-follow-up`.
  - Fork PRs 19 to 22 and 24 to 26, and their restacks, are superseded by PR
    79. The branches, worktrees and hashes below are from the first stack.
  - Part numbers here are from before 2026-12-06. The old 16 is now 16, 17
    and 19 (arm32 as host), the old 17 is 18 (SIMD), and the old 18 is 20
    (docs). Text dated 2026-12-06 or later uses today's numbers.
- **Status:** Accepted
- **Scope:** Branch
- **Plan rows:** 8 to 13, 64-bit and 128-bit values on 32-bit registers
- **Branch:** several, by operation family (D7), on top of fork stack 18
- **Fork PRs:** 19, 20, 21, 22, 24, 25 and 26 (parts 8 to 14)
- **Parent:** none
- **Base:** `arm32/aapcs32` (part 7, `248413f978`)
- **Head:** see each part's RFC in this directory

## Abstract

This RFC covers parts 8 to 14. They make the shared driver compile for a
4-byte word, and fill the driver's unwritten arm32 arms except SIMD
(part 17) and the arms for an arm32 host (part 16). They give every 64-bit and 128-bit value a
representation on 32-bit registers, then let the arm32 targets reach the
dev backend. The recommended design keeps a 64-bit value in memory and
loads it into a register pair only inside one operation (D1), and keeps a
128-bit value as four words (D2). The 8-byte assert is relaxed first for
the arm32 ABI only, so each family has unit tests, and no target selects
arm32 until the last step (D3). x86_64 and aarch64 output must not change.

## Problem

After part 7 the encoder, code generator, frames and calling convention
exist, but the driver cannot be compiled for arm32:

- `LirCodeGen.zig:380` asserts an 8-byte word in every instantiation.
- 189 arm32 arms are `@compileError`s. About 25 are in functions whose
  names contain `simd` or `vector`. This is a name match, not a final
  list of part 17's arms.
- `wide64_width` (280 uses), `scalar_width` (147) and `scalar_bits` (43)
  are compile errors on a 4-byte word: 470 uses in 78 functions. The most
  are in `generateLowLevel` (68), `generateIntBinop` (41) and
  `moveToReturnRegisterWithLayout` (22).

### Breakages you can run

Commit `248413f978`, in a scratch copy. The branch was not changed. The
command was `zig build run-test-zig-module-backend -j14 --summary failures`.

1. Allow a word size of 4 in the assert at line 380 and add a test that
   uses `LirCodeGen(.arm32_aapcs_vfp)` and `condCode`. The build stops at
   `LirCodeGen.zig:17617`, `assert(field_entry_size == 24)`. A
   dynamic-record field entry is 20 bytes on a 4-byte word, and
   `emitDynFieldAddr` multiplies by 24.
2. Relax that assert too. The build and its tests pass. Zig compiles only
   the methods a test uses, so one family can be tested while the others
   are still compile errors.
3. Also use `compileAllProcSpecs`. The build stops with one reported
   error, "arm32: ... is not written yet". Zig did not list every
   unwritten arm on that path, so this is not a count of what is left.

## What this enables

- **Follows directly:** arm32 object files from real Roc programs. Part 15
  can link them with its platforms and run them in its CI lane, part 16 can
  run the same code in-process, and part 17 has a driver to add NEON to.
- **Possible later, not planned:** another 32-bit instruction set could
  reuse the split between one-word and wider values.

## Background

- **Width names:** `word_width` is a pointer, length, size or address.
  `wide64_width` is a value that is 64 bits on every target. `scalar_width`
  is a value of up to 8 bytes in one register, so its 8-byte values must
  go to the pair path and the rest use `word_width`.
- **Registers:** arm32 has 11 allocatable general registers. Each pair
  takes two. The reference's checked 64-bit multiply used all 11 until it
  was changed to read its operands from memory, which needs at most 8.
- **Reference design** (`e0fa273ebf`, `arm32/DESIGN.md`, "Wide64 lowering"
  and "Four-word i128 and Dec"). Sizes are whole commits under `src`,
  added and removed lines:
  - `a454292d45` scalar and memory helpers: +237, -145
  - `83663abc8f` builtin results and procs: +170, -79
  - `b08b6baaad` calls and returns: +80, -71
  - `8c6dc18e1a` entry wrappers and hosted calls: +78, -48
  - `915f1df86b` 64-bit operations: +792, -78
  - `bc15ab97c1` 128-bit operations and word division: +1,039, -160
  - `21de39cad8` turning arm32 on: +219, -88
- **Later reference fixes that belong with the code they fix:**
  `b5ae746945` (checked multiply operands stay in memory), `266043d211`
  (list windows as `u64` pairs), the string-capture copy with fewer
  registers, and `emitI128MulWrapWords`. The last one fixes a miscompile:
  the checked 128-bit multiply stores a saturated value on overflow, so a
  wrapping multiply must not use it.
- **What the reference lacks:** by function name, the driver has 19
  functions with `Dyn` in their names and the reference has one. Dynamic
  values need new arm32 work. The zero-size-list functions, which the
  width count also lists, must be checked for the same gap.
- **Earlier decisions:** Q-5 (order), part 7's D4 (shape tests) and D5
  (`addRegArgWide64`), E-20, E-21 and N-51 (below).

### Owed to this part

1. The user-facing check for a branch or call past ±32 MiB (E-21, N-51).
2. Moving the driver's `TAIL_CALL_DELTA_REG` read into the aarch64 arm and
   dropping x86_64's unused R10 (E-20).
3. Division as driver-side `__aeabi_*` calls (part 6).
4. `addRegArgWide64`'s arm32 answer (part 7's D5).
5. The AAPCS32 shape tests and the nested struct probe (part 7's D4).
6. Tests for every row of "Tests that must cover step 6's sites" in
   `rfcs/part-01-dispatch-isa/step-6-word-size.md` (removed; at commit `e98aa36c7a`).
- **Changed since (2026-12-21):** items 1, 2, 3 and 5 are done. Item 4
  stayed as D1 decided: `addRegArgWide64` does not compile for arm32. Item 6
  was not rechecked.

## Discussion

1. **Acceptable upstream:** each commit builds on its own and follows
   upstream's current style, with no reference leftovers and with every
   later reference fix. An instruction set is chosen by an exhaustive
   `switch (isa)`, never with `==`. A word-size choice asks the word size,
   not the instruction set.
2. **AGENTS.md:** no fallbacks or guesses. A compiler bug is an
   `invariant`. A limit that a valid program can reach is reported to the
   user. Reference counting still follows the explicit LIR statements.
3. **Output unchanged** for x86_64 and aarch64, shown by the relative
   oracle on every commit.
4. **Review size:** the six lowering and plumbing commits above add
   2,396 lines in all, before the new dynamic-value work and tests. One
   PR would be too large to review (D7).
5. **Plan order** (Q-5): 6, 7, 10, 8, 9, 11, 12. **There is a conflict:**
   the README lifts the assert only together with arm32 tests running in
   CI, but the CI lane is in part 15 and the eval corpus on arm32 is in
   part 16 (D4).

### Alternatives considered

- **Port the reference's driver diff whole.** Rejected because upstream
  has since changed these functions and added dynamic values, and the
  diff is too large to review (constraints 1 and 4).
- **Treat every 64-bit value as a 32-bit value when it looks small.**
  Rejected because a width follows the kind of value, not its number
  (constraint 2 and `design.md`).

## Decisions

### D1. Where a 64-bit value lives on arm32

- **Status:** Accepted (2026-11-29)
- **Context:** `ValueLocation.general_reg` is one register. It must not
  hold half of a 64-bit value.
- **Alternatives:**
  1. **In memory (the reference).** The value is a `.stack` location of
     size `.qword` or an immediate (an F64 can also be in a float
     register). An operation loads pairs, computes and stores its result.
     Implications: no new location kind, `general_reg` always holds at
     most one word, and pairs are short-lived. The generated code does
     more loads and stores.
  2. **A new `general_reg_pair` location.** Implications: fewer loads and
     stores, but every switch on `ValueLocation` changes, including
     spilling and calls, and long-lived pairs use up the 11 registers.
- **Recommendation:** Alternative 1. The dev backend favours simple code
  over fast output, and the register pool is small.
- **Consequences:** `addRegArgWide64` is never valid on arm32, because
  a 64-bit argument comes from memory or an immediate. Its arm32 compile
  error stays as a guard, with its message changed from "not written yet"
  to this rule. The call sites use `addMemArgWide64` or
  `addImmArgWide64`. This settles item 4 above.

### D2. How a 128-bit value is computed

- **Status:** Accepted (2026-11-29)
- **Context:** the 64-bit driver uses two registers for I128, U128 and
  Dec. The wrappers for multiply, divide and other operations take the
  value as `u64` halves.
- **Alternatives:**
  1. **Four words in a 16-byte slot (the reference).** Add, subtract,
     compare and bitwise operations work word by word. Other operations
     call the existing wrappers, passing each half with
     `addMemArgWide64`. A wrapping multiply uses its own word sequence.
     Implications: no runtime function changes; the word sequences are
     new code to review.
  2. **Call a builtin for every operation.** Implications: less generated
     code, but new runtime functions and a slower path for an add or
     compare.
- **Recommendation:** Alternative 1.
- **Consequences:** C call results and aggregates use part 7's 16-byte
  composite rule, which is separate from the wrappers' `u64` arguments.

### D3. How unfinished code is tested before arm32 is turned on

- **Status:** Accepted (2026-11-29)
- **Context:** the word-size assert blocks even a test of one finished
  method. The probe shows that a relaxed assert is enough for tests of
  individual methods, once the dynamic-field assert is handled.
- **Alternatives:**
  1. **Allow a 4-byte word for `.arm32_aapcs_vfp` in the first PR, and
     keep `isaOfOrNull` returning null for arm32 until the last.** Unit
     tests use the arm32 ABI directly. Implications: every family gets
     byte tests with its code, and the CLI still cannot select arm32. The
     README and `design.md` must separate "the driver type can be built"
     from "a target can select it".
  2. **Keep the assert until the last PR.** Implications: the current
     rule stays as written, but thousands of lines land without a test
     that compiles them for arm32.
- **Recommendation:** Alternative 1. The target switch becomes the guard
  that the assert is today.
- **Consequences:** the first PR replaces the 24-byte field assumption in
  `emitDynFieldAddr` or makes its arm32 arm a compile error. It must not
  just drop the assert. The bytes it emits on 64-bit targets stay as
  they are.
- **Changed since (2026-12-21):** both arm32 targets now select the arm32
  code generator (`src/backend/dev/isa.zig`).

### D4. What must run before a target selects arm32

- **Status:** Accepted (2026-11-29)
- **Context:** byte tests cannot show that a whole program is right. The
  README asks for eval cases in CI, but parts 15 and 16 come later. The
  `fx` platform has no arm32 entry until part 15, so part 7's D4 shape
  tests cannot run through it in parts 8 to 14 either. `qemu-arm-static` is
  installed on the build machine.
- **Alternatives:**
  1. **A linked-object test in part 14:** build LIR procedures into an
     arm32 object, link it with a small C host through the pinned
     `zig cc`, and run it under qemu. It covers every kind of site in the
     step 6 table, and C calls for each AAPCS32 shape. The full `fx` and
     eval runs follow in parts 15 and 16. Implications: a new test
     harness that needs qemu to run, so in part 14 it is a required local
     check. Part 15 adds it to CI.
  2. **Move part 15's platform entries, runtime files and qemu lane into
     part 14.** Implications: real Roc programs and CI sooner, but part
     14 grows and takes on part 15's runtime-file decision. The eval
     corpus still needs part 16.
  3. **Select arm32 after byte tests only.** Implications: the smallest
     change, but a wrong sequence could reach users unseen, and it breaks
     the README's rule.
- **Recommendation:** Alternative 1. It proves generated code early
  without changing the part order.
- **Consequences:** the README's "in CI" condition becomes "the local
  qemu test in part 14, CI in part 15, the eval corpus in part 16". Part 7's
  D4 changes: the C shape tests run through this harness, and the `fx`
  program moves to part 15. This is weaker than the current rule until
  part 15 lands; the owner approved that on 2026-11-29. No run on the
  Pis is part of this decision.

### D5. What SIMD does between parts 14 and 17

- **Status:** Accepted (2026-11-29)
- **Context:** `generateLowLevel` chooses the operation at run time, so
  compiling it also compiles its SIMD calls. SIMD compile errors would
  stop every arm32 build, not just programs that use SIMD. The README
  expects SIMD cases to be known failures until part 17.
- **Alternatives:**
  1. **Report an error when a program uses SIMD on arm32.** The build
     returns a specific unsupported-operation error, which the CLI shows
     to the user. Implications: other programs build, and part 15's
     known failures are real results. It needs a small error path
     through the driver and the object compiler, which part 17 removes.
  2. **Land part 17's SIMD before turning arm32 on.** Implications: no
     temporary error path, but it changes Q-5 and delays the first
     programs.
  3. **Use `unreachable` for the SIMD arms.** Rejected here because a
     valid program can reach them, so it is not a compiler invariant.
- **Recommendation:** Alternative 1.
- **Consequences:** the error path must cover every way a vector can
  enter the driver, including constants, copies, calls and returned
  results (N-126), not only the `generateSimd*` functions. The PR that
  turns arm32 on lists them.
- **Changed since (2026-12-21):** arm32 compiles SIMD since part 18. The
  refusal and its error are gone.

### D6. How the driver chooses the pair or word path

- **Status:** Accepted (2026-11-29)
- **Context:** some functions know the value's size only at run time, but
  a 64-bit build must not compile the arm32 path. Part 7 already uses
  `if (widths.word_bits == 64)` in `CallBuilder`.
- **Alternatives:**
  1. **Choose the word size at compile time and then check the value's
     layout.** On a 4-byte word, an 8-byte value goes to a `...Wide64`
     function and a 128-bit value to a `...Words` function. Single-word
     values use `word_width`. Actual instructions stay behind
     `switch (isa)` or in `CodeGen`. Implications: the
     choice follows the value's layout, and 64-bit builds do not compile
     the new paths.
  2. **Route with `isa == .arm32`, as parts of the reference do.**
     Implications: less change from the reference, but it breaks
     `design.md`'s exhaustive-switch rule.
- **Recommendation:** Alternative 1.
- **Consequences:** every `scalar_width` use must be shown to hold at most
  a word on arm32, or be routed first. `wide64_width` and `scalar_width`
  stay compile errors on a 4-byte word, so Zig finds missed uses in the
  code it analyzes.

### D7. How to split the wide-values work (parts 8 to 14)

- **Status:** Accepted (2026-11-29)
- **Context:** the work is too large for one review, but the families
  depend on shared helpers.
- **Alternatives:**
  1. **Five stacked PRs, by dependency:**
     - **Part 8, scalar and control-flow plumbing:** the assert change (D3),
       register and memory helpers, calls, returns, procedures, code
       references, entry wrappers, and E-20.
     - **Part 9, 64-bit values:** integer and float-bit operations,
       conversions, 64-bit call arguments, and division calls for 32-bit
       and 64-bit integers.
     - **Parts 11 and 12, 128-bit values:** I128, U128 and Dec, and the
       functions that first compile after them.
     - **Part 13, collections and dynamic values:** remaining list, string,
       zero-size-list, reference-counting and dynamic-value paths, with
       the 20-byte field entries.
     - **Part 14, turn arm32 on:** the SIMD error (D5), the 32 MiB error, the
       linked tests (D4), the target switch, and every exhaustive switch
       or CLI path that the new target reaches.

     Implications: each PR has one subject and byte tests. Some shared
     functions, such as `generateLowLevel`, cannot be compiled whole
     until part 14, so tests before then call their helpers.
  2. **Two PRs: all lowering, then the target switch.** Implications:
     fewer branches and oracle runs, but the first PR would be at least
     as large as the reference's 2,396 added lines for this work, plus
     dynamic values and tests.
  3. **One PR per function group.** Implications: the smallest reviews,
     but many dependent branches and many full end-of-part runs.
- **Recommendation:** Alternative 1.
- **Changed by part 8's D3 (2026-11-29):** 15 functions cannot be compiled for
  arm32 in part 8. Their plumbing sites, including call results, returns,
  procedures, tail calls and entry wrappers, go to the PR where each
  function first compiles (part 12, part 13 or part 14). `part-08-plumbing-rfc.md` lists
  them.
- **Changed by N-100 (2026-11-29):** the 64-bit work is two parts, 9 and
  10, because of its size. Part 10 has unary operations, bit counts,
  conversions and floats.
- **Changed by part 9's D1 and N-94 (2026-11-29):** part 9 takes
  `storeWideScalarToStackOffset` from part 11. Part 11 takes
  `generateIntTryConversion`, `emitCheckedSignedLowestValue`,
  `generateNumAbs` and `generateAbsDiff` from part 9, and part 12 takes
  the hashing functions. `part-09-10-wide64-rfc.md` has the reasons and the unmarked entries that
  move. Part 15 must check that real arm32 links provide the `__aeabi_*`
  functions part 9 calls (part 9's D4, N-95).
- **Changed by part 11's D5 (2026-11-30):** the 128-bit work is two
  parts. Part 11 has 128-bit values and Dec. Part 12 has hashing, call
  results and entry points. Older counts for part 11 cover both.
- **Consequences:** each PR gets its own step RFC with a site list and a
  measured size before code starts. Part 8's step RFC assigns all 189 arms
  and 470 width uses to a PR, part 16 or part 17. These are only marked
  sites. `unmarked-sites.tsv` lists the other problems found so far, and
  each later step RFC checks its own functions for more. If one PR is too large,
  its step RFC can propose a split without renumbering the others.

## Risks

### R1. A half of a 64-bit value is lost, swapped or overwritten

- **Likelihood:** High
- **Impact:** High (wrong results)
- **How we'd notice:** byte tests and the linked tests, with different
  high and low words and with values that cross 2^32.
- **Mitigation:** D1's one-word rule, and pair helpers used by every
  operation.
- **If it happens:** fix the shared helper and add the failing value.

### R2. An operation runs out of registers

- **Likelihood:** Medium
- **Impact:** High (a valid program does not compile)
- **How we'd notice:** linked tests that use many live values. A byte
  test of one operation alone would not catch it.
- **Mitigation:** keep operands in memory, as `b5ae746945` does, and
  state each sequence's most live registers in its step RFC.
- **If it happens:** change that sequence. Do not add a fallback.

### R3. A function is never compiled for arm32 before part 14

- **Likelihood:** High
- **Impact:** Medium (late work)
- **How we'd notice:** part 14's full driver build. Zig does not check methods
  that no test uses.
- **Mitigation:** each step RFC lists its functions, and its tests must
  use each one that can be compiled by then.
- **If it happens:** fix it in the PR that owns the function.

### R4. Dynamic values have almost no reference code

- **Likelihood:** High
- **Impact:** Medium (part 13's size is unknown)
- **How we'd notice:** part 13's site list.
- **Mitigation:** measure part 13 early, in part 8's step RFC, and test layouts
  against the runtime's own target-width functions.
- **If it happens:** split part 13 before code starts.

### R5. 64-bit output changes

- **Likelihood:** Low
- **Impact:** High
- **How we'd notice:** the relative oracle on every commit.
- **Mitigation:** D6 keeps the new paths out of 64-bit builds.
- **If it happens:** stop the stack and fix the commit that caused it.

## Testing

- **Each commit:** the README's check list, with new files added by
  `git add -N` first, `zig fmt --check ci build.zig src`, the `source`
  shard and the relative oracle.
- **Parts 8 to 13:** byte tests that use `LirCodeGen(.arm32_aapcs_vfp)`
  directly. The test list names each function that the tests compile.
- **Part 9 and part 11 edge cases:** zero, all ones, carries and borrows between
  words, signed minimum and maximum, shifts by 0, 31, 32, 33 and 63,
  overflow in each mode, division by zero, signed minimum divided by -1,
  and NaN bits. 128-bit values also test each word boundary and a
  wrapping multiply that overflows.
- **Part 14:** the linked tests under qemu cover every row of the step 6
  table and compare C calls with `zig cc`-compiled C. They check that the
  SIMD and branch-range errors are reported, and the full arm32 driver
  build shows that no needed compile error is left.
- **Each PR head:** the `linux-core` shard. Part 7's run took 74 minutes
  and peaked at 18.99 GiB, under its 20 GiB limit.
- **Pis:** no runs without the owner's explicit OK.

## Recommendation

D1 1, D2 1, D3 1, D4 1, D5 1, D6 1, D7 1.

All accepted on 2026-11-29. The next document is part 8's step RFC, which
assigns every arm and width use before any code is written. The README
and part 7's D4 have D4's new test order; `design.md` changes in part 8 for
D3.
