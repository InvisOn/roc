# Lift the arm32 32 MiB code limit

- **Status:** Implemented, in upstream PR 14096, which is open for review
  (accepted 2026-12-21, with D4 changed: it goes into the arm32 PR)
- **Scope:** Branch
- **Plan row:** none; part of the arm32 PR
- **Branch:** `arm32-ARMv7-A`
- **Fork PR:** #79
- **Parent:** none
- **Base:** `d1a3d3376b`
- **Head:** `552b472acc`. Every `path:line` below is at this commit. The
  arm32 PR has moved on since: "Changes since then" lists what matters
  here.
- **arm32 PR now (2026-12-26):** head `7b22a23dff`, 159 commits on upstream
  `db3240967f`. The commit hashes below are the ones in that PR.

## Abstract

When this was written, the arm32 dev backend refused a program with more
than 32 MiB - 4 bytes of code. That was a gap, not a design choice. A32 `b`
and `bl` reach only 32 MiB, and arm32 had no branch islands. aarch64 has
them for its 128 MiB `bl`. This RFC recommends the same shape for arm32: islands
holding 12-byte position-independent veneers
(`movw ip` / `movt ip` / `add pc, pc, ip`) for calls that do not reach.
Code well under 32 MiB gets no veneers, so its bytes stay the same. The work
is done, in the arm32 PR.

## Problem

This section and "Background" describe the code at `552b472acc`. The limit is
lifted now: see "Changes since then".

- A user with a big program gets a hard stop on arm32 and nowhere else.
  x86_64 calls reach 2 GiB. aarch64 adds veneers.
- 32 MiB of A32 code is large but reachable. A generated program of
  17,000 small functions crosses it (below).
- At `552b472acc` the refusal is followed by a second, wrong report that
  calls it a compiler bug (below).

### Changes since then

- The limit is lifted in the arm32 PR. Calls that do not reach go
  through veneers in branch islands, as recommended here. The commits:
  - `61bfe08541` Share branch-site bookkeeping between instruction sets
  - `ecdfa81df8` Send far arm32 calls through veneers
  - `513e7d4237` Build arm32 programs of any size
  - `46be178584` Build and run a large arm32 program in the CLI tests
  - `7bd3c41f23` Fix lint failures in the branch island and glue code
  - `481494b4e7` Place branch islands in time for an excerpt's early calls
- design.md "arm32 Limits" now describes the islands and veneers as
  built. It no longer calls the limit a gap.
- `roc build` with no `--opt` picks the dev backend for arm32
  (`defaultBuildOpt`). So `--opt=dev` below is optional. An explicit
  `--opt=size` or `--opt=speed` is refused for arm32.
- The wrong second report was fixed first (`58bdf9dd44`). The program
  below now builds. The CLI test "roc build for arm32 builds a program
  with more code than a call reaches" builds it and runs it on an arm32
  host, or under `qemu-arm-static` where installed
  (`src/cli/test/parallel_cli_runner.zig`).
- `CodeTooLarge` now means only a jump inside one procedure of about
  32 MiB. Its messages say a function is too large and should be split.
- `code_limit` and the whole-code checks in `NativeProcCompiler.run`,
  `ObjectFileCompiler` and `HostSplice.placeStubs` are gone.
- `bde35fa01b` fixes a bug in unit images, on arm32 and aarch64: a call that
  goes through a stub in an island wasn't recorded, so linking could drop or
  move the stub.
- A new developer-diagnostic variable, `ROC_ARM32_BRANCH_REACH_BYTES`,
  lowers the reach the island decisions assume, so small programs
  exercise islands. Release compilers don't read it.

### Breakages you can run

Commit: `552b472acc`. A Debug `roc` built from it.

Make a program with 17,000 chained functions:

```sh
cat > gen.py <<'EOF'
import sys
n, k = int(sys.argv[1]), int(sys.argv[2])
out = ["main! = |args| {", f"    echo!(f{n-1}(List.len(args)).to_str())", "    Ok({})", "}", "",
       "f0 : U64 -> U64", "f0 = |x| x + 1", ""]
for i in range(1, n):
    body = " + ".join(f"(x * {i*k+j+3})" for j in range(k))
    out += [f"f{i} : U64 -> U64", f"f{i} = |x| f{i-1}(({body}) % 1000003)", ""]
open(sys.argv[3], "w").write("\n".join(out))
EOF
python3 gen.py 17000 8 big.roc
roc build --opt=dev --target=arm32musl --output=big big.roc
```

