# Draft: the LLVM backend segfaults when a string pattern capture outlives its heap source

> **Status 2026-12-26:** still applies (upstream `main` `8cff64c759`, from reading): nothing on `main` fixes it. Someone else's PR 14038 fixes this kind of bug. It is open and no longer a draft. Check this draft's program against it before filing.

> **Upstream or ours:** Upstream compiler bug, in the LLVM backend (`--opt=size` and `--opt=speed`). It reproduces on upstream `main` `b165e7051f` with the small program below, with no arm32 code involved.

> **Relevance to our arm32 work:** our fx spec `test/fx/string_pattern_captures.roc` (added in our commit `5d0d67be95`, extended in `999c5e1363`) contains this pattern, so it fails the `[speed]` run of the platforms suite. Without its "capture outlives its source" case the spec passes on all four backends on upstream `main` (2 of 2 runs). How to land the spec is the owner's decision (N2 in `reviews/testing-tip/phase-a.md`). Since then the case moved out of the fx spec into the arm32 linked tests (`b37495cd21`).

Not filed. For roc-lang/roc.

| | |
|---|---|
| Still an issue? | Yes. 2026-12-15, upstream `main` `b165e7051f`: the small program segfaults at size and speed, 3 of 3 runs; our full spec segfaults at speed, 3 of 3 runs. Also at `444f83c5ba`. |
| Already upstream? | No match found. `gh search issues --repo roc-lang/roc` for "opt=speed segfault string", "string pattern capture", "string match capture speed" and "SIGSEGV speed capture" returned nothing (2026-12-15). |
| Fixed on our stack? | No. Not our code: our stack does not touch the code this goes through on x86_64. |
| Before filing | Nothing left to run. Recheck on the newest `main` if filing much later. |

---

**Title:** LLVM backend: a string pattern capture returned from a function segfaults once its heap source is dropped

**What happens**

- A function matches a heap string against a string pattern with captures and returns one capture. The caller drops the source string after the call and keeps the capture.
- At `--opt=size` and `--opt=speed`, the program segfaults when it prints the capture:
  ```
  Segmentation fault (SIGSEGV) in this Roc program.
  ```
  (exit code 139)
- The interpreter and `--opt=dev` print the capture.

**Small program**

Save it as `test/fx/<name>.roc`, so the fx test platform resolves, and give it the stdin line `right-etc`:

```roc
app [main!] { pf: platform "./platform/main.roc" }

import pf.Stdout
import pf.Stdin

main! = || {
    tail = Stdin.line!()
    kept = left(Str.concat("foo-a-much-longer-inner-left-part-baz-", tail))
    Stdout.line!(kept)
}

left = |s|
    match s {
        "foo${bar}baz${_qux}etc" => bar
        _ => "miss"
    }
```

- Expected output: `-a-much-longer-inner-left-part-`
- The source is built from stdin so that it is a heap string at run time. A capture of a heap source is a slice of it, so the capture has to keep the source's allocation alive after `left` returns and the source is dropped.

**How to run it with the repo's test runner**

Add a spec to `src/cli/test/fx_test_specs.zig`:

```zig
.{
    .roc_file = "test/fx/<name>.roc",
    .io_spec = "0<right-etc|1>-a-much-longer-inner-left-part-",
    .description = "a string pattern capture outlives its heap source",
},
```

then run:

```
zig build run-test-cli -- --include-llvm --verbose --filter <name>
```

Result on `main` `b165e7051f` (3 runs, the same each time):

```
  PASS  test/fx/<name>.roc [interpreter]
  PASS  test/fx/<name>.roc [dev]
  run failed   test/fx/<name>.roc [size]
        exit code 139
        stderr: Segmentation fault (SIGSEGV) in this Roc program.
  run failed   test/fx/<name>.roc [speed]
        exit code 139
        stderr: Segmentation fault (SIGSEGV) in this Roc program.
2 passed, 2 run failed (4 total)
```

**What it is not**

- Matching captures from a small (inline) source, from a heap source whose capture is used before the source is dropped, and a pattern that misses all work at size and speed.

**Environment**

- Pop!_OS 24.04 LTS, x86_64, Zig 0.17.1.
- roc-lang/roc `main` at `b165e7051f`, built from source (Debug compiler).
