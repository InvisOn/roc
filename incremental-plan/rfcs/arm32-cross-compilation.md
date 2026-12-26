# Cross-compile to and from 32-bit Arm at every optimization level

- **Status:** Accepted, in progress. Split: F1, F4 and the arm32 register
  count are in upstream PR 14096, which is open for review. LLVM builds for
  arm32 are not in it.
- **Scope:** Branch
- **Plan row:** none; follow-up to the arm32 PR
- **Branch:** `arm32-llvm-follow-up`, tip `ff7a8b9f81`. Local only, so its
  commits below can't be looked up on the fork. Not built or tested as of
  2026-12-22. Its base is an arm32 PR commit dropped since; it has not been
  moved onto the rebased PR.
- **Fork PR:** not yet.
- **Parent:** none
- **Base:** `d1a3d3376b`
- **Head:** `3d15f7daf5`. Every `path:line` below is at this commit.

## Update, 2026-12-22, facts checked again on 2026-12-26

The text below is the RFC as proposed. What was decided and done since:

- **The split.** The arm32 PR is dev backend only: upstream PR 14096, fork
  branch `arm32-ARMv7-A` (fork PR #79). At its head `7b22a23dff` it is 159
  commits on upstream `db3240967f`. LLVM builds for
  arm32 moved to the follow-up branch `arm32-llvm-follow-up`. This
  reverses the 2026-12-21 choice to put F2 in the arm32 PR (D9).
- **Hashes:** arm32 PR hashes below are the ones in that PR.
- **F1, the faulty `memset`:** in the arm32 PR, `a47bdbbab0`. Its test
  runs under qemu in ReleaseFast (`zig build run-test-arm32-unit`).
  - An arm32 `roc` with the fix built 15 test programs for `x64musl` at
    `speed`, byte-identical to an x86_64 `roc`'s (the PR's description).
- **F2, in the arm32 PR:**
  - `8804c40857` Pass arm32 procedure arguments by the AAPCS32 rules.
    `markRegisterOverflow` has its arm32 arm, sharing the rules with the
    dev backend (`Arm32ArgumentRegisters`).
  - `compilesProceduresFor` still says no for arm32, so LLVM compiles no
    arm32 procedures there.
  - `roc build` with no `--opt` uses `dev` for arm32 (`defaultBuildOpt`
    in `src/cli/main.zig`). `--help` says so.
  - An explicit `--opt=size` or `--opt=speed` is refused for arm32
    (`requireLlvmBuildTarget`). It is never turned into `dev`.
  - `roc test` and `roc repl` refuse them on an arm32 machine
    (`requireLlvmProcedureHost`); `roc glue` too
    (`requireLlvmPluginHost` in `src/glue/glue.zig`).
  - `roc build --fuzz` is refused for arm32.
  - design.md: "arm32 Default Backend".
- **F2, on `arm32-llvm-follow-up`:**
  - `1389104473` Build arm32 programs with the LLVM backend. It includes
    the `%progbits` spelling for `--debug` and the `__aeabi_*` private
    runtime names. It replaces `4cb9a9c839` and `8f580506a9` from the old
    branch `arm32-r6-llvm`.
  - `9734eb7281` Test optimized arm32 builds on every pull request.
  - `ff7a8b9f81` Return I128 and U128 to an 8-aligned slot on arm32.
- **Default level:** `dev` stays arm32's default, in the follow-up too.
  `size` and `speed` are used only when `--opt` asks. Reason: LLVM has no
  stack probes for 32-bit Arm Linux. This is D4 alternative 2, not the
  alternative 1 chosen on 2026-12-21.
- **LLVM inside `roc` on an arm32 machine (D3):**
  - Arm32 PR: refused, as D3 alternative 1 says. `roc test`, `roc repl`
    and `roc glue` refuse `--opt=size` and `--opt=speed` there.
  - Follow-up branch (made before this rule): on any 32-bit host,
    `roc test`, `roc repl` and `roc glue` use `dev` at every level
    (`levelInProcess`). `roc build` and
    `roc run` use LLVM.
  - `roc install` builds a glue spec with the dev backend on an arm32
    machine (`b642aef0c2`, in the arm32 PR).
- **Unwinder names (D5, alternative 1):** on the follow-up branch.
- **F5, constants (D8, alternative 1):** the design.md sentence is on the
  follow-up branch only, not in the arm32 PR.
  - The PR fixes a related difference: a 32-bit host named some constants'
    symbols differently (`c9ec330cf9`).
- **F4, the headerless interpreter build:** fixed in the arm32 PR,
  `65628dee48`, neither D7 alternative. The interpreter shim uses no
  thread-local storage and panics through the host. The build checks
  the archive for thread-local sections.
- **F3:** the arm32 part is fixed in the arm32 PR (`49c9451a61`). The
  glibc advice now names `x64musl`, `arm64musl` or `arm32musl`
  (`src/cli/targets_validator.zig:416-423` at `7b22a23dff`). It lists
  all three, not the musl target of the same architecture. The refusal
  itself stays.
