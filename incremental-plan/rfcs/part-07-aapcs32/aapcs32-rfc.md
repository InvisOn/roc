# Part 7: the AAPCS32 calling convention

- **Now (2026-12-22):**
  - Implemented. It ships in the single arm32 PR: rebased tip
    `831cf1bfae` (local branch `arm32-r7-fix`), for fork branch
    `arm32-ARMv7-A`. That is fork PR 79 and upstream draft PR 14096.
  - The PR is 150 commits on upstream `c77e6c6827`.
  - The PR is dev backend only. On arm32, `roc build` uses `dev` by
    default, and `--opt=size`, `--opt=speed` and `--fuzz` are refused.
    LLVM support for arm32 is the follow-up branch `arm32-llvm-follow-up`.
  - Fork PR 17 and its restacks 40 and 61 are superseded by PR 79. The
    branches, worktrees and hashes below are from the first stack.
  - Part numbers here are from before 2026-12-06. The old 16 is now 16, 17
    and 19 (arm32 as host), the old 17 is 18 (SIMD), and the old 18 is 20
    (docs). Text dated 2026-12-06 or later uses today's numbers.
- **Status:** Accepted (all decisions, 2026-11-28)
- **Scope:** Branch
- **Plan row:** 7, AAPCS32 calling convention
- **Branch:** `arm32/aapcs32`
- **Fork PR:** #17
- **Parent:** none
- **Base:** `arm32/codegen` (part 6, `8fdc7c8868`)
- **Head:** `248413f978` (commits 1 to 4)

## Abstract

Part 7 teaches the dev backend how C functions take and return values on
32-bit ARM with hard float (AAPCS32, VFP variant): which core register,
VFP register or stack slot each argument and result uses. It adds an
arm32 target to upstream's shared C-ABI classifier (`layout.abi`), which
the dev backend's hosted calls and the in-process host trampoline already
use, and the arm32 arm of `CallBuilder`, which emits the moves, loads and
stack stores for a call. As in part 6, nothing builds whole arm32 programs
yet (Q-5), so part 7 is tested on the placements the classifier computes
and on the bytes `CallBuilder` emits. Five decisions: where the
classification lives (D1, recommended: `layout/abi/arm32.zig`, beside
aarch64's and x86_64's), how I128, U128 and Dec cross the C ABI (D2,
16-byte composites), whether the LLVM backend's arm32 hosted calls are
fixed here (D3, no), where the ABI shape tests that run programs go (D4,
parts 8 to 14) and how `CallBuilder` takes a 64-bit argument on arm32 (D5, from
memory only until part 9). x86_64 and aarch64 output must not change.

## Problem

Part 6 gave arm32 a code generator, but no call to C code can be emitted:
`Abi.cAbi()` is `unreachable` for arm32, because `layout.abi.Target` has no
arm32 member, and `CallBuilder` has 15 arm32 arms that are compile errors.
The dev backend uses the shared classifier for every hosted call
(`LirCodeGen.zig`, `layout.abi.lower` then `assignPhysicalArgs`), for the
platform entrypoints' cache key (`cli/main.zig`) and for the host
trampoline that runs code in-process (`eval/host_trampoline.zig`). Every
builtin call and every call between Roc and the host goes through these.

AAPCS32's rules differ from AAPCS64's in ways that compile and pass
Roc-only tests but break the first call into a C host (the plan's reason
part 7 is one of the two places to spend an ultrareview):

- a 64-bit integer takes an even-numbered core register pair (r0:r1 or
  r2:r3), skipping r1 if needed, and is never split between registers and
  the stack (rule C.3);
- a composite may be split, its first words in the last core registers and
  the rest on the stack (rule C.5), but only while no argument has gone to
  the stack yet;
- f32 arguments use s0-s15 and f64 arguments d0-d7, and a later f32 fills
  the gap an f64 left (back-filling); once one float argument goes to the
  stack, every later float does too;
- a homogeneous aggregate of one to four floats of one width uses
  consecutive VFP registers, or none;
- a composite result over four bytes returns through a pointer in r0.

### Breakages you can run

