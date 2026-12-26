# Draft: The LLVM backend returns an error when its builder is missing, instead of asserting

> **Status 2026-12-26:** still applies (upstream `main` `8cff64c759`, from reading): now 120 `builder` lines, 114 `wip` lines and 101 calls to `builderAndWip` (line 14601). Upstream PR 14096 has the same numbers. No issue or PR found.

> **Upstream or ours:** Upstream. Found by the automated review of fork PR 23 (2026-12-02), which flagged one new copy of the pattern. PR 23 did not create the problem: it only swapped one copy for another.

> **Relevance to our arm32 work:** None. arm32 does not use the LLVM backend. Worth knowing so that our PRs do not copy the pattern.

Not filed. For roc-lang/roc.

| | |
|---|---|
| Still an issue? | Yes, on upstream `main` at `5d70fbd339` (2026-12-02), by reading the code. Nothing was run. |
| Already upstream? | No issue or PR found (searched 2026-12-26). |
| Fixed on our reference branch? | No. |
| Before filing | Check that nothing outside code generation can reach these lines with no builder set, which would make it a user-facing failure rather than an invariant. Decide whether to file it at all or offer a fix, since a fix touches about 330 lines. |

---

**Title:** LLVM backend: a missing builder or function is returned as `error.CompilationFailed` instead of asserted

**What happens**

`MonoLlvmCodeGen` keeps the LLVM builder and the function being written in two optional fields, `builder` and `wip` (`src/backend/llvm/MonoLlvmCodeGen.zig:323-324`). The entry points set them, and `defer` clears them (for example lines 930-931, 1106-1107, 1129-1130 and 1925). Each code generation helper then reads them like this:

```zig
const builder = self.builder orelse return error.CompilationFailed;
```

Code generation runs only while they are set, so a null here means a compiler bug. design.md ("A compiler invariant is ...", around line 235) and AGENTS.md say a compiler invariant is a debug-only assertion in Debug builds and `unreachable` in release builds, and that no stage adds release-build error returns for one. These lines are release-build error returns.

**Where** (upstream `main` at `5d70fbd339`)

- `self.builder orelse return error.CompilationFailed`: 117 lines in `src/backend/llvm/MonoLlvmCodeGen.zig`.
- `self.wip orelse return error.CompilationFailed`: 115 lines.
- `builderAndWip` (line 13823) does both, and its 100 callers inherit the error return.

The file has 270 `orelse return error.CompilationFailed` in all. The other 38 include lookups in `proc_registry`, `fast_registry` and `runtime_error_func` (for example lines 1902, 2385, 2718 and 3450), plus checks such as `if (arg_layouts.len != arg_locals.len) return error.CompilationFailed` (line 2466). They look like invariants too, but this draft does not claim each one is. Some, such as line 1041 (a non-Linux target) and lines 3595-3596 (writing the IR file), are real user-facing failures and are correct.

**Why it matters**

A compiler bug here comes out as an ordinary compile failure, for example "Error: Compilation failed" from `roc glue` (`src/glue/glue.zig:145`), with nothing to say an internal assumption broke. A Debug build gives no assertion and no stack trace at the point where the assumption failed. It also keeps the pattern going: each new helper copies it.

**Suggested fix**

Make `builder` and `wip` accessors that assert in Debug builds and are `unreachable` in release, with the `//` comment design.md requires naming the invariant: "code generation runs only between the entry point's set and its deferred clear". Then remove `error.CompilationFailed` from the helpers' error sets where nothing else returns it. No generated code changes.

**How to reproduce**

It can't be triggered without a compiler bug. It shows up when reading the code:

```sh
grep -c 'self.builder orelse return error.CompilationFailed' src/backend/llvm/MonoLlvmCodeGen.zig
grep -c 'self.wip orelse return error.CompilationFailed' src/backend/llvm/MonoLlvmCodeGen.zig
grep -n -A5 'fn builderAndWip' src/backend/llvm/MonoLlvmCodeGen.zig
```
