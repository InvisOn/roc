# Draft: upstream `main` fails 4 of its own `run-test-cli` tests at `--opt=speed`/`size` with ARC invariant panics

> **Status 2026-12-26:** the four panics are fixed by PR 14034 (merged 2026-12-19). In the Nightly Gate of 2026-12-20 (run 50668546404) the two padded nominal tests pass. The two dict capture tests still failed in the one of 2026-12-21, on allocation counts: see draft 50. Nothing is left here that draft 50 doesn't cover.

> **Upstream or ours:** Upstream. Reproduces with upstream `main` `0107675934` alone (built on the desktop, Debug), with none of our commits.

> **Relevance to our arm32 work:** our rebased tip `73269f0344` (on `0107675934`) shows the same 4 failures in `run-test-cli`. They are x86_64 LLVM runs, not arm32. Our stack changes one LIR file (`src/lir/known_tag_jump.zig`, 14 lines); the old tip on `444f83c5ba` passed these tests.

Not filed. For roc-lang/roc.

| | |
|---|---|
| Still an issue? | Yes on `0107675934` (2026-12-16). Not checked on newer `main`. |
| Already upstream? | Partly. The closure case has the same panic as open issue 13722 (different program). The padded-record case has the same certifier message as 13720, closed 2026-12-14, and 13304, closed 2026-11-21: possibly a regression. `gh search issues` for "absent aggregate resource", "proven to hold discriminant", "app_closure_dict_capture", "boxy_padded_records" (2026-12-16). |
| Fixed on our stack? | No. Not our code. |
| Before filing | Recheck on the newest `main`; if 13722 is fixed by then, recheck the closure case. Consider commenting on 13722 instead of a new issue for that half. |

---

**Title:** `run-test-cli` on `main`: 4 tests panic in ARC at `--opt=speed`/`--opt=size` (`boxy_padded_records`, `app_closure_dict_capture`)

**Failing tests** (`zig build run-test-cli -- --include-llvm`, `main` `0107675934`):

| Test | Result |
|---|---|
| echo platform: a padded nominal keeps its declared order (size, --specialize=no) | panic, 3 of 3 runs |
| echo platform: a padded nominal keeps its declared order (speed, --specialize=no) | panic, 3 of 3 runs |
| issue 12957: a closure's captured record of a dict updates the dict in place (speed) | panic, 3 of 3 runs |
| issue 12957: a closure's captured record of a dict updates the dict in place (size) | panic in the suite run; passed 3 of 3 single reruns |

**Reproduce** (after `zig build update-test-fixtures`):

```sh
roc --opt=speed --specialize=no --no-cache test/echo/boxy_padded_records/main.roc
# ARC: proc=44 stmt=4725: payload read of discriminant 1 on a value proven to hold discriminant 0
# failure context: proc=44 name=boxy.codec.parse_helper

roc --opt=speed --no-cache test/alloc-count/app_closure_dict_capture.roc
# thread … panic: ARC field take reached an absent aggregate resource
# src/lir/arc.zig:8964 takeResidualField
# src/lir/arc.zig:3671 processSolveSegment
# src/lir/arc.zig:3477 solveProcSummaries
# src/lir/arc.zig:1893 plan
```

**Expected:** both compile and run as at `--opt=dev` and with the interpreter (those variants pass in the same suite run).
