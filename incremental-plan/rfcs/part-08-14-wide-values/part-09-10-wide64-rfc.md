# Parts 9 and 10: word and 64-bit values

- **Now (2026-12-22):**
  - Implemented. It ships in the single arm32 PR: rebased tip
    `831cf1bfae` (local branch `arm32-r7-fix`), for fork branch
    `arm32-ARMv7-A`. That is fork PR 79 and upstream draft PR 14096.
  - The PR is 150 commits on upstream `c77e6c6827`.
  - The PR is dev backend only. On arm32, `roc build` uses `dev` by
    default, and `--opt=size`, `--opt=speed` and `--fuzz` are refused.
    LLVM support for arm32 is the follow-up branch `arm32-llvm-follow-up`.
  - Fork PRs 20 and 21, and their restacks 42, 43, 63 and 64, are superseded
    by PR 79. The branches, worktrees and hashes below are from the first
    stack.
  - Part numbers here are from before 2026-12-06. The old 16 is now 16, 17
    and 19 (arm32 as host), the old 17 is 18 (SIMD), and the old 18 is 20
    (docs). Text dated 2026-12-06 or later uses today's numbers.
- **Status:** Accepted (2026-11-29, all decisions, with N-94 to N-118)
- **Scope:** Step
- **Plan rows:** 9 and 10, 64-bit and 128-bit values on 32-bit registers
- **Branches:** `arm32/wide64` for part 9 and `arm32/unary-and-float-ops`
  for part 10
- **Fork PRs:** PR 20 for part 9, on top of part 8's PR 19, and PR 21 for
  part 10, on top of PR 20.
- **Parent:** `wide-values-rfc.md`
- **Base:** part 8's head, `2f1487d964`

## Abstract

Part 9 writes arm32's integer and float operations for values of up to 64
bits. U64, I64 and F64 stay in memory (branch D1), and each integer
operation loads a short-lived register pair. Values of 32 bits or fewer
use one register. Division and some conversions call `__aeabi_*`
functions. No target selects arm32. x86_64 and aarch64 output must not
change.

Line numbers are for `248413f978`, as in `sites.tsv`.

## Problem

The shared integer code was written for 64-bit registers. Replacing
`scalar_width` with `word_width` would compile on arm32, but some of the
result would be wrong:

1. **U32 and I32 overflow.** `emitNarrowIntRangeFlag` and
   `emitNarrowIntRangeCheck` compare a 64-bit result with the type's
   range. A 32-bit register has already lost the high bits, so a U32 or
   I32 add, subtract or multiply that overflows could pass the check.
2. **Shifts by 0.** `scalar_bits - 32` is 32 on a 64-bit word and 0 on
   arm32. The arm32 encoder cannot encode a right shift by 0.
   `emitShiftImm` already handles this (N-78), but code that uses the
   count in other ways must be checked.
3. **One-register 64-bit values.** `generateIntBinop` and other functions
   put both operands in one register each. A U64 or I64 needs two.
4. **Bit counts.** The 64-bit count helpers give 64 for a zero value.
   The word versions give 32, so the width adjustments change, and a U32
   cannot use the trailing-zero sentinel bit (bit 32).
5. **Conversions.** Widening to 64 bits returns one register. On arm32 it
   must write both words, with the sign or zero in the high one.
6. **64-bit results.** `scalarRetReg` keeps one word. Any call that
   returns 64 bits must save both r0 and r1.
7. **Division.** arm32's CPU floor has no divide instruction, and
   `arm32.CodeGen` has no divide methods.

### Breakages you can run

None of these has been run, because the driver's arm32 code for them does
not exist yet. Problem 1 comes from reading the code, and the reference's
code supports it: it uses the flags for 32-bit values. Each commit adds
byte tests for the problems it fixes. Part 14's linked tests run the code.

## What this enables

- **Follows directly:** part 11 builds its 128-bit operations from the same
  add, subtract and compare instructions, and uses the same calls for
  division. Part 13 uses the 64-bit loads, stores and call results.
- **Possible later, not planned:** nothing else.

## Background

### Sites today

- **Marked:** 23 arms and 153 uses in 27 functions.
- **Unmarked:** 27 entries in 10 functions. 14 were confirmed compile
  errors from `addRegArgWide64`, and 13 needed checking. The review
  confirmed two of those and removed one (N-96).
