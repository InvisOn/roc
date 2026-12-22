Adds 32-bit Arm Linux as a target: ARMv7-A with VFPv3-D32 and NEON, hard-float (`arm32musl` and `arm32linux`). The dev backend gets an arm32 code generator. `roc` also runs on such a machine itself.

arm32 builds use the dev backend. It is arm32's default: `roc build` with no `--opt` uses it, and `--opt=size` and `--opt=speed` are refused for arm32.

Based on `main` at `46023c422d`. 157 commits, about 32,900 added and 4,050 removed lines. Git's default diff shows about 45,200 and 16,400, because it lines up `LirCodeGen.zig` badly; `git diff --diff-algorithm=minimal` shows the real change.

arm32 follows how the dev backend handles x86_64 and aarch64. The places where it can't, or doesn't yet, are listed below.

Test platforms named below, all already in the repo:

- `test/fx`: the platform for effects (stdout, stderr, stdin and more). Its 154 programs check their output against io specs.
- `test/fx-open`: the platform whose apps use effectful `expect!`.
- `test/int`: a small app that passes integers and boxed values to and from the host.

## Supported Raspberry Pi models

- **Tested on:** Raspberry Pi 3 and Raspberry Pi 5.
- **Compatible chip architecture, not tested:** Raspberry Pi 2, 4, 400, 500 and Zero 2 W, and every Compute Module except the first. Their CPUs run ARMv7-A code and have NEON.
- **Not compatible:** Raspberry Pi 1 (A, A+, B and B+), Zero, Zero W and Compute Module 1. Their CPU is ARMv6 without NEON.
- **Not Linux machines:** the Pico boards are microcontrollers, so this target doesn't cover them.
- Both 32-bit and 64-bit systems can run these programs. On a 64-bit system, `arm32linux` programs also need the 32-bit glibc (`libc6:armhf` on Raspberry Pi OS). `arm32musl` programs need nothing extra.

## Cross-compiling

Works in both directions, at the dev backend.

- **To arm32:** an x86_64, macOS or Windows `roc` builds `arm32musl` programs, and a Linux one builds `arm32linux` too. CI builds the arm32 test programs on x86_64 and runs them under qemu. Programs cross-built on x86_64 Linux also ran correctly on a Raspberry Pi 3 and a Raspberry Pi 5.
- **From arm32:** an arm32 `roc` builds programs for other targets. For `x64musl` and `arm32musl` at `dev`, and for `x64musl` at `speed`, its output is byte-identical to an x86_64 `roc`'s for 15 test programs. On a Raspberry Pi 5, the `x64musl` and `x64glibc` programs it built were byte-identical too.
- **Not possible:** `--opt=size` and `--opt=speed` for an arm32 target, from any machine (see below). glibc targets need a Linux machine to build on, as for every other glibc target.

## What doesn't work on arm32

