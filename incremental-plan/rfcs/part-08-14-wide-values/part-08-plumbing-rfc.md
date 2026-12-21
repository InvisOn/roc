# Part 8: scalar and control-flow plumbing

- **Now (2026-12-22):**
  - Implemented. It ships in the single arm32 PR: rebased tip
    `831cf1bfae` (local branch `arm32-r7-fix`), for fork branch
    `arm32-ARMv7-A`. That is fork PR 79 and upstream draft PR 14096.
  - The PR is 150 commits on upstream `c77e6c6827`.
  - The PR is dev backend only. On arm32, `roc build` uses `dev` by
    default, and `--opt=size`, `--opt=speed` and `--fuzz` are refused.
    LLVM support for arm32 is the follow-up branch `arm32-llvm-follow-up`.
  - Fork PR 19 and its restacks 41 and 62 are superseded by PR 79. The
    branches, worktrees and hashes below are from the first stack.
  - Part numbers here are from before 2026-12-06. The old 16 is now 16, 17
    and 19 (arm32 as host), the old 17 is 18 (SIMD), and the old 18 is 20
    (docs). Text dated 2026-12-06 or later uses today's numbers.
- **Status:** Accepted (2026-11-29)
- **Scope:** Step
- **Plan row:** 8, 64-bit and 128-bit values on 32-bit registers
- **Branch:** `arm32/driver-plumbing`
- **Fork PR:** 19, in stack 18 after PR 17
- **Parent:** `wide-values-rfc.md`
- **Base:** `arm32/aapcs32` (part 7, `248413f978`)
- **Head:** `2f1487d964` (commit 6, the last commit)

## Abstract

Part 8 lets unit tests build the arm32 driver, fills the driver's basic arm32
helpers and adds the word-by-word handling for 64-bit values that later
PRs build on. No target selects arm32. `sites.tsv` gives an owner to each
of the driver's 189 unwritten arm32 arms and 470 wide-width uses. These
are only the marked sites. `unmarked-sites.tsv` lists the other problems
found so far. x86_64 and aarch64 output must not change.

## Problem

The driver cannot be built for arm32, and nearly all later work depends
on its load, store, move, call and code-reference helpers.

### Breakages you can run

See `wide-values-rfc.md`: the 8-byte assert (`LirCodeGen.zig:380`), then
the 24-byte field-entry assert (`:17617`), then the first unwritten arm.

## What this enables

- **Follows directly:** byte tests of the arm32 driver. Part 9 to part 13 use
  the helpers.
- **Possible later, not planned:** `assign_sites.py` can measure another
  instruction set's unwritten arms the same way.

## Background

### Where every site goes

From `assign_sites.py` on `248413f978`. The script fails if a site has no
owner or if an ownership rule matches nothing. The owners are my reading
of the code. With D3, N-88, and part 9's D1, N-94, N-100,
N-101, N-108, N-114 and part 11's D5, they are:

- **Part 8:** 84 arms, 66 uses, in 78 functions and the container
- **Part 9:** 8 arms, 86 uses, in 13 functions
- **Part 10:** 12 arms, 55 uses, in 11 functions
- **Part 11:** 11 arms, 134 uses, in 24 functions
- **Part 12:** 13 arms, 27 uses, in 6 functions
- **Part 13:** 21 arms, 70 uses, in 25 functions
- **Part 14:** 15 arms, 10 uses, in 7 functions
- **Part 17:** 25 arms, 22 uses, in 18 functions
- **Total:** 189 arms and 470 uses. Some functions have sites in more than
  one PR, so the function counts overlap. Part 16's arms are in other
  files, so none of these belong to it.

`generateLowLevel`, `moveToReturnRegisterWithLayout` and
`saveCallReturnValue` are split by line range. These ranges are for this
commit only and must be updated if the base moves.