- **After D1 and N-94:** 21 arms and 150 uses in 23 functions, and 4
  unmarked entries. The reading then found 2 more, so there are 6. The
  rest of this section describes the sites before that change.
- **Largest:** `generateIntBinop` has 44 marked sites and
  `generateLowLevel`'s part 9 sections have 38.

### What part 9 can compile

This is a name-based estimate, from the same kind of call graph as part 8's.
A real build must confirm it.

- **Six functions with marked sites need part 11 code:** `generateLowLevel`,
  which part 14 compiles whole, and the five below.
  - `generateIntBinop` (3 arms, 41 uses) reaches
    `storeWideScalarToStackOffset` when it binds an overflow result.
  - `generateIntTryConversion` (7 uses),
    `emitCheckedSignedLowestValue` (4 uses) and `generateNumAbs`
    (2 arms, 3 uses) call `getI128Parts`.
  - `generateAbsDiff` (1 arm, 7 uses) calls `generateAbsDiff128`.
- **Three functions with only unmarked problems also need part 11 code:**
  `generateHasherLowLevel`, `callIntToStr` and
  `generateFloatDecTryUnsafeConversion`. Each calls `getI128Parts`.

### The reference

`e0fa273ebf` has working versions of most of this. `915f1df86b` (64-bit
operations) adds 792 lines, and `bc15ab97c1` (128-bit operations and word
division) adds 1,039, mostly for part 11. Both came before upstream's later
changes. Three things cannot be copied as they are:

- It chooses code with `isa == .arm32`, which `design.md` forbids.
- Its notes on `__aeabi_*` are for Zig 0.16.0.
- Upstream has since changed these functions (see the branch RFC).

The checked 64-bit multiply must use the later version, which keeps its
operands in memory and uses at most 8 of the 11 registers (`b5ae746945`).

### Runtime functions

Zig 0.17.1's compiler-rt source defines all eight functions below, and
the source for each one's export was found. The export condition includes
the ABIs of both arm32 targets, `gnueabihf` and `musleabihf` (N-96).

**Part 9's check passed on 2026-11-29.** For both targets, Zig 0.17.1's
compiler-rt defines all eight functions. A test object that calls all
eight links directly against it, and without it the link reports all
eight as undefined. The functions are weak, hidden symbols. They work
when linked in from an object, but a shared library cannot provide them
to a program, so each final link needs its own copy. This does not show
that a real Roc program links (D4).

- **`__aeabi_idivmod` and `__aeabi_uidivmod`:** quotient in r0,
  remainder in r1.
- **`__aeabi_ldivmod` and `__aeabi_uldivmod`:** the dividend is in r0:r1
  and the divisor in r2:r3. The quotient returns in r0:r1 and the
  remainder in r2:r3. The source of both was read.
- **`__aeabi_l2d`, `ul2d`, `l2f` and `ul2f`:** convert 64-bit integers
  to floats. The source declares them `arm_aapcs`, so floats return in
  core registers, even on a hard-float target.

**Where they come from:** `build.zig` builds a compiler-rt object for the
default platform on some targets, but its cross-target lists have no
arm32 entry. arm32's platforms and runtime files come in part 15. No real
arm32 link has been checked (N-95, D4).

**Float to integer:** wrapping conversions (`callFloatToIntWrap`) call
Roc builtins that write the result to memory. So do the float paths that
were read in `generateFloatDecTryUnsafeConversion`. None of these calls
`__aeabi_*` directly (N-96).

### What has been read

Every function with marked part 9 sites was read before any code was
written, along with `generateLowLevel`'s part 9 sections, the number
functions that stay in part 9 and all 13 uses of `scalarRetReg`. A search
for number functions by name also found ones with no listed problem. The
ones that belong to part 9 were read. The search can miss a function whose
name does not match, so each commit still checks the functions it
changes and calls. The results:

- **Two more overflow problems:** `emitIntAddSubOverflowFlag` and
  `emitCheckedIntAddSubOverflow` have no marked sites, but they send U32
  and I32 to the range check. D2 covers the fix, and both are in
  `unmarked-sites.tsv`.
