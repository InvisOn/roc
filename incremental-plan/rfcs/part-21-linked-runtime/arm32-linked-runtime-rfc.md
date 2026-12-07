# Make the arm32 linked tests run their code on arm32

- **Status:** Draft
- **Scope:** Branch
- **Plan row:** 21 linked runtime (done after 19, before 20)
- **Branch:** `arm32/linked-runtime` (not yet created)
- **Fork PR:** not yet
- **Parent:** none
- **Base:** part 19's head (`arm32/switch`, not yet committed)
- **Head:** not yet

## Abstract

The arm32 linked tests (`ci/arm32_linked_tests.zig`) say they run small
Roc programs that the arm32 dev backend compiled. Most of them do not:
the harness checks each case with compile-time evaluation on, so a
constant `main` is computed on the x86_64 host, and the arm32 object only
prints the stored value. This part makes every case depend on a value the
C host passes in at run time, and makes the harness prove it by running
each case with two inputs. The one decision (D1) is how to stop the
folding; the recommendation is an input the case must use.

## Problem

- Each case is checked and lowered on the host with
  `compileInspectedProgramForTargetWithBuiltin`.
- That runs compile-time evaluation. A top-level `main` that is a
  constant is a compile-time root, so its value is computed there.
- The arm32 object then holds the value as static data, and
  `roc_linked_case` only inspects and prints it.
- So the procedures a case is named after are often not even compiled
  for arm32, let alone run.
- Parts 15 to 18 counted these cases as arm32 coverage.

### Breakages you can run

Found in part 19 (worktree `.workspaces/arm32-p19-switch`).

1. The tail-call case ("tail calls run in constant stack"):
   - Its object's `.rodata` holds `0x746a5a2920`, which is
     500000500000, the expected answer.
   - Its code has no loop count of 1,000,000.
   - No tail call runs on arm32.
2. A string-capture probe added in part 19:
   - Its `.rodata` holds four empty small strings: the folded result,
     computed on x86_64 while an x86_64-only bug was live.
   - Its object has no string-match code at all (no compares with the
     pattern's characters).
   - The arm32 "failures" it showed were x86_64 results.

How to look:

    cd <work directory the harness was given>
    arm-linux-gnueabihf-objdump -s -j .rodata caseNN-lss.o
    arm-linux-gnueabihf-objdump -d caseNN-lss.o | grep -E '\bbl\b'

## What this enables

- Follows directly: the linked tests test what their names say, on the
  arm32 CPU floor, in the optional arm32 CI lane.
- Follows directly: older arm32 bugs the folding hid come out now,
  before the upstream review, not after.
- Possible later, not planned: the same input trick for other
  cross-target harnesses that check on the host.

## Background

- Compile-time evaluation: design.md "Compile-Time Evaluation". Every
  `compile_time_*` root is evaluated by the compiler; a constant `main`
  is one.
- Hoisting: compile-time evaluation also hoists constant subexpressions
  out of function bodies ("selected hoisted constants"). So wrapping a
  case in a lambda is not enough: a body that does not use the input
  can still be computed ahead.
- What runs arm32 code today: the SIMD corpus and
  `test/fx/abi_call_shapes.roc` (`roc build` with an effectful `main!`),
  and from part 19 on the eval corpus on an arm32 host.

## Discussion

- Acceptable upstream: a test-harness change only; no compiler change
  and no test-only switch in the compiler.
- AGENTS.md: no workarounds or heuristics. The harness must prove each
  case runs, not assume it.
- Output unchanged: the compiler's output does not change.
- Review size: 33 cases are rewritten; each stays a few lines.

### Alternatives considered

- A harness option that turns compile-time evaluation off for `main`.
  Rejected because: it needs a test-only switch in the compiler
  pipeline, and the code under test would then differ from what users
  run.
- Wrapping each case as `main = |_| <expr>`. Rejected because: hoisting
  can still compute a body that ignores the input.

## Decisions

### D1. How to stop a case from being computed on the host

1. **An input the case must use, plus a two-input check (recommended)**
   - What: `main` takes a `U64` the C host reads from its command line.
     Each case uses it, for example `n + 41` instead of `42`. The harness
     runs each executable twice, with two inputs, and expects two
     different results, both checked.
   - Cost: 33 cases rewritten by hand; the C host and the harness change
     (about 100 lines in all).
   - Benefit: a case whose value is computed ahead fails the two-input
     check, so the harness proves every case runs on arm32, now and
     later.
2. **Move the cases to fx platform apps with an effectful `main!`**
   - What: each case becomes a `test/fx` app, built with `roc build
     --opt=dev --target=arm32musl` and run under qemu.
   - Cost: 33 new files and specs; slower (a full `roc build` each).
   - Benefit: the exact path users take. But nothing stops a pure helper
     from being hoisted, so it still needs inputs to be sure.
3. **Input only, no two-input check**
   - Cost: less harness code.
   - Benefit: none over 1 that is worth it: a later case written without
     using the input would silently be folded again.

## Risks

### R1. The rewrite uncovers older arm32 bugs

- Likely, since most cases never ran on arm32.
- Each gets its own fix commit before the harness commit, as part 19
  did with its two codegen fixes.

### R2. A case cannot use the input without changing what it tests

- For example, a literal of a given width. The input can feed a branch
  or an index instead, and the literal stays.

## Testing

- `zig build run-check-arm32-linked`: every case passes with both inputs.
- For each case, the object no longer holds the expected value as
  static data (spot-checked with `objdump` for 3 cases).
- Deliberately folding one case (ignoring the input) makes the
  two-input check fail.

## Recommendation

- D1: option 1.
- Commits:
  1. one fix commit per older arm32 bug the rewrite uncovers
  2. Run each arm32 linked test case on an input from the host
