# Part 21: 16-aligned stack frames on 32-bit Arm

- **Now (2026-12-22):**
  - Implemented. It ships in the single arm32 PR: rebased tip
    `831cf1bfae` (local branch `arm32-r7-fix`), for fork branch
    `arm32-ARMv7-A`. That is fork PR 79 and upstream draft PR 14096.
  - The PR is 150 commits on upstream `c77e6c6827`.
  - The PR is dev backend only. On arm32, `roc build` uses `dev` by
    default, and `--opt=size`, `--opt=speed` and `--fuzz` are refused.
    LLVM support for arm32 is the follow-up branch `arm32-llvm-follow-up`.
  - Fork PR 35 and its restacks 55 and 76 are superseded by PR 79. The
    branches, worktrees and hashes below are from the first stack.
- **Status:** Done (2026-12-09)
- **Scope:** Branch
- **Plan row:** 21
- **Branch:** `arm32/frame-align`
- **Fork PR:** 35
- **Parent:** none
- **Base:** `arm32/docs` (`05951a6a30`, fork PR 34)
- **Head:** `0ef20ecc76`

## Abstract

- Roc lays out Dec, I128, U128 and the 128-bit vectors 16-aligned on every target.
- The arm32 dev backend gives those values "16-aligned" stack slots, but only relative to the frame pointer. AAPCS32 promises an 8-aligned stack, so in about half of all frames the slots are at an address that is 8 mod 16.
- Nothing faults today, because nothing outside Roc's own code assumes more than 8 for these types on 32-bit Arm.
- Part 22 (the glue) makes the builtins' `RocDec` and the generated glue types 16-aligned, as Roc lays them out. Zig, clang and Rust then assume 16 and may use NEON accesses with a `:128` alignment qualifier. Such an access to a slot at 8 mod 16 faults on the Pi, and also under qemu.
- This part makes every arm32 frame 16-aligned in its prologue, so Roc's layout is true on the stack too.
- Output for x86_64, aarch64 and wasm32 does not change. arm32 output changes in every prologue and epilogue.

## Problem

- **The prologue** (`src/backend/dev/FrameBuilder.zig`, `emitPrologueArm32`):
  - It emits `push {fp, lr}; mov fp, sp; sub sp, sp, #alloc`.
  - Its comment: "fp is 8-aligned at entry (AAPCS32)".
- **The slots** (`src/backend/dev/arm32/CodeGen.zig`, `allocStack`):
  - A slot larger than 8 bytes is aligned to 16, as an offset from fp.
  - With fp at 8 mod 16, every such slot is at 8 mod 16.
- **Who assumes 16** after part 22:
  - The builtins, through `RocDec` (`src/builtins/dec.zig`).
  - Hosts built from the generated glue (Zig, C and Rust).
  - Where Roc passes one of its slots to them: a result pointer (sret) for a returned Dec or a record holding one, and pointers to Dec values.
- **What faults:** ARMv7 raises an alignment fault for a NEON access whose `:128` qualifier the address does not meet, whatever the SCTLR.A setting.

### Breakages you can run

Commit `05951a6a30` plus part 22's diff. Run from the part 22 worktree.

- **qemu enforces the qualifier.** A 9-line C program that does `vld1.64 {d16-d17}, [r :128]` at an address 8 mod 16:
  - `zig cc -target arm-linux-musleabihf -mcpu=cortex_a9 -O1 al128.c -o al128`
  - `qemu-arm-static -cpu cortex-a9 ./al128`
  - Output: `qemu: uncaught target signal 7 (Bus error)`.
