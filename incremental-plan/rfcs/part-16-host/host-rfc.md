# Parts 16, 17 and 19: arm32 as a host

- **Now (2026-12-26):**
  - Implemented. It is in upstream PR 14096, which is open for review.
  - The PR's branch is `arm32-ARMv7-A`, the same as fork PR 79. At its
    head `7b22a23dff` it is 159 commits on upstream `db3240967f`.
  - The PR is dev backend only. On arm32, `roc build` uses `dev` by
    default, and `--opt=size`, `--opt=speed` and `--fuzz` are refused.
    LLVM compiles no Roc code for arm32.
  - One LLVM use for arm32 stays in this PR: the LLVM backend still
    generates the run shim (D8) for interpreter builds and runs. The shim
    compiles no Roc procedures (`compilesProceduresFor` in
    `src/backend/llvm/MonoLlvmCodeGen.zig`). Dev runs use the machine-code
    shim instead.
  - Fork PRs 28, 29 and 31 (parts 16, 17 and 19), and their restacks 49, 50,
    52, 70, 71 and 73, are superseded by PR 79. The branches, worktrees and
    hashes below are from the first stack.
- **Changed since (2026-12-26):**
  - An arm32 `roc` checks the CPU before libc starts, and says so if it is
    below the floor (`src/target/arm32_floor_check.zig`).
  - The interpreter shim now binds its own compiler-rt helpers on arm32, as
    the machine-code shim does (`src/interpreter_shim/main.zig`).
- **Status:** Accepted
- **Scope:** Branch
- **Plan row:** 16 the run shim, 17 the host runtime, 19 the switch (renumbered 2026-12-06; this RFC was written as part 16)
- **Branches:** `arm32/run-shim` (16), `arm32/host-runtime` (17), `arm32/switch` (19)
- **Fork PRs:** 28 (16), 29 (17), 31 (19)
- **Parent:** none
- **Base:** `arm32/targets` (`50c3114b0d`, fork PR 27)
- **Head:** `7630e36eb7` for part 16, `12ae3ae10c` for part 17, `76fa8b345d` for part 19

## Abstract

An arm32 compiler, one that itself runs on ARMv7 Linux, can build arm32
programs with `roc build` since part 15, but it runs none of the code it
generates: it evaluates compile-time values, the REPL and `roc test`
with the interpreter. Run under qemu, it shows two breakages: deep
recursion during evaluation kills the compiler with SIGSEGV, and `roc
app.roc` panics before the program starts, because the run shim's LLVM
generator has no arm32 data layout or C ABI; a crash inside a builtin
also stops it. This part gives arm32 hosts the run shim's C ABI (D8),
the evaluation stack, setjmp/longjmp, an AAPCS32
trampoline for the interpreter's hosted calls, the splice stub and the
32-bit wasm limit, and then turns on the in-process dev backend. The
main decision (D1) is order: the in-process code generators would
compile SIMD procedures, which arm32 compiles to traps until part 18, so
the recommendation is to land part 18 before the in-process switch.
Nothing should change on x86_64 or aarch64 hosts; the oracle and the
existing host tests will show that.

## Problem

`isa.host` is null on arm32 (`src/backend/dev/isa.zig`), so
`host_lir_codegen_available` is false and every in-process evaluation
uses the interpreter. That is slower, and it leaves the dev backend's
own code paths untested on the machine they target.

These pieces are missing on arm32:

- **The run shim.** `roc app.roc` and `roc --opt=interpreter` (and `roc
  build --opt=interpreter`) generate a small platform shim with
  `MonoLlvmCodeGen.generateInterpreterShimModule`. That generator already
  handles 32-bit words and has an arm triple, but `getLlvmDataLayout`
  has no arm case, so on an arm32 host it panics on an invariant before
  the program starts; past that, its C-ABI lowering has no arm32 case
  either (D8). `roc build --opt=dev` does not use it and works.
- **The evaluation stack.** `eval_stack.supported` is false on arm32
  (`src/base/eval_stack.zig`), so evaluation runs on the calling
  thread's stack with no guard region. Deep recursion overruns it and
  the compiler dies of SIGSEGV instead of reporting a stack overflow.
- **Crash recovery.** `sljmp.supported` is false on arm32 Linux
  (`src/sljmp/mod.zig`), so `CrashBoundary.set` returns 0. The
  interpreter reports `crash`, integer overflow and division by zero
  itself, but it calls Zig builtins and hosted functions inside crash
  boundaries, and a crash raised inside one (a Dec division by zero,
  for example) reaches `roc_crashed` with no jump buffer: on arm32 the
  compiler stops on the invariant "roc_crashed fired without an active
  jump buffer". Native code run in-process, after the switch (D1),
  needs it too.
- **Hosted calls from the interpreter.** The interpreter calls a
  platform's hosted functions through a register-image trampoline that
  exists for x86_64 and aarch64 only (`src/eval/host_trampoline.zig`).
  On arm32 it calls them through the uniform `(args, ret)` ABI, which
  only the echo platform implements, so `roc --opt=interpreter` with a
  real platform cannot work on a Pi even once the run shim builds.