`codeRefEdges` is in part 14, not part 8. It needs new `UnitImage` reference
kinds, which linkers and the image loader also read.
`emitRelocatableExpectSite` is in part 14 too (N-88, option 1). Its data field
needs a relocation that the ELF writer rejects in arm32 code. The totals
above include this move. The 79 functions in the rest of this RFC were
counted before it.

### What part 8 can compile

Zig compiles a function together with everything it calls. The script
follows calls by name, so it is an estimate: it can miss calls through
function values and can match names that are not calls.

- **79 functions with part 8 sites:** 84 arms and 66 uses. The other part 8
  arm is the container's `call_stack_alignment`. In scratch builds with
  placeholder arms, all 66 non-generic functions compiled, and so did 10
  of the 13 generic ones. `emitStoreFloatToMem`,
  `generateDiscriminantAccess` and `queueAssembledSymbolicRef` were not
  called.
- **15 functions first compile later** (still an estimate). D3 moves
  their part 8 sites:
  - **Part 12 (13 arms, 2 uses):** `bindScalarIn`,
    `generateEntrypointBodyCAbi`, `moveToReturnRegisterWithLayout`,
    `saveCallReturnValue`, `storeResultToSavedPtr`
  - **Part 13 (14 arms, 1 use):** `compileRcHelperCallable`, `generateCode`,
    `generateEntrypointWrapper`, `generateTailCall`,
    `maybeDrainRcHelpers`
  - **Part 14 (13 arms, 10 uses):** `compileAllProcSpecs`, `compileProcSpec`,
    `compileProcSpecsInOrder` (a test helper), `generateCAbiCall`,
    `generateStmt`

For part 14, the estimate counts the SIMD error (D5 in the branch RFC) as the
answer to part 17's sites.

A wider build referenced 334 non-generic functions that the call graph
says need no site after part 8. Some have no sites and handle later PRs'
values. It compiled after the probe worked around the API, size and
compile problems and left out `addRegArgWide64` callers,
`releaseLinkedCode` and the aarch64-only `emitBranchIslandIfNeeded`.

These builds used placeholders, so they do not test the real arm32 arms.
A placeholder that never returns also hides the code after it. Each
commit's build test must compile the real code.

### Unmarked sites

A site is marked if it is an unwritten arm or a wide-width use. Other code
can compile and be wrong on arm32. `unmarked-sites.tsv` gives each known
problem's line, status, owner and kind. `confirmed` means the code was
read or the compiler reported the error. `check` means the owner still
has to read it. Line numbers are for `248413f978`.

- **How part 8 was checked:** all 145 functions in the call graph of the 79
  were read, with the container, the arm32 `CodeGen` helpers that
  mattered, and `generateTailCall`'s argument code. Callers were then
  searched for the kinds of problem found. A further 270 functions had no
  later-PR dependency in the call graph. They were searched for risky
  patterns, except those with SIMD, x86, NEON or symbol names or that
  manage vector locals, and only the suspicious code was read.
- **Not covered:** later PRs' other functions. A function belongs to the
  PR that handles its values, not to the first PR where it can compile
  (N-73, option 1). Each later step RFC lists and reads its own
  functions, with and without sites, and extends the list. Part 14's step
  RFC checks that every function has an owner. The
  83 calls to `ensureInGeneralReg` or `moveToReg` and the 62 places that
  return a `.general_reg` are not listed one by one.

Part 8's confirmed problems are:

- **Counts:** `calcArgRegCount`, `calcParamRegCount`,
  `placeCallArguments` and `spillArgToStack`.
- **Stack offsets:** a pointer argument on the stack advances by 8 in
  `placeCallArguments` and `bindProcParams`, but `callArgBlock` counts 4.
- **Compiler crashes:** `freezeCallArg` accepts multi-word values only
  from the stack or a 128-bit immediate, so a U64 or F64 in another
  location hits its invariant. `fillMem`'s poison pattern does not fit a
  word immediate.