- **A check for building on arm32 (Recommendation item 2):** only the
  `memset` unit test under qemu. No CI check builds other targets with an
  arm32 `roc`; it was done by hand (F1 above).
- **Open: stack probes.** LLVM has no stack probes for 32-bit Arm Linux.
  - A stack overflow on a thread other than the main one can overwrite
    memory below the thread's guard, when a frame is larger than the
    guard.
  - One such call was seen to return normally after overwriting 16
    bytes.
  - On the follow-up branch, design.md "Stack Probes" states the limit,
    and `dev` stays the default because of it. The owner has not chosen
    yet between that and another answer.
- **Settled (2026-12-22): `size` and `speed` are refused for arm32.**
  The owner chose refusal, as "Discussion" below says: an explicit
  `--opt=size` or `--opt=speed` is never turned into `dev`. `dev` is the
  default. The commit that made them `dev` was dropped from the arm32 PR.
- **Fixed: the reason given for no arm32 procedures.** The
  `compilesProceduresFor` doc comment
  (`src/backend/llvm/MonoLlvmCodeGen.zig:15510-15516` at `7b22a23dff`)
  and design.md "arm32 Default Backend" now say LLVM's procedure code does
  not support arm32 and arm32 has no LLVM private runtime. They no longer
  cite a missing register budget.

## Abstract

Two things fail when cross-compiling with arm32:

- **From an arm32 machine**, `--opt=speed` can produce a program that
  gives wrong answers, for any target. The arm32 `roc` contains a faulty
  `memset`, and LLVM uses it. The fix is about three lines. It belongs in
  the arm32 PR.
- **For arm32**, `--opt=size`, `--opt=speed` and `--fuzz` are refused, from
  any machine. The refusal protects one unwritten switch arm
  (`markRegisterOverflow`) and a few small gaps.

A throwaway prototype of 93 added lines fills most of the second gap: 410
of 411 test programs built at `speed` match x86_64's output and exit code,
and the other matches arm32's dev backend. This RFC recommends doing that
work properly in a follow-up PR. Everything else either works or fails the
same way for other architectures.

## Problem

- An arm32 machine can build a wrong program and report no error (F1).
- An arm32 user gets no optimised builds. Every other target has them.
- `--fuzz` needs LLVM, so arm32 has no fuzz builds either.
- Nothing in CI builds on an arm32 machine for another target. That is why
  the first one went unseen.

### What works and what fails

How each result was found:

- **ran**: built here. Programs for Linux were also run, on x86_64 or
  under qemu user emulation.
- **built**: built here, not run (no such machine).
- **read**: from the code and CI files only.

Building **for** `arm32musl` and `arm32linux`, on x86_64 Linux:

| Build | Result | Evidence |
|---|---|---|
| no `--opt` | works | ran |
| `--opt=dev` | works | ran |
| `--opt=speed`, `size` | **fails (F2)** | ran |
| `--fuzz` | **fails (F2)** | ran |
| `--opt=interpreter` | refused | ran |
| static library, dev | works | ran |
| shared library, dev | works | ran |
| headerless app, dev | works | ran |
| platform with a host, dev | works | ran |
| SIMD corpus, dev | works | ran |
| `--debug`, dev | works | built |
| `--watch`, dev | works | ran |

- The interpreter refusal is not an arm32 gap. `--target=arm64musl` gets
  the same one.
- There is no "object" output kind. A platform picks an executable, a
  static library or a shared library.
- The repo's `archive` and `dylib` test platforms list no arm32 target.
  The runs above added one, with a small C host.
- glibc details for `arm32linux`:
  - The executable names `/lib/ld-linux-armhf.so.3` and ran against a
    real armhf glibc.
  - The platform supplies `Scrt1.o`, `crti.o`, `crtn.o` and the
    `libc.so` stub, as for `x64glibc`.
  - A headerless app links no libc, so it is a static executable. That
    is the same for `x64glibc` and `arm64glibc`.

The same builds on other machines:

| Host | dev, musl | dev, glibc | speed, size | Evidence |
|---|---|---|---|---|
| aarch64 Linux | works | works | fails (F2) | read |
| macOS | works | **refused (F3)** | fails (F2) | read |
| Windows | works | **refused (F3)** | fails (F2) | read |
| arm32 Linux | works | works | fails (F2) | ran |

- F3 is not an arm32 gap. `x64glibc` and `arm64glibc` are refused there
  too.
- Nightly CI has `arm32musl` lanes on macOS and Windows
  (`.github/workflows/ci_cross_compile.yml:25`). They have not run on
  GitHub yet.

Building **on** arm32 Linux for other targets:

