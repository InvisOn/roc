# Review plan: the arm32 fork stack, commit by commit and by ultrareview

- **Status, 2026-12-26:** sections 3 and 5.2 steps 1 to 3 and 6 are done:
  the per-commit reviews, their fixes and three restacks, the rebase onto
  upstream and the collapse (now `arm32-ARMv7-A`, fork PR #79, and
  upstream PR 14096, open for review). Reports:
  `reviews/triage.md` and `reviews/restack-*.md`. Current state:
  the box at the top of [README.md](README.md).
  - The ultrareviews (section 4) have not been run. They are optional. Their
    groups, bases and heads are of the old stack 32: measure again on PR #79
    before using them.
- **Written:** 2026-12-09. Revised the same day after a critical review.
- **Scope:** fork stack 32, parts 4 to 22 and fix PR 33: 20 fork PRs,
  89 commits.
- **Two reviews:**
  1. One fresh subagent per commit (section 3).
  2. Ultrareviews on copies of the branches (section 4).
- **Reviewers never fix; fixers never review.** Fixes are written by
  separate fixer subagents (section 3.11).
- **Order (decided 2026-12-09):** reviews and their fixes first, the
  testing after; the upstream collapse in between. Section 5.
- **Extra review rules from the owner:** section 7. Every reviewer and
  every ultrareview triage applies them.
- **Paths:** `<repo>` is the main checkout of the fork. Every path is
  written relative to it, for example `<repo>/.workspaces/arm32-p21-glue`.
  Reviewer prompts get the absolute paths filled in at run time.
- **Rule for the whole plan:** every step that pushes, opens a PR, posts
  or deletes, or changes `gh` or git config for GitHub, is marked
  **needs the owner's OK**. Nothing else in this plan writes to GitHub.

## 1. What the stack is (checked 2026-12-09)

### 1.1 Sources

- Open fork PRs: `gh pr list --repo InvisOn/roc --state open`.
- Branch heads: `git ls-remote origin`. Every local head matches its
  `origin` head.
- `gh stack view 32` could not be read: `gh stack` has no local stack in
  any checkout ("current branch is not part of a stack"). The order below
  comes from each PR's base and head instead.

### 1.2 The base of the stack

- The stack's first PR (13) targets `arm32-dev-backend`.
- `arm32-dev-backend` on the fork has moved on since: it is now 227
  commits ahead of where part 4 starts (it took an upstream merge).
