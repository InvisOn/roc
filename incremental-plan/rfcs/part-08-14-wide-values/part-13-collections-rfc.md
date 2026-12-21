# Part 13: collections, reference counting and dynamic values

- **Now (2026-12-22):**
  - Implemented. It ships in the single arm32 PR: rebased tip
    `831cf1bfae` (local branch `arm32-r7-fix`), for fork branch
    `arm32-ARMv7-A`. That is fork PR 79 and upstream draft PR 14096.
  - The PR is 150 commits on upstream `c77e6c6827`.
  - The PR is dev backend only. On arm32, `roc build` uses `dev` by
    default, and `--opt=size`, `--opt=speed` and `--fuzz` are refused.
    LLVM support for arm32 is the follow-up branch `arm32-llvm-follow-up`.
  - Fork PR 25 and its restacks 46 and 67 are superseded by PR 79. The
    branches, worktrees and hashes below are from the first stack.
  - Part numbers here are from before 2026-12-06. The old 16 is now 16, 17
    and 19 (arm32 as host), the old 17 is 18 (SIMD), and the old 18 is 20
    (docs). Text dated 2026-12-06 or later uses today's numbers.
- **Status:** Implemented (2026-12-05). D1 to D7 decided (2026-12-02),
  D7's size measured and D8 decided (2026-12-03).
- **Scope:** Step
- **Plan row:** 13, collections, reference counting and dynamic values
- **Branch:** `arm32/collections`, two commits: `7d74c9d3f9` and
  `a1b932e888` (2026-12-05). The first was `88f4925ded` before the label
  cleanup.
- **Fork PR:** 25, on top of part 12's PR 24 (2026-12-05).
- **Parent:** `wide-values-rfc.md`
- **Base:** part 12's head, `720b9f88eb`

## Abstract

Part 13 makes the driver's list, string, reference-counting and dynamic
value code build and work on arm32. It is the last part before part 14
turns arm32 on. This RFC chooses how arm32 copies 8, 16 and 24-byte
values (D1), how it reads the `U64` counts and indexes that lists take
(D2), what happens when a list of zero-sized items grows past what a
32-bit target holds (D3), how it reserves dynamic stack space (D4), how
it makes tail calls (D5), and who writes the frame code that compiled
helpers share (D6). It also asks whether part 13 is split (D7), and how
an arm32 tail call leaves its frame (D8). No target
selects arm32, and x86_64 and aarch64 output must not change.

Line numbers are for `720b9f88eb`. The ones in `sites.tsv` and
`unmarked-sites.tsv` are for `248413f978`.

## Problem

1. **21 arms are compile errors.** `generateCode` has 4,
   `compileRcHelperCallable` 5, `generateTailCall` 3,
   `callStr1U64ToByte` 2, and `generateLowLevel`, `maybeDrainRcHelpers`,
   `emitBuiltinInternalRcHelperStr`, `emitSaturatingSub`,
   `generateDynFrameAlloc`, `emitReleaseDynRegion` and
   `generateEntrypointWrapper` have 1 each.
2. **72 uses of the 64-bit width names.** The site list marks 70. The
   other two are `addRegArgWide64` calls in `generateLowLevel` (lines
   2075 and 3374), which the site scripts do not count as uses. Both
   are also rows of `unmarked-sites.tsv`. On a 4-byte
   word, `wide64_width`, `scalar_width`, `scalar_bits` and
   `addRegArgWide64` are compile errors.
3. **53 unmarked sites.** `unmarked-sites.tsv` lists 50 for part 13,
   and this RFC adds three: `list_item_size_at_most` (below), and
   `list_len` and `list_capacity` (problem 7).
   - 31 builtin calls in `generateLowLevel`, plus one each in
     `callListReserveOp` and `callListDropAt`, pass a `U64` argument as
     8 bytes. One arm32 register holds 4, so each must take the value
     from memory, never from a single register.
   - Five `movRegReg` calls pass a width, which arm32's `movRegReg`
     does not take (N-66).
   - `generateStrLiteral` casts `target_ptr_size` bytes to a `u64`.
4. **Some sizes come from the compiler, not the target.**
   `generateDynFrameAlloc` uses `capture_offset`, which is 32 on a
   64-bit compiler and should be 16 for arm32. `erased_capture_offset`
   already exists. `RocList.max_zero_sized_capacity` is 2^63 - 1 on a
   64-bit compiler, but arm32 needs 2^31 - 1. `static_data.zig` (lines
   2304, 2323 and 2331) uses the compiler's word size (N-72).