- **Zig emits the qualifier for a 16-aligned `RocDec`** (measured by part 22's review):
  - A Zig function returning a `RocDec` copied from memory stores it with `vst1.64 {d16-d17}, [r0 :128]` when `RocDec` is `align(16)`, and with plain `[r0]` without it.
- **Not yet reproduced from Roc.** A Dec program with recursion at several depths runs correctly under qemu. Its binary has no `:128` access in the Dec builtins: they return results from core registers.
  - The first step of this part writes the reproducer: a hosted function in a test platform that returns a record of Decs copied from memory, called at frame depths of both parities.

## What this enables

- Part 22 (the glue) can rely on Roc's 16-byte alignment. Follows directly.
- Any later builtin or host code that copies 16-aligned values works on arm32 without auditing the code Zig, clang or Rust emit. Follows directly.
- A 16-aligned sp at every call from Roc, which some host code can use for spills. Possible later, not planned.

## Background

- **AAPCS32:** sp is 8-aligned at every public interface. A composite aligned to more than 8 is passed as if 8-aligned, so passing is unaffected.
- **x86_64 and aarch64 do not have the problem:**
  - x86_64 SysV: rsp is 16-aligned at a call, so rbp is 16-aligned after `push rbp`. Win64 is the same.
  - aarch64: sp is always 16-aligned.
- **aarch64 already keeps a separate base register for incoming stack arguments** (`caller_stack_arg_base_reg` in `FrameBuilder`, `callerStackArgBaseReg` in `src/backend/dev/LirCodeGen.zig`), because its fp does not sit at a fixed distance from them. arm32 can reuse that mechanism.
- **Incoming stack arguments on arm32** are at `fp + 8` (`INCOMING_STACK_ARG_BASE_OFFSET`). 13 sites in `LirCodeGen.zig` use that offset, including the frame-replacing (tail) call, which writes the callee's arguments over this procedure's own argument block.
- **Slot alignment from size:** `allocStack` aligns any slot larger than 8 bytes to 16. That is upstream's x86_64 rule too, so this part keeps it. It means a 12-byte `RocStr` slot is 16-aligned as well.

## Discussion

- **Acceptable upstream.** The prologue change stays inside the arm32 branch of `FrameBuilder` and the arm32 cases of `LirCodeGen`. It changes no other target.
- **AGENTS.md:** no workarounds. The fix makes the layout true instead of making callers avoid 16-aligned types. No release-build checks are added.
- **Before part 22.** Part 22's builtins change is what makes the fault possible, so this part lands first and part 22 stacks on it.
- **Review size:** about 150 to 250 lines, most of it tests.

### Alternatives considered

- **Lower Roc's alignment for these types to 8 on 32-bit Arm.** Rejected because the layout store treats alignment as target-independent, and the glue, builtins and every backend would need a target-dependent case. It is much larger, and part 22 was designed around the opposite choice.
- **Keep the builtins' `RocDec` 8-aligned on arm32.** Rejected because the generated glue would still be 16-aligned, and the hosts have the same problem.

## Decisions

### D1. How to make the frames 16-aligned

- **Status:** Accepted (2026-12-09)
- **Context:**
  - fp is 8 below the entry sp, and the entry sp is only 8-aligned.
  - Locals are addressed from fp, so fp has to be 16-aligned, or the locals need another base.
- **Alternatives:**
  1. **Realign before the frame record, keep fp as the base**
     - What: at entry, `mov ip, sp; bic sp, ip, #15; str ip, [sp, #-8]!; push {fp, lr}; mov fp, sp`.
       - fp is then 16-aligned, and `[fp]` is still the standard `{fp, lr}` frame record.
       - The entry sp is saved at `[fp, #8]`.
     - Incoming stack arguments are read through a base register loaded from `[fp, #8]`, reusing aarch64's `caller_stack_arg_base_reg`.
     - The epilogue: `mov sp, fp; pop {fp, lr}; ldr sp, [sp]`, then return as today.
     - Cost: 3 more instructions per prologue and 1 per epilogue. The 13 incoming-argument sites and the frame-replacing call change on arm32.
     - Benefit: locals and every slot offset stay as they are. One extra register is used only by procedures with stack arguments. Debuggers still walk the fp chain.
  2. **Keep fp, add an aligned base register for locals** (what LLVM does)
     - What: realign sp after the frame is allocated, and address every local from sp or a reserved base register.
     - Cost: every local access changes. One of r4–r10 is lost to allocation in every procedure.
     - Benefit: incoming arguments stay at `fp + 8`.
  3. **Keep sp 16-aligned inside Roc, realign only where foreign code enters**
     - What: every Roc frame becomes a multiple of 16, and only entry points called from host or builtin code realign.
     - Cost: every way foreign code can enter Roc has to be found and handled: provided functions, callbacks passed to builtins, erased callables. Missing one gives the same fault, rarely.
     - Benefit: no realignment in Roc-to-Roc calls.
- **Recommendation:** Alternative 1.
- **Consequences:** a few instructions per call on arm32. The dev backend is for fast compiles, not fast code, so this is acceptable.
- **Changed since (2026-12-21):** the code has no base register for incoming
  arguments. "Found while implementing" below describes what it does.

### D2. Which frames realign

- **Status:** Accepted (2026-12-09)
- **Context:**
  - Only frames with a slot larger than 8 bytes need it.
  - The set is known when the prologue is emitted, because the prologue is emitted after the body.
- **Alternatives:**
  1. **Every arm32 frame**
     - Cost: the extra instructions in every procedure.
     - Benefit: one frame shape to test and reason about. The incoming-argument base works the same way everywhere.
  2. **Only frames with a 16-aligned slot**
     - Cost: two frame shapes, and both need tests, including frame-replacing calls between them.
     - Benefit: smaller code for small procedures.
- **Recommendation:** Alternative 1. Fewer shapes means fewer ways to get the tail call wrong.
- **Consequences:** every arm32 snapshot whose output includes a prologue changes.

## Risks

### R1. The frame-replacing call gets the argument block wrong

- **Likelihood:** Medium
- **Impact:** High
- **How we'd notice:** the eval corpus's tail-call cases and the fx call-shape battery under qemu.
- **Mitigation:** a test that tail-calls between procedures with different stack-argument sizes, entered at both stack parities.
- **If it happens:** fix it before part 22 rebases onto this part.

### R2. Something reads incoming arguments through fp directly

- **Likelihood:** Low
- **Impact:** High
- **How we'd notice:** the call-shape battery passes stack arguments of every kind.
- **Mitigation:** route every incoming-argument access through `callerStackArgBaseReg`, and grep for `INCOMING_STACK_ARG_BASE_OFFSET` uses that do not.
- **If it happens:** fix it in the same branch.

### R3. Snapshot churn hides a real change

- **Likelihood:** Medium
- **Impact:** Low
- **How we'd notice:** review of the regenerated arm32 snapshots.
- **Mitigation:** check that the regenerated arm32 snapshots change only in prologues, epilogues and incoming-argument reads.

## Testing

- **The reproducer** from Breakages: a hosted function returning a record of Decs copied from memory, called at both stack parities. It fails with SIGBUS before this part and passes after.
  - Built on part 22's diff, because it needs a 16-aligned `RocDec` in the host.
  - On this part's own branch, a test asserts instead that every 16-aligned slot's address is 0 mod 16 at both parities.
- **Unit tests:** the arm32 prologue and epilogue byte sequences in `FrameBuilder`.
- **The arm32 eval corpus, the fx tests and the linked tests under qemu.**
- **The snapshot tests,** with the arm32 snapshots regenerated in the commit that changes the output.
- **The other targets:** their snapshots must not change.

## Recommendation

- D1: alternative 1. D2: alternative 1.
- Commits, each building and passing on its own:
  1. Read incoming stack arguments on arm32 through a base register. Output unchanged except for the register used.
  2. Realign every arm32 frame to 16 bytes, with the test that 16-aligned slots are 16-aligned at both stack parities, and the regenerated arm32 snapshots.
- Then part 22 (the glue) rebases onto this branch, and its review fixes go in as planned.

## Found while implementing (2026-12-09)

- **No base register for the incoming arguments.** Each read loads the saved entry sp from `[fp, #8]` into the register it reads into, then reads through it.
  - Why: aarch64's base register is claimed the first time it is used, which can be after the allocator has handed it out. A load per read avoids that, and no register is taken from allocation.
  - Cost: one more load per stack-argument read. Only procedures with more arguments than registers have any.
- **The frame-replacing call's exit** reads the saved fp, lr and entry sp before the argument block can move over them. It pushes r0 with fp and lr, and uses r0 for the block's base.
- **The prologue** is `mov ip, sp; bic sp, ip, #15; sub sp, sp, #8; str ip, [sp]; push {fp, lr}; mov fp, sp`. `[fp]` is still the standard `{fp, lr}` frame record.
- **The epilogue** is `mov sp, fp; pop {fp, lr}; ldr sp, [sp]; bx lr`, plus the argument-block pop where there is one.
- **The reproducer,** a hosted function in the fx platform:
  - It returns a Dec record. On arm32 the host takes the hidden result pointer as an argument and reports whether it is 16-aligned.
  - `test/fx/stack_alignment.roc` calls it at several depths. With the old frames, 3 of the 6 calls report a misaligned slot. With the new ones, none do.
  - The fx tests are only cross-built for arm32 in CI, so the arm32 lane gets a step that runs this one under qemu.
- **Two commits instead of the planned split.** The incoming-argument reads need the saved entry sp, so they cannot land before the prologue change.
  1. The frame change, with its unit tests and the one changed snapshot hash.
  2. The test, the fx host function and the CI step.

## Results (2026-12-09)

- **Backend unit tests:** 1024 pass, 2 skipped.
- **Stack alignment test under qemu:** all 6 calls aligned. With the old backend, 3 of 6 were misaligned.
- **fx call-shape battery on arm32:** correct, including stack arguments.
- **arm32 linked tests:** 66 pass.
- **arm32 eval corpus under qemu:** 2681 pass, 0 fail, 0 crash, 57 skipped.
- **Snapshots:** only the arm32 code hash of `dev_object_float_math` changed. Every other target's hash is unchanged.
- **Native run of the new fx test:** passes with the interpreter and the dev backend.
- **Tidy, `zig fmt`, label scan:** clean.