- **`scalarRetReg`:** every use that returns 64 bits or still needs
  checking has an entry. `boolRetReg` and `box_prepare_update` stay one
  word.
- **Floats:** the rounding, trigonometry and power operations call Roc's
  builtins. No number conversion that was read needs an `__aeabi_*`
  function beyond the eight above.
- **Number parsing:** `generateNumFromStrPrefix` gets its result's
  location from the layout, so it has no size problem.
  `generateNumFromStr`'s entry still needs checking in its commit.
- **Unchecked division:** see D4.

New problems go in `unmarked-sites.tsv`. If one changes a decision
below, work on it stops until the owner has decided.

### Size

**1,900 to 3,100 lines with tests, with low confidence.** This replaces
the first estimate of 900 to 1,400.

- **Code: 750 to 950 lines.** The reference's matching helper functions
  have 581 lines. The rest is a guess for changes to shared functions.
- **Tests: 1,100 to 2,200 lines.** Part 8's commits 3 to 6 added 558 lines
  of code and 1,313 of tests, or about 2.4 lines of tests per line of
  code. The estimate uses about 1.5 to 2.4.

This is over 1,400 lines, so the work is two parts, 9 and 10 (N-100, option 1,
2026-11-29):

- **Part 9 (8 arms, 86 uses, 13 functions, 4 unmarked entries):** commits 2
  to 4 below. The name-based estimate says everything here except
  `generateLowLevel` can compile without part 10.
- **Part 10 (12 arms, 55 uses, 11 functions, 2 unmarked entries):** commits
  5 and 6 below.

The counts include N-101 (option 1, 2026-11-30).
`normalizeIntegerWidthInReg`'s 6 uses moved from part 10 to part 9, because
commit 2 uses it. They also include N-108 (option 1, 2026-11-30). The
three uses in `num_from_le_bytes_unchecked` moved from part 9 to part 13.
N-114 (option 1, 2026-11-30) moved 128-bit negation and bitwise not, 1
arm and 6 uses, from part 10 to part 11.
`generateLowLevel` has sites in both. "Part 9" elsewhere in this RFC
can mean both parts.

Part 9 adds 1,781 lines and removes 167, including tests. Commit 4 stays in
part 9 (N-109, option 1, 2026-11-30), because part 8 added 1,941. Each PR
runs `linux-core` at its head.

## Discussion

1. **Output unchanged** for x86_64 and aarch64 (the relative oracle).
2. **Acceptable upstream:** each commit builds on its own. Instruction
   sets are chosen with an exhaustive `switch (isa)`. The word size is
   checked before the layout (branch D6).
3. **No fallbacks:** a layout that cannot reach an operation is an
   `invariant`.
4. **Registers:** 11 are allocatable and nothing spills, so each 64-bit
   operation must state and test the most it uses.
5. **Test each piece where it is written** (branch R3).

### Alternatives considered

- **Give U32 and I32 a 64-bit register pair so the range checks still
  work.** Rejected because they fit in one register, and the flags
  already report the overflow (D2).
- **Use the reference's code as it is.** Rejected because of the three
  problems above (constraint 2).

## Decisions

These are numbered within this step: "part 9's D1" is not the branch RFC's D1.

### D1. Where the five blocked functions go

- **Status:** Accepted (2026-11-29, alternative 1, with N-94)
- **Context:** part 8's D3 says to move these functions' sites to the PR
  where they first compile, or split out helpers that can be tested.
  `generateIntBinop` has most of part 9's integer operations, and one
  function blocks it. The other four call 128-bit code directly.
- **Alternatives:**
  1. **Move `storeWideScalarToStackOffset` to part 9, and the other four
     functions' sites to part 11.** Part 9 still writes and tests the 64-bit
     absolute value, absolute difference and lowest-value helpers those
     four will call. Implications: the estimate says `generateIntBinop`
     can compile whole in part 9, with its 44 sites. Part 9 gains 1 arm and 19
     uses and loses 3 arms and 21 uses, for 21 arms and 151 uses in 24
     functions. Part 11 has 23 arms and 154 uses in 29 functions. N-94
     changes these counts (see the consequences). Part 9 also writes one
     128-bit store (branch D2), and part 11 connects the four functions to
     their helpers.
  2. **Move all five functions' sites to part 11.** Implications: no
     128-bit code in part 9, but 6 arms and 62 uses move. Most of part 9's
     integer work would either go with them or be tested only through
     new helpers.
  3. **Split all five into helpers that compile in part 9.** Implications:
     more of the shared code is tested sooner, but this rearranges
     64-bit code only so that part 9 can compile it. Part 11 still has to
     compile the remaining parts.
