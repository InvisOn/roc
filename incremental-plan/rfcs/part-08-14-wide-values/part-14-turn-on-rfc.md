# Part 14: turn arm32 on

- **Now (2026-12-22):**
  - Implemented. It ships in the single arm32 PR: rebased tip
    `831cf1bfae` (local branch `arm32-r7-fix`), for fork branch
    `arm32-ARMv7-A`. That is fork PR 79 and upstream draft PR 14096.
  - The PR is 150 commits on upstream `c77e6c6827`.
  - The PR is dev backend only. On arm32, `roc build` uses `dev` by
    default, and `--opt=size`, `--opt=speed` and `--fuzz` are refused.
    LLVM support for arm32 is the follow-up branch `arm32-llvm-follow-up`.
  - Fork PR 26 and its restacks 47 and 68 are superseded by PR 79. The
    branches, worktrees and hashes below are from the first stack.
  - Part numbers here are from before 2026-12-06. The old 16 is now 16, 17
    and 19 (arm32 as host), the old 17 is 18 (SIMD), and the old 18 is 20
    (docs). Text dated 2026-12-06 or later uses today's numbers.
- **Status:** Accepted (2026-12-05). D1 to D5 decided (2026-12-05).
- **Scope:** Step
- **Plan row:** 14, turn arm32 on
- **Branch:** `arm32/turn-on`
- **Fork PR:** 26, on top of part 13's PR 25.
- **Parent:** `wide-values-rfc.md`
- **Base:** part 13's head, `a1b932e888`

## Abstract

Part 14 writes the last arm32 arms of the driver, makes a target select
arm32, and proves whole procedures right by linking them and running them
under qemu. It needs five decisions: how a program that uses SIMD is
refused (D1), how code past A32's ±32 MiB branch reach is refused (D2),
how a `switch` on a value wider than a word compares (D3), what the
linked tests look like (D4), and whether part 14 is split (D5). The
recommended answers are a LIR check before code generation (D1), a size
check before patching (D2), a pair compare as in the reference (D3), one
`ci/` tool that builds LIR procedures, links them with a C host and runs
them under qemu (D4), and one part with three commits (D5). x86_64 and
AArch64 output must not change. The relative oracle shows that for each
commit.

Line numbers are for `a1b932e888`. `part-14-probe.md` has the probe that
found most of the problems below.

## Problem

1. **15 arms outside SIMD are compile errors.** `compileProcSpec` has 8,
   `generateCAbiCall` 2, and `compileAllProcSpecs` (line 21146),
   `compileProcSpecsInOrder` (26638), `codeRefEdges` (26225),
   `emitRelocatableExpectSite` (24648) and `generateStmt` (23252) have
   1 each.
2. **25 SIMD arms are compile errors, and 51 functions do not compile
   for arm32.** They call x86_64 or AArch64 emitters that arm32 lacks
   (`simdTwoReg`, `movdqaRegReg`, `vexRegRegReg` and others) or use
   64-bit widths. `generateLowLevel` picks the operation at run time, so
   every arm32 build compiles them (wide-values D5).
3. **`generateStmt` compares 8-byte values in one register, and no
   compile error marked it.** 10 uses of `scalar_width` in 4 places: the
   two `switch_stmt` compares of a branch value (lines 23652 and 23867)
   and the masks of `switch_initialized_payload` (23691 to 23696) and
   `decref_if_initialized` (23768 to 23773). A U64 condition needs both
   words on arm32. `generateStmt` was never compiled for arm32 before,
   so the width names had not fired (wide-values R3).
4. **`generateCAbiCall` names AArch64's `XR` register** under a run-time
   flag (line 16799). arm32 needs the flag false at compile time, and
   its own answer for an indirect result: AAPCS32 passes that pointer in
   r0.
5. **No target selects arm32.** `isaOfCpuArch` (`isa.zig` line 42) maps
   `.arm` to null, so `abiOfOrNull` never returns `.arm32_aapcs_vfp`.
   Three `ObjectFileCompiler` switches (lines 351, 381 and 1917) and a
   test in `isa.zig` (157) mark that ABI `unreachable`.
6. **The tail-call exit is not finished.** Part 13's
   `emitArm32TailExit` calls a restore routine with `bl 0`, recorded in
   `tail_exit_patches`. `compileProcSpec` must emit that routine once
   after the body (restore r4 to r10, then `bx lr`) and patch each `bl`.
7. **Two user-facing errors are owed.** A program that uses SIMD must
   get a clear error, not a crash (wide-values D5, N-126). Code past
   ±32 MiB must be reported (E-21, N-51). Today such a branch is an
   `invariant` in `arm32.CodeGen` (line 423), which is right only if
   nothing reaches it.
