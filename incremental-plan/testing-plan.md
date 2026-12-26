# Testing plan: the finished arm32 dev backend

- **Status, 2026-12-26:** the arm32 work is upstream PR 14096, at
  `7b22a23dff`.
  - **Round before this one:** `6871a5fd30` (2026-12-23). Every suite it ran
    passes under qemu and on both Pis.
    - The Pis did not run the linked and SIMD tests in it. They last ran
      those at `ace0761456`, an earlier commit, and passed.
    - Pi results: [reviews/r12-final/](reviews/r12-final/).
    - qemu results: the PR description.
  - **Round at `7b22a23dff`, qemu:** done, all pass.
    - Eval: 2,821 pass, 0 fail, 113 skipped.
    - Unit tests: 8,573 pass, 44 skipped. The lsp (54), lsp-integration (175)
      and glue (16) suites pass.
  - **Round at `7b22a23dff`, both Pis:** done, all pass. Eval and unit test
    counts are the same as under qemu. The linked and SIMD tests were not
    run in it.
  - **Upstream CI at `7b22a23dff`:** all jobs pass on Linux, macOS and
    Windows, with the five arm32 shards.
  - Still to do: see "Definition of done".
  - Other `reviews/` paths below name records that are not in this branch.
- **Written:** 2026-12-08, revised the same day after a critical review.
- **Hardware:** a Raspberry Pi 3 and a Raspberry Pi 5, running 32-bit Arm
  code. Nothing runs on either without the owner's explicit OK.
- **Compiler:** `roc` built for arm32 (`-Dtarget=arm-linux-musleabihf
  -Dcpu=generic+v7a+vfp3+neon`), so compile-time evaluation, `roc test` and
  `roc app.roc` run the dev backend's native arm32 code in-process.
- **CPU floor:** ARMv7-A, VFPv3-D32 and NEON, no integer divide. qemu's
  `-cpu cortex-a9` is that floor.

## Order of runs

Every suite and package runs in this order, on the same compiler commit.

1. **Desktop (x86_64).** The 64-bit result: the expected output.
2. **qemu-arm on the desktop, `-cpu cortex-a9`.** The same arm32
   binaries the Pis get.
3. **Raspberry Pi 5.**
4. **Raspberry Pi 3.**

What a difference at each step means:

- qemu differs from the desktop: a 32-bit bug. Debug it on the desktop,
  under qemu; no Pi is needed.
- A Pi differs but qemu matches the desktop: hardware or kernel. See
  "Checks only hardware can make".
- The Pi 3 differs but the Pi 5 matches: Pi 3 kernel, memory, power or
  speed (timeouts). Check throttling first (see "Pass rule").

## Every check, at the tip

Decided by the owner 2026-12-14: the full checks run at the tip only,
not on every commit. Every one of the 109 commits already builds
(`reviews/upstream-rebase-arm32-fixes.md`).

Each part was checked with a chosen subset of checks. That subset missed
real failures (the glue part shipped a stale C header snapshot and a
stale ZigGlue test needle), so the tip run covers everything.

- **What:** every check and test the repo has, not a chosen subset:
  - every `zig build minici` section, including fmt, tidy and the lints
  - every `run-test-cli` suite, including all glue cases and targets
  - the snapshot tests
  - the backend unit tests and the arm32 linked tests
  - the fx tests and the eval corpus, native and arm32 under qemu
  - the cross-compile workflow's arm32 steps
- **Which commit:** the branch's tip (now `arm32-ARMv7-A`, was
  `arm32-v3/glue`), after the last tip fix. A failure is bisected to the
  first commit it appears at.
- **Where:** every machine available, sharing one queue:
  - the desktop (builds once, shares the build)
  - the second x86_64 machine
  - qemu-arm on both
  - the Raspberry Pi 5 and Pi 3 for the arm32 suites, with the owner's OK
- **Record:** pass or fail per check, with the time each took.
- **Cost of this choice:** a fault that a later commit hides is not seen.

## Build

- **Where:** cross-build everything on the desktop. Neither Pi builds.
- **RAM:** building `roc` for arm32 needs about 15 GB; build only the
  exe, with `-j2` or `-j3`, and watch RAM.