- **Recommendation:** Alternative 1. It moves one function to part 9 and
  keeps `generateIntBinop`'s code and tests together.
- **Consequences:**
  - **The hashing functions all move to part 12 (N-94, option 1).** It
    was part of part 11 until part 11's D5, so the part 11 counts here
    cover both.
    `generateHasherLowLevel` already compiles on 64-bit targets, so it
    must change together with `callHasherWriteU64` and
    `callHasherWriteBits`. `hasherStateReg` returns one register, which
    cannot hold a 64-bit hash state on arm32. Its one use and the other
    two functions' 6 unmarked entries move too. **Part 9 has 21 arms and 150
    uses in 23 functions. Part 11 has 23 arms and 155 uses in 30.**
  - `assign_sites.py`, `sites.tsv`, `unmarked-sites.tsv`, the branch
    RFC's D7 and part 8's site counts change together.
  - `generateHasherLowLevel`, `callIntToStr` and
    `generateFloatDecTryUnsafeConversion` first compile in part 11, so their
    10 unmarked entries move there. So do `generateIntTryConversion`'s 5
    and `callHasherWriteU128`'s 1, because the first moves to part 11 and
    the second handles 128-bit values. Together with the 6 above, 22
    entries move. One more was not a problem and is removed (N-96), so
    **part 9 keeps 4 of the 27.**
  - If a real build shows another blocker, the owner decides again.

### D2. How U32 and I32 overflow is found

- **Status:** Accepted (2026-11-29, alternative 1, with N-97)
- **Context:** on arm32, a 32-bit type is as wide as a register. U8, I8,
  U16 and I16 are still narrower, so their range checks work if the
  operands are extended first. The product of two 16-bit values still
  needs care: 65535 * 65535 fits in an unsigned word but not a signed
  one, so U16 must use an unsigned compare.
- **Alternatives:**
  1. **Use the CPU flags for a value as wide as the word, and the range
     check for a narrower one.** Add and subtract use `adds` and `subs`
     and their conditions. Multiply uses `umull` or `smull` and checks
     the high word. Implications: this matches how U64 and I64 work on
     64-bit targets, and the reference also uses flags for 32-bit
     values. It needs two sets of tests, for narrower and word-wide
     types.
  2. **Compute in a 64-bit pair and compare with the range.**
     Implications: closer to today's check, but every 32-bit add,
     subtract and multiply needs more registers and instructions.
  3. **Call a builtin.** Implications: less new code to generate, but a
     call for basic arithmetic, and new runtime functions.
- **Recommendation:** Alternative 1.
- **Consequences:**
  - The choice between flags and a range check depends on the word size
    and the layout (branch D6), so 64-bit builds keep today's path.
  - **The condition must be read before any instruction that changes
    the flags.** Tests cover each operation in each overflow mode.
  - **Multiply rules (N-97):** a U32 product fits when its high word is
    0. An I32 product fits when its high word equals the low word's sign
    (`low asr 31`). Checking for 0 would report overflow for -1 * 1 and
    miss it for 65536 * 32768.
  - Tests include the U32 and I32 limits, U16 65535 * 65535, the I16
    minimum times itself, and I32 -1 * 1 and 65536 * 32768. Byte tests
    check the generated code, and part 14's linked tests check the results.

### D3. How 64-bit shifts and multiplies work

- **Status:** Accepted (2026-11-29, alternative 1)
- **Context:** shift counts are taken modulo 64. A32 register shifts use
  the count's bottom byte. `lsl` or `lsr` by 32 to 255 gives 0, and `asr`
  gives the sign. Part 8's `emitShiftReg` masks its count to 0-31 for
  one-word values, so it must not be used for a pair's word shifts.