### Breakages you can run

`roc` built for arm32 at `6e4bc02a51` (part 15 before its snapshot fix, the same code), run under
`qemu-arm-static -cpu cortex-a9`, next to the x86_64 build of the same
commit. Building it:

    zig build roc -j3 -Dtarget=arm-linux-musleabihf -Dcpu=generic+v7a+vfp3+neon

This took 4 minutes and peaked at about 15 GB of RAM: Zig compiles the
whole compiler through LLVM as one unit for arm, where an x86_64 debug
build uses Zig's own code generator (7.7 GB). Without `-j3` and a memory
cap it ran a 31 GB machine out of memory.

The programs are small fx apps; `boom`, `depth`, `x` are top-level
values, so `roc check` evaluates them at compile time.

1. `boom = |n| if n > 1 crash "compile-time crash" else n`,
   `answer = boom(5)`, with `roc check --no-cache`:
   - x86_64: "This definition crashed during compile-time evaluation",
     message "compile-time crash".
   - arm32: the same report, exit 1, 12 s.
2. `depth = |n| if n == 0 0 else 1 + depth(n - 1)`,
   `answer = depth(10_000_000)`, with `roc check --no-cache`:
   - x86_64: the same compile-time crash report as 1, message "This Roc
     program overflowed its stack memory".
   - arm32: "Segmentation fault (SIGSEGV) in the Roc compiler", work in
     progress `interpret proc 5`, exit 139, after 100 s.
3. `x = |n| n + 250.U8`, `answer = x(10.U8)`, and
   `x = |n| 10.I64 // n`, `answer = x(0.I64)`:
   - both hosts: "Integer addition overflowed" and "I64 division by
     zero", reported as compile-time crashes.
4. `printf 'crash "boom"\n1 + 1\n' | roc repl`:
   - both hosts: the crash with message "boom", then `2.0`.
5. `roc test/fx/hello_world.roc` (the default, `--opt=dev`):
   - x86_64: "Hello, world!".
   - arm32: "LLVM codegen invariant violated: unsupported target for
     data layout: arm-linux", from `getLlvmDataLayout` called by
     `generatePlatformHostShimFromLirData` in `rocRunSharedMemoryShim`;
     abort, exit 134.
6. `roc --opt=interpreter test/fx/hello_world.roc`, and `roc build
   --opt=interpreter`:
   - x86_64: "Hello, world!".
   - arm32: the same panic as 5.
7. `roc build --opt=dev test/fx/hello_world.roc`, then the executable:
   - arm32: builds in 52 s, prints "Hello, world!".
8. `x = |n| 1.0.Dec / n`, `answer = x(0.0.Dec)`, with `roc check
   --no-cache` (the division runs in a Zig builtin):
   - x86_64: a compile-time crash, message "Decimal division by 0!".
   - arm32: "LIR/interpreter invariant violated: roc_crashed fired
     without an active jump buffer", abort, exit 134. In a release build
     that invariant is `unreachable`.

## What this enables