5. **Counts and indexes are `U64`.** A list's length is one word on
   arm32, but `append_range_within`, `sublist`, `drop_at`, `reserve`,
   `with_capacity` and the unsafe gets take `U64` counts or indexes.
   Cutting a count to its low word gives wrong answers: a start of 2^32
   would become 0.
6. **A zero-sized list can grow past what its capacity holds.** N-144
   found that no backend checks this. It is reported upstream as
   issue 13648. Fork PR
   23, a candidate fix, is closed, and its branch is kept.
7. **Two results hold a `U64` in one register (N-145, found while
   writing).** `list_len` and `list_capacity` return `.general_reg`. On a
   4-byte word one register cannot hold a `U64`, and storing it is an
   invariant error. They now return the word zero-extended in an 8-byte
   slot (`wordAsU64`), as `discriminantResult` already does. A search of
   every other register result in `generateLowLevel` found only one-word
   values.

## What already exists

- **Part 9's 64-bit helpers.** `loadWide64LowWord` reads the low word of
  a `U64`. `prepareWide64Arg` and `addWide64Arg` pass one to a builtin
  in two words. `emitStoreWordAsWide64` stores a word as a `U64`.
- **Part 6's frame.** arm32 has a `DeferredFrameBuilder`. Its epilogue
  restores the saved registers relative to `fp` and then sets `sp` from
  `fp`. Its stack offset grows down, as on x86_64.
- **The dynamic region's shared code.** `generateDynFrameAlloc` already
  rounds the size up to the call alignment (8 on arm32) and probes each
  page. Only the final subtract is per architecture.
- **Branch range.** arm32's `B` and `BL` reach ±32 MiB, so it needs no
  branch islands, the same as x86_64. Code past that range is part 14's
  user-facing error (N-51).
  - **Changed since (2026-12-22):** arm32 now has branch islands. Far calls
    go through veneers, so only a jump inside one procedure of about 32 MiB
    is refused (design.md "arm32 Limits").

## Where each width use goes

Every use is one of the kinds below. On 64-bit targets each kind is
the code it is today, so their output does not change.

- **A `U64` count, read for saturating arithmetic (6 uses).** The
  zero-sized `with_capacity` (line 2061), `emitZstListReserving`,
  `emitZstListGrownBy`, `emitZstSublist` (2) and `emitZstDropAt`. On
  arm32 they read the count saturated to one word (D2).
- **Saturating arithmetic on words (23 uses).** The same helpers,
  `emitZstListWithCapacity`, `emitBoundZstCapacity` and
  `list_item_size_at_most`. They become `word_width`, and the limit
  becomes the target's (D3). `list_item_size_at_most` also reads its
  `U64` bound through `ensureInGeneralReg`, which is neither a marked
  use nor in `unmarked-sites.tsv`: the 51st unmarked site. It needs the
  saturated read too.
- **An index the Roc code has already bounds-checked (9 uses).** The
  little-endian read and `list_get_unsafe` (3 each), and the three
  dynamic list item functions. The low word is the whole index.
- **A `U64` copied or passed whole (24 uses).** `emitSizedCopy` (12,
  D1), `generateDyn`'s hash seed (2), the request counts in
  `generateDynElemLowLevel` (6), the two builtin calls that take a `U64`
  capacity (2), and the 8-byte constant in `ensureValueOnStackForRc`
  (2).
- **A word stored into a `U64` slot (3 uses).** The dynamic `list_len`
  result (1) and `map_can_reuse`'s constant, loaded and stored (2). On
  arm32 the high word is stored as 0.
- **A discriminant (6 uses).** At most 4 bytes, because the variant
  count is a `u32`. A word load and the existing mask work.
- **A tail-call stack word (1 use).** D5.

## Decisions

### D1. How arm32 copies 8, 16 and 24-byte values

`emitSizedCopy` copies a value of 1, 2, 4, 8, 16 or 24 bytes inline,
loading every byte before storing any, as `design.md` requires. Copies
are chosen by size, not alignment, so a value may be byte-aligned.