8. **No whole procedure has run.** Byte tests show each sequence, not
   that a procedure works. Wide-values D4 requires linked tests under
   qemu before a target selects arm32.

9. **Code references between units have no arm32 kinds.** A dev build
   composes the program from units, the Builtin unit included, and
   `UnitImage.zig` resolves each reference by its kind. Its kinds are
   x86_64's `pc32` and AArch64's `branch26`, `page21`, `pageoff12` and
   `pc_sequence`. arm32's `bl` (imm24) and its `movw`/`movt`/`add pc`
   address sequence have none, so `codeRefEdges` needs two new kinds
   with `applySite` support and tests. The probe could not see this,
   because `codeRefEdges` was stubbed.

### Breakages you can run

At `a1b932e888`, after `zig build roc`, with a `hello.roc` that calls
`echo!`:

    ./zig-out/bin/roc build --target=arm32musl --opt=dev hello.roc

Run on 2026-12-05. The same file builds and prints "Hello, World!" for
the machine's own target. For arm32 the CLI stops before the backend:

    ── ✗ unsupported target ──────────────────────────────────────

    The platform at .../.roc_echo_platform/main.roc does not support
    the arm32musl target.

    Supported targets:
      - x64musl
      - arm64musl
      ...

No platform in the repository lists `arm32musl`, so `roc build` cannot
reach the backend until part 15 adds the targets. Behind that check, the
CLI would stop at `src/cli/main.zig` line 12435 with "The native object
backend does not support the 'arm' architecture." (from reading the code).
Part 14's linked tests therefore drive `ObjectFileCompiler` directly (D4).

## What this enables

- **Follows directly:** part 15 adds the `arm32musl` and `arm32linux`
  platforms, runtime files and the CI qemu lane. Part 16 runs the eval
  corpus on arm32. Part 17 replaces D1's error with NEON code.
- **Follows directly:** the linked-test tool runs every C-call shape that
  part 7's shape tests describe, through generated code.
- **Possible later, not planned:** the same tool could run AArch64
  procedures under `qemu-aarch64` on an x86_64 machine.

## Background

- **Probe.** `part-14-probe.md` compiled the whole driver for arm32 with
  the unwritten arms stubbed, and then the whole compiler with arm32
  turned on. Both built. Run time was not probed: the stubs panic.
- **Frames.** Part 13's `emitArm32Prologue` and `arm32FrameLocals` serve
  the root frame, the reference-count helpers and the entry wrapper.
  `compileProcSpec` is the fourth user. `DeferredFrameBuilder` already
  has the arm32 epilogue and the restore of r4 to r10.
- **Code references.** Part 8's D5 chose no arm32 veneers. Addresses are
  `movw`/`movt`/`add rd, pc, rd` (`pcRelAddress`). Calls are `bl`.
- **Link smoke.** `ci/arm32_link_smoke.zig` (part 5) builds an arm32
  object with the encoder and `ElfWriter`, links it with a C `main`
  through `zig cc -target arm-linux-musleabihf`, and reads the result
  back. It does not run it; since 2026-12-12 the linked tests do (D4).
  `qemu-arm-static` is installed on the build machine.
- **The reference** (`e0fa273ebf`) has `emitSwitchCondCompare`, a pair
  compare for a condition wider than the word.

## Discussion

- **Acceptable upstream:** as if a maintainer wrote it, in upstream's
  current style, each commit building alone, no reference leftovers.
- **AGENTS.md:** no fallbacks. A SIMD program and an oversized program are
  user-facing failures, so they are reported, never asserted. Once an
  earlier stage has refused them, the driver may treat them as
  invariants.
- **Output unchanged** for x86_64 and AArch64, shown by the relative
  oracle per commit.
- **No new environment variable** that a release compiler reads.
- **Plan order:** platforms and CI are part 15, the eval corpus part 16,
  SIMD part 17.

### Alternatives considered

- **Port AArch64's veneers for far branches.** Rejected because E-21 and
  part 8's D5 chose to report the limit, and no program needs 32 MiB yet.
- **Land part 17's SIMD first.** Rejected by wide-values D5: it changes
  Q-5 and delays the first programs.

## Decisions

### D1. How a program that uses SIMD is refused on arm32

- **Status:** Accepted (2026-12-05, alternative 4, replacing alternative 1)
- **Context:** vector layouts are always in the layout store (they are
  primitives), so the store alone cannot tell. A vector reaches the
  driver through a local's layout, possibly nested in a struct or tag
  union, or through a SIMD low-level operation. Problem 2 means the SIMD
  functions must also stay out of the arm32 build.
