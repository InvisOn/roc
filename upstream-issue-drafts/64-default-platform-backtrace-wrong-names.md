# The default platform's crash backtrace names the wrong functions at `--opt=size` and `--opt=speed`

> **Status 2026-12-26:** reported by someone else as issue 14421 (2026-12-23), open, with the cause: the backtrace table gives every function an end address of 0. Don't file this one. Still applies (upstream `main` `8cff64c759`, from reading): `emitDefaultPlatformBacktraceTable` (`src/backend/llvm/MonoLlvmCodeGen.zig:1341`).

> **Upstream or ours:** Upstream: issue 14421 shows it with a nightly build.

**What happens**

- `test/echo/crash.roc` prints a line with `echo!` and then crashes in `main!`.
- At `speed` the backtrace shows only `Echo.line!`, three times. `main!` is missing.
- At `size` it shows `Echo.line!` four times and `main!` once, and the first line is `Echo.line!`.
- Expected: `main!`, where the crash is, and no `Echo.line!`, which had already returned.
- At `dev` there is no backtrace at all.
- We didn't trace the cause. Issue 14421 has it.

**Repro** (x86_64 Linux)

    roc build --no-cache --opt=speed --target=x64musl --output=crash test/echo/crash.roc
    ./crash

    Backtrace:
      Echo.line!
      Echo.line!
      Echo.line!