1. **NEON `vld1.8` and `vst1.8` for 16 and 24 bytes; two `ldr` and
   `str` for 8.**
   - **Benefit:** no extra general registers, which removes the
     register risk. 16 bytes is one `vld1.8 {q}` and one `vst1.8 {q}`,
     which the arm32 emitter already has (`vld1Q`, `vst1Q`). 24 bytes is
     one `vld1.8 {q}` for the first 16 and two `ldr` into `size` and
     `scratch` for the last 8, then the stores. Every byte is still
     loaded before any is stored, as `design.md` requires.
     All three callers of `emitSizedCopy` call `spillAllVectorLocals`
     first, so the float registers are free. The CPU floor is ARMv7-A
     with NEON, which `arm32.Emit` already requires.
   - **Cost:** six instructions for a 24-byte copy. A three-register
     `vld1.8 {d, d+1, d+2}` would take two, but needs a new encoding
     and its tests. The 8-byte copy uses `size` and `scratch`, which are
     free after the compares.
2. **Plain word loads and stores, with up to three more registers.**
   - **Benefit:** no new encoding.
   - **Cost:** the 24-byte copy needs 6 data registers at once. `size`,
     `scratch` and `src` (for its last load) give 3, so 3 more are
     needed: with the callers' 4, that is 7 of the 11 allocatable
     registers (r0 to r10). Part 13 must check every caller's held
     registers.
3. **Call `roc_desc_copy` for 16 and 24 bytes on 32-bit targets.**
   - **Benefit:** fewer registers.
   - **Cost:** a `design.md` change, and a call on a common path.
4. **`ldrd`, `ldm` or `vldr`.**
   - **Benefit:** fewer instructions.
   - **Cost:** they need word alignment, so they fault on byte-aligned
     values. Not safe.

**Decided: option 1** (2026-12-02). Options 1 and 2 both rely on
unaligned access being allowed (SCTLR.A clear), which Linux sets for
ARMv7 user code; `vld1.8` without an alignment qualifier and plain `ldr`
and `str` then accept any address. Part 14's linked tests must copy
byte-aligned values.

### D2. How arm32 reads `U64` counts and indexes

1. **Saturate counts to one word. Read checked indexes' low word.**
   - **Benefit:** a count of 2^32 or more becomes 0xFFFFFFFF, which is
     past any length. Sublist and drop give the right result, and reserve
     is capped anyway. Growth keeps upstream's current behaviour (D3).
     Checked indexes cost nothing extra. One new helper, beside part
     9's.
   - **Cost:** the saturating read is two instructions after the two
     loads (`cmp hi, #0`, then `mvnne lo, #0`). Each use must be
     classified correctly, so tests must cover counts of 2^32 and more.
2. **Do all the arithmetic in two words.**
   - **Benefit:** no classification.
   - **Cost:** about twice the code, and more registers in helpers that
     already hold 4.
3. **Read the low word everywhere.**
   - **Benefit:** the least code.
   - **Cost:** wrong answers. A start of 2^32 becomes 0.

**Decided: option 1** (2026-12-02). This also needs `emitSaturatingSub`'s
arm32 arm: `subs`, then `movcc dst, #0`.

### D3. The longest list of zero-sized items

**Decided: option 1** (2026-12-02).

No backend checks a zero-sized list's growth today (N-144, upstream
issue 13648). The growth
code is shared driver code, so any check changes x86_64 and aarch64
output too.

1. **arm32 keeps upstream's current behaviour. Issue 13648 fixes every
   target later.**
   - **Benefit:** no wait and no rebase. No conflict with whatever fix
     upstream chooses. x86_64 and aarch64 output does not change.
   - **Cost:** arm32 has the bug wasm32 has: a length can wrap at 2^32,
     and a length of 2^31 or more does not fit the capacity word. Part
     13's tests cannot check growth past the limit.
2. **Carry fork PR 23's two commits under part 13.**
   - **Benefit:** the right behaviour on arm32 from the start.
   - **Cost:** part 13 depends on a fix upstream has not accepted. If
     upstream fixes it differently, part 13 must be reworked, and its
     reviewers review a second bug fix.
3. **Add the check in part 13 for arm32 only.**
   - Not possible: the check would be in shared code, so it is option 2.

**Needed under every option:** `emitBoundZstCapacity`, the existing bound
for `with_capacity` and `reserve`, takes the target's limit instead of
`RocList.max_zero_sized_capacity`, the compiler's. On a 64-bit compiler
that constant is 2^63 - 1, which arm32's `emitLoadImm` rejects as an
invariant. It is the same value on 64-bit targets, so their output does
not change. Fork PR 23's `f10a0359de` has the same change for this bound,
and part 13 takes only that part.