- **Optimised builds.** `--opt=size` and `--opt=speed` need the LLVM backend, which compiles no Roc code for arm32, so they are refused for arm32. The message says the dev backend is the default. `roc build` with no `--opt` uses `dev` for arm32 and `speed` for other targets. `roc build --fuzz` needs LLVM's coverage instrumentation, so it is refused for arm32 too.
- **A single function with more than about 32 MiB of code.** An A32 jump reaches 32 MiB either way, and jumps inside one function don't go through a veneer. The build stops with an error that says so, and names the module when it knows which one it is. Whole programs can be any size: calls that don't reach go through branch islands, as on aarch64.
- **Rust glue for platforms that exchange SIMD vectors.** Stable Rust has no NEON types on 32-bit Arm ([Rust issue 111800](https://github.com/rust-lang/rust/issues/111800)), so the glue stops at compile time and says why.
- **Some struct and 128-bit arguments in Zig hosts.** Zig 0.17 passes some arguments incorrectly on 32-bit Arm ([Zig issue 37018](https://codeberg.org/ziglang/zig/issues/37018)), and the values arrive as garbage. The generated Zig glue stops the build with an error that names the function and the arguments.
  - Three kinds of argument can be affected: a struct of at most 64 bytes, aligned to at most 4, with a member wider than 4 bytes (such as a `Str`), unless it is all floats; a larger struct with a 16-aligned member; and an `I128` or `U128` after other arguments already use the stack.
  - Whether an argument really moves depends on the whole signature, so the glue works out both placements and flags only functions where they differ.
  - In a `zig test` build the check is off for hosted functions, because a test can't see the host's root file.
  - The way out is to write that function in C, or pass the value in a `Box`. Zig can't see that a function is written in C, so the host then lists it: `pub const roc_hosted_outside_zig = .{ "roc_greet" };`
  - The `app-model` glue test hits this, so its Zig host expects the error on arm32. Its C and Rust hosts run. One `test/fx` host function is written in C for the same reason.
- **Zig hosts from outside this repo** must set `std.Options.page_size_max` (64 KiB on 32-bit Arm Linux), or they crash on a kernel with 16 KiB pages, such as a Raspberry Pi 5's. Every executable and archive in this repo sets it, and a tidy check enforces that.
- **Building `roc` itself for `arm-linux-gnueabihf`.** `build.zig` maps the glibc triples to the musl LLVM bundle, and on 32-bit Arm that bundle doesn't link with glibc: musl has its own names for the 64-bit time functions (`__stat_time64` and others). `roc` picks its native target by the ABI it was built for, as on x86_64 and aarch64. So a musl `roc` picks `arm32musl` on a glibc system too, and `arm32linux` becomes the default once `roc` is linked with a glibc LLVM.
- **Older or smaller CPUs.** ARMv6 and ARMv7 without NEON are not supported. There, `roc` and headerless apps print what the CPU lacks and exit with status 1. They read `AT_HWCAP` before any code built for the floor runs. A platform's host starts before any Roc code, so a program with its own host dies with SIGILL unless the host checks the CPU itself; the platform docs say so.
- **wasm tests on an arm32 host.** The eval tests on an arm32 `roc` run the interpreter and the dev backend only. bytebox, the wasm interpreter the tests use, keeps a wasm memory in one place so it never moves, so it wants room for its maximum. Roc's wasm modules declare no maximum, which means 4 GiB, and bytebox refuses that on a 32-bit host. Only tests run wasm this way; building wasm programs works.
- **Existing limits that arm32 is the first to meet:** `roc run` images are capped at 256 MiB on a 32-bit host, and the builtins use the portable SHA-256 and UTF-8 code (performance only).

## Where arm32 differs from the other targets

Because of 32-bit or Arm:

- Every frame realigns the stack to 16 bytes. The Arm ABI guarantees 8, and Roc lays out Dec, 128-bit integers and vectors at 16.
- 64-bit values take two registers, and 128-bit values stay in memory.
- No values are kept in callee-saved registers across statements. Too few registers are free.
- Division calls Arm's `__aeabi_*` routines. The CPU floor has no divide instruction.
- Objects are ELF32 with REL relocations.
- Objects carry `.ARM.exidx` and `.ARM.extab` unwind tables beside `.eh_frame`, because the C++ and Rust runtimes on 32-bit Arm Linux unwind with those. C++ exceptions and Rust panics cross Roc frames, also from `roc_crashed` after a Roc `crash`. Code the compiler runs in its own process isn't registered with an unwinder.
- LLVM-built runtime objects for arm32 name the hard-float EABI environment (`musleabihf`, `gnueabihf`), as the target triple does. Without it, LLVM writes no EHABI unwind steps for the builtins, and compiler-rt doesn't name its routines `__aeabi_*`.
- Every executable asks the kernel for the page size. Zig fixes it at 4 KiB on 32-bit Arm, which is wrong on a Raspberry Pi 5.
- C glue spells 128-bit integers as structs on 32-bit Arm, where C has no `__int128`.

By choice, and could change:

- `roc build` with no `--opt` picks `dev` for arm32 once the platform's target is selected (`defaultBuildOpt` in `src/cli/main.zig`). An explicit `--opt=size` or `--opt=speed` is refused for arm32, never turned into `dev`. `roc test`, `repl` and `glue` refuse them on an arm32 machine, because they run the code in their own process.
- In 5 places in the SIMD lowering, arm32 takes its registers in a different order, so its `switch (isa)` arm finishes the operation and a later switch gives arm32 an `unreachable` arm. design.md describes this.
- The encoder's tests are generated from an assembler's output, not written by hand.
- The C runtime start files for the musl test platforms are copied from Zig at build time. For `arm32linux`, `crti.o` and `crtn.o` are committed, as they are for `x64glibc` and `arm64glibc`.
- `test/fx` and `test/fx-open` list `arm32linux`, their only glibc target.
- Dev builds don't use the prebuilt code images that make linking faster on 64-bit targets.
- A new tidy check makes sure each new executable sets the page size option.

## What changes for other targets

No snapshot of another target's code changes.

- On `main`, the dev backend can stop with an internal error in a program larger than a branch reaches (128 MiB on aarch64, 32 MiB on arm32), when a function several MiB long starts with a call to a linked symbol. `main` plans the island for that call too late. This PR plans it in time. Tested on arm32, and on aarch64 with a 193 MiB program under qemu.
- On `main`, an aarch64 program with more than about 128 MiB of code can build without an error and then hang or crash. The compiler doesn't record the calls that go through a branch island to a linked symbol, so linking can move or drop their stubs. This PR records them. Tested with a 156 MiB program on a Raspberry Pi 5.
- A string pattern with captures reloads two values for each capture (x86_64 and aarch64). Keeping them in registers needs eleven at once, which is all arm32 has.
- Sign-extending to 128 bits takes one instruction less (aarch64).
- `roc run` and `roc test` link a host for each set of hosted functions an app calls, so apps that call different functions don't share a cached host. On `main`, an app can reuse a host that lacks a function it calls, and crash. The cache formats change, so existing caches are rebuilt once.
- aarch64 shares its bookkeeping for branches that don't reach with arm32, in `BranchIslands.zig`. 77 sampled programs are byte-identical with and without the sharing.
- The interpreter that `roc build --opt=interpreter` links reports a panic through the host, as the dev backend's shim does, and uses no thread-local storage on Linux. The build checks for that, and checks that shim's symbols for arm32.
- `src/fast_mem.zig` takes `memset`'s fill value as a C `int`. `main` reads it incorrectly on 32-bit Arm, so an optimised `roc` there can build a wrong program at `--opt=speed`, for any target.
- The nightly job `zig build -Dtarget=arm-linux-musleabihf` fails on `main` because of several `u64` and `usize` mixes. This PR fixes them, and the build passes at `6871a5fd30`. The largest compile takes about 14 GB, and several can run at once, so a 16 GB CI machine needs the swap file that the job already sets up. The nightly job for `x86-linux-musl` fails on `main` and here: a size check at `src/lir/LIR.zig:2214`, which this PR doesn't touch, is its only error here.
- `roc build` settles its level after the platform's target is selected. `roc install` doesn't print the level when it installs an app. The `--opt` help has a sentence about arm32.
- A `roc` on a 32-bit host gives constants the same symbol names as one on a 64-bit host. `main` hashes two lengths at the host's pointer width (`src/check/const_store.zig`). Output on 64-bit hosts is the same as `main`'s.
- The dev backend sizes a loop's step slot by the target's pointer width. `main` uses the compiler's own, which reserves too little when a 32-bit `roc` builds for a 64-bit target.
- One new developer-diagnostic variable, `ROC_ARM32_BRANCH_REACH_BYTES`, lowers the call reach the arm32 backend assumes, for tests. Release compilers don't read it.
- Generated C and Rust glue has `RocI128` and `RocU128` names on every target. On every target but arm32 they are the types `main` uses.

## Tests and CI

- `test/fx` compiles one C file and has ABI test functions on every target. The glibc test stub has 13 more symbols for every glibc target, which `test/fx` needs to link.
- MiniCI runs three more source checks. `run-check-glue-abi` on Linux needs Rust's `armv7-unknown-linux-musleabihf` target.
- Every pull request builds arm32 code and runs it under qemu, in five new MiniCI shards on Linux x86_64. All five passed on GitHub at `6871a5fd30`, and took 35 to 46 minutes each:
  - `linux-arm32`: linked tests and glue hosts run, and so do `test/int`, the SIMD tests, three `test/fx` programs and a headerless app. The `test/fx` and `test/fx-open` programs are built, not run.
  - `linux-arm32-unit`: the compiler's own Zig unit tests, 8,520 passing. A new suite joins by itself. The largest compile takes the job to about 14 GB. Suites left out are listed with their reasons in `src/build/arm32_unit.zig`.
  - `linux-arm32-eval-1` to `-3`: the eval tests, in three parts. Each part builds the test runner for arm32, which peaks at about 21 GB of memory, so on a 16 GB CI machine it needs the swap file that the shards already set up.
  - A complete local `zig build minici` on Linux runs all these jobs too, so it needs `qemu-user-static` and about 21 GB of memory. `--minici-fast` skips them.
  - The shard that runs `run-test-cli` installs qemu too, so the arm32 programs those tests build are also run.
  - Rough times of the test steps on 16 threads, after the build: `linux-arm32` 13 min, `linux-arm32-unit` 28 min, `linux-arm32-eval-1` 35 min, `-2` and `-3` 10 min each.
- Nightly: macOS and Windows hosts cross-build `test/int` and `test/fx` for `arm32musl`, and `test-int-on-target` runs their int apps under qemu.

## How it was tested

The results are from `6871a5fd30`, the last commit before the rebase onto `46023c422d`. Cells marked ¹ are from `ace0761456`, an earlier commit of this PR. The programs were built with the dev backend. CPU: Cortex-A9 under `qemu-arm-static` on x86_64 Linux, a Raspberry Pi 3 (32-bit kernel, 4 KiB pages) and a Raspberry Pi 5 (64-bit kernel, 16 KiB pages). For arm32, `roc` and the eval tests were built with ReleaseSafe, and the Zig unit tests with Debug.

On earlier commits, both Pis also ran a 55 MB program that needs branch islands, 10 test programs each for `arm32musl` and `arm32linux` built by `roc` on the Pi itself, and programs that crash and overflow the stack.

| Check | qemu | Pi 3 | Pi 5 |
|---|---|---|---|
| Eval tests | 2,806 pass, 0 fail | 2,806 pass, 0 fail | 2,806 pass, 0 fail |
| `test/fx`, musl | 154 of 154 | 154 of 154 | 154 of 154 |
| `test/fx`, glibc | 154 of 154 | 154 of 154 | 154 of 154 |
| `test/fx-open` and headerless apps, musl and glibc | 15 of 15 each | 15 of 15 each | 15 of 15 each |
| Linked test programs, with the exception cases | 118 of 118 | 118 of 118 ¹ | 118 of 118 ¹ |
| Runtime unit tests (sljmp, base, fast_mem, relocatable loader, machine-code shim) | pass | pass | pass |
| All Zig unit tests that CI runs for arm32, the row above included | 8,520 pass, 44 skipped | 8,520 pass, 44 skipped | 8,520 pass, 44 skipped |
| `test/int` app, musl and glibc | pass | pass | pass |
| SIMD tests | pass | pass ¹ | pass ¹ |
| `roc` itself: check, test, build, run | pass ¹ | pass | pass |
| `roc` itself: headerless apps, effectful `expect!` | pass ¹ | pass | pass |

<details>
<summary>Test details: exceptions, byte-for-byte comparisons, what was not tested</summary>

The checks in this list were made on earlier commits, except the eval count and the `minici` run.

- An arm32 `roc` under qemu and an x86_64 `roc` build byte-identical programs: 15 programs, for `x64musl` and `arm32musl`, at `dev`, and for `x64musl` at `speed`.
- Suites run for arm32 by hand and left out of CI have 28 failing tests, none from a compiler bug: 14 assume a 64-bit host or text that arm32 output doesn't contain, and 14 need bytebox to reserve 4 GiB. This PR doesn't fix them.
- The eval run skips 113 tests. x86_64 skips the same 113.
- On the Pi 5, glibc programs ran with the system's armhf glibc (multiarch, 64 KiB-aligned loader).
- `roc check` passes on all three with an empty cache, a full cache, and both `--specialize` settings, and reports a stack overflow during compile-time evaluation at its source line.
- Exceptions: C++ hosts with LLVM libunwind (musl and glibc) and with libgcc, and Rust hosts on musl and glibc, throw from hosted functions and from `roc_crashed`. Each catches every throw with the callee-saved registers intact. Without the tables every host aborts on the first throw; without the EABI environment name, the `roc_crashed` case loops forever.
- The SIMD change to `switch (isa)` arms gives byte-identical executables for the SIMD corpus and 18 `test/fx` programs on `arm32musl`, `x64musl`, `x64v1musl`, `arm64musl` and `arm64v1musl`.

On x86_64 Linux:

- `zig build minici`: all 125 steps passed at `6871a5fd30`, before the rebase onto `46023c422d`. Run in two halves (`--minici-before run-test-arm32-unit` and `--minici-from run-test-arm32-unit`).
- `zig build run-test-cli`: no failures. With `--cross-target=arm32musl` and `--cross-target=arm32linux`: 167 of 167 each, at `dev`. These build the `test/int`, `test/fx` and `test/fx-open` programs for arm32 without running them; the table above has the runs.
- No instruction above the CPU floor in any of the 1,039 arm32 test programs, from disassembling them.

Not tested: macOS and Windows hosts, ReleaseFast builds of this commit, and a host compiled as Thumb, which is Debian GCC's default (the loader has a unit test for a call into Thumb code).

</details>

To run the arm32 tests, with `qemu-arm-static` installed:

```
zig build run-test-arm32-unit -Dtarget=arm-linux-musleabihf -Dcpu=generic+v7a+vfp3+neon
#   the three large suites have steps of their own, with the same two flags:
#   run-test-arm32-unit-lsp, run-test-arm32-unit-lsp-integration, run-test-arm32-unit-glue
zig build run-check-arm32-linked
zig build build-arm32-linked   # then copy zig-out/arm32-linked to an Arm machine and run run.sh
```