Nothing can be run: no arm32 program is built before part 14. What can be
shown is the gap: `isa.zig`'s `Abi.cAbi` returns `unreachable` for
`.arm32_aapcs_vfp`, and `CallingConvention.zig` has 15 arms of
`@compileError("arm32: ... is not written yet")` on `8fdc7c8868`.

## What this enables

- **Follows directly:** parts 8 to 14's hosted calls, builtin calls and entry
  wrappers, which go through `CallBuilder` and the classifier.
- **Follows directly:** part 16's host trampoline on an arm32 host, which
  asks the same classifier.
- **Possible later, not planned:** the LLVM backend's arm32 hosted calls,
  which panic today, could use the same `layout.abi.Target.arm32` (D3).

## Background

- **The reference:** `e0fa273ebf`. `src/layout/abi/arm32.zig` (298 lines,
  5 tests: a classifier by kind), `src/layout/abi/call.zig` (+261: the
  `arm32` target and `assignPhysicalArgsArm32`, the register and stack
  assignment), and `CallingConvention.zig` (+502: the arm32 call builder,
  float registers by S index, stack arguments). Its call builder chose by
  `if (comptime isa == .arm32)`, which `design.md` forbids upstream: every
  instruction-set choice is an exhaustive `switch (isa)`.
- **The classes (reference `arm32.zig`):** `words` (core-register words; a
  C integer or pointer is never split, a composite may be), `float_array`
  (one to four floats of one width, in VFP registers), `vector` (a 128-bit
  vector in a Q register) and `memory` (results only).
- **Upstream today:** `layout.abi.lower` classifies each argument into
  `Placement`s per target (`aarch64.zig`, `x86_64.zig`, `wasm.zig`), and
  `assignPhysicalArgs` assigns registers and stack slots to them.
  `CallBuilder(EmitType)` in `CallingConvention.zig` emits a call from its
  `add...Arg` methods and the assigned placements.
- **Earlier decisions:** part 6's D2 (registers and roles in
  `arm32/Call.zig`, argument assignment left to part 7) and D4 (the entry
  float handling, `emitEntryVfpArgStore` and `emitHostedFloatResultStore`,
  belongs to part 7); Q-5 (tested on placements and bytes).

## Discussion

1. **Acceptable upstream:** upstream's classifier and `CallBuilder`, not
   reference copies; exhaustive `switch (isa)` and `switch (target)`, never
   `==` on an instruction set; each commit builds on its own.
2. **AGENTS.md:** no fallbacks; a value the classifier cannot place is a
   compiler bug (`invariant`), and a target or shape the C ABI does not
   support is reported, not guessed.
3. **Output unchanged** for x86_64 and aarch64, shown by the relative oracle
   on every commit. The classifier is shared, so its x86_64 and aarch64
   paths must not move; the oracle hashes every eval case's object.
4. **Review size:** estimated 1,200 to 1,500 lines, about half tests.
5. **Plan order** (Q-5): 6, 7, 10, 8, 9, 11, 12.

### Alternatives considered

- **Port the reference's `CallBuilder` changes as they are.** Rejected
  because of its `isa == .arm32` tests (constraint 1).
- **An arm32-only classifier inside the dev backend.** Rejected because the
  host trampoline and the CLI read the shared classifier, which would then
  disagree with the backend (constraint 2).

## Decisions

### D1. Where the AAPCS32 classification lives

- **Status:** Accepted (2026-11-28)
- **Context:** upstream keeps one classifier file per C ABI under
  `src/layout/abi/`, behind `layout.abi.Target`.
- **Alternatives:**
  1. **`src/layout/abi/arm32.zig` and `Target.arm32`, beside `aarch64.zig`
     and `x86_64.zig`; `assignPhysicalArgs` gains the AAPCS32 assignment;
     `Abi.cAbi` returns `.arm32`.** Implications: every exhaustive switch on
     `Target` names arm32 (the LLVM backend's and the wasm code's
     included). The host trampoline and the CLI choose their `Target`
     from the CPU architecture and still reject arm; they get arm32 in
     parts 8 to 14 and 16 (N-57).
  2. **The classification in `arm32/Call.zig`, called only by the dev
     backend.** Implications: two classifiers that can disagree.