- **Mode for correctness:** ReleaseSafe. Safety checks stay on, so a bad
  value traps instead of running on.
- **Mode for timings:** ReleaseFast, only after checking the binary's
  build mode. No timings from Debug or ReleaseSafe builds.
- **Copy:** the arm32 binaries and test inputs go to each Pi only.
- **Pi 3 memory (1 GB):** run with a memory cap (`ulimit -v`, or a
  cgroup through `systemd-run --scope -p MemoryMax=`). A run that hits
  the cap is recorded as out of memory, not as a crash.
- **Pi 3 threads:** set `--threads` low enough for 1 GB; record the
  value.

## Record each Pi first

(Done 2026-12-16: `reviews/phase-b/pi-record.md`.)

Unknown until checked. Record for each Pi before any test run:

- OS and version (`/etc/os-release`).
- Kernel version and width (`uname -a`; `uname -m` gives `armv7l` on a
  32-bit kernel, `aarch64` on a 64-bit one).
- Page size (`getconf PAGESIZE`): 4 KB or 16 KB.
- CPU features (`/proc/cpuinfo`), and the C library's loader
  (`ld-linux-armhf.so.3` present or not).
- Free RAM and swap (`free -m`).
- Deprecated-instruction settings, where present
  (`/proc/sys/abi/swp`, `cp15_barrier`, `setend`).

Why it matters:

- The Pi 5 runs 32-bit code only on a 64-bit kernel with 32-bit support.
- A 16 KB page kernel changes `mmap` sizes and alignment, and how much of
  the 4 GB address space a 32-bit process gets. If the Pi 5 kernel uses
  16 KB pages, first check that 32-bit code runs at all.
- A 64-bit kernel has no `/proc/cpu/alignment`; record how it handles
  an unaligned access instead (a signal or a kernel fix-up).

## The CPU floor

- Both Pis run instructions above the floor (`sdiv`, `udiv`, VFPv4).
  A Pi run cannot catch a floor violation.
- So every binary first passes its qemu `-cpu cortex-a9` run, which
  raises SIGILL above the floor.
- And a disassembly scan of every binary (the compiler, the runners,
  each linked program) finds no out-of-floor instruction. At least:
  - `sdiv`, `udiv`.
  - VFPv4: `vfma`, `vfms`, `vfnma`, `vfnms`.
  - ARMv8: `vrint*`, `vsel*`, `vmaxnm`, `vminnm`, `vcvta`/`n`/`p`/`m`,
    `lda*`, `stl*`, crypto and CRC instructions.
  - Half-float conversions (`vcvtb`, `vcvtt`).
  - Thumb code from the dev backend (it emits none).
- The other way round: the Pis are ARMv8 cores in AArch32. They catch
  ARMv7 instructions ARMv8 deprecates, which qemu accepts:
  - `swp`, `swpb`.
  - CP15 barriers (`mcr p15, 0, rX, c7, c10, 4` and `5`, `c7, c5, 4`).
  - `setend`.
- After each Pi run, check `dmesg` for deprecation or emulation
  messages naming the process. Any is a finding.

## Checks only hardware can make

qemu-user hides each of these.

### Instruction-cache flush

- qemu notices code it has written; a real core does not. A missing
  flush runs stale instructions, often only now and then.
- Each path that writes code must flush:
  - compile-time evaluation,
  - `roc test`,
  - the REPL,
  - the run shim,
  - glue,
  - the threaded eval runner.
- Test: run each path many times in one process, so freed code memory is
  reused for new code. In the REPL, enter many different definitions.

### Alignment faults

- `ldrd`, `strd`, `vldr` and `vstr` need a 4-byte-aligned address even
  where plain loads allow unaligned ones. qemu does not fault.
- On a 32-bit kernel: read `/proc/cpu/alignment` before and after each
  suite. A rising count is a finding, even if the run passed (the kernel
  fixed it up).
