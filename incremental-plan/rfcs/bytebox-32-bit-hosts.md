# Running wasm under bytebox on 32-bit hosts

- **Status:** Draft
- **Scope:** Step
- **Plan row:** follow-up to the arm32 PR (wasm on an arm32 host)
- **Branch:** not yet
- **Fork PR:** not yet
- **Parent:** the arm32 PR (fork PR #79)
- **Base:** `d1a3d3376b`
- **Head:** `552b472acc`

Roc paths below are at `552b472acc`. bytebox paths are at the bytebox
commit Roc pins, `a47174a91c` (`build.zig.zon:102-105`).
stable_array paths are at `62d68d6c5a` (bytebox's `build.zig.zon`).

## Abstract

Yes, we can patch it, and the patch is small. bytebox (the WebAssembly
interpreter Roc's tests use) already checks every memory access itself.
It does not rely on guard pages. So it does not need wasm32's whole
4 GiB; it reserves that only to grow memory without moving it. The
patch adds an instantiate option that caps a memory's size, so a
32-bit host reserves only the cap. It also fixes a bounds check that
overflows on 32-bit hosts. Roc then passes one cap on every host and
turns the wasm backend on for 32-bit hosts. We recommend making the
patch on the bytebox fork Roc already pins, and offering the same
patch to bytebox upstream on its open 32-bit issue. 64-bit hosts keep
the same code path; only the size of an unused reservation changes.

## Problem

- The arm32 PR lists "wasm on an arm32 host" as a limitation.
- The eval tests (`src/eval/test/parallel_runner.zig`) run each
  program on four backends: interpreter, dev, wasm and LLVM.
- On an arm32 `roc`, the wasm column is skipped.
- The gate is `backendAvailable` (`src/eval/mod.zig:16-28`). For
  `.wasm` on a hosted build it returns `@sizeOf(usize) >= 8`.
- That is explicit target data, as AGENTS.md wants. But it means
  wasm codegen is never run on a 32-bit host.
- The cause is in bytebox, not in Roc.

What a 32-bit user actually loses today:

- Nothing in `roc` itself.
- No `--opt` value maps to the wasm backend
  (`OptLevel.toBackend`, `src/cli/lowering_policy.zig:32-38`).
- The REPL uses that same mapping (`src/cli/main.zig:19826`).
- Compile-time evaluation does not use bytebox either.
- Building wasm programs works on arm32.
- bytebox runs only in tests: the eval tests' wasm column, the
  `ReplSession` wasm tests (`src/cli/ReplSession.zig:2139-2140`),
  `repl-wasm`, `echo-wasm` and the wasm static library tests
  (`build.zig:4278`, `4436`, `4641`), and some CLI runner checks
  (`src/cli/test/parallel_cli_runner.zig:15889`).
- So the loss is test coverage: an arm32 host can't check wasm output.

### Breakages you can run

Commit: bytebox `a47174a91c`. A small Zig program loads hand-written
wasm modules with bytebox and calls one function, `run(addr)`, that does
`i32.load` at `addr`. Built for x86_64 and for arm32.

Source: a standalone probe, not in either repo. Commands, from its
directory:

```
zig build-exe -target arm-linux-musleabihf -mcpu cortex_a9 -ODebug \
  --dep bytebox -Mroot=probe.zig --dep stable-array --dep config \
  -Mbytebox=<bytebox>/src/core.zig -Mstable-array=<stable_array>/stable_array.zig \
  -Mconfig=config.zig
qemu-arm-static -cpu cortex-a9 ./probe-arm-linux-musleabihf
```

Output on x86_64 (all right):

```
no max, offset 0, addr 0: instantiated; run(0) = 0
max 16 pages, offset 0, addr 0: instantiated; run(0) = 0
max 16 pages, offset 0, addr 2 MiB (past end): instantiated; run(2097152) trapped: TrapOutOfBoundsMemoryAccess
max 16 pages, offset 0xFFFFFFFF, addr 16: instantiated; run(16) trapped: TrapOutOfBoundsMemoryAccess
```

Output on arm32 under qemu:

```
no max, offset 0, addr 0: instantiate failed: Uninstantiable64BitLimitsOn32BitArch
max 16 pages, offset 0, addr 0: instantiated; run(0) = 0
max 16 pages, offset 0, addr 2 MiB (past end): instantiated; run(2097152) trapped: TrapOutOfBoundsMemoryAccess
max 16 pages, offset 0xFFFFFFFF, addr 16: thread 1715180 panic: reached unreachable code
.../bytebox.../src/stack_ops.zig:2975:21: 0x1e729f in loadFromMem__func_963 (root)
    std.debug.assert(offset_64 <= std.math.maxInt(usize));
```

Right output on arm32: the same as x86_64.

Two breakages:

1. **No maximum means 4 GiB, which `usize` can't hold.**
   - A wasm memory with no declared maximum gets wasm32's 65536 pages
     (`Limits.maxPages`, `src/definition.zig:432-439`), which is 4 GiB.
   - `MemoryInstance.init` refuses when that is more than `usize` can
     hold (`src/instance.zig:260-265`; also `verifyLimitsAreInstantiable`,
     `src/instance.zig:1357-1367`).
   - On a 32-bit host `maxInt(usize)` is 4 GiB minus 1, so this always fails.
   - Roc's eval modules declare no maximum: `memory_max_pages` starts
     as `null` (`src/backend/wasm/WasmModule.zig:591`).
   - So bytebox fails before it reserves anything. The PR's wording
     ("reserves ... 4 GiB") is close but not exact: it refuses to try.
2. **A load or store near 4 GiB overflows `usize`.**
   - The address is the stack value plus the instruction's offset,
     summed in `u64` (`src/stack_ops.zig:2974`, `3007`, `3040`).
   - It is then asserted to fit `usize` and cast (`2975-2976`, `3008-3009`, `3041-3042`).
   - On 32-bit hosts that sum can reach almost 8 GiB. Debug builds
     panic, as above. Release builds truncate the address.
   - The bounds check after it (`end_offset`, `2988-2993`) can then pass
     on a wrong, wrapped address. The wasm spec says this must trap.

## What this enables

- Wasm codegen tested on arm32 hosts, under qemu and on a Raspberry Pi
  (follows directly).
- Other 32-bit hosts get the same: x86 Linux, and any later 32-bit
  target (follows directly).
- The `ReplSession`, `repl-wasm` and `echo-wasm` tests on 32-bit hosts
  (possible later, not planned; each needs its own check).
- 64-bit hosts reserve the cap instead of 4 GiB per wasm instance. That
  frees address space in test runs that hold many instances (follows
  directly; small benefit).
- bytebox upstream gets a working 32-bit runtime, which its open
  issue asks for (possible later, not planned by us beyond offering the patch).

## Background

How bytebox holds wasm memory:

- A memory is a `MemoryInstance` (`src/instance.zig:238-375`).
- By default its bytes live in a `StableArray(u8)` sized to the
  memory's maximum (`src/instance.zig:267-268`).
- `StableArray` is a small library (`stable_array.zig`). On first growth it
  reserves its whole maximum with `mmap(PROT_NONE)`
  (`stable_array.zig:318-326`). On Windows it uses `VirtualAlloc(MEM_RESERVE)` (`:315`).
- Each growth then commits more pages with `mmap(MAP_FIXED, READ|WRITE)`
  (`stable_array.zig:342-351`).
- The reservation exists so memory never moves when it grows.
- There is no guard region. The reservation is exactly the maximum.
- Every access checks bounds itself: loads (`src/stack_ops.zig:2990-2993`),
  stores (`3030-3060`), `memory.init` (`1612-1620`), `memory.fill` (`1680-1687`).
- So a smaller reservation is safe: out-of-range accesses still trap.

What bytebox already offers:

- `ModuleInstantiateOpts.wasm_memory_external` (`src/instance.zig:708`):
  the caller supplies resize and free callbacks (`src/instance.zig:232-236`).
- It still runs the `usize` check first (`src/instance.zig:258-265`), so it
  does not help a 4 GiB maximum on 32-bit.
- There is no option to cap a memory's size.

How Roc runs bytebox:

- `src/eval/wasm_runner.zig:325-383` decodes, instantiates with
  `stack_size = 1024 * 256`, and passes the host functions.
- Roc's host functions read `memoryAll()` again after every growth
  (`src/eval/wasm_runner.zig:396-410`), so they don't keep stale slices.
- When growth fails, the runner panics with "could not grow linear
  memory" (`src/eval/wasm_runner.zig:405`).

Where bytebox comes from:

- Roc pins a fork, `lukewilliamboswell/bytebox`, at `a47174a91c`
  (`build.zig.zon:102-105`).
- That commit is 12 commits ahead of and 1 behind `rdunnington/bytebox`
  `main` (GitHub compare).
- stable_array is also pinned to a fork,
  `lukewilliamboswell/zig-stable-array` (bytebox's `build.zig.zon`).

Upstream bytebox (`rdunnington/bytebox`):

- Issue #56, "32-bit support", open since 2024-08-21. The maintainer
  says PR #65 fixed building, but "there are still more fixes needed
  to make all the tests pass".
- Issue #87, "Support for wasm target", open. The maintainer plans to
  replace `StableArray` with a new container (`rdunnington/zig-chunk-list`),
  `MemoryInstance` backing memory included.
- Branch `wasm-target`: one commit (2025-11-23), validator only.
- No issue or PR asks to cap memory reservation.
- Last upstream commit: 2026-06-08 (PR #91).

## Discussion

- **Acceptable upstream.** Roc already depends on a fork owned by a
  Roc maintainer. A fork commit plus a hash bump is the normal way Roc
  changes bytebox.
- **AGENTS.md.** The rules on workarounds, fallbacks and heuristics
  cover compiler stages. This is a test runner's resource limit, like
  the 256 KiB stack it already passes (`src/eval/wasm_runner.zig:366`).
  The gate stays explicit target data.
- **Output unchanged.** No compiled Roc output changes. Only the test
  runner and bytebox change.
- **64-bit hosts.** Same code path. The cap shrinks an unused
  reservation. The bounds fix adds no work on the hot path (see R2).
- **Review size.** bytebox: about 40 lines plus tests. Roc: about 10
  lines plus a hash bump.

### Alternatives considered

- **Declare a memory maximum in Roc's eval modules.**
  Rejected because it changes compiler output to suit one test runtime,
  which is a workaround. It also leaves the overflow bug.
- **Switch to another wasm runtime (wasmtime, wasm3, wamr).**
  Rejected because it is a large change for a test-only gap. The good
  ones are C or Rust, and would add a toolchain dependency.
- **Use `wasm_memory_external` with Roc's allocator.**
  Rejected because bytebox still needs a patch for the `usize` check.
  And Roc would then copy memory on every growth on all hosts.

## Decisions

### D1. Where to fix it

- **Status:** Proposed
- **Context:**
  - bytebox refuses a 4 GiB maximum on 32-bit hosts, and its bounds
    check overflows there.
  - Roc pins a fork, so it can change bytebox without waiting.
- **Alternatives:**
  1. **Patch the fork, offer the patch upstream**
     - What: three bytebox changes (see Recommendation), committed on
       the fork Roc pins. The same patch goes to upstream issue #56.
     - Cost: a fork commit and a hash bump. One more fork commit to
       carry until upstream takes it.
     - Benefit: fixes both bugs. Roc's side stays tiny. Upstream gets
       a working fix.
  2. **Wait for upstream**
     - What: report it on #56 and wait.
     - Cost: no date. Upstream plans to rework memory (#87), so a fix
       may be slow.
     - Benefit: no fork drift.
  3. **Leave as is**
     - What: keep the gate and the PR's limitation line.
     - Cost: wasm codegen stays untested on 32-bit hosts. The overflow
       bug stays.
     - Benefit: no work.
- **Recommendation:** Alternative 1.
- **Consequences:**
  - Roc carries one more fork commit until upstream merges it.
  - If upstream moves to `zig-chunk-list`, the fork rebases the cap onto it.

### D2. What size cap Roc's test runner passes

- **Status:** Proposed
- **Context:**
  - With the new option, Roc picks how much memory a wasm program in
    the test runner may use.
  - A 32-bit Linux process has about 3 GiB of address space. The runner
    process also holds compiler data.
  - Eval test programs use a few MiB of wasm memory.
- **Alternatives:**
  1. **One cap on every host (1 GiB)**
     - What: `wasm_runner.zig` passes the same cap on all hosts.
     - Cost: a 64-bit run that needs more than 1 GiB now panics. No
       current test does.
     - Benefit: one code path. A test that passes on x86_64 can't fail
       on arm32 for memory size.
  2. **Cap only on 32-bit hosts**
     - What: pass the cap when `@sizeOf(usize) == 4`, nothing otherwise.
     - Cost: two code paths. 32-bit and 64-bit runs can differ.
     - Benefit: 64-bit behaviour is byte-for-byte unchanged.
- **Recommendation:** Alternative 1.
- **Consequences:**
  - The cap is a named constant next to the 256 KiB stack size.
  - If 1 GiB fails to reserve on a Pi, lower it once for all hosts.

## Risks

### R1. More 32-bit bugs in bytebox

- **Likelihood:** Medium
- **Impact:** Medium
- **How we'd notice:** the eval wasm column on arm32 under qemu; the
  bytebox spec test suite run under qemu-arm.
- **Mitigation:** run bytebox's own tests on arm32 before turning the
  gate on. Upstream #56 says some fail.
- **If it happens:** fix each in the same fork commit series, with a test.

### R2. A slower load or store on 64-bit hosts

- **Likelihood:** Low
- **Impact:** Low
- **How we'd notice:** bytebox's `bench` programs, ReleaseFast, before and after.
- **Mitigation:** the fix replaces a debug assert and a compare with
  one compare in `u64`. On 64-bit hosts that is the same work.
- **If it happens:** keep the `u64` compare only where `usize` is 32 bits.

### R3. The cap can't be reserved on a real board

- **Likelihood:** Low
- **Impact:** Medium
- **How we'd notice:** "could not grow linear memory" or a failed
  instantiate on a Raspberry Pi run.
- **Mitigation:** run the eval tests on a Pi 3 and a Pi 5 (needs the
  owner's OK).
- **If it happens:** lower the cap for all hosts (D2).

### R4. Upstream reworks memory before taking the patch

- **Likelihood:** Medium
- **Impact:** Low
- **How we'd notice:** upstream #87 work lands.
- **Mitigation:** keep the patch small and self-contained.
- **If it happens:** rebase the cap onto the new container.

## Testing

bytebox (the fork):

- New unit tests: an `i32` memory with no maximum instantiates with a
  cap; growth past the cap returns -1; a load at address 16 with offset
  `0xFFFFFFFF` traps.
- Run natively: `zig build test`.
- Run for arm32: build the tests with `-Dtarget=arm-linux-musleabihf`
  and run them with `qemu-arm-static -cpu cortex-a9`.
- Run the spec test suite the same way.

The probe above, after the patch, on arm32 under qemu:

```
no max, offset 0, addr 0: instantiated; run(0) = 0
...
max 16 pages, offset 0xFFFFFFFF, addr 16: instantiated; run(16) trapped: TrapOutOfBoundsMemoryAccess
```

Roc:

- Update the test at `src/eval/mod.zig:40-47` to expect wasm on every hosted build.
- Build the eval runner for arm32 (`-Dtarget=arm-linux-musleabihf`,
  `-j2`), run it under `qemu-arm-static -cpu cortex-a9`. Expect the
  wasm column to run and pass.
- Full `zig build minici` on x86_64.
- Raspberry Pi 3 and Pi 5 runs of the eval tests, with the owner's OK.

## Recommendation

- D1: patch the fork Roc pins, and offer the patch upstream on #56.
- D2: one 1 GiB cap on every host.

Commits:

1. bytebox fork: do load and store bounds checks in `u64` before any
   cast to `usize` (`src/stack_ops.zig:2964-3060`), with a test.
2. bytebox fork: add a cap option to `ModuleInstantiateOpts`
   (name to settle with upstream, for example `max_memory_bytes`).
   - An `i32` memory whose maximum is larger reserves only the cap.
   - Growth past the cap fails, which the wasm spec allows.
   - The `usize` check then applies to the capped size.
   - Default null keeps today's behaviour.
3. bytebox fork: return an error, not `unreachable`, when a memory's
   initial growth fails (`src/instance.zig:1086-1088`), with a test.
4. Roc: bump bytebox in `build.zig.zon`; pass the cap in
   `src/eval/wasm_runner.zig`; make `.wasm` available on every hosted
   build in `src/eval/mod.zig:26`; update its comment and test; drop
   the PR's limitation line.