- Compile-time evaluation, the REPL and `roc test` on a Raspberry Pi run
  native code (follows directly, once D1's order is met).
- The eval corpus runs on arm32: the eval runner, built for arm32musl,
  runs under qemu in CI and on a Pi (follows directly, D5).
- `roc app.roc` and `roc --opt=interpreter` on a Pi (follows directly,
  D8 and D7).
- Deep recursion during evaluation reported as a stack overflow instead
  of killing the compiler (follows directly, D3).
- A crash inside a builtin during evaluation reported as a crash instead
  of stopping the compiler (follows directly, D2).
- Hot reload on arm32 hosts, which needs in-process code (possible
  later, not planned).

## Background

- **Host versus target.** A *target* is what the compiler builds for;
  the *host* is the machine the compiler runs on. Parts 4 to 15 made
  arm32 a target. This part makes it a host.
- **In-process code generators.** Compile-time evaluation, `roc repl`,
  `roc test` and glue compile LIR with `HostLirCodeGen` and run it from
  `ExecutableMemory`. `HostSplice` binds the compiler's own functions
  into that code through stubs.
- **Vector procedures.** Part 14 refuses an arm32 program that reaches
  a procedure holding a SIMD vector, and compiles such procedures to
  `udf` traps. The refusal runs in the object compiler (composition and
  the whole-program compile). The in-process code generators do not
  find vector procedures, which is why `isa.host` stays null.
- **The reference** (`e0fa273ebf`): `HostSplice` stub (`ldr pc, [pc,
  #-4]`), `sljmp/linux.zig` for arm (43 lines), the wasm eval backend off
  on 32-bit hosts, libcall tests, and `host_lir_codegen_available` true
  on arm. It predates `eval_stack.zig` (upstream, 2026-11-05), so the
  arm32 stack switch is new work.
- **Already landed:** the instruction cache flush in `ExecutableMemory`
  (parts 1 to 3, upstream).

## Discussion

1. Acceptable upstream: each commit builds and passes on its own, no
   reference leftovers, nothing that changes 64-bit hosts.
2. AGENTS.md: no fallbacks. An arm32 host may not pick the interpreter
   for a program because it reaches SIMD; the choice of evaluator must
   be a fixed property of the host, not of the program.
3. Review size: about 850 to 1250 lines with tests, across three PRs.
4. Plan order: this RFC asks for SIMD to land before the switch. With
   the renumbering of 2026-12-06 the order is 16 the run shim, 17 the
   host runtime, 18 SIMD, 19 the switch, 20 docs.

### Alternatives considered

- **Choose the interpreter per program when it reaches SIMD.** Rejected
  because it is a fallback (constraint 2).
- **Leave arm32 hosts on the interpreter for good.** Rejected because
  the plan's goal includes native evaluation on a Pi, and the eval corpus
  could not run the dev backend on arm32.

## Decisions

### D1. Order: the in-process switch and SIMD

- **Status:** Accepted (alternative 1, 2026-12-06)
- **Context:**
  - Today an arm32 host evaluates with the interpreter. Turning on
    `isa.host` switches compile-time evaluation, the REPL and `roc test`
    to native code instead.
  - Native evaluation compiles every procedure of the program first
    (`compileAllProcSpecs` in `src/eval/inspected.zig` and
    `inspected_run.zig`), not only the ones that will run.
  - Until part 18, arm32 has no SIMD. A procedure that uses a SIMD
    vector, such as Str's UTF-16 and UTF-32 decoders, compiles to a trap
    instruction (`udf`).
  - If such a procedure runs, the trap kills the whole compiler with
    SIGILL. The same program works today with the interpreter.
- **Alternatives:**
  1. **Land part 18 (SIMD) first, then switch.**
     - What: the runtime pieces (D2 to D8) land now. The switch lands
       after part 18, when no procedure compiles to a trap.
     - Cost: arm32 hosts stay on the interpreter a while longer. The
       switch becomes its own part, 19, after SIMD.
     - Benefit: nothing ever traps, and no refusal code is written that
       part 18 would delete.
  2. **Switch now, and refuse SIMD programs.**
     - What: native evaluation finds procedures that use SIMD and stops
       with `UnsupportedSimd` when a program reaches one.
     - Cost: programs that evaluate fine today with the interpreter
       start failing on arm32 hosts. Part 18 deletes the refusal again.
     - Benefit: native evaluation sooner, for programs without SIMD.
  3. **Switch now, for the eval runner only.**
     - What: the test runner uses native code; the compiler itself keeps
       the interpreter.
     - Cost: a second meaning of "host", just for tests. Upstream would
       likely not accept it.
     - Benefit: CI tests native evaluation on arm32 earlier.
- **Recommendation:** Alternative 1.
- **Consequences:** the work is split into parts: the runtime pieces
  now (16 and 17), the switch as part 19, after part 18. Until then arm32
  hosts keep the interpreter, as today.

### D2. Crash recovery on arm32 Linux

- **Status:** Accepted (alternative 1, 2026-12-06)
- **Context:**
  - `sljmp` (setjmp and longjmp) lets the compiler jump back out of a
    Roc crash and report it. It exists on Linux for x86_64 and aarch64
    only.
  - The interpreter needs it already: when a builtin or a hosted
    function it calls crashes, the compiler stops instead of reporting
    the crash (breakage 8).
  - Native code needs it too, once the switch (D1) lands.
- **Alternatives:**
  1. **Port the reference's arm version of `sljmp/linux.zig`.**
     - What: setjmp saves the registers a function must preserve on
       arm32 (r4 to r11, sp, lr, and d8 to d15); longjmp restores them.
       Both are naked functions, like the x86_64 and aarch64 ones.
     - Cost: about 45 lines, plus a test that jumps out of a nested
       call.
     - Benefit: the same design as every other Linux architecture.
  2. **Use the C library's `setjmp`.**
     - Cost: breaks the pattern upstream uses everywhere: its own naked
       functions with a known buffer layout (`src/sljmp/linux.zig`).
     - Benefit: no assembly to write.
- **Recommendation:** Alternative 1.
- **Consequences:** `crash_boundary`'s tests run on arm32; breakage 8
  reports the crash as x86_64 does.

### D3. The evaluation stack on arm32

- **Status:** Accepted (alternative 1, 2026-12-06)
- **Context:**
  - Evaluation runs on its own stack with a guard region at the end, so
    deep recursion is caught and reported as a stack overflow.
  - `eval_stack.zig` sets that up for x86_64 and aarch64 only. On arm32,
    evaluation uses the normal thread stack, and deep recursion crashes
    the compiler (breakage 2).
- **Alternatives:**
  1. **Add an arm32 stack switch.**
     - What: a naked function saves the current stack pointer, moves to
       the top of the guarded stack (8-byte aligned, as arm32 calls
       require), calls the evaluation, and moves back.
     - Cost: about 40 lines.
     - Benefit: the existing guard tests run on arm32, and deep
       recursion is reported instead of crashing.
  2. **Leave arm32 without it.**
     - Cost: deep recursion keeps crashing the compiler.
     - Benefit: no work.
- **Recommendation:** Alternative 1.
- **Consequences:** `switches_stack_pointer` becomes an exhaustive
  switch on the host ISA, as the other gates should be.

### D4. The wasm eval backend on 32-bit hosts

- **Status:** Accepted (alternative 1, 2026-12-06)
- **Context:**
  - The eval and REPL test runners can also run code with a wasm
    interpreter, bytebox.
  - bytebox reserves a wasm module's whole memory up front. For Roc's
    modules that is 4 GiB, more than a 32-bit process can address.
- **Alternatives:**
  1. **Report the wasm backend unavailable on 32-bit hosts.**
     - What: `backendAvailable` says no on 32-bit hosts, as the
       reference does.
     - Cost: one line and a test.
     - Benefit: on a 32-bit host, the eval and REPL test runners skip
       the wasm backend instead of failing to instantiate its modules.
  2. **Give Roc's wasm modules a memory limit.**
     - Cost: changes the wasm output on every host; it needs its own
       proposal.
     - Benefit: the wasm backend would work on 32-bit hosts.
- **Recommendation:** Alternative 1.
- **Consequences:** the eval and REPL test runners skip the wasm backend
  on 32-bit hosts.
- **Changed since (2026-12-21):** still so: `src/eval/mod.zig` turns the
  wasm backend off on 32-bit hosts. A bytebox change that would allow it is
  being tried locally and is not in the PR.

### D5. How the eval corpus runs on arm32

- **Status:** Accepted (alternative 1, 2026-12-06)
- **Context:**
  - The plan says the eval corpus, the test programs for evaluation,
    runs on arm32 in CI from this part.
  - The question is how: run the whole evaluator on arm32, or only the
    code it generates.
- **Alternatives:**
  1. **Run the whole eval runner on arm32, under qemu.**
     - What: build the eval runner for arm32musl and run it with
       `qemu-arm-static -cpu cortex-a9` in the optional CI lane: with the
       interpreter now, and with the dev backend after the switch.
     - Cost: an arm32 build of the runner; the 32-bit process must fit
       each case in memory; about 30 to 60 minutes of qemu time in CI.
       A Debug runner for arm32 does not link (LLD: "InputSection too
       large for range extension thunk", HANDOFF "Open decisions"), so
       the lane builds it ReleaseSafe, as fold step 7 did.
     - Benefit: tests the in-process path this part adds, on arm32.
  2. **Compile on x86_64, run only the result on arm32.**
     - What: as the linked tests do today.
     - Cost: never tests evaluation on an arm32 host, which is what
       this part adds.
     - Benefit: cheaper and already set up.
- **Recommendation:** Alternative 1, with a shard filter if CI time is
  too long.
- **Consequences:** the first run will find bugs; each is fixed in this
  part or recorded for the testing plan.

### D6. The splice stub and the image loader

- **Status:** Accepted (alternative 1, 2026-12-06)
- **Context:**
  - Native code run in-process calls some of the compiler's own
    functions through small jump stubs (`HostSplice.writeStub`). The
    stubs exist for x86_64 and aarch64 only.
  - `UnitImageLoader`, which loads precompiled units, is for 64-bit
    hosts. arm32 builds no unit images (part 14).
- **Alternatives:**
  1. **Add the arm32 stub, and keep the unit-image loader off.**
     - What: the stub is two words, `ldr pc, [pc, #-4]` followed by the
       target address. The unit-image loader stays off because arm32
       builds no unit images. The native libcall test
       (`src/builtins/native_runtime_libcalls.zig`, skipped on arm32
       today) gains its arm32 case, as in the reference.
     - Cost: about 40 lines.
     - Benefit: the stub, splice and libcall tests run on arm32.
  2. **Build unit images for arm32.**
     - Cost: a new variant of the image format.
     - Benefit: faster dev links on a Pi; out of scope here.
- **Recommendation:** Alternative 1.
- **Consequences:** an arm32 host links its dev builds without unit
  images, as part 15 does.
- **Later:** unit images for arm32 (alternative 2) would make dev links
  faster on a Pi. Noted as a possible item after part 20, not planned.
- **Moved to part 19 (owner, 2026-12-06):** `isa.host` stays null on
  arm32 until the switch (D1), so in part 17 nothing would call the stub
  and its test would be skipped on arm32. The libcall test named above
  is Windows-only and does not apply. The stub lands in part 19 with its
  first caller.
- **Changed since (2026-12-21):** the stub landed with part 19
  (`src/backend/dev/HostSplice.zig`). arm32 still has no unit images.

### D7. Hosted calls from the interpreter on arm32

- **Status:** Accepted (alternative 1, 2026-12-06)
- **Context:**
  - When the interpreter calls a platform's hosted function, such as
    `Stdout.line!`, it must pass the arguments the way C expects.
  - It does that with a trampoline (`host_trampoline.zig`): it fills in
    the registers and stack the C convention uses, then calls. The
    trampoline exists for x86_64 and aarch64 only.
  - Without one, `roc --opt=interpreter` with a real platform cannot
    work on a Pi.
- **Alternatives:**
  1. **Write an arm32 trampoline.**
     - What: it places each argument where the arm32 C convention
       expects it. Integers go in r0 to r3, with 8-byte values in an
       even pair. Floats go in s0 to s15 or d0 to d7, filling gaps. A
       value can start in r3 and continue on the stack. Large results
       come back through a pointer in r0. The rules are the ones part 7
       already wrote for the dev backend.
     - Cost: about 150 to 250 lines, plus tests that call C functions
       of each shape, like `test/fx/abi_call_shapes.roc` but in-process.
     - Benefit: the interpreter runs real platforms on a Pi.
  2. **Record it as a known gap.**
     - Cost: `--opt=interpreter` stays broken on arm32 hosts.
     - Benefit: part 17 is smaller.
- **Recommendation:** Alternative 1, in the runtime PR.
- **Consequences:** `.split` in the trampoline gets a real arm instead
  of `unreachable`; the interpreter runs real platforms on a Pi, once D8
  lets its shim build.

### D8. The run shim on arm32 hosts

- **Status:** Accepted (alternative 1, 2026-12-06)
- **Context:**
  - `roc app.roc`, `roc --opt=interpreter` and `roc build
    --opt=interpreter` link the platform's host to a small generated
    piece of glue, the run shim. The shim connects the host's C calls to
    the Roc code.
  - The shim is generated by the LLVM backend
    (`generateInterpreterShimModule`), even for dev and interpreter
    runs. `roc build --opt=dev` does not use it.
  - On arm32 it panics at once: LLVM has no data layout (the target's
    sizes and alignments) for arm (breakages 5 and 6).
  - `roc build --opt=speed` refuses 32-bit targets on purpose. The shim
    is a much smaller module.
- **Spike:**
  - With only the arm32 data layout added, all three commands get one
    step further, then stop at the next panic: "hosted C-ABI calls are
    not supported for arch arm".
  - The rules for passing arguments on arm32 already exist: part 7
    wrote them for the dev backend (`placementArm32` and
    `assignPhysicalArgsArm32` in `src/layout/abi/call.zig`).
  - The LLVM shim was never connected to them. Three things are
    missing:
    - `abiTarget`, which picks the calling convention, has no arm32
      case.
    - `markRegisterOverflow`, which decides which arguments go on the
      stack, marks arm32 `unreachable`.
    - The shim cannot yet pass a value that starts in register r3 and
      continues on the stack, which only arm32 does.
- **Alternatives:**
  1. **Teach the LLVM shim arm32.**
     - What: add the data layout, make `abiTarget` return `.arm32`, add
       the arm32 count of which arguments fit in registers (r0 to r3,
       and s0 to s15), and handle values split between r3 and the
       stack. It reuses part 7's rules.
     - Cost: about 150 to 300 lines. Tests: the shim's ABI tests gain
       arm32 cases, and `hello_world.roc` and `abi_call_shapes.roc` run
       under the arm32 `roc`.
     - Benefit: one run path on every host; `roc app.roc` and the
       interpreter both work on a Pi.
  2. **On 32-bit hosts, build and run instead.**
     - What: `roc app.roc` builds an executable the way `roc build`
       does, then runs it (`rocRunBuildAndExec`, which 64-bit hosts
       already use for `--opt=speed`). Breakage 7 shows the build works.
     - Cost: no fast reruns and no `--watch` on 32-bit hosts;
       `--opt=interpreter` stays broken, so D7 would have nothing to
       serve.
     - Benefit: small, and uses only code that already works.
  3. **Refuse `roc app.roc` on 32-bit hosts with a message.**
     - Cost: the most common command stays broken on a Pi.
     - Benefit: honest, and almost no work.
- **Recommendation:** Alternative 1, as its own PR before the runtime
  PR, since it is the largest piece and the only one in the LLVM
  backend.
- **Consequences:**
  - The run shim generates on an arm32 host, with arm32's C ABI.
  - Nothing runs it end to end yet. The interpreter's hosted calls need
    D7's trampoline (part 17). A dev run compiles the program in-process
    for the host, which needs the switch (part 19).
  - So part 16 is tested with unit tests: each arm32 parameter type the
    shim emits must be the type clang emits for the same C parameter.
- **Found while implementing (2026-12-06):**
  - The shim passed an arm32 struct as a struct of 32-bit words. Clang
    passes it as `[N x i32]`, or as `[N x i64]` when the struct needs
    8-byte alignment, which starts it at an even register. The shared
    C-ABI code (`src/layout/abi/call.zig`) gains a carrier for this
    (`words`, 4 or 8 bytes wide). The dev backend does not read
    carriers, so it does not change.
  - A dev run's link also needs compiler-rt's division helper
    (`__udivsi3`) for the arm32 Boxy runtime. That fix moves to part 19,
    where the dev run first works.
  - The probe that turned the switch on found part 19 work: a `u64` and
    `usize` mix in `src/cli/run_image_link.zig`, and compile-time
    evaluation paths that do not handle a `CodeTooLarge` error.
- **Changed since (2026-12-21):** the "nothing runs it end to end yet" note
  is out of date. The interpreter's hosted calls (part 17) and dev runs
  (part 19) work on arm32.

### D9. Loading cached modules on an arm32 host

- **Status:** Accepted (alternative 1, 2026-12-07; found by part 19's probe build)
- **Context:**
  - Compile-time evaluation loads each cached module into the
    compiler's own process before it runs the module's code.
  - A host with unit images loads the module's image. Every other host
    combines the module's pieces into a relocatable object and loads it
    with the vendored loader (`vendor/relocatable_loader`,
    `boxy_object_code == .pieces`). Linux aarch64 hosts take this path
    today.
  - arm32 has no unit images (D6), so it takes the pieces path.
  - The loader reads only ELF64 objects for x86_64 and aarch64. With the
    switch on, `roc test` on a small module stops at once: "a cached
    Boxy module object would not load: UnsupportedObject".
  - The reference does not have this: its upstream predates the path.
  - What arm32 objects hold (part 5's ELF32 writer): `.rel` sections
    (the addend is in the instruction, not in the relocation), and five
    relocation kinds: `R_ARM_ABS32`, `R_ARM_CALL`, `R_ARM_JUMP24`,
    `R_ARM_MOVW_PREL_NC` and `R_ARM_MOVT_PREL`. No `.ARM.exidx` unwind
    tables.
- **Alternatives:**
  1. **Teach the loader 32-bit Arm ELF objects.**
     - What: ELF32 headers, sections and symbols; `.rel` sections with
       the addend read from the instruction; the five relocations; and a
       jump stub for a `bl` or `b` that cannot reach its target (32 MiB),
       the same `ldr pc, [pc, #-4]` stub as D6's. Unit tests for each
       relocation and for a call through a stub, run under qemu.
     - Cost: about 300 to 450 lines in vendored code, which upstream
       keeps working. Part 19 grows from about 200 to about 600 lines.
     - Benefit: arm32 uses the path upstream designed for every host
       without unit images; no arm32 special case.
  2. **Build unit images for arm32** (D6's alternative 2).
     - What: arm32 takes the image path, like Linux x86_64.
     - Cost: a new variant of the image format, its arm32 patch-site
       kinds, and the fast dev link for ELF32. Much larger than
       alternative 1.
     - Benefit: faster dev builds for arm32 targets (see "Later").
  3. **Keep `isa.host` null; part 19 lands only the stub and the build
     fixes.**
     - Cost: arm32 hosts stay on the interpreter; the switch does not
       happen.
     - Benefit: a small PR now.
- **Recommendation:** Alternative 1.
- **Consequences:**
  - A new part 19 commit before the switch: the loader learns 32-bit Arm
    ELF objects, with its tests.
  - The loader's other users, which load objects the LLVM backend
    compiled (`inspected.zig`, `inspected_run.zig`), are not reached on
    arm32: `MonoLlvmCodeGen.compilesProceduresFor` allows only wasm32
    and 64-bit targets. `roc build` checks its target with it; `roc test`,
    `roc repl` and glue plugin builds (`roc glue`, `roc install`) check
    their host with it and refuse with a user error.
  - Open, to settle while implementing: what the loader's unwind
    registration does for an arm32 object, which has no unwind tables.
  - The same probe found that the pieces path treats a failed
    composition as a compiler bug. On arm32, composition returns
    `CodeTooLarge` for a program that is too big; that is reported, in
    the switch commit.
- **Later:** alternative 2 would make dev builds for arm32 targets
  faster (README, "After 20: possible later items"). Alternative 1 does
  not block it.
- **Changed since (2026-12-22):**
  - Arm32 objects now have unwind tables. The loader also applies
    `R_ARM_REL32`, `R_ARM_PREL31` and `R_ARM_NONE`
    (`vendor/relocatable_loader/elf.zig`).
  - The open question on unwind registration: the loader registers only
    Windows `.pdata`, so it does nothing for an arm32 object.
  - On an arm32 host, `roc test` and `roc repl` refuse `--opt=size` and
    `--opt=speed` (`requireLlvmProcedureHost` in `src/cli/main.zig`), and
    `roc glue` does too (`requireLlvmPluginHost` in `src/glue/glue.zig`).
    With no `--opt` they use `dev` (design.md "arm32 Default
    Backend").
  - Code over 32 MiB no longer gives `CodeTooLarge`: far calls go through
    veneers. Only a jump inside one procedure of about 32 MiB does.

### D10. Dev runs on an arm32 host

- **Status:** Accepted (alternative 1, 2026-12-07; found by part 19's probe build)
- **Context:**
  - `roc app.roc` with the dev backend does not link a program. The
    compiler writes the generated code, its relocations and its static
    data into shared memory (the run image, `RunImage.zig`). A child
    process, the machine-code shim (`src/machine_code_shim/main.zig`),
    maps it, fills in the relocations, and runs it.
  - Neither side knows arm32:
    - The run image has record kinds for x86_64 and aarch64 only. For an
      arm32 call or movw/movt relocation it returns
      `UnsupportedDevRunRelocation`.
    - The shim has no arm32 jump stub to host functions, and its
      `hostArch` does not list arm.
  - With the switch on, hello world and `abi_call_shapes.roc` under qemu
    both stop there. The error also reaches the user as an "unreported
    error": the compiler stops without saying why.
  - The reference does not have this either (its run image returns the
    same error: "no supported shim host is arm32").
  - Already there: the shim fills in relocations through the backend's
    shared relocation code (`Relocation.applyRelocations`), which writes
    arm32 call and movw/movt fields since part 6. It also flushes the
    instruction cache (`instruction_cache.flush`), which covers arm32.
- **Alternatives:**
  1. **Teach the run image and the shim arm32.**
     - What: run-image record kinds for the arm32 call and the movw and
       movt halves of a data address, and a format version bump. The
       shim maps them to the shared relocation kinds, lists arm in
       `hostArch`, and writes an arm32 jump stub to host functions
       (`ldr pc, [pc, #-4]` and the address, 8 bytes, within the
       reserved 20). Tests for the record kinds, and hello world and
       `abi_call_shapes.roc` under qemu compared with x86_64.
     - Cost: about 150 to 300 lines. Part 19 grows to about 900 lines in
       all.
     - Benefit: `roc app.roc`, the most common command, works on a Pi
       (D8 named its breakage as a cost). The Pi testing plan can run
       real programs.
  2. **Its own part after part 19.**
     - What: part 19 keeps to in-process evaluation (compile-time
       constants, the REPL, `roc test`). A dev run on an arm32 host stops
       with a message that says it is not supported yet.
     - Cost: one more part and pull request; parts from 20 on are
       renumbered.
     - Benefit: a smaller part 19.
  3. **Run arm32 dev programs through a normal link** (build with LLD as
     part 15 does, then run the program).
     - Cost: a second path for one architecture; upstream would not
       accept it.
     - Benefit: reuses part 15's link.
- **Recommendation:** Alternative 1.
- **Consequences:**
  - A new part 19 commit before the switch: the run image and the shim
    learn arm32, with their tests.
  - The unreported error is fixed whatever the choice: a dev run that
    cannot proceed says why.
  - Before that commit, dev runs on an arm32 host are not reached: the
    switch comes after it.
- **Changed since (2026-12-21):** landed with part 19
  (`src/backend/dev/RunImage.zig`, `src/machine_code_shim/main.zig`).

## Found while implementing part 17 (2026-12-06)

- **The tests run under qemu without a new build step.** Zig's build
  runner runs foreign test binaries through qemu with `-fqemu`:
  `zig build run-test-zig-module-<name> -Dtarget=arm-linux-musleabihf
  -Dcpu=generic+v7a+vfp3+neon -fqemu`.
- **Stack overflows were reported as segfaults on arm32.**
  - The crash handler tells an overflow from another bad access by the
    stack pointer at the fault. On Linux it read that pointer from the
    signal context only for x86_64 and aarch64.
  - On arm it fell back to the reported stack bounds, which are wrong
    for a static-musl main thread.
  - It now reads `arm_sp` from the arm signal context. This failed
    already at part 16, and a Pi would fail the same way.
- **D3's gate is a switch on the CPU architecture.** `src/base` cannot
  import the backend's `Isa`, so "an exhaustive switch on the host ISA"
  became a switch listing x86_64, aarch64 and arm.
- **D4 keeps the freestanding build's wasm backend.**
  - The reference turned wasm off whenever `usize` is 4 bytes.
  - That would also turn it off for the freestanding (playground)
    compiler, which does not use bytebox.
  - The eval runner hard-coded wasm as available; it now asks
    `backendAvailable`, as it does for dev and LLVM.
- **D6 moved to part 19** (see D6).
- **The interpreter's compile-time path does not use the crash
  boundary.**
  - So on arm32, deep recursion at compile time prints the stack
    overflow message and exits 134, instead of a compile error as on
    x86_64. Before part 17 it crashed the compiler.
  - A Dec division by zero gives x86_64's message at a different source
    location.
  - Both change when part 19 moves arm32 to the native path.
- **A 32-bit test bug:** the `SmallStringInterner` round-trip test
  recorded each struct's offset after padding to the runtime struct's
  alignment (4 on 32-bit), but the writer pads to the serialized
  struct's (8). It now pads to the serialized struct's alignment.
- **CI memory:** the ReleaseSafe arm32 eval runner build needs about
  16 GB, as much as a GitHub `ubuntu-24.04` runner has.

## Risks

### R1. The 32-bit compiler runs out of address space

- **Likelihood:** Medium
- **Impact:** High
- **How we'd notice:** the arm32 eval runner or `roc` under qemu fails
  with `OutOfMemory` on large cases.
- **Mitigation:** measure peak memory per shard; keep shards small.
  Measured so far, the arm32 `roc` under qemu peaked at 1.1 GB for the
  deep recursion (breakage 2), 0.95 GB for the dev run (breakage 5) and
  0.49 GB for `roc build` (breakage 7).
  Building `roc` for arm32 itself needs about 15 GB on the build machine
  (breakages above), so the CI lane builds with a job limit.
- **If it happens:** record the cases, and look at the compiler's
  32-bit memory use as its own item.

### R2. qemu hides a cache or alignment bug

- **Likelihood:** Medium
- **Impact:** Medium
- **How we'd notice:** qemu user mode keeps instruction and data caches
  coherent, so a missing flush passes there; only a Pi shows it.
- **Mitigation:** the flush is already in `ExecutableMemory`; the
  testing plan runs the eval corpus on a Pi 2 or 3.
- **If it happens:** fix it in the shared driver, with a Pi run as the
  test.

### R3. CI time

- **Likelihood:** High
- **Impact:** Low
- **How we'd notice:** the optional lane takes more than an hour.
- **Mitigation:** shard the corpus; the lane stays optional.
- **If it happens:** run the full corpus nightly and a shard per PR.
- **Changed since (2026-12-22):** the corpus is sharded and required. MiniCI
  runs it on every pull request in three shards, `linux-arm32-eval-1` to
  `-3` (`src/build/arm32_eval.zig`).

## Testing

From the `arm32-host` worktree:

    zig build build-test-eval-runner -Dtarget=arm-linux-musleabihf -Dcpu=generic+v7a+vfp3+neon
    qemu-arm-static -cpu cortex-a9 <the built eval runner> --backend interpreter

The host runtime's arm32 unit tests run as Zig tests built for
`arm-linux-musleabihf` under `qemu-arm-static -cpu cortex-a9`:

    zig build run-test-arm32-unit

- It runs the `sljmp` tests, the `base` tests (the evaluation stack and
  the signal handler) and the relocatable loader's tests.
- CI runs it in the cross-compile job's arm32 lane.
- The trampoline's, the splice stub's and the libcalls' unit tests are
  not in it yet; they are on the testing plan.

The arm32 `roc`, built as in "Breakages you can run", also runs under
qemu:

    qemu-arm-static -cpu cortex-a9 <arm32 roc> test/fx/hello_world.roc
    qemu-arm-static -cpu cortex-a9 <arm32 roc> --opt=interpreter test/fx/hello_world.roc
    qemu-arm-static -cpu cortex-a9 <arm32 roc> --opt=interpreter test/fx/abi_call_shapes.roc

Expected: those tests pass on arm32 under qemu; the eval corpus passes
with the interpreter; after D1's switch, with the dev backend too. Both
hello world runs print "Hello, world!" and `abi_call_shapes.roc` prints
what it prints on x86_64. Breakage 2 reports a stack overflow, 5 and 6
print "Hello, world!", and 8 reports "Decimal division by 0!", each as
on x86_64. The oracle shows no change on x86_64 and aarch64.

- **Changed since (2026-12-22):**
  - `run-test-arm32-unit` now runs every Zig suite `build.zig` registers,
    not a hand-picked list. `src/build/arm32_unit.zig` gives three large
    suites steps of their own and lists the suites left out, each with its
    reason (`module-eval` is one).
  - MiniCI runs these steps on every pull request, in the
    `linux-arm32-unit` shard. The nightly cross-compile job no longer runs
    them.
  - The `arm32-host` worktree is gone. Run the commands from any checkout of
    the arm32 branch.

## Recommendation

D1 alternative 1, and D2 to D8 alternative 1 each. The work then
becomes three parts, each one PR:

- **16, the run shim (now):**
  1. the arm32 C ABI in the LLVM run shim, with its data layout (D8)
- **17, the host runtime (now, on top of part 16):**
  2. setjmp/longjmp for arm32 Linux (D2)
  3. the evaluation stack on arm32 (D3)
  4. the AAPCS32 trampoline for the interpreter's hosted calls (D7)
  5. the splice stub, the libcall test, and the wasm backend off on
     32-bit hosts (D4, D6)
  6. the eval runner built for arm32 and run under qemu with the
     interpreter, in the optional lane (D5)
- **19, the switch (after part 18, SIMD):**
  7. `isa.host` on arm32, and the eval corpus with the dev backend