- **Changed since (2026-12-21):**
  - Upstream issue 13648 is closed (2026-12-13). Growing a zero-sized list
    past the target's limit now crashes on every backend, arm32 included.
  - The arm32 limit is `max_zst_capacity` in
    `src/backend/dev/LirCodeGen.zig`, 2^31 - 1.

### D4. Dynamic stack space

1. **`sub sp, sp, total`, and no release code.**
   - **Benefit:** two lines. The epilogue already sets `sp` from `fp`
     (`emitEpilogueArm32`), so a region is gone when the frame is. This
     is what x86_64 does: its `emitReleaseDynRegion` arm is empty.
     `emitReleaseDynRegion` is called only at the epilogue and the
     tail-call exit, never in a loop.
   - **Cost:** it relies on every exit setting `sp` from `fp`. aarch64
     releases the region before its tail-call exit, so part 14's arm32
     tail-call exit must set `sp` from `fp` too. A test must check `sp`
     after a procedure with a region returns, and after it tail-calls.
2. **Restore `sp` explicitly before the epilogue, as aarch64 does.**
   - **Benefit:** it does not rely on the epilogue.
   - **Cost:** one wasted instruction per return, in procedures that
     have a region.

**Decided: option 1** (2026-12-02). `generateDynFrameAlloc` must also use
`erased_capture_offset`.

### D5. Tail calls

A tail call places its arguments as the internal call would, copies
the argument block over its own, and jumps.