- **Alternatives:**
  1. **Generate the code inline, as the reference does.** Mask the count
     to 63. Combine the words using counts `n - 32` and `32 - n`, with a
     special case for arithmetic right shifts of 32 or more. A wrapping
     multiply uses `umull` and two `mla`s. A checked one computes all
     128 bits, and reads its operands from memory. Implications: no
     calls and no link dependency, but these are the hardest new
     sequences to review. A checked multiply uses up to 8 of the 11
     registers.
  2. **Call `__aeabi_llsl`, `__aeabi_llsr`, `__aeabi_lasr` and
     `__aeabi_lmul`, and a builtin for checked multiplies.**
     Implications: less generated code, but more link dependencies.
     `__aeabi_lmul` does not report overflow, so checked multiplies need
     a new builtin. What the shift functions do for counts of 64 or more
     has not been checked, so the count still needs masking.
- **Recommendation:** Alternative 1.
- **Consequences:**
  - Byte tests cover shift counts held in a register. They show that the
    generated code masks the count, not that each count gives the right
    result.
  - **Part 14's linked tests run each kind of shift with counts 0, 31, 32,
    33, 63 and 64.** They also run checked multiplies just inside and
    just past the limits.
  - A test checks how many registers the checked multiply uses. Callers
    must not hold other temporaries that would use up the rest.

### D4. How division and 64-bit integer-to-float conversion work

- **Status:** Accepted (2026-11-29, alternative 1, if part 9's check
  passes, with N-95 and N-98)
- **Context:** part 6 decided that division calls `__aeabi_*` functions
  from the driver, because a call overwrites r0-r3. VFP has no
  instruction that converts a 64-bit integer to a float. It can convert
  a 32-bit one.
- **Alternatives:**
  1. **Call the eight `__aeabi_*` functions above for word and 64-bit
     division, and for 64-bit integer-to-float conversion.** Convert
     32-bit and narrower integers with VFP. Implications: no new Roc
     builtins for this work, and it follows part 6. Object code refers
     to the functions by symbol. The results use special registers, so
     the driver must save them before any other call or move.
  2. **Add Roc builtins for both.** Implications: they use the normal
     call rules and come with Roc's builtins. But it adds runtime
     functions, the builtins themselves may still call `__aeabi_*`, and
     part 6's plan changes.
  3. **Call `__aeabi_*` for division only, and convert inline.**
     Implications: fewer runtime functions, but converting the two
     halves and adding them rounds F32 results more than once, which
     gives wrong results for some inputs.
- **Recommendation:** Alternative 1, **only if part 9's check below passes
  before any division code is written.**
- **Consequences:**
  - **Part 9's check, first (N-95, option 1):** build Zig 0.17.1's
    compiler-rt for both arm32 targets. Check that each build defines all
    eight functions, and link a small test object directly against it.
    This does not show that a real Roc program links. If it fails, the
    owner decides again.
  - **Part 15's check:** show that the default platform, and platforms
    with their own host, provide all eight functions in real arm32
    links. Part 14's `zig cc` test does not count, because Zig can add
    compiler-rt itself. If a platform does not provide them, the owner
    decides again. Part 14 turns arm32 on before this check.
  - Object and shim code use relocations. Running the code in the
    compiler's own process is part 16's work. **Part 9 must not add an
    arm32 path there that uses an address from the wrong machine.** Its
    step design must say what that path does and how it compiles.
  - One helper makes the calls. **It does not save live general
    registers, and neither does `callBuiltin` (N-98).** The call can
    overwrite r0-r3, which are also temporaries. An operand needed after
    the call goes in a stack slot first, and is loaded again afterwards.
    Signed word modulo does this with the divisor. No other live
    temporary may be in r0-r3. A test starts with the divisor in one of
    them.
  - Checked division tests for zero, and for the signed minimum divided
    by -1, before the call. The signed minimum modulo -1 is 0.
  - **Unchecked division needs no checks.** `lowerOp` makes integer
    division in the source checked. `range_prove.zig` removes the check
    only after it proves the divisor is at least 1.
    `loop_append_promote.zig` adds an unsigned division by a constant
    greater than 1. No other place that adds one was found. So the
    divisor is never 0 or -1.
  - Signed modulo takes the divisor's sign, as it does today.
  - An F32 result arrives in r0 and an F64 in r0:r1. The driver moves it
    to a VFP register. Byte tests check this, and the linked tests check
    that F32 is rounded once.
  - The float-to-integer paths read so far need no more `__aeabi_*`
    functions (N-96). If the rest do, the owner decides again.
