# Draft: the glue unit image cache test fails under `--glue-opt size` and `speed`

> **Status 2026-12-26:** still applies (upstream `main` `8cff64c759`, from reading): `unitImageRunApplies` (`src/cli/main.zig:6911`) still returns false unless `--opt=dev`, and the test is still there. Not run on upstream. No issue or PR found.

> **Upstream or ours:** Upstream test. The test body, `unitImageRunApplies` and the `--glue-opt` plumbing are the same at upstream `main` `444f83c5ba` as at our tip (compared with `diff`). Not yet run on upstream.

> **Relevance to our arm32 work:** None. Found by the phase A run at our tip `5cf6e24bc6` (2026-12-15), which runs the glue suite at every `--glue-opt`.

Not filed. For roc-lang/roc.

| | |
|---|---|
| Still an issue? | Yes at our tip (2026-12-15): 4 of 4 runs at each of `size` and `speed` on the desktop, and the suite run on the laptop. |
| Already upstream? | No issue or PR found (searched 2026-12-26). |
| Fixed on our stack? | No. Not our code. |
| Before filing | Run it once on upstream `main`. |

---

**Title:** "glue spec runs from cached unit images" fails under `--glue-opt size` and `--glue-opt speed`

**What happens**

- `zig build run-test-cli -- --suite glue --glue-opt size --filter "glue spec runs from cached unit images"` fails every time:
  ```
  run failed   glue spec runs from cached unit images and rebuilds only what an edit changes
        the glue run reported no unit cache work
        stdout: Glue spec returned 1 file(s):
  ```
- The same with `--glue-opt speed`. It passes with the default and with `--glue-opt dev`.

**Why**

- `--glue-opt` adds `--opt=<mode>` to every `roc glue` command the runner makes (`buildRocArgv`, `src/cli/test/parallel_cli_runner.zig`), including this custom test's runs.
- A glue spec runs from unit images only at `--opt=dev`: `unitImageRunApplies` returns false when `opt != .dev` (`src/cli/main.zig`).
- So at `size` and `speed` there is no unit image work, `roc glue --verbose` prints no `Boxy objects:` line, and `parseGlueUnitWork` finds nothing.
- CI never passes `--glue-opt`, so CI never sees it.

**Possible fix**

- The test passes `--opt=dev` itself (`glueArgsContainOpt` then leaves it alone), or skips when the glue mode is not default or dev.
