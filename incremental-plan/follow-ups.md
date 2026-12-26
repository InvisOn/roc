# Follow-up work after the arm32 PR

Written 2026-12-26. One list of what is left to do after upstream PR 14096,
gathered from the README, `HANDOFF.md`, the RFCs and the reviews.

- Nothing here is part of PR 14096, and nothing here blocks it.
- None of it starts without the owner's OK. The PR's review comes first.
- Limits of the PR itself: [limitations.md](limitations.md).
- "Local only" means the work is not on GitHub.

## Work that already has code

1. **`--opt=size` and `--opt=speed` for arm32, with LLVM**
   - Today: both are refused for arm32. `dev` is the only level.
   - Code: branch `arm32-llvm-follow-up` at `ff7a8b9f81`, 3 commits. Local
     only, not built or tested.
   - Its base is an older version of the PR, on upstream `d1a3d3376b`.
   - Next: move the 3 commits onto the current PR, then build and test.
   - Known risk: LLVM has no stack probes for 32-bit Arm Linux. A stack
     overflow in a function with a large frame can write past the guard page.
   - Plan: [rfcs/arm32-cross-compilation.md](rfcs/arm32-cross-compilation.md).
2. **wasm eval tests on a 32-bit host (bytebox)**
   - Today: an arm32 `roc` runs the eval tests without the wasm backend.
   - bytebox: 5 commits, `cb01053937`, tested. Local only.
   - Roc: 1 commit, `35baa695af`, never compiled. Local only.
   - Not decided: where the bytebox commits go. Roc pins another
     maintainer's fork.
   - Next: decide that, then move the Roc commit onto the current PR.
   - Plan: [rfcs/bytebox-32-bit-hosts.md](rfcs/bytebox-32-bit-hosts.md).
3. **`arm32linux` as the native target on a glibc system**
   - Today: a musl `roc` picks `arm32musl` there, as on x86_64 and aarch64.
   - Code: `507db9852a` picked glibc on arm32 only. The owner reverted it.
   - What it really needs: a `roc` linked with glibc, which needs an LLVM
     bundle for glibc on 32-bit Arm.

## Planned, not started

4. **Cortex-M, in two goals**
   - Thumb-2 on ARMv7-M: Cortex-M3, M4 and M7.
   - ARMv6-M: Cortex-M0, M0+ and M1. A goal of its own, because its
     instructions run on nearly every 32-bit Arm chip.
   - Not decided: which comes first.
   - Each needs a planning doc, a freestanding target and a Thumb encoder.
   - **Check first:** upstream PR 15011, opened 2026-12-26 by someone else. It
     adds targets for ARMv6-M (Cortex-M0+), Cortex-M33 and a RISC-V chip.
     They use LLVM only, at `--opt=size` and `--opt=speed`.
   - What it leaves for us, if it merges: `dev` builds, and Cortex-M3, M4 and
     M7.
   - Notes: "Open decisions" in [HANDOFF.md](HANDOFF.md),
     [cortex-m-testing-platforms.md](cortex-m-testing-platforms.md) and
     [thumb-plan-review.md](thumb-plan-review.md).
5. **Run the arm32 cases in the CLI test runner**
   - Today: `--cross-target=arm32musl` builds the `test/fx` and
     `test/fx-open` programs. Three `test/fx` programs run in CI.
   - Next: a run step under qemu that checks each case's output.
   - It also gives CI a way to run an arm32 `roc check`.
   - Plan: "The sequence" in [README.md](README.md).
6. **Unit images for arm32**
   - Would make dev builds of large programs faster. Not measured.
   - Plan: "After 20: possible later items" in [README.md](README.md).

## Docs and announcement

7. **Say which boards work, in the online docs and a post**
   - ARMv6 boards (Raspberry Pi 1 and Zero) are not supported. Decided
     2026-12-13.
   - Checklist:
     [after-current-work-armv6-docs.md](after-current-work-armv6-docs.md).
8. **A short guide to arm32**
   - What works, how to build and run, and which platforms and packages were
     tested. After the testing is finished.

## Testing still open

9. **What the testing plan still lists**
   - The community packages on both Raspberry Pis.
   - More community platforms on both Raspberry Pis.
   - See "Definition of done" in [testing-plan.md](testing-plan.md).

## Small clean-ups

10. **`R_ARM_REL32` in the link check**
    - `ci/arm32_link_smoke.zig` says it uses every relocation kind the dev
      backend emits. It leaves this one out.
11. **Shared code in the ABI rules**
    - `src/layout/abi/arm32.zig` has its own copies of `countVectors` and
      `countFloats` from `aarch64.zig`.
12. **Shared setup in three tests**
    - The three "saves vector locals" tests in
      `src/backend/dev/LirCodeGen.zig` repeat the same setup.

## Waiting on others

13. **Zig passes some arguments wrongly on 32-bit Arm** (Zig issue 37018)
    - The Zig glue refuses those functions until Zig fixes it.
14. **Rust has no stable NEON types on 32-bit Arm** (Rust issue 111800)
    - The Rust glue refuses SIMD vectors until it does.

## Problems in upstream's own code

These are not arm32 work. The drafts are in
[../upstream-issue-drafts/](../upstream-issue-drafts/README.md). One has no
draft yet:

15. **Rounded vector shift on x86_64 and aarch64**
    - Found by reading on 2026-12-07, no failing program yet. The code is
      the same on upstream `8cff64c759`.
    - `generateSimdRoundedShift` takes temporary registers after a branch. If
      all are in use, it saves a local on that path only, but records it as
      saved on every path.
    - Next: write a program that shows it, then a draft.
