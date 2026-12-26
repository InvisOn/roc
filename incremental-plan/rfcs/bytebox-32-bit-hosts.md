# Running wasm under bytebox on 32-bit hosts

- **Status:** Made locally, not published (checked 2026-12-26)
  - The owner chose to patch bytebox ("Bytebox: patch it").
  - bytebox: 5 commits, all tests run. The Roc commit is not compiled yet.
  - Not in upstream PR 14096, which lists the gap: on an arm32 `roc` the eval
    tests don't run wasm.
  - The `memory.init` crash is reported to `rdunnington/bytebox` as issue 92
    (2026-12-22). The patch itself hasn't been offered.
- **Scope:** Step
- **Plan row:** follow-up to the arm32 PR (wasm on an arm32 host)
- **Branch:**
  - bytebox: `32-bit-hosts`, 5 commits on `a47174a91c`. The hashes below are
    from `cb01053937`. The newest version is `090dc3801f`, which changes the
    first commit a little.
  - Roc: `arm32-bytebox-32-bit-hosts` at `35baa695af`, 1 commit on
    `552b472acc`.
  - Both branches were deleted on 2026-12-22. The commits are kept in local
    git bundles only.
- **Fork PR:** not yet
- **Parent:** the arm32 PR (fork PR #79)
- **Base:** `d1a3d3376b`
- **Head:** `552b472acc` (the Roc commit's parent)
  - The arm32 PR has moved on: its head is `7b22a23dff`, 159 commits on
    upstream `db3240967f`.
  - `src/eval/wasm_runner.zig` is the same at `552b472acc` and `7b22a23dff`.
    `src/eval/mod.zig` has one more line there.

Roc paths below are at `552b472acc`. At `7b22a23dff` some line numbers
in other files have moved (for example the REPL's `toBackend` call is
`src/cli/main.zig:20278`). bytebox paths are at the bytebox
commit Roc pins, `a47174a91c` (`build.zig.zon:102-105`). The PR and upstream
`8cff64c759` still pin the same commit.
stable_array paths are at `62d68d6c5a` (bytebox's `build.zig.zon`).

## Abstract

Yes, we can patch it, and the patch is small. bytebox (the WebAssembly
interpreter Roc's tests use) already checks every memory access itself.
It does not rely on guard pages. So it does not need wasm32's whole
4 GiB; it reserves that only to grow memory without moving it. The
patch adds an instantiate option that caps a memory's size, so a
32-bit host reserves only the cap. It also fixes a bounds check that
overflows on 32-bit hosts (and, in `memory.init`, on every host), and
stops refusing tables with no maximum on 32-bit hosts. Roc then passes one cap on every host and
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
   - So bytebox fails before it reserves anything. The PR's description
     says this: bytebox refuses 4 GiB on a 32-bit host.
2. **A load or store near 4 GiB overflows `usize`.**
   - The address is the stack value plus the instruction's offset,
     summed in `u64` (`src/stack_ops.zig:2974`, `3007`, `3040`).
   - It is then asserted to fit `usize` and cast (`2975-2976`, `3008-3009`, `3041-3042`).
   - On 32-bit hosts that sum can reach almost 6 GiB (bytebox traps on
     an address of 2 GiB or more before adding). Debug builds
     panic, as above. Release builds truncate the address.
   - The bounds check after it (`end_offset`, `2988-2993`) can then pass
     on a wrong, wrapped address. The wasm spec says this must trap.
   - Found while patching: `memory.init` (adds in `i32`) and
     `memorySlice` (adds in `usize`) overflow on every host. A
     ReleaseFast x86_64 build can segfault in `memory.init`.
3. **A table with no maximum is refused on 32-bit hosts.** (Found while
   patching; the probe above has no table.)
   - `verifyLimitsAreInstantiable` multiplies a table's limits by the
     64 KiB page size, but a table's limits count entries.
   - Roc's modules declare a table with no maximum (`encodeTableSection`
     in `src/backend/wasm/WasmModule.zig`), so the cap alone is not enough.

## What this enables

- Wasm codegen tested on arm32 hosts, under qemu and on a Raspberry Pi
  (follows directly).
- Other 32-bit hosts get the same: x86 Linux, and any later 32-bit
  target (follows directly).
- The `ReplSession` wasm tests on 32-bit hosts (follows directly: they
  use the same `backendAvailable` gate, `src/cli/ReplSession.zig:2140`).
- The `repl-wasm` and `echo-wasm` tests on 32-bit hosts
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
  - `memory.init`'s check overflows (breakage 2 above), so it is not
    reliable until patched.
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
- **Review size.** As made:
  - bytebox: 33 lines added and 27 removed in `src/instance.zig` and
    `src/stack_ops.zig`, plus about 220 lines of tests.
  - Roc: 24 lines added and 17 removed in `src/eval/mod.zig` and
    `src/eval/wasm_runner.zig`. The hash bump in `build.zig.zon` and
    `build.zig.zon.nix` is still to do.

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

- **Status:** Accepted: the owner said "Bytebox: patch it". Made on a
  local branch (deleted since, see "Branch" above); not on any fork, not
  offered upstream.
- **Context:**
  - bytebox refuses a 4 GiB maximum on 32-bit hosts, and its bounds
    check overflows there.
  - Roc pins a fork, so it can change bytebox without waiting.
- **Alternatives:**
  1. **Patch the fork, offer the patch upstream**
     - What: bytebox changes (see Recommendation; five commits as made),
       committed on the fork Roc pins. The same patch goes to upstream issue #56.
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

- **Status:** Made as recommended (`max_linear_memory_bytes`, 1 GiB, in
  `35baa695af`). Not yet reviewed by the owner, and not yet run in Roc.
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
- **What happened:** it did. The table-limit check and the `memory.init`
  overflow were found and fixed in the series. bytebox's tests on arm32
  under qemu, after the patch: unit 19 of 19, core 11 of 11, spec suite
  137 of 144 (67 before).
  - The 7 spec failures also fail before the patch, and none touches
    what Roc uses: `binary` and `binary-leb128` (fail on x86_64 too),
    four `simd_f32x4` files (subnormal floats), `table_grow`.
  - The C API test fails on arm32 ("unknown import"; Roc doesn't use it).
  - WASI doesn't compile for arm32, so arm32 runs use `-Dwasi=false`.

### R2. A slower load or store on 64-bit hosts

- **Likelihood:** Low
- **Impact:** Low
- **How we'd notice:** bytebox's `bench` programs, ReleaseFast, before and after.
- **Mitigation:** the fix replaces a debug assert and a compare with
  one compare in `u64`. On 64-bit hosts that is the same work.
- **If it happens:** keep the `u64` compare only where `usize` is 32 bits.
- **What happened:** measured: no added work. User-mode instructions
  for the whole `bench` changed by under 1,000 in about 100 billion.
  - A first version with a shared helper slowed one bench by 2.8%, so
    the check is written in place in each of the three functions.
  - No clean wall-clock timing yet: the machine was busy during the run.

### R3. The cap can't be reserved on a real board

- **Likelihood:** Low
- **Impact:** Medium
- **How we'd notice:** "could not grow linear memory" or a failed
  instantiate on a Raspberry Pi run.
- **Mitigation:** run the eval tests on a Pi 3 and a Pi 5 (needs the
  owner's OK). Not run yet.
- A 1 GiB cap leaves room for only about two live instances in a 32-bit
  process. bytebox's spec runner keeps many alive, so it uses 64 MiB on
  32-bit hosts. Roc's runner makes one instance per call and frees it.
- **If it happens:** lower the cap for all hosts (D2).

### R4. Upstream reworks memory before taking the patch

- **Likelihood:** Medium
- **Impact:** Low
- **How we'd notice:** upstream #87 work lands.
- **Mitigation:** keep the patch small and self-contained.
- **If it happens:** rebase the cap onto the new container.

## Testing

bytebox (the fork):

Done, 21 Dec 2026, under qemu and natively (see the report):

- New tests: a memory with no maximum instantiates with a cap; growth
  past the cap fails; a load at address 16 with offset `0xFFFFFFFF`
  traps; a table with no maximum instantiates on a 32-bit host; a failed
  first growth returns an error. Each fails before its fix (the cap
  test doesn't compile before it; the table test fails only on 32-bit).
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

Not done yet: the Roc commit has only had `zig ast-check` and `zig fmt`.
It needs a bytebox with `max_memory_bytes`; `zig build
--fork=<a bytebox checkout with the patch>` gives it one without a hash bump.

- Update the test at `src/eval/mod.zig:40-47` to expect wasm on every
  hosted build. (Done in `35baa695af`.)
- Build the eval runner for arm32 (`-Dtarget=arm-linux-musleabihf`,
  `-j2`), run it under `qemu-arm-static -cpu cortex-a9`. Expect the
  wasm column to run and pass.
- Full `zig build minici` on x86_64.
- Raspberry Pi 3 and Pi 5 runs of the eval tests, with the owner's OK.

## Recommendation

- D1: patch the fork Roc pins, and offer the patch upstream on #56.
- D2: one 1 GiB cap on every host.

Commits, as made (bytebox on `a47174a91c`, Roc on `552b472acc`):

1. bytebox `ef4167c`: do load and store bounds checks in `u64` before any
   cast to `usize` (`src/stack_ops.zig:2964-3060`). Also fixes
   `memory.init`, active data segments and `memorySlice`. With tests.
2. bytebox `862fcda`: don't check a table's limits as if they were
   memory pages. With a test.
3. bytebox `c549f7c`: add `max_memory_bytes: ?usize = null` to
   `ModuleInstantiateOpts`.
   - Every memory the module defines, 32-bit or 64-bit, reserves at most
     the cap.
   - Growth past the cap fails, which the wasm spec allows.
   - The `usize` check then applies to the capped size.
   - Default null keeps today's behaviour.
4. bytebox `cea8b78`: return `error.OutOfMemory`, not `unreachable`,
   when a memory's initial growth fails. With a test.
5. bytebox `cb01053`: let bytebox's own unit tests and wasm test suite
   run on 32-bit hosts (tests only).
6. Roc `35baa695af`: pass the cap in `src/eval/wasm_runner.zig`; make
   `.wasm` available on every hosted build in `src/eval/mod.zig`; update
   its comment and test.
   - Still to do: bump bytebox in `build.zig.zon` and `build.zig.zon.nix`
     once the bytebox commits have a public home; drop the PR's
     limitation line and the "14 need bytebox" note.

## Open questions

- **Where the bytebox commits go.** Roc pins `lukewilliamboswell/bytebox`,
  another maintainer's fork. Nothing has been pushed anywhere.
  - Ask its owner to take the commits: What: send the 5 commits. Cost:
    waits on its owner. Benefit: Roc keeps one fork.
  - Our own bytebox fork: What: push there and pin it. Cost: Roc would
    pin a second person's fork. Benefit: no wait.
  - Not decided.
- **Which PR the Roc commit goes in.** The arm32 PR is open for review, so
  this is a follow-up. Its base is `552b472acc`; it needs moving onto the
  PR's head, `7b22a23dff`. The LLVM
  follow-up branch `arm32-llvm-follow-up` edits the next lines of
  `src/eval/mod.zig`, so the two may conflict.
- **When to offer the patch upstream** on `rdunnington/bytebox` #56.
  Not done. Only the `memory.init` crash is reported there, as issue 92.
- **Roc test round.** The arm32 eval runner's wasm column, the native
  wasm column and `minici` haven't run with the patch. Pi runs need the
  owner's OK.
