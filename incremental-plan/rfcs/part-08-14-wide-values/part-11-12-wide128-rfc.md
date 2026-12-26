# Parts 11 and 12: 128-bit values, hashing, returns and entry points

- **Now (2026-12-26):**
  - Implemented. It is in upstream PR 14096, which is open for review.
  - The PR's branch is `arm32-ARMv7-A`, the same as fork PR 79. At its
    head `7b22a23dff` it is 159 commits on upstream `db3240967f`.
  - The PR is dev backend only. On arm32, `roc build` uses `dev` by
    default, and `--opt=size`, `--opt=speed` and `--fuzz` are refused.
    LLVM compiles no Roc code for arm32.
  - Fork PRs 22 and 24, and their restacks 44, 45, 65 and 66, are superseded
    by PR 79. The branches, worktrees and hashes below are from the first
    stack.
  - Part numbers here are from before 2026-12-06. The old 16 is now 16, 17
    and 19 (arm32 as host), the old 17 is 18 (SIMD), and the old 18 is 20
    (docs). Text dated 2026-12-06 or later uses today's numbers.
- **Changed since (2026-12-26):** `Dec.abs_diff` crashes when the difference
  doesn't fit in a `Dec`, as on the 64-bit targets. arm32's own code had
  returned a negative number there.
- **Status:** Accepted (2026-11-30, all decisions, with N-119 to N-133;
  N-134 to N-141 on 2026-12-01; N-142 and N-143 on 2026-12-02)
- **Scope:** Step
- **Plan rows:** 11, 128-bit values (I128, U128 and Dec), and 12,
  hashing, call results and entry points
- **Branches:** `arm32/wide128` for part 11, and
  `arm32/hashing-and-entry-points` for part 12
- **Fork PRs:** PR 22 for part 11, on top of part 10's PR 21, and PR 24
  for part 12, on top of PR 22. Both are in stack 18.
- **Parent:** `wide-values-rfc.md`
- **Base:** part 10's head, `a3d7e9bce4`
- **Head:** `23b47edc33` for part 11, and `720b9f88eb` for part 12.

## Abstract