- On a 64-bit kernel: record how it reports them (see "Record each Pi
  first"); count SIGBUS exits.

### Pointers at or above 0x80000000

- A signed compare of pointers or lengths breaks only there.
- A 64-bit kernel gives a 32-bit process almost all 4 GB; a 32-bit
  kernel usually gives 3 GB.
- Record the highest address each run maps (`/proc/<pid>/maps`). If no
  run reaches 0x80000000, add one that does (map the low half first).

### NEON denormals

- ARMv7 NEON always flushes F32 denormals to zero. Scalar VFP keeps them.
- So an F32 operation can give a different result in a vector than in a
  scalar register.
- Test: SIMD corpus inputs with F32 denormals, compared on the Pi, under
  qemu and against the scalar reference. Record whether qemu models the
  flush.

### Memory ordering

- The Pis order memory weakly. qemu on an x86_64 desktop orders it
  strongly, so a missing barrier passes there.
- Test on hardware only: threaded platforms (basic-cli's threads) and
  the compiler's own threads (the eval runner with `--threads`), run
  many times.

## The repo's own suites

Commands are the ones CI uses (`.github/workflows/ci_cross_compile.yml`,
design.md "arm32 Testing"). Each runs on the desktop, then under qemu,
then on each Pi.

1. **Eval corpus** (eval test runner).
   - Build: `zig build build-test-eval-runner -j2
     -Dtarget=arm-linux-musleabihf -Dcpu=generic+v7a+vfp3+neon
     -Doptimize=ReleaseSafe --prefix eval-runner-arm32`.
   - Run: `eval-runner-arm32/bin/eval-test-runner --threads N
     --verbose` (`--verbose` prints every PASS and SKIP, so results can be
     diffed per test).
   - Under qemu in one step: `zig build run-test-eval-arm32` with the same
     `-D` flags. CI runs it in three parts.
   - Last qemu result (`7b22a23dff`): 2,821 pass, 0 fail, 113 skip.
   - Last Pi result (`6871a5fd30`, 2026-12-23): 2,806 pass, 0 fail, 0 crash,
     113 skip on both. qemu gave the same at that commit.
2. **fx cases.** CI builds them all for arm32 but runs only three:
   `zig build run-test-cli -- --suite platforms --filter test/fx/
   --cross-target=arm32musl --cross-opt=dev`. Find where it leaves the
   executables and how each case's expected output is checked; record
   the command. Run them under qemu first.
   - Done: the scripts are in `reviews/r12-final/scripts/` (`fx_arm32.py`,
     `run-fx.sh`). 154 of 154 pass on both Pis, musl and glibc, at
     `6871a5fd30`. `7b22a23dff` has 155 cases.
3. **int app.**
   - `roc build --target=arm32musl --opt=dev test/int/app.roc`.
   - Its `arm32linux` (glibc) build too:
     `zig build run-test-cli -- --suite platforms --filter test/int/
     --cross-target=arm32linux --cross-opt=dev`. CI only builds it; the
     Pis' glibc loader can run it, if the OS has it.
   - Pass: prints what the x64musl app prints, apart from heap addresses.
4. **Linked tests** (`zig build run-check-arm32-linked`,
   `ci/arm32_linked_tests.zig`).
   - The tool runs each executable under qemu right away. It needs a mode
     that builds and keeps the executables without running them, so they
     can be copied to the Pis. That is a small code change; plan it as
     a fork PR before the Pi runs.
   - Done: `zig build build-arm32-linked` keeps them in
     `zig-out/arm32-linked`, with a `run.sh` for the Pis.
5. **SIMD corpus.**
   - `roc build --opt=dev --target=arm32musl
     --output=simd-differential-arm32 test/simd/differential.roc`.
   - Pass: `echo | ./simd-differential-arm32` prints exactly
     `PASS simd differential`.
6. **Unit tests** (`zig build test` built for arm32). Find the build step
   that installs the test binaries without running them; record it.
   - Done: `zig build run-test-arm32-unit` runs every suite except those
     that `src/build/arm32_unit.zig` leaves out, with reasons. The lsp,
     lsp-integration and glue suites have steps of their own.
   - 49 test binaries pass on both Pis at `6871a5fd30`
     (`reviews/r12-final/pi3/units.tsv` and `pi5/units.tsv`).

Known items to check on the way:

- The `SmallStringInterner` CompactWriter round-trip unit test crashed
  on arm32 with "incorrect alignment" under qemu from part 16 on. It
  passes at the tip under qemu, in ReleaseSafe and Debug. Check that it
  passes on the Pis too. (Done: it passes on both, 2026-12-21.)
- `roc test --opt=interpreter` on `roc-redis` crashes on arm32 with
  "incorrect alignment", a different bug: the echo platform's allocator
  returns pointers that are 4 mod 8 for alignment 8 requests. Upstream
  fixed it in `6e6394ec94`, which comes with the next rebase. Until
  then, `roc-redis` on arm32 is compared with the desktop only.
  (The rebase has it now. Not rerun yet.)
- Issue 11698: the one known eval corpus crash. Expected on every
  machine; a different crash is a finding. (Fixed: no crash is expected
  now.)
- The 56 eval corpus skips: list them once, and check the same 56 skip
  on every machine. (113 skips now; x86_64 skips the same 113.)

## Pass rule

- **Results, not counts.** Record each expect's or test's result (name
  and pass, fail, crash, skip or timeout) and diff the lists. Equal
  counts with different tests passing is a difference.
- **Second oracle.** There is no LLVM backend for 32-bit targets, so the
  interpreter is the second oracle: run `roc test --opt=interpreter` on
  the same Pi. The dev backend and the interpreter must agree; where
  both differ from the desktop, the bug is likely not in the backend.
  - A Debug compiler's interpreter stops at 1024 nested calls
    (`max_call_depth`, `src/eval/interpreter.zig:311`, Debug only). It
    cannot check the deep recursion package below; that package's
    oracle is the desktop's dev backend and its known answers.
- **Timeouts.** Each run has a timeout: the desktop time times 10 for
  the Pi 5, times 30 for the Pi 3 (adjust once first times are known).
  A timeout is recorded as a timeout, not a pass.
- **Flakes.** Rerun each difference 3 times. Record how many of the 4
  runs show it. One in 4 is still a finding (cache flush and memory
  ordering bugs look like flakes).
- **Pi 3 power.** A crash on the Pi 3 counts only if
  `vcgencmd get_throttled` shows no under-voltage (bit 0 now, bit 16
  since boot). Check it after every Pi 3 run; with under-voltage, fix
  the power and rerun.

## Triage

For each finding:

1. **Record:** machine, suite or package, commit, command, expected and
   actual output, how many of 4 runs, `dmesg` lines, alignment counts,
   throttle state.
2. **Reduce:** cut the program down on the desktop, under qemu if it
   shows there. Only a hardware-only finding is reduced on the Pi, and
   only with the owner's OK for each run.
3. **Classify:** dev backend, interpreter, runtime or host, kernel or
   hardware, or the package itself.
4. **File:** a backend bug goes in the plan's notes with the smallest
   program and a regression test (a linked case or an eval corpus case).
   A bug that is also on the desktop is an upstream issue, not a Pi
   task. A package bug is reported to the package.

## Items queued while the parts were made

- The two-word masked compare has byte tests but no linked case (part
  14). Add the case to the linked tests; it then runs in CI. Not a Pi
  task.
- CI builds the arm32 `fx` cases but runs none of them (part 15). Run
  them as above (suite 2). (Done in each round: 154 of 154 under qemu and
  on both Pis, up to `6871a5fd30`. CI runs three of them.)
- Upstream `main` fails the same 12 LSP rename tests on the desktop (part
  16). A desktop and upstream issue, not a Pi task.
- Run the host runtime's other arm32 unit tests (noted 2026-12-12):
  the trampoline's (`src/eval/host_trampoline.zig`), the libcalls'
  (`src/builtins/native_runtime_libcalls.zig`) and the splice stub's
  (`src/backend/dev/HostSplice.zig`). `zig build run-test-arm32-unit`
  runs only sljmp, base and the loader. The eval, builtins and backend
  module tests have to build and pass for arm32 first: the eval ones do
  not compile there yet.
  - Done: `run-test-arm32-unit` now runs the backend, builtins and
    machine-code shim tests, so the libcalls' and splice stub's too.
  - Still open: the trampoline's. CI leaves the eval module out: 8 of its
    tests build 64-bit data, and 12 need 4 GiB of wasm memory.
    Was: also the machine-code shim's arm32 jump stub and relocation kind
    mapping (`src/machine_code_shim/main.zig`, its `.arm32` arm; noted
    2026-12-13). Its tests compile for arm32 but do not link: the shim
    pulls in the `bundle` module, which links the native zstd
    (`src/build/modules.zig`), and the build has one set of Roc modules.
    Attempt: `reviews/fixers/tip-i-logs/c76-1-attempt-not-applied.diff`.
- Check the zig libc runtime copy tool on Windows (noted 2026-12-13):
  `src/build/zig_libc_runtime.zig` matches the link line with the host's
  path separator. Unverified on Windows: whether Zig prints the link line
  and `zig env`'s cache directory with the same separator, and whether
  the link lines end in `\r\n`. Upstream's Windows CI runs the tool; a
  failure there points here. Not a Pi task.

## Community packages on the Pis, with the new backend

Run each package's tests with the arm32 `roc` on both Pis.

**2026-12-26:** 22 packages ran natively and under qemu on 2026-12-16 and
2026-12-17 (see `ROC_PACKAGES_ARM32.md` at the top of this branch). None has
run on the Pis yet.

### How

1. **First on the desktop (x86_64), with the same compiler commit.** Clone
   each package at a pinned commit and run its tests. This gives each
   package's expected result, and shows which packages the current
   compiler cannot build (many may predate its syntax). A package that
   does not build is recorded, not fixed.
2. **Then under qemu, then on each Pi,** the same commits and commands,
   in the order above.
3. **Pass:** by "Pass rule": every package's per-expect results equal its
   desktop results. A crash, a hang, a wrong value, or a difference from
   the desktop is a finding.
4. **Record per package:** commit, command, each expect's result, time
   and peak memory on each machine.

### Packages

What to run: `roc test` on the package's modules for expects in source,
and each test app for expects in separate tests.

- [imclerran/roc-isodate](https://github.com/imclerran/roc-isodate): 927 expects over 4.3k lines; 8 of 10 modules
- [Karakatiza666/roc-s2-geometry](https://github.com/Karakatiza666/roc-s2-geometry): 2,901 expects in source plus 142 in separate tests; 44 of 45 modules
- [Karakatiza666/roc-cbor](https://github.com/Karakatiza666/roc-cbor): 224 in source plus 1,107 in 26 test files
- [Karakatiza666/roc-toml](https://github.com/Karakatiza666/roc-toml): 1,277 expects in 8 test apps; generator script `gen-toml-test.py`
- [lukewilliamboswell/roc-parser](https://github.com/lukewilliamboswell/roc-parser): 3,142 expects; 14 of 15 exposed modules (`Xml` has none)
- [Karakatiza666/roc-mcp-sdk](https://github.com/Karakatiza666/roc-mcp-sdk): 1,099 expects, mostly in separate test apps, plus an end-to-end suite
- [jaredramirez/roc-redis](https://github.com/jaredramirez/roc-redis): about 1,030 expects; 51 of 54 modules
- [lukewilliamboswell/roc-font](https://github.com/lukewilliamboswell/roc-font): 336 in source plus 816 in tests; 14 of 39 files untested by name
- [niclas-ahden/roc-openapi](https://github.com/niclas-ahden/roc-openapi): 384 expects; 7 of 7 modules
- [niclas-ahden/roc-url](https://github.com/niclas-ahden/roc-url): 396 expects over 2 modules, about 10 per 100 lines
- [niclas-ahden/roc-xml](https://github.com/niclas-ahden/roc-xml): 199 expects; 7 of 7 modules
- [Karakatiza666/roc-semver](https://github.com/Karakatiza666/roc-semver): 274 separate expects
- [Karakatiza666/roc-app-header](https://github.com/Karakatiza666/roc-app-header): 182 separate expects; 4 of 5 modules
- [Karakatiza666/roc-base58](https://github.com/Karakatiza666/roc-base58): 133 expects for a ~157-line module
- [Karakatiza666/roc-tar](https://github.com/Karakatiza666/roc-tar): 197 separate expects
- [Karakatiza666/roc-jwt](https://github.com/Karakatiza666/roc-jwt): 110 separate expects; 3 of 4 modules

Added for the coverage gap (survey 2026-12-15). Pin each at the commit
given:

- [kili-ilo/roc-random](https://github.com/kili-ilo/roc-random) at `24f0c20c9a`: 78 expects in source over 7 modules plus 10 in example apps; U128 multiply (Philox, bounded draws), U64 shift/rotate/wrap, F64/F32 bit edges; known-answer vectors
- [Roc-Solid/rocx](https://github.com/Roc-Solid/rocx) at `2d93fcf064cd`, `packages/charts` and `packages/intl` only: 112 and 327 expects; Dec divide, multiply, `floor`, `round_to` with ties; known answers
- [lukewilliamboswell/roc-time](https://github.com/lukewilliamboswell/roc-time) at `9a347d54310d`: 513 expects; I128 multiply, `div_floor`, `mod`, lowest/highest edges; some Dec
- [pmarreck/random](https://github.com/pmarreck/random) at `025671ff4b83`, `roc/` only: 198 expects, 92 on I128/U128 fixed point; known answers
- [lukewilliamboswell/roc-graph-layout](https://github.com/lukewilliamboswell/roc-graph-layout) at `fca194230040`: 475 expects; F64 with infinity, NaN and `highest` edges
- [exercism/roc](https://github.com/exercism/roc) at `70f70a7992aa`: 2,351 expects over 144 exercises, from canonical data; Dec, F64, shallow recursion

### Notes

- `roc-toml`'s tests come from `gen-toml-test.py`. Run the generator on
  the desktop and copy its output; the Pis run only `roc`.
- `roc-mcp-sdk`'s end-to-end suite and `roc-redis` may need a server or
  network; run what needs no outside service, and record what was
  skipped.
- Under qemu, run `roc test` with `--jobs=4`. With 12 or more workers per
  pool the arm32 `roc` runs out of 32-bit address space (upstream draft
  55), and every root of the batch fails with `SystemResources` or
  "preallocate virtual address space". 4 matches the Pis' cores, so
  qemu runs the Pis' thread layout. The Pis need no flag.
- `roc-random`: `roc test package/main.roc`, then `roc test
  examples/<name>.roc` for each of the 10 examples. Skip `verification/`
  (roc-star and basic-cli platforms by URL, Python drivers); record it as
  skipped.
- `rocx`: `roc test packages/charts/main.roc` and `roc test
  packages/intl/main.roc` (intl depends only on the local `../time`).
- `roc-time`: `roc test package/main.roc`. Skip `tests/` (roc-star
  platform by URL); record it as skipped.
- `pmarreck/random`: `roc test roc/test.roc`. It has no compiler pin;
  whether it builds is unverified.
- `roc-graph-layout`: `roc test package/main.roc`. Some expects compare
  exact F64 results; triage any difference as a real bug or a rounding
  difference before calling it either.
- `exercism/roc`: per `bin/verify-exercises`, copy each exercise's
  `.meta/` example solution over the stub, then `roc test` its
  `<name>-test.roc`. Skip the platform tests (`bin/is-platform-test`).

### Coverage gap

- The packages are mostly parsing and encoding: strings, lists, small
  integers.
- They use little `Dec`, little `I128`/`U128`, few floats, and little
  deep recursion. These are where a 4-byte word changes most.
- Cover the gap with the repo's eval corpus (it has Dec, 128-bit and
  deep recursion cases), and the linked tests.
- The packages added above fill Dec, I128 and F64 (survey 2026-12-15).
  Deep and mutual recursion is unfilled; F32 and I128 wrapping are thin.
- Fill that with the gap package designed in
  `arm32-gap-package-design.md` (decided 2026-12-15):
  - Two pure packages, run with `roc test`: `arm32-gaps/` (Wide128,
    Float32, Args, DecEdge, Shallow) and `arm32-gaps-deep/` (Recur,
    Mutual, Trees); about 136 expects with known answers.
  - Kept in the testing workspace first; a case that finds a bug goes
    upstream as an eval corpus case.
  - First step: measure the real frame sizes, then fix the depths.
  - `I128.lowest % -1` is not pinned: no doc states its result.
  - Written 2026-12-16: `arm32-gap-packages/` at the top of the notes
    branch, 154 expects. All pass natively and under qemu, dev and
    interpreter; measured arm32 frames are 80-528 B.

## Platforms on the Pis, with the new backend

From a survey of the platforms on
[roc-awesome](https://github.com/lukewilliamboswell/roc-awesome)
(2026-12-08). None of the 20 ships an arm32 host yet. Most hosts use `roc
glue` output, which does not compile for 32-bit Arm until part 21 (the glue
fix; now part 22) lands. It is in the branch now. Run each platform's own
checks with the arm32 `roc`, on the desktop first, then under qemu, then on both Pis, as for the packages
above.

- **Effort:** hours of host and build-script work to make the platform
  build and run for arm32, before any Pi run.
- **Risk:** the chance that work hits a blocker not yet known (low,
  medium or high).
- **Run order:** rocboy first (it needs no glue, so it can start before
  part 21), then roc-platform-template-zig, then basic-cli.
- **Pass:** each platform's own oracle gives the same result on every
  machine (see each entry).

1. [roc-platform-template-zig](https://github.com/lukewilliamboswell/roc-platform-template-zig)
   - What: its 12 example apps, each checked by `tests/spec.json` (stdout,
     stdin, exit code): stdin, args, exit codes, `dbg` and expects.
   - Pass: every app matches its `tests/spec.json` entry.
   - Needs: part 21; then an `arm32musl` entry in `targets:` and in
     `build.zig`, the arm32 musl runtime files, compiler-rt, and two small
     host fixes for a 4-byte word (the result payload write and an
     `@alignCast`).
   - Effort: about 3 to 5 hours, low risk.
2. [rocboy](https://github.com/D35P4C1T0/rocboy), a Game Boy emulator
   - What: 212 KB of Roc, heavy on `U64` and bit operations; `roc test` on
     `src/Bits.roc` and `src/Timers.roc`; headless test ROMs with serial
     output (downloaded separately).
   - Pass: `roc test` results equal the desktop's, and each test ROM's
     serial output equals the desktop's (and the ROM's own pass text).
   - Needs: no glue, so it can start before part 21. An `arm32linux`
     Archive target, the Makefile's target changed, and its C host linked
     with SDL2 on the Pi (`libsdl2-dev:armhf`).
   - Effort: about 2 to 4 hours, medium risk (the SDL2 link, and speed on
     the Pi 3).
   - Done, headless, on both Pis: same results as natively
     (`reviews/rocboy-pi-results/`).
3. [basic-cli](https://github.com/roc-lang/basic-cli)
   - What: 38 examples and a test suite: files, directories, stdin,
     processes, TCP, TLS, HTTP, SQLite, tty, time, random, threads.
   - Pass: its test suite's per-test results equal the desktop's. Its
     thread tests also serve the memory-ordering check.
   - Needs: part 21; then the `armv7-unknown-linux-musleabihf` Rust
     target in its build script, arm32 linker inputs, and its glue file
     regenerated.
   - Effort: about 8 to 16 hours, medium-high risk.

## Definition of done

Still open on 2026-12-26:

- the community packages on both Pis
- roc-platform-template-zig and basic-cli on both Pis
- F32 denormals in the SIMD corpus (the linked tests cover scalar ones)

The testing is done when all of these hold:

- Each Pi's OS, kernel, page size and settings are recorded.
- Every binary passed its qemu `-cpu cortex-a9` run and the disassembly
  scan.
- The six repo suites ran on the desktop, under qemu and on both Pis,
  with per-test results diffed.
- Every package that builds on the desktop ran on both Pis.
- rocboy ran on both Pis; template-zig and basic-cli too once part 21
  has landed (or are recorded as waiting on it).
- Each hardware-only check (cache flush, alignment, high pointers, NEON
  denormals, memory ordering) has a recorded result on both Pis.
- `dmesg` showed no deprecation or emulation message.
- Every difference is triaged: fixed with a regression test, or filed
  with its smallest program.
- One ReleaseFast timing set (build mode checked) is recorded per Pi.
