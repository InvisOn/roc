# Part 18: NEON SIMD

- **Now (2026-12-22):**
  - Implemented. It ships in the single arm32 PR: rebased tip
    `831cf1bfae` (local branch `arm32-r7-fix`), for fork branch
    `arm32-ARMv7-A`. That is fork PR 79 and upstream draft PR 14096.
  - The PR is 150 commits on upstream `c77e6c6827`.
  - The PR is dev backend only. On arm32, `roc build` uses `dev` by
    default, and `--opt=size`, `--opt=speed` and `--fuzz` are refused.
    LLVM support for arm32 is the follow-up branch `arm32-llvm-follow-up`.
  - Fork PR 30 and its restacks 51 and 72 are superseded by PR 79. The
    branches, worktrees and hashes below are from the first stack.
- **Status:** Done (fork PR 30, 2026-12-07)
- **Scope:** Branch
- **Plan row:** 18
- **Branch:** `arm32/simd`
- **Fork PR:** [#30](https://github.com/InvisOn/roc/pull/30)
- **Parent:** none
- **Base:** `arm32/host-runtime` (`12ae3ae10c`, fork PR 29)
- **Head:** `7e06de99fa`

## Abstract

- arm32 compiles every procedure that holds a SIMD vector to a trap, and refuses a program that reaches one with `error.UnsupportedSimd`.
- This part lowers all 56 SIMD operations to NEON, removes the trap and the refusal, and adds the NEON encoder emitters that part 4 left out.
- The reference branch already lowers all 56 for arm32. This part ports that code onto today's driver.
- It starts with the N-112 fix (decided 2026-12-06).
- Nothing should change on x86_64 or aarch64. The oracle and their existing SIMD tests will show that.

## Problem

- **The trap.** `vector_procs` marks each procedure that holds a vector. `generateProc` emits only a trap for it, and the object compiler refuses a program that keeps one (`error.UnsupportedSimd`, 9 uses).
- **The lowering.** `generateSimd` is `unreachable` on arm32. The aarch64 arms encode their NEON instructions as raw A64 words in the shared driver, so none of them carries over: A32 NEON encodings are entirely different.
- **The encoder.** `arm32/Emit.zig` has only `vmovQ`, `vld1Q` and `vst1Q` of NEON (part 4, D7). The reference has 21 more emitters, with their operation enums and oracle entries.
- **Already in place:** the register model. q8 to q15 (d16 to d30) are vector-only temporaries handed out by `allocVector`, and the driver saves vector locals through `emitStoreStackV128` (part 6).
- **The shared bug N-112:** generated code can read a vector local from a stack slot nothing wrote. Decided 2026-12-06: fixed in this part's first commit.

## What the reference has

- **Driver:** about 720 lines of arm32 NEON lowering (`emitBasicSimdVectorNeon`, `generateSimd*Neon`, and helpers such as `neonQ` and `emitNeonGt64`), plus about 46 dispatch arms.
- **Encoder:** 21 emitters, one per NEON encoding family and register shape (`neonThreeSameQ`, `neonTwoMiscQ`, `neonShiftRightQ`, `vtbl`, `vextQ`, `vdupQFromCore` and others), and 147 oracle entries.
- **Testing:** an arm32 lane in `ci/check_simd_codegen.sh`. It builds the self-checking corpus `test/simd/differential.roc` with `--opt=dev --target=arm32musl`, checks the disassembly for five NEON instructions, and runs it under qemu. The corpus prints "PASS simd differential" only if every operation matches its reference implementation.
- **Its base** is upstream `bad769be8e` (2026-10-27). The driver has had 147 commits since. None is about SIMD by subject, but the code around the arms has moved.

## Size

- About 1,300 to 1,600 lines in all:
  - the N-112 fix: 49 lines (9 of fix, 40 of test)
  - the encoder: about 500 lines with the oracle entries
  - the driver: about 750 lines
  - removing the trap and the refusal: a net removal
  - tests and CI
- That is in the range of earlier parts (part 10b: 1,781 lines).

## Decisions

### D1. Where the code comes from

- **Status:** Accepted (owner, 2026-12-06)
- **Context:** the reference lowers every operation and passed its corpus under qemu and on a Pi. Today's driver has moved since.
- **Alternatives:**
  1. **Port the reference** onto today's driver, operation by operation, adapting each to today's code around it.
     - Cost: each port has to be checked against today's driver, not copied.
     - Benefit: code that already passed the full corpus on real hardware. Much less new design.
  2. **Write the lowering afresh** from the aarch64 arms.
     - Cost: about twice the work, and every instruction choice made again.
     - Benefit: no inherited choices.
- **Recommendation:** 1.
- **Outcome:** alternative 1.
- **Changed since (2026-12-21):**
  - The NEON lowering now sits in the arm32 arms of the shared `switch
    (isa)` code in `src/backend/dev/LirCodeGen.zig`. The separate
    `generateSimd...Neon` functions are gone.
  - Some helpers remain, such as `emitBasicSimdVectorNeon` and
    `emitSimdClmulNeon`.

### D2. How the part is split

- **Status:** Accepted (owner, 2026-12-06)
- **Context:** the plan said "several PRs, by operation family", so each could take eval cases off a known-failure list. There is no such list any more (part 17), and the eval runner can't reach the arm32 dev backend before part 19.
- **Alternatives:**
  1. **One PR, with commits by family.** The trap stays on every vector procedure until the last commit removes it.
     - Commits: the N-112 fix; the encoder emitters and their oracle entries; the lowering in three or four commits (lanes and moves; arithmetic, logic and compares; shifts, widening, narrowing and multiplies; shuffles, table lookups, bitmasks and sums); removing the trap with the tests.
     - Cost: one large review (about 1,300 to 1,600 lines).
     - Benefit: no temporary code. Each commit still reads alone.
  2. **Several PRs by family, each lifting the trap for its own operations.**
     - Cost: the trap becomes per operation, through an explicit table of which operations arm32 lowers. That table is written for this part and deleted at its end. More PRs and more rebasing.
     - Benefit: smaller reviews, and each family is usable as it lands.
  3. **Two PRs:** the N-112 fix and the encoder first, then the lowering with the trap removal.
     - Cost: the encoder lands with no user for one PR (part 4's D7 avoided that).
     - Benefit: the encoder, with its oracle, is reviewed on its own.
- **Recommendation:** 1.
- **Outcome:** alternative 1.

### D3. How the part is tested

- **Status:** Accepted (owner, 2026-12-06) (amends the 2026-12-06 decision)
- **Context:** the decision of 2026-12-06 tests part 18 with object-mode unit tests, plus new SIMD programs in the arm32 linked tests and fx tests under qemu, each compared with x86_64's output. The repository already has `test/simd/differential.roc`, a self-checking corpus of every operation, which the reference ran for arm32 under qemu.
- **Alternatives:**
  1. **As decided:** write new SIMD programs for the linked tests and fx tests.
     - Cost: new programs to write, covering fewer operations than the corpus.
     - Benefit: follows the plan as it stands.
  2. **The differential corpus instead of new programs:** build it for arm32musl with the dev backend and run it under qemu in the optional arm32 CI job. Keep the object-mode unit tests and the encoder's oracle entries.
     - Cost: the arm32 CI job gets one more step.
     - Benefit: every operation is checked on arm32 against its reference implementation, with no new programs to write.
  3. **Both.**
     - Cost: the most work.
     - Benefit: the most coverage, though the new programs add little the corpus doesn't.
- **Recommendation:** 2.
- **Outcome:** alternative 2.

### D4. Where the corpus runs in CI

- **Status:** Accepted (owner, 2026-12-06)
- **Context:** the reference added its arm32 lane to `ci/check_simd_codegen.sh`, which `run-check-simd-codegen` runs in the required MiniCI on Linux x86_64. arm32 lanes are optional until part 20.
- **Alternatives:**
  1. **The optional arm32 job** in `ci_cross_compile.yml`, beside the eval corpus from part 17.
     - Cost: the check lives apart from the other SIMD checks.
     - Benefit: an arm32 failure doesn't fail the required CI before part 20.
  2. **`ci/check_simd_codegen.sh`, as the reference did.**
     - Cost: an arm32 failure fails the required CI. The reference also skipped the qemu run quietly when qemu was missing.
     - Benefit: all SIMD checks in one place.
- **Recommendation:** 1. Part 20 can move it when the lane becomes required.
- **Outcome:** alternative 1.
- **Changed since (2026-12-22):** the corpus runs in MiniCI on every pull
  request, through `ci/check_arm32_programs.sh` in the `linux-arm32` shard.
  It is still not in `ci/check_simd_codegen.sh`.

### D5. Storing vector results (N-126)

- **Status:** Accepted (owner, 2026-12-06)
- **Context:** N-126 (2026-11-30) says part 18 adds and tests its own code for storing vector results on arm32. Part 14 tested that a program returning a vector gets the SIMD error. That test changes once the refusal goes.
- **Alternatives:**
  1. **Port the reference's result storage, and change part 14's test** to run a program that returns a vector and check its value under qemu.
     - Cost: small.
     - Benefit: N-126 is met by a test that exercises the stored result.
- **Recommendation:** 1. Where the reference stores vector results is confirmed while porting it.
- **Outcome:** alternative 1.

### D6. The N-112 fix comes first

- **Status:** Accepted (owner, 2026-12-06)
- **Outcome:** the fix is part 18's first commit, self-contained with its own test, so it can move to its own PR if upstream or a reviewer wants it. It is written and tested.

## What the port found (2026-12-07)

- **The size:** about +1,770/−580 in 17 files, above the estimate.
  - The encoder with its oracle entries: about 770 lines.
  - The driver lowering: about 840 lines.
  - Removing the trap: about +110/−470. It deletes `vector_procs.zig` and unwraps `generateProc`'s trap branch, which reindents it.
- **Two shared-driver bugs at a 4-byte word.** The corpus found both, and commit 2 fixes them.
  - Vector temporaries came from the scalar float pool. They now come from `allocVector`.
  - `argWordCount` gave a vector 2 words. It's now `16 / target_ptr_size`.
- **The encoder was trimmed** to what the lowering uses (owner, 2026-12-06).
  - 16 emitters instead of the reference's 21.
  - 79 NEON oracle entries instead of 144.
- **Today's helpers replace the reference's** where today already has one: `ensureCheckedIndexInGeneralReg` for indexes, `wide64IntOnStack` for 64-bit splats, and `prepareWide64Arg` for builtin calls.
- **The split:** 8 commits, as D2 planned, plus one for the driver fixes (owner, 2026-12-07).
  1. the N-112 fix
  2. the two driver fixes
  3. the encoder
  4. to 7. the lowering, by family
  8. removing the trap, with the tests and CI
  - Commits 4 to 6 aren't compiled for arm32 until commit 7 removes the wrapper that kept the generators uncompiled there.
- **D5's test** is two linked cases, written as expressions so they run at run time. As module constants, the compiler evaluated them at compile time, and the object held no NEON.
- **N-112 covers arm32's checked remainder and modulo too.** Every conditional crash goes through `emitCrashOnCond`. The other crash sites don't continue past the crash.
- **`UnitPieces.format_version` goes to 10**, not back to 8, so caches written at 9 are refused rather than misread.

## Risks

- **Today's driver has moved since the reference's base.** Mitigation: port each operation by reading today's aarch64 arm next to the reference's arm32 arm, and let the corpus check the result.
- **The corpus can only run under qemu here.** Mitigation: the testing plan after part 20 includes Pi 3 and Pi 5 runs.
- **NEON lacks some A64 operations** (an across-lane add, a 128-bit table lookup in one instruction, 64-bit lane compares). The reference builds them from several instructions. Mitigation: the corpus covers each.
