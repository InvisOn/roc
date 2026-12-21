# Part 20: arm32 docs and the required lane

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
- **Plan row:** 20
- **Branch:** `arm32/docs`, on part 19's `arm32/switch`
  (`76fa8b345d`)
- **Status:** decided 2026-12-08: D1 option 1, D2 option 1. The
  linked-test fix is decided
  (`rfcs/part-20-linked-runtime/arm32-linked-runtime-rfc.md`, D1 option 1).

## Summary

Part 20 is the last part. It documents the arm32 dev backend for upstream,
makes the arm32 linked tests' 2 module cases run on arm32, and makes the
arm32 CI lanes fail the build like every other lane.

## What exists today

- **Upstream's convention:** one design reference, `design.md` (AGENTS.md
  says to read it before any change). No backend has its own design file.
  `src/backend/README.md` (65 lines) and `src/backend/llvm/README.md` (306
  lines) are how-to guides.
- **`design.md` on arm32 now:** the "arm32 Limits" section (parts 13 and
  19), a few lines in "Dev Backend Instruction Sets", and two stale lines:
  - "`arm32` is in this state" (about an instruction set the driver
    cannot compile for yet)
  - "AAPCS32 with VFP on 32-bit ARM, which no target selects yet"
- **The reference's docs:** `src/backend/dev/arm32/DESIGN.md` (791 lines),
  `GUIDE.md` (354) and `TOOLS.md` (259).
  - They are written around the reference's work plan: Track A, J1d, A2
    and so on.
  - About half of `TOOLS.md` describes tools that were not ported (the
    Python oracles, `elf32_reader.py`, `ssh_cross_runner.sh`, the code
    hashes).
  - The lasting content: the CPU floor, A32 only, the register roles,
    wide values in pairs and four words, `__aeabi` division, ELF32 with
    REL, NEON on ARMv7, how correctness is tested, and A32 encoding facts
    that bit.
- **The CI lanes:** the cross-compile workflow runs nightly through
  `nightly_gate.yml`, not on pull requests. Three places make arm32
  optional in `ci_cross_compile.yml`:
  - `continue-on-error: ${{ matrix.target == 'arm32musl' }}` on the
    cross-compile job
  - the same on `test-int-on-target`
  - `continue-on-error: true` on `arm32-eval-corpus`

## Commits

1. One fix commit per older arm32 bug the linked-test rewrite uncovers
   (none expected; see the linked-runtime plan's R1).
2. Run the arm32 linked tests' module cases as expressions.
3. Document the arm32 dev backend (D1).
4. Make the arm32 CI lanes required (D2).

The lane commit is last, so the lane is required only once what it runs
is real.

## Decisions

### D1. Where the arm32 docs go

1. **New `design.md` sections, plus the two stale lines fixed
   (recommended; chosen)**
   - What: an "arm32 Dev Backend" section next to "Dev Backend
     Instruction Sets", with what a maintainer needs to change arm32 code:
     - the CPU floor and why A32 only
     - register roles (r0 to r10, r11 frame, r12 and lr scratch)
     - how 64-bit values and i128/Dec are held
     - `__aeabi` division and conversion
     - ELF32 with REL relocations
     - NEON on the ARMv7 floor
     - how it is tested: the encoding oracle, the linked tests, the eval
       corpus and fx tests under qemu, and how to run them locally
     - the existing "arm32 Limits" moves under it
   - Cost: about 150 to 250 lines, written fresh against today's code,
     not trimmed from the reference.
   - Benefit: follows upstream's one-reference rule; nothing describes
     the reference's plan or unported tools; small to review.
2. **Port the three reference files, trimmed**
   - Cost: about 600 to 900 lines; each claim must be checked against
     today's code; a second design reference beside `design.md`, which
     upstream does not have for any backend.
   - Benefit: keeps the reference's learnings (for example "JIT code
     cannot be a golden oracle") in full.
3. **Option 1 plus `src/backend/dev/arm32/README.md` for testing how-tos**
   - Cost: about 250 to 350 lines in two places.
   - Benefit: follows `src/backend/llvm/README.md`'s precedent; keeps
     command lines out of `design.md`.
- **Changed since (2026-12-22):** `design.md` has four sections, not one:
  "arm32 Code Generation", "arm32 Default Backend", "arm32 Testing" and
  "arm32 Limits".

### D2. Which arm32 lanes become required

1. **All three (recommended; chosen)**
   - What: remove the three `continue-on-error` lines and their
     "optional" comments.
   - Cost: a qemu or arm32 failure now fails the nightly gate and pings
     the main-branch CI channel.
   - Benefit: arm32 stays working on main; that is what "required" in the
     plan meant.
2. **The build and int lanes, but not the eval corpus**
   - Cost: the corpus (the widest arm32 test, about 25 minutes under qemu)
     can break unnoticed.
   - Benefit: the slowest lane cannot fail the nightly gate.

Note: whether the nightly gate's result blocks anything is the
maintainers' setting, not this file's.

- **Changed since (2026-12-22):**
  - Done: `ci_cross_compile.yml` has no `continue-on-error` left.
  - The arm32 checks moved to MiniCI and run on every pull request, in the
    `linux-arm32`, `linux-arm32-unit` and `linux-arm32-eval-1` to `-3`
    shards (design.md "arm32 Testing").
  - The nightly job keeps only the macOS and Windows cross builds, and runs
    their `int` apps under qemu.

## Testing

- The linked tests: 33 of 33, and the 2 rewritten objects checked with
  `objdump` (see the linked-runtime plan).
- Docs: every command line in the new text run once as written; every
  named file, function and flag checked to exist.
- The workflow: `actionlint` if available, and the fork's nightly-style
  run of `ci_cross_compile.yml` on the branch (needs OK: it runs on
  GitHub).
- Source checks (format, tidy, `unreachable` reasons) per commit.
