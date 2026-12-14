# Draft: ARC panics in `boxy.codec.parse_helper` at `--opt=size`/`speed` with `--specialize=no`

> **Upstream or ours:** Upstream. Upstream `main` at `444f83c5ba` fails the same 4 tests with the same message.

> **Relevance to our arm32 work:** None. It is in the LLVM paths (`size`, `speed`), which arm32 does not use. Found by the phase A test run at our tip `5cf6e24bc6` (2026-12-15).

Not filed. For roc-lang/roc.

| | |
|---|---|
| Still an issue? | Yes (2026-12-15, upstream `main` `444f83c5ba`, run on x86_64). |
| Already upstream? | Not searched yet. |
| Fixed on our stack? | No. Not our code. |
| Before filing | Search issues and PRs; rerun on current `main`. |

---

**Title:** ARC panics in `boxy.codec.parse_helper` at `--opt=size`/`speed` with `--specialize=no`

**What happens**

- Two echo platform tests abort with an ARC invariant at `--opt=size` and `--opt=speed`, both with `--specialize=no`:
  - "echo platform: a padded nominal keeps its declared order" (`test/echo/boxy_padded_records/main.roc`)
  - "echo platform: Json keeps record field names" (`test/echo/json_record_field_names.roc`)
- Both print the same message from the same procedure:
  ```
  signal 6
  stderr: ARC: proc=39 stmt=4397: payload read of discriminant 1 on a value proven to hold discriminant 0
  failure context: proc=39 name=boxy.codec.parse_helper
  ```
  (The Json test: `proc=86 stmt=7045`, same text, same `boxy.codec.parse_helper`.)
- The same programs pass with `--opt=interpreter` and `--opt=dev` (`--specialize=no`), and with every backend at `--specialize=yes`.
- The compiler is a Debug build (the run-test-cli default), so the invariant is checked.

**How to see it**

- `zig build run-test-cli -- --suite echo --include-llvm --filter "a padded nominal keeps its declared order" --filter "Json keeps record field names"`
- Or one case: `roc --opt=size --specialize=no --no-cache test/echo/boxy_padded_records/main.roc`
- Failed in every run at our tip (once on the desktop, the suite run plus 3 reruns on the laptop) and once on upstream `main` `444f83c5ba` (x86_64 Linux, Zig 0.17.1).

**Environment**

- OS: Pop!_OS 24.04 LTS, x86_64 (two machines).
- Logs (ours): `reviews/testing-tip/logs/laptop/laptop-upstream-444.log` and `laptop-both-rerun{1,2,3}.log`.

## Rechecked on upstream main b165e7051f (2026-12-15)

- "a padded nominal keeps its declared order" (size, speed; `--specialize=no`) still fails, 3 of 3, same message.
- "Json keeps record field names" now passes at size and speed: drop it from this issue.