- **Changed since (2026-12-21):**
  - Code run inside the compiler finds the `__aeabi_*` functions through
    `arm_eabi_routines` in `src/builtins/native_runtime_libcalls.zig`.
  - The machine-code shim uses its own compiler-rt
    (`src/machine_code_shim/compiler_rt.zig`).

### D5. How 64-bit results and arguments stay in memory

- **Status:** Accepted (2026-11-29, alternative 1, with N-94 and N-96)
- **Context:** `addRegArgWide64` is never valid on arm32 (branch D1).
  Some callers pass it a narrow value that must first become 64 bits.
  `scalarRetReg` keeps one word, so it cannot return a U64.
- **Alternatives:**
  1. **Use one helper to put a 64-bit argument in memory, and one to
     save a 64-bit result from r0:r1.** The first extends a narrow value
     to both words using its layout, then uses `addMemArgWide64`. An
     immediate uses `addImmArgWide64`. A caller says its result is 64
     bits, using the builtin's signature. Implications: the layout and
     signature decide the width, not the value's size, and every
     affected call must be found.
  2. **Handle each call separately.** Implications: smaller changes at
     first, but the sign and high-word rules are repeated, so one
     mistake is easier to miss.
- **Recommendation:** Alternative 1.
- **Consequences:**
  - Each part 9 use of `addRegArgWide64` and `scalarRetReg` is recorded
    with its value's width. `list_owned_unique` and `list_slack_unique`
    return a U64, so both words must be saved. `box_prepare_update`
    returns a pointer and stays one word, like a call that returns a Bool
    (N-96).
  - Hash states and U64 hash results are always two words, even when the
    hashed value is narrower. Part 12 uses this step's helpers for them
    (N-94).
  - If checking shows that a call belongs to another PR, its entry moves
    and the change is recorded.
  - Part 12's `saveCallReturnValue` uses the same result helper.

### D6. How bit counts and F64 bits work

- **Status:** Accepted (2026-11-29, alternative 1)
- **Context:** the shared code counts 64 bits and then adjusts for
  narrower types. The F64 NaN code does 64-bit masking and comparing in
  one register.
- **Alternatives:**
  1. **Write one-word and pair versions for arm32.** Leading and trailing
     counts use `clz` and `rbit`. A pair uses the second word only if
     the first is 0. A population count is done for each word, and the
     two are added. F64 NaN checks use both words. Implications: the
     code matches the value's size and needs no call. It needs two
     versions of each count.
  2. **Zero-extend every value to a pair and always count 64 bits.**
     Implications: today's adjustments still apply, but narrower values
     use an extra register and more instructions.
- **Recommendation:** Alternative 1.
- **Consequences:**
  - Zero gives the type's width for leading and trailing counts. U32 and
    I32 need no trailing-zero sentinel, because `clz` gives 32 for 0.
    Narrower types still need theirs.
  - Tests include 0, all ones and a single bit in each word.
  - F64 bits are normalized with both words. A NaN becomes the same bits
    as on 64-bit targets, and infinity and -0.0 are unchanged.

## Risks

### R1. A 32-bit overflow is missed

- **Likelihood:** Medium
- **Impact:** High
- **How we'd notice:** D2's byte tests, and part 14's linked tests with
  values at the limits.
- **Mitigation:** choose flags or a range check in one helper, and read
  the flags before anything can change them.
- **If it happens:** fix the helper and add the value that failed to
  both kinds of test.

### R2. The `__aeabi_*` functions are missing when linking

- **Likelihood:** Unknown until part 15's check
- **Impact:** High
- **How we'd notice:** part 9's check shows whether Zig's compiler-rt has
  the functions. Only part 15's check shows whether real links have them,
  and that comes after part 14 turns arm32 on.
- **Mitigation:** part 15 must check the default platform and platforms
  with their own host (D4).
- **If it happens:** ask the owner to choose again. Do not add a
  fallback.
