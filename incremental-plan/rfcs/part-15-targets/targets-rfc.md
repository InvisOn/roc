# Part 15: arm32 targets, platforms and CI

- **Now (2026-12-26):**
  - Implemented. It is in upstream PR 14096, which is open for review.
  - The PR's branch is `arm32-ARMv7-A`, the same as fork PR 79. At its
    head `7b22a23dff` it is 159 commits on upstream `db3240967f`.
  - The PR is dev backend only. On arm32, `roc build` uses `dev` by
    default, and `--opt=size`, `--opt=speed` and `--fuzz` are refused.
    LLVM compiles no Roc code for arm32.
  - Fork PR 27 and its restacks 48 and 69 are superseded by PR 79. The
    branches, worktrees and hashes below are from the first stack.
  - Part numbers here are from before 2026-12-06. The old 16 is now 16, 17
    and 19 (arm32 as host), the old 17 is 18 (SIMD), and the old 18 is 20
    (docs). Text dated 2026-12-06 or later uses today's numbers.
- **Changed since (2026-12-26):** `roc` and programs without a platform header
  check the CPU at startup. Below the floor they print what is missing and
  exit with status 1, instead of dying with SIGILL (design.md "arm32 CPU
  Floor Check"). A platform's own host still has to check for itself.
- **Status:** Done (2026-12-06; see "Outcome")
- **Scope:** Branch
- **Plan row:** 15 Targets, platforms and CI
- **Branch:** `arm32/targets`
- **Fork PR:** 27
- **Parent:** none
- **Base:** part 14's branch, `arm32/turn-on`
- **Head:** `50c3114b0d`. Facts below are from `arm32/turn-on` at
  `0ab74621a2` and the reference diff `73df27a5bb..e0fa273ebf`.

## Abstract

Part 14 lets the dev backend compile arm32 code, but `roc build` cannot
make an arm32 program yet: no test platform lists an arm32 target, the
compiler embeds no arm32 builtins objects, and no CI job builds or runs
arm32 code. Part 15 adds the `arm32musl` and `arm32linux` entries to the
test platforms and the compiler's embedded objects, gives arm32 an
explicit CPU floor, fixes the glibc stub's arm32 bodies, and adds an
optional CI lane that builds the `fx` tests and the `int` app for arm32,
runs the app under qemu on the CPU floor, compares its output with the
x64musl app's, and runs part 14's linked tests. It needs seven decisions
(D1 to D7). The main one is D2: the C runtime files arm32 programs link
against come from the pinned Zig at build time, not from the repository. 64-bit output does
not change; the relative oracle shows it.

## Problem

1. **No platform takes an arm32 target.** Every test platform's header
   lists x64 and arm64 targets only, so `roc build --target=arm32musl`
   stops before the backend runs.
2. **No arm32 builtins objects are embedded.** `EmbeddedTargetObjects`
   maps `arm32musl` and `arm32linux` to `native`
   (`src/cli/main.zig:742`), and `dev_object_targets` in `build.zig`
   lists no arm32 target, so a dev build for arm32 would link the host's
   objects.
3. **arm32 has no CPU floor.** `RocTarget.cpuContract` returns `.{}` for
   `.arm` (`src/target/mod.zig:840`), so Zig's default CPU for the target
   decides which instructions builtins may use. The encoder already
   assumes ARMv7-A with VFPv3-D32 and NEON and no hardware divide, and
   nothing states or checks that floor.
4. **The glibc stub returns with AArch64's `ret` on arm32**
   (`src/build/glibc_stub.zig:24`, `:93`, `:100`), which does not
   assemble for arm32.
5. **No CI job builds or runs arm32 code.** Part 14's linked tests run
   only where someone types `zig build run-check-arm32-linked`.

### Breakages you can run

Commit `0ab74621a2`, from the repository root, after `zig build install`:

```
./zig-out/bin/roc build --target=arm32musl --opt=dev --output=int_arm32 test/int/app.roc
```

Output:

```
── ✗ unsupported target ─────────────────────────────
The platform at test/int/platform/main.roc does not support the arm32musl
target.

Supported targets:
  - x64mac
  - arm64mac
  - x64musl
  ...
```

Right: an ELF32 executable `int_arm32` that prints what the x64musl app
prints when run under `qemu-arm-static`. Cause:
`test/int/platform/main.roc:13`, whose `targets` section has no arm32
entry, and problem 2 behind it.

The glibc stub (problem 4) and the missing embedded objects (problem 2)
cannot be run until the platform entries exist; the branch's first
commit shows each once it adds them.

## What this enables

- **Follows directly:** `roc build --target=arm32musl --opt=dev` and
  `--target=arm32linux --opt=dev` make whole programs for the test
  platforms.
- **Follows directly:** every change to the shared driver is checked on
  arm32 in CI, by the linked tests and by a real program under qemu, not
  only by byte tests.
- **Follows directly:** part 16 (arm32 as a host) adds the eval corpus
  under qemu to the same lane.
- **Follows directly:** part 17's SIMD PRs take cases off the lane's
  known-failure list as they land.
- **Possible later, not planned:** the same build-from-Zig step (D2) can
  replace the 20 runtime files upstream commits for x64 and arm64, as a
  separate proposal.
- **Possible later, not planned:** LLVM builds for arm32 use the same
  platform entries; part 15 tests only the dev backend (D6).

## Background

- **Targets.** Upstream's `RocTarget` already has `arm32musl` (static,
  `arm-unknown-linux-musleabihf`) and `arm32linux` (glibc,
  `arm-unknown-linux-gnueabihf`). There is no `arm32glibc`; x64 and
  arm64 have both a `*glibc` target and a `*linux` alias.