- **Alternatives:**
  1. **A LIR check before code generation.** For an arm32 target,
     `ObjectFileCompiler` walks the procedures it will compile and
     returns a new `CompilationError.UnsupportedSimd` if any local's
     layout is or contains a vector. The CLI prints it. In the driver,
     each SIMD function starts `if (comptime isa == .arm32) unreachable`
     with a reason naming the check. Implications: one walk, one error,
     one comptime line in each of the 51 functions (or fewer, at their
     entry points). Part 17 deletes it all.
  2. **An error from each SIMD site.** Each SIMD function returns a new
     error. Implications: the driver's error set is `Allocator.Error`
     today, so every caller up to `compileAllProcSpecs` changes type, on
     every target.
  3. **Check SIMD operations only.** Implications: misses a vector that
     is only copied, passed or returned (N-126).
  4. **Refuse when the composed program reaches a SIMD procedure.** On
     arm32, a procedure with a local that is or holds a vector compiles
     to a trap, and its excerpt is marked `holds_vector`, which unit
     pieces encode. `composeObject` already keeps only what the roots
     reach; when that includes a marked excerpt, it returns
     `CompilationError.UnsupportedSimd`. The comptime guard of
     alternative 1 stays. Implications: exact, `Str.from_utf16` included;
     the unit pieces format changes (version 9).
  5. **A crash body.** Each such procedure crashes at run time with a
     message. Implications: about 60 lines, but the refusal comes at run
     time, so a program calling `Str.from_utf16` builds and then crashes.
  6. **Write SIMD for arm32 now.** Implications: part 17's work, pulled
     into part 14.
- **Recommendation:** Alternative 4.
- **Why alternative 1 was replaced:** found while writing it. The Builtin
  unit is built for the target with every procedure kept, the SIMD types'
  procedures among them, so alternative 1's walk would refuse every
  program. And `Str.from_utf16` and `Str.from_utf32` use `U16x8` and
  `U32x4` inside, with no vector in their signatures, so a walk over the
  program's own code would miss them.
- **Consequences:** the walk covers nested layouts. All SIMD arms of
  `generateLowLevel` move to one function behind one comptime guard,
  which proves that none of them is compiled for arm32. The rule is
  written in design.md, "arm32 Limits".
- **The whole-program compile (decided 2026-12-05, 2a).** A dev build
  with `--specialization-strategy=lss` uses `compileToObjectFile`, not
  composition. That path already keeps only what the roots reach, with
  the same `retainReachable` and `arrange`, so the same
  `checkArm32Program` runs on its kept code. A compile that captures
  every procedure refuses nothing, as a library unit's pieces refuse
  nothing. Routing it through pieces was set aside: the pieces take
  ownership of the static data, and five of its options have no pieces
  counterpart.
- **Later parts:** the code generators that run on the compiler's own
  machine (compile-time evaluation, eval, glue) do not set
  `vector_procs`. `host_lir_codegen_available` is false on 32-bit ARM
  today; part 16, which runs on arm32, must set it there. Unit images do
  not carry `holds_vector`, and their fast link skips composition; arm32
  has no unit images (`imageKind` is `.none`), and any part that gives
  it some must carry the mark.
- **Changed since (2026-12-21):** part 18 lowered SIMD and removed this
  refusal. `UnsupportedSimd` and `vector_procs` no longer exist.

### D2. How code past A32's ±32 MiB is refused

- **Status:** Accepted (2026-12-05, alternative 1)
- **Context:** `b` and `bl` reach ±32 MiB. Calls to the host and to
  linked builtins go through the linker, which can add range thunks.
  Internal branches and calls, including calls between the units a
  program is composed from (`Composition.zig`), are patched by the
  driver, and an out-of-range one is an `invariant`.
- **Alternatives:**
  1. **A size check before patching.** If the composed program's code
     (every unit, the Builtin unit included) is larger than 32 MiB,
     `composeObject` returns a new `CompilationError.CodeTooLarge` before
     any internal branch is patched. Every internal branch is then in reach, so the invariant
     holds. Implications: a few lines and one test. It refuses a large
     program whose branches would all have fit, which no program comes
     near today.
  2. **Check each branch when patching.** Implications: exact, but
     `patchJump` and `patchCall` return `Allocator.Error!void`, so the
     error spreads through shared code.
- **Recommendation:** Alternative 1.
- **Consequences:** the limit is stated in one place, with its reason.
  Veneers can replace it later without changing callers. While writing
  it, the limit became exact: 32 MiB - 4 bytes (`arm32_code_limit`), the
  largest code whose farthest backward branch, from its last word to its
  first, still reaches. Composition adds no padding between excerpts on
  arm32, so the reached excerpts' sizes add up to the code size.
