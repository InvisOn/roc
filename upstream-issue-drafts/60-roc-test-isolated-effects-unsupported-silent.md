# Draft: `roc test` exits 1 in silence when a platform cannot run `expect!` on this machine

> **Status 2026-12-26:** can't tell without a run: the code path is unchanged (upstream `main` `8cff64c759`: `src/cli/main.zig:18344`, `18814` and `18839`). No issue or PR found.

> **Upstream or ours:** Most likely upstream. Seen on our branch tip (`d44ae943d0` plus two test-platform commits) with a native x86_64 Debug `roc`, and with the arm32 `roc` under qemu. The branch does not change `src/cli/CliCtx.zig` or `src/cli/CliProblem.zig`. Not yet checked with an upstream build.

> **Relevance to our arm32 work:** Before fx-open listed arm32musl, `roc test` of an `expect!` there on arm32 hit this. It is the "before" of that change, and it printed nothing.

Not filed. For roc-lang/roc.

**What happens**

- A platform declares isolated inputs, but for no target this machine runs.
- `roc test app.roc` with an `expect!` exits 1 and writes nothing to stdout or stderr (checked with `strace -f -e trace=write,writev,pwrite64,pwritev,pwritev2`).
- Expected: the "Platform Cannot Run Effectful Expects" report (`createIsolatedEffectsUnsupportedReport`, `src/cli/CliProblem.zig:1045`).
- `--pure=only` on the same file passes, so checking is fine.

**Where**

- `requireIsolatedTestLink` returns `ctx.fail(.{ .isolated_effects_unsupported = ... })` (`src/cli/main.zig:18579`).
- Its caller calls `reporter.fail()` and returns the error (`src/cli/main.zig:18188`).
- The top-level handler should render problems (`src/cli/main.zig:1379-1389`). Something between loses the report or its output. Not traced further.

**Repro** (native x86_64 Linux)

1. Copy `test/fx-open` to a scratch directory.
2. In its `platform/main.roc`, delete the `x64musl` and `x64v1musl` lines.
3. `roc test --no-cache effectful_expects.roc` there. Expected: the report and exit 1. Actual: no output, exit 1.