- **Test platforms.** Each platform in `test/<name>/platform/` lists
  per-target link inputs under `targets/<target>/`. Host libraries are
  built by `build.zig` for each entry of `musl_cross_targets` and
  `glibc_cross_targets`.
- **Runtime files today.** musl's `rcrt1.o` is already built from the
  pinned Zig (`muslStaticPieStartup`, `build.zig:1397`), not committed.
  `crt1.o` and `libc.a` (musl) and `Scrt1.o`, `crti.o` and `crtn.o`
  (glibc) are committed: 20 files for x64 and arm64. `libc.so` for glibc
  targets is a stub the build generates (`glibc_stub.zig`).
- **The reference.** Its part 15 is about 1,900 lines without binaries:
  CI (100), the CLI test runner (200), `build.zig` (20), the CLI (30),
  the target (20), the glibc stub (10), new `fx` tests and an ABI probe
  (about 250), plus Python vendoring scripts (220) and five committed
  runtime files (two `libc.a` of 5.4 and 6 MB). The Python scripts and
  the committed files are what D2 replaces.
- **qemu.** `qemu-user-static` runs arm32 Linux executables on an x86_64
  runner. `-cpu cortex-a9` is ARMv7-A with VFPv3-D32 and NEON and no
  integer divide, so an instruction above the floor raises SIGILL.
- **Part 14's linked tests** (`ci/arm32_linked_tests.zig`,
  `run-check-arm32-linked`) compile small Roc programs for arm32musl,
  link them with a C host and run them under qemu.

## Discussion

- **Acceptable upstream.** Judged as if a maintainer wrote it: it follows
  how upstream adds a target today (the x64v1 and arm64v1 targets are
  the latest examples), each commit builds on its own, and nothing from
  the reference stays unless it is still needed.