- **Answered (2026-12-21):** it did not happen. The `int` and `fx` programs
  link for arm32, and the arm32 Boxy runtime object carries its own
  compiler-rt.

### R3. A 64-bit operation runs out of registers

- **Likelihood:** Medium
- **Impact:** Medium
- **How we'd notice:** register-count tests, including with other live
  values.
- **Mitigation:** keep operands in memory and free pairs early (D3).
- **If it happens:** reload more operands from memory. Do not add a
  spill path without a decision.

### R4. A helper has the wrong width but still compiles

- **Likelihood:** Medium
- **Impact:** High
- **How we'd notice:** D5's list, byte tests with different high and low
  words, and the linked tests.
- **Mitigation:** finish the reading and record each call's width first.
- **If it happens:** fix it, and check every other use of that helper.

### R5. 64-bit output changes

- **Likelihood:** Low
- **Impact:** High
- **How we'd notice:** the relative oracle on each commit.
- **Mitigation:** branch D6 keeps the new path out of 64-bit builds.
- **If it happens:** stop and fix the commit that caused it.

## Testing

- **Build test:** references every non-generic part 9 function that can
  compile, and calls the generic ones. This includes each 64-bit helper
  that part 11 will connect (D1).
- **Byte tests:**
  - add, subtract and multiply for every integer width, in each overflow
    mode, with values from memory and from immediates;
  - 64-bit carries and borrows between words, and signed and unsigned
    comparisons that depend on each word;
  - each kind of shift, division and modulo, with the checks before
    division;
  - sign and zero extension, wrapping and integer-to-float conversions,
    with different high and low words;
  - bit counts, F32 and F64 arithmetic, and F64 NaN bits;
  - all five float comparisons for F32 and F64. Part 14's linked tests run
    each one with NaN on the left, on the right and on both sides
    (N-99);
  - 64-bit arguments that need a register pair, skip a register or go on
    the stack, and 64-bit call results.
- **Deliberate mistakes:** the review of each commit tries some in a
  scratch copy. They include a wrong carry instruction, swapped words, a
  flag read too late, a missing high word and a quotient used as a
  remainder.
- **Limits of byte tests:** they compare instructions with the expected
  ones. **They do not show that those instructions give the right
  answer.** Part 14's linked tests under qemu run the edge cases above and
  those in the branch RFC, before any target selects arm32.
- **Each commit:** the README's check list, with `git add -N` first for
  new files, `zig fmt --check ci build.zig src`, the `source` shard and
  the relative oracle.
- **Each PR's head:** the `linux-core` shard.
- **The Pis:** no runs without the owner's explicit OK.

## Recommendation

Part 9's D1 1, D2 1, D3 1, D4 1 (if part 9's check passes), D5 1 and D6 1, with
N-94 option 1, N-95 option 1, N-96 to N-99 and N-100 option 1. All were
accepted on 2026-11-29. Commits 2 to 4 are in part 9, and 5 and 6 in part 10.
The order is:

1. Before any code: finish the reading, do part 9's check from D4, update
   the site lists with anything new and measure the size again. Report
   the results and get any new decisions. **Done on 2026-11-29.**
2. Add the 64-bit pair, argument and result helpers (D3 and D5), and
   `storeWideScalarToStackOffset` (D1). **Committed as `5ce17a1a38`**
   with N-101 to N-103, all accepted on 2026-11-30:
   - N-101 (option 1): it makes `normalizeIntegerWidthInReg` word-sized
     and uses it for narrow arguments.
   - N-102: debug builds check that a U64, I64 or F64 stack value passed
     to `prepareWide64Arg` is marked as 8 bytes.
   - N-103: tests cover narrow arguments in stack slots, and that an F64
     argument's register is freed.

   No unit test can check that `list_owned_unique` and
   `list_slack_unique` keep both result words, because
   `generateLowLevel` does not compile for arm32 before part 14. **Part 14's
   linked tests must run both.**