1. **Share one argument placement with the internal call.**
   - **Benefit:** one place that knows arm32's internal convention, so a
     tail call cannot place an argument differently. Stack words are 4
     bytes, values passed by pointer are copied into the new block
     (part 8's D4), and the jump is a `BX` through r12.
   - **Cost:** the internal call's placement must be split out first,
     which changes code part 8 wrote.
2. **Write tail-call placement for arm32 beside the others.**
   - **Benefit:** no change to part 8's code.
   - **Cost:** two copies of the convention. Today's code assumes one
     register per stack argument and 8 bytes per stack word, which
     arm32 breaks.

**Decided: option 1** (2026-12-02).

### D6. Who writes the frame code for compiled helpers

`generateCode` (4 arms), `compileRcHelperCallable` (5) and
`generateEntrypointWrapper` (1) set up frames the same way
`compileProcSpec` does. `compileProcSpec`'s 8 arms are part 14's.

1. **Part 13 writes one arm32 frame helper. Part 14 uses it.**
   - **Benefit:** the frame is written once, where it is first needed.
   - **Cost:** part 13 grows a little. Its frame code is not tested in a
     whole program until part 14.
2. **Move `compileProcSpec`'s 8 arms into part 13.**
   - **Benefit:** every frame arm lands together.
   - **Cost:** part 13 grows more, and it is already near the size
     limit.
3. **Write each arm on its own.**
   - **Benefit:** each change is small.
   - **Cost:** about 18 copies of the same arithmetic.

**Decided: option 1** (2026-12-02).

### D7. Whether part 13 is split

Part 11 had 11 arms, 134 uses and 43 unmarked sites, and came to 2,108
lines. Part 12 had 13 arms, 27 uses and 29 unmarked sites, and came to
1,000. Part 13 has 21 arms, 72 uses and 50 unmarked sites, and its arms
are the larger functions. **The estimate is 1,800 to 2,800 lines.**

1. **Write the first half, measure it, then decide.**
   - **Benefit:** the decision uses a real size.
   - **Cost:** if it splits, the commits may need reordering.
2. **Split now, into two parts.**
   - The first: collections and copies (D1 to D3), list and string
     operations, and reference-counting helpers.
   - The second: the dynamic region, tail calls, frames and the entry
     wrapper (D4 to D6).
   - **Benefit:** each part is likely under 2,000 lines, and the first
     one does not wait on D5's change to part 8's code.
   - **Cost:** parts 14 to 18 become 15 to 19.
3. **Move the second half into part 14.**
   - **Benefit:** no renumbering. Every frame arm lands together, with
     `compileProcSpec`'s 8 arms and the tail-call exit (D4).
   - **Cost:** part 14 grows, and part 14 is not sized yet.
4. **Keep one part.**
   - **Benefit:** no renumbering.
   - **Cost:** likely over 2,000 lines.

**Decided: option 1** (2026-12-02). The first half is collections and
copies (D1 to D3). If it measures large, option 3 is preferred over
option 2, because it does not renumber the parts.

**Measured (2026-12-03):** the first half came to +589/-119 lines, of
which about 250 are tests. D4 and D6 so far add +181/-16. D5 and D8 are
estimated at 300 to 500 lines with tests, so part 13 comes to about
1,100 to 1,300 lines, under the 2,000 the split was meant to avoid.
**Part 13 stays one part** (option 4, decided 2026-12-03).

### D8. How an arm32 tail call leaves its frame

arm32's frame is `push {fp, lr}; mov fp, sp`, with the callee-saved
registers in fixed slots below `fp`. Incoming stack arguments start at
`[fp, #8]`. A tail call must restore the callee-saved registers, put
the new argument block where its own arguments were, give the target
the caller's `fp` and `lr`, and jump.

1. **Restore through a shared exit, then copy, as x86_64 does.**
   1. Load the register arguments into r0 to r3.
   2. `BL` to a restore routine that part 14 emits once after the body.
      It restores the used callee-saved registers and returns.
   3. Push the saved `fp` and `lr`, read from `[fp]` and `[fp, #4]`.
      Pushing moves `sp` down first, so a signal handler cannot overwrite
      them.
   4. Copy the staged argument block into place from the top down,
      through r12.
   5. Set r12 to the new `sp`, `fp + 8` plus the change in block size,
      then pop `fp` and `lr`.
   6. `mov sp, r12`, load the target's address into r12 and `BX r12`.
   - **Benefit:** it uses only r12 and `lr`, which are free at that
     point, and keeps part 6's frame. The block never reaches below
     `sp`, because the staging slot in the frame is as big as the block.
   - **Cost:** a `BL` and a return on each tail call, and part 14 must
     emit the restore routine.
2. **Move the save area to the bottom of the frame, as aarch64 does.**
   - **Benefit:** the exit is a plain epilogue followed by a copy, with
     no shared routine.
   - **Cost:** it changes part 6's frame layout and every arm32 test
     that checks it.

**Decided: option 1** (2026-12-03). Part 13 writes the exit in
`generateTailCall`. The patch arms in `compileProcSpec` are part 14's.

- **Changed since (2026-12-21):** part 21 changed the frame, so the exit
  differs. It saves r0, fp, lr and the entry sp before the argument block
  moves, and uses r0 for the block's base.

## Carried forward

- N-72 (`static_data.zig` word size), N-82 (read only a discriminant's
  bytes), N-93, N-108's three uses, N-120's real callers.
- `generateDyn`'s hash seed and the request counts copy a `U64` whole.
- The list-capacity arm in `generateLowLevel` is a conditional move.
- arm32 may only use the existing `contains_refcounted` skip. No other
  reference-counting exception.

## Risks

- **A known gap.** Growing a zero-sized list past 2^31 - 1 items gives a
  wrong length on arm32, as on wasm32 and in the same way as on 64-bit
  targets past 2^63 - 1 (D3, issue 13648).
- **A count is cut instead of saturated.** A start of 2^32 would read 0.
  Tests must use counts of 2^32 and 2^32 + 1 for every operation.
- **A copy runs out of registers.** Nothing spills on arm32. D1 uses
  float registers for 16 and 24 bytes. Leak checks must compare the free
  and callee-saved masks after each copy.
- **A tail call places an argument differently from a call.** D5's
  option 1 removes the second copy. Tests must compare the two.
- **64-bit output changes.** The relative oracle must find no
  differences for every commit.
- **Changed since (2026-12-21):** the "known gap" is closed (see D3).

## Testing

- Byte tests for each arm and each kind of use, with expected
  instructions.
- Generated code for the sized copy, the zero-sized list helpers and the
  saturating read, run under qemu with counts around 2^31 and 2^32.
  Sublist, drop, reserve and with-capacity use those counts. Growth is
  tested only below the limit (D3).
- Deliberate mistakes in each new function, which the tests must catch.
- The check list, `zig fmt`, the `source` shard and the relative oracle
  for each commit. `linux-core` at each PR's head.
- Part 14's linked tests: byte-aligned copies, the dynamic region, tail
  calls, and the real entry wrapper with arguments and a result.

## Outcome

D1 to D7: option 1, decided 2026-12-02. D7 measured and settled as one
part, and D8 option 1, decided 2026-12-03.