- **Sizes and one-register values:** `FrozenCallArg` and its scalar path,
  `stabilize`, `ensureOnStack`, `moveOneRegToReturn`, and a U64
  discriminant in `generateDiscriminantAccess`.
- **A shift by 0:** `emitValueLoadStack` sign-extends an I32. On a
  32-bit word that is `asr #0`, which the encoder rejects in debug and
  encodes as `asr #32` in release. It must skip the shift.
- **The compiler's own word size:** the frame callable slot size, in
  `StackPlanExtra.statement`.
- **API mismatches:** `movRegReg` and `cmpRegReg` take no width on arm32.

**Found while writing commit 3:** `emitShiftReg` relies on x86_64 and
aarch64 taking a full-register shift count modulo the register size. A32
uses the count's bottom byte, so a U32 shifted by 33 would give 0. arm32's
helper masks the count to 0-31 first.

**Checked and not a problem:** `generateDiscriminantAccess` returns the
source unchanged when it is not a tag union or a boxed one (line 13597).
Every discriminant read found in `postcheck` has a U32 target, so it
copies 4 bytes on every word size. Bool is a tag union, and a zero-sized
source is the constant 0. The entry is removed from the list.

**Outside the driver:** `static_data.zig` (lines 2304 and 2322) uses the
compiler's word size for a callable's capture offset and allocation
size, while `freezeCallable` uses the target's. No failure has been
reproduced. Part 13 fixes it, with a test for 32-bit targets (N-72,
option 1). If it can be reproduced on another 32-bit target, ask again
about a separate upstream PR.

`addRegArgWide64` has 59 uses in 21 functions, and each is a compile error
on arm32. `sites.tsv` does not count them. None belongs to part 8.

### Size

Estimates, not measurements:

- **Part 8: 700 to 1,050 lines with tests**, with low confidence. D3 moves
  40 arms out. The unmarked problems and the new patch methods (D5) add
  work. The reference's four main plumbing commits add 565 lines, but
  they include work that D3 moves, and they do not match our current
  code-reference functions exactly.
- **Part 13: 500 to 900 lines with tests, before D3's 14 arms and 1 use and
  the unmarked sites**, with very low confidence. Before D3 it had 73
  sites in 20 functions. The
  reference has one function with `Dyn` in its name and the driver has
  19, and dynamic-value functions without a counted site may still need
  work. **No split is proposed yet.** Part 13's step RFC must list those
  functions and measure again before any code is written.

## Discussion

1. **Acceptable upstream:** each commit builds on its own, and every
   instruction-set choice uses an exhaustive `switch (isa)`.
2. **Branch decisions:** 64-bit values live in memory (D1), tests can
   build the arm32 driver but no target selects it (D3), and the word
   size chooses the path before the layout does (D6).
