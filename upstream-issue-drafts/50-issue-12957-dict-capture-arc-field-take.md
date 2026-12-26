# Draft: issue 12957's dict-capture test panics in ARC at `--opt=size`/`speed`

> **Status 2026-12-26:** the panic is fixed by PR 14034 (merged 2026-12-19), and 13722, the same panic, is closed. Both tests still failed in the Nightly Gate of 2026-12-21 (run 50916040766), on allocations: "twice 100, deep 100" where 0 is expected. Since then those Linux and macOS jobs stop at earlier failures and Windows skips the tests, so whether they still fail is unknown. No open issue found.

> **Upstream or ours:** Upstream. Upstream `main` at `444f83c5ba` fails both cases with the same panic.

> **Relevance to our arm32 work:** None. LLVM paths only. Found by the phase A test run at our tip `5cf6e24bc6` (2026-12-15).

Not filed. For roc-lang/roc. Possibly a reopen of 12957 rather than a new issue.

| | |
|---|---|
| Still an issue? | Yes (2026-12-15, upstream `main` `444f83c5ba`, run on x86_64). |
| Already upstream? | 12957, the original issue, is closed. No issue found for the allocation counts (searched 2026-12-26). |
| Fixed on our stack? | No. Not our code. |
| Before filing | Rerun on current `main`. |

---

**Title:** "a closure's captured record of a dict updates the dict in place" panics in ARC at `--opt=size`/`speed`

**What happens**

- The regression tests for 12957, "issue 12957: a closure's captured record of a dict updates the dict in place (size)" and "(speed)", abort while compiling `test/alloc-count/app_closure_dict_capture.roc`:
  ```
  Roc hit an internal compiler error. ...
    post-check    arc
  thread ... panic: ARC field take reached an absent aggregate resource
  src/lir/arc.zig:8812:41 in takeResidualField
  src/lir/arc.zig:3628:68 in processSolveSegment
  src/lir/arc.zig:3434:71 in solveProcSummaries
  src/lir/arc.zig:1885:40 in plan
  ```
  (Line numbers at `444f83c5ba`.)
- The other 12957 tests (record of lists, nested captures, the inliner-declined call) pass.

**How to see it**

- `roc --opt=speed --no-cache test/alloc-count/app_closure_dict_capture.roc` with a Debug compiler.
- Or `zig build run-test-cli -- --suite subcommands --include-llvm --filter "issue 12957: a closure's captured record of a dict"`
- Failed in every run at our tip (once on the desktop, the suite run plus 3 reruns on the laptop) and once on upstream `main` `444f83c5ba`.

**Environment**

- OS: Pop!_OS 24.04 LTS, x86_64 (two machines), Zig 0.17.1.
- Logs (ours): `reviews/testing-tip/logs/laptop/laptop-upstream-444.log` lines 557-665.

## Rechecked on upstream main b165e7051f (2026-12-15)

- Still fails at size and speed, 3 of 3: `ARC field take reached an absent aggregate resource`.