3. Add the word and 64-bit add, subtract, multiply, shift, bitwise and
   compare code, with their overflow checks (D2 and D3). **Committed as
   `d157b441cc`**
   with N-104 to N-107, all accepted on 2026-11-30:
   - N-104: a test loops over the shift operations instead of using a
     `switch` with `else`, which the lint rejects.
   - N-105: a test checks that 16 operations return their registers to
     both pools.
   - N-106: `addSubOverflowCond` lists every operation, and a multiply
     there is an invariant error.
   - N-107: byte tests cover the first limit of the U8, U16, I8 and I16
     crash checks. **Part 14's linked tests must cover both limits.**

   The generated code for 21 sequences each for U64 and I64 ran under
   qemu on the build machine. All 883,008 cases were right. This does not
   cover crash code, narrow types or whole Roc programs.
4. Add division, remainder and modulo, with their checks (D4). Compile
   `generateIntBinop` whole. **Test each operation through
   `generateIntBinop`, at both word and 64-bit sizes.** No test before
   this commit can find a mistake in how it picks the 64-bit code.
   **Committed as `bb3d7366a3`** with N-110 and N-113. N-110 to N-113
   were all decided on 2026-11-30:
   - N-110 (option 1): four tests from commit 3 used host addresses,
     which may not fit in 32 bits. They now generate object code. **An
     arm32 test that emits a call or a crash must use object mode.**
   - N-111 (option 1): native execution of an `__aeabi_*` call is an
     invariant error until part 16. **Nothing may select native
     execution for arm32 before part 16, including part 14.**
   - N-112 (option 1): `emitCrashOnCond` saves SIMD locals only in the
     crash branch, but the driver records them as saved on every path.
     This was confirmed in x86_64 driver output. AArch64 shares the code
     but was not tested, and no real program has shown a wrong result.
     arm32's checked remainder and modulo can also skip the save, but
     arm32 has no SIMD locals before part 17. The shared bug needs a
     separate upstream PR, which must also cover the arm32 skip. **It
     must land before part 17 starts.**
     Later decided (2026-12-06): the fix is part 18's first commit
     instead (part 18 RFC, D6). It covers the arm32 skip, since every
     conditional crash goes through `emitCrashOnCond`.
   - N-113 (option 1): the tests also compare symbol scopes.

   The generated code for 64 sequences (8 operations on 8 integer types)
   ran under qemu on the build machine. All 1,329,115 cases were right. The
   division functions came from the cross-compiler's library, **not
   Zig's compiler-rt**. This does not cover whole Roc programs. The
   tests caught 28 of 29 deliberate mistakes. N-113 catches the other.
5. Add the unary operations, bit counts and integer conversions,
   including the 64-bit helpers for part 11's four functions (D1, D4 and
   D6). **Committed as `b7e9c1cce1`** with N-115 to N-117. N-114 to
   N-117 were all decided on 2026-11-30:
   - N-114 (option 1): 128-bit negation and bitwise not move to part 11.
   - N-115 (option 1): the lowest-value check's comment says the sign
     bit is flipped.
   - N-116 (option 1): a comment explains why x86_64 and AArch64 can use
     a signed conversion for unsigned integers of at most 32 bits.
   - N-117 (option 1): an arm32 test covers `signExtendGeneral`.

   The generated code for 116 sequences ran under qemu on the build machine.
   All 2,505,702 cases were right. In 54 of them, rounding an F32 twice
   would give the wrong answer. The `__aeabi_*` functions came from the
   cross-compiler's library, **not Zig's compiler-rt**. This does not
   cover whole Roc programs. The tests caught 29 of 30 deliberate
   mistakes. N-117 catches the other.
6. Add the float operations, the F64 bit code and part 9's remaining calls
   (D5 and D6). **Committed as
   `a3d7e9bce4`** with N-118 (option 1, 2026-11-30): the number-parsing
   test checks that registers are freed. `generateNumFromStr` needs no
   change, because copying its result uses the size from the layout.

   The generated code for 25 sequences ran under qemu on the build machine.
   All 764,992 cases were right, including comparisons with NaN on the
   left, the right and both sides. This does not cover builtin calls,
   float to string, number parsing or whole Roc programs. **Part 14's
   linked tests must still run the NaN comparisons (N-99).** The tests
   caught all 28 deliberate mistakes.

Before each commit, its sites in `sites.tsv` and `unmarked-sites.tsv` are
checked against the diff. A site that belongs to none of these commits is
raised for a decision, not added without one.
