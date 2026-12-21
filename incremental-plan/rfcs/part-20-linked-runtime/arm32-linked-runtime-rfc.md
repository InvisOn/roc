# Make the two module cases of the arm32 linked tests run on arm32

- **Now (2026-12-22):**
  - Implemented. It ships in the single arm32 PR: rebased tip
    `831cf1bfae` (local branch `arm32-r7-fix`), for fork branch
    `arm32-ARMv7-A`. That is fork PR 79 and upstream draft PR 14096.
  - The PR is 150 commits on upstream `c77e6c6827`.
  - The PR is dev backend only. On arm32, `roc build` uses `dev` by
    default, and `--opt=size`, `--opt=speed` and `--fuzz` are refused.
    LLVM support for arm32 is the follow-up branch `arm32-llvm-follow-up`.
  - Fork PR 34 and its restacks 54 and 75 are superseded by PR 79. The
    branches, worktrees and hashes below are from the first stack.
- **Status:** Done (2026-12-08; see "Outcome")
- **Scope:** Branch
- **Plan row:** 20 (folded into part 20: docs and the required lane)
- **Branch:** part 20's branch, `arm32/docs`
- **Fork PR:** 34
- **Parent:** none
- **Base:** part 19's head (`arm32/switch`, `76fa8b345d`)
- **Head:** `05951a6a30`

## Abstract

The arm32 linked tests (`ci/arm32_linked_tests.zig`) run small Roc
programs that the arm32 dev backend compiled. 31 of the 33 cases are
expressions, and they do run on arm32. The other 2 are module cases: the
harness checks each case with compile-time evaluation on, so their
constant `main` is computed on the x86_64 host, and the arm32 object only
prints the stored value. This part makes those 2 run on arm32, and stops
a later module case from being folded unnoticed. The one decision (D1) is
how; the recommendation is to write the 2 as expressions and have the
harness refuse a module case.

## Problem

- Each case is checked and lowered on the host with
  `compileInspectedProgramForTargetWithBuiltin`.
- That runs compile-time evaluation. A top-level `main` that is a
  constant is a compile-time root, so its value is computed there.
- The arm32 object then holds the value as static data, and
  `roc_linked_case` only inspects and prints it.
- An expression case is not a compile-time root, so it runs on arm32.
  Part 18 knew this and wrote its SIMD cases as expressions.
- The 2 module cases are "a switch on a U64 compares both words" and
  "tail calls run in constant stack". Parts 15 to 17 counted them as
  arm32 coverage.

### Breakages you can run

Found in part 19 (worktree `.workspaces/arm32-p19-switch`).

1. The tail-call case ("tail calls run in constant stack"):
   - Its object's `.rodata` holds `0x746a5a2920`, which is
     500000500000, the expected answer.
   - Its code has no loop count of 1,000,000.
   - No tail call runs on arm32.
2. A string-capture probe tried in part 19 (a module case, since
   removed):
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

- Follows directly: the U64 switch and tail calls run on the arm32 CPU
  floor in the optional arm32 CI lane.
- Follows directly: a later case cannot be folded on the host unnoticed.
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

- Acceptable upstream: a test-harness change only; no compiler change.
- AGENTS.md: no workarounds. The harness must refuse what it cannot
  test, not assume.
- Output unchanged: the compiler's output does not change.
- Review size: 2 cases rewritten, a few lines in the harness.

### Alternatives considered

- A harness option that turns compile-time evaluation off for `main`.
  Rejected because: it needs a test-only switch in the compiler
  pipeline, and the code under test would then differ from what users
  run.

## Decisions

### D1. How to make the 2 module cases run on arm32

1. **Write them as expressions, and have the harness refuse a module
   case (recommended)**
   - What: each becomes a block expression that defines its functions
     and calls them, as part 18's SIMD cases do. The `kind` field and
     the module path go away, so a module case cannot be added again.
   - Cost: about 30 lines; check the 2 objects with `objdump`.
   - Benefit: the same harness shape for every case; nothing left that
     can be folded.
2. **Write them as expressions, keep module cases allowed**
   - Cost: a few lines less.
   - Benefit: none worth it: the next module case would be folded
     again unnoticed.
3. **Give `main` an input from the C host, checked with two inputs**
   - Cost: about 100 lines; every case changes.
   - Benefit: also proves the expression cases run, which they already
     do (checked by disassembly in parts 18 and 19).

## Risks

### R1. The 2 cases uncover older arm32 bugs

- Possible: the U64 switch and tail calls never ran on arm32.
- Each gets its own fix commit before the harness commit, as part 19
  did with its two codegen fixes.

### R2. Compile-time evaluation hoists part of an expression

- A constant subexpression can still be computed ahead.
- The `objdump` check of both objects shows whether the switch and the
  loop are in the code.

## Testing

- `zig build run-check-arm32-linked`: all 33 cases pass.
- The 2 objects: the U64 switch's compares and the tail-call loop are
  in the code, and `.rodata` does not hold the answers.

## Recommendation

- D1: option 1.
- Commits, in part 20, before the commit that makes the lane required:
  1. one fix commit per older arm32 bug the rewrite uncovers
  2. Run the arm32 linked tests' module cases as expressions

## Outcome (2026-12-08)

- Both cases are expressions, and the `kind` field is gone.
- The tail-call case keeps only `count_down`: local definitions are
  sequential, so `is_even` and `is_odd` cannot call each other inside an
  expression. The owner chose to drop that half. The eval corpus's "issue
  12029" test covers tail calls between functions, more widely, and runs
  natively on an arm32 host since part 19.
- `objdump`: the switch compares the low and then the high word; the tail
  call loops with a back-branch; neither object holds an answer.