| Target | dev | speed | Evidence |
|---|---|---|---|
| `x64musl`, `x64v1musl` | works | builds, **F1** | ran |
| `x64glibc` | works | builds, **F1** | ran |
| `arm64musl` | works | builds, **F1** | dev ran, speed built |
| `arm64glibc` | works | builds, **F1** | built |
| `x64win`, `arm64win` | works | builds, **F1** | built |
| `x64mingw`, `arm64mingw` | works | builds, **F1** | built |
| `x64mac`, `arm64mac` | works | builds, **F1** | built |
| `x64freebsd`, `x64netbsd` | works | builds, **F1** | built |
| `x64openbsd` | works | builds, **F1** | built |
| `wasm32`, `wasm32v1` | works | builds, **F1** | built |

- "builds, F1" means that it builds, and that the program can be wrong.
- These are a headerless app for every row and the `test/int` app for the
  Linux and Windows rows (`x64v1musl` and `arm64glibc` at `dev` only).
- Also ran from arm32: shared libraries for `x64glibc` at both levels.
  Also built: a static library at `speed`, `--fuzz` and `--debug`.
- `--opt=size` for another target was run with one program only (F1). It
  takes the same path as `speed`.
- `x64linux`, `arm64linux` and `x64elf` are refused for a headerless app
  from x86_64 too. The default platform does not list them.
- 46 `x64musl` builds of `test/fx` programs made on both machines, mostly
  at `speed`, printed the same.
- 56 comparisons of LLVM objects from both machines: 48 were identical.
  - 2 differ because of F1: one program, on `arm64musl` and `x64win`.
  - 6 come from programs whose constants differ (F5). This was
    checked in 4 of the 6.

### Breakages you can run

> Commit: `3d15f7daf5`. Run from any directory holding this `hello.roc`:

```roc
main! = |_args| {
    echo!("hi")
    Ok({})
}
```

**F1. A program built on an arm32 machine can be wrong.** An arm32 gap,
and the only one here that gives wrong results.

`dec.roc`:

```roc
main! = |args| {
    d = args.len().to_dec()
    neg = 0.0 - (d + 0.75)
    echo!("${neg.to_i8_wrap().to_str()} ${neg.to_i64_wrap().to_str()} ${neg.to_i128().to_str()} ${neg.to_u64_wrap().to_str()}\n")
    Ok({})
}
```

```sh
roc build --opt=speed --target=x64musl --output=dec dec.roc   # on arm32
./dec a                                                       # on x86_64
```

Output you get (from an arm32 `roc` built at `552b472acc` plus the
default-backend change; `src/fast_mem.zig` is the same at the head):

```
-102 -2668881150727506022 -2668881150727506022 15777862922982045594
```

Output that's right, and what an x86_64 machine's build prints:

```
-1 -1 -1 18446744073709551615
```

- `--opt=dev` and `--opt=size` gave the right answer for this program.
  `size` also uses LLVM, so it is not safe in general.
- Another program was wrong for `arm64musl`:
  `test/fx/runtime_dec_to_int_wrap_widths.roc`.
- Cause: on musl, `roc` exports its own `memset` (`src/fast_mem.zig:25`).
  It declares the fill value as `u8`. C declares it as `int`, and the
  function must drop all but the low byte.
- LLVM fills numbers with `memset(p, -1, n)`. On Arm, the function takes
  the whole register as the byte, so 4 to 15 byte fills come out as
  `fe fe fe ff` patterns. LLVM's "all ones" constant is then wrong.
- It shows only on Arm, and only in release builds of `roc`. The same test
  passes on x86_64, 32-bit x86 and aarch64, and in Debug.
- Upstream has the same code. It does no harm there, because upstream
  ships no arm32 `roc`.

**F2. No optimised or fuzz build for arm32.** An arm32 gap.

```sh
roc build --opt=speed --target=arm32musl hello.roc
roc build --opt=size --target=arm32linux hello.roc
roc build --fuzz --target=arm32musl hello.roc
```

Output you get:

```
Error: roc build --opt=speed needs the LLVM backend, which does not support arm32musl. Leave out --opt to use the dev backend, arm32musl's default.
Error: roc build --opt=size needs the LLVM backend, which does not support arm32linux. Leave out --opt to use the dev backend, arm32linux's default.
Error: `roc build --fuzz` needs the LLVM backend, which does not support arm32musl.
```

Output that's right: a binary that prints `hi`, as with
`--target=arm64musl`, and a fuzz build.

- Refused by `requireLlvmBuildTarget` (`src/cli/main.zig:11783-11793`),
  and for `--fuzz` alone at `:8681-8687`.
- Both ask `MonoLlvmCodeGen.compilesProceduresFor`
  (`src/backend/llvm/MonoLlvmCodeGen.zig:15463`).
- That says no because `markRegisterOverflow` has only an `unreachable`
  for arm32 (`src/layout/abi/call.zig:387`).

**F3. No glibc target from macOS or Windows.** Not an arm32 gap, and from
reading only.

```sh
roc build --target=arm32linux hello.roc     # on macOS or Windows
```

Output you should get, put together from
`src/cli/targets_validator.zig:409-430`:

```
Cross-compilation to glibc targets (arm32linux) is not supported on macos.
glibc targets require dynamic linking with libc symbols that
are only available on Linux.
Use a statically-linked musl target instead:
  x64musl or arm64musl
```

- The refusals are at `src/cli/main.zig:11811-11819` (LLVM) and
  `:12945-12953` (dev). They return `error.UnsupportedCrossCompilation`.
- One part is wrong for arm32: the advice does not name `arm32musl`.

**F4. An arm32 machine can't build a headerless app with the
interpreter.** An arm32 gap, but a native build, found on the way.

```sh
roc build --opt=interpreter hello.roc       # on arm32 Linux
```

Output you get (from an arm32 `roc` built at `552b472acc` plus the
default-backend change):

```
ld.lld: error: undefined symbol: __tls_get_addr
>>> referenced by roc_interpreter_shim
The linker failed while building for target arm32musl.
```

Output that's right: a binary that prints `hi`. x86_64 gives that.
`test/int/app.roc` works on arm32, because its platform links musl, which
has the symbol.

**F5. Constants can come out differently from an arm32 machine.** An
arm32 gap that breaks no program.

```sh
roc build --opt=speed --keep-temp --target=x64musl test/fx/issue_12786_local_capture_literal.roc
```

- An x86_64 machine stores the 14-byte strings of this program inside the
  string value. An arm32 machine writes them as static data.
- Both programs print the same. The arm32-built one is 344 bytes bigger.
- Cause: a constant is evaluated on the machine that builds. A string
  value holds up to 11 bytes inline on 32-bit and up to 23 on 64-bit. The
  conversion keeps the evaluated capacity
  (`src/eval/frozen_root_transcode.zig:271-275`), so a string that was not
  inline on arm32 stays that way.

## What this enables

- Optimised arm32 programs, from every machine. Follows directly.
- `--fuzz` for arm32. Follows directly.
- `roc run --opt=speed` on an arm32 machine, because it builds a program
  and then runs it. Follows directly.
- `roc test`, `roc repl` and `roc glue` at LLVM levels on arm32. Possible
  later, not planned (D3).
- Other 32-bit targets, such as 32-bit RISC-V. Possible later, not
  planned.

## Background

### What each refusal protects

- **`compilesProceduresFor`** protects `markRegisterOverflow` from being
  asked about arm32. It has two kinds of caller:
  - Those that ask about the *target* of a build: `main.zig:8716` (the
    default level) and `:11788` (the refusal).
  - Those that ask about *this machine*, because LLVM's code then runs
    inside `roc`: `main.zig:11772` (`roc test`, `roc repl`),
    `src/glue/glue.zig:973`, `:997`, `:1241`, and `src/eval/mod.zig:37`.
- **The architecture check in `rocBuildLlvm`** (`main.zig:11825`) comes
  after it. It allows only x86_64, aarch64 and wasm32, so it needs `.arm`
  too.
- **The glibc refusal** says libc's symbols exist only on Linux. The link
  no longer takes anything from the machine: the platform supplies the
  start files and the `libc.so` stub, and the loader's path comes from a
  table (`src/cli/linker.zig:803-808`). From reading, it protects nothing
  that is left. That needs a macOS or Windows run to confirm.
- **The interpreter refusal** (`main.zig:13453-13458`) is real. `roc`
  carries the interpreter only for the machine it runs on.

### Why building on arm32 works, apart from F1

- The dev backend picks its code generator from the *target* while `roc`
  runs (`src/backend/dev/isa.zig:107`, `abiOfOrNull`). `code_abi.isa()` is
  a compile-time value inside each generator, but `roc` contains all six
  generators on every machine.
- LLVM is built into an arm32 `roc` with all its targets. With a right
  `memset`, it writes the same bytes as on x86_64 (D1).
- The objects a link needs are embedded for every target
  (`main.zig:638`, `EmbeddedTargetObjects`).

### What `markRegisterOverflow` does

- The LLVM backend passes arguments between Roc procedures in registers.
- Arguments that don't fit go in memory the caller owns, through one
  pointer. No argument uses the machine's argument stack.
- That matters most for guaranteed tail calls, where LLVM has had bugs
  with stack arguments (`MonoLlvmCodeGen.zig`, the `tailArgs` comment).
- `markRegisterOverflow` decides which arguments don't fit. Up to three
  extra pointers follow the arguments, plus the one to that memory. They
  must be in registers.
- arm32 has four integer registers, r0 to r3, so the worst case fits
  exactly:
  - Four trailing pointers use all four.
  - A pointer to an indirect result and three trailing pointers also use
    all four. A procedure with a dynamic result has no indirect one.

### What already exists for arm32 in the LLVM backend

The run shim, which starts programs for `roc run`, is already generated
with LLVM for arm32. So most of the work is done:

- The C calling convention: the classifier (`src/layout/abi/arm32.zig`)
  and the LLVM parameter types.
  - An aggregate is an array of 4-byte words, or 8-byte words when it is
    8-aligned. A group of up to four floats is a struct.
  - An indirect result is an `sret` pointer. Narrow integers are sign- or
    zero-extended.
  - Tests compare these with clang (`MonoLlvmCodeGen.zig:18361-18560`).