3. **Output unchanged** for x86_64 and aarch64 (the relative oracle).
4. **No untested code where it can be avoided** (the branch RFC's R3).

### Alternatives considered

- **Give the missing arms placeholder code so more functions compile.**
  Rejected because it would be a fake answer (constraint 1 and
  AGENTS.md).

## Decisions

These are numbered within this step: "part 8's D1" is not the branch RFC's D1.

### D1. What replaces the 8-byte assert

- **Status:** Accepted (2026-11-29, alternative 1)
- **Context:** `Abi.ptrBitWidth` returns 32 or 64, and `Widths.word_width`
  already handles exactly those two. Only `isaOfOrNull` then stops a
  target from selecting arm32.
- **Alternatives:**
  1. **Remove the assert and update `design.md`.** Implications: one rule
     for which word sizes exist. The remaining arm32 compile errors and
     the target selection guard unfinished code.
  2. **Change it to accept 8 or 4.** Implications: a visible check stays
     in the driver, but it repeats what `Widths` checks.
- **Recommendation:** Alternative 1.
- **Consequences:** `design.md` says that tests may build the arm32 driver
  while `isaOfOrNull` gives no target arm32. The existing arm32 compile
  error wording is still allowed.

### D2. How to scale a dynamic field's slot

- **Status:** Accepted (2026-11-29, alternative 1)
- **Context:** `emitDynFieldAddr` multiplies a slot by the field-entry
  size: 24 bytes on a 64-bit target, 20 on arm32. The type cannot be
  built while the assert requires 24. The rest of the function belongs
  to part 13.
- **Alternatives:**
  1. **Move the scaling into a helper that switches on the entry size.**
     24 keeps today's instructions. 20 is `(slot * 4 + slot) * 4`. Any
     other size is a compile error. Implications: a small helper that
     has its own byte test in part 8, and the size still comes from the
     runtime's layout.
  2. **Move the assert into `emitDynFieldAddr` until part 13.** Implications:
     less code in part 8, but the function still cannot be compiled for
     arm32 until part 13.
- **Recommendation:** Alternative 1.
- **Consequences:** the 24-byte case must emit the same instructions in
  the same order. The oracle checks this only where its cases reach the
  code, so a 64-bit byte test also covers the helper. The entry size is
  a `comptime` argument, so commit 1 tests both sizes on x86_64 and
  aarch64. The arm32 byte test comes in commit 3, with the shift and move
  helpers.

### D3. Where the arms of the 15 later functions go

- **Status:** Accepted (2026-11-29, alternative 1)
- **Context:** the branch RFC's D7 puts calls, returns, procedures and
  entry wrappers in part 8, but these 15 functions call code from later PRs.
- **Alternatives:**
  1. **Move each function's part 8 sites to the PR where it first
     compiles.** Part 8 then has 85 arms and 66 uses. Part 12 gains 13 arms and
     2 uses, part 13 gains 14 and 1, and part 14 gains 13 and 10. Implications:
     these 15 functions' sites go where they can be compiled, but returns
     and entry points are spread over later PRs. It does not fix
     the same problem in part 9 to part 13. This changes D7's part 8 scope.
  2. **Keep all 125 arms in part 8, as D7 says.** Implications: one review
     covers the plumbing, but Zig does not compile 40 of the arms for
     arm32 until part 11 to part 14. Errors in them appear there.
  3. **Keep them in part 8 and first split the functions into testable
     helpers.** Implications: more is tested early, but it refactors
     shared 64-bit code just for this, and the parts that remain still
     cannot be compiled.
- **Recommendation:** Alternative 1.
- **Consequences:** `assign_sites.py`, `sites.tsv` and D7 are updated,
  and each later step RFC lists the functions it gains. Part 9 still has six
  functions that cannot be compiled when it is done: `generateLowLevel`,
  `generateIntBinop`, `generateIntTryConversion`,
  `emitCheckedSignedLowestValue`, `generateNumAbs` and `generateAbsDiff`.
  Part 9's step RFC moves the other five functions' sites to the PR where
  they first compile, or splits out helpers that can be tested.
  `generateLowLevel` is also the only such function in part 11 and part 13. It
  stays split across PRs: each PR tests the helpers it calls, and part 14
  compiles it whole. If
  a real build shows that the estimate is wrong for a function, its
  sites move to the right PR and the change is recorded.

### D4. How Roc procedures pass multi-word values to each other

- **Status:** Accepted (2026-11-29, alternative 1)
- **Context:** this is the Roc-internal convention, not AAPCS32. The
  caller and callee must count registers the same way. On aarch64, an
  i128 starts at an even register. On arm32, a U64 is two words and an
  i128 is four.
- **Alternatives:**
  1. **Consecutive words, with no even-register rule.** A value that does
     not fit follows the driver's existing pointer or stack rules.
     Implications: simple, and it leaves no register gaps. Pairs at the
     edge of a call are loaded and stored as single words.
  2. **Start 8-byte-aligned values at an even register.** Implications:
     like AAPCS32, but it can leave one of r0-r3 unused, for no benefit
     inside Roc code.
- **Recommendation:** Alternative 1.
- **Consequences:** one shared function counts words from the layout for
  callers and callees, and callers check that the value's location
  matches its layout. A U64, I64 or F64 counts as two words. **One that
  does not fit in the remaining registers is passed by pointer**, like
  other multi-word values. `freezeCallArg` must first put a multi-word
  immediate or float register in a stack slot. A pointer passed on the
  stack takes one word in `placeCallArguments`, `bindProcParams` and
  `callArgBlock`. `computePassByPtrPlan` must agree with them. Part 8 tests
  each one, with a U64 that does not fit for both the caller and the
  callee. Vectors stay with part 17. In part 13, a tail call copies the
  pointed-to value into the new argument block, because a pointer into
  the replaced frame would not stay valid. `generateTailCall`
  has its own register loop and must agree too. Under D3's alternative 1
  it gets its test in part 13. C calls still use part 7's AAPCS32 rules.

### D5. What arm32 code references do about veneers

- **Status:** Accepted (2026-11-29, alternative 1)
- **Context:** aarch64 can send a far call through a veneer. E-21
  decided to report a call past A32's ±32 MiB instead. An internal code
  address is `movw`/`movt`/`add rd, pc, rd`, which part 6's
  `pcRelAddress` already writes.
- **Alternatives:**
  1. **No arm32 veneers.** Veneer queries return null. If other code
     supplies an arm32 veneer, that is an `invariant`. Calls and
     addresses are patched and normalized by `arm32.CodeGen` and
     `Emit`, not by bit masks in the driver. Implications: it follows
     E-21 and keeps instruction bytes out of shared code.
  2. **Port aarch64's veneers.** Implications: supports calls past
     ±32 MiB, but it reverses E-21 and adds code no program needs yet.
- **Recommendation:** Alternative 1.
- **Consequences:** `arm32.CodeGen` and `Emit` have `patchJump`,
  `patchCall` and `patchDirectCall`, and `pcRelAddress` writes the
  address sequence. Patching that sequence, and resetting calls and
  addresses in excerpts, needs new methods with byte tests in commit 6.
  An out-of-range program must be reported to the user
  before arm32 is turned on (part 14, N-51). Until then no target can
  select arm32. `inline_call` stays aarch64-only.
- **Changed since (2026-12-22):** reversed.
  - arm32 now has veneers. A call that does not reach goes through a
    12-byte veneer in a branch island, using aarch64's bookkeeping
    (`BranchIslands.zig`; design.md "arm32 Limits").
  - Only a jump inside one procedure is still refused when it is patched
    (`patchJump` returns `CodeTooLarge`). `checkCallReaches` is gone.

## Risks

### R1. The call graph estimate is wrong

- **Likelihood:** Medium
- **Impact:** Low (a function moves to another PR)
- **How we'd notice:** a part 8 test references each function that should
  compile. Zig reports any that cannot.
- **Mitigation:** the scratch builds above checked part 8's functions with
  placeholders, so rely on each commit's build test, not on them or on
  the script. The 15 later functions are still an estimate.
- **If it happens:** record the function's new PR, and ask first if
  part 8's scope changes.

### R2. The caller and callee count argument words differently

- **Likelihood:** Medium
- **Impact:** High (wrong arguments)
- **How we'd notice:** tests of the caller and the callee with the same
  mixes of one-word, two-word and four-word values, including one that
  does not fit in the registers. Part 13 tests the tail-call loop. Part 14's
  linked tests run whole calls.
- **Mitigation:** callers and callees count words separately today
  (`calcArgRegCount` and `calcParamRegCount`). Commit 5 replaces both
  with one shared function (D4).
- **If it happens:** fix the count in the shared helper.

### R3. A shared change alters 64-bit output

- **Likelihood:** Low
- **Impact:** High
- **How we'd notice:** the relative oracle on every commit, plus D2's
  byte test.
- **Mitigation:** commits 1 and 2 change shared code, so they are
  separate from the arm32 helpers.
- **If it happens:** fix the commit that caused it before continuing.

### R4. Unmarked code compiles but is wrong on arm32

- **Likelihood:** High (the check found such code)
- **Impact:** High (wrong results)
- **How we'd notice:** byte tests for each kind of problem, then part 14's
  linked tests.
- **Mitigation:** `unmarked-sites.tsv` gives each known problem an owner.
  Each later step RFC reads its own functions before code starts.
- **If it happens:** add the site to the list, look for others of the
  same kind, and fix it in the PR that owns it.

## Testing

- **Build test:** a list of references such as `_ = &CG.emitLoad` covers
  each non-generic function that should compile in part 8. Functions with
  `comptime` or `anytype` parameters are called instead, including
  `emitStoreFloatToMem`, `generateDiscriminantAccess` and
  `queueAssembledSymbolicRef`. The list grows with each commit.
- **Byte tests:**
  - loads and stores at each size, and offsets in and out of range;
  - immediates that do and do not fit one instruction;
  - compares, shifts, stack addresses and float moves;
  - 64-bit moves and copies with different high and low words;
  - discriminants at each size, including 64-bit;
  - D2's two entry sizes, D4's argument mixes, and D5's forward and
    backward references and normalized bytes.
- **Each commit:** the README's check list, with `git add -N` first for
  new files, `zig fmt --check ci build.zig src`, the `source` shard and
  the relative oracle.
- **PR head:** the `linux-core` shard (74 minutes on part 7).
- **qemu and the Pis:** no runs in part 8. The linked tests come in part 14, and
  the Pis need the owner's explicit OK.

## Recommendation

Part 8's D1 1, D2 1, D3 1, D4 1, D5 1, all accepted on 2026-11-29. The commits
are:

1. Allow the arm32 driver type to be built: D1, D2,
   `call_stack_alignment`, `design.md`, and the first build test.
2. Move the `TAIL_CALL_DELTA_REG` read into the aarch64 code and remove
   x86_64's unused constant (E-20).
3. Add the arm32 load, store, immediate, compare, shift and stack-address
   helpers. Put a `switch (isa)` in `emitMovRegReg` and send part 8's shared
   register moves through it (N-66, option 1). Each later PR does this for
   its own calls. Do the same for compares in `emitCmpReg` (N-71,
   option 1). Skip the sign-extending shift by 0.
4. Add the arm32 value moves, word copies, conversions between locations,
   and discriminants, including the shared 64-bit pair helpers. Fix the
   related size, one-register, fill-pattern and frame-slot problems. Add
   arm32's planned-slot sizes and `StmtScratch.finish` (N-81, option 1).
   Discriminant reads from memory load only the discriminant's bytes
   (N-82, option 1).
5. Add the internal call arguments and parameters, with the shared word
   count and the rest of D4's rules. Add arm32's caller-stack base and the
   two helpers that address or copy incoming stack arguments (N-85,
   option 1). Callers check every location whose size is known (N-86,
   option 1).
6. Add the arm32 code references, patches and excerpts. The new methods
   in D5 are `patchPcRelAddress`, which also resets an address to point at
   itself, and `resetCall`. Byte tests cover reference-count helper
   references, linked procedures and the exact reset bytes (N-89 and
   N-90, option 1). `emitRelocatableExpectSite` moves to part 14 (N-88,
   option 1).
   Four arm32 cases keep the offset reads that match aarch64's (N-92,
   option 1). Part 13 updates the shared comments that name only ADR/LEA as
   address references, to include arm32's sequence (N-93, option 1).

Before each commit, its sites from `sites.tsv` and `unmarked-sites.tsv`
are checked against the diff. A site that belongs to none of these
commits is raised for a decision, not added without one.
