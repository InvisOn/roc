# Incremental Plan: landing the arm32 dev backend upstream

Written 2026-10-22. This is how the arm32 work goes to roc-lang/roc.

> **▶ Now (2026-12-26): the arm32 work is upstream PR 14096, open and ready
> for review.** Nobody has reviewed it yet.
> - **Branch:** `arm32-ARMv7-A` on the fork, at `7b22a23dff`: 159 signed
>   commits on upstream `db3240967f`, about 33,090 lines added and 4,070
>   removed. Fork PR #79 is the same branch.
> - **What it does, what doesn't work and how it was tested:** the PR's
>   description. The limits are also in [limitations.md](limitations.md).
> - **Newest change:** the rebase onto `db3240967f`, and a fix for
>   `Dec.abs_diff`, which returned a negative number on arm32 when the
>   difference doesn't fit in a `Dec`. It crashes now, as on other targets.
> - **Tests at `7b22a23dff`:** the arm32 eval and unit tests pass under
>   qemu, and all of upstream's CI passes on Linux, macOS and Windows, with
>   its five arm32 jobs.
> - **On a Raspberry Pi 3 and a Raspberry Pi 5, at `7b22a23dff`:** every
>   suite run passes, with the same counts as under qemu. The linked and
>   SIMD tests last ran there at `ace0761456`.
> - **▶ Next:** update the PR description (base, commit count, test results),
>   then answer the review.
> - **Watch:** upstream PR 15011, by someone else, adds microcontroller
>   targets (32-bit Arm and RISC-V). It conflicts with ours in 17 files, 11
>   of them snapshots. Whichever merges second needs a rebase.
> - **Follow-up work, after the PR:** [follow-ups.md](follow-ups.md).
> - **Rebasing:** only when a reviewer asks, when the PR conflicts, or when
>   it is about to merge.
> - **Parked:** building every commit once (owner, 2026-12-20).
> - **Optional:** the section 4 ultrareviews of
>   [review-plan.md](review-plan.md); the owner starts those.
> - **Older stacks, superseded and closed:** stack 78 (`arm32-v3/*`, PRs
>   #58-#77), stack 57 (`arm32-v2/*`, PRs #37-#56) and stack 32 (`arm32/*`,
>   PRs #13-#36).
> - **CI:** the fork's own GitHub CI doesn't run. Upstream's CI tests every
>   push to the PR.

**Changed 2026-11-22:** parts 1 to 3 go upstream on their own (upstream PR
12983). Parts 4 to 20 do not go upstream one by one. Each is a branch with
its own fork PR, stacked: part 4's PR targets the integration branch
`arm32-dev-backend` (until 2026-12-08, `isa-word-size`), part 5's targets
part 4's branch, and so on. Each is reviewed and tested there.
When all of them pass, they are collapsed into one branch from upstream
`main` that keeps every part's commits in order, and that branch is the
one upstream PR for the arm32 backend (about 15,000 lines). See "How each
PR is made". The sections below still describe the parts; where they say
a part is its own upstream PR, read "its own fork PR".
**Note 2026-12-21:** this is done. PR 12983 is merged, and the collapsed
branch is `arm32-ARMv7-A` (fork PR #79, upstream PR 14096). It was opened
upstream as a draft on 2026-12-21 and marked ready for review on 2026-12-23.

Stepwise Rebuild (`stepwise-rebuild/`) stays as it is. It is how I learn
the backend by building it. This plan is how the work lands upstream. The
two fit together: a Stepwise Rebuild step can be the work behind one of
these pull requests.

Where things stand and what to do next: the box at the top. How to set up another
machine, and the open reminders: `HANDOFF.md`. The tools it uses are in `tools/`. Each branch and step gets
a planning doc made from `templates/rfc.md`. Everything for one branch is
in its own directory, `rfcs/part-<NN>-<branch>/`: the branch doc
`<branch>-rfc.md` (the branch name with `/` written as `-`), its step docs,
and the write-ups of finished steps.

The planning docs for parts 1 to 3 (`rfcs/part-01-dispatch-isa/` and
`rfcs/part-02-03-word-size/`) were removed on 2026-12-21, after that work
merged upstream. Read them at commit `e98aa36c7a`, for example with
`git show e98aa36c7a:incremental-plan/<path>`.

## Why incremental

- **Review size.** The reference adds about 23,000 lines (127 files). No
  maintainer can review that at once. Pieces of 300 to 2,000 lines can be.
- **Upstream moves fast.** 215 commits landed in two days in the week of 2026-10-19. A big
  branch rots while it waits. A small PR is reviewed and merged before it
  conflicts.
- **Value early.** The first pull requests help upstream even if arm32
  never ships: bug fixes, a word-size-neutral driver, better tools.
- **Each step can be stopped.** If the maintainers say no to arm32 at some
  point, everything merged before that still stands on its own.

## Rules for every pull request

- **Proposed first, by me.** Nothing goes upstream without my say-so.
  Claude drafts, I decide and post.
- **Small and alone.** One topic per PR. It builds and passes minici on its
  own, on current upstream `main`.
- **64-bit output unchanged** unless the PR says otherwise. Every PR that
  touches the shared driver includes the relative oracle result: x86_64 and
  aarch64 object bytes identical before and after.
- **Upstream's style wins.** Where upstream does something one way, the PR
  does it that way. The rules in upstream's `AGENTS.md` and `design.md`
  apply, for example a same-line reason on every `unreachable`.
- **State the cost.** Each PR description says what it changes in shared
  code, what it adds to CI time, and what maintainers will have to keep
  working.
- **No unverifiable binaries.** The C runtime files arm32 programs link
  against are built from the pinned Zig, not committed (see part 15). If
  the maintainers want them committed, they must be byte-reproducible and
  checked in CI. The Zig ABI workaround is named where it appears.
- **Test commands in every PR.** Each description ends with a "How to
  test" section: copy-paste commands run from the repository root, and what
  their output should be.
- **One PR open at a time**, so review effort goes to one thing and nothing
  waits on a stack of unmerged work.
- Commits: signed, no Co-Authored-By or Claude-Session line, no upstream
  `#NNNN` or roc-lang links in commit messages or files.

## The sequence

Sizes are hand-written lines from the verified reference diff
(`git diff 73df27a5bb e0fa273ebf`), without our `projects/` notes, which
stay out of upstream. They will change as upstream moves.

| # | Pull request | Where it sits | Size | Changes 64-bit output? | RFC | Fork PR | Branch |
|---|---|---|---|---|---|---|---|
| 0 | Proposal to the maintainers (no code) | none | none | no | none | none | none |
| 1–3 | **One PR, the shared driver for any backend:** architecture dispatch (`isa.zig`, `switch (isa)`), driver register seams, and the driver's word size (`word`, `target_ptr_size`, the 64-bit width names). With the instruction cache flush (draft 03). Which host word-size drafts (07, 12) stay in it is under review | dev backend: shared driver (`LirCodeGen`, `FrameBuilder`, `CallingConvention`) | not measured; the 2,000-line limit does not apply (see below) | no | [1](https://github.com/InvisOn/roc/blob/e98aa36c7a/incremental-plan/rfcs/part-01-dispatch-isa/dispatch-isa-rfc.md), [2–3](https://github.com/InvisOn/roc/blob/e98aa36c7a/incremental-plan/rfcs/part-02-03-word-size/word-size-2-3-plan.md) | step 1: [#11](https://github.com/InvisOn/roc/pull/11), upstream 12740 (merged); the rest: [#12](https://github.com/InvisOn/roc/pull/12), upstream 12983 (merged 2026-12-04) | `isa-switch` (step 1), `isa-word-size` (the rest) |
| 4 | A32/VFP encoder and its assembler oracle | dev backend: instruction encoder | 2,896 (577 generated) | no | [4](rfcs/part-04-encoder/encoder-rfc.md) | [#13](https://github.com/InvisOn/roc/pull/13) | `arm32/encoder` |
| 5 | ELF32 objects, ARM relocations, 32-bit DWARF | output: object file | about 1,050 | no | [5](rfcs/part-05-objects/objects-rfc.md) | [#14](https://github.com/InvisOn/roc/pull/14) | `arm32/elf32-objects` |
| 6 | arm32 code generator, frames, register roles | dev backend: per-architecture code generator | 1,714 | no | [6](rfcs/part-06-codegen/codegen-rfc.md) | [#16](https://github.com/InvisOn/roc/pull/16) | `arm32/codegen` |
| 7 | AAPCS32 calling convention | dev backend: calls (C ABI, frames) | 1,348 | no | [7](rfcs/part-07-aapcs32/aapcs32-rfc.md) | [#17](https://github.com/InvisOn/roc/pull/17) | `arm32/aapcs32` |
| 8 | The arm32 driver's basic helpers: loads, stores, moves, internal calls and code references | dev backend: shared driver | 1,941 | no | [8](rfcs/part-08-14-wide-values/part-08-plumbing-rfc.md), [8–14](rfcs/part-08-14-wide-values/wide-values-rfc.md) | [#19](https://github.com/InvisOn/roc/pull/19) | `arm32/driver-plumbing` |
| 9 | 64-bit value helpers and integer arithmetic, including division | dev backend: shared driver | 1,781 | no | [9–10](rfcs/part-08-14-wide-values/part-09-10-wide64-rfc.md), [8–14](rfcs/part-08-14-wide-values/wide-values-rfc.md) | [#20](https://github.com/InvisOn/roc/pull/20) | `arm32/wide64` |
| 10 | Unary operations, bit counts, conversions and floats | dev backend: shared driver | 1,310 | no | [9–10](rfcs/part-08-14-wide-values/part-09-10-wide64-rfc.md), [8–14](rfcs/part-08-14-wide-values/wide-values-rfc.md) | [#21](https://github.com/InvisOn/roc/pull/21) | `arm32/unary-and-float-ops` |
| 11 | 128-bit values (I128, U128 and Dec) | dev backend: shared driver | 2,108 | no | [11–12](rfcs/part-08-14-wide-values/part-11-12-wide128-rfc.md), [8–14](rfcs/part-08-14-wide-values/wide-values-rfc.md) | [#22](https://github.com/InvisOn/roc/pull/22) | `arm32/wide128` |
| 12 | Hashing, call results and entry points | dev backend: shared driver | 1,000 | no | [11–12](rfcs/part-08-14-wide-values/part-11-12-wide128-rfc.md), [8–14](rfcs/part-08-14-wide-values/wide-values-rfc.md) | [#24](https://github.com/InvisOn/roc/pull/24) | `arm32/hashing-and-entry-points` |
| 13 | Collections, reference counting and dynamic values | dev backend: shared driver | 1,012 | no | [13](rfcs/part-08-14-wide-values/part-13-collections-rfc.md), [8–14](rfcs/part-08-14-wide-values/wide-values-rfc.md) | [#25](https://github.com/InvisOn/roc/pull/25) | `arm32/collections` |
| 14 | Turn arm32 on, with linked tests under qemu | dev backend: shared driver, and target selection | 1,591 | no | [14](rfcs/part-08-14-wide-values/part-14-turn-on-rfc.md), [8–14](rfcs/part-08-14-wide-values/wide-values-rfc.md) | [#26](https://github.com/InvisOn/roc/pull/26) | `arm32/turn-on` |
| 15 | arm32 targets, platforms, runtime files, CI lane | CLI target (start) and linking (end) | 729 | no | [15](rfcs/part-15-targets/targets-rfc.md) | [#27](https://github.com/InvisOn/roc/pull/27) | `arm32/targets` |
| 16 | The arm32 C ABI in the LLVM run shim, so `roc app.roc` runs on an arm32 host | LLVM backend: the run shim | 262, most of them tests | no | [16–19](rfcs/part-16-host/host-rfc.md) (D8) | [#28](https://github.com/InvisOn/roc/pull/28) | `arm32/run-shim` |
| 17 | arm32 host runtime: setjmp/longjmp, the evaluation stack, the interpreter's trampoline, wasm off on 32-bit hosts, the eval corpus on arm32 in CI | eval: host runtime | 591, about 180 of them tests | no | [16–19](rfcs/part-16-host/host-rfc.md) (D2 to D5, D7) | [#29](https://github.com/InvisOn/roc/pull/29) | `arm32/host-runtime` |
| 18 | NEON SIMD: every SIMD operation lowered on arm32, the NEON encoder families it uses, two driver fixes for a 4-byte word, the N-112 fix, the SIMD corpus on arm32 in CI | dev backend: shared driver and arm32 encoder | 1,781 added, 582 removed | no | [18](rfcs/part-18-simd/simd-rfc.md) | [#30](https://github.com/InvisOn/roc/pull/30) | `arm32/simd` |
| 19 | Switch arm32 hosts to native in-process evaluation: the splice stub, the loader learning 32-bit Arm ELF, the run image and shim on arm32, the `__aeabi` bindings, two arm32 codegen fixes the corpus found | eval: host code generation, relocatable loader | 718 added, 144 removed | no | [16–19](rfcs/part-16-host/host-rfc.md) (D1, D6, D9, D10) | [#31](https://github.com/InvisOn/roc/pull/31) | `arm32/switch` |
| 20 | Docs, the 2 arm32 linked-test module cases as expressions, and turning the CI lane from optional to required. Stacked on a fix PR (#33) for the known-tag-jump pass's memory, which crashed the eval corpus on arm32 | LIR (the fix); none (part 20) | 100 added, 30 removed; the fix 12 added, 2 removed | no | [20](rfcs/part-20-linked-runtime/arm32-linked-runtime-rfc.md) (linked tests) | [#34](https://github.com/InvisOn/roc/pull/34); fix [#33](https://github.com/InvisOn/roc/pull/33) | `arm32/docs`; fix `lir/known-tag-jump-scratch` |
| 21 | 16-aligned stack frames on 32-bit Arm: the prologue realigns sp, so the slots Roc gives Dec, I128, U128 and vectors are really 16-aligned, as host and builtin code will assume after part 22 | dev backend: arm32 frames | 247 added, 77 removed | no | [21](rfcs/part-21-frame-align/frame-align-rfc.md) | [#35](https://github.com/InvisOn/roc/pull/35) | `arm32/frame-align` |
| 22 | `roc glue` output for 32-bit Arm: Dec, I128, U128 and SIMD values 16-aligned in the Zig, C and Rust glue, a C 128-bit type where `__int128` is missing, and arm32 in the glue locks and runtime tests | glue | 853 added, 165 removed | no | [22](rfcs/part-22-glue/glue-rfc.md) | [#36](https://github.com/InvisOn/roc/pull/36) | `arm32/glue` |

**Note 2026-12-21:** the fork PRs in the table are the first stack. Fork
PR #79 supersedes them and carries every part's commits, plus later fixes.
All of them are closed. What was measured per part here is the first
stack's; the whole branch is upstream PR 14096.

The parts have been renumbered several times. **Since 2026-11-30, every PR
from part 4 on is its own part, with a plain number, in the order of the
work.** Parts 16 to 19 are fork PRs 28 to 31, and part 20 is fork PR 34. Part 18
(SIMD) may need several PRs. If it does, each one gets its own plain
number. The last Progress entry maps
the old numbers to these. Entries above it use the numbers of their time.

**Why parts 8 to 14 come first:** on a 4-byte word, the driver's 64-bit
places (about 470) are compile errors until these parts handle them. So no
arm32 program can be built before part 14. **Why targets, CI and the host
path come right after part 14:** part 14 turns arm32 on after a local qemu
test of linked objects (the wide-values RFC's D4), and only arm32 tests
running in CI keep guarding every site part 1 changed. The eval corpus on
arm32 needs the targets and CI lane (15) and running code in-process (16
and 17),
so they come right after part 14, and every later part lands with that
guard in place.
Until part 18 arrives, the lane runs with the NEON cases marked as known
failures. Two earlier parts folded into part 1 on 2026-10-24. One was a row
of separate upstream bug fixes: the drafts that matter to arm32 are now in
part 1, so the maintainers review them together with the change that needs
them, and the other drafts are not part of this plan. The other was the
first word-size part, which joined the architecture dispatch, so the
dispatch arrives together with the first change that needs it.

**Thumb (T32) is not in this plan.** 32-bit ARM has two instruction sets,
A32 and Thumb (T32); the plan generates A32 only, as the reference does.
Decided 2026-10-27, after Thumb was briefly added as parts 10 and 11 the
same day and then reviewed (`thumb-plan-review.md`): the reference's
shared driver uses A32 encodings directly (29 `ModImm` uses, 94 arm32
sites), so "Thumb designed in" would mean rewriting the reference's tested
parts; Thumb parts would delay the first CI-tested arm32 program; and a
dev backend gains little from Thumb, since every core that runs 32-bit code
runs A32 and release builds go through LLVM, which can emit Thumb. Thumb
comes back, if at all, as its own proposal with the Cortex-M track (see
HANDOFF's reminder). Three cheap hooks keep that door open (parts 4 and 6).

**Follow-up when the arm32 parts are done: Thumb-2 on ARMv7-M** (Cortex-M3,
M4 and M7; noted 2026-11-14). The owner wants it, and it is a follow-up,
not a change to this plan: doing it now would change the plan too much.
Start it after part 20, with its own planning doc. The questions it has to
answer are in HANDOFF's reminder "after Cortex-A, do Cortex-M".
ARMv6-M (Cortex-M0, M0+, M1) is a goal of its own since 2026-12-21, not an
extra on top of this one; which comes first is not decided. See HANDOFF's
reminder "ARMv6-M is a goal of its own".

**Follow-up PR after the arm32 parts: run arm32 cross cases in the CLI test
runner** (noted 2026-12-12). Today `--cross-target=arm32musl` cases only
build. The runner would gain a run phase for cross cases under
`qemu-arm-static -cpu cortex-a9`, with each case's expected output, so every
fx case runs on arm32 locally and in CI. Until then, single arm32 run checks
are CI steps in `ci_cross_compile.yml` (SIMD corpus, stack alignment, the
hosted greeting). The owner chose this as a follow-up PR, not part of the
plan.

Parts 1, 2 and 3 together are the biggest change to upstream's own code. In
the reference they are about 5,400 added and 2,800 removed lines in
`LirCodeGen.zig`, plus about 1,000 in the x86_64 and aarch64 code
generators. They were first split in three. On current upstream they are
smaller, because upstream did much of the offset work itself and deleted
code the reference changed: with fold steps 1 to 6 done, `dispatch/isa` is
+1,068/−804 lines over 23 files (`LirCodeGen.zig` +910/−757). Re-measure
when the PR is cut.

**Decided 2026-10-28: parts 1, 2 and 3 are one PR.** None of it is specific
to 32-bit ARM: every backend built on the shared driver (`LirCodeGen`,
`FrameBuilder`, `CallingConvention`) uses it, so it must be good for all
backends, and it is reviewed as one change. Its size is accepted; the
2,000-line limit does not apply to it. Step 1 went upstream on its own
(branch `isa-switch`, fork #11, upstream PR 12740). The rest is built on
branch `isa-word-size` (worktree `.workspaces/pr-isa-word-size`), cut from
upstream `main` at `f7bef6b38f` with step 1 on top, and rebased onto
`main` whenever `main` moves. #9 (`dispatch/isa`) is its source: each of #9's commits is
reviewed and either taken into the new branch or sent to another part
(record: `rfcs/part-02-03-word-size/word-size-2-3-plan.md`). The part
numbers 1, 2 and 3 stay as names for the PR's three areas, so the later
part numbers do not change.

## Where each part fits in the compiler pipeline

```
source -> parse -> canonicalize -> type check          (front end, unchanged)
       -> post-check: monotype, lambda sets, Boxy plan  (unchanged)
       -> LIR, with the target's word size              (unchanged, already 32-bit ready)
       -> dev backend:
            LirCodeGen.zig, the shared driver            [1-3, 8-14, 17]
              -> per-architecture CodeGen               [1, 6]
                   -> instruction encoder               [4]
              -> calls: C ABI and frames                [7]
       -> output, one of:
            object file (ELF32, relocations, DWARF)      [5]
              -> link with the platform and C runtime   [15]
              -> executable
            code in memory, run by the compiler itself   [16]
```

Everything up to and including LIR already works for a 32-bit target: LIR
takes its word size from the target and already produces 32-bit layouts for
wasm32. All the arm32 work is after LIR, in the dev backend and what follows
it.

- **0** touches no pipeline stage.
- **1, architecture dispatch:** inside the dev backend. It is how the shared
  driver chooses the architecture's code, before any code is generated.
- **1, 2 and 3, word size:** the shared driver, `LirCodeGen.zig`. It turns each
  LIR statement into calls on the architecture's code generator. These
  parts remove its fixed 8-byte assumptions.
- **4, encoder:** the last step of code generation. It turns one
  instruction into its four bytes.
- **5, objects:** after code generation. It packs the machine code into an
  ELF32 object with relocations and debug info, for the linker.
- **6, code generator:** between the driver and the encoder. It turns the
  driver's requests (load, add, branch, frame) into arm32 instructions.
- **7, calling convention:** in code generation, wherever a call is made or
  received. It decides which registers and stack slots hold arguments and
  results, so Roc code and C code (the platform, builtins) agree.
- **8 to 14, wide values:** in the shared driver, where LIR operations on 64-bit
  and 128-bit values are lowered. On arm32 they need word pairs and four
  words.
- **15, targets and platforms:** at both ends. The CLI accepts the target at
  the start, and linking at the end needs the platform and C runtime files.
- **16, run shim:** the LLVM-generated shim between a platform's host and
  the Roc program, which needs arm32's data layout and C ABI.
- **17, host runtime:** what the compiler itself needs when it runs on an
  arm32 host: setjmp and longjmp, the guarded evaluation stack, and the
  interpreter's calls into hosted functions.
- **18, SIMD:** in the shared driver, where LIR operations on vector values
  are lowered. On arm32 they need NEON registers.
- **19, the switch:** a second output path. Instead of an object file, the
  compiler writes the code into executable memory and runs it itself,
  which the eval tests and compile-time evaluation use.
- **20, docs:** none.

## Each pull request

### 0. The proposal

A message to the maintainers (their usual channel, Claude drafts it):

- what exists: a working arm32 dev backend, verified under qemu and on two
  Raspberry Pis, kept merged with upstream daily
- what we propose: landing it in the order above, one PR at a time
- the cost to them: review time, the shared-code changes in parts 1, 2 and 3,
  one extra CI lane
- what we ask: yes or no to arm32 as a dev backend target, and their
  preferences (CI lane, how big a PR may be)
- the runtime files: we propose building them instead of committing them
  (part 15), and offer the same for the 32 runtime binaries upstream already
  commits for x64 and arm64

Nothing else starts until they answer. If they want a different order or
size, this plan changes to match.

**Note 2026-12-26:** overtaken. Parts 1 to 3 merged upstream without it. The
rest is one PR, upstream PR 14096.

### Folded drafts

Since 2026-10-24 the arm32 drafts are part of the PRs that need them, not
separate fixes. Each fork PR below is folded into its part when that part is
cut, and is then closed.

| Draft | Folds into | Fork PR | State | Checked with | Branch |
|---|---|---|---|---|---|
| 16, glibc stub writes `ret` for 32-bit ARM | 15 (moved from 1 on 2026-10-28) | [#4](https://github.com/InvisOn/roc/pull/4) | closed; in `dispatch/isa` as `3d73760a5b` | the stub assembles | `fix/glibc-stub-arm-returns` |
| 03, no instruction cache flush before JIT code runs | 1–3, the shared-driver PR, with an issue (decided 2026-10-28; issue draft to be reviewed before filing) | [#8](https://github.com/InvisOn/roc/pull/8) | closed; in `dispatch/isa` | `build-ci` on x86_64; ten eval runs and the unit tests on an aarch64 device in fold step 7 | `fix/flush-jit-instruction-cache` |
| 07, 32-bit host readiness | split (2026-10-28): its target-word sites (#9 commits 4 to 7) go into the shared PR; its wasm-on-32-bit-host commits (8, 9) go to a part decided later | none (fold step 5) | in `dispatch/isa` | backend and eval tests, step 5 | `dispatch/isa` |
| 12, abs64 relocation sized by the host | not the shared PR; another part, to be decided (2026-10-28) | [#3](https://github.com/InvisOn/roc/pull/3) | closed; in `dispatch/isa` | its unit test | `fix/abs64-relocation-width` |

All four were folded into `dispatch/isa` (fold steps 1 to 5). #8 and #3
closed at the end of fold step 7 (2026-10-27), each with a comment linking
its commit in #9. Since 2026-10-28 #9's commits are reviewed one by one for
the shared-driver PR (parts 1 to 3); the "Folds into" column is filled in
as each is decided.

Not part of the plan: 02, 14 (filed as 12532), 26 and the CI drafts. Their
fork PRs ([#5](https://github.com/InvisOn/roc/pull/5) for 26,
[#6](https://github.com/InvisOn/roc/pull/6) for 14,
[#7](https://github.com/InvisOn/roc/pull/7) for 02) stay open on their own.

If upstream merges the owner's glibc stub PR (12513) first, draft 16 drops
out of part 15. (12513 was closed unmerged on 2026-10-25, so draft 16
stays.)

### 1, 2 and 3. The shared driver for any backend (one PR)

One PR on `shared-driver/isa-word-size`, decided 2026-10-28. It must be
good for every backend on the shared driver, not only for 32-bit ARM. It
compiles and runs only the 64-bit targets, and includes the oracle proof.
Its three areas:

- **Architecture dispatch:** `src/backend/dev/isa.zig`, `isaOf` and
  `Isa.binaryIs`. It replaces scattered `target.toCpuArch() == .x86_64`
  checks, so every two-way arch assumption is visible, and a new backend
  turns each into a compile error until it has its own answer.
- **The instruction cache flush (draft 03):** not driver code, but it
  rides in this PR, with its own upstream issue (decided 2026-10-28).

The word-size areas:
- **1 (with the dispatch):** word-sized values go through `word` and
  `word_bits`, and sizes and offsets through upstream's `target_ptr_size`,
  instead of a fixed 8. Fold step 6 does this in five commits: RocStr and
  RocList accesses, one-register integer arithmetic, low-level pointer
  sites, integer conversions, bit counts. (The reference's structural
  equality commit is not among them: upstream deleted that code.) Part 1
  also took the host word-size fixes: the places that use the compiler's
  own word size where the target's is meant (draft 07), and the abs64
  relocation that writes four bytes on a 32-bit host (draft 12). Which of
  them stay in the shared PR is under review (2026-10-28).
- **2:** re-planned in `rfcs/part-02-03-word-size/word-size-2-3-plan.md`
  (proposed: only the register seams, temporary and role registers from
  each code generator). The reference moved the emit helpers from the
  driver onto `self.codegen`; upstream has since gone the other way, so
  the move is dropped.
- **3:** what is left: the nine "Classify ..." commits (fold step 6,
  option 1), the sites listed under "Word-sized sites left for part 3" in
  `rfcs/part-01-dispatch-isa/step-6-word-size.md`, i128 by-pointer paths,
  and the `isa` switches. It brings the width vocabulary
  (`wide64_reg_width`, `wide64_store_width`) and uses it at every value
  that is 64 bits on every target, so the raw `.w64` count in the driver
  reaches zero. It also brings the Wide64 dispatch (plan D2), which must
  land no later than the commit that lifts the 8-byte assert.
No arm32 code yet. Upstream gains a driver whose word-size assumptions are
explicit.

### 4. The encoder

`src/backend/dev/arm32/Emit.zig` and `Registers.zig` (integer, branch,
memory, stack and VFP instructions, plus the three 128-bit vector moves
part 6 needs; the rest of NEON comes with part 18), the encoding oracle
(`ci/arm32_encoding_oracle.zig`, which reads the assembled ELF32 object
itself, the `.s` file, the generated tests) and its build step
`run-check-arm32-encoding-oracle`, run in `minici`'s source lane. Self-contained: nothing calls it yet. The oracle checks it byte
for byte, against LLVM's assembler through
`zig cc`, for the cases its `.s` file lists. So it also gets a coverage
check: every public `Emit` method that emits bytes must have an oracle
line, one per operand form, or the check fails. Part 4 brings the check,
and part 6 keeps it passing as it adds instructions. Decisions:
`rfcs/part-04-encoder/encoder-rfc.md`.

Thumb, if it ever comes, becomes a new `Isa` member with its own
encoder and code generator (part 4's D1); the A32 encoder takes no mode.
The driver keeps calling the encoder directly, as upstream's driver does
for x86_64 and aarch64.

### 5. Objects

`object/elf.zig` (one writer, generic over ELF32 and ELF64, with
`.ARM.attributes`, `$a` and `SHT_REL`), `Relocation.zig` (the ARM kinds
with their in-memory patching), `Dwarf.zig` (four-byte addresses), and a Zig build step
`run-check-arm32-link-smoke` that builds an object and links it with
`zig cc`, run in `minici`'s source lane. Decisions: `rfcs/part-05-objects/objects-rfc.md`.

### 6 and 7. Code generation and the calling convention

`arm32/CodeGen.zig`, `arm32/Call.zig`, the arm32 parts of
`FrameBuilder.zig` and `CallingConvention.zig`, and
`src/layout/abi/arm32.zig`. They are tested by unit tests that call the
code generator and check the bytes it writes; the driver is not built for
arm32 until part 8 lets unit tests build it, and no arm32 program is
built until part 14 (Q-5 1). Only the arm32 code generator writes or
patches instruction bytes, or knows the PC offset and branch ranges, so a
Thumb code generator could change those in one place. The ABI shape tests
run in part 14's linked-object test, and `test/fx/abi_call_shapes.roc`
comes with part 15 (the wide-values RFC's D4).

The driver's 8-byte assert allows the arm32 ABI's 4-byte word from part
8 on, so unit tests can build the arm32 driver. No target selects
arm32 until part 14 (the wide-values RFC's D3), and only together with tests
that cover every kind of site part 1 changed (the table "Tests that must
cover step 6's sites" in
`rfcs/part-01-dispatch-isa/step-6-word-size.md`). Those tests are linked
objects run locally under qemu in part 14 (D4, approved by the owner
on 2026-11-29). They run in CI from part 15, and the eval corpus runs from
part 17; those parts come directly after part 14. Before part 14 runs them, only
the byte tests of finished families catch a word-sized site that goes back
to `.w64`.

### 8 to 14. Wide values

64-bit values as register pairs, and 128-bit values as four words. These
seven parts come right after part 7 (Q-5 1), and each is one PR. They keep
64-bit values in memory and load them into register pairs inside one
operation:

- **8:** the driver's basic helpers.
- **9:** 64-bit value helpers and integer arithmetic, including division.
- **10:** unary operations, bit counts, conversions and floats.
- **11:** 128-bit values and Dec.
- **12:** hashing, call results and entry points.
- **13:** collections, reference counting and dynamic values.
- **14:** turns arm32 on. Its linked-object test runs the first arm32 code
  under qemu. It must also test that a program that returns a SIMD vector
  gets the user-facing SIMD error (N-126).

`roc build --target=arm32musl --opt=dev` makes whole programs once part 15
adds the platforms and runtime files. Parts 9 and 10 were one part until
N-100. Decisions: `rfcs/part-08-14-wide-values/wide-values-rfc.md`.

### 15. Targets, platforms and CI

Dev-backend, platform and CI support for the `arm32musl` and `arm32linux`
targets, which already exist upstream: the test runner's `--cross-opt`
option next to `--cross-target`, the `fx` and `int` platform entries, the C
runtime files built from the pinned Zig, the `fx` ABI shape test, and an
optional qemu CI lane on the CPU floor (`-cpu cortex-a9`). Parts 8 to 14 land
first (Q-5 1). The lane stays optional until part 20. Programs that reach
SIMD are refused on arm32 until part 18 lands.

**Decided 2026-12-05:** the part 15 RFC
(`rfcs/part-15-targets/targets-rfc.md`) accepts D1 to D7. Where it differs
from the paragraphs below, the RFC wins: the runtime files come from a
build tool that reads what Zig links (`zig build-exe --verbose-link`),
because Zig 0.17 builds part of the C library into its own `libzigc.a`;
the glibc stub's `abort` calls `exit(1)`, as the AArch64 stub does; and
the one fx host function Zig passes off the ABI on arm32 is written in C.

**The arm32 CPU floor (E-16 1, 2026-11-22).** `RocTarget.cpuContract`
names an explicit floor for arm32, as it does for x64 and arm64: a generic
ARMv7-A model with VFPv3-D32 and NEON as baseline features, and no
hardware divide. `CpuLevel` documents it, and the `baselineCpuTarget`
comment stops saying arm32 runs on every CPU that can run it (ARMv6 and
NEON-less ARMv7 cannot). The encoder's compile-time check
(`arm32/Emit.zig`) then compares against this contract instead of Zig's
baseline, and `.ARM.attributes` and the link smoke step follow from it.
About 30 to 50 lines; part 15's RFC decides the details.

It also takes the glibc stub's 32-bit ARM body (draft 16, `#9`'s commit
`3d73760a5b`): `src/build/glibc_stub.zig` returns with `mov r0, #0` and
`bx lr` instead of AArch64's `ret`, and `abort` exits with
`exit_group(1)`. It is build tooling for the test platforms, not the
shared driver (moved from part 1 on 2026-10-28).

**The C runtime files.** Programs built for these targets link against the
musl `crt1.o` and `libc.a` and the glibc `Scrt1.o`. The reference commits
five such files (two `libc.a` of about 5.5 to 6 MB each). This PR does not
commit them, for security:

- Nobody can review a 6 MB `libc.a`. Reviewers would have to trust it. The
  xz backdoor hid its payload in exactly this kind of unreviewable test
  file.
- The reference's files cannot even be checked: `ci/vendor_musl_runtime.py`
  is not byte-reproducible, because musl's archive members are named by
  absolute cache paths.

So, in order of preference:

1. **Build them, don't commit them.** A build step produces the files from
   the pinned Zig, which already contains musl's source, and caches them.
   Nothing enters the repo, and nothing needs trusting beyond Zig itself.
   Cost: about a minute of build time the first time.
2. **If the maintainers want them committed:** make them byte-reproducible
   (fix the archive member names), and add a CI check that regenerates
   them and compares. Reviewers then trust a check, not a blob.
3. Committing them as they are, which is what upstream does for its 32
   x64 and arm64 runtime files today, is not offered. Nothing could
   verify them.

Upstream commits 32 such files for x64 and arm64. Option 1 could later
replace those too, as a separate proposal, if the maintainers want it.

### 16, 17 and 19. arm32 as a host

One RFC, `rfcs/part-16-host/host-rfc.md`, covers all three parts; its
eight decisions were accepted on 2026-12-06.

- **16, the run shim (D8):** the LLVM run shim learns arm32's data
  layout and C ABI. Unit tests compare its parameter types with clang's;
  the first end-to-end runs come with parts 17 (the interpreter) and 19
  (the dev backend).
- **17, the host runtime (D2 to D5, D7):** setjmp/longjmp, the
  evaluation stack, the interpreter's trampoline for hosted calls, the
  wasm backend off on 32-bit hosts, and the eval runner under qemu.
- **19, the switch (D1, and D6's splice stub):** arm32 hosts evaluate
  with native code instead of the interpreter. It lands after part 18 (SIMD), so no procedure
  compiles to a trap. It also makes `roc app.roc` with the dev backend
  work on an arm32 host, and brings the fix for compiler-rt's division
  helper in that link (patch `.workspaces/patches/p19-boxy-runtime-compiler-rt.patch`).
  Known work: a `u64` and `usize` mix in `src/cli/run_image_link.zig`,
  and unhandled `CodeTooLarge` errors in compile-time evaluation.

`HostSplice.zig`, `ExecutableMemory.zig`, the instruction cache flush, and
the eval glue, so the compiler can run arm32 code it just generated.

**Hot reload (noted 2026-10-29):** the CLI's `devCapturePrefix` asks
`isa.zig` (shared PR, decision 11), so from part 6, when arm32 joins `Isa`,
arm32 dev builds reserve the 16-byte hot-reload capture prefix
automatically. Upstream's rule is that every native dev build supports a
hot-reload session; for arm32 that becomes true with part 16. Part 6
decides whether parts 6 to 15 live with the unused prefix or handle it. The
instruction cache flush itself lands earlier, in the shared-driver PR
(decided 2026-10-28). With this, the eval corpus runs on arm32
in CI.

### 18. SIMD

The NEON block, in a few PRs by operation family. Until part 18, a program
that uses SIMD gets an error on arm32. Part 18 also brings the rest of the NEON encoder
(about 19 emitters and the operation enums, about 500 lines with their
oracle lines), which part 4 leaves out (part 4's D7). Part 18 must also add
and test its own code for storing vector results on arm32 (N-126, see
`rfcs/part-08-14-wide-values/part-11-12-wide128-rfc.md`).

- **N-112 is part 18's first commit** (owner, 2026-12-06; this replaces the
  2026-11-30 decision that it land upstream before part 18 starts).
  Generated code can skip saving a SIMD local that the driver records as
  saved (see `rfcs/part-08-14-wide-values/part-09-10-wide64-rfc.md`).
  It is still in the shared driver on x86_64 and aarch64:
  `emitCrashOnCond` emits the crash call, which saves every SIMD local
  and clears the driver's record of them, only inside the crash branch,
  and generation carries on after it with the record cleared. The likely
  fix saves that record before the crash branch and restores it after.
  - **Note:** if upstream or a reviewer wants the fix on its own, it moves
    out into its own PR (upstream, or in the fork before part 18). Keep it
    a self-contained commit with its own test so it can move unchanged.
- **How part 18 is tested** (owner, 2026-12-06): on arm32 the eval runner
  cannot use the dev backend before part 19, so the eval corpus's SIMD
  cases do not reach part 18's code, and the CI lane has no known-failure
  list to shrink. Part 18 is tested instead through dev-backend unit tests
  in object mode, and new SIMD programs in the arm32 linked tests and fx
  tests under qemu, each compared with x86_64's output. The eval corpus's
  SIMD cases are checked once part 19 lands. **Amended the same day by
  the part 18 RFC's D3:** the self-checking corpus
  `test/simd/differential.roc`, built for arm32musl with the dev backend
  and run under qemu in the optional arm32 CI job (D4), replaces the new
  programs.
- **The part 18 RFC** (`rfcs/part-18-simd/simd-rfc.md`, accepted
  2026-12-06): port the reference's NEON lowering (D1), one PR with
  commits by operation family that removes the trap at the end (D2), the
  differential corpus as the test (D3) in the optional arm32 job (D4),
  and part 14's vector-result test changed to run the program (D5).

### 20. Docs and the required lane

(Done differently: arm32 is documented in upstream's `design.md`, not in
files of its own, and the arm32 CI jobs run on every pull request as five
MiniCI shards.)

`src/backend/dev/arm32/DESIGN.md`, `GUIDE.md`, `TOOLS.md`, trimmed to what
upstream wants to keep, and the CI lane made required.

### After 20: possible later items

Not planned; noted so they are not lost.

- **Unit images for arm32** (noted 2026-12-06, part 16's D6; expanded
  2026-12-07, host RFC D9): faster dev builds for arm32 targets.
  - Today an arm32 dev build combines the pieces of every module into
    one object each build, then links it with LLD (part 15). With unit
    images it would place each module's cached image and fill in its
    patch sites instead: no composition and no LLD (design.md "Fast Dev
    Link").
  - After an edit, the work would then grow with the edited module and
    the output's size, not with the program's module count.
  - It depends on the target, not the host: cross builds from x86_64
    gain as much as builds on a Pi.
  - It matters most in the edit, build, run loop of programs with many
    modules; for small programs the difference is likely small. Not
    measured.
  - Compile-time evaluation on an arm32 host would also place images
    instead of composing and loading objects; a smaller gain.
  - Cost: a new image-format variant, arm32 patch-site kinds, and the
    fast dev link for ELF32.
- **`--opt=speed` for arm32** (noted 2026-12-06): the LLVM backend
  compiles no Roc code for arm32, so `--opt=size` and `--opt=speed` are
  refused there. Part 16's D8 gives the LLVM run shim
  arm32's data layout and C ABI, which this would reuse. Start with a
  spike that lifts the refusal and sees what breaks.

### After 20: a testing plan

To do once every PR of this plan is done (noted 2026-12-05): write a
testing plan for the finished arm32 backend. It must include runs on real
hardware, on a Raspberry Pi 3 and a Raspberry Pi 5, not only under qemu.
Nothing runs on that hardware without the owner's explicit OK.

Started 2026-12-08: [`testing-plan.md`](testing-plan.md), with the items
queued during the parts and 16 community packages to test on both Pis.
The repo's suites have since run on both Pis in every test round; the
plan's status lines say what is left.

### After testing: a short guide

To do once all testing is fully complete and the dev backend has been
judged ready to go upstream (noted 2026-12-08): write a short guide to the
new arm32 dev backend, its platforms and packages: what works, how to
build and run Roc programs for 32-bit Arm, which platforms have arm32
hosts, and which packages were tested on the Pis.

## How each PR is made

For each of parts 4 to 18 (decided 2026-11-22):

1. Write the branch's planning doc from `templates/rfc.md`, and settle its
   decisions, before cutting the topic. Required for every part.
2. Cut the part's branch from the branch of the part below it (part 4
   from `isa-word-size`), and check it against the reference's final
   state.
3. Make it match upstream's current style and rules.
4. Run the full check: fast checks, the relative oracle, minici, and for
   arm32 parts qemu and the Pis. The fast checks on each commit (X-10,
   2026-11-24): the usual `zig build` list (format, lints, tidy, git
   lints, unreachable rationale, test wiring, the backend, minici and
   build-helper tests, and the part's own arm32 steps), `zig fmt --check
   ci build.zig` (the format step skips `ci/`), and `zig build minici --
   --minici-shard source`, which runs every source-lane job, so a new
   upstream source check is never missed. On each part's head, also the
   `linux-core` shard.
   The fork PRs get no GitHub CI (X-10.3 2, 2026-11-28): macOS, Windows
   and arm64 are first tested by upstream CI on the final collapsed PR.
5. Open its fork PR, targeting the branch below it. Claude drafts the
   description, with its "How to test" commands; I review it.
6. When `arm32-dev-backend` or a lower part moves, rebase the parts above it,
   and build each rebased commit: new upstream code can break our new
   code without a conflict.

When every part's fork PR passes its tests and review:

(Note 2026-12-26: step 7 is done, as `arm32-ARMv7-A`. The upstream PR of
step 8 is open and ready for review, 14096. The owner parked the per-commit builds on
2026-12-20. The branch is no longer rebased daily: it is rebased only when a
reviewer asks, it conflicts, or it is about to merge.)

7. Collapse them into one branch from upstream `main` (after PR 12983
   merges), keeping every part's commits in order. The per-commit oracle
   results carry over.
8. Run the full check on it, then the ultrareviews (below), then open the
   one upstream PR. Build every commit once, as the last step before the
   upstream PR is opened: upstream moves fast enough that an earlier
   per-commit pass is redone after each rebase. Until then, a rebase builds
   only the commits whose code the rebase itself changed (owner,
   2026-12-16). In that final pass, run `run-test-zig-snapshot-tool` at
   each commit that changes an arm32 DEV OUTPUT hash, and fold any tip
   commit that only updates those hashes into the commit that set them
   (the `dev_object_float_math.md` hashes, set at #47 and #83).
   Keep it rebased on `main` daily until it merges.

PR 12983 (parts 1 to 3; merged 2026-12-04) stays its own upstream PR until
it merges. It is rebased onto `main` only when `main` conflicts with it or a reviewer asks
(R-3, 2026-11-26): each rebase costs the relative oracle on all 10
commits (about 3.5 h) and rebasing every part above it, and `main` moves
by 50 to 150 commits a day.

## Ultrareviews

We have 3 free ultrareviews (`/code-review ultra`, a multi-agent review in
the cloud). Each one reviews the diff as it stands at that moment, so a run
spent on a PR that still changes is mostly wasted. Run each one on a PR
that is finished: its own nitpicky review is done and fixed, minici and the
relative oracle pass, and it is about to be filed upstream. Run it from the
PR's worktree (`/code-review ultra` reviews the local branch), or name the
fork PR (`/code-review ultra <number>`).

**Changed 2026-12-09:** 3 free runs are left (the owner checked). They
go on 5 review PRs over copies of the stack, before the collapse, plus 2
paid runs; see [review-plan.md](review-plan.md) (sections 4.4.1 and 5.3).
The final collapsed branch is about 24,000 lines, over ultrareview's
8,000-line limit, so it can't be reviewed whole. (2026-12-21: none of
these runs has been started. They are optional, and the owner starts them.)

**Changed 2026-11-22 (replaced 2026-12-09):** the two runs left go on the final collapsed
branch, just before it is opened upstream, since that is the diff upstream
sees. The list below is why those parts matter most; read it as where to
point the reviews.

Spend them where a bug is subtle, our own tests are weak, and a mistake
costs the most:

1. **Parts 1 to 3, the shared-driver PR.** It is the first code upstream
   sees and it changes the shared driver that x86_64 and aarch64 use.
   Width mistakes here compile, pass every 64-bit test, and show up only
   as wrong values on arm32. The relative oracle proves 64-bit output did
   not change, but not that the new word vocabulary is right for 32 bits.
   Parts 1 and 3 had a run each before they became one PR (2026-10-28);
   where the second run goes is open (part 6 is the candidate below).
2. **Part 7, AAPCS32 calling convention.** ABI mistakes (argument
   registers, stack alignment, how 64-bit values are split across register
   pairs, returns by pointer) pass Roc-only tests and break only when Roc
   code calls a C host or a C host calls Roc.

Not worth a run: part 4 (the assembler oracle checks every listed encoding,
and its coverage check makes sure every instruction the code generator
emits is listed), and parts 15, 16 and 18 (targets, host, docs and CI, which
CI itself tests). If a part
listed above turns out small and well covered when it is cut, give its run
to part 6 (arm32 code generator) instead.

## Timing

**Changed 2026-11-22:** upstream reviews two PRs: 12983, then the one
arm32 backend PR. The time goes into our own fork PRs first, then into one
large upstream review. Nothing from parts 4 to 20 is upstream until all of
them are done. (12983 merged on 2026-12-04. The arm32 PR is upstream
PR 14096, opened 2026-12-21.)

The earlier estimate, for one upstream PR per part: if the maintainers
review one PR a week, the 13 items take about 4 months. Two a week, about
2 months.

## Progress

- 2026-10-22: plan written. Next: draft the proposal (part 0) and file
  draft 14 (part 1).
- 2026-10-22: part 12 changed: the C runtime files are built, not
  committed (security). Committed only if reproducible and checked in CI.
- 2026-10-22: added where each part fits in the compiler pipeline.
- 2026-10-24: part 1 removed. The arm32 drafts fold into parts 2 (16, 03)
  and 3 (07, 12). The other drafts are not part of the plan. Each plan PR's
  description carries the plan table (#, pull request, where it sits).
- 2026-10-24: part 3 folded into part 2. Part 2 is now the architecture
  dispatch plus the first word-size part, with drafts 16, 03, 07 and 12.
  The other part numbers stay as they were.
- 2026-10-24: `HANDOFF.md` written for work on the desktop PC. The fold
  into part 2 has not started. #9's earlier oracle pass did not cover the
  eval cases (see `pr-review.md`).
- 2026-10-25: parts renumbered 0 to 12, without gaps. Old to new: 0 to 0,
  2 to 1, 4 to 2, 5 to 3, 6 to 4, 7 to 5, 8 to 6, 9 to 7, 10 to 8, 11 to 9,
  12 to 10, 13 to 11, 14 to 12. The entries above use the old numbers.
- 2026-10-25: fold steps 1 to 5 done on `dispatch/isa` (not pushed), each
  with a step doc in `rfcs/part-01-dispatch-isa/`. Step 6 (word size 1 of 3) is next:
  option 1 chosen, so the "Classify ..." commits move to part 3.
- 2026-10-25: added `templates/rfc.md`, a planning doc shape based on
  Roc's RFCs, with ADR-style decision blocks. Every branch and step gets
  one. It is required before a PR's topic is cut.
- 2026-10-25: the part 1 RFC written (`rfcs/part-01-dispatch-isa/dispatch-isa-rfc.md`),
  and the step write-ups moved into that directory.
- 2026-10-26: `dispatch/isa` rebased onto upstream `629c3e0e2d` (branch
  D3). Step 6 planned and done: five commits (RocStr and RocList
  accesses, integer arithmetic, low-level pointers, conversions, bit
  counts), not pushed. The structural
  equality commit is dropped: upstream deleted that code. arm32 tests start
  at part 6, not part 3, and the 8-byte assert is lifted only with them.
  Part 2 needs re-planning (see "1, 2 and 3").
- 2026-10-27: Thumb (T32) was added as parts 10 and 11 (parts renumbered 0
  to 14), then taken out the same day after a review
  (`thumb-plan-review.md`). The plan stays A32 only, numbered 0 to 12; Thumb
  is a possible later proposal with the Cortex-M track. Three hooks for it
  are noted under parts 4 and 6.
- 2026-10-27: from the same review, two changes. Targets and CI, and arm32
  as a host, move up to right after part 7, so the arm32 tests guard the
  lifted 8-byte assert from the start. Old to new: 0 to 7 stay, 8 to 10,
  9 to 11, 10 to 8, 11 to 9, 12 stays. And the encoding oracle gets a
  coverage check (part 4), since it only checks the cases it lists.
- 2026-10-28: parts 1, 2 and 3 become one PR, the shared driver for any
  backend, without the 2,000-line limit. New branch
  `shared-driver/isa-word-size` (worktree `.workspaces/pr-shared-driver`)
  from upstream `main` at `bad769be8e`, rebased onto `main` whenever it
  moves; a new fork PR will replace #9. The glibc stub commit
  (`3d73760a5b`, draft 16) moves to part 8. #9's other 14 commits are
  reviewed one by one; decisions are in
  `rfcs/part-02-03-word-size/word-size-2-3-plan.md`. Part numbers are
  unchanged.
- 2026-11-01: step 1 of parts 1 to 3 went upstream on its own (branch
  `isa-switch`, fork #11, upstream PR 12740). Steps 2 onward go on a new
  branch `isa-word-size` (worktree `.workspaces/pr-isa-word-size`) from
  upstream `main` at `f7bef6b38f`, with step 1 on top until 12740 merges.
  `shared-driver/isa-word-size` is retired.
- 2026-11-12: PR 12740 (step 1) merged upstream on 2026-11-01. The rest of
  parts 1 to 3 became one rename PR, "Name every register width in the
  dev backend's shared driver" (`rfcs/part-02-03-word-size/rename-pr-plan.md`):
  seven commits on `isa-word-size`, fork #12, opened upstream by the
  owner as PR 12983. The register seams (`word-size-2-3-plan.md` D1) are
  not in it.
- 2026-11-14: follow-up noted: Thumb-2 on ARMv7-M after the arm32 parts
  are done. The current plan does not change.
- 2026-11-14: PR 12983 at `5b8de51f17` on upstream `a5c6d8bf5b`, all CI
  checks green, no conflicts, waiting for review. Open: W-2 and the
  `design.md` rewording (see the rename plan's "Where it stands").
- 2026-11-18: W-2 A (U64 counts keep `wide64_width`) and no `design.md`
  rewording, decided by the owner. PR 12983 rebased onto `37986e9a6a`
  (head `896ca8b108`), oracle green on all 7 commits. The register seams
  (`word-size-2-3-plan.md` D1) go into part 6 (N-1 B); a first piece, the
  role registers read from each architecture's `CC`, is prototyped on the
  local branch `isa-register-seams` and kept as its own commits so it can
  still become a separate PR.
- 2026-11-19: part 4 planned (`rfcs/part-04-encoder/encoder-rfc.md`) on
  the local branch `arm32/encoder`, cut from `isa-register-seams`. D8
  (the oracle's build step runs in `minici`) accepted; D1 to D7 open.
- 2026-11-21: PR 12983 rebased onto `22e3718d45` (head `2b6c5f7536`),
  clean; oracle green on all 7 commits. `isa-register-seams` rebased on
  top (head `f72be15da9`, oracle green on its 3 commits), and
  `arm32/encoder` moved with it.
- 2026-11-21: part 4 done on `arm32/encoder` (local, head `dbc497d6a8`):
  seven signed commits, each with checks, the relative oracle and a
  review. The oracle tool is Zig, not Python, so D4 is overtaken and part
  5 decides how its smoke test reads objects. 2,896 lines (577
  generated), 182 oracle entries. Outcome in the part 4 RFC.
- 2026-11-21: part 5 planned (`rfcs/part-05-objects/objects-rfc.md`), all
  six decisions accepted: D1 4 (arm32 kinds with their in-memory
  patching; upstream's explicit kinds already removed the byte-guessing
  D1 2 would have fixed), D2 1
  (a Zig link smoke step, no run), D3 1 (one writer), D4 1 (a fixed
  attributes block), D5 1 (REL), D6 1 (width from the target).
- 2026-11-22: part 5 done on `arm32/elf32-objects` (local, head
  `b84550f2b5`): five signed commits, each with checks, the relative
  oracle and a review. 1,417 lines added, 138 removed. The link smoke
  step also checks the linked targets (X-8) and the hard-float attribute
  (E-12 2). Outcome in the part 5 RFC.
- 2026-11-22: the register seams joined PR 12983 (10 commits), reversing
  N-1 B. PR 12983 rebased onto `abdd76afeb` (head `db10fc1ec3`): upstream's
  new delimiter search (`c0d2b5345c`) used two-argument `emitMovRegReg` and
  `emitCmpReg` and raw `.w64` spills; fixed in commit 2. Oracle running on
  all 10 commits.
- 2026-11-22: plan changed. PR 12983 stays its own upstream PR. Parts 4 to
  12 each get a branch and a stacked fork PR (part 4 targets
  `isa-word-size`, each later part the part below it). When all pass
  their tests and reviews, they are collapsed into one branch from
  upstream `main` that keeps every part's commits, and opened as one
  upstream PR (estimated about 15,000 lines). Both ultrareviews left go on
  that final branch (replaced 2026-12-09: see review-plan.md).
- 2026-11-23: PR 12983 pushed at `719cc5019a`. Commit 10 reads the last
  role registers from `CC` (X-9) and `design.md` states the rule (E-17
  1); N-34 to N-36 fix the width paragraph (commit 7) and N-37 a stale
  comment (commit 2). The relative oracle passed on all 10 commits before
  N-34 to N-37; those are a comment and docs only, so it was not rerun.
- 2026-11-23: parts 4 and 5 rebased onto `719cc5019a` and pushed, each
  head with checks and the relative oracle. Part 5 dropped a dead
  `sectionName` (E-18 1). Fork PRs: part 4
  [#13](https://github.com/InvisOn/roc/pull/13) into `isa-word-size`,
  part 5 [#14](https://github.com/InvisOn/roc/pull/14) into
  `arm32/encoder`.
- 2026-11-24: part 5's source shard found an `_ = addend;` the per-commit
  checks never ran (`run-check-unused-suppression`); fixed in commit 3
  (E-19 1, head `e7065c3b92`, pushed). The per-commit checks now include
  the whole source shard and `zig fmt` on `ci/` (X-10). The `linux-core`
  shard passed on part 5's head (71 passed). Fork PRs get no GitHub CI:
  the fork's last Actions run was on 2026-10-08.
- 2026-11-24: upstream `main` (`43e1ac99ee`) conflicted with PR 12983 in
  `LirCodeGen.zig` (proc addresses and `emitCmpImm`, rewritten upstream).
  Rebased (R-1): commits 2 and 6 resolved by keeping upstream's code and
  restoring our width names; the other 8 unchanged. Checks, the `source`
  shard and the relative oracle on all 10 commits passed; pushed at
  `215b478e6f`, CI green.
- 2026-11-26: parts 4 and 5 rebased onto `215b478e6f` (R-2) and pushed:
  part 4 `f95f603d3d`, part 5 `94e6dc82c2`. Part 5's ELF32 test needed
  `.file = .some(0)` after upstream's explicit optionals (no conflict;
  found by compiling). PR 12983 is now rebased only when `main` conflicts
  or a reviewer asks (R-3).
- 2026-11-28: X-10.3 2: the fork PRs stay without GitHub CI (it stopped
  running on the fork after 2026-10-08, cause unknown); local checks only
  until the final collapsed PR, where upstream CI covers macOS, Windows
  and arm64.
- 2026-11-28: Q-5 1: part 6 is the arm32 code generator, frames and
  register roles, tested on the bytes they emit; part 10 (register pairs)
  moves up to right after part 7 and lifts the 8-byte assert, since the
  driver cannot be built for a 4-byte word before it. New order 6, 7, 10,
  8, 9, 11, 12.
- 2026-11-28: PR 12983 rebased onto upstream `f79ae91d2f` (289 commits;
  conflicts in `design.md`, `CallingConvention.zig`, `LirCodeGen.zig`).
  Upstream now instantiates the code generator per `isa.Abi`
  (`568382372d`), so the word size moved onto a new `Abi.ptrBitWidth()`
  and `Widths` takes an `Abi`. Pushed at `7a684b27af` on the owner's
  word; checks and the `source` shard passed on the laptop. The oracle
  ran out of memory twice on c1 (20 GB, then 26 GB), on whichever side
  was hashing, upstream's own tree included: our A0 hash mode grows
  without bound on something in upstream's new commits. O-1 1: it is
  "issue 11698: curried lambdas", which upstream ignores under `.lss`
  until upstream issue 13560 (`30ed9367ab`); A0's hash mode compiled every
  case under `.lss` and did not skip ignored cases. New A0 patch
  `0005-strategy-and-ignored-cases.patch` fixes both (verification run
  on the laptop pending).
- 2026-11-28: part 6 planned (`rfcs/part-06-codegen/codegen-rfc.md`),
  all six decisions accepted: arm32 joins `Isa` and `Abi` in part 6 with
  each driver arm a compile error until part 10 (D1), every `CC` role in
  part 6 (D2), the reference's fixed frame (D3), calls and veneers in part
  6 (D4), byte tests built from part 4's `Emit` (D5), part 6 turns
  `arm32.Emit(target)` into `Emit(abi)` (D6).
- 2026-11-28: parts 4 and 5 rebased onto `7a684b27af` (R-4) and pushed:
  part 4 `6244fffad0`, part 5 `68231fc7ed` (its commit 3 and smoke tool
  build `PiecedBytes` for `setRodata`, upstream's new type). Oracles
  passed on both, and on all 10 commits of PR 12983 after A0 patch 0005.
- 2026-11-28: part 6 done on `arm32/codegen` (local, head `8fdc7c8868`):
  seven signed commits, 1,714 lines. E-20 1, E-21 3, N-51 1; part 10 owes
  the user-facing 32 MiB branch check, the tail-call delta read and
  division as calls. Outcome in the part 6 RFC.
- 2026-11-28: part 6's `linux-core` passed (71 passed); `arm32/codegen`
  pushed and opened as fork PR 16 (number 15 was taken).
- 2026-11-28: part 7 planned (`rfcs/part-07-aapcs32/aapcs32-rfc.md`), all
  five decisions accepted: `layout/abi/arm32.zig` and `Target.arm32`
  (D1), I128, U128 and Dec as 16-byte composites (D2), the LLVM backend
  keeps its arm32 panic (D3), the shape tests that run programs go to
  part 10 (D4), 64-bit `CallBuilder` arguments from memory only (D5).
- 2026-11-29: part 7 commits 1 and 2 on `arm32/aapcs32` (local, head
  `8c64c0cd97`): the classifier and the AAPCS32 register and stack
  assignment with `PhysicalArg.split`. Review N-53 to N-57: the
  classifier's word count overflowed for a composite over 1,020 bytes
  (N-54, fixed in commit 1; the reference has the same bug).
- 2026-11-29: part 7 commits 3 and 4 (head `248413f978`): `CallBuilder`'s
  arm32 arms and float arguments and results by register number. Review
  N-58 to N-60. All four oracles passed; `linux-core` passed (71 passed,
  74 min). Opened as fork PR 17.
- 2026-11-29: reviewed the part 7 notes and PR 17's description (N-61 to
  N-64): one sentence about test names in the PR, the Outcome's decision
  labels and counts, the memory figure in the timings, and part 8's
  order in the README.
- 2026-11-29: part 10's RFC accepted, alternative 1 for D1 to D7: 64-bit
  values in memory (D1), 128-bit values as four words (D2), arm32 driver
  unit tests from the first PR with no target selecting arm32 until the
  last (D3), linked objects under local qemu before arm32 is turned on,
  with CI in part 8 and the eval corpus in part 9 (D4), an error for SIMD
  until part 11 (D5), routing by word size and then layout (D6), and five
  stacked PRs, 10a to 10e (D7).
- 2026-11-29: the fork's GitHub stack was recreated (S-1 to S-3,
  alternative 1 each). Stack 15 (base `main`, PRs 12, 13, 14, 16, 17) was
  dissolved. Stack 18 (https://github.com/InvisOn/roc/stack/18) has the
  base `isa-word-size` and PRs 13, 14, 16, 17; PR 12 stays open against
  `main`, outside the stack. No branch, PR base or head changed. Part 10's
  PRs go on top of stack 18, each added when it is opened; 10a starts from
  `arm32/aapcs32`. `isa-word-size` must not be deleted while it is the
  stack's base.
- 2026-11-29: 10a's step RFC accepted, alternative 1 for D1 to D5, after a
  review (N-65 to N-70, all approved; option 1 for N-66). D3 moves 15
  functions' plumbing sites to 10c, 10d or 10e, so 10a keeps 85 arms and
  66 uses. U64, I64 and F64 count as two words between Roc procedures, and
  one that does not fit in the registers is passed by pointer (D4). The
  check for unmarked sites (N-65) is in
  `rfcs/part-10-wide-values/unmarked-sites.tsv`. No code or branch yet.
- 2026-11-29: N-71 to N-73, option 1 each: compares get the same fix as
  moves (N-71), 10d fixes the compiler's word size in `static_data.zig`
  (N-72), and a function belongs to the PR that handles its values
  (N-73). Created `arm32/driver-plumbing` from `arm32/aapcs32`
  (`248413f978`), local only, and started commit 1.
- 2026-11-29: 10a commit 1, `fb778206e8`, after a review (N-74 to N-76
  approved, option 1 for N-75). The D2 test also checks the arithmetic,
  the build test references the 29 functions it missed, and the helper
  asserts that its registers differ. The check list, `zig fmt` and the
  `source` shard passed. No code pushed to GitHub. The relative oracle
  against `248413f978` passed.
- 2026-11-29: 10a commit 2 (E-20), `04257875e5`, after a review with no
  findings. The check list, `zig fmt` and the `source` shard passed. Its
  oracle against `fb778206e8` passed. No code pushed to GitHub.
- 2026-11-29: 10a commit 3, `e0e3f4abb5`, after a review (N-77 to N-80
  approved, option 1 for N-77 to N-79). It also has `boolRetReg`,
  `emitTrap` and `emitJumpPlaceholder` (N-77), arm32's `emitShiftImm`
  treats a shift by 0 as a move (N-78), the comment on LR is updated
  (N-79), and `emitAddImm` replaces `emitAddrOf` (N-80). It finishes 43
  of 10a's marked sites. The check list, `zig fmt` and the `source` shard
  passed. Its oracle against `04257875e5` passed. No code pushed to
  GitHub.
- 2026-11-29: 10a commit 4, `24e9849ae3`, after a review (N-81 and N-82
  option 1, N-83 and N-84 approved). arm32's planned slots and
  `StmtScratch.finish` stay in this commit (N-81). Discriminant reads
  from memory load only the discriminant's bytes, and 10d's similar read
  is in `unmarked-sites.tsv` (N-82). A duplicate constant-store helper is
  gone (N-83), and the tests use `std.testing` checks (N-84). It finishes
  55 of 10a's marked sites. The check list, `zig fmt` and the `source`
  shard passed. Its oracle against `e0e3f4abb5` passed. No code
  pushed to GitHub.
- 2026-11-29: 10a commit 5, `0db7213058`, after a review (N-85 and N-86
  option 1, N-87 approved). It includes the two helpers that address or
  copy incoming stack arguments (N-85). Callers also check locations
  whose size is known (N-86), and a comment now covers arm32 (N-87). It
  finishes 29 of 10a's marked sites. The check list, `zig fmt` and the
  `source` shard passed. Its oracle against `24e9849ae3` passed. No code
  pushed to GitHub.
- 2026-11-29: 10a commit 6, `2f1487d964`, after two reviews. It has
  arm32's code references, patches and excerpts.
  `emitRelocatableExpectSite` moves to 10e (N-88, option 1). The review
  added tests for reference-count helper and linked references and for
  exact reset bytes, and fixed a comment (N-89 to N-91). Four cases keep
  their offset reads, and 10d updates the shared comments that name only
  ADR/LEA (N-92 and N-93, option 1). It finishes 22 of 10a's marked
  sites. The check list, `zig fmt` and the `source` shard passed. Its
  oracle against `0db7213058` passed, run on a temporary snapshot with
  the same files. `linux-core` passed on those files (71 passed, 0
  failed, 36 skipped). This is 10a's last commit.
- 2026-11-29: pushed `arm32/driver-plumbing` (`2f1487d964`) and opened
  it as fork PR 19, into `arm32/aapcs32`. It is now last in stack 18 (13,
  14, 16, 17, 19).
- 2026-11-29: 10b's step RFC (`10b-wide64-rfc.md`) accepted after a
  review: D1 to D6 option 1, N-94 and N-95 option 1, N-96 to N-99
  approved. 10b has 21 arms and 150 uses, and 10c has 23 and 155. All
  hashing work moves to 10c (N-94). 10b checks that Zig's compiler-rt has
  the `__aeabi_*` functions before it writes any division code. **Part 8
  must check that real arm32 links provide them** (N-95). No 10b code has
  been written.
- 2026-11-29: 10b's work before any code is done. Its compiler-rt check
  passed for both arm32 targets. The reading found two more U32 and I32
  overflow problems, which D2 covers. The unchecked divisions it found
  cannot divide by 0 or -1. The size estimate is now 1,900 to 3,100
  lines with tests. 10b is now two stacked PRs (N-100, option 1):
  **10b** has the 64-bit helpers, integer arithmetic, shifts,
  comparisons and division. **10b-2** has unary operations, bit counts,
  conversions and floats. 10b has 8 arms and 83 uses, and 10b-2 has 13
  and 67.
- 2026-11-30: 10b commit 2 (its first code commit), `5ce17a1a38`, after
  a review. It has arm32's 64-bit pair, argument and result helpers, and
  128-bit stores one word at a time. It also reuses
  `normalizeIntegerWidthInReg` (N-101, option 1), adds a debug check for
  the size of 64-bit stack values (N-102) and adds tests (N-103). It
  finishes 26 of 10b's marked sites and 2 unmarked entries. N-101 moved
  6 uses, so 10b has 8 arms and 89 uses, and 10b-2 has 13 and 61. The
  check list, `zig fmt` and the `source` shard passed. Its oracle
  against `2f1487d964` passed. **10e's linked tests must run
  both list checks that return a U64.** No code pushed to GitHub.
- 2026-11-30: 10b commit 3, `d157b441cc`, after a review. It has arm32's
  word and 64-bit add, subtract, multiply, shift, bitwise and compare
  code, with the overflow checks. The review found no wrong generated
  code. N-104 to N-107 are approved and included. N-108 (option 1) moved
  3 uses to 10d, so 10b has 8 arms and 86 uses, and 10d has 21 and 70.
  Commit 4 stays in 10b (N-109, option 1). Commit 3 finishes 6 arms, 45
  uses and 2 unmarked entries. The 1 arm and 16 uses left in 10b are all
  for commit 4's division, remainder and modulo. The check list,
  `zig fmt` and the `source` shard passed, and 867 backend tests passed.
  Its oracle against `5ce17a1a38` passed. **Commit 4 must test each
  operation through `generateIntBinop`, at both sizes. 10e's linked tests
  must cover both limits of the narrow crash checks.** No code pushed to
  GitHub.
- 2026-11-30: 10b commit 4, `bb3d7366a3`, after a review. It has arm32's
  integer division, remainder and modulo, which call four `__aeabi_*`
  functions, and `generateIntBinop` now compiles whole. The review found
  no wrong arithmetic. It includes N-110 (option 1: four tests from
  commit 3 no longer depend on host addresses) and N-113 (option 1: the
  tests compare symbol scopes). N-111 (option 1) keeps native execution
  of these calls an invariant error until part 9. **No earlier part may
  select native execution for arm32, including 10e.** N-112 (option 1)
  needs a separate upstream fix. **Part 11 cannot start before that fix
  lands.** This commit finishes 10b's last arm and 16 uses, so all 8
  arms and 86 uses are done. 10b adds 1,781 lines and removes 167. The
  check list, `zig fmt` and the `source` shard passed, and 870 backend
  tests passed. Its oracle against `d157b441cc` passed. `linux-core` passed
  at its head (71 passed, 0 failed, 36 skipped). **10b is open as fork
  PR 20**, on top of PR 19 and in stack 18.
- 2026-11-30: 10b-2 commit 5, `b7e9c1cce1`, after a review. It has
  arm32's bit counts, integer conversions (including to floats),
  negation and bitwise not. It also has the I64 absolute value, the U64
  and I64 absolute difference and the I64 lowest-value check, which 10c
  will connect. The operations are now helpers that unit tests can call.
  The review found no wrong generated code. It includes N-115 (a
  corrected comment), N-116 (a restored explanation) and N-117 (a test
  for `signExtendGeneral`), all option 1. N-114 (option 1) moved 128-bit
  negation and bitwise not to 10c. 10b-2 now has 12 arms and 55 uses,
  and 10c has 24 and 161. Commit 5 finishes 6 arms and 49 uses, so 6
  arms and 6 uses are left for commit 6. The check list, `zig fmt` and
  the `source` shard passed, and 877 backend tests passed. Its oracle
  against `bb3d7366a3` passed. **10b-2 has not been pushed to GitHub.**
- 2026-11-30: 10b-2 commit 6, its last, is written but not committed,
  and its review is in progress. It has arm32's float comparisons,
  arithmetic, square roots, F32 and F64 conversions, F64 bits, float
  builtin calls and float to string. The generated code for 25 sequences
  ran under qemu on the desktop. All 764,992 cases were right, including
  comparisons with NaN on the left, the right and both sides. This does
  not cover builtin calls, float to string, number parsing or whole Roc
  programs. `generateNumFromStr` needs no change, because copying its
  result uses the size from the layout. A new test covers it. This
  finishes 10b-2's last 6 arms, 6 uses and 2 unmarked entries. The check
  list, `zig fmt` and the `source` shard passed, and 884 backend tests
  passed. Its oracle and 10b-2's `linux-core` have not run yet. **10e's
  linked tests must still run the NaN comparisons (N-99).**
- 2026-11-30: parts 8, 9 and 10 renumbered to follow the order of the
  work. Old to new: 10 to 8, 8 to 9, 9 to 10. The rest keep their
  numbers. PRs 10a, 10b, 10b-2, 10c, 10d and 10e are now 8a, 8b, 8b-2,
  8c, 8d and 8e. `rfcs/part-10-wide-values/` is now
  `rfcs/part-08-wide-values/`, and its two step RFCs start with 8a and
  8b. Steps and decisions named after those PRs change with them: 10b D1
  is now 8b D1. N numbers, branch names and fork PR numbers do not
  change. The entries above use the old numbers, and so do the RFCs for
  parts 1 to 3.
- 2026-11-30: renumbered again, so each part has a plain number and
  wide-values' PRs are parts of their own. Old to new: 8a to 8, 8b to 9,
  8b-2 to 10, 8c to 11, 8d to 12, 8e to 13, 9 (targets) to 14, 10 (host)
  to 15, 11 (SIMD) to 16, 12 (docs) to 17. From the numbers before
  today: 10a to 8, 10b to 9, 10b-2 to 10, 10c to 11, 10d to 12, 10e to
  13, 8 (targets) to 14, 9 (host) to 15, 11 (SIMD) to 16, 12 (docs) to
  17. Parts 0 to 7 keep their numbers. The RFC folder is now
  `rfcs/part-08-13-wide-values/`. Its step RFCs are now
  `part-08-plumbing-rfc.md` and `part-09-10-wide64-rfc.md`. 8a D3 is now
  part 8's D3, and 8b D1 is now part 9's D1. The branch RFC's decisions
  are called the wide-values RFC's D1 to D7. N numbers, branch names and
  fork PR numbers do not change. Entries above this one, and the RFCs
  for parts 1 to 3, use the old numbers.
- 2026-11-30: part 10 (was 10b-2) commit 6, `a3d7e9bce4`, after a review.
  This is its last commit. The review found no wrong code, and the tests
  caught all 28 deliberate mistakes. It includes N-118 (option 1: the
  number-parsing test checks that registers are freed). The check list,
  `zig fmt` and the `source` shard passed, and 884 backend tests passed.
  Part 10 adds 1,310 lines and removes 317. Commit 6's oracle against
  `b7e9c1cce1` passed. `linux-core` passed at the head (71 passed, 0
  failed, 36 skipped). **Part 10 is fork PR 21**, on top of PR 20 and
  last in stack 18. The descriptions of PRs 19 and 20 now say part 8 and
  part 9.
- 2026-11-30: part 11's RFC (`part-11-12-wide128-rfc.md`) has D1 to D5
  accepted, all option 1 (D2 only if its caller check passes). After a
  review, the RFC is accepted with N-119 to N-125, all option 1. They add
  eight unmarked entries to part 12, which now has 29. Commit 1's checks
  are done. N-126 (option 1) keeps D2's rule strict, so D2's caller check
  passes. Part 14 must test that a program that returns a vector gets the
  SIMD error, and part 17 needs its own code for storing vector results.
  Commit 2, `de57a4d058`, adds 643 lines and removes 46. Its review found
  no wrong code, and the tests caught 27 of 28 deliberate mistakes (a unit
  test cannot check the other). It includes N-128 (option 1: the test that
  saves a checked result also covers a local that already has a slot, and
  checks that registers are freed). The check list, `zig fmt` and the
  `source` shard passed, and 890 backend tests passed. Its oracle against
  `a3d7e9bce4` passed. Commit 3, `4e7816bf80`, adds 508 lines and removes
  97. Its review found a real bug: on arm32, a 128-bit shift whose count
  was marked as 128 bits stopped the compiler (N-129, option 1: the count
  keeps its own size on arm32). It also includes N-130 (option 1: the Dec
  multiply test uses `dec_mul`), N-131 (option 2: the shift count is
  always extended), N-132 (option 1: no special case for checked Dec
  division) and N-133 (option 1: a test that Dec math calls free their
  registers). The check list, `zig fmt` and the `source` shard passed, and
  896 backend tests passed. Its oracle against `de57a4d058`
  passed. Part 14 must test real 128-bit shifts. **Part 11 is fork PR
  22**, on top of PR 21 and last in stack 18. It was opened on
  2026-12-01. Part 11 stays one PR (N-127, option 1). Commit 4,
  `23b47edc33`, adds 977 lines and removes 204. A review on 2026-11-30 and
  2026-12-01 read the final changes of commits 3 and 4 from start to
  finish and found no new wrong code. Commit 4 includes N-134, N-135,
  N-138 and N-139. N-134 to N-139 were decided on 2026-12-01, all option
  1, and the parts 11 and 12 RFC lists them. The check list, `zig fmt` and
  the `source` shard passed, and 905 backend tests passed. Its oracle
  against `4e7816bf80` and part 11's `linux-core` both passed. Part
  11 is +2,108/−327 by Git's histogram method, and +4,896/−3,115 by its
  default method. D5 splits part 11: it keeps 128-bit values and Dec, and
  the new part 12 has hashing, call results and entry points. Old to new: 12 to
  13, 13 to 14, 14 (targets) to 15, 15 (host) to 16, 16 (SIMD) to 17, 17
  (docs) to 18. Parts 0 to 10 do not change. Part 12's two commits are
  written but not reviewed or committed. Commit 5 (+644/−133) includes
  N-140 and N-141 (both option 1, decided on 2026-12-01), and its full
  checks passed. Commit 6 (+342/−18) is a first version. Part 11 has 11 arms and 134
  uses, and part 12 has 13 and 27. The totals are still 189 and 470. The
  RFC folder is now `rfcs/part-08-14-wide-values/`. The entries above use
  the old numbers.
- 2026-12-02: **part 12 is fork PR 24**, on top of PR 22 and last in
  stack 18. Commit 5, `37ff98d74e`, adds 644 lines and removes 133.
  Commit 6, `720b9f88eb`, adds 356 and removes 22. Part 12 is
  +1,000/−155 by both of Git's diff methods. Each commit passed the check
  list, `zig fmt` and the `source` shard, and its oracle against its
  parent. Part 12's `linux-core` passed. Commit 6's review found N-142
  (the argument test now checks that saved arguments are passed on) and
  N-143 (a comment), both option 1. Before those, C code compiled by GCC
  called the generated entry points under qemu, and 507 cases matched.
  While reading for part 13, N-144 turned out to be an upstream bug:
  growing a list of zero-sized items never checked the new length. On
  wasm32, `append_range_within`, `append_sublist`, concat, append and
  prepend wrapped it at 2^32. On 64-bit, a count of 2^64 - 1 gave a
  length of zero with LLVM and crashed the compiler in the interpreter.
  The fix limits such a list to `RocList.max_zero_sized_capacity` items
  and crashes past that, with the message an allocation that does not
  fit gives. It is fork PR 23, `fix/zero-sized-list-length`, on top of
  upstream `main` at `4962c6b3f1`. The fork's `main` was fast-forwarded
  to that commit. Part 13 must follow the same limit on arm32: 2^31 - 1.
- 2026-12-05: **part 13 is fork PR 25**, on top of PR 24. Commit 1,
  `7d74c9d3f9`, has list counts, copies and collection builtins. Commit
  2, `a1b932e888`, has the shared arm32 frames, dynamic stack space,
  `ArgPlacer` and the tail-call exit (D8). Part 13 is +1,012/−271. Each
  commit passed the check list, `zig fmt`, the `source` shard and its
  oracle against its parent. Commit 2's tests caught 8 of 8 deliberate
  mistakes. Part 13's `linux-core` was still running when the PR opened.
  A search of the whole stack found four of our labels in code and
  messages ("part 4's CPU floor" in `elf.zig`, "upstream issue 13648" in
  a comment and a message, "upstream's shared" in a message). The 31
  commits from "Write arm32 objects as ELF32" up were rebuilt with only
  those lines changed, and the 9 branches from `arm32/elf32-objects` up
  were force-pushed with leases. A first probe for part 14 is in
  `rfcs/part-08-14-wide-values/part-14-probe.md`.
- 2026-12-04: **upstream merged PR 12983** (parts 1 to 3) as
  `698526b43b`, at the head `7a684b27af` of `isa-word-size`. The fork
  stack from part 4 up still sits on `isa-word-size`; moving its base to
  upstream `main` is step 7 of "How each PR is made".
- 2026-12-05: **part 14 is fork PR 26**, on top of PR 25: `ac7c001aa4`
  refuses programs that reach SIMD or outgrow arm32's branches,
  `856b0f88f1` compiles whole procedures, and `160d3be284` turns arm32 on
  with linked tests under qemu (29 cases). Part 14 is +1,591/−185. Each
  commit passed the check list, and the oracle found no differences from
  part 13. The two-word masked compare has byte tests but no linked case;
  it goes on the testing plan.
- 2026-12-05: **part 15's RFC accepts D1 to D7**, and part 15 is in
  progress on `arm32/targets` (not pushed). The first real arm32 builds:
  the `int` app built with `roc build --target=arm32musl --opt=dev` runs
  under `qemu-arm-static -cpu cortex-a9` and prints what the x64musl build
  prints; arm32linux builds; all 150 `fx` cases cross-build. They found a
  dev backend bug (frame callables marked with the 64-bit frame marker),
  that part 14's linked tests never ran Boxy, and that the interpreter
  link did not root hosted symbols. All three are fixed in part 15, and
  the linked tests now pass 62 of 62 runs under both strategies.
- 2026-12-05: **part 15 is fork PR 27**, six commits on part 14
  (+729/−127). Its RFC records the review of the six commits and one
  item for the testing plan: CI builds the arm32 `fx` cases but runs
  none of them.
- 2026-12-06: **part 16's RFC accepts all eight decisions.** `roc` built
  for arm32 and run under qemu showed three breakages: deep recursion
  and a crash inside a builtin stop the compiler, and `roc app.roc`
  panics in the LLVM run shim. `roc build --opt=dev` works. Building `roc`
  for arm32 needs about 15 GB of RAM; an uncapped build ran the desktop
  out of memory, so it now runs with `-j3` in a memory-capped unit.
- 2026-12-06: **part 16's first PR (D8, the run shim) is in progress** on
  `arm32/run-shim`. With the arm32 data layout and the arm32 C ABI
  picked in both places that map an architecture to its ABI, the shim
  now generates. The dev run then fails to link: the arm32 Boxy runtime
  needs the division helper `__udivsi3`, which the run path's link
  does not provide (`roc build` gets it from the builtins object). The
  proposed fix, bundling compiler-rt into the arm32 Boxy runtime object,
  waits for the owner's OK. Side note for the PR: the two
  architecture-to-ABI mappings (`MonoLlvmCodeGen.abiTarget` and the
  CLI's ABI digest) already disagree for wasm32.
- 2026-12-06: **parts renumbered: part 16 split into three parts.** Part
  16's RFC made it three PRs, and every PR from part 4 on is its own
  part, numbered in the order of the work: 16 the run shim (D8), 17 the
  host runtime (D2 to D7), 18 SIMD (was 17), 19 the switch to native
  in-process evaluation (D1, was the end of 16), 20 docs and the
  required lane (was 18). Entries above use the numbers of their time.
- 2026-12-06: **part 16 cannot be run end to end on its own.** A dev run
  needs the switch (part 19) and the interpreter needs the trampoline
  (part 17), so part 16 is tested with unit tests against clang's
  parameter types (owner's choice). Comparing with clang showed that
  8-byte-aligned structs would go in the wrong registers; the shared
  C-ABI code gains a `words` carrier for arm32 structs. The compiler-rt
  fix moves to part 19.
- 2026-12-06: **part 15 fixed and force-pushed** (PR 27, head
  `50c3114b0d`): 11 `dev_object_*` snapshots still expected
  `NOT_IMPLEMENTED` for the arm32 targets that commit 3 added to
  `dev_object_targets`. The new expected values are folded into commit 3.
  The snapshot tests are now on every part's check list. Upstream `main`
  fails the same 12 LSP rename tests as part 15 on this machine; they go
  on the testing plan.
- 2026-12-06: **part 16 reviewed, two problems fixed.** A struct whose
  size is not a multiple of 4 (three 16-bit fields, five bytes) passed
  its last word as a full 4 bytes, so the shim read and wrote past the
  value; it now moves only the value's own bytes, and a new test fails
  without the fix. A comment in `markRegisterOverflow` said arm32 never
  reaches it "because abiTarget never returns arm32", which part 16 makes
  false; it is still unreachable because roc refuses `--opt=speed` for
  32-bit targets (checked), and the comment now says so.
- 2026-12-06: **part 16 pushed as fork PR 28** (`arm32/run-shim`, head
  `7630e36eb7`, two commits, +262/−8), stacked on PR 27. Each commit
  passed on its own; the head passed all unit tests with snapshots
  except the 12 LSP rename tests upstream `main` also fails here.
- 2026-12-06: **part 17 started** on `arm32/host-runtime`, from
  `arm32/run-shim`. Zig's build runner runs arm32 test binaries under
  qemu with `-fqemu`, so the host-runtime tests run as
  `zig build run-test-zig-module-<name> -Dtarget=arm-linux-musleabihf
  -Dcpu=generic+v7a+vfp3+neon -fqemu`. D2 (setjmp/longjmp) and D3 (the
  evaluation-stack switch) pass there. Found on the way: two
  stack-overflow tests failed on arm32 already at part 16, because the
  crash handler read no stack pointer from an arm signal context and fell
  back to bounds that are wrong for a static-musl main thread; it now
  reads `arm_sp`, and all stack tests pass. `src/base` cannot import the
  backend's `Isa`, so D3's gate is a switch on the CPU architecture.
- 2026-12-06: **part 17: the interpreter runs real platforms on arm32.**
  With D7's trampoline, `roc --opt=interpreter` under qemu prints
  "Hello, world!" and `abi_call_shapes.roc`'s seven lines exactly as on
  x86_64. Of the breakage programs, three report exactly as on x86_64.
  Two differ until part 19, because arm32 evaluates compile-time code
  with the interpreter: Dec division by zero gives the same message at
  a different source location, and deep recursion prints the stack
  overflow message and exits 134 instead of reporting a compile error
  (before part 17 it crashed the compiler). D4 keeps the freestanding
  build's wasm backend as it is, unlike the reference. D6 has no caller
  or runnable test before part 19. Already broken at part 16: the
  `SmallStringInterner` CompactWriter round-trip test crashes on arm32
  with "incorrect alignment"; recorded for later.
- 2026-12-06: **D6 (the splice stub) moves from part 17 to part 19**
  (owner's decision). `isa.host` stays null on arm32 until the switch,
  so in part 17 nothing would call the stub and its test would be
  skipped; the libcall test D6 named is Windows-only. Part 19 brings the
  stub with its first caller.
- 2026-12-06: **stack 18 brought up to date.** The fork's GitHub stack
  (https://github.com/InvisOn/roc/stack/18) held 9 PRs, up to #24. PRs
  #25 to #28 (parts 13 to 16) were added with
  `GH_REPO=InvisOn/roc gh stack link 18 <PR URLs>`; no branch, base or
  head changed. Without `GH_REPO` (or with bare PR numbers) the
  command looks the numbers up in upstream roc-lang/roc. Each new part's
  PR is added to stack 18 when it is opened.
- 2026-12-06: **part 17: the eval corpus on arm32.** The ReleaseSafe
  arm32 eval runner (23 min to build, up to 16 GB) ran all 2,738 cases
  under qemu in 22 minutes. The interpreter matched every case that
  finished. The runner still tried wasm (it hard-coded wasm as
  available; fixed). 29 cases crash during compile-time evaluation,
  which on arm32 uses the interpreter: 24 "recursive nominal" cases hit
  `native_root_export` invariants (a null boxed payload, a tag that
  matches no variant), and 5 nested-lambda cases segfault. Forcing
  x86_64 to evaluate compile-time code with the interpreter: the 24 pass
  there (so they are 32-bit bugs), and the 5 crash there too (an
  existing bug in the interpreter's compile-time path on every host,
  which arm32 leaves with part 19). The laptop passes all native unit
  tests, including the 12 LSP rename tests that fail on the desktop.


- 2026-12-06: **part 17 committed** on `arm32/host-runtime`, 8 commits
  (`75aeda7575` to `12ae3ae10c`), 12 files, +591/−58, after the owner's
  review. The image builder now reads stored images at the 64-bit layout
  (28 eval cases fixed on arm32). The review added an arm-only test that
  checks every register longjmp restores (it fails and names the register
  when setjmp skips d15 or loses r11), and `it eq` in longjmp. Each commit
  passed format, unreachable rationale, tidy and its own tests; the head
  passed all 10,048 native unit tests and the snapshots. The eval corpus
  on arm32 under qemu: 2,678 passed, 0 failed, 5 crashed.
- 2026-12-06: **part 17 is fork PR 29** (https://github.com/InvisOn/roc/pull/29),
  `arm32/host-runtime` (head `12ae3ae10c`) onto `arm32/run-shim`, added to
  stack 18. Next: part 18, starting with the N-112 fix (already written and
  tested in `.workspaces/arm32-p18-n112`).
- 2026-12-07: **part 19 started.** The commit split is approved: (1) the
  arm32 splice stub, (2) compiler-rt in the arm32 Boxy runtime object,
  (3) `usize` sizes in the run-image link, (4) the switch itself, which
  also reports `CodeTooLarge` from compile-time evaluation (the owner
  chose one commit for both), and (5) maybe CI and test changes. The
  reference has the stub but no `isa.host` and no `CodeTooLarge`, so
  most of part 19 is new code.
- 2026-12-07: **part 19 probe build.** Building `roc` for arm32 with the
  switch on fails in semantic analysis, so each round takes only 2 to 3
  minutes. Round 1: two `u64`/`usize` mixes in `run_image_link.zig`, and
  `CodeTooLarge` unhandled in compile-time evaluation, the inspected
  evaluator (REPL, `roc test`) and glue. Round 2, after adding
  `CodeTooLarge` to the finalizer's error set: six exhaustive switches that
  must name it, `releaseLinkedCode` clearing a relocation list arm32's
  emitter does not have, and a `u64` test counter passed as `usize`.
- 2026-12-07: **part 19 probe, round 3 builds; the first run stops.**
  `roc` for arm32 builds with the switch on (16 GB peak at `-j3`). Under
  qemu, `roc test` on a small module panics: compile-time evaluation loads
  each cached module as a relocatable object (hosts without unit images,
  which includes arm32), and the vendored loader
  (`vendor/relocatable_loader`) reads only ELF64 x86_64 and aarch64. arm32
  needs ELF32 parsing and its relocations (`R_ARM_ABS32`, `R_ARM_CALL`,
  `R_ARM_JUMP24`, `R_ARM_MOVW_PREL_NC`, `R_ARM_MOVT_PREL`) with call stubs.
  The reference does not have this either (its upstream predates the
  path). Also found: the loader path treats a failed composition as a
  compiler bug, but composition returns `CodeTooLarge` on arm32. Waiting
  for the owner's decision.
- 2026-12-07: **part 19: compile-time evaluation runs natively on arm32.**
  With the loader taught 32-bit Arm ELF objects (D9) and the `__aeabi_*`
  division and conversion helpers bound to the compiler's own compiler-rt,
  the arm32 `roc test` under qemu passes a small module's tests with native
  code. Found on the way: the loader did no instruction cache flush on
  Linux (now done for arm32), and upstream's loader tests run in no build
  step (the file did not compile).
- 2026-12-07: **part 19: `roc app.roc` with the dev backend stops at the
  run image.** A dev run hands its code to the machine-code shim in a
  child process, which applies no arm32 relocations
  (`UnsupportedDevRunRelocation`, also reported as an "unreported error").
  The reference does not have this either. Waiting for the owner's
  decision.
- 2026-12-07: **part 19: `roc app.roc` works on an arm32 host** (under
  qemu, dev backend). D10 (accepted): the run image gains arm32 call and
  movw/movt records (format version 13), and the machine-code shim lists
  arm and writes an 8-byte `ldr pc` jump stub; the shim already applied
  arm32 fields through the shared relocation code and flushed the
  instruction cache. Hello world prints, and `abi_call_shapes.roc` prints
  exactly what x86_64 prints.
- 2026-12-08: **the stack is based on an integration branch.** The fork's
  `main` was fast-forwarded to upstream `c26ff895f6`, and the branch
  `arm32-dev-backend` was cut from it. GitHub refuses to change the base
  of a stacked PR, so stack 18 was unstacked, PR 13 (part 4) was
  retargeted from `isa-word-size` to `arm32-dev-backend`, and PRs 13 to
  31 were linked again as stack 32
  (https://github.com/InvisOn/roc/stack/32). PR 13's diff is unchanged:
  `isa-word-size` is in upstream `main`. GitHub marks PR 12
  (`isa-word-size`) as merged into `arm32-dev-backend`. No stack branch was
  rebased; they still sit on `isa-word-size`'s head `7a684b27af`.
- 2026-12-08: **part 20 is fork PR 34, on a fix PR.** The laptop ran
  every Linux step of the arm32 CI jobs. All passed except the eval
  corpus: one crash, "issue 11698: nested stateful ifs (specialize=no)",
  an integer overflow in `SingleThreadArena` reached from the
  known-tag-jump pass. The pass kept every rejected candidate's
  allocations, so its memory grew with the square of the jumps (3 GB on
  arm32). The fix (fork PR 33, `fbc4b44fde`, its own PR so it can go
  upstream as a cherry-pick) marks the arena before each candidate and
  restores it after a rejection: the case peaks at 346 MB, and the corpus
  is 2,681 pass, 0 fail, 0 crash, 57 skip. Part 20's 3 commits sit on it
  (`05951a6a30`); both PRs are in stack 32.
- 2026-12-21: this log stopped at 2026-12-08. Since then:
  - parts 21 and 22 became fork PRs 35 and 36
  - every commit was reviewed, and the fixes were folded in
    (`review-plan.md`)
  - the small PRs were made again with the fixes (stack 57), then rebased
    onto upstream `444f83c5ba` (stack 78)
  - that was collapsed into `arm32-ARMv7-A`, fork PR 79
  - the arm32 suites passed on a Pi 3 and a Pi 5
- 2026-12-21: opened upstream as draft PR 14096. The three fork stacks were
  closed.
- 2026-12-21 to 2026-12-23: more rounds on the same branch, each rebased,
  tested and pushed. They added:
  - unwind tables for C++ and Rust exceptions (`.ARM.exidx`)
  - headerless apps, and `arm32linux` for `test/fx` and `test/fx-open`
  - dev as arm32's default, with `--opt=size` and `--opt=speed` refused
  - branch islands, so a whole program can be any size
  - a Zig glue error for arguments that Zig passes wrongly
  - five arm32 CI jobs on every pull request
- 2026-12-23: PR 14096 marked ready for review. Every suite passed on a Raspberry Pi 3 and a Raspberry Pi 5 at
  `6871a5fd30` (`reviews/r12-final/`).
- 2026-12-26: rebased onto upstream `db3240967f`, 159 commits, pushed as
  `7b22a23dff`. The rebase showed that arm32 missed upstream's new overflow
  check in `Dec.abs_diff`; fixed in the last commit.