Output you get at `552b472acc`:

```
error: Module big has more code than arm32's branches reach: at most 33554428 bytes.
── ✗ unreported error ──────────────────────────────────────────────────────────

The compiler stopped with the error NativeCompilationFailed but did not say why.

This is a bug in the compiler: whatever failed should have explained itself.
```

Output that's right: a working `big` binary. With `--target=x64musl`
the same file builds (23,696,586 bytes of text) and the binary prints
`1`.

- Each function here takes about 2,160 bytes of A32 code. 300 and 600
  functions give 730,037 and 1,379,237 bytes of text (`size`).
- The first line comes from the module's unit compile
  (`src/compile/boxy_unit.zig:859-861`). It logs the limit, then returns
  `error.NativeCompilationFailed`.
- That line goes through `std.log`, not the CLI's own writer. So the
  CLI's catch-all sees no output and no recorded problem, and adds the
  "did not say why" report (`src/cli/main.zig:1380-1388`,
  `src/cli/CliProblem.zig:1194-1197`).
- This second report was a separate bug, now fixed (see "Changes since
  then"). The limit itself is now lifted too.

The unit tests pin the refusal with filler bytes instead of a real
program:

- `src/backend/dev/NativeProcCompiler.zig:658`: a buffer of exactly
  `code_limit` bytes passes, one word more is `error.CodeTooLarge`.
- `src/backend/dev/HostSplice.zig:549`: stubs out of reach of a `bl` at
  the first code byte.
- `src/backend/dev/LirCodeGen.zig:34994-35139`: entrypoint wrappers,
  calls back and ahead, reference-count helper calls and tail exits that
  do not reach.
- `src/backend/dev/arm32/CodeGen.zig:1029`: a jump out of `b` reach.
- `src/cli/main.zig:24332-24374`: the CLI messages.

## What this enables

- Programs of any size on arm32 with the dev backend. Follows directly.
- The same code on Pi-class boards as on x86_64 and aarch64, with no
  per-target size advice in the docs. Follows directly.
- `CodeTooLarge` shrinks to one case (one procedure over 32 MiB), so
  most of its plumbing through the CLI, REPL, glue and compile-time
  evaluation can go. Follows directly.
- A shared branch-site module could serve any later ISA with short
  branches (for example 32-bit RISC-V). Possible later, not planned.

## Background

- **Reach.** `b` and `bl` hold a signed 24-bit word offset. They reach
  -32 MiB to +32 MiB - 4 from their own address + 8
  (`src/backend/dev/arm32/mod.zig:36-47`).
- **`code_limit`.** 32 MiB - 4, the size whose farthest backward branch
  still reaches (`src/backend/dev/arm32/mod.zig:47`).
- **Where the limit is enforced:**
  - A jump inside a procedure: `CodeGen.patchJump`
    (`src/backend/dev/arm32/CodeGen.zig:456-457`).
  - A call: `LirCodeGen.checkCallReaches`
    (`src/backend/dev/LirCodeGen.zig:22857-22859`), called for pending
    calls, reference-count helpers and tail exits (`:14935`, `:15006`,
    `:15319`, `:22816`, `:22841`).
  - A unit's placed buffer before its calls are patched:
    `NativeProcCompiler.run` (`src/backend/dev/NativeProcCompiler.zig:571-575`).
  - In-process code: `HostSplice.placeStubs` checks a `bl` at the first
    code byte reaches the last stub (`src/backend/dev/HostSplice.zig:357-369`).
- **Where it is described:** design.md "arm32 Limits" (lines 33387-33447),
  the `code_limit` doc comment, the CLI text `code_too_large_format`
  (`src/cli/main.zig:13184`), glue (`src/glue/glue.zig:153`, `:649`) and
  the unit compile (`src/compile/boxy_unit.zig:860`). Only design.md says
  it is temporary. The messages give the limit but not that. `docs/` does
  not mention it.
- **Branch island.** A run of veneers placed in the code. A call that
  cannot reach its target branches to its veneer, which jumps the rest of
  the way.
- **How aarch64 does it** (`src/backend/dev/aarch64/CodeGen.zig:480-560`,
  `:715-990`):
  - Every branch site is recorded as it is emitted (`BranchSite`).
  - At procedure and statement boundaries, `maybeEmitBranchIsland` gives
    veneers to open sites about to age out of reach. A `b` jumps over
    the island.
  - `prepareForAppend` does the same before a finished region is
    appended, using the region's exact length.
  - `patchCall` and `patchJump` place a veneer on demand when a known
    target is too far.
  - A veneer is `adr`, `movz`, `movk`, `add`, `br` (20 bytes).
  - Linked calls in an image at least 128 MiB long take a 12-byte
    `adrp`/`add`/`br` stub.
  - Tests lower the reach (`branch_reach_limit`, `:106`) so a few KiB of
    code exercise veneers (`:1435`, `src/backend/dev/CodeExcerpt.zig:2843`).
- **The ISA-neutral plumbing already exists.** arm32 only fills in empty
  arms:
  - `LirCodeGen.emitBranchIslandIfNeeded` and `logBranchIsland`
    (`src/backend/dev/LirCodeGen.zig:27896`, `:28409`).
  - Its call sites, each with `.arm32, .x86_64 => {}`: before a
    procedure or helper (`:15309`, `:23039`, `:28695`) and before a
    statement (`:25218`).
  - The append and end-of-image hooks (`:27950-27957`, `:28394-28402`).
  - The `.branch_island` region kind (`src/backend/dev/CodeExcerpt.zig:148`).
  - Veneer offsets on excerpt references (`CodeExcerpt.zig:61`, `:85`),
    and `codeRefVeneer` / `registerAssembledRefVeneer`, which today assert
    arm32 has none (`LirCodeGen.zig:28099-28115`, `:28336`).
- **Linker range thunks.** For a `bl` with an `R_ARM_CALL` relocation
  (`src/backend/dev/object/elf.zig:575-577`) the system linker adds a
  thunk when the target is out of reach. It can only place a thunk
  between input sections. A Roc object's code is one section whose calls
  the driver patches itself, with no relocations. So the linker covers
  calls to the host and builtins, but not Roc-to-Roc calls.
- **No linker in-process.** `roc run`, the REPL, `roc test`, glue and
  compile-time evaluation splice code into the compiler's process
  (`HostSplice.link`) or the run shim (`src/machine_code_shim/main.zig:415-470`).
  Both reach outside code through stubs placed right after the code.

## Discussion

- **Acceptable upstream.** Follow aarch64's existing shape and hooks.
  Do not add a second mechanism next to it.
- **No change to code well under the limit.** aarch64 starts islands about
  1/8 of the reach early, as a safety margin. With the same margin, arm32
  programs below about 27 MiB keep byte-identical output, so
  snapshots and code-identity tests do not move.
  - As built, arm32 keeps 4 MiB for the code between two checks and a
    quarter of a MiB for prologues. design.md: "A program well under
    28 MiB has no islands."
- **No heuristics or fallbacks** (AGENTS.md). Whether a call gets a
  veneer must follow from exact offsets, as on aarch64.
- **Jumps inside a procedure do not bind.** `b<cond>` reaches as far as
  `bl`. A procedure needs over 8 million instructions to break it, which
  is not realistic. So jumps need no veneers, and a jump that does not
  reach can stay refused.
- **Islands are still needed inside procedures.** A call near the start of
  a long procedure can move out of reach before the procedure ends. So
  arm32 needs the statement-boundary check too, as aarch64 has.
- **Review size.** The arm32 PR is already large. Keep these commits
  separate at its end, so they can be reviewed on their own.

### Alternatives considered

- **Keep the limit for good.** Rejected because it makes arm32 the only
  target where program size can stop a build.
- **Emit one section per procedure with relocations and let the system
  linker add thunks.** Rejected because the in-process paths have no
  linker, so we would need islands anyway and would then have two
  mechanisms.
- **Two-pass layout that grows calls into long calls where needed.**
  Rejected because a grown call moves every later byte, so offsets
  already patched must be redone. Islands avoid moving code.

## Decisions

### D1. How does a far call reach its target?

- **Status:** Accepted (2026-12-21); implemented in `ecdfa81df8` and
  `513e7d4237`
- **Context:**
  - Calls between procedures are the only branches that bind.
  - aarch64 already solves this with branch islands, through hooks that
    arm32 leaves empty.
- **Alternatives:**
  1. **Branch islands, as aarch64**
     - What: record each `bl` site. At procedure and statement
       boundaries, and before an append, emit an island with a
       veneer for each open site about to leave reach.
       Patch a known far target through a veneer on demand.
     - Cost: arm32 branch-site tracking in `arm32/CodeGen.zig` (about
       300-500 lines with tests). Fill the empty arms in `LirCodeGen`.
       Drop the arm32 "no veneers" assertions. Relax
       `NativeProcCompiler.run` and `HostSplice.placeStubs`.
     - Benefit: one mechanism for every path (unit compile, whole
       program, composition, in-process). No bytes change below about 27 MiB.
       3 extra instructions only on far calls.
  2. **Every call is a long call**
     - What: `movw ip` / `movt ip` / `add ip, pc` / `blx ip` for every
       Roc-to-Roc call.
     - Cost: 12 more bytes per call site. Slower calls everywhere. Every
       arm32 snapshot changes.
     - Benefit: no island bookkeeping.
  3. **Long calls only where needed, decided after layout**
     - What: place code, then rewrite far `bl`s into long calls.
     - Cost: a long call is bigger than `bl`, so code moves and other
       offsets need patching again. Same as the rejected two-pass layout.
     - Benefit: no islands.
- **Recommendation:** Alternative 1.
- **Consequences:** `CodeTooLarge` stays only for a jump that does not
  reach, which takes a single procedure of about 32 MiB. The CLI, REPL, glue
  and evaluator messages narrow to that case.

### D2. What does a veneer look like?

- **Status:** Accepted (2026-12-21); implemented in `ecdfa81df8`
- **Context:**
  - Excerpts are moved between programs, so a veneer must not hold an
    absolute address.
  - r12 (`ip`) is the scratch register, never allocated. AAPCS lets a
    veneer clobber it.
- **Alternatives:**
  1. **`movw ip, lo` / `movt ip, hi` / `add pc, pc, ip`**
     - What: ip gets target - (veneer + 16). The `add` reads PC as its
       own address + 8.
     - Cost: 12 bytes. Two immediates to repatch when the excerpt is
       placed, like aarch64's.
     - Benefit: position-independent. No literal word. Reaches 2 GiB
       either way. Uses the `movw`/`movt` encoders the backend already has.
  2. **`ldr ip, [pc, #4]` / `add ip, ip, pc` / `bx ip` / literal**
     - What: the thunk LLVM's linker uses for position-independent code.
     - Cost: 16 bytes. A data word inside code.
     - Benefit: one patched word.
  3. **`ldr pc, [pc, #-4]` / absolute literal**
     - Cost: an absolute address needs a dynamic relocation in a PIE, and
       breaks moving excerpts.
     - Benefit: 8 bytes.
- **Recommendation:** Alternative 1.
- **Consequences:** a linked call from code longer than the reach uses
  the same pattern with the `arm32_movw_prel` / `arm32_movt_prel`
  relocations the backend already emits for data
  (`src/backend/dev/RunImage.zig:177-179`).

### D3. Share the branch-site bookkeeping with aarch64?

- **Status:** Accepted (2026-12-21); implemented in `61bfe08541`
  (`src/backend/dev/BranchIslands.zig`)
- **Context:**
  - aarch64's site list, open-site scan and "island needed" test are the
    same math for any reach. Only the encodings differ.
  - arm32 needs only the `call` and `extern_call` site kinds.
- **Alternatives:**
  1. **Lift the ISA-neutral part into a shared module**
     - What: a first commit moves aarch64 onto it with no change in
       behaviour. Then arm32 uses it with its own reach and veneer size.
     - Cost: touches aarch64. A bigger review.
     - Benefit: one tested implementation. Upstream's usual preference.
  2. **An arm32-only copy, calls only**
     - Cost: two versions of the same logic to keep in step.
     - Benefit: no aarch64 churn. Smaller.
- **Recommendation:** Alternative 1.
- **Consequences:** the aarch64 commit must keep aarch64 output
  byte-identical. Its snapshots prove that.

### D4. When?

- **Status:** Accepted (2026-12-21): alternative 2; done, in the arm32 PR
- **Context:** the arm32 PR is large and in its final test round.
- **Alternatives:**
  1. **A follow-up PR after the arm32 PR lands**
     - Cost: the limit ships for a while.
     - Benefit: no new risk in the arm32 PR.
  2. **Inside the arm32 PR**
     - Cost: a larger PR, another full test round.
     - Benefit: no limit at all at release.
- **Recommendation:** was alternative 1. The owner chose alternative 2:
  the arm32 PR should not ship with the limit.
- **Consequences:** the arm32 PR grows, and its final test round waits
  for this work. design.md describes the islands instead of calling the
  limit temporary.

## Risks

### R1. A veneer clobbers a live r12

- **Likelihood:** Low
- **Impact:** High
- **How we'd notice:** a reduced-reach test that calls with live values
  across a veneered call; a run of the big program.
- **Mitigation:** r12 is never allocated (design.md "arm32 Code
  Generation"). But argument setup and the frame-replacing tail call use
  it as scratch, so check that no value is live in r12 at any `bl`.
- **If it happens:** treat it as an invariant breach in the allocator.

### R2. Output well under 32 MiB changes

- **Likelihood:** Low
- **Impact:** Medium
- **How we'd notice:** arm32 snapshots and the code-identity tests.
- **Mitigation:** emit an island only when a site is about to leave reach.
- **If it happens:** fix the decision; never update snapshots for it.

### R3. In-process stubs still out of reach

- **Likelihood:** Medium
- **Impact:** Medium
- **How we'd notice:** the `HostSplice` stub test, rewritten for code over
  the reach.
- **Mitigation:** calls to compiler functions take `extern_call` veneers
  like aarch64's, which reach the stubs from anywhere.
- **If it happens:** keep the `placeStubs` refusal until it is covered.
- **Outcome:** in-process code calls the compiler through stubs that the
  bookkeeping keeps in reach. The `placeStubs` refusal is gone
  (`ecdfa81df8`).

## Testing

From the repository root:

```sh
zig build run-test-zig -- --test-filter "island"
zig build run-test-zig -- --test-filter "CodeTooLarge"
zig build run-check-snapshots
```

- Unit tests lower the reach, as aarch64's do, so a few KiB of code
  exercise veneers: open sites, a known far target, an excerpt placed past
  the reach, a call into a stub.
- The filler tests flip: `NativeProcCompiler.zig:658` builds a buffer over
  `code_limit`. The single-procedure jump test stays. The CLI test
  that builds a real program over the limit flips too: the build must
  then succeed.
- design.md "arm32 Limits" is rewritten: the islands become a description
  of what is there, not of what is missing.
- A real program: the generated `big.roc` above, built with
  `--target=arm32musl --opt=dev` and run under `qemu-arm`. Its output
  must match the `x64musl` build of the same file. Add it to the arm32
  cross-compile lane, since it is slow to build.
  - As built: a CLI test builds a program of about 37 MB of code and
    runs it on an arm32 host, or under `qemu-arm-static` where
    installed. It checks how many of its functions ran, not a match
    with `x64musl` (`46be178584`).
  - A second CLI test lowers the reach with
    `ROC_ARM32_BRANCH_REACH_BYTES` and checks an island comes in time
    for a call at the start of a large function (`481494b4e7`).
- Full `zig build minici` before the PR.

## Recommendation

- D1: branch islands at the same places as aarch64's, for calls only.
- D2: 12-byte `movw ip` / `movt ip` / `add pc, pc, ip` veneers.
- D3: a shared branch-site module, aarch64 moved onto it first.
- D4: in the arm32 PR (the owner's choice; this RFC had recommended a
  follow-up).

Commits:

1. Move aarch64's ISA-neutral branch-site bookkeeping into a shared
   module. No output change.
2. Track arm32 call sites and emit islands with veneers. Tests at a
   lowered reach.
3. Give far linked calls and in-process calls `movw`/`movt` stubs. Relax
   `HostSplice.placeStubs`.
4. Drop the whole-code checks in `NativeProcCompiler.run` and composition.
   Narrow `CodeTooLarge` and its messages to one procedure over 32 MiB.
5. Add the generated big program to the arm32 cross-compile lane.

As built, in the arm32 PR:

1. `61bfe08541`
2. and 3. `ecdfa81df8`
4. `513e7d4237`
5. `46be178584`, as a CLI test rather than a cross-compile lane step.
6. Follow-up fixes: `7bd3c41f23` (lints) and `481494b4e7` (an island
   placed too late for an excerpt's early calls, on arm32 and aarch64).