- **A unit's own compile (found in review, 2026-12-05, alternative A).**
  `compileToPieces` and the whole-program path's first code generator
  compile a unit's procedures into one buffer and patch the calls between
  them there, before any composition. A unit over the limit would hit the
  `branchOffset` invariant first, so the unit compile checks its own size
  too and returns `CodeTooLarge`.
- **Entrypoint wrappers (found in the commit review, 2026-12-05).** The
  whole-program compile and a unit's own compile add their entrypoint
  wrappers after the checked code, and each wrapper's call to its
  procedure is encoded at once. So the wrapper checks that its call
  reaches, before encoding it and again after its prologue moves it
  (`LirCodeGen.EntrypointError`), and both compiles check the size again
  after the last wrapper. Composition's wrappers are excerpts, so its one
  sum counts them. The size check also runs when every procedure is
  kept; only the vector refusal is skipped then, and in a composition
  with no roots.
- **Changed since (2026-12-22):**
  - The whole-program limit is gone. A call that does not reach goes
    through a veneer in a branch island, as on aarch64 (design.md "arm32
    Limits").
  - `CodeTooLarge` now means only a jump inside one procedure of about
    32 MiB (`CodeGen.patchJump` in `src/backend/dev/arm32/CodeGen.zig`).
  - The CLI, `roc test`, the REPL, glue and compile-time evaluation all
    report it as a function that is too large (`src/cli/main.zig`).

### D3. How a `switch` compares a condition wider than a word

- **Status:** Accepted (2026-12-05, alternative 1)
- **Context:** problem 3. A switch on a `U64` or `I64` has 8-byte
  conditions and branch values. The conditions of the two `initialized`
  statements are tested under a 64-bit mask. Which layouts LIR gives
  those conditions is checked while writing.
- **Alternatives:**
  1. **A pair compare, as the reference does.** One helper,
     `emitSwitchCondCompare`: on a 4-byte word, when the condition's
     layout is wider than the word, compare the low words, then the high
     words only if those were equal (`cmpeq`). Otherwise the one-register
     compare as today. The masks follow what that check finds. Implications: about 40 lines with tests. 64-bit
     code takes the existing path.
  2. **Ask LIR to split wide switches.** Implications: a change to an
     earlier stage for one backend, against the plan's order.
- **Recommendation:** Alternative 1.
- **Consequences:** both switch sites call one helper,
  `emitSwitchCondCompare`, so they cannot differ. The masks get a second
  helper used by both `initialized` statements: when the condition fits
  one word, or the mask's high half is zero, it ANDs and compares the low
  word; otherwise both words, with `cmp` then `cmpeq`. The mask is known
  while compiling, so this follows it exactly. A LIR test already uses a
  `U64` condition with mask 8 (`tag_case_fusion.zig` line 1848). Byte
  tests cover a 4-byte condition, and an 8-byte one with a low and with
  a high mask. 64-bit targets keep today's bytes.
- **Change (2026-12-05, commit review):** a pair's low word is also
  skipped when only the high word has mask bits, and its high compare is
  then unconditional. The unit image kinds for arm32 references and the
  format bump are left for the part that builds arm32 unit images, since
  no path reaches them now (saved as `arm32-unit-image-kinds.patch`).

### D4. What the linked tests look like

- **Status:** Accepted (2026-12-05, alternative 1)
- **Context:** wide-values D4 chose linked tests under qemu, a required
  local check in part 14 and CI in part 15.
- **Alternatives:**
  1. **One `ci/arm32_linked_tests.zig` tool.** It builds LIR procedures
     with the store's test helpers, compiles them through
     `ObjectFileCompiler` for `arm32musl`, links them with a C host
     through `zig cc`, and runs the executable under `qemu-arm-static`.
     The C host calls each procedure and compares results with C. A
     build step, `run-check-arm32-linked`, runs it, and fails with a
     clear message when qemu is missing. It stays out of minici and the
     check list until part 15 adds the qemu lane, so CI machines without
     qemu stay green. Implications: a new tool of about the link smoke's
     size, plus its cases.
  2. **Extend `arm32_link_smoke.zig`.** Implications: one tool, but it
     mixes an encoder and relocation check with running programs.
  3. **Zig tests that run qemu.** Implications: the unit test step would
     need qemu on every machine.
- **Recommendation:** Alternative 1.
- **Consequences:** the cases cover each row of part 8's step 6 table,
  the C-call shapes, tail calls with and without stack arguments, a
  dynamic region, and 8-byte switches.
- **Change (2026-12-05): cases are small Roc programs.** The table's rows
  are lists, strings, boxes, closures and slices, which need a RocOps and
  the builtins; hand-built LIR for them would pass 1,500 lines. The tool
  checks and lowers each case with the eval helpers for `arm32musl`,
  compiles it with `ObjectFileCompiler`, links it with a C host (its
  RocOps) and an arm32 builtins object, runs it under qemu and compares
  its output. A hand-built LIR case is added only for a shape Roc source
  cannot force. The linked tests stay in commit 3 (D5), past 900 lines.
- **First result (2026-12-05):** 29 cases, all passing. They found one
  bug: `List.map`'s list operations loaded their checked U64 index into
  one 4-byte register. They now read its low word, as `list_get_unsafe`
  already did.
- **Change (2026-12-12): the linked tests also run the link smoke
  program.**
  - `run-check-arm32-linked` runs the executable that
    `ci/arm32_link_smoke.zig` linked, whatever the filter.
  - It runs under `qemu-arm-static -cpu cortex-a9`, like the cases.
  - It must exit 0 and print exactly the smoke message, then
    `roc_link_smoke returned 42` (the smoke tool's `expected_stdout`).
- **Changed since (2026-12-22):**
  - The linked cases are written as expressions only (part 20), so they run
    on arm32.
  - `zig build build-arm32-linked` keeps the executables for running on
    hardware.
  - `run-check-arm32-linked` is in MiniCI now. It runs on every pull
    request, in the `linux-arm32` shard.

### D5. Whether part 14 is split

- **Status:** Accepted (2026-12-05, alternative 1)
- **Context:** an estimate from the probe: the arms, switch compares and
  target switch about 300 lines with tests, the arm32 reference kinds
  (problem 9) 150 to 250, D1 and D2 about 200, the linked tests 600 to
  900. That is about 1,300 to 1,600. Part 13 was 1,283.
- **Alternatives:**
  1. **One part, three commits:** (1) the remaining arms, the arm32
     reference kinds, the tail-exit routine and the switch compares; (2) D1 and D2; (3) the linked tests
     and the target switch. Implications: arm32 turns on in the commit
     that proves it.
  2. **Two parts: driver, then turn-on.** Implications: smaller PRs, one
     more branch and oracle run.
- **Recommendation:** Alternative 1, measured again after commit 1.
- **Consequences:** if the linked tests grow past about 900 lines,
  revisit this before commit 3.
- **Change (2026-12-05):** commits 1 and 2 are swapped, so D1 and D2
  come first. `compileProcSpec` reaches the SIMD code, so the arms could
  not be compiled for arm32, or tested, until D1's guard landed.

## Risks

- **R1. The linked tests find bugs in parts 8 to 13.** Likely. Fix each
  in the part that owns the code, or here with a note if that part is
  merged.
- **R2. qemu differs from hardware.** Possible, for alignment and
  floating point. Hardware runs need the owner's OK.
- **R3. Something reaches a stubbed path that the probe could not see.**
  The full driver build after commit 1 shows it.

## Testing

- **Each commit:** the check list (with `git add -N` first), `zig fmt
  --check ci build.zig src`, the `source` shard, and the relative oracle.
- **Byte tests:** the tail-exit routine and its patch, each new arm, the
  switch helper with 4- and 8-byte conditions.
- **Error tests:** a program returning a vector gets D1's error; an
  oversized object gets D2's.
- **Linked tests (D4):** run locally, required before the PR.
- **PR head:** the `linux-core` shard.

## Outcome

Pushed as `arm32/turn-on` (160d3be284) and opened as fork PR 26 on
2026-12-05, stacked on part 13. Two review agents checked commits 1 and 2; their notes are
`part-14-review-commit-1.md` and `part-14-review-commit-2.md`. Every
recommended fix was taken: the wrapper reach check (D2), the size check
on every path, no vector refusal without roots, the trap described only
from commit 2, the vector mark kept on re-extraction, byte tests for the
trap, masked compares and C ABI calls, and exhaustive ISA switches in
every arm32 helper, including the three part 13 added.

A final review of the three commits (2026-12-05) found no correctness
bug. Two wording and layout fixes were taken: commit 1 no longer
mentions traps, which arrive in commit 2, and `hotReloadCapturePrefix`
moved below the declarations in `src/backend/dev/mod.zig`. One item is
left for the testing plan: the two-word masked compare
(`emitMaskedCondCompare` on a pair) has exact byte tests but no linked
case, because no Roc program known yet reaches it.