Part 11 makes I128, U128 and Dec work on arm32. Part 12 covers hashing
(N-94) and the five return and entry functions that first compile after
the 128-bit code (part 8's D3). A 128-bit value is four words in a
16-byte slot (the wide-values RFC's D2), so arm32 works on it in memory.
This RFC chooses one type for passing 128-bit operands (D1), strict
rules for where they can be (D2), and layout-sized call results (D3). It
also chooses arm32 code for entry arguments (D4), and splits the work
into two parts because of its size (D5). No target selects arm32,
and x86_64 and aarch64 output must not change.

Line numbers are for `a3d7e9bce4`. The ones in `sites.tsv` and
`unmarked-sites.tsv` are for `248413f978`.

## Problem

The shared code keeps a 128-bit value in two 64-bit registers. On arm32:

1. **There are not enough registers.** Two operands and a result take 12
   registers, and 11 are allocatable. Nothing spills.
2. **Builtin calls take 64-bit halves.** `addRegArgWide64` is a compile
   error on arm32. A call such as a Dec multiply takes two output
   pointers and four `u64` halves, so some halves go on the stack.
3. **A changed width can still compile and be wrong.**
   `generateIntTryConversion` takes its 128-bit path when
   `src.bits() > scalar_bits` (line 10219). With `word_bits`, U64 and I64
   would take it too. Converting 128 bits to U64 or I64 returns one
   register, and `callIntToStr` puts a U64 or I64 in one register.
4. **The size of an operand can be guessed.** `getI128Parts` treats a
   `.stack` value as 64 bits and extends it. Callers that know it is 128
   bits must first change it to `.stack_i128`.
5. **Hash states are 64 bits.** `hasherStateReg` and `scalarRetReg` each
   use one register, so arm32 would lose the high word.
6. **Call results have the wrong size.** `saveCallReturnValue` keeps only
   the low word of a U64 or I64, and marks a one-word result as 8 bytes.
7. **Storing some results hits an invariant error.**
   `storeResultToSavedPtr` uses one register for a U64 or I64, an F64 in
   memory, and an 8-byte value in its last `.scalar` case. Those paths
   reach an invariant error on arm32 (N-124). An F64 in a float register
   can be stored. The F64 constant is already a marked use.
8. **Entry arguments can be split.** AAPCS32 rule C.5 can put part of a
   composite in registers and the rest on the stack. That includes
   structs, strings, lists, Dec, I128 and U128. The 128-bit types start
   at an even register (N-122). This case is `unreachable` today, because
   this path does not compile for arm32.
9. **Returning a U64 or I64 uses one register (N-119).**
   `moveOneRegToReturn` hits an invariant error when the value is in
   memory. A constant that fits in 32 bits would set only r0. No normal
   way for a constant to reach it was found.
10. **`bindScalarIn` uses size 8 for two kinds of value (N-120).**
    `roc_desc_hash` returns a U64. `roc_desc_closure`,
    `roc_desc_closure_reuse` and `roc_desc_closure_frame` return
    pointers, which are 4 bytes on arm32.
11. **Narrow entry results are not extended (N-121).** `layout.abi` says
    how to extend a U8, I8, U16, I16 or payload-free tag union. The entry
    code does not read it, and loads 4 bytes even for a 1-byte result.

### Breakages you can run

None has been run. The code does not compile for arm32 yet, and these
come from reading it. Each commit adds byte tests for the problems it
fixes. Part 14's linked tests run the code.

## What this enables

- **Follows directly:** part 13 can use 128-bit values, hash results and
  call results. Part 14 can compile whole procedures and entry points.
- **Possible later, not planned:** nothing else.

## Background

### Sites today

`sites.tsv` gives parts 11 and 12 24 arms and 161 uses in 30 functions.
`unmarked-sites.tsv` adds 72 entries, 8 of them from this RFC's review.
Part 11 has the first group below, and part 12 has the other two. Those
entries include 4 marked "check", which have no confirmed problem yet.

| Group | Arms | Uses | Functions | Unmarked |
|---|---:|---:|---:|---:|
| 128-bit values and Dec | 11 | 134 | 24 | 43 |
| Hashing | 0 | 1 | 1 | 17 |
| Returns and entry points | 13 | 26 | 5 | 12 |

- **128-bit and Dec:** includes the 37 uses and 1 arm in
  `generateLowLevel`, for conversions, negation and bitwise not (N-114).
  `generateLowLevel` as a whole still first compiles in part 14.
- **Hashing:** the one marked use is in `hasherStateReg`. The unmarked
  entries are in four functions, which are not in the function count.
- **Returns and entry points:** `bindScalarIn`, `saveCallReturnValue`,
  `moveToReturnRegisterWithLayout`, `storeResultToSavedPtr` and
  `generateEntrypointBodyCAbi`.
- **Added by the review:** problems 7 to 11 (N-119 to N-122 and N-124).
  One of the new entries is in `moveOneRegToReturn`, which is not in the
  function count. Part 8's entry for its invariant stays as a record.

### Return values

Internal calls return at most two words in registers
(`max_internal_return_words`), so 8 bytes on arm32. 128-bit values,
strings and lists are larger, and use a hidden return pointer. Their
register-return branches still have to compile, but cannot be reached on
arm32. New register code is needed for U64, I64, F32, F64 and structs of
5 to 8 bytes.

### What already exists

- **Part 9:** pairs of words, 64-bit call arguments and 64-bit results
  (`prepareWide64Arg`, `addWide64Arg`, `wide64RetValue`), and
  `emitStoreImmWide64`.
- **Part 10:** the I64 absolute value, the U64 and I64 absolute
  difference, and the lowest-value check. Part 11 connects them.
- **Encoder:** `umaal`, which multiplies two words and adds two more.
- **Part 7 and `layout.abi`:** C argument rules, including the exact
  registers and stack bytes of a split argument.
- **Settled:** a wrapping multiply uses its own word sequence (the
  wide-values RFC's D2). An entry point copies its stack arguments in its
  body, where they start at `[fp, #8]` (part 8).
- **Settled:** hash states and results are always two words (N-94 and
  part 9's D5). Hashing uses part 9's helpers.

### The reference

`bc15ab97c1` adds most of the 128-bit code, along with word division. At
`e0fa273ebf`, 19 of its 128-bit helpers have 414 lines. That does not
include changes to the callers, returns, entry points or tests.

- **Useful:** word-by-word add, subtract and compare, the `umaal`
  multiply, and one argument type for builtin calls.
- **Not copied:** it chooses code with `isa == .arm32`, which `design.md`
  forbids. It also guesses an operand's width from its location (D2).
  Upstream has since changed the shared code.

### Commit 1's results (2026-11-30)

These checks are from reading the code at `a3d7e9bce4`. Nothing was
built or run.

- **128-bit operands (D2):** all 25 `getI128Parts` calls get an operand
  that comes from a local, sometimes after its caller changes `.stack` to
  `.stack_i128`. Each place found that stores a 128-bit local gives it
  `.stack_i128`. Locals share a location only when their runtime layouts
  are the same. Nothing found needs a one-register, `.stack` or
  `.stack_str` operand there.
- **`storeI128ToMem` (D2 and N-123):** I128, U128 and Dec results arrive
  as `.stack_i128`. **But the 16-byte `.scalar` case of
  `storeResultToSavedPtr` also takes SIMD vectors, which can be
  `.stack`.** N-126 (option 1, 2026-11-30) keeps D2's strict rule. Part
  14's SIMD error must come first, and part 14 must test a program that
  returns a vector. Part 17 adds and tests its own code for storing
  vector results.
- **Builtin signatures (D1):** 128-bit values are passed as two `u64`
  halves. Divide, remainder, modulo and Dec functions are generated by
  three shared wrapper generators. `assertArgWidths` takes its widths
  from the real function types. By AAPCS32:
  - two output pointers take r0 and r1, the first half takes r2:r3, and
    the other halves and a shift count go on the stack;
  - one output pointer takes r0, and the first half skips r1 and takes
    r2:r3. The second half and the other arguments go on the stack;
  - with no pointer, one 128-bit value takes r0-r3.
- **Hashing (R3):** every hash function that takes a seed takes it in
  r0:r1, and all of them return a `u64`, including `dict_pseudo_seed`.
  After a seed and a domain, a `u64` value or half goes on the stack.
  Both float functions take their bits as a `u64` in r2:r3.
- **Narrow arguments and results (D4 and N-121):** AAPCS32 says an
  integer narrower than a word is extended when it is passed (rule B.2).
  It says one narrower than 4 bytes is extended when it is returned. A
  composite of up to 4 bytes is not extended.
- **Result pointer (D4):** rule A.4 puts it in r0. No rule was found that
  says r0 must still hold it on return.
- **The 4 "check" entries left:** `generateIntTryConversion` and
  `generateFloatDecTryUnsafeConversion` have one each, and
  `saveCallReturnValue` has two. The first two results are bound using
  their layout, as with `generateNumFromStr`. D3 covers the last two.
  They stay in the list until their code is written and tested.

## Discussion

1. **Acceptable upstream:** each commit builds on its own, and choices
   between instruction sets use an exhaustive `switch (isa)`.
2. **Output unchanged** for x86_64 and aarch64 (the relative oracle).
3. **Explicit widths:** AGENTS.md forbids guessing. Widths come from the
   operation, layout or builtin signature. The word size is checked
   first (the wide-values RFC's D6).
4. **Registers:** 11 are allocatable and nothing spills. Each operation
   states and tests the most it uses. A call can overwrite r0-r3, so
   operands needed after it stay in memory (N-98).
5. **Review size:** about 1,400 lines per PR is the limit used so far,
   although parts 8 and 9 went over it.
6. **Test each piece where it is written.**

### Alternatives considered

- **Put a 128-bit value in four registers on arm32.** Rejected because
  two operands and a result do not fit (constraint 4).
- **Use memory on every instruction set.** Rejected because it changes
  x86_64 and aarch64 output (constraint 2).
- **Return 128-bit values in r0-r3 from internal calls.** Rejected
  because it would change the shared two-word limit. The hidden pointer
  already works.

## Decisions

These are numbered within this step: "part 11's D1" is not the
wide-values RFC's D1. Both parts use them.

### D1. How shared code passes 128-bit operands to builtins

- **Status:** Accepted (2026-11-30, alternative 1)
- **Context:** division, shifts, Dec operations, string conversion,
  hashing and checked conversions pass 128-bit operands as two `u64`
  halves. Each caller now uses `I128Parts`, which holds two registers.
- **Alternatives:**
  1. **One argument type, chosen by word size.** It holds `I128Parts` at
     an 8-byte word, and the frame offset of a 16-byte slot at a 4-byte
     word. Shared helpers prepare it, add its two halves and free it.
     Arithmetic has its own four-word arm32 functions. Implications:
     each builtin call is written once, and its 64-bit code stays the
     same. Arguments must be prepared before the call's builder, because
     that can emit code.
  2. **A separate arm32 version of each caller.** Implications: the
     64-bit code is not touched, but the argument order is written twice
     for each call. A mistake in one copy is easy to miss.
  3. **Use memory on every instruction set.** Implications: one path,
     but x86_64 and aarch64 output changes (constraint 2).
- **Recommendation:** Alternative 1. It shares each builtin's argument
  list and keeps the arithmetic separate.
- **Consequences:**
  - Byte tests cover each call shape. They include halves in register
    pairs and on the stack, an odd register that is skipped, and a shift
    count after the halves.
  - 64-bit results stay in the 16-byte output slot, with no reload into
    registers.
  - Conversions compare the source width with 64, not with the word
    size. Tests cover U64, I64, U128 and I128 sources.
  - Widening uses the source type, and narrowing to U64 or I64 gives an
    8-byte slot. The result never shares the source's slot.

### D2. Where a 128-bit operand can be on arm32

- **Status:** Accepted (2026-11-30, alternative 1; its caller check
  passed with N-126)
- **Context:** `getI128Parts` also accepts a one-register value, a
  `.stack` value and a `.stack_str` value, and extends each to 128 bits.
  Its caller already says the value is 128 bits. 128-bit locals are
  normally `.stack_i128`, and `coerceImmediateToLayout` makes their
  constants `.immediate_i128`.
- **Alternatives:**
  1. **Accept only known 128-bit forms.** These are `.stack_i128`,
     `.immediate_i128`, and an `.immediate_i64` that is sign-extended as
     today. Anything else is an invariant error. Implications: a missing
     conversion in a caller shows up in debug builds. **Every caller has
     to be checked first.**
  2. **Pass the source layout to the helper.** It uses the layout to
     load and extend the value. Implications: the width is explicit and
     more forms work. But widening is already a separate operation, and
     every caller needs another argument.
  3. **Do what the reference does.** An 8-byte `.stack` value is read as
     64 bits, and other values as one word. Implications: the fewest
     changes, but the width comes from the location. A wrong size could
     silently give a wrong number (constraint 3).
- **Recommendation:** Alternative 1, **if the caller check below
  passes.**
- **Consequences:**
  - **Check, before any code:** list every caller and the forms it can
    receive. `generateI128Binop`'s callers already change `.stack` to
    `.stack_i128`, but others pass the location unchanged. If a valid
    caller needs another form, the owner decides again. No fallback is
    added.
  - **The same rule covers `storeI128ToMem` on arm32 (N-123).** Today
    `getI128Parts` treats a `.stack` value as 64 bits, but
    `storeI128ToMem` copies 16 bytes from it. The check includes its two
    callers.
  - The 64-bit helpers do not change.
  - A test covers each accepted form, including negative constants.

### D3. What size a call result has

- **Status:** Accepted (2026-11-30, alternative 1)
- **Context:** `saveCallReturnValue` returns some `.stack` values with
  no size, so they default to 8 bytes and the U64 layout. On arm32 a
  one-word result then looks like a U64, and a real U64 loses its high
  word.
- **Alternatives:**
  1. **At a 4-byte word, use the result's layout.** A U64 or I64 uses
     `wide64RetValue`. Other values get their size and layout from
     `stackLocationForLayout`. Implications: the size is right at the
     call, and the 64-bit path stays the same. The function has two
     paths.
  2. **Use the result's layout on every instruction set.** Implications:
     one rule, but narrow results could then load and extend
     differently, and 64-bit output could change (constraint 2).
  3. **Fix only U64 and I64.** Implications: the smallest change, but a
     one-word result still looks like 8 bytes, and later code can read
     the wrong bytes.
- **Recommendation:** Alternative 1.
- **Consequences:**
  - F32 and F64 use s0 and d0. Structs of 5 to 8 bytes use r0:r1. arm32
    rounds every slot up to at least 8 bytes, so a result slot has room
    for both words of a 5, 6 or 7-byte struct (N-125).
  - The function that returns a U64 or I64 puts both words in r0:r1, from
    memory or a constant (N-119). The caller saves both.
  - `bindScalarIn`'s callers say whether they have a word or a 64-bit
    value (N-120). Part 12 handles both kinds, and part 13 tests the
    callers. The oracle must show that 64-bit output is unchanged.
  - `storeResultToSavedPtr` copies both words of every value in problem
    7, and of its F64 constant.
  - Byte tests cover each kind of result in both directions, including
    all sizes from 1 to 8 bytes and the first size that needs a pointer.

### D4. How entry points read their arguments on arm32

- **Status:** Accepted (2026-11-30, alternative 1)
- **Context:** a result pointer arrives in r0. Arguments can be in core
  registers, VFP registers or on the stack, or be split (C.5).
  `layout.abi` already works out where each piece is.
- **Alternatives:**
  1. **Follow `layout.abi` and copy stack arguments in the body.** First
     save the result pointer, then every incoming register. Then copy
     the stack bytes from `[fp, #8]`. A split argument gets one slot:
     the registers fill its start, and the stack bytes start at
     `value_offset`. Implications: this is x86_64's order, and the ABI
     rule stays in one place. It needs a tested split path.
  2. **Copy stack arguments after the prologue, as aarch64 does.**
     Implications: it shares aarch64's order, but goes against part 8,
     and the fixed `[fp, #8]` offset does not need it.
  3. **Make a split argument an error for now.** Implications: less code
     here, but valid entry points fail. That would be a missing feature,
     not a compiler invariant.
- **Recommendation:** Alternative 1.
- **Consequences:**
  - Nothing may use r0-r3 or the VFP argument registers until they have
    been saved.
  - The compiler, not this step, chooses the saved result-pointer
    register. `generateEntrypointWrapper` (part 13) passes it in.
  - **Before any code,** check two AAPCS32 rules against the
    specification: whether r0 must hold the result pointer on return,
    and who extends narrow arguments and results. If the function that
    returns a narrow result must extend it, arm32 uses the extension
    `layout.abi` gives. A test covers each type in problem 11 (N-121). If
    the specification says something else, the owner decides again.
    64-bit output does not change.
  - Tests cover every placement and a result pointer with other arguments.
    Split tests cover structs, including one whose size is not a multiple
    of 4, and Dec, I128, U128, strings and lists (N-122). Calling this
    function needs a compiled procedure. If a unit test cannot build one,
    its pieces go into helpers that can be tested. **Part 14's linked
    tests must run every placement.**
- **Changed since (2026-12-21):** since part 21, `[fp, #8]` holds the entry
  sp, not the first stack argument. Stack arguments are read through that
  saved sp.

### D5. Whether part 11 is split

- **Status:** Accepted (2026-11-30, alternative 1)
- **Numbers:** the alternatives use the part numbers from before this
  decision. The consequences use the new ones.
- **Context:** the estimate below is 1,900 to 3,600 lines with tests,
  over the 1,400-line limit. Returns and entry points need little
  arithmetic, but `storeResultToSavedPtr` calls `storeI128ToMem`. Parts
  have plain numbers, so a new part changes the numbers after it.
- **Alternatives:**
  1. **Two parts.** Part 11 has 128-bit values and Dec. The new part 12
     has hashing, returns and entry points. Today's parts 12 to 17
     become 13 to 18. Implications: each PR has one main subject, but
     the later parts in the plan are renumbered again, and there is one
     more PR and `linux-core` run (about 60 to 75 minutes).
  2. **One part.** Implications: no renumbering and one `linux-core`
     run. But it could be over twice the limit, with arithmetic and ABI
     code in one review.
  3. **Keep part 11 for 128-bit values and hashing, and move returns and
     entry points to today's part 12.** Implications: no renumbering.
     But part 12 was estimated at 500 to 900 lines before its 14 extra
     arms and 1 extra use, and it would gain 13 arms and 26 uses. It
     could go over the limit and need its own split.
- **Recommendation:** Alternative 1, agreed before any code, so that the
  numbers change only once. The two parts are independent enough to
  review separately.
- **Consequences:**
  - Part 11 has 11 arms, 134 uses and 43 unmarked entries. Part 12 has
    13 arms, 27 uses and 29 entries, including the 8 added by the review.
  - The README, RFCs, `assign_sites.py` and both site lists changed
    together on 2026-11-30. The totals are still 189 arms and 470 uses.
    This RFC covers parts 11 and 12.
  - Hashing a 128-bit value uses part 11's argument type (D1), so part
    12 comes after it.
  - **Part 11 stays one PR (N-127, option 1, 2026-11-30).** Commit 2
    adds 643 lines, with N-128. The whole part is now estimated
    at 1,600 to 2,150 lines, with low confidence. It is measured again
    after commit 3. If the estimate goes over 2,200, the owner decides
    again.

## Size

This is a rough estimate with low confidence. Parts 9 and 10 used about
1.5 to 2.4 lines of tests for each line of code.

| Group | Code | Tests | Total |
|---|---:|---:|---:|
| 128-bit and Dec | 500–750 | 750–1,500 | 1,250–2,250 |
| Hashing, returns, entry | 250–450 | 400–900 | 650–1,350 |
| **Both** | 750–1,200 | 1,150–2,400 | 1,900–3,600 |

## Risks

### R1. Words are swapped, or a carry is lost

- **Likelihood:** Medium
- **Impact:** High (wrong results)
- **How we'd notice:** byte tests, short sequences run under qemu on the
  build machine, and part 14's linked tests. They use four different words and
  values that carry across each word.
- **Mitigation:** shared helpers for each pattern. Nothing may change
  the flags between the words of a carry chain.
- **If it happens:** fix the helper, and add the value to the tests.

### R2. An argument has the wrong width but still compiles

- **Likelihood:** High
- **Impact:** High
- **How we'd notice:** `assertArgWidths` checks builtin signatures in
  debug builds. Byte tests check the registers and stack slots.
- **Mitigation:** list each call's signature before writing code (D1).
- **If it happens:** fix it, and check every other call to that helper.

### R3. A hash differs between 32-bit and 64-bit targets

- **Likelihood:** Low
- **Impact:** High
- **How we'd notice:** linked tests that compare hashes of narrow signed
  values, floats, NaNs and 128-bit values with the 64-bit results.
- **Mitigation:** `hash.zig` hashes only an integer's low 1, 2, 4 or 8
  bytes, so how a narrow value is extended cannot change its hash. An
  F32's bits are passed as a zero-extended `u64`, as today. A seed, a
  result and a 64-bit value must each keep both words. Before any code,
  the rest of the hash signatures are checked.
- **If it happens:** fix the argument that differs. Do not change the
  hash algorithm.

### R4. An entry point loses or overwrites an argument

- **Likelihood:** Medium
- **Impact:** High
- **How we'd notice:** byte tests for each placement and part 14's
  linked tests with C callers.
- **Mitigation:** save every register before any other work (D4).
- **If it happens:** fix the order, and add the signature to both tests.

### R5. An operation runs out of registers

- **Likelihood:** Low (operands stay in memory)
- **Impact:** High (a valid program does not compile)
- **How we'd notice:** tests that count registers, and leak checks on
  both general pools and the float pool.
- **Mitigation:** the reference's multiply uses four registers. Each
  function states and tests its own limit.
- **If it happens:** reload more words. Do not add a spill path without
  a decision.

### R6. 64-bit output changes

- **Likelihood:** Low
- **Impact:** High
- **How we'd notice:** a 64-bit byte probe during coding, and the
  relative oracle on each commit.
- **Mitigation:** the new argument type still holds `I128Parts` at an
  8-byte word. Operands load in the same order.
- **If it happens:** stop and fix the commit that caused it.

## Testing

- **Build test:** references every non-generic function in this step
  that can compile, and calls the generic ones.
- **Byte tests, for I128, U128 and Dec:**
  - every operation, from memory and from constants, in each overflow
    mode it supports;
  - zero, all ones, the lowest value divided by -1, and carries or
    borrows across each word;
  - conversions to and from every narrower type, floats and strings,
    and checked conversions with U64, I64, U128 and I128 sources;
  - `I128Arg` call shapes, results, and every returned size and entry
    argument placement (D1, D3 and D4);
  - every hash operation, with different high and low words.
- **Independence:** expected instructions are written out where
  possible. Where a test must use a driver helper, the review lists it.
- **qemu on the build machine:** new arithmetic sequences run with expected
  results worked out another way. Swapping some sequences on purpose
  must make the check fail. This does not test builtin calls or whole
  Roc programs.
- **Deliberate mistakes:** each commit's review puts mistakes into a
  scratch copy, including missed carries, swapped halves, the wrong
  signedness, a result kept in one word and a split copied to the wrong
  offset.
- **Each commit:** the README's check list, `zig fmt --check ci build.zig
  src`, the `source` shard and the relative oracle. New files get
  `git add -N` first. arm32 tests that emit calls or crashes use object
  mode (N-110).
- **Each PR's head:** the `linux-core` shard.
- **Part 14's linked tests:** the cases above that byte tests cannot
  prove, under local qemu, before any target selects arm32.
- **The Pis:** no runs without the owner's explicit OK.

## Recommendation

D1 1, D2 1, D3 1, D4 1 and D5 1, all
accepted on 2026-11-30, with N-119 to N-126, all option 1. Commit 1's
checks are done, and D2's caller check passed.

Commits 1 to 4 are in part 11, and 5 and 6 are in part 12:

1. Before any code: check every 128-bit operand, including
   `storeI128ToMem`'s (D2), and every builtin signature, including the
   hash functions (D1 and R3). Also check the AAPCS32 rules (D4). Update
   the site lists and bring back anything that needs a decision. This is
   not a code commit.
2. Add the argument type, stores and loads, and the four-word add,
   subtract, bitwise, compare, negate and not code (D1 and D2). Then
   measure the size again. **Committed as `de57a4d058` (+643/−46).** The
   check list, `zig fmt` and the `source` shard passed. Its oracle
   against `a3d7e9bce4` passed. It finishes 5 arms and 22 uses, and
   includes N-128 (option 1, 2026-11-30): the test that saves a checked
   result covers a new local and one that already has a slot, and checks
   that registers are freed.

   The generated code for 28 sequences ran under qemu on the build machine.
   All 574,812 cases were right. This does not cover builtin calls,
   crash code, constants, stores through a pointer, Dec or whole Roc
   programs. The tests caught 27 of 28 deliberate mistakes. The other
   made arm32 accept `.stack` as a 128-bit value, an invariant that a
   unit test cannot check. **Commit 3 must test each operation through
   `generateI128Binop`.**
3. Add multiply, shifts, division, remainder, modulo and Dec operations,
   with their checks. Compile `generateI128Binop` whole. **Committed as
   `4e7816bf80` (+508/−97).** The check list, `zig fmt` and the `source`
   shard passed. Its oracle against `de57a4d058` passed. It
   includes these findings (2026-11-30):
   - **N-129 (option 1), a real bug:** `generateLowLevel` marks a right
     operand in memory as 128 bits, but a shift count is a U8. On arm32
     that was an invariant error. The count now keeps its own size
     there, through `i128BinopRhs`. 64-bit output does not change. Tests
     and qemu had called `generateI128Binop` directly and missed it.
     **Part 14's linked tests must cover real 128-bit shifts.**
   - **N-130 (option 1):** the Dec multiply test uses `dec_mul`.
   - **N-131 (option 2):** the count is always zero-extended, as AAPCS32
     requires. The results were already right, because the builtins use
     only its low 7 bits.
   - **N-132 (option 1):** no special case for checked Dec division,
     which `checkedOp` never produces.
   - **N-133 (option 1):** a test checks that Dec math calls free their
     registers on 64-bit targets.

   The generated code for 39 sequences ran under qemu on the build machine,
   with C versions of the builtins. All 141,071 cases were right, and
   every shift count was extended. This does not cover Roc's own
   builtins, the results of Dec multiply or divide, Dec math functions,
   constants, saving an overflow result to a local or whole Roc
   programs. Before the fixes, the tests caught 34 of 37 deliberate
   mistakes. After them, they caught all 9 new ones.
4. Add bit counts, conversions, strings, absolute values and absolute
   differences. Connect part 10's helpers. **Committed as
   `23b47edc33` (+977/−204).** The check list, `zig fmt` and the
   `source` shard passed. Its oracle against `4e7816bf80` passed.
   These findings were decided on 2026-12-01:
   - **N-134 (option 1):** add a test for narrow and 64-bit absolute
     values, absolute differences and lowest-value checks.
   - **N-135 (option 1):** extend N-133's test to integer-to-Dec calls.
     It checks how the integer is extended and that its register is
     freed, on 64-bit targets.
   - **N-136 (option 1):** give both diff sizes in the PR description,
     by Git's histogram and default methods.
   - **N-137 (option 1):** list part 11's branch in the README.
   - **N-138 (option 1):** correct commit 3's comment in this commit:
     Dec has no checked *division* forms.
   - **N-139 (option 1):** correct two comments that no longer matched
     the code.

   The generated code for 170 sequences ran under qemu on the build machine,
   with C versions of the builtins. All 378,930 cases were right. Only
   comments and tests changed after that run. This does not cover Roc's
   own builtins or whole Roc programs. The tests caught 28 of 36
   deliberate mistakes. N-134 and N-135 catch 7 of the other 8. The last
   one gives the same result.
5. Add hashing (N-94), and call results and returns (D3). **Committed as
   `37ff98d74e` (+644/−133).** 912 backend tests pass. The check list,
   `zig fmt` and the `source` shard passed, and its oracle against
   `23b47edc33` found no differences. Before
   N-140 and N-141, the tests caught 18 of 21 deliberate mistakes. With
   them, they catch all 21. These findings were decided on 2026-12-01:
   - **N-140 (option 1):** test that 64-bit hashing frees its operands'
     registers, with 6 operations on 3 targets.
   - **N-141 (option 1):** test that storing a closure's only capture
     through the saved pointer stores both words of a U64 or F64. No
     real Roc program has been shown to produce this case.

   The runtime-result test does not check any copy into the local's own
   slot.
6. Add entry-point arguments and results (D4). **Committed as
   `720b9f88eb` (+356/−22).** 914 backend tests pass, and the tests
   caught all 17 deliberate mistakes. The check list, `zig fmt` and the
   `source` shard passed, and its oracle against `37ff98d74e` found no
   differences. Part 12's `linux-core` passed at this commit. Its review
   found two things, decided on 2026-12-02, both option 1:
   - **N-142:** the argument test now compares the whole function,
     including the call, so it checks that saved arguments are passed
     on. Before, 3 of 4 deliberate mistakes in split arguments got past
     every test.
   - **N-143:** the wrapper comment now names arm32 too.

   The real entry-point wrapper is part 13's work. Part 14's linked tests
   must cover entry points with both arguments and a result.

Hashing and Roc procedure returns have not run under qemu. Before N-142
and N-143, C code compiled by GCC called the generated entry points under
qemu, with a stand-in procedure and a hand-written prologue and epilogue.
In 507 cases, saved arguments and results matched, and every argument of
at least 4 bytes reached the procedure. That check did not cover the
real wrapper, argument order, zero-size arguments, vectors, closures, or
unions other than Bool.
