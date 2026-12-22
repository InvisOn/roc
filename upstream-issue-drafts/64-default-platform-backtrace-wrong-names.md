# The default platform's crash backtrace names the wrong functions at `--opt=size` and `--opt=speed`

> **Status 2026-12-22:** seen on x86_64 with a Debug compiler on our branch at `d42e0d80ea`, on upstream `main` `7b23e01d28`. Not filed. No existing issue or PR found.

> **Upstream or ours:** Most likely upstream, since it happens on `x64musl` too. Not checked with an upstream build.

**What happens**

- `test/echo/crash.roc` prints a line with `echo!` and then crashes in `main!`.
- At `speed` the backtrace shows only `Echo.line!`, three times. `main!` is missing.
- At `size` it shows `Echo.line!` four times and `main!` once, and the first line is `Echo.line!`.
- Expected: `main!`, where the crash is, and no `Echo.line!`, which had already returned.
- At `dev` there is no backtrace at all.
- The cause has not been traced.

**Repro** (x86_64 Linux)

    roc build --no-cache --opt=speed --target=x64musl --output=crash test/echo/crash.roc
    ./crash

    Backtrace:
      Echo.line!
      Echo.line!
      Echo.line!