- The target name with hard-float (`src/target/mod.zig:999-1000`). LLVM
  takes the register-passing float convention from it.
- The CPU floor, the data layout and the program entry code.
- The 32-bit builtins. They are LLVM bitcode compiled for freestanding
  wasm32 and retargeted, as the 64-bit ones are. Their calls pass only
  pointers and plain values.

### The prototype

A throwaway change at `3d15f7daf5`, in a scratch worktree that is now
deleted. 93 lines added, 4 removed, in 5 files:

1. An arm32 arm in `markRegisterOverflow` (about 35 lines).
2. `.arm` allowed in `compilesProceduresFor` and `rocBuildLlvm`.
3. A private runtime for arm32 (`src/target/mod.zig:739`): LLVM calls
   helper routines, such as `memcpy`, and each object carries its own
   copy. 30 `__aeabi_*` names joined the list of those routines
   (`src/builtins/shim_symbols.zig:151`).
4. A Linux `write` call in arm32 assembly for headerless apps
   (`MonoLlvmCodeGen.zig:16027`).

Built on x86_64 and run under qemu as a Cortex-A9:

| Check | Result |
|---|---|
| `test/fx`, `test/echo`, `speed` | 410 of 411 match x64 |
| `test/fx` sample, `size` | 62 of 62 match x64 |
| `test/fx` sample, boxy, `speed` | 33 of 33 match x64 |
| SIMD corpus, `speed`, `size` | pass |
| `test/int`, musl and glibc | pass |
| Static library, musl | pass |
| Shared library, glibc | pass |
| 3 million tail calls | pass, 256 KiB stack |
| C++ exception through Roc | caught |
| Stack overflow | reported |
| `--fuzz` static library | builds, not run |
| `--debug` | **fails** |

- "Match" means the same standard output and exit code as `x64musl`. "x64"
  is the same `roc` building the same program at the same level.
- The one mismatch is `zero_sized_list_length_limit.roc`. It tests the
  longest list, which is shorter on 32-bit. The dev backend gives the
  same answer on arm32.
- Of the 410, 113 differ on standard error: 112 in the backtrace only, one
  in which out-of-memory message it gives.
- The prototype ran on x86_64, so F1 does not affect these results.
- `--debug` fails because `@` starts a comment in Arm assembly, and the
  debugger section says `@progbits` (`MonoLlvmCodeGen.zig:1331`).
  `%progbits` assembles for x86_64, aarch64 and arm32 (checked with the
  assembler alone, not in a build of `roc`).
- No instruction above the CPU floor was found in the four programs
  disassembled.

## Discussion

- **Acceptable upstream.** Fill in the empty arms next to x86_64 and
  aarch64. No arm32-only path through the backend.