- **Recommendation:** Alternative 1.
- **Consequences:** `lower` and `assignPhysicalArgs` grow an arm32 path; the
  LLVM backend sees a new `Target` member it never returns (D3).
- **Changed since (2026-12-21):** the classifier in
  `src/layout/abi/arm32.zig` is no longer recursive.

### D2. How I128, U128 and Dec cross the C ABI

- **Status:** Accepted (2026-11-28)
- **Context:** AAPCS32 has no 128-bit integer type. On aarch64 and x86_64 a
  128-bit integer is a fundamental type with its own rule.
- **Alternatives:**
  1. **A 16-byte composite aligned to 8, as glue exposes it (the
     reference):** four words that C.5 may split, or a result through r0's
     pointer. Implications: matches what a C host compiled for arm32 sees
     through Roc's glue.
  2. **Always by pointer.** Implications: simpler, but no C compiler would
     call it that way, so a C host would disagree.
- **Recommendation:** Alternative 1.
- **Consequences:** a test pins I128, U128 and Dec as four-word composites.

### D3. Whether part 7 fixes the LLVM backend's arm32 hosted calls

- **Status:** Accepted (2026-11-28)
- **Context:** `MonoLlvmCodeGen.abiTarget` panics for arm ("hosted C-ABI calls
  are not supported for arch arm"). With D1, `Target.arm32` exists.
- **Alternatives:**
  1. **Leave it.** The LLVM backend keeps its panic; its `switch` on
     `Target` names `.arm32` with the same panic's meaning.
     Implications: part 7 stays a dev-backend part; LLVM's arm32 output
     cannot change.
  2. **Return `.arm32` there.** Implications: LLVM's arm32 hosted calls start
     working, but their output is not covered by any oracle and needs its
     own testing on hardware.
- **Recommendation:** Alternative 1; offer 2 upstream separately once the
  dev backend's arm32 calls are proven.
- **Consequences:** recorded as a follow-up in the README.
- **Changed since (2026-12-21):**
  - `abiTarget` returns `.arm32` (`src/backend/llvm/MonoLlvmCodeGen.zig`),
    because the run shim needs it (part 16, D8).
  - LLVM still compiles no Roc procedures for arm32: `compilesProceduresFor`
    in the same file refuses it. So `dev` is arm32's default, and
    `--opt=size` and `--opt=speed` are refused there (design.md "arm32
    Default Backend").
  - `layout.abi.markRegisterOverflow` now has an arm32 rule (r0 to r3 and
    s0 to s15, as AAPCS32's VFP variant spends them). LLVM procedures for
    arm32 are the follow-up branch `arm32-llvm-follow-up`, not this PR.

### D4. Where the ABI shape tests that run programs go

- **Status:** Accepted (2026-11-28)
- **Context:** the plan put `test/fx/abi_call_shapes.roc` (each AAPCS32
  shape across the host boundary) and the nested struct probe in part 7.
  Q-5 moved whole programs to part 14.
- **Alternatives:**
  1. **Part 14, with the first arm32 programs; part 7 tests the
     classifier's placements and `CallBuilder`'s bytes.** Implications:
     the shapes are pinned now at the level part 7 can reach, and run end
     to end as soon as programs do.
  2. **Part 15, with the CI lane.** Implications: later still.
- **Recommendation:** Alternative 1.
- **Consequences:** the wide-values RFC lists the shape tests. **Changed
  2026-11-29 (the wide-values RFC's D4):** the C shape tests and the nested struct
  probe run in part 14's linked-object test; the `fx` program moves to
  part 15, where the `fx` platform gets its arm32 entry.
- **Changed since (2026-12-21):** the program is
  `test/fx/abi_call_shapes.roc`.

### D5. How `CallBuilder` takes a 64-bit argument on arm32

- **Status:** Accepted (2026-11-28)
- **Context:** `CallBuilder` has `addRegArgWide64(reg)` and
  `addMemArgWide64(base, offset)`. On arm32 a 64-bit value lives in memory
  or, briefly, in a register pair; one register cannot hold it.
- **Alternatives:**
  1. **From memory only in part 7:** `addMemArgWide64` loads the two words
     into the even pair (or stores them to the stack, 8-aligned);
     `addRegArgWide64` stays a compile error on arm32 until part 9 decides
     how a pair reaches a call. Implications: no API guessed ahead of part
     9's pair lowering.
  2. **Add `addRegPairArgWide64(lo, hi)` now.** Implications: an API with no
     caller until part 9, which may want a different shape.
- **Recommendation:** Alternative 1.
- **Consequences:** part 9 owes `addRegArgWide64`'s arm32 answer.

## Risks

### R1. A rule passes its unit test but disagrees with a C compiler

The placements are pinned by tests written from the AAPCS32 text, not by a
C compiler. Mitigation: each rule's test names its AAPCS32 rule (C.3, C.5,
back-filling, B.4 for results), and part 14's shape tests compare with
`zig cc`-compiled C on qemu and the Pis.

### R2. The shared classifier's 64-bit paths move

Mitigation: the relative oracle on every commit hashes every eval case's
x86_64 and aarch64 object, which includes every hosted call's lowering.

### R3. Review size

Estimated 1,200 to 1,500 lines. The classifier and the call builder are
separate commits, each with its own tests.

## Testing

From `.workspaces/arm32-aapcs32`, on each commit: the README's per-commit
check list (with new files `git add -N`'d first), `zig fmt --check ci
build.zig src`, the `source` shard and the relative oracle. The classifier
tests run in the layout module's tests, the call builder's in the backend
test binary. On the head, also the `linux-core` shard.

## Recommendation

D1 1, D2 1, D3 1, D4 1, D5 1.

## Outcome

Four signed commits on `arm32/aapcs32`. Each passed the
check list, `zig fmt`, the `source` shard, its review and the relative
oracle.

| # | Commit | Content |
|---|---|---|
| 1 | `df2e713978` | `layout/abi/arm32.zig`, the classifier (D1, D2) |
| 2 | `8c64c0cd97` | `Target.arm32`, the assignment, `PhysicalArg.split` (D1) |
| 3 | `f4d5bac6bd` | `CallBuilder`'s arm32 arms (D5) |
| 4 | `248413f978` | Float arguments and results by register number |

- **Size:** 1,348 lines added, 56 removed, in 8 files:
  `CallingConvention.zig` +578, `layout/abi/call.zig` +365,
  `layout/abi/arm32.zig` 328, `arm32/CodeGen.zig` +93, `LirCodeGen.zig`
  +30. 189 driver arms are still compile errors.
- **Decided during the commits:**
  - N-53: a back-filling test with an f32 before three doubles. Claude
    had claimed this test existed before it did.
  - N-54: the classifier's word count was a `u8` and overflowed for a
    composite over 1,020 bytes; it is a `u32` now, with a 2,048-byte test.
    The reference has the same bug.
  - N-55: the C.5 split's check that a value is not a 64-bit integer was
    removed as redundant: alignment already keeps a 64-bit integer whole.
  - N-56: a test that `cAbi()` returns `.arm32` for the arm32 ABI.
  - N-57: the host trampoline and the CLI still reject arm; they get arm32
    in parts 8 to 14 and 16 (D1's text was fixed).
  - N-58: byte tests for a memory source whose base is a destination
    register, and for an absolute call with an `sp` move through r12.
  - N-59: `vfp_used` is `u16` on arm32 and `void` on 64-bit targets.
  - N-60: `hostedFloatResultReg`'s arm32 arm is `unreachable` with its
    reason; arm32 picks the s, d or q register by size.
- **Owed by part 9:** `addRegArgWide64`'s arm32 answer (the wide-values RFC's D1: it
  stays a compile error, and 64-bit arguments come from memory),
  and shape tests against `zig cc`-compiled C (R1).
- **Oracle:** all four commits passed. `linux-core` on the head passed
  (71 passed, 74 min). Pushed and opened as fork PR 17.
- **Changed since (2026-12-21):** N-57 is done:
  `src/eval/host_trampoline.zig` and the CLI support arm32.