- **No unverifiable binaries** (the plan's rule): no runtime file is
  committed unless it is byte-reproducible and checked in CI.
- **AGENTS.md:** no workarounds (D7), no fallbacks or heuristics, no new
  environment variable a release compiler reads, no JSON.
- **Cost to CI.** The lane is optional until part 18 and must not slow
  the required jobs.
- **64-bit output unchanged.** The relative oracle runs on every commit.
- **Review size.** Under 2,000 hand-written lines.

### Alternatives considered

- **Commit the runtime files as the reference does.** Rejected because
  nobody can review a 6 MB `libc.a`, and the reference's vendoring script
  is not byte-reproducible (two builds in different cache directories
  give different bytes). See D2.
- **Run the whole `fx` suite under qemu.** Rejected for now because the
  lane would then depend on part 16's host work for the cases that
  evaluate at compile time; the `int` app and the linked tests cover the
  backend.

## Decisions

### D1. Which CPU floor arm32 names

- **Status:** Accepted (2026-12-05)
- **Context:** problem 3. The floor decides which instructions builtins
  and the encoder may use, and which qemu CPU the lane runs on.
- **Alternatives:**
  1. **A generic ARMv7-A model with VFPv3-D32 and NEON as baseline
     features, and no hardware divide**, named in `cpuContract` as x64
     and arm64 name theirs. `CpuLevel` documents it, and the
     `baselineCpuTarget` comment stops saying arm32 runs on every CPU.
     The encoder's compile-time check compares against the contract.
     Implications: about 30 to 50 lines; ARMv6 and NEON-less ARMv7 (some
     Raspberry Pi 1 and Zero boards, Cortex-A5 and A9 parts without
     NEON) cannot run arm32 programs, which is true today but unstated.
  2. **Zig's `cortex_a9` model.** Implications: one line, but it ties the
     floor to one core's tuning and its optional features.
  3. **Leave Zig's default.** Implications: no change, but the floor
     moves when Zig changes its default, and nothing checks it.
- **Recommendation:** Alternative 1.
- **Consequences:** the lane runs qemu with `-cpu cortex-a9`, the
  closest qemu CPU to the floor. A test checks the contract's features.
  Whether the floor gets a `v1` twin, as x64 and arm64 have, is left out:
  there is one arm32 level.

### D2. Where the C runtime files come from

- **Status:** Accepted (2026-12-05)
- **Context:** arm32musl programs link `rcrt1.o` (already built by
  `build.zig`) and musl's `libc.a`; arm32linux programs link glibc's
  `Scrt1.o`, `crti.o` and `crtn.o` and the generated `libc.so` stub.
- **Facts checked (2026-12-05, Zig 0.17.1):**
  - Zig no longer ships all of musl's C sources. `string.h`, `ctype.h`
    and parts of `stdlib.h` and `math.h` come from Zig's own `lib/c/`,
    which Zig builds into a separate `libzigc.a` (555 KB on arm32) next
    to `libc.a` (5.5 MB, 1,122 members). The list of files Zig compiles
    lives inside the Zig compiler, not in the files it ships.
  - No `std.Build` API hands out Zig's `libc.a`. The only way to name
    it is the link line `zig build-exe -lc --verbose-link` prints, as
    the reference's vendoring script did.
  - The files are not byte-reproducible across cache directories: two
    builds in different cache directories give different `libc.a`,
    `libzigc.a` and even `crt1.o` bytes.
- **Alternatives:**
  1. **A build step asks the pinned Zig for them.** A small build tool
     links an empty C program for the target with `-lc --verbose-link`,
     takes the `libc.a` and `libzigc.a` its link line names, and copies
     them into the platform's `targets/<target>/` directory, where the
     platform lists both. Implications: nothing enters the repository;
     about 80 lines of build tool; the first build takes about a minute
     longer. The tool reads a diagnostic's output, which is not a stable
     interface: a Zig upgrade that changes it makes the step fail
     loudly, not link the wrong files.
  2. **Compile musl's sources and Zig's `lib/c/` in `build.zig`.**
     Implications: no Zig output is parsed, but `build.zig` copies the
     file list from the Zig compiler's source (a few hundred lines) and
     must follow it on every Zig upgrade, or programs fail to link on
     missing symbols.
  3. **Commit them, made byte-reproducible, with a CI check** that
     rebuilds them and compares. Implications: 6 MB per target in the
     repository and per Zig upgrade; the reproducibility fix (a fixed
     cache path, or stripping the paths) is not known to be enough yet.
     Upstream commits its x64 and arm64 `libc.a` this way today, without
     the check.
  4. **Commit them as they are.** Not offered: nothing could check them.
- **Recommendation:** Alternative 1. It is the only one that adds no
  binary and copies no Zig internals; its one weakness fails loudly.
- **Consequences:** if the maintainers prefer committed files, D2
  becomes alternative 3, and the build tool becomes its generator. The
  20 committed x64 and arm64 files stay as they are; replacing them is a
  separate proposal. The same tool builds glibc's start files for
  arm32linux.
- **Changed since (2026-12-21):**
  - Glibc's `crti.o` and `crtn.o` are committed in
    `test/int/platform/targets/arm32linux/`, and the build copies them to
    `fx` and `fx-open` (`int_start_files` in `build.zig`).
  - `Scrt1.o` and the musl files still come from the pinned Zig.

### D3. Which test platforms get arm32 entries

- **Status:** Accepted (2026-12-05)
- **Context:** problem 1. Each platform entry needs a host library, link
  inputs and runtime files.
- **Alternatives:**
  1. **`int` and `fx`**, the two the cross-compile lane builds today.
     Implications: two headers, two host builds per target.
  2. **Every platform in `all_test_platform_dirs`.** Implications:
     eight platforms, more build time, and cases no lane runs.
- **Recommendation:** Alternative 1.
- **Consequences:** `str`, `fx-open` and the allocation platforms get
  arm32 entries when a lane needs them.
- **Changed since (2026-12-21):** `int`, `fx` and `fx-open` list `arm32musl`
  and `arm32linux`.

### D4. What the glibc target's files are named

- **Status:** Accepted (2026-12-05)
- **Context:** upstream has `arm32linux` but no `arm32glibc`. The
  reference named the test directories `arm32linux` and the embedded
  objects `arm32glibc`, with a special case in `EmbeddedTargetObjects`.
- **Alternatives:**
  1. **Name everything `arm32linux`**, the `RocTarget`'s own name:
     directories, cross-target entries and embedded objects.
     Implications: no special case.
  2. **Add an `arm32glibc` target and make `arm32linux` its alias**, as
     x64 and arm64 do. Implications: matches the other targets, but adds
     a target to `RocTarget`, the docs and every exhaustive switch.
- **Recommendation:** Alternative 1.
- **Consequences:** if upstream later adds `arm32glibc`, the files move
  with it.

### D5. What the CI lane runs

- **Status:** Accepted (2026-12-05)
- **Context:** problem 5. The plan says the lane is optional until part
  18 and runs from part 15 on.
- **Alternatives:**
  1. **An `arm32musl` entry in `ci_cross_compile.yml`'s matrix.** It
     cross-compiles the `fx` tests and the `int` app on each host, and
     on Linux also the `int` app for `arm32linux` (built only: it needs
     the target's dynamic loader to run). A run job installs
     `qemu-user-static`, runs the arm32musl `int` app with
     `qemu-arm-static -cpu cortex-a9`, and compares its output with the
     x64musl app's, with heap addresses masked. The cross-compile job
     runs `zig build run-check-arm32-linked` on its Linux host.
     Implications: about 60 lines of YAML; a few minutes per run.
  2. **A separate workflow.** Implications: the same steps, duplicated
     setup.
- **Recommendation:** Alternative 1.
- **Consequences:** the lane is marked optional. Its known-failure list
  is empty in part 15: SIMD programs are refused at compile time, and
  no case in the lane uses SIMD.
- **Changed since (2026-12-22):**
  - The arm32 checks run in MiniCI on every pull request, in the
    `linux-arm32`, `linux-arm32-unit` and `linux-arm32-eval-1` to `-3`
    shards (`.github/workflows/ci_manager.yml`).
  - They cover the linked tests, the unit tests, the glue runtime tests,
    the SIMD corpus, the eval corpus and a set of example programs
    (`ci/check_arm32_programs.sh`).
  - The nightly cross-compile job (`ci_cross_compile.yml`) keeps only the
    macOS and Windows cross builds, and runs their `int` apps under qemu.

### D6. Which optimization levels the lane builds

- **Status:** Accepted (2026-12-05)
- **Context:** `roc build`'s default is `--opt=speed`, through LLVM,
  which lists `arm32musl` in its CPU tables already. The cross-compile
  lane passes no `--opt` today, so its x64musl and arm64musl builds go
  through LLVM, and the runner's cross path ignores its own backend
  options (`appendCrossCompileCase` builds every case with no `--opt`).
  Part 15 is about the dev backend.
- **Alternatives:**
  1. **Dev only.** The test runner gains `--cross-opt=<level>` for
     platform cases, and the arm32 lane passes `--cross-opt=dev` and
     `roc build --opt=dev`. Implications: about 30 lines in the runner.
  2. **Dev and LLVM.** Implications: twice the build time, and an LLVM
     arm32 failure would block a dev-backend PR.
- **Recommendation:** Alternative 1.
- **Consequences:** whether LLVM arm32 builds work is not tested here;
  `--cross-opt=speed` adds that later as one lane line. The x64 and
  arm64 lanes do not change. Making cross cases follow the runner's
  existing backend selection instead was rejected: its default
  (interpreter and dev) would also switch those lanes off LLVM.
- **Changed since (2026-12-22):**
  - On arm32, `roc build` with no `--opt` uses the dev backend
    (`defaultBuildOpt` in `src/cli/main.zig`). An explicit `--opt=size`
    or `--opt=speed` is refused (`requireLlvmBuildTarget`), never turned
    into `dev`.
  - `roc build --fuzz` needs LLVM, so it is refused for arm32.
  - So no arm32 build goes through LLVM in this PR.

### D7. The ABI shape tests and the Zig arm nested-struct bug

- **Status:** Accepted (2026-12-05)
- **Context:** the reference adds `test/fx/abi_call_shapes.roc`, which
  calls host functions with nested-struct arguments and results. Its
  host works around a Zig bug in how arm32 passes nested structs, with a
  probe that fails once Zig fixes it. AGENTS.md forbids workarounds.
- **Alternatives:**
  1. **First check whether Zig 0.17.1 still has the bug.** If not, take
     the test and its host functions as plain Zig, with no workaround and
     no probe.
  2. **If it does, write those host functions in C** in the `fx`
     platform, which `zig cc` compiles with the right ABI, and report the
     Zig bug upstream. Implications: a small C file in a test platform.
  3. **Leave the nested-struct shapes out** and cover them only in the
     linked tests' C host. Implications: no platform-level test of those
     shapes.
- **Checked (2026-12-05):** the reference's probe
  (`zig_arm_nested_struct_abi_probe.zig`, which expects the bug) passes
  under qemu with Zig 0.17.1, so the bug is still there and alternative 1
  is out.
- **Recommendation:** Alternative 2.
- **Consequences:** no workaround enters the code base. The bug is
  already reported to Zig (Zig issue 37018); the C file can become Zig
  once a fixed Zig is pinned.
- **Changed since (2026-12-21):**
  - The Zig bug is still open (Zig issue 37018).
    `test/fx/platform/host_greeting.c` is the C function.
  - The Zig glue now refuses the affected functions with a compile error
    (`src/glue/src/ZigGlue.roc`).

## Risks

- **libc.a build (D2)** may need more build plumbing than estimated. If
  so, the owner decides what to do next; nothing switches to committed
  files without that decision.
- **qemu versions** differ between runners; the lane checks that
  `cortex-a9` is listed before it runs.
- **CI time:** the cross-compile workflow gains one matrix entry per host.

## Testing

- **Each commit:** the check list (with `git add -N` first), `zig fmt
  --check ci build.zig src`, the `source` shard, and the relative oracle.
- **Local, before the PR:** `zig build run-check-arm32-linked`; `roc
  build --target=arm32musl --opt=dev` of `test/int/app.roc`, run under
  `qemu-arm-static -cpu cortex-a9`, output compared with the x64musl
  app's; the `fx` platform cases with `--cross-target=arm32musl
  --cross-opt=dev`; the same for `arm32linux`, built only.
- **Unit tests:** the CPU contract's features (D1); the glibc stub's
  arm32 bodies assemble and link.
- **PR head:** the `linux-core` shard and the cross-compile workflow on
  the fork.

## Outcome

Pushed as `arm32/targets` (`6e4bc02a51`, six commits) and opened as fork
PR 27 on 2026-12-05, stacked on part 14.

**Fixed on 2026-12-06** (force-pushed, new head `50c3114b0d`): commit 3
added arm32 to `dev_object_targets`, so the snapshot tool builds arm32
dev objects, but 11 `dev_object_*` snapshots still expected
`NOT_IMPLEMENTED` for `arm32musl` and `arm32linux`. The part 15 checks
had not run the snapshot tests. The new expected values (22 lines, the
two arm32 rows of each file) are folded into commit 3, now `a3642b26fe`;
commits 4 to 6 are unchanged apart from their hashes. Snapshots pass at
commit 3 and at the head. The LSP integration runner fails 12 "issue
12832: rename" tests at the head, the same 12 as upstream `main`
`5d70fbd339` on this machine, so they are not from this part; they go on
the testing plan.

Found while implementing:

- **The default platform has no arm entry code**
  (`LinuxArch` in `src/default_platform/linux_runtime.zig`), so arm32
  targets embed the builtins and the Boxy runtime but no default platform.
  A program without a platform header reports `UnsupportedTarget` for
  arm32, as before. Porting the default platform is not part of this plan.
- **Zig 0.17 links no `crti.o` or `crtn.o` for arm glibc**, only
  `Scrt1.o` for a PIE, so the `arm32linux` entry lists `Scrt1.o`, the
  host, the app and the `libc.so` stub.
- **The twin rule changed wording, not meaning.** The test "every target
  Roc raises the CPU floor for has a v1 twin" treated naming a CPU model
  as raising the floor. arm32 now names a model whose features are Zig's
  own arm baseline, so the test compares the contract's features with
  Zig's choice instead. Adding integer divide to arm32's floor fails it.
- **The linked tests now run on `qemu-arm-static -cpu cortex-a9`**, so an
  instruction above the floor raises SIGILL there too.
- **D7 affects one existing function.** Only `hostedHostGetGreeting`
  passes a struct holding a struct in an odd register (r1, after the
  result pointer). The new ABI shape functions take flat structs, which
  Zig places correctly.
- **The first real arm32 build found a dev backend bug.** A frame
  callable (Boxy builds a closure that never outlives its call in the
  packing procedure's frame) was marked with the compiler's 64-bit
  `REFCOUNT_FRAME`, which no 32-bit register holds. The wasm and LLVM
  backends already used `targetRefcountFrame`; the dev backend now does.
- **The linked tests never ran Boxy**, which `roc build --opt=dev`
  uses, so they missed that bug. They now run every case under both
  strategies, link the arm32 Boxy runtime object, and add two closure
  cases. With the fix undone, a closure case fails.
- **The interpreter link did not root hosted symbols.** The shim
  references them weakly, and a weak reference never extracts an
  archive member, so D7's C file (the first hosted function in its own
  member) resolved to null under the interpreter. The compiled-output
  link already rooted them; the interpreter link now does too.
- **A cross case's stderr expectation now follows its opt level.** One
  `fx` case expects the "`dbg` in optimized build" warning, right at
  `roc build`'s default `speed` and wrong at `dev`. The cross check now
  drops it for `dev`, as native runs already did.
- **Results so far:** the `int` app built for arm32musl at `--opt=dev`
  runs under `qemu-arm-static -cpu cortex-a9` with the same output as
  x64musl; arm32linux builds; all 150 `fx` cases cross-build; 62 of 62
  linked runs pass on cortex-a9.
- **Review (2026-12-05).** A review of the six commits found no
  correctness bug. It fixed two wrong comments, one message claim and some
  wrapping, and changed `--cross-opt` so the runner always passes `--opt`
  (speed by default) rather than restating `roc build`'s default. The ABI
  shape test and `Host.get_greeting!` were built for arm32musl and run
  under `qemu-arm-static -cpu cortex-a9`, and both print what they should.
- **For the testing plan:** CI's arm32 lane builds the `fx` cases but runs
  none of them, so the ABI shape test runs on arm32 only by hand. Running
  `fx` cases under qemu in CI needs a runner option to run cross builds.
  The interpreter link fix ran only on Linux here; the PR's CI covers macOS
  and Windows.
- **Changed since (2026-12-22):**
  - The default platform now supports arm32 (`LinuxArch` in
    `src/default_platform/linux_runtime.zig`). A program without a platform
    header builds and runs there.
  - The `arm32linux` entry now links `crti.o` and `crtn.o` too (see D2).
  - CI now runs the ABI shape test under qemu, with the `int` app, the SIMD
    corpus, `stack_alignment.roc`, `hosted_effect_opaque_with_data.roc` and
    a headerless program (`ci/check_arm32_programs.sh`).