- **No fallbacks** (AGENTS.md). An explicit `--opt=size` or `--opt=speed`
  is built with LLVM or refused. It never becomes `dev`.
  - Settled: the arm32 PR refuses them for arm32 (see "Update,
    2026-12-22").
- **Other targets' output unchanged.** Every change is in an arm32 arm,
  except the debugger section's spelling and one shared list of names.
- **Review size.** The arm32 PR is large and in its last test round.

### Alternatives considered

- **Treat `--opt=speed` as `dev` for arm32.** Rejected because it is a
  silent fallback, which AGENTS.md forbids.
  - Settled: rejected. The arm32 PR refuses `--opt=size` and
    `--opt=speed` for arm32 instead.
- **Send every arm32 argument through memory, with no register count.**
  Rejected because it makes every call slower and still needs an arm32
  arm.
- **Write C and let another compiler optimise it.** Rejected because it
  adds a second backend.

## Decisions

### D1. Fix `memset` in the arm32 `roc`?

- **Status:** Alternative 1, done in the arm32 PR (`a47bdbbab0`)
- **Context:** F1. LLVM is one user. The linker and any other C code inside
  `roc` use the same `memset`.
- **Alternatives:**
  1. **Take the fill value as C does**
     - What: declare it `c_int` and keep the low byte.
     - Cost: about 3 lines and one test. The function is shared, so other
       musl builds of `roc` change by one instruction or none.
     - Benefit: LLVM on arm32 is right again.
  2. **Don't export it on arm32**
     - Cost: a special case. The replacement is slower and would need the
       same check.
     - Benefit: no shared code changes.
  3. **Refuse LLVM builds on an arm32 machine**
     - Cost: takes away something that works after a 3-line fix, and leaves
       the linker with the faulty function.
     - Benefit: no wrong programs from LLVM.
- **Recommendation:** Alternative 1, in the arm32 PR.
- **Consequences:**
  - Checked with a small program that runs LLVM on 32-bit Arm. With
    today's `memset` it gives F1's wrong numbers. With the fix, its object
    is byte for byte the one x86_64 makes.
  - Not run then: an arm32 `roc` built with the fix. That needs a full build,
    then F1 and the 56 comparisons again. Since then: see "F1" in the update
    at the top.

### D2. Teach LLVM's lowering the arm32 convention?

- **Status:** Alternative 1. The register count is in the arm32 PR
  (`8804c40857`); the rest is on `arm32-llvm-follow-up`
- **Context:** F2. The missing part is the register count and the small
  gaps around it. The prototype shows there is no large hidden piece.
- **Alternatives:**
  1. **Do it**
     - Cost: about 100-150 lines of compiler code, 250-400 lines of tests
       and docs. LLVM output for one more architecture to keep working.
       Two more embedded runtimes of about 0.6 MB each. More CI time.
     - Benefit: `speed`, `size` and `--fuzz` work for arm32 everywhere.
  2. **Keep the refusal**
     - Cost: arm32 stays the only target without optimised builds.
     - Benefit: no work. The message is already clear.
- **Recommendation:** Alternative 1.
- **Consequences:**
  - The register count must follow the same rules as
    `assignPhysicalArgsArm32` (`call.zig:647`): pairs start at an even
    register, and floats fill earlier gaps. Share that code; don't copy
    it as the prototype did.
  - LLVM has no stack probes for 32-bit Arm. A procedure with a very big
    frame could step over the guard page. The dev backend does probe.
    Say so in design.md.

### D3. What about LLVM code that runs inside `roc` on arm32?

- **Status:** Alternative 1 in the arm32 PR (`requireLlvmProcedureHost`,
  `requireLlvmPluginHost`). The follow-up branch instead uses `dev` in
  process (`levelInProcess`)
- **Context:**
  - `roc test`, `roc repl` and `roc glue` at LLVM levels load the object
    into `roc` itself.
  - One function answers for both this and builds. Allowing arm32 there
    turns on both.
  - The loader handles some arm32 relocations
    (`vendor/relocatable_loader/elf.zig`). It has not been tried with
    objects LLVM made from Roc procedures.
- **Alternatives:**
  1. **Split the question in two**
     - What: one function for "LLVM compiles procedures for this target",
       one for "`roc` can run LLVM's code on this machine". arm32 is yes
       and no.
     - Cost: about 6 call sites change. The refusal stays on arm32
       machines, with `roc run` and `roc build` working.
     - Benefit: cross-compilation lands without waiting for the loader.
  2. **Turn on both**
     - Cost: the eval tests must pass with LLVM on arm32. That is a long,
       memory-heavy run, and the loader may need more relocations.
     - Benefit: nothing left to refuse.
- **Recommendation:** Alternative 1. The second can follow by itself.
- **Consequences:** the "does not support this 32-bit arm host" message
  stays for `roc test`, `roc repl` and `roc glue`.
  - As built in the arm32 PR: those commands refuse `--opt=size` and
    `--opt=speed` on an arm32 machine, and say to leave out `--opt`.

### D4. What is arm32's default level once LLVM works?

- **Status:** Alternative 2 (`dev` stays the default), because LLVM has
  no stack probes for 32-bit Arm Linux. Replaces the 2026-12-21 choice of
  alternative 1.
- **Context:** `roc build` without `--opt` uses `speed` wherever LLVM
  compiles procedures (`main.zig:8715`). arm32 would switch by itself.
- **Alternatives:**
  1. **`speed`, as for every other target**
     - Cost: arm32 builds take longer and give other output than before.
     - Benefit: one rule for all targets. No special case.
  2. **Keep `dev`**
     - Cost: a special case that no longer has a reason.
     - Benefit: nothing changes for people who don't pass `--opt`.
- **Recommendation:** Alternative 1.
- **Consequences:** the tests that pin `dev` change (`main.zig:24499`,
  `src/cli/test/parallel_cli_runner.zig:181`, `:12228`).

### D5. Which outside symbols may an arm32 LLVM object need?

- **Status:** Alternative 1, on `arm32-llvm-follow-up` (`1389104473`)
- **Context:**
  - A test says an LLVM object leaves only `roc_*` names for its platform
    (`parallel_cli_runner.zig:18688`, `llvm_runtime_targets`).
  - Arm unwind tables also name `__aeabi_unwind_cpp_pr0` and `pr1`. The
    platform's unwinder supplies them. Dev backend objects already need
    them (design.md, "Unwind Tables").
- **Alternatives:**
  1. **Allow those names for arm32 in the test**
     - Cost: a short exception, with its reason.
     - Benefit: exceptions cross Roc code, as the prototype showed.
  2. **Put private copies in each object**
     - Cost: Zig's copies are not a working unwinder, so exceptions would
       stop at Roc code.
     - Benefit: only `roc_*` names remain.
- **Recommendation:** Alternative 1.
- **Consequences:** none for platforms; they supply these names today.

### D6. Allow glibc targets from macOS and Windows?

- **Status:** Alternative 1 in part: the advice now names `arm32musl`
  too (`49c9451a61`, in the arm32 PR). It lists all three musl targets,
  not the one of the same architecture
- **Context:** F3. It affects all glibc targets.
- **Alternatives:**
  1. **Leave the refusal, fix the advice**
     - What: suggest the musl target of the same architecture.
     - Cost: a few lines and a test.
     - Benefit: arm32 users get advice that works.
  2. **Remove the refusal**
     - Cost: needs macOS and Windows runs for three architectures, and
       upstream's agreement.
     - Benefit: glibc builds from every machine.
- **Recommendation:** Alternative 1 here. Raise alternative 2 upstream as
  its own question.
- **Consequences:** `arm32linux` stays a Linux-only build for now.

### D7. Fix the headerless interpreter build on arm32 (F4)?

- **Status:** Done another way, in the arm32 PR (`65628dee48`): the
  interpreter shim no longer uses thread-local storage
- **Context:**
  - The interpreter's object uses thread-local variables. On arm32 each
    one is reached through a call to `__tls_get_addr`.
  - On x86_64 the linker replaces that call. LLD does not do that for
    32-bit Arm. This part is from knowledge of LLD, not tested here.
  - A headerless app links no libc, so nothing supplies the function.
- **Alternatives:**
  1. **Supply thread-local storage in arm32's default platform**
     - Cost: start-up code that sets the thread pointer, plus the
       function. About 50-100 lines.
     - Benefit: matches x86_64.
  2. **Refuse it with a clear message**
     - Cost: one more refusal.
     - Benefit: small.
- **Recommendation:** Alternative 1, in its own small PR. Few people build
  this way, so it can wait.
- **Consequences:** until then, the user sees the linker error above.

### D8. Make constants the same from every machine (F5)?

- **Status:** Alternative 1. The design.md sentence is on
  `arm32-llvm-follow-up` (`1389104473`), not in the arm32 PR
- **Context:** programs behave the same. Only bytes differ.
- **Alternatives:**
  1. **Leave it and write it down**
     - Cost: a program built on arm32 is not byte-identical to one built
       elsewhere.
     - Benefit: no change to shared code.
  2. **Store a string inline whenever its bytes fit the target**
     - Cost: drops a capacity that was asked for on purpose, on every
       machine.
     - Benefit: smaller output from arm32 machines.
- **Recommendation:** Alternative 1.
- **Consequences:** none for users.

### D9. In the arm32 PR or later?

- **Status:** Alternative 1, close to the recommendation. The owner first
  chose alternative 2 (2026-12-21), then split LLVM out (2026-12-22). The
  arm32 PR has F1, F4 and the register count. LLVM builds are on
  `arm32-llvm-follow-up`.
- **Context:** F1 is a wrong result in something the arm32 PR ships. The
  others are missing features with clear errors, or rare.
- **Alternatives:**
  1. **F1 in the arm32 PR, the rest in follow-ups**
     - Cost: arm32 ships first without optimised builds. The PR needs one
       more arm32 build and check.
     - Benefit: no known wrong results, and the rest of the PR stays as
       tested.
  2. **Everything in the arm32 PR**
     - Cost: LLVM changes and another full test round, on hardware too.
     - Benefit: no optimisation gap in the first release.
  3. **Everything later**
     - Cost: ships an arm32 `roc` known to build wrong programs.
     - Benefit: the PR is not touched.
- **Recommendation:** Alternative 1.
- **Consequences:** F1 could also go upstream by itself, before the arm32
  PR. The function is upstream's.

## What should stay refused

- **`--opt=interpreter` for another target.** `roc` has no interpreter for
  it.
- **`--fuzz` with `--opt=dev`.** Fuzzing needs LLVM's instrumentation.
- **`roc test`, `roc repl` and `roc glue` at LLVM levels on arm32**, until
  the loader is tested (D3).
  - As built in the arm32 PR: refused. On the follow-up branch they use
    `dev` at every level there.
- **glibc targets from macOS and Windows**, until someone runs them (D6).

## Risks

### R1. The register count disagrees with LLVM's

- **Likelihood:** Low
- **Impact:** High: a tail call with stack arguments, or a wrong value.
- **How we'd notice:** a test that compiles signatures around the limit
  and checks that none uses stack arguments; the programs run under qemu.
- **Mitigation:** share the rules with `assignPhysicalArgsArm32`, which
  has tests for each AAPCS32 rule.
- **If it happens:** fix the count. Never change a call to hide it.

### R2. LLVM's 32-bit Arm code has bugs the samples miss

- **Likelihood:** Medium
- **Impact:** Medium
- **How we'd notice:** the whole `test/fx` run at both levels, then on
  hardware.
- **Mitigation:** run every program, not a sample, before the PR. The
  prototype never ran on real hardware.
- **If it happens:** keep the refusal until it is fixed.

### R3. A big program doesn't fit an arm32 machine's memory

- **Likelihood:** Medium
- **Impact:** Low: cross-compile from a bigger machine.
- **How we'd notice:** nothing would catch it today. Only small programs
  were built on arm32 here.
- **Mitigation:** say in the docs that big programs are best
  cross-compiled.
- **If it happens:** as above.

## Testing

Each of these fails before the work and passes after, unless it says
otherwise. From the repository root:

```sh
zig build run-test-zig -- --test-filter "memset"
zig build run-test-zig -- --test-filter "markRegisterOverflow"
zig build run-test-cli -- --suite platforms --filter test/fx/ --cross-target=arm32musl --cross-opt=speed
zig build run-test-cli -- --suite platforms --filter test/fx/ --cross-target=arm32musl --cross-opt=size
```

- **`memset` (F1).** Add this to `src/fast_mem_test.zig`. It must run on
  arm32 in a release build. Run there by itself in `ReleaseSafe`, it fails
  today ("expected 255, found 254") and passes with the fix:

  ```zig
  test "memset uses only the low byte of a C caller's fill value" {
      const CMemset = *const fn (?[*]u8, c_int, usize) callconv(.c) ?[*]u8;
      var c_memset: CMemset = @ptrCast(&fast_mem.memset);
      _ = &c_memset;
      for (0..64) |len| {
          var buffer: [64]u8 = @splat(0);
          _ = c_memset(&buffer, -1, len);
          for (buffer, 0..) |byte, index| {
              try std.testing.expectEqual(@as(u8, if (index < len) 0xFF else 0), byte);
          }
      }
  }
  ```

- **Register count.** New cases beside `call.zig:1808`, "leaves trailing
  pointers their registers": 64-bit pairs, a float that fills a gap, a
  16-byte value, four trailing pointers. Today they reach `unreachable`.
- **Private runtime.** Add `arm32musl` and `arm32linux` rows to
  `llvm_runtime_targets`. The prototype already prints that test's
  expected results on arm32, at `speed` and `size`.
- **The refusal.** `main.zig:24514` flips: LLVM builds are accepted for
  every target.
  - The arm32 PR keeps the refusal (`requireLlvmBuildTarget`). Its test
    "an explicit LLVM roc build is refused for arm32 targets and accepted
    for the rest" changes in the follow-up.
- **`--debug`.** Build a headerless app for `arm32musl` with
  `--opt=speed --debug`. The prototype fails this one.
- **Tail calls.** Two procedures that tail-call each other 3 million times
  with seven mixed arguments, on a small stack.
- **Exceptions.** Build the C++ cases of `ci/arm32_linked_tests.zig` with
  LLVM too.
- **Libraries.** Add arm32 to the `archive` and `dylib` test platforms, so
  that both kinds are tested at `dev` and `speed`.
- **Building on arm32.** A new nightly check: an arm32 `roc` under qemu
  builds `test/int` for `x64musl` and `arm64musl` at `dev` and `speed`,
  and the results run. It also builds F1's program, which is wrong today.
  An arm32 `roc` is slow to build, so it is not for every pull request.

CI in the arm32 PR passes `--opt=dev` in the arm32 lane
(`ci_cross_compile.yml:80`, `:93`, `:100` at `7b22a23dff`). It gains a
`speed` run on the follow-up branch (`9734eb7281`).

## Recommendation

What to do, in order:

1. **F1, wrong programs from an arm32 machine** (D1). About 3 lines and a
   test, in the arm32 PR. Then build an arm32 `roc` and repeat the
   comparisons.
2. **A check for building on arm32.** Small. It would have caught F1.
3. **F2, optimised and fuzz builds** (D2-D5). The gap most people will
   meet. The compiler change is small; most of the work is tests and
   hardware runs.
4. **F3, the advice for glibc** (D6). A few lines.
5. **F4, the headerless interpreter build** (D7). Small and rare.
6. **F5, constants** (D8). One sentence in design.md.

Items 2 to 6 are follow-ups (D9).

Where they stand at `7b22a23dff` (the arm32 PR) and `ff7a8b9f81` (the
follow-up branch):

1. Done, in the arm32 PR.
2. Not done in CI. Only the `memset` unit test runs under qemu.
3. Register count in the arm32 PR. The rest on `arm32-llvm-follow-up`,
   not yet built or tested.
4. In part: the advice names `arm32musl` (`49c9451a61`).
5. Done another way, in the arm32 PR.
6. On `arm32-llvm-follow-up`.

Commits for item 3:

1. Count arm32's argument registers in `markRegisterOverflow`, sharing the
   rules with `assignPhysicalArgsArm32`.
2. Build the LLVM private runtime for arm32, and add the `__aeabi_*`
   names.
3. Write to standard output from headerless arm32 apps, and spell the
   debugger section so that every assembler accepts it.
4. Split `compilesProceduresFor` in two, and accept arm32 as a build
   target. Update the messages, design.md ("arm32 Default Backend") and
   the CLI help.
5. Run the arm32 CI lane at `speed` too, and add the library, tail-call
   and exception tests.