- Part 4 sits on `7a684b27af` ("Read the remaining role registers from
  each architecture's CC"), the merge base of `arm32/encoder` and
  `arm32-dev-backend`.
- So every diff and every count in this plan starts at `7a684b27af`, not
  at `arm32-dev-backend`.
  - A two-point `git diff arm32-dev-backend arm32/encoder` shows 439
    files and about 49,000 lines, almost all of them upstream's.
  - GitHub diffs PR 13 from the merge base, so it shows what this plan
    shows: 10 files, +2,896, 7 commits.

### 1.3 Not in scope

- Parts 1 to 3 are merged upstream (PR 12983).
- These open fork PRs target `main` and are not in the stack:
  - PR 5, `fix/stale-check-exclusions`
  - PR 7, `fix/snapshot-dev-object-errors`
  - PR 10, `fix/runtime-page-size`
  - PR 2, `claude/arm32-dev-backend-reference` (the reference)
- `dispatch/isa` has no open PR. Its work is in parts 1 to 3.
- The only fix branch inside the stack is `lir/known-tag-jump-scratch`
  (PR 33).

### 1.4 Parts, bottom to top

Lines are added plus removed, `git diff --shortstat
--diff-algorithm=histogram` between a part's base and head. "GitHub" is
the same diff with git's default algorithm, which is what GitHub shows
(checked: PR 22 shows +4,896 / -3,115 on GitHub, the same as git's
default).

| Part | PR | Branch | Commits | # | Lines | GitHub |
|---|---|---|---|---|---|---|
| 4 | 13 | `arm32/encoder` | 7 | 1–7 | 2,896 | 2,896 |
| 5 | 14 | `arm32/elf32-objects` | 5 | 8–12 | 1,550 | 1,550 |
| 6 | 16 | `arm32/codegen` | 7 | 13–19 | 1,750 | 1,750 |
| 7 | 17 | `arm32/aapcs32` | 4 | 20–23 | 1,404 | 1,404 |
| 8 | 19 | `arm32/driver-plumbing` | 6 | 24–29 | 2,268 | 2,268 |
| 9 | 20 | `arm32/wide64` | 3 | 30–32 | 1,864 | 1,948 |
| 10 | 21 | `arm32/unary-and-float-ops` | 2 | 33–34 | 1,625 | 1,627 |
| 11 | 22 | `arm32/wide128` | 3 | 35–37 | 2,435 | **8,011** |
| 12 | 24 | `arm32/hashing-and-entry-points` | 2 | 38–39 | 1,155 | 1,155 |
| 13 | 25 | `arm32/collections` | 2 | 40–41 | 1,285 | 1,283 |
| 14 | 26 | `arm32/turn-on` | 3 | 42–44 | 1,776 | 1,776 |
| 15 | 27 | `arm32/targets` | 6 | 45–50 | 900 | 900 |
| 16 | 28 | `arm32/run-shim` | 2 | 51–52 | 270 | 270 |
| 17 | 29 | `arm32/host-runtime` | 8 | 53–60 | 649 | 649 |
| 18 | 30 | `arm32/simd` | 8 | 61–68 | 2,363 | 2,363 |
| 19 | 31 | `arm32/switch` | 9 | 69–77 | 864 | 862 |
| fix | 33 | `lir/known-tag-jump-scratch` | 1 | 78 | 14 | 14 |
| 20 | 34 | `arm32/docs` | 3 | 79–81 | 130 | 130 |
| 21 | 35 | `arm32/frame-align` | 2 | 82–83 | 324 | 324 |
| 22 | 36 | `arm32/glue` | 6 | 84–89 | 1,014 | 1,018 |
| **whole range** | | | **89** | | **24,448** | **48,808** |

Notes:

- The "whole range" row is one diff from `7a684b27af` to `arm32/glue`,
  not a column sum. The columns sum to 26,536 (Lines) and 32,198
  (GitHub): later parts rewrite lines earlier parts added.
- "#" is the commit's place in the stack, bottom first. Sections 3 and 4
  use these numbers. The list:
  `git rev-list --reverse 7a684b27af..96bb33f183` (the tip the reviews
  ran on; `arm32/glue` has since gained fixups and tip commits).
  - After a restack the numbers from #66 on shift by one; the SHA map
    gives old and new numbers (section 3.10, steps 4 and 5).
- Part 11's GitHub count is not a typo. Git's default diff misaligns
  `LirCodeGen.zig` across its 3 commits; each commit alone is small
  (689, 605 and 1,181 lines). This matters for section 4.
- No merge commits anywhere in the stack.
- All 89 commits have good signatures (`%G?` is `G`).

### 1.5 Local refs and worktrees the stack touches

- One other local branch points into the stack:
  `backup/p15-before-commits` at `160d3be284` (part 14's head).
  `--update-refs` would move it (section 3.10, step 1).
- Worktrees holding a stack branch (from `git worktree list`), all under
  `<repo>/.workspaces/`:
  - `arm32-encoder` (`arm32/encoder`)
  - `arm32-elf32-objects` (`arm32/elf32-objects`)
  - `arm32-codegen` (`arm32/codegen`)
  - `arm32-aapcs32` (`arm32/aapcs32`)
  - `arm32-driver-plumbing` (`arm32/driver-plumbing`)
  - `arm32-wide64` (`arm32/wide64`)
  - `arm32-unary-and-float-ops` (`arm32/unary-and-float-ops`)
  - `arm32-wide128` (`arm32/wide128`)
  - `arm32-hashing-and-entry-points` (`arm32/hashing-and-entry-points`)
  - `arm32-collections` (`arm32/collections`)
  - `arm32-turn-on` (`arm32/turn-on`)
  - `arm32-targets` (`arm32/targets`)
  - `arm32-p16-spike` (`arm32/run-shim`)
  - `arm32-p17-host-runtime` (`arm32/host-runtime`)
  - `arm32-p18-n112` (`arm32/simd`)
  - `arm32-p19-switch` (`arm32/switch`)
  - `ktj-scratch` (`lir/known-tag-jump-scratch`)
  - `arm32-p20-docs` (`arm32/docs`)
  - `arm32-p21-frame` (`arm32/frame-align`)
  - `arm32-p21-glue` (`arm32/glue`, the tip)
- On 2026-12-09 all 20 were clean.
- `arm32-p20-split` holds `arm32/docs-ci-trial`, which is off the stack,
  and has 4 uncommitted changes. A restack doesn't touch it.
- Detached worktrees at stack commits (`arm32-collections-2`,
  `arm32-p14-probe`, `arm32-p18-split`, `arm32-p19-split`, and
  `relative-oracle/upstream` at `a1b932e888`) are harmless: a detached
  worktree doesn't move in a restack.

## 2. Inputs every reviewer can use

### 2.1 The design doc per part

All under `<repo>/.workspaces/notes/incremental-plan/rfcs/`. Reviewer
prompts get the full absolute path, filled in at run time.

- Part 4: `part-04-encoder/encoder-rfc.md`
- Part 5: `part-05-objects/objects-rfc.md`
- Part 6: `part-06-codegen/codegen-rfc.md`
- Part 7: `part-07-aapcs32/aapcs32-rfc.md`
- Parts 8 to 14: `part-08-14-wide-values/wide-values-rfc.md`, plus:
  - part 8: `part-08-14-wide-values/part-08-plumbing-rfc.md`
  - parts 9, 10: `part-08-14-wide-values/part-09-10-wide64-rfc.md`
  - parts 11, 12: `part-08-14-wide-values/part-11-12-wide128-rfc.md`
  - part 13: `part-08-14-wide-values/part-13-collections-rfc.md`
  - part 14: `part-08-14-wide-values/part-14-turn-on-rfc.md`
- Part 15: `part-15-targets/targets-rfc.md`
- Parts 16, 17, 19: `part-16-host/host-rfc.md`
- Part 18: `part-18-simd/simd-rfc.md`
- Fix PR 33: no RFC; its PR description is the design.
- Part 20: `part-20-docs/docs-lane-rfc.md` and
  `part-20-linked-runtime/arm32-linked-runtime-rfc.md`
- Part 21: `part-21-frame-align/frame-align-rfc.md`
- Part 22: `part-22-glue/glue-rfc.md`

The RFCs total about 350 KB. A reviewer gets its own part's RFC only,
not all of them.

### 2.2 design.md sections

Read from the commit's own tree (`git show <sha>:design.md`), since the
stack edits design.md. Every reviewer gets:

- "Core Principles"
- "Debug Invariants" and "Developer Diagnostics"
- "arm32 Code Generation", "arm32 Testing", "arm32 Limits" (present from
  the part that adds them; earlier commits read them at the stack tip as
  the target)

Then by part:

- Parts 4, 6: "Dev Backend Instruction Sets", "Dev Backend Register
  Lifetimes"
- Part 5: "Native relocation identity", "Object Symbol Names",
  "Deterministic Dev Images"
- Part 7: "Internal Calling Convention", "Host ABI", "Host Symbol ABI"
- Parts 8 to 14: "Internal Calling Convention", "Dynamic Values In LIR",
  "Ownership", "Frame Callables", "Frame-Replacing Calls", "Backend
  Builtins", "Stack Safety"
- Part 15: "Build Outputs And The Targets Header", "Fast Dev Link",
  "Target floors"
- Parts 16, 17, 19: "LirImage And Hosted Functions", "Host ABI",
  "Compile-Time Evaluation Strategy", "Hot Loading For Default Dev-Shim
  Runs"
- Part 18: "Integer SIMD Builtins" with its "Invariants", "Target
  floors" and "Host ABI"
- Fix PR 33: "Procedure-Local LIR Rewrites"
- Part 21: "arm32 Code Generation", "Internal Calling Convention"
- Part 22: "Unit-Image Glue Execution", "Host ABI"

## 3. Per-commit review: one fresh subagent per commit

### 3.1 Shape

- 89 reviewers, one per commit.
- Each starts cold: no shared context, no other commit's findings.
- Each is read-only. It writes exactly one file: its findings.
- Each sees its commit on top of its parent, so it judges the commit as
  it stands alone.

### 3.2 What each reviewer gets

Given in the prompt:

1. The commit's number (#), SHA, parent SHA, part, branch and fork PR.
2. Its message: `git log -1 --format=%B <sha>`.
3. Its diff: `git show --stat --patch --diff-algorithm=histogram <sha>`.
4. Its part's RFC, as an absolute path (section 2.1).
5. `<repo>/AGENTS.md`, in full (17 lines).
6. The design.md section names for its part (section 2.2).
7. A worktree path at the commit, detached, for reading code around the
   diff. Made before the batch, removed after it (section 3.6).
8. The stack tip worktree, `<repo>/.workspaces/arm32-p21-glue`,
   read-only, for
   the tip check (section 3.3, item 9).
9. Section 7 of this plan, "Extra review rules", in full.
10. A size warning: `src/backend/dev/LirCodeGen.zig` is about 35,700
    lines (1.9 MB) at the tip. Read line ranges around the diff only,
    never the whole file.

### 3.3 What each reviewer checks

1. **Correctness.** Does the code do what the message says, for every
   input it can get? Off-by-one, wrong register, wrong width, wrong sign
   or zero extension, wrong condition code, missed overflow.
2. **ABI conformance**, where the commit touches calls, frames, objects
   or glue:
   - **Arguments (AAPCS32 VFP, hard-float):**
     - core registers r0–r3; VFP s/d registers with back-filling; then
       stack slots
     - 64-bit values in even-odd register pairs (r0:r1 or r2:r3) and
       8-aligned stack slots
     - a composite that doesn't fit in the core registers left is split
       between the last core registers (up to r3) and the stack (rule
       C.5), but only if no argument has gone on the stack yet
     - once one argument goes on the stack, no later argument uses a
       core register
     - once a VFP argument goes on the stack, no later argument uses a
       VFP register, and back-filling stops
   - **Results:**
     - 32-bit and smaller integers in r0; 64-bit integers in r0:r1
     - float in s0, double in d0; NEON vectors in d0 (64-bit) or q0
       (128-bit)
     - homogeneous float aggregates (up to 4 members) in s0–s3 or d0–d3
     - any other composite larger than 4 bytes is returned in memory,
       through the address the caller passes in r0
   - **Registers:**
     - callee-saved r4–r11 and d8–d15; d16–d31 are caller-saved
     - r12 (ip) can be clobbered by linker veneers between call and
       callee
     - r9's role (platform register or callee-saved) matches what
       `arm32/Call.zig` and design.md say
     - lr and the frame pointer saved and restored
   - **Stack:** sp 8-aligned at every public call; 16-aligned inside
     Roc frames after part 21.
   - **Ranges and alignment:**
     - LDRD/STRD: even first register, and a 4-byte-aligned address.
       On ARMv7 a misaligned LDRD/STRD faults even with unaligned access
       enabled.
     - BL and B reach ±32 MB; anything farther needs another form
   - **Objects:** ELF32 ARM relocations with REL addends in the
     instruction: `R_ARM_CALL`, `R_ARM_JUMP24`, `R_ARM_MOVW_ABS_NC`,
     `R_ARM_MOVT_ABS`.
3. **CPU floor** (ARMv7-A, VFPv3-D32, NEON, no integer divide). The
   same list as testing-plan.md, "The CPU floor":
   - no `sdiv`, `udiv`
   - no VFPv4: `vfma`, `vfms`, `vfnma`, `vfnms`
   - no ARMv8: `vrint*`, `vsel*`, `vmaxnm`, `vminnm`,
     `vcvta`/`n`/`p`/`m`, `lda*`, `stl*`, crypto and CRC instructions
   - no half-float conversions: `vcvtb`, `vcvtt`
   - no Thumb code from the dev backend
   - none of the ARMv7 instructions ARMv8 deprecates: `swp`, `swpb`,
     CP15 barriers, `setend`
   - NEON `:128` (or `:64`) alignment qualifiers only on addresses the
     frame or object really aligns that much
4. **Builds and passes alone.** Every name the commit uses exists at
   this commit, every test it adds is wired, and nothing waits on a
   later commit. The reviewer argues this from the code. It does not
   build (decision 3.8.1). The testing plan's per-commit record, made
   after all fixes (5.2, step 7), is the proof.
5. **Test coverage.** Is each new path exercised? Name the untested
   path and the test that would catch it.
6. **Project rules.**
   - From AGENTS.md:
     - no workaround, fallback or heuristic in any stage past parsing
       and error reporting
     - compiler invariants: debug assertion in Debug, `unreachable` in
       release, never a release-build check, panic or error return
     - user-facing failures are reported, not asserted
     - environment variables only through `base.dev_diagnostics`
     - backends only follow LIR `incref`/`decref`. The one allowed
       exception: for a `.boxy` dynamic local, the native dev backend
       may read the descriptor's `contains_refcounted` flag inline and
       skip the helper call. Don't flag that.
     - no JSON
   - From design.md, enforced by `run-check-unreachable-rationale`:
     every `unreachable` carries a same-line reason.
7. **Message accuracy.** Does the message describe what the diff does,
   all of it, and nothing it doesn't?
8. **Leftover internal labels**, in added lines and in the message:
   - decision and item labels: `D1`–`D10`, `N-82`, `X-10`, `R-3`
   - "part N", "step N", "upstream issue", fork PR numbers
   - Arm register names are not labels: `d8`–`d15`, `D16`–`D31`,
     `VFPv3-D32`. A scan on 2026-12-09 found only these (11 lines), so
     the reviewer reports a label only with its line.
9. **Stack tip.** For each finding, check the same code at `arm32/glue`
   and say whether the issue is still live there, fixed by a later
   commit (name it), or moved.
10. **Extra review rules.** Apply every rule in section 7.

### 3.4 What each reviewer returns

One file per commit (section 3.5). Its content:

- A header: #, SHA, part, branch, subject.
- A one-line overall verdict: clean, or the worst severity found.
- Findings, worst first. Each finding:
  - **ID:** `C<#>-<n>`, for example `C31-2`.
  - **Severity:**
    - blocker: wrong output, crash, ABI break, or a broken project rule
    - major: wrong in a case the tests miss, or a commit that cannot
      build alone
    - minor: misleading message, missing test, unclear code
    - nit: style
  - **Place:** `file:line` at this commit.
  - **Failure scenario:** a concrete input or call and what goes wrong.
    "Could be wrong" is not a scenario.
  - **Verdict:**
    - CONFIRMED: shown by a direct trace through the code, an
      encoding checked against the Arm ARM, or a command the reviewer
      ran (read-only, no build).
    - PLAUSIBLE: the reasoning holds but was not shown.
  - **At the tip:** live, fixed by `<sha>`, or moved to `file:line`.
  - **Fix idea:** one line, optional.
- A short "checked and fine" list, so triage can tell a clean area from
  an unread one.

### 3.5 Where findings go

- Folder: `<repo>/.workspaces/notes/incremental-plan/reviews/commits/`.
- One file per commit: `<##>-<short sha>.md`, for example
  `31-bbf935fed1.md`. The SHA is the one reviewed; after a restack the
  SHA map (section 3.10, step 5) links it to the new commit.
- `<##>` is the reviewed number (#1 to #89). After a restack, files
  for re-reviews use the new number (section 3.10, step 7).
- Triage file: `<repo>/.workspaces/notes/incremental-plan/reviews/triage.md`.
- Nothing in `reviews/` is committed until the owner says so.

### 3.6 Batches

- One batch per part, bottom to top: 20 batches.
- Up to 8 reviewers at a time inside a batch (decision 3.8.2).
  - Only part 19 (9 commits) runs in 2 waves.
  - That makes 21 waves in all.
  - Parts 4 to 7 (the sample stop) take 4 waves: about 40 to 80
    minutes.
- Before a batch: one detached worktree per commit:
  `git -C <repo> worktree add --detach <repo>/.workspaces/review-c<##>
  <sha>`.
  - A worktree is about the size of a checkout; check `df` before each
    batch.
- After a batch: remove its worktrees
  (`git -C <repo> worktree remove <repo>/.workspaces/review-c<##>`),
  check every
  reviewer wrote its file, then start the next batch.
- Stop after parts 4 to 7 (batches 1 to 4, 23 commits) for the owner to
  read a sample. Adjust the prompt if needed, then run the rest.
- Project rules for the run:
  - Give an ETA for each batch in NZ time (NZDT), with minutes left and
    minutes elapsed.
  - Record each batch's time, RAM, CPU and swap in
    `<repo>/.workspaces/timings/timings.csv` (sampler
    in the same folder).
  - Send a push notification when each batch finishes, and when the
    whole run finishes.

### 3.7 Agent count and cost

- **Reviewers:** 89 agents.
- **Optional re-check agents:** one per blocker or major finding that is
  PLAUSIBLE, to confirm or drop it. Guess: 10 to 25.
- **Fixer agents:** one per commit's batch of approved findings
  (section 3.11).
  - Assumption: the 89 reviews return about 150 to 300 findings; after
    dedup, re-checks and the owner's decisions, about 1 in 4 is approved
    for a fix, spread over about 25 to 50 commits.
  - Plus about 5 to 15 for approved ultrareview findings (section 4).
  - Guess: 30 to 65 fixers.
- **Re-review agents after fixes:** one per amended commit (section
  3.10, step 7), so about as many as fixed commits. Guess: 30 to 65.
- **Total:** about 160 to 245 agents.
- **Tokens per reviewer (estimate):**
  - fresh input: about 100k to 200k (diff, RFC, design sections,
    surrounding code)
  - cached re-reads across turns: about 1M to 2M
  - output with thinking: about 20k to 50k
- **Prices (Claude Opus 5.5, API list price):** input $4 / 1M; cache
  writes $5 / 1M; cache reads $0.20 / 1M; output $20 / 1M.
- **Cost per reviewer (estimate):**
  - floor, at the low end with no cache writes: about $1.00
    (100k × $4 + 1M × $0.20 + 20k × $20)
  - with fresh input written to cache at $5: about $1.10 to $2.40
- **Cost per fixer (estimate):** about $1.50 to $3.00: like a reviewer,
  plus more output (the fix) and the checks it runs.
- **Totals (estimate):**
  - 89 reviewers: about $100 to $215
  - 10 to 25 re-checks: about $15 to $60
  - 30 to 65 fixers: about $45 to $195
  - 30 to 65 re-reviewers: about $35 to $155
  - all, with margin: **about $200 to $650**
- The fixer and re-reviewer counts are the least certain part. Update
  them after triage, when the number of approved findings is known.
- **Risk:** a reviewer that reads `LirCodeGen.zig` whole (about 500k
  tokens) costs several dollars more and may run out of context. The
  prompt forbids it (section 3.2, item 10). Parts 8 to 14 change that
  file most.
- On a subscription plan this is usage, not a bill. It is a large
  share of a usage window: spread the batches over more than one window.
- **Time (estimate):** 21 waves of 10 to 20 minutes each, waiting at
  the end of each part: **about 3.5 to 7 hours** of wall time.
  - Dropping the per-part wait (start the next part's reviewers as
    slots free) cuts it to about 3 to 6 hours. The plan keeps the wait:
    it gives a clean stop point after every part.

### 3.8 Decisions

#### 3.8.1 Does each reviewer build its commit?

- **Option 1: no; the testing plan builds every commit.**
  - What: reviewers read and reason. "Builds alone" comes from the
    testing plan's per-commit record (testing-plan.md, "Every commit,
    every check").
  - Cost: a build break the code reading misses shows up only in the
    testing plan, which runs after all fixes (5.2, step 7). Until then
    the only builds are the post-restack guard on rewritten commits
    (section 3.10, step 6).
  - Benefit: no 89 builds, no RAM or disk spikes (the arm32 build has
    run out of memory before), and the testing plan does the builds
    once anyway.
- **Option 2: each reviewer runs `zig build` at its commit.**
  - What: 89 builds, 4 at a time.
  - Cost: hours of CPU, about 4× the RAM of one build, the shared Zig
    cache filling the disk; duplicates the testing plan.
  - Benefit: each finding file states build status by itself.
- **Decided 2026-12-09 by the owner: option 1.**

#### 3.8.2 Batch size

- **Option 1: 4 at a time.**
  - What: 4 reviewers in flight.
  - Cost: about 5 to 10 hours total.
  - Benefit: easy to watch; leaves room for other work on the machine.
- **Option 2: 8 at a time.**
  - What: 8 in flight.
  - Cost: faster usage-window burn; more worktrees on disk at once.
  - Benefit: about half the wall time.
- **Decided 2026-12-09 by the owner: option 2, 8 at a time.**

### 3.9 Triage

1. **Collect.** Read every file in `reviews/commits/` into
   `reviews/triage.md`, one row per finding:
   ID, #, part, severity, verdict, place, at the tip.
2. **Deduplicate.**
   - Same root cause at the same place in later commits: keep the
     earliest commit that introduced it, list the others under it.
   - Same root cause at different places: one entry, every place
     listed.
3. **Re-check.** Each blocker or major that is PLAUSIBLE gets one fresh
   re-check agent (section 3.7), which returns CONFIRMED or DROPPED.
4. **Rank.** Blockers, then majors, then minors, then nits.
5. **Owner decides.** In plain chat, never multiple choice. Each
   finding gets: fix, no fix (with a reason), or question. No fix is
   applied before its OK.
   - Blockers, majors and minors: one finding at a time.
   - Nits (decided 2026-12-09 by the owner): one numbered list per
     commit; the owner replies with the numbers to apply. Each nit is
     still its own yes or no; unlisted numbers are not applied.
   - An approved fix is written and staged by a fresh fixer subagent
     (section 3.11), never by the reviewer that found it. The owner
     code-reviews the staged diff; it is committed only after the
     owner's OK (section 3.10, step 2).
6. **Extra review rules.** Every finding is also checked against
   section 7 before it goes to the owner.

### 3.10 How fixes flow back into the stack

1. **Before any restack: protect the other refs that point into the
   stack.** `--update-refs` moves every local branch that points at a
   rewritten commit, not only the 20 stack branches.
   - `backup/p15-before-commits` (at `160d3be284`): turn it into a tag.
     It is local only; no remote change.
     1. `git tag --no-sign backup/p15-before-commits 160d3be284`.
        `tag.gpgsign` is `true` here, so a plain `git tag` stops for a
        tag message; `--no-sign` makes a lightweight tag.
     2. Check it exists: `git rev-parse
        refs/tags/backup/p15-before-commits` prints `160d3be284...`.
     3. Only then `git branch -D backup/p15-before-commits`. This also
        deletes the branch's reflog.
     - For a moment the name is both a branch and a tag; git warns
       about an ambiguous name if it is used then. Don't use it then.
     - Do this first, before step 4's rebase.
     - The rehearsal (2026-12-11) did not run this step: it rebased a
       detached worktree without `--update-refs`
       (`reviews/fixers/restack-rehearsal-brief.md`, line 9). So it
       neither confirms nor contradicts these commands.
     - Rehearsal 2 (2026-12-12, scratch clone) ran the three commands
       as written (`reviews/restack-rehearsal-2.md`):
       - the tag is lightweight (`git cat-file -t` prints `commit`)
       - no message prompt
       - the ambiguous-name warning appears while both exist
       - `branch -D` leaves the tag
     - On 2026-12-12 `backup/p15-before-commits` was still a branch at
       `160d3be284` (`git for-each-ref refs/heads`).
   - The `review/*` copies are tags, not branches (section 4.7, step 2),
     so a restack can't move them.
   - Check: `git rev-list 7a684b27af..arm32/glue >
     /tmp/stack-range.txt && git for-each-ref
     --format='%(objectname) %(refname)' refs/heads | grep -Ff
     /tmp/stack-range.txt` lists exactly the 20 stack branches
     (`wc -l` = 20).
     - Rehearsal 2 (2026-12-12): 20 after the tag step; 21 before it in
       the real repo (the extra one was `backup/p15-before-commits`).
2. **Make each fixup on the stack tip.**
   - Every fixup is made on `arm32/glue`, in
     `<repo>/.workspaces/arm32-p21-glue`.
   - A fresh fixer subagent (section 3.11) writes and stages the fix and
     returns the staged diff and the checks it ran. It doesn't commit.
   - The owner code-reviews the staged diff (`git diff --cached`), one
     commit's batch at a time.
   - Only after the owner's OK on that diff:
     `git commit -S --fixup=<sha of the bad commit>`.
   - No commit is made before the owner has reviewed it.
   - Fixers run one at a time on the tip worktree (decision 3.11.3).
   - Not on the part's own branch: a fixup there is not in the tip's
     range, so the rebase drops it and that branch forks off the stack.
     A scratch-repo test confirmed this.
   - A fix to a later part's code that the bad commit enabled goes in
     the later part only if the bad commit is right on its own.
3. **Free the stack branches.** For each of the 19 worktrees in section
   1.5 other than `arm32-p21-glue`:
   - check it is clean: `git -C <worktree> status --porcelain` prints
     nothing. If not, stop and ask the owner.
   - detach it: `git -C <worktree> switch --detach`.
   - `--update-refs` skips a branch checked out in another worktree
     (verified on git 2.56.0), so this step is required.
4. **Restack once per batch of approved fixes.**
   - Record two tips, in `reviews/restack-<n>-tips.txt`:
     - **pre-fixup tip:** `arm32/glue` before the first fixup of this
       batch. Used for the readable range-diff (step 5).
       - First batch: `96bb33f183`, the last reviewed commit (#89). The
         first fixup, `c70f235718`, sits right on it.
     - **post-fixup tip:** `arm32/glue` after the last fixup, just before
       the rebase. Used for the old-SHA list, the SHA map (step 5) and
       both tree checks below.
   - New normal commits can sit between and after the fixups.
     - Rehearsal: `54cc2dc48e` between the fixups; `302103663d` and
       `7403bb2525` after them
       (`reviews/restack-rehearsal/old-shas.txt`, lines 90 to 99).
     - The pre-fixup range misses them. So the old-SHA list and the SHA
       map use the post-fixup range.
   - Record the old SHAs: `git rev-list --reverse
     7a684b27af..<post-fixup tip> > reviews/restack-<n>-old-shas.txt`.
     - It lists every commit, fixups included.
     - Rehearsal: 99 lines at `7403bb2525`.
   - Count, before the rebase, how many commits it should leave:
     - all: `git rev-list --count 7a684b27af..<post-fixup tip>`
     - fixups: `git log --format=%s 7a684b27af..<post-fixup tip> |
       grep -cE '^(fixup|amend|squash)! '`
     - expected after the rebase: all minus fixups.
     - Rehearsal: 99 minus 7 = 92
       (`reviews/restack-rehearsal/rehearse-checks.sh`, line 8).
     - On 2026-12-12 `arm32/glue` had 108 commits over the base (9 tip
       commits added since `7403bb2525`), still 7 fixups: 101 after the
       rebase if nothing else is added.
       - Confirmed at `4c1318a030`: 108 commits, 7 fixups, 101 after.
       - Recount with the commands above at the real run: later tip
         commits change it. Two more were being committed on
         2026-12-12, which would make it 110 and 103.
     - After the rebase: `git rev-list --count 7a684b27af..arm32/glue`
       gives the expected number, and `git log --format=%s
       7a684b27af..arm32/glue | grep -cE '^(fixup|amend|squash)! '`
       gives 0.
   - **Why the numbers shift from #66 on.**
     - The reviews numbered 89 commits, #1 to #89
       (`7a684b27af..96bb33f183`).
     - `54cc2dc48e` ("Treat a SIMD multiply's result kind as an
       invariant") was made at the tip. The rebase moves it to just
       before old #66 (`d6c2b24518`), so it becomes the new #66.
     - #1 to #65 keep their numbers.
     - Old #66 to #89 become #67 to #90.
     - Tip commits made after #89 follow at the end (rehearsal: #91
       `302103663d`, #92 `7403bb2525`).
     - Evidence: `reviews/restack-rehearsal/sha-map.tsv`, columns
       `old_pos` and `new_pos`, lines 67 to 93.
   - **Rehearse `--update-refs` first (owner, 2026-12-12).** Before the
     real run, repeat this step on a scratch clone with throwaway copies
     of the 20 stack branches and their worktrees: detach the worktrees,
     run the rebase below with `--update-refs`, and check the move
     script handles the todo's `update-ref` lines and every branch lands
     on its new commit. Save the rebase output.
     - A scratch rehearsal adds `-c commit.gpgsign=false` to the
       rebase; the real run doesn't. The scratch clone inherits
       `commit.gpgsign=true` and `tag.gpgsign=true` from
       `~/.gitconfig`.
   - **The rebase needs `-i` and a sequence editor.**
     - Plain `--autosquash` (no `-i`) only places the fixup!/amend!
       lines. It can't move a normal commit.
     - This batch must move `pick 54cc2dc48e` to just before
       `pick d6c2b24518`.
     - Why: #66's fixup, `538bedd0ba`, adds a test that calls
       `simdMultiplyIntoNonVector`, a helper `54cc2dc48e` adds (triage.md,
       line 105). Left at the tip, the new #66 and every commit up to the
       moved one would fail to build its tests.
     - The script: `reviews/restack-rehearsal/move-simd-invariant.py`.
       It moves that one pick line, and exits 1 (so git aborts the
       rebase) unless each of the two pick lines appears exactly once.
     - The script hard-codes the two SHAs. Both are still in
       `arm32/glue` unchanged, so it applies as is to this batch.
     - The command, in `<repo>/.workspaces/arm32-p21-glue` (set `N` to
       the restack number):
       ```
       export R=<repo>/.workspaces/notes/incremental-plan/reviews N=<n>
       GIT_SEQUENCE_EDITOR='sh -c '"'"'cp "$1" "$R/restack-$N-autosquash-todo.txt" && python3 "$R/restack-rehearsal/move-simd-invariant.py" "$1" && cp "$1" "$R/restack-$N-final-todo.txt"'"'"' -' \
         git rebase -i --autosquash --update-refs 7a684b27af
       ```
     - This is the rehearsal's command
       (`reviews/restack-rehearsal/rehearse-rebase.sh`, line 21) plus
       `--update-refs`, with the todos saved under `reviews/`.
     - Check the two saved todos:
       `diff "$R/restack-$N-autosquash-todo.txt" "$R/restack-$N-final-todo.txt"`
       shows only the `54cc2dc48e` pick line moving.
       - Rehearsal (no `--update-refs`): `69a70` and `97d97`.
       - Rehearsal 2 (with `--update-refs`, 108 commits): `97a98` and
         `135d135`.
     - With `--update-refs` the todo also has `update-ref` lines. The
       script moves only the pick line. The moved commit lands between
       #65 and old #66, both in part 18 (`arm32/simd`), so it joins that
       branch.
       - Rehearsal 2 (2026-12-12, scratch clone, `--update-refs`)
         confirmed it: the script left the 19 `update-ref` lines
         alone, the moved pick landed between `update-ref
         refs/heads/arm32/host-runtime` and `update-ref
         refs/heads/arm32/simd`, and all 20 branches ended on their new
         tips (`reviews/restack-rehearsal-2.md`).
     - A later batch with nothing to move can use
       `GIT_SEQUENCE_EDITOR=true git rebase -i --autosquash
       --update-refs 7a684b27af`. A batch with a different move needs
       its own copy of the script.
   - **On a conflict.** Expect them in `src/backend/dev/LirCodeGen.zig`,
     which parts 8 to 14 change heavily. At the stop, HEAD is the commit
     before the one being applied.
     - **Rule:** resolve a conflict only if it replays the fix (or the
       original commit) into changed context. If resolving needs new
       logic, `git rebase --abort` and bring the case to the owner (for
       example, split the fix across the commits that need it).
     - Never resolve by dropping a later commit's change.
     - **Check, after `git add` and before `git rebase --continue`:**
       - replaying a normal commit: `git diff --cached REBASE_HEAD`
         shows only the fix's lines (none if this commit wasn't fixed).
       - applying a fixup: REBASE_HEAD is the fixup commit itself, so
         compare with the commit it fixes instead:
         `git diff --cached <old sha of the target>`, the SHA taken from
         `restack-<n>-old-shas.txt`. It shows only the fix's lines.
   - **Tree check, after the rebase:**
     `git diff <post-fixup tip> arm32/glue` prints nothing. The restack
     must not change the final code; it only moves the fixes into their
     commits.
   - **Per-commit tree check, after the tree check above and the SHA
     map (step 5), before the guard builds (step 6).** It takes its
     SHAs from the map. The rehearsal ran it after its range-diff and
     SHA map.
     - Why: the tree check proves only the last commit's code. This one
       proves each fix landed in its own commit and nothing else moved
       in or out.
     - What it checks, for each commit the restack changed:
       1. Start a temporary index (`GIT_INDEX_FILE`) from the new
          commit's parent tree.
       2. Apply the old commit's own diff (`git diff <old>^ <old> | git
          apply --cached`).
       3. Apply each of its fixups' diffs in order (`git diff <fix>^
          <fix> | git apply --cached -3`).
       4. `git write-tree`, and compare with the new commit's tree.
     - Pass: every commit prints `OK <new_pos> <old> <new>` and the
       script exits 0.
     - Any `MISMATCH` (with `(apply failed: ...)` when a diff did not
       apply): stop and bring it to the owner.
       - A failed apply's error goes to `<output file>.log`.
     - A malformed SHA map makes the script exit 2 with a message:
       no `old_pos` 1 row, or a fixup whose target is not a kept
       commit's new SHA.
     - Run it on:
       - every commit a fixup or amend! went into (the SHA map's
         `squashed` rows give the fixup and the new SHA; the row with
         that new SHA gives the old SHA)
       - every commit the sequence editor moved (no fixup)
       - The script detects moved commits by parent (new parent ≠ the
         new commit of the kept commit before it in old order), so it
         also checks the commit after a moved commit's old slot.
         Rehearsal 2: 9 checks, the 8 below plus #91.
     - Commits the restack didn't change are covered by the range-diff's
       `=` entries (step 5).
     - Rehearsal: 8 checks, #10, #20, #47, #51, #66 (moved), #67, #76
       (amend!, message only) and #78
       (`reviews/restack-rehearsal/per-commit-tree-check.sh`, lines 16
       to 23).
     - The saved script hard-codes the rehearsal's worktree, `/tmp`
       and SHAs, and its `check()` (lines 8 to 15) takes one fixup.
       The real run uses `reviews/restack-tools/per-commit-tree-check.sh
       <worktree> reviews/restack-<n>-sha-map.tsv
       reviews/restack-<n>-per-commit-tree-check.txt` instead. It takes
       the SHAs from the SHA map, applies every fixup of a commit in
       order, prints `OK <new_pos> <old> <new>` or `MISMATCH ...` per
       commit, and exits non-zero on any `MISMATCH`.
5. **Record what changed.**
   - Range-diff:
     `git range-diff 7a684b27af..<pre-fixup tip> 7a684b27af..arm32/glue
     > <repo>/.workspaces/notes/incremental-plan/reviews/restack-<n>-range-diff.txt`.
   - Range-diff rule: every `!` entry is either a fixed commit or a
     context-only change (the same change applied to moved lines). Any
     other `!`, for example a conflict resolution, counts as an amended
     commit and gets its own fresh reviewer in step 7.
   - Range-diff rule, `<` and `>` entries:
     - A lone `>` is a new commit: the moved one, or a tip commit made
       after the pre-fixup tip. Each must be a non-fixup commit in
       `<pre-fixup tip>..<post-fixup tip>`. Rehearsal: #66, #91, #92
       (`reviews/restack-rehearsal/range-diff-prefixup-summary.txt`,
       lines 67, 92, 93).
     - A `<` and a `>` with the same subject: range-diff could not pair
       a fixed commit, because its fix is bigger than the commit.
       Rehearsal: #51, whose fixup adds 63 lines to the commit's 20
       (same file, lines 51 and 52). Treat it as a `!` entry; the
       per-commit tree check (step 4) decides.
     - Also save the range-diff against the post-fixup tip
       (`git range-diff 7a684b27af..<post-fixup tip>
       7a684b27af..arm32/glue > reviews/restack-<n>-range-diff-postfixup.txt`).
       It shows the moved commit as `=`, but it can pair a commit with
       its own fixup: rehearsal #51 paired with `c4a8ca00a8`
       (`reviews/restack-rehearsal/range-diff-summary.txt`, lines 51 and
       52).
   - SHA map: old SHA (from the post-fixup tip) and new SHA for every
     old commit, in
     `<repo>/.workspaces/notes/incremental-plan/reviews/restack-<n>-sha-map.tsv`.
     Findings stay keyed by the old SHA; the map links them.
     - Columns, as in the rehearsal's `sha-map.tsv`: `old_pos`,
       `new_pos`, `old_sha`, `new_sha`, `subject`.
     - One row per kept commit, matched by subject; an amend! target
       is matched by the subject its amend! gives it.
       - `old_pos` counts kept (non-fixup) commits in old order, as the
         reviews numbered them. It is not the line number in
         `restack-<n>-old-shas.txt` once fixups precede a commit.
       - `subject` is the new subject.
       - Rows: the expected count from step 4 (rehearsal: 92).
     - One row per fixup or amend!, `old_pos` = `squashed`, `new_pos`
       and `new_sha` = those of the commit it went into (rehearsal: 7).
     - So the map has as many rows as the old-SHA list (rehearsal: 99).
6. **Check the rewritten commits.**
   - Signing: `commit.gpgsign` is already `true`.
     `git log --format='%h %G?' 7a684b27af..arm32/glue` shows `G` for
     all.
   - Messages keep the fork's rule: no Co-Authored-By or Claude-Session
     line.
   - Internal-label scan (section 3.3, item 8) on every fixup diff.
   - Before tidy: `git add -N` any new file a fixup added, or tidy
     skips it unchecked.
   - The quick guard, on each rewritten commit: a build plus the fast
     tests (the fast check list in the README's "How each PR is made",
     step 4), and the
     snapshot tests at each commit that changes output. Not the full
     every-commit run: that runs on the collapsed branch, section 5.2,
     step 7.
     - "Rewritten" here means a commit whose code changed: each commit
       a fixup went into, and each moved commit. Every commit after #10
       gets a new SHA, but the per-commit tree check (step 4) and the
       range-diff's `=` show their code is unchanged.
     - Rehearsal: 10 builds at #10, #20, #47, #51, #66, #67 and #78,
       all passing, about 8 minutes on the laptop with a cleared Zig
       cache (`reviews/restack-rehearsal/rehearse-guard-builds.sh`,
       lines 27 to 36; `builds.tsv`).
   - For these builds (and the test runs in section 5.2): check `df`
     before and after, give an ETA in NZDT with minutes left and
     elapsed, record timings, and send a push notification when each
     finishes.
7. **Re-review each amended commit.** One fresh reviewer per commit the
   fixups changed, and per other `!` entry in the range-diff (step 5),
   with the same brief (section 3.2), plus the old
   commit's findings file and its range-diff entry. The re-reviewer is a
   new agent: never the fixer of that commit, never its original
   reviewer. Findings go to
   `reviews/commits/<##>-<new short sha>.md`.
   - `<##>` here is the new position (the SHA map's `new_pos`). The old
     findings files keep the reviewed numbers: after this batch, old
     `66-d6c2b24518.md` is the new #67 (step 4, "Why the numbers shift").
   - The moved commit (`54cc2dc48e`, new #66) also gets a fresh
     reviewer here, though it is a new `>` entry, not a `!` entry
     (owner, 2026-12-12). It now sits inside the reviewed range.
   - The tip commits made after #89 get no fresh per-commit reviewer:
     the owner code-reviewed each one before it was committed, and the
     ultrareviews read the whole branch (owner, 2026-12-12).
8. **Force-push**, only after steps 5 to 7 pass:
   `git push --force-with-lease --atomic origin arm32/encoder
   arm32/elf32-objects arm32/codegen arm32/aapcs32 arm32/driver-plumbing
   arm32/wide64 arm32/unary-and-float-ops arm32/wide128
   arm32/hashing-and-entry-points arm32/collections arm32/turn-on
   arm32/targets arm32/run-shim arm32/host-runtime arm32/simd
   arm32/switch lir/known-tag-jump-scratch arm32/docs arm32/frame-align
   arm32/glue`. **Needs the owner's OK.** Stack 32's PRs then show the
   new commits.
9. **Reattach the worktrees** from step 3: `git -C <worktree> switch
   <its branch>`.

### 3.10a Rebase onto upstream `main` after the restack

Decided by the owner 2026-12-12. Upstream `main` had moved 443 commits
past the base `7a684b27af` (at `77e4768287`, 2026-12-11).

- Order: finish the tip work, restack on the current base (3.10), then
  rebase the squashed stack onto `upstream/main` as its own step.
- Why: the per-commit tree check (3.10 step 4) only works while the
  base is unchanged, and upstream conflicts are then solved once,
  against final commits.
- Rehearse it first in a scratch clone, with throwaway copies of the 20
  stack branches, as the `--update-refs` rehearsal did.
- Conflicts follow 3.10's rule: resolve only to replay a commit into
  changed context; anything needing new logic aborts and goes to the
  owner.
- After it: every check suite on every machine, the arm32 `roc` build
  and the arm32 eval runner included.
- The force-push of the rebased branches needs the owner's OK.

### 3.11 Fixers

#### 3.11.1 Role

- One fresh fixer subagent per commit's batch of approved findings
  (one per finding if the owner wants them apart).
- A fixer writes and stages a fix. It never reviews: it doesn't judge
  whether the finding is right (the owner already decided) or whether
  its own fix is good (the owner and a re-reviewer do).
- A reviewer never writes a fix.
- The same applies to approved ultrareview findings (section 4.8).

#### 3.11.2 What a fixer gets, and returns

Gets:

1. The approved findings, with their IDs, places, failure scenarios and
   the owner's decision notes.
2. The bad commit: SHA, message, diff, and its part's RFC (section 2.1).
3. The stack tip worktree, `<repo>/.workspaces/arm32-p21-glue`, on
   `arm32/glue`, clean.
4. The rules:
   - `<repo>/AGENTS.md` in full, and the design.md sections for the part
     (section 2.2)
   - section 7, "Extra review rules"
   - the internal-label scan (section 3.3, item 8) on its own diff
   - `git add -N` on any new file before tidy
5. The instruction: make the change on top of `arm32/glue`, stage it
   with `git add`, and **don't commit**. Change only what the findings
   need. Don't touch other commits' code.

Returns:

- the staged diff (`git diff --cached`)
- the checks it ran and their results: format check on changed files,
  the label scan, tidy with `git add -N`, and a build plus the narrowest
  test that covers the fix (one build at a time on the machine)
- anything it could not fix, and why

Then the owner code-reviews the staged diff (section 3.10, step 2).

#### 3.11.3 Decision: how fixers share the tip

- **Option 1: one fixer at a time on the tip worktree.**
  - What: each fixer works in `<repo>/.workspaces/arm32-p21-glue`. The
    next one starts after the owner's OK and the commit of the previous
    fix (or after it is unstaged on a "no").
  - Cost: serial; the owner waits for each fixer (about 10 to 30
    minutes) before the next diff is ready.
  - Benefit: one build cache, so builds are incremental; no patch
    carry-over; each staged diff is exactly what gets committed; fits
    the owner's one-by-one review.
- **Option 2: each fixer in its own worktree, detached at the tip, with
  the patch carried over.**
  - What: `git worktree add --detach <repo>/.workspaces/fix-c<##>
    arm32/glue`; the fixer stages there and returns
    `git diff --cached > fix-c<##>.patch`. After the owner's OK, the
    patch is applied on the tip with `git apply --index --3way` and
    committed.
  - Cost: a separate `.zig-cache` and build per worktree (disk, RAM,
    time); patches touching the same file (often `LirCodeGen.zig`) can
    conflict when carried over, and a reapplied patch must be checked
    against the reviewed one.
  - Benefit: fixers run ahead of the owner's review, in parallel.
- **Decided 2026-12-09 by the owner: option 1.** The owner reviews one diff at a time
  anyway, and the shared build cache keeps each fixer's build short.

## 4. Ultrareviews on copies

### 4.1 Facts (from the Claude Code docs, read 2026-12-09)

- Started only by the user: `/code-review ultra <PR#>`, or with no
  argument on the current branch. The owner starts each run; the docs say
  Claude doesn't start one on its own.
- **Free runs: 3 per account, one time, never refreshed.** After those,
  each run bills as usage credits, typically **$5 to $25**, and needs
  usage credits turned on.
  - **The owner has 3 free runs left** (confirmed by the owner,
    2026-12-09). The README's older counts were wrong.
- A run counts once its cloud session starts, even if stopped or failed.
  The size check runs before any review work.
- **Diff limit: 500 changed files and 8,000 changed lines by default.**
  A larger diff is refused before it runs.
- Takes about 5 to 15 minutes. Findings arrive in the session.
- **PR mode** (`/code-review ultra <PR#>`):
  - needs the PR on github.com
  - accepts a pasted PR URL, which must point to the repository of the
    current directory
  - the cloud clones the PR; nothing is uploaded from this machine
  - the GitHub account connected to Claude needs read access; `/web-setup`
    connects the GitHub CLI login to the Claude account
  - posts nothing unless chosen (`--no-post` is the default)
  - the launch dialog shows the scope and the free runs left; the docs
    promise a file and line count only for branch reviews
- **Branch mode** (`/code-review ultra <base>`):
  - reviews the current branch against `<base>` (a branch, tag or
    commit id)
  - uploads a bundle of the repository, limit 100 MB; larger ones fall
    back to the current branch only, then to a squashed snapshot
  - this repository's pack is 527 MB, so a bundle won't fit
  - the docs say a too-large repository is pointed to PR mode

### 4.2 What "merging the copies" means

- The stack is linear: each part's branch contains every part below it.
- So a review PR over parts a to b needs no merge at all:
  - base: the copy of the top of the group below (or the stack base)
  - head: the copy of part b's branch
  - its diff is exactly parts a to b
- Literally merging the copies of parts a to b into one branch would be
  a chain of fast-forwards that ends at part b's head: the same commit.
  It adds nothing.
- The copies are only new names for the same commits. They create no new
  commits, so every SHA an ultrareview names is the real commit's SHA
  (until a restack; then the SHA map in section 3.10, step 5 applies).

### 4.3 Grouping rule (any N)

1. Units: the 20 parts in order, with fix PR 33 kept with part 20.
2. Every group is a run of neighbouring units.
3. Hard limit: each group's **GitHub** line count (git's default diff)
   stays under 7,500, a margin under the 8,000 limit. Files stay under
   500.
4. Part 11 alone is 8,011 GitHub lines, so it can't be one group's
   whole content. Groups split it after its first commit, `809e4359ec`
   (#35). Measured:
   - parts 10 + #35: 2,574 GitHub lines
   - #36 to the end of part 13: 4,294
5. Inside the limit, make the largest group as small as possible
   (computed for every N; table 4.5), then move a cut by one part if it
   keeps a theme whole without raising the largest group much.
6. Theme cuts kept when possible: after part 7 (C ABI done), after part
   13 (driver done), after part 17 (host runtime done).

### 4.4 The groups for N = 7

| PR | Parts | Commits | Lines | GitHub | Files |
|---|---|---|---|---|---|
| R1 | 4–5 | #1–12 (12) | 4,444 | 4,444 | 18 |
| R2 | 6–7 | #13–23 (11) | 3,114 | 3,114 | 23 |
| R3 | 8–9 | #24–32 (9) | 4,132 | 4,192 | 5 |
| R4 | 10, 11 (first) | #33–35 (3) | 2,314 | 2,574 | 1 |
| R5 | 11 (rest), 12–13 | #36–41 (6) | 4,206 | 4,294 | 5 |
| R6 | 14–17 | #42–60 (19) | 3,537 | 3,537 | 60 |
| R7 | 18–20, 21, 22, fix | #61–89 (29) | 4,707 | 4,709 | 71 |

Themes:

- R1: machine code and object files (encoder, assembler oracle, ELF32).
- R2: the code generator and the AAPCS32 C ABI.
- R3: the driver's basic helpers and 64-bit integer arithmetic.
- R4: unary operations, conversions, floats, and the core of 128-bit
  values.
- R5: 128-bit multiply, division, shifts and conversions; hashing; entry
  points; collections.
- R6: turning arm32 on, targets and platforms, the LLVM run shim, the
  host runtime.
- R7: NEON SIMD, in-process evaluation, the known-tag-jump fix, docs,
  16-aligned frames, glue.

Bases and heads (all `review/*` names are tags locally and branches on
the fork, section 4.7):

- R1: base `review/base` (`7a684b27af`), head `review/arm32/elf32-objects`
- R2: base `review/arm32/elf32-objects`, head `review/arm32/aapcs32`
- R3: base `review/arm32/aapcs32`, head `review/arm32/wide64`
- R4: base `review/arm32/wide64`, head `review/arm32/wide128-1`
  (`809e4359ec`)
- R5: base `review/arm32/wide128-1`, head `review/arm32/collections`
- R6: base `review/arm32/collections`, head `review/arm32/host-runtime`
- R7: base `review/arm32/host-runtime`, head `review/arm32/glue`

R4 ends in the middle of part 11. Its head is not a part's head, so an
R4 finding can be fixed or changed by #36 or #37. Recheck every R4
finding at part 11's tip (`arm32/wide128`) before it goes to triage.

### 4.4.1 The chosen groups: N = 5 (decided 2026-12-09)

The owner chose N = 5 (decision 4.6.1): 3 free runs and 2 paid.

| PR | Parts | Commits | Lines | GitHub | Files |
|---|---|---|---|---|---|
| Q1 | 4 | #1–7 (7) | 2,896 | 2,896 | 10 |
| Q2 | 5–7 | #8–23 (16) | 4,662 | 4,662 | 31 |
| Q3 | 8–10, 11 (first) | #24–35 (12) | 6,440 | 6,850 | 5 |
| Q4 | 11 (rest), 12–14 | #36–44 (9) | 5,974 | 6,268 | 23 |
| Q5 | 15–19, fix, 20–22 | #45–89 (45) | 6,502 | 6,504 | 103 |

Themes:

- Q1: the A32/VFP encoder and its assembler oracle.
- Q2: ELF32 objects, the code generator and the AAPCS32 C ABI.
- Q3: the driver's helpers, 64-bit arithmetic, unary operations, floats
  and the core of 128-bit values.
- Q4: 128-bit multiply, division, shifts and conversions; hashing; entry
  points; collections; turning arm32 on.
- Q5: targets, the run shim, the host runtime, NEON SIMD, in-process
  evaluation, the known-tag-jump fix, docs, 16-aligned frames, glue.

Bases and heads (tags locally, branches on the fork, section 4.7):

- Q1: base `review/base` (`7a684b27af`), head `review/arm32/encoder`
- Q2: base `review/arm32/encoder`, head `review/arm32/aapcs32`
- Q3: base `review/arm32/aapcs32`, head `review/arm32/wide128-1`
  (`809e4359ec`)
- Q4: base `review/arm32/wide128-1`, head `review/arm32/turn-on`
- Q5: base `review/arm32/turn-on`, head `review/arm32/glue`

Notes:

- Q3 ends in the middle of part 11, like R4: recheck every Q3 finding at
  part 11's tip (`arm32/wide128`) before triage.
- Order of runs: Q2 first, then Q5 and Q4 (this plan's priority in 4.5);
  Q1 and Q3 last. The 4th and 5th runs are paid: turn on usage credits
  before them (**needs the owner's OK**).
- Counts measured 2026-12-09 on the current stack; remeasure after any
  restack (section 3.10).

### 4.5 Other N (allowed: N = 5 and up)

Largest group for each N (real lines). "Allowed" means every group is
under 7,500 GitHub lines (rule 4.3.3).

| N | Largest | Allowed | Groups (parts) |
|---|---|---|---|
| 1–3 | none | no | can't cover the stack |
| 4 | 7,502 | no | 4–7, 8–11a, 11b–14, 15–22 |
| 5 | 6,502 | yes | 4, 5–7, 8–11a, 11b–14, 15–22 |
| 6 | 5,166 | yes | 4–5, 6–8, 9–11a, 11b–13, 14–17, 18–22 |
| 7 | 4,707 | yes | table 4.4 |
| 8 | 4,172 | yes | 4, 5–6, 7–8, 9–11a, 11b–12, 13–15, 16–18, 19–22 |

- "11a" is part 11's first commit (#35); "11b" is its other two.
- N = 4's first group is 7,502 GitHub lines: over this plan's 7,500
  limit, and only 498 under the 8,000 refusal. Not allowed.
- With N = 1 to 4, cover part of the stack only, using table 4.4's
  groups. This plan's order (its own reasoning, not the README's list):
  1. R2 (parts 6–7): the C ABI. Mistakes pass Roc-only tests and break
     only when Roc and C call each other.
  2. R7 (parts 18–22): NEON encodings, frame realignment and glue
     layout, where the tests are thinnest.
  3. R5 (rest of 11, 12–13): 128-bit arithmetic and collections, the
     subtlest word-by-word code.

### 4.6 Decisions

#### 4.6.1 How many runs

- **Option 1: the free runs only (3).**
  - What: run R2, then R7 if a second run is left.
  - Cost: these get no ultrareview:
    - parts 4, 5, 8 to 10
    - #35 (part 11's first commit, "11a")
    - the rest of part 11, parts 12 to 17, unless a run is left for R5
    They rely on the per-commit review.
  - Benefit: free.
- **Option 2: N = 5, free runs plus paid.**
  - What: table 4.5's N = 5 groups.
  - Cost: 3 or 4 paid runs, about $15 to $100; groups of up to 6,500
    lines get a thinner look per line.
  - Benefit: the whole stack is covered.
- **Option 3: N = 7, free runs plus paid.**
  - What: table 4.4.
  - Cost: 5 or 6 paid runs, about $25 to $150.
  - Benefit: whole stack, groups of at most 4,707 lines, coherent
    themes.
- **Decided 2026-12-09 by the owner: option 2, N = 5.** With 3 free
  runs, that is 2 paid runs (about $10 to $50); usage credits must be
  turned on before the 4th run. The whole stack is covered; the
  per-commit review gives the depth. Where the free runs go relative to
  the upstream collapse: decision 5.3.

#### 4.6.2 PR mode or branch mode

- **Option 1: PR mode on fork review PRs.**
  - What: push the copies to InvisOn/roc and open N draft PRs, each with
    the bases in 4.4. Run `/code-review ultra` with the PR's full URL.
  - Cost: pushes and PRs on the fork (**needs the owner's OK**); cleanup
    afterwards.
  - Benefit: no upload limit; the documented path for a large
    repository.
- **Option 2: branch mode, no PRs.**
  - What: check out a copy locally and run
    `/code-review ultra <base sha>`.
  - Cost: the 527 MB repository is over the 100 MB bundle limit. The
    fallback (current branch only, then a squashed snapshot) may lose
    the base, so the review may cover the wrong diff or be refused.
  - Benefit: nothing on GitHub.
- **Decided 2026-12-09 by the owner: option 1.**

#### 4.6.3 Copy every branch, or only the group tops

- **Option 1: copy all 20 branches plus the 2 extra refs locally; push
  only what the PRs need.**
  - What: 22 local `review/*` tags (20 branches, `review/base`, and R4's
    head `review/arm32/wide128-1`); push only the bases and heads of the
    chosen groups:
    - N = 7: 8 refs (`review/base` and the 7 heads)
    - R2 and R7 only: 4 refs (`review/arm32/elf32-objects`,
      `review/arm32/aapcs32`, `review/arm32/host-runtime`,
      `review/arm32/glue`)
    - N = 5: 6 refs (`review/base`, `review/arm32/encoder`,
      `review/arm32/aapcs32`, `review/arm32/wide128-1`,
      `review/arm32/turn-on`, `review/arm32/glue`)
  - Cost: 22 local tags.
  - Benefit: every part has a named copy for mapping; few refs on
    GitHub.
- **Option 2: push all 22.**
  - What: every copy on the fork.
  - Cost: 22 remote refs to delete later.
  - Benefit: any regrouping later needs no new push.
- **Decided 2026-12-09 by the owner: option 1.**

#### 4.6.4 Why copies at all

- **Option 1: copies (`review/*`), as tags locally and branches on the
  fork.**
  - What: the review PRs use the copies as bases and heads.
  - Cost: 22 local tags and 8 fork branches to make and delete.
  - Benefit:
    - the copies pin the reviewed SHAs: a force-push of the real
      branches after a restack doesn't change what a review PR shows
    - the real fork PRs and stack 32 are never touched
    - findings stay mappable to the exact reviewed code
- **Option 2: review PRs on the real branches.**
  - What: open the N PRs with the real part branches as bases and heads.
  - Cost: a force-push to a real branch (section 3.10, step 8) changes
    the review PR under a running or finished review; findings no
    longer match the code shown.
  - Benefit: nothing to copy or clean up.
- **Decided 2026-12-09 by the owner: option 1.**

#### 4.6.5 `gh repo set-default InvisOn/roc`

- Today no default is set, and `gh` in this checkout resolves to the
  upstream remote, roc-lang/roc.
- The setting is stored in the shared `.git/config`, so it changes `gh`
  in every worktree of this repository, not only one.
- **Option 1: set it for the ultrareview runs, then put it back.**
  - What: `gh repo set-default InvisOn/roc` before step 4.7.6;
    `gh repo set-default --unset` in cleanup (4.9).
  - Cost: while set, every `gh` command in every worktree targets the
    fork; a `gh pr` command meant for upstream goes to the fork instead.
    **Needs the owner's OK.**
  - Benefit: the PR lookup can't land on upstream by mistake.
- **Option 2: don't set it; rely on the full PR URL.**
  - What: always pass `https://github.com/InvisOn/roc/pull/<n>`.
  - Cost: if `/code-review ultra` checks the URL against `gh`'s
    resolved repository ("must point to the repository in your current
    directory"), it may refuse; then fall back to option 1.
  - Benefit: no shared config change.
- **Decided 2026-12-09 by the owner: option 2 first.** The launch dialog shows the PR it
  will review before anything is spent; if it refuses or names the
  wrong PR, cancel and use option 1.

### 4.7 Steps

1. **Freeze.** The ultrareviews run on the stack as it stands. Don't
   restack (section 3.10) between making the copies and the last run.
2. **Make the local copies, as tags.** Tags, so a restack's
   `--update-refs` can't move them (section 3.10, step 1).
   - `tag.gpgsign` is `true` here, so every tag uses `--no-sign` (a
     plain `git tag` stops for a message).
   - `git tag --no-sign review/base 7a684b27af`
   - `git tag --no-sign review/<branch> <branch>` for each of the 20
     branches (for example `review/arm32/encoder`,
     `review/lir/known-tag-jump-scratch`)
   - `git tag --no-sign review/arm32/wide128-1 809e4359ec`
   - Check: `git rev-parse review/<b>^{commit}` equals `<b>` for every
     branch.
3. **Push the copies the PRs need, as branches.** For each base and head
   of the chosen groups (section 4.6.3: 8 refs for N = 7, 4 for R2 and
   R7, 6 for N = 5):
   `git push origin refs/tags/review/<b>^{commit}:refs/heads/review/<b>`.
   **Needs the owner's OK.**
   - Never `git push --tags`: it would push every local tag.
4. **Open the N draft review PRs** on InvisOn/roc, one per chosen group,
   with the bases and heads pushed in step 3 (4.4.1 for the chosen N = 5).
   **Needs the owner's OK.**
   - Title: `review: parts <a>–<b> (do not merge)`.
   - Body: the parts, the commit range, "made for one ultrareview, will
     be closed and deleted", and no `@` mention.
   - Don't add them to stack 32.
   - The fork has no CI (billing lock), so no CI runs start.
5. **Before the first run** (each step once):
   - The owner runs `/web-setup`, if the GitHub CLI login isn't yet
     connected to the Claude account. It links the owner's GitHub
     account to the Claude account. **Needs the owner's OK.**
   - Decide on `gh repo set-default` (decision 4.6.5).
6. **Owner runs** `/code-review ultra https://github.com/InvisOn/roc/pull/<n>`
   per review PR, from `<repo>`. Always the full URL,
   never a bare number. Leave `--no-post` (the default). Runs can go in
   parallel.
   - Before confirming, check the launch dialog:
     - it names the right PR number and title
     - the free runs left and the cost
     - if it shows a line count, that it matches table 4.4 (the docs
       promise a count only for branch reviews)
   - Posting findings to a review PR **needs the owner's OK**, and is
     not needed: findings come back in the session.
7. **Save each run's findings** to
   `<repo>/.workspaces/notes/incremental-plan/reviews/ultra/R<k>.md`,
   as returned.
8. **Map each finding to its commit** (4.8) and add it to
   `reviews/triage.md` with ID `U<k>-<n>`. Apply section 7 in triage.
   R4 findings are rechecked at part 11's tip first (section 4.4).
9. **Clean up** (4.9).

### 4.8 Mapping findings back to the real part and commit

- An ultrareview names `file:line` at the review PR's head.
- The head is a real part's commit (4.2), so:
  - `git blame <base>..<head> -L <line>,<line> -- <file>` gives the
    commit in the group's range that last wrote the line. A line marked
    as from the boundary (`^`) predates the group: note it as context
    and map it to an earlier group.
  - The line's last writer may not be the commit that introduced the
    bug. Follow it with `git log -L <line>,<line>:<file> <base>..<head>`
    to the commit that introduced it.
  - Deleted lines or a missing check:
    `git log -S<text> <base>..<head> -- <file>` finds the commit.
- The commit's # gives its part (table 1.4).
- After a restack, translate with the SHA map (section 3.10, step 5).
- A finding that matches a per-commit finding is merged into it, keeping
  both IDs.
- Fixes then follow section 3.11 (a fresh fixer) and section 3.10.

### 4.9 Cleanup

All of these **need the owner's OK**:

1. Close the N review PRs without merging.
2. Delete the pushed copies on the fork:
   `git push origin --delete refs/heads/review/<b> ...`, with the full
   name of every pushed copy. For the chosen N = 5:
   `git push origin --delete refs/heads/review/base
   refs/heads/review/arm32/encoder refs/heads/review/arm32/aapcs32
   refs/heads/review/arm32/wide128-1 refs/heads/review/arm32/turn-on
   refs/heads/review/arm32/glue`.
3. If decision 4.6.5 set it: `gh repo set-default --unset`, so `gh`
   resolves as before in every worktree.

Local only, no OK needed beyond the plan:

4. Delete the local copies: `git tag -d` on each `review/*` tag.
   (The `backup/p15-before-commits` tag from section 3.10 stays.)
5. Check nothing named `review/` is left:
   `git ls-remote origin 'refs/heads/review/*'` and `git tag --list
   'review/*'` both print nothing.

## 5. Order, the testing plan and the upstream collapse

### 5.1 Options

- **Option 1: per-commit reviews and fixes first, then ultrareviews and
  their fixes, then the testing plan.**
  - What: run section 3, fix and restack, then section 4 on the fixed
    stack, then testing-plan.md once.
  - Cost: slowest; the ultrareviews wait for triage and fixes.
  - Benefit: the paid runs see a cleaner diff and spend their depth on
    what the cheap pass missed; the testing plan runs once on the final
    commits.
- **Option 2: both reviews in parallel, then fix, then the testing
  plan.**
  - What: make the copies and start the ultrareviews while section 3
    runs. Freeze the stack until both are done; triage together.
  - Cost: the ultrareviews spend depth on bugs the per-commit pass would
    have found; more duplicates to merge.
  - Benefit: one triage round and one restack; fastest to a fixed stack.
- **Option 3: testing plan first, then reviews.**
  - What: run testing-plan.md now, then section 3 and 4.
  - Cost: every review fix rewrites commits, so the every-commit,
    every-machine run has to happen again; the Pi runs twice.
  - Benefit: reviewers get real per-commit build and test results.
- **Option 4: section 3 and the desktop part of the testing plan in
  parallel, then ultrareviews, then the full testing plan.**
  - What: the per-commit review runs while the desktop and qemu run
    every check on every current commit (no Pi). Both feed one triage.
  - Cost: an extra desktop and qemu pass on commits the fixes then
    rewrite; the machine is loaded while reviewers run.
  - Benefit: "builds and passes alone" gets a real answer during triage.
- **Decided 2026-12-09 by the owner: option 1.** The reviews and their
  fixes come first, the testing after; they don't run at the same time.
  Section 5.2 lists the steps.

### 5.2 Steps (decided: option 1)

1. **Per-commit reviews** (section 3.1 to 3.8).
2. **Triage with the owner** (section 3.9).
3. **Fixes:** fresh fixers (section 3.11), the owner's review of each
   staged diff, fixup commits, restack, the quick guard and the
   re-reviews (section 3.10). Force-push **needs the owner's OK**.
4. **Ultrareviews on the fixed stack** (section 4, groups Q1 to Q5 in
   4.4.1), then their triage and fixes, the same way as steps 2 and 3.
   Pushes, PRs, `/web-setup`, usage credits and `gh repo set-default`
   **need the owner's OK**. This is still review, so it comes before
   testing.
5. **README edit, if still needed:** decision 5.3 is settled, so edit
   the README's "Ultrareviews" section and steps 7 and 8 of "How each
   PR is made", and add a progress entry, so they say where the free
   ultrareviews went. The edit is shown to the owner before it is
   committed.
6. **The collapse** onto upstream `main` (README, "How each PR is made",
   step 7), with the range-diff check in 5.4.
7. **The full testing plan** on the collapsed branch: desktop and qemu
   first, then the Pis with the owner's OK. Timings, `df`, NZDT ETAs and
   push notifications as in section 3.10, step 6.
8. **Cleanup** (section 4.9), **needs the owner's OK**.

Why the ultrareviews come after the per-commit fixes: they cost real
money after the free runs, and the per-commit pass is cheap per bug.
Spending a paid run on a bug a $2 reviewer would have found is the waste
the README warns about ("a run spent on a PR that still changes is
mostly wasted").

### 5.3 Decision: where the free runs go

The README (steps 7 and 8 of "How each PR is made", the 2026-11-22
change under "Ultrareviews", and the 2026-11-22 progress entry) puts
"both ultrareviews left" on the final collapsed branch. That branch is
the whole stack: about 24,448 lines (histogram) and 48,808 (GitHub),
far over the 8,000-line limit. It can't be ultrareviewed whole.

- **Option 1: free runs on this plan's review PRs, before the
  collapse.**
  - What: spend the free runs (and any paid ones) on R2, R7, ... as in
    decision 4.6.1.
  - Cost: the collapse rewrites every SHA; the reviewed commits are
    not byte-for-byte the ones upstream sees. Needs a check that the
    collapse changed no code (5.4).
  - Benefit: each run sees a diff it can take; findings are fixed
    while the stack is still easy to change.
- **Option 2: free runs after the collapse, on slices of the collapsed
  branch.**
  - What: after the collapse, make review PRs over ranges of the
    collapsed branch (the same grouping) and run them there.
  - Cost: the collapse itself still needs its own review PRs and
    pushes; any finding means rewriting the collapsed branch and
    rerunning its checks; findings come late, just before upstream.
  - Benefit: the reviewed SHAs are exactly the ones upstream gets.
- **Option 3: keep the README as written.**
  - What: one run on the whole collapsed branch.
  - Cost: refused for size (48,808 lines); the run may still count.
  - Benefit: none.
- **Decided 2026-12-09 by the owner: option 1.** The owner's choice of N = 5 review PRs
  (4.6.1) follows it: this plan overrides the README's use of the free
  runs, and the README gets a matching edit (5.2, step 5).

### 5.4 Where this plan sits relative to the collapse

- This plan runs on the fork stack, **before** the collapse (README,
  "How each PR is made", step 7).
- The collapse rewrites every SHA. So after it:
  - Run `git range-diff 7a684b27af..arm32/glue <upstream main>..<collapsed
    branch>` and record it under `reviews/`. It must show every commit
    with no code change (only the base moves). Any code change, from a
    conflict or from new upstream code, gets its own per-commit review
    (section 3) before upstream.
  - Extend the SHA map (section 3.10, step 5) to the collapsed SHAs.
- **The full testing plan, Pis included, runs once, on the collapsed
  branch** (5.2, step 7), because that is the code upstream gets. Before
  it, the only builds are the quick guard after each restack (section
  3.10, step 6).
  - If the owner wants the Pi run before the collapse instead, it is
    valid only if the range-diff above shows the collapse changed no
    code.

## 6. Facts not verified

1. **How many free ultrareviews are left.** Settled: the owner has 3
   (confirmed 2026-12-09). The launch dialog still shows the number
   before each run.
2. **How PR mode counts lines.** The docs say a too-large PR is refused
   with its file and line counts, but not whether they are GitHub's
   counts (git's default diff) or a smarter diff. This plan assumes
   GitHub's, the stricter one. If it uses a histogram-like diff, part 11
   need not be split.
3. **That PR mode reviews against the PR's own base branch**, not the
   repository's default branch. Expected from "reviews the pull
   request", but not stated in the docs.
4. **That the launch dialog shows a PR's line count.** The docs promise
   it only for branch reviews.
5. **Branch mode on this repository.** The 100 MB bundle limit and the
   fallbacks are documented; what they do to a review of a commit range
   is not.
6. **`gh stack view 32`.** Not readable here; the order comes from the
   PRs' bases. Stack 32 may still list PRs differently.
7. **Cost and time per reviewer** (section 3.7) are estimates, not
   measurements. Measure the first batch and update them.

## 7. Extra review rules

- **Status: added by the owner on 2026-12-09.**
- Every per-commit reviewer (section 3.3, item 10) and every triage of
  per-commit and ultrareview findings (section 3.9, step 6; section
  4.7, step 8) applies every rule listed here.
- The rules are the owner's, kept in the owner's words.

Rules:

- **Nitpick everything.** No issue is too small: typos, whitespace,
  naming, comment/docstring wording, import order, dead code,
  formatting, style, trivia. Report every single one.
- Check accuracy of all affected comments, doc comments, and
  docstrings.
- Flag side effects (I/O, shared-state mutation, clock/randomness/env
  access) leaking into core logic.
- **Review for consistency with established patterns:**
  - Search the codebase for how similar problems are already solved
    (naming, structure, error handling, base classes, helpers, test
    style) and flag code that departs from them without a clear
    reason.
  - Flag new code that re-implements something an existing utility,
    helper, or base class already provides; point to the existing one
    with its path and line number.
  - Cite at least one existing example (path and line number) for
    every consistency finding. If the codebase has no clear pattern,
    say so instead of inventing one.
- **Review for placement (is the code in the right place?):**
  - Check each new or moved function, class, and file sits in the
    module, package, or layer that owns that responsibility.
  - Flag code that creates an unwanted dependency direction (e.g. core
    importing shell, lower layer importing higher layer) or a circular
    import.
  - Flag logic that belongs next to related existing code but was
    placed elsewhere; suggest the target path, citing the neighbouring
    code.
- **Review whether every test is needed:**
  - Flag tests that duplicate another test's coverage (same code path,
    same assertion) without adding a new case; suggest merging or
    deleting.
  - Flag tests that only exercise third-party/framework behaviour,
    trivial getters, or implementation details instead of observable
    behaviour.
  - Flag near-identical tests that should be one parametrised test.
  - Also flag missing tests for new behaviour, edge cases, and error
    returns.
- **CONCERN GATING:** Never list a "concern", "issue", or "problem"
  until verified actually wrong. Investigate first, then classify.

How the rules fit the rest of the plan:

- **Paths and lines** in consistency and placement findings are given
  at the reviewed commit, so the owner can open them in the commit's
  worktree.
- **Concern gating** applies to every finding, nits included: each one
  names the line and says what is wrong there, checked, not guessed.
- **Nits still go to the owner one by one** (section 3.9, step 5). No
  nit is applied without its OK.
- **Zig and Roc terms:** "class" and "base class" mean the codebase's
  structs, namespaces and shared helpers; "parametrised test" means one
  test looping over a table of cases, as existing table tests do.
