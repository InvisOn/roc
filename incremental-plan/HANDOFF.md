# Incremental Plan: handoff

> **2026-12-26: the arm32 work is upstream PR 14096, open and ready for
> review. For the current state and next steps, read the box at the top of
> [README.md](README.md).** "Where things stand", "Next: part 19" and the
> October sections are records. Still in use here: the machine setup, the
> relative oracle, the reminders under "Open decisions", and "Rules for the
> PRs".

Written 2026-10-24, for picking the plan up on another machine. The plan
itself is in `README.md`. The review findings for each fork PR are in
`pr-review.md`. This page says where things stand, what to do next, and how
to set up and check the work.

**Updated 2026-12-05:** "Where things stand" and "Next" were current then.
The dated October sections and "Open decisions" are kept as a record of
the part 1 fold; their PR numbers and steps are out of date.

Upstream `main` was at `9b119d59e4` when this was written, and at
`04d6133c76` later that day, when fork `main` was fast-forwarded to it. On
2026-10-25 upstream `main` is at `629c3e0e2d`, and on 2026-10-26 at
`26436de489` (28 commits past `dispatch/isa`'s base).

### Changes since `9b119d59e4`

- Upstream added 11 commits. One of them evaluates compile-time values in
  the interpreter on hosts without native code generation (`c6154cb220`). It
  matters for the sync, not for the fold.
- Of the files the fold changes, only `src/eval/test/lir_inline_test.zig`
  changed upstream, and that was a test appended at the end of the file. A
  conflict there, if any, is two tests side by side.
- Upstream PR 12546 fixed 12531 (merged as `8b2888516b`).

## Upstream `main` compiles again (2026-10-25)

Note: on 2026-10-25 the fork's history was rewritten to remove machine
names, so every commit on `claude/arm32-dev-backend-reference` got a new
hash. The hashes of our commits in this file are the new ones. Upstream
hashes did not change.

Upstream `main` did not compile from `6d72ef4d1b` until PR 12557 merged as
`f6c6cfb3d2` (draft 37). Rebase onto `upstream/main` again. The sync
machine merged `f6c6cfb3d2` as `04a0fb0ffc`, and it passed every check.
In that merge, both `LirCodeGen.zig` conflicts took upstream's side: the
128-bit `list_get_unsafe` index cases and the byte-store shifts are gone,
so a rebase hits the same two conflicts if `dispatch/isa` changed that code.

Also from upstream today:

- Upstream fixed draft 14 (fork PR #6, the `list_get_unsafe` index width)
  in `8a64a61258`. PR #6 can be closed once you've checked it.
- Upstream fixed draft 19 (the byte-store shifts) in `5300d1ee60`, and
  draft 10 (recursive keys in loaded images) in `6d72ef4d1b`.
- Boxy calls now pass layout numbers as patchable runtime references
  (`emitRuntimeRefInto`, `addRuntimeLayoutArg`). Every code generator needs
  `emitPatchableImm32` and `patchImm32`. The reference branch adds the arm32
  pair (MOVW/MOVT) in its merge of `414a19203e`.

## Step 5 will conflict with upstream `478cff9095` (2026-10-26)

Upstream `478cff9095` rewrote the erased-callable code that step 5 changes
(`772baf1e39`, the `erased_layout` helper, and `6f2b3a4efc`, sizing new
payloads). When `dispatch/isa` moves to an upstream at or past
`478cff9095`, expect conflicts in the same places.

- Upstream now writes the closure metadata only when the program uses the
  Boxy runtime (`self.store.runtime_contract == .boxy`). Keep upstream's
  checks and put the word-sized `erased_layout` code inside them.
- Upstream added a direct call of erased callables for programs without
  the Boxy runtime. It loads the function pointer with 8-byte loads and a
  store (`.w64`, `LirCodeGen.zig:14373-14377` on upstream). Step 5 must move
  those to the target word size too, or arm32 builds break there.
- Done in fold step 7's rebase (2026-10-26): the first point and the
  payload sizing as described. The direct-call `.w64` loads were left for
  part 3 instead (step 7, option 3): the same function's older closure
  pointer accesses are also `.w64`, and erased-call sites are part 3's
  "Classify" work. arm32 cannot build before part 6 lifts the 8-byte
  assert, so nothing breaks in between. They are on the "left for part 3"
  list in `rfcs/part-01-dispatch-isa/step-6-word-size.md` (removed; at commit `e98aa36c7a`).
- The reference branch resolved this in its merge `f7c1244257`, which
  passed every check. One difference: the reference branch still sizes new
  payloads with `compilerPayloadSize` in the Boxy case. Keep step 5's
  `erased_layout` version there.

## Who does what

- **Desktop PC:** the Incremental Plan PRs (this page).
- **The sync machine** keeps `claude/arm32-dev-backend-reference` merged
  with upstream and fast-forwards fork `main`. It no longer touches the plan
  PR branches, so the two machines don't push to the same branches.
- The merges up to upstream `9b119d59e4` are pushed. The reference branch
  is at `54496c9614`. They carry a temporary fix for upstream issue 12531
  (`dev_object` hashes from a normal build, `3a807f3c88`).

## Set up on a new machine

```sh
git clone git@github.com:InvisOn/roc.git roc_32bit
cd roc_32bit
git remote add upstream https://github.com/roc-lang/roc.git
git fetch origin
git fetch upstream
git fetch origin notes:notes
mkdir -p .workspaces
git worktree add .workspaces/pr-isa dispatch/isa
git worktree add .workspaces/notes notes
```

Fetch each remote on its own, as above. `git fetch upstream origin` treats
`origin` as a refspec.

Install the git hooks from `tools/git-hooks/` on `notes` (its README says
how). They block upstream references, session trailers and unsigned
commits before they reach GitHub.

You need Zig 0.17.1, Python 3 and `gh`. Commits are signed with `-S`. Signing
is set up per machine, so check `git config user.signingkey` and
`gpg.format` first.

The tools from `incremental-plan/tools/` on `notes` (in the worktree above):

- `plan_table.py README.md <step>` prints the plan table for a PR
  description, with that step in bold and no draft numbers.
- `relative_oracle.py --upstream <commit> --merged <commit>` is the relative
  64-bit oracle. For a PR branch add `--apply-a0-to-merged`, which gives the
  PR side the hash mode too (sync merges already have it). It builds both commits as the same compiler version (the
  `git-shim/git` beside it fakes `git rev-parse --short=8 HEAD`) and checks
  that x86_64 and aarch64 output is byte-identical. Run it from the main
  checkout. Its work trees go in `.workspaces/relative-oracle`. It takes
  about 25 minutes with both sides built (about 18 with upstream reused)
  and up to about 18 GB of memory. The two sides build at the
  same time and print each phase's time. Each side's result is saved under
  a key of everything that reaches it, so a rerun on the same base reuses
  the upstream side and says so. A side hashes only once no build is
  running, and one side at a time, which keeps a run under the memory
  limit. Pass `--fresh` for the run before review.
  It needs Python 3.12 or newer. The patches in `tools/a0-patches/` are
  applied after A0, in name order: fixes to A0's own code that only the
  oracle uses (`0001` hashes the eval cases in round-robin shards; it
  halves the hashing). `--self-test` checks the
  script without building. The shim calls `/usr/bin/git`. Change that line
  if git lives somewhere else.

The other machines: the Pi 5 (`<user>@<aarch64-device>`, aarch64) and the Pi 3
(`<user>@<arm32-device>`, 32-bit ARM), on the home network.

## Where things stand (2026-12-08)

(2026-12-26: a record. All parts are now one branch, `arm32-ARMv7-A`, fork
PR #79 and upstream PR 14096. It supersedes stack 32, whose PRs are closed.)

Parts 1 to 3 are upstream: PR 12740 (step 1) and PR 12983 (the rest,
merged 2026-12-04 as `698526b43b`). Parts 4 to 20, and one fix PR between 19 and 20, are a stack of fork PRs,
stack 32 (https://github.com/InvisOn/roc/stack/32; stack 18 until
2026-12-08), each based on the one before. Part 4's base is the
integration branch `arm32-dev-backend`, cut from upstream `main` at
`c26ff895f6`. The branches still sit on `isa-word-size`'s head
`7a684b27af`, which upstream merged and `arm32-dev-backend` contains.

| Part | Fork PR | Branch | Head |
|---|---|---|---|
| base | — | `arm32-dev-backend` | `c26ff895f6` |
| 1–3 | [#12](https://github.com/InvisOn/roc/pull/12) (upstream 12983, merged) | `isa-word-size` | `7a684b27af` |
| 4 | [#13](https://github.com/InvisOn/roc/pull/13) | `arm32/encoder` | `6244fffad0` |
| 5 | [#14](https://github.com/InvisOn/roc/pull/14) | `arm32/elf32-objects` | `f673b85ffa` |
| 6 | [#16](https://github.com/InvisOn/roc/pull/16) | `arm32/codegen` | `68a70426a8` |
| 7 | [#17](https://github.com/InvisOn/roc/pull/17) | `arm32/aapcs32` | `5b89662ed1` |
| 8 | [#19](https://github.com/InvisOn/roc/pull/19) | `arm32/driver-plumbing` | `a131ddeaf2` |
| 9 | [#20](https://github.com/InvisOn/roc/pull/20) | `arm32/wide64` | `a362921999` |
| 10 | [#21](https://github.com/InvisOn/roc/pull/21) | `arm32/unary-and-float-ops` | `a373f56734` |
| 11 | [#22](https://github.com/InvisOn/roc/pull/22) | `arm32/wide128` | `aad72a56cf` |
| 12 | [#24](https://github.com/InvisOn/roc/pull/24) | `arm32/hashing-and-entry-points` | `4203edf3c9` |
| 13 | [#25](https://github.com/InvisOn/roc/pull/25) | `arm32/collections` | `a1b932e888` |
| 14 | [#26](https://github.com/InvisOn/roc/pull/26) | `arm32/turn-on` | `160d3be284` |
| 15 | [#27](https://github.com/InvisOn/roc/pull/27) | `arm32/targets` | `50c3114b0d` |
| 16 | [#28](https://github.com/InvisOn/roc/pull/28) | `arm32/run-shim` | `7630e36eb7` |
| 17 | [#29](https://github.com/InvisOn/roc/pull/29) | `arm32/host-runtime` | `12ae3ae10c` |
| 18 | [#30](https://github.com/InvisOn/roc/pull/30) | `arm32/simd` | `7e06de99fa` |
| 19 | [#31](https://github.com/InvisOn/roc/pull/31) | `arm32/switch` | `76fa8b345d` |
| fix | [#33](https://github.com/InvisOn/roc/pull/33) | `lir/known-tag-jump-scratch` | `fbc4b44fde` |
| 20 | [#34](https://github.com/InvisOn/roc/pull/34) | `arm32/docs` | `05951a6a30` |

Fork PRs off the plan, still open (also on 2026-12-26): #7
(`fix/snapshot-dev-object-errors`), #5 (`fix/stale-check-exclusions`) and
#2 (the reference, `claude/arm32-dev-backend-reference`).

Each part's RFC is in `rfcs/`; the README's sequence table links them, and
its Progress section records what each part's checks found.

## Next: part 19

(2026-12-21: done, and so are part 20, the review and the first test runs on
both Pis.)

Part 18 is fork PR 30 (`arm32/simd`, eight commits on `12ae3ae10c`):
the N-112 fix (vector locals saved before a crash or failed-expect
branch), two shared-driver fixes for a 4-byte word (vector argument
size, vector temporaries from the vector pool), the NEON encoder
families the lowering uses, the lowering of every SIMD operation, and
the trap and UnsupportedSimd removed. The self-checking SIMD corpus
passes on arm32 under qemu, and the optional arm32 CI job runs it. Its
worktree is `.workspaces/arm32-p18-n112`. The review found that the
shared x86_64/aarch64 rounded shift takes vector temporaries after its
branches, the same class as N-112; a note for a later upstream report
is in `.workspaces/p18-handoff/`.

Part 19 is the switch (README, part 19; host RFC D1 and D6, already
accepted): `isa.host` on arm32, the splice stub in `HostSplice.zig`, the
compiler-rt patch in `.workspaces/patches/`, the u64/usize mix in
`src/cli/run_image_link.zig`, and CodeTooLarge in compile-time
evaluation. The last two show only when building roc for arm32.

Building `roc` or the eval runner for arm32 needs about 16 GB: build one
step with `-j3` inside a memory-capped systemd unit. The check list
includes the snapshot tests and tidy (tidy caught two inferred error
sets in part 17).

After part 19: part 20 (docs and the required lane), then the testing
plan with Pi 3 and Pi 5 runs. The shared Zig cache grows by about 80 GB
per check run; check `df` before long runs and clear
`.workspaces/arm32-targets/.zig-cache` when it gets large.

## Open decisions

(2026-12-26: work for after the arm32 PR is listed in
[follow-ups.md](follow-ups.md). The Cortex-M questions below are still the
ones to answer.)

- **2026-12-21, partly done:** the reminder below. rocboy, a Game Boy
  emulator in Roc, ran on both Pis with the arm32 backend
  (`reviews/rocboy-pi-results/`). 22 community packages ran natively and
  under qemu (`reviews/packages/packages.md`), not on the Pis.
- **Reminder: add a plan step that tests the finished work on a real Roc
  project on arm32** (asked for 2026-10-26). Today's checks use the eval
  corpus, snapshots and the oracle; none builds and runs an actual Roc
  application, with a platform and a host, on the 32-bit ARM device. Still
  to decide: which project, where the step goes in the plan (after the
  part that makes arm32 a host, or as its own part), and its pass rule.
  Add it to the README's plan when decided.
- **Reminder: investigate why a Debug eval runner for 32-bit ARM does not
  link** (asked for 2026-10-26). `zig build build-test-eval-runner
  -Dtarget=arm-linux-musleabihf` compiles, then LLD fails with
  "InputSection too large for range extension thunk": the runner links
  LLVM, and the Debug image's one `.text` section is larger than an A32
  B/BL branch (about ±32 MB) and its thunks can bridge. Seen in fold step
  7 at upstream `26436de489`; the reference recorded the same in
  `projects/big/arm32-dev-backend-issues.md` and built ReleaseFast or
  ReleaseSafe runners instead, as step 7 now does (ReleaseSafe). Matters
  for parts 6 and 16, where a Debug runner on the device would give the
  best diagnostics. Things to look at: function sections (so the linker
  can place thunks between functions), building the runner without LLVM
  for a device run, and what upstream's cross-compile CI lane does. (Not
  Thumb: the oversized code is LLVM's output for the compiler itself, and
  Thumb's `BL` reaches less far, ±16 MB against ±32 MB.)
- **Fork PR [#10](https://github.com/InvisOn/roc/pull/10)**, branch
  `fix/runtime-page-size` (`b1df3f9f18`, on the fork's `main` at upstream
  `3c0fffe7bd`): two lines that align `HostSplice`'s executable prefix to
  the running kernel's page size. Without it every compile-time
  evaluation segfaults on aarch64 Linux with 16 KiB pages, such as the
  aarch64 device's default kernel (upstream issue draft 42). Fold step
  7's aarch64 runs used it. Not part of any plan part. Decided
  2026-10-27: a fork PR, and nothing filed upstream.
  - 2026-12-21: upstream made the same fix itself (`fdb8322208`,
    2026-12-05). PR #10 is still open and can be closed.
- **The ARM devices keep `~/step7`** (the runners, logs and queue scripts
  from fold step 7) until #9 merges (decided 2026-10-27). Run nothing on
  the devices without the owner's say-so.
  - 2026-12-21: #9 was closed and its work merged upstream as PR 12983, so
    `~/step7` is no longer needed for it. Removing it needs the owner's OK.
- **Reminder: after Cortex-A, do Cortex-M** (asked for 2026-10-26). The
  arm32 work targets Cortex-A: `armv7-a`, A32 instructions, NEON and
  VFPv3, Linux user space (`arm-linux-musleabihf`, the 32-bit ARM device
  in 32-bit mode). Cortex-M is a different job: Thumb only (T32; ARMv6-M
  has only a small Thumb subset), no A32 encoder to reuse as is, no NEON,
  a single-precision FPU at most (often none, so soft-float calls), no
  MMU or OS (bare metal or an RTOS, so no JIT memory and no Linux
  syscalls), and kilobytes to a few megabytes of memory. Plan it as its
  own track once the Cortex-A parts are merged, together with Thumb (T32)
  itself, which is not in the current plan (decided 2026-10-27, see the
  README and `thumb-plan-review.md`). ARMv6-M was "extra work on top" here
  until 2026-12-21; it is now its own goal (next reminder).
  - 2026-11-14: the owner narrowed it to **Thumb-2 on ARMv7-M**
    (Cortex-M3, M4, M7), to start when the arm32 parts are done. Not
    now: it would change the current plan too much. Questions its
    planning doc must answer:
    - A32 kept beside it, or Thumb-2 only from then on.
    - Target: a new freestanding target (upstream has no freestanding
      ARM target); the platform supplies startup code, memory and
      output. Possibly also a Linux test target that runs the same
      Thumb-2 code on Cortex-A in Thumb state (check on device first,
      with the owner's OK).
    - FPU: soft-float for all floats (M3 baseline), hardware F32 (M4F),
      or hardware F64 (M7).
    - Tests: no host path (part 16 does not apply), so the eval corpus
      runs as linked programs under qemu's system emulator (for example
      the `mps2-an385` Cortex-M3 board) with semihosting for output and
      exit code.
    - SIMD: no NEON on ARMv7-M; generic lowering, or ARMv7E-M DSP.
    - What it reuses: ELF32 (with `$t` mapping symbols, Thumb bit 0 and
      the Thumb relocations), AAPCS (base variant); the encoder and code
      generator are new. See also `thumb-plan-review.md` finding 5.
- **Reminder: ARMv6-M is a goal of its own** (owner, 2026-12-21).
  ARMv6-M is Cortex-M0, M0+ and M1.
  - Reason, in the owner's words: "it will basically enable roc to run on
    every arm chip".
  - What holds: its instructions run on every Cortex-M. They also run in
    Thumb state on ARMv7-A, ARMv7-R and 32-bit-capable ARMv8-A cores, if
    the platform holds the few system instructions.
  - What does not: 64-bit-only cores cannot run it. ARMv6 and older cores
    lack some of its instructions. One linked program cannot run
    everywhere; the Roc object file can be shared.
  - Full list, "What ARMv6-M code runs on":
    [cortex-m-testing-platforms.md](cortex-m-testing-platforms.md).
  - Relation to the 2026-11-14 entry above: that entry stays as history
    and its questions still need answers. ARMv6-M code also runs on
    ARMv7-M. Thumb-2 on ARMv7-M is a separate goal: it can use
    instructions ARMv6-M lacks, such as divide, `CBZ` and `IT`.
  - Order (owner, 2026-12-21): ARMv6-M comes before Thumb-2 on ARMv7-M,
    because the same code runs on both.
  - Separate and still standing: no support for ARMv6 Linux boards (Pi 1,
    Zero), decided 2026-12-13.
  - To answer in its planning doc: refcounts without atomic instructions
    (ARMv6-M has none).
  - Testing platforms for ARMv6-M (details, prices and sources in the
    file above):
    - Every run: `qemu-system-arm -M microbit` (Cortex-M0) with
      semihosting, qemu 11.2.0 or later. Older versions run `CBZ` and
      `IT` silently.
    - Every build: a disassembly scan for instructions outside ARMv6-M.
    - First board: Raspberry Pi Pico (Cortex-M0+) with a Debug Probe.
    - Second board: Raspberry Pi Pico 2 (Cortex-M33), with the same Roc
      object file, to show the reach.
    - Not for subset checks: Renode and rp2040js accept or skip
      instructions that ARMv6-M does not have.
- **Reminder: replace the Python scripts with Roc scripts once Roc 0.1.0
  is released** (asked for 2026-11-30). The scripts tracked here are in
  `tools/` (such as `relative_oracle.py` and `plan_table.py`) and `rfcs/`
  (such as `assign_sites.py`). When Roc 0.1.0 is out, list every Python
  script this work uses. For each one still in use, check that the Roc
  version gives the same output before removing the Python one. Decide
  then whether to port one-off scripts from finished steps or leave them
  as records.
  - 2026-12-21: due. Roc 0.1.0 was released on 2026-11-30. Not started.
- **The proposal to the maintainers (part 0) is not recorded as sent.** The
  README says nothing else starts until they answer, but #9 is nearly
  ready (found by the Thumb review, 2026-10-27). Decide whether to send
  part 0 before #9 goes upstream.
  - 2026-12-21: overtaken. Parts 1 to 3 merged upstream without it.
    `message-to-richard.md` proposes the rest, and is not recorded as sent.
- **Which A2 commits make up word size (1 of 3).** Decided 2026-10-25:
  option 1, done in fold step 6 (see above and its write-up; `word_size`
  below became upstream's `target_ptr_size`, and the structural equality
  commit had no code left upstream). The rest of this item is the record
  of the choice. The plan says part 1
  routes sizes, offsets and loops through `word`, `word_size` and
  `word_bits`. Part 3 takes the width vocabulary (`wide64_reg_width`,
  `wide64_store_width`), i128 by-pointer paths and the `isa` switches. The
  A2 commits on `origin/claude/arm32-dev-backend-reference`, oldest first:

  | Commit | Subject |
  |---|---|
  | `bf9d0e0d49` | Derive the word size and RocStr/RocList field offsets from the target |
  | `c38adf988b` | Classify list element access and copies as word operations |
  | `93c546d7b5` | Classify string and refcount helpers as word operations |
  | `1732f08923` | Classify list helpers and pointer-moving helpers as word operations |
  | `6a4fec0a76` | Classify Boxy descriptor and dictionary references as word operations |
  | `0676c747be` | Make one-register integer arithmetic word-relative and classify low-level pointer sites |
  | `75e30d5f49` | Make integer conversions word-relative and name the Wide64 register width |
  | `da4cb4a451` | Classify i128 halves and unary integer operations, copy i128 by words |
  | `b2ec6583e4` | Make structural equality word-relative |
  | `236042aa45` | Count call registers in words and classify return pairs |
  | `6f03627f1b` | Classify refcount, string and list helper sites |
  | `c4156ac121` | Classify value-location, parameter, erased-call and entry sites |
  | `e7d97b7d88` | Make scalar bit counts word-relative |
  | `152574b40d` | Classify the SIMD lowering's width sites, completing A2's classification |

  Part of `bf9d0e0d49` is already upstream: string and list field offsets
  now come from the builtins, scaled by the target word
  (`LirCodeGen.zig:506-522`). Only the `target_ptr_size == 8` assertion at
  line 504 is left. The "Make ... word-relative" commits fit part 1. The
  "Classify ..." commits name widths, and may fit part 3 better. The size
  estimate for part 1 (about 2,150 lines) assumes all of A2 is in it.
- **#9 review findings** (optional; #9 is closed, so this is a record).
  `FrameBuilder` and `CallingConvention`
  still branch two-way on cached `is_x86_64` and `is_aarch64`, so a new ISA
  is not caught there. `aarch64_be` maps silently to `aarch64`. `comptime`
  is used on 197 sites and missing on 23.

## How to check a PR

The PR's own "How to test" commands come first. For #9 they are:

```sh
zig build run-check-zig-format run-check-unreachable-rationale
zig build run-test-zig-module-backend --summary all -- --test-filter "isaOf maps the native RocTargets"
zig build run-test-zig-module-backend
zig build run-check-snapshots
```

Then the full check, one heavy job at a time:

```sh
# from the main checkout
python3 .workspaces/notes/incremental-plan/tools/relative_oracle.py \
  --upstream <upstream base> --merged <PR head> --apply-a0-to-merged
# from .workspaces/pr-isa
zig build minici
```

minici's `run-check-glue-abi` needs two Rust targets, as upstream's CI
installs them: `rustup target add wasm32-unknown-unknown` and
`rustup target add x86_64-unknown-linux-musl` (`aarch64-unknown-linux-musl`
on an aarch64 machine). Without them minici stops at that phase.

The oracle must say `PASS` with 0 differences.

If A0's patch no longer applies to upstream, the oracle stops and leaves
the conflicts in `.workspaces/relative-oracle/upstream`. Resolve them there,
record the resolutions with `git -c rerere.enabled=true rerere` (before and
after resolving), and rerun the oracle with rerere on for its git calls:
`GIT_CONFIG_COUNT=1 GIT_CONFIG_KEY_0=rerere.enabled GIT_CONFIG_VALUE_0=true`
in front of the command. rerere replays only conflict hunks, so an edit A0's
code needs outside them goes into `A0_FOLLOWS` in `relative_oracle.py`. If one `zig build minici`
section fails, fix it and rerun only that section (for example
`zig build run-test-zig-snapshot-tool`) until it passes, then run minici
again.

Heavy builds can use 20 GB. The sync machine runs each one under
`systemd-run --user --scope -p MemoryMax=20G -p MemorySwapMax=4G nice -n 10`
so the machine stays usable.

## Rules for the PRs

- PRs go only to InvisOn/roc `main`, never upstream. You file upstream
  yourself. (2026-12-21: the one exception is the arm32 draft, upstream PR
  14096. It was opened by mistake and the owner keeps it up.)
- Sign every commit with `-S`. No Co-Authored-By or Claude-Session lines,
  and no session links in PR descriptions.
- No upstream references (`#NNNN`, roc-lang links) in commits, in files on
  code branches, or in fork PR bodies. Use commit hashes and words.
- Every plan PR description has the plan table, a "How the code flows"
  section (numbered steps, before "Tested") and ends with "How to test".
  Update the table in every open plan PR when it changes.
- Every PR gets a nitpicky review with inline comments marked **Attention**
  or **Nit**, redone when the diff changes. Read the PR body and finish
  every check before posting.
- `AGENTS.md`: no workarounds, fallbacks or heuristics. Compiler invariants
  are debug asserts or `base.invariant`. Every `unreachable` has a reason on
  the same line. Environment variables only through `base.dev_diagnostics`.
- C runtime binaries are built, not committed.
- Plain sentences in notes, commits and PR text.
- `notes` changes are committed and pushed straight away.
