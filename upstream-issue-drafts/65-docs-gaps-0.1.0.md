# Docs gaps in Roc 0.1.0: 104 missing, incomplete or wrong topics, with examples

> **Status 2026-12-22:** checked against release 0.1.0 (`roc version`: `Roc compiler version 0.1.0`, x86_64 Linux), and reviewed a second time: every example was run again from this file, and every gap was compared with the live pages. Not filed. All open issues and PRs in `roc-lang/roc` were searched, and the closed ones updated since June 2026; also the open ones in `roc-lang/www.roc-lang.org` and `roc-lang/examples`. No issue covers a whole gap. Too long for one issue body (GitHub allows 65,536 characters): leave out these notes, file the rest above the first "Details" heading as the issue body, and post each "Details: …" section as its own comment.

> **Rechecked 2026-12-26:** still not filed, and 0.1.0 is still the newest release. The states of the issues and PRs listed under "Related issues and PRs" were updated. The gaps themselves weren't checked again. Two issues we filed since then overlap: 14948 (builtins with no docs, such as `Iter.custom` and `Json.parse`) with 73, 74 and 84, and 14947 (wrong texts in the docs of the builtins) with 81. PR 14899, merged 2026-12-25, documents the REPL on `main` (9).

> **Upstream or ours:** Upstream. All docs and behaviour here are upstream's.

## Summary

The live docs at https://www.roc-lang.org/docs/stable/ are for release 0.1.0. This issue lists 104 topics that a 0.1.0 user can't learn from them, or where they say something 0.1.0 doesn't do.

- Each gap says what is missing or wrong, and where a reader would look for it.
- 91 gaps have an example run with the 0.1.0 `roc`; the exact command and output are pasted in.
  - 88 run a small program or project, the REPL or the language server; 3 (2, 4 and 7) show mostly `--help` output.
  - 13 have no example, because they need a platform host or a published package, or are about missing text or the install script. Each says what is missing.
- The examples need no platform: they are apps with no header (`main! = |args| ...`), or use `roc check`, `roc test`, `roc repl`, `roc fmt` or `roc bundle`.
- Commands were run with `--no-cache` where the command takes it, and with `NO_COLOR=1`.
- Exit codes in the examples: 0 means success, 1 an error, 2 success with warnings.
- The details are grouped by area in the comments below. Happy to split any of them into separate issues.

Related issues and PRs. None covers a whole gap:

- Would cover part of a gap:
  - Issue 10538 (supported systems and hardware requirements): 5 and 8.
  - Issue 12412 (document compile-time evaluation with partly known arguments): 44.
  - Issue 5096 (an example for every builtin function): 73 and 84.
  - Issue 14948 (builtins with no docs): 73, 74 and 84.
  - Issue 14947 (wrong texts in the docs of the builtins): 81.
  - PR 14899 (REPL reference page, merged on `main` after 0.1.0): 9.
  - roc-lang/examples PR 333 (platform authoring example, open): 100.
  - roc-lang/examples PR 257 (update TryOperatorDesugaring, open): 88.
  - roc-lang/examples issue 240 (example that sorts strings): 71.
- Would change the behaviour a gap describes:
  - Issue 13892 (allow header-only keywords as names, closed; done on `main` after 0.1.0): 25.
  - Issue 12666 (implement `..[]`): 95.
  - Issue 13614 (`Dec.from_str` rejects hex): 81.
  - Issue 12561 (add `Dec.times_try`) and issue 13843 (`Dec.negate` wraps around, closed; changed on `main` after 0.1.0): 79.
  - Issue 13612 (two releases of one package): 98.
  - Issue 13666 (cache size limit) and issue 12105 (building offline): 17.
  - Issue 13932 (replace an installed app): 7.
  - Issue 11800 (rename `roc experimental-lsp`): 14.
- About the same error message or behaviour:
  - Issue 7667 (comparing two strings): 71.
  - Issue 11036 (effectful and pure callbacks): 42.
  - Issue 13734 and its PR 14128 (infinite type message, merged on `main` after 0.1.0): 99.
  - Issue 13844 (NaN in `F64.max` and `F64.min`): 54.
- About the docs in general: issue 11524 (put the mini-tutorial on the website).
- Issue 14149 (docs for the new `expect` output) is about `main`, not 0.1.0, so it isn't repeated here.

### The ten that matter most

Ranked by how likely a user is to hit them and how hard they are to work out alone.

1. Warnings make `check`, `build`, `test` and running an app exit with code 2 (gap 1).
2. Strings and floats can't be sorted with `.sort()`, and strings can't be compared with `<` (gap 71).
3. `Json.to_str` rejects floats; `Json.to_str_try` is never mentioned (gap 72).
4. A function stored in a record field must be called as `(r.f)(x)` (gap 21).
5. The install page's next step fails if you press Enter at the installer's PATH question (gap 6).
6. `roc app.roc` hot reloads by default, and `/fast` calls hot loading a future feature (gap 2).
7. Two example pages pass arguments with `roc -- …`, which doesn't work (gap 3).
8. A pure function annotated `->` is rejected where `=>` is expected (gap 42).
9. Default builds need a recent CPU, and no docs page lists the targets (gaps 5 and 8).
10. Platform authors lack the basic contract: host functions, argument ownership, and a `provides` example that compiles (gaps 89 to 91).

### Checklist

**Command line and tooling**

- [ ] 1. Warnings make commands exit with code 2
- [ ] 2. Hot reload and `--watch`
- [ ] 3. Passing arguments to an app
- [ ] 4. Optimisation levels
- [ ] 5. CPU needed by default builds
- [ ] 6. Installer and PATH
- [ ] 7. Installing and running apps by URL
- [ ] 8. Target list and cross-compiling
- [ ] 9. REPL commands
- [ ] 10. Environment variables and colour
- [ ] 11. Nightly builds
- [ ] 12. `roc fmt` options and rewrites
- [ ] 13. Debugging with gdb or lldb
- [ ] 14. Language server features
- [ ] 15. What `roc test` counts and its options
- [ ] 16. `roc test` on a file without `main!`
- [ ] 17. Cache locations
- [ ] 18. `roc bump` usage
- [ ] 19. Other flags and commands
- [ ] 20. `--watch` and `--timings` when running an app

**Language: syntax**

- [ ] 21. Calling a function stored in a record field
- [ ] 22. The `...` placeholder
- [ ] 23. What can follow `|>`
- [ ] 24. Record builders
- [ ] 25. Reserved words
- [ ] 26. Unsetting an optional field
- [ ] 27. Doc comment rules
- [ ] 28. Code in doc comments
- [ ] 29. Module doc comments
- [ ] 30. `var $x` without a value
- [ ] 31. Destructuring an optional field
- [ ] 32. Type suffix on string literals
- [ ] 33. Spaces around `-`
- [ ] 34. The list of expression types
- [ ] 35. Leading zeros
- [ ] 36. Renaming in `exposing`
- [ ] 37. Function types with no arguments, or that return functions
- [ ] 38. Precedence of comparison operators
- [ ] 39. The same name twice in one pattern
- [ ] 40. Warnings for a redundant `return` and a trailing `?`
- [ ] 41. Byte order mark

**Language: types and behaviour**

- [ ] 42. A pure function passed where `=>` is expected
- [ ] 43. Evaluation order
- [ ] 44. Which crashes become compile errors
- [ ] 45. Using a name on its own right-hand side
- [ ] 46. Passing a narrower tag union where a wider one is expected
- [ ] 47. Return types are already open
- [ ] 48. Warning on a constant `if` condition
- [ ] 49. Warning on an endless loop
- [ ] 50. An inline `expect` that fails at compile time
- [ ] 51. `Str.inspect` on an opaque value
- [ ] 52. Types declared inside functions
- [ ] 53. Mutual recursion between local functions
- [ ] 54. NaN and `==`
- [ ] 55. Number literals that don't fit their type
- [ ] 56. When `map` can be derived
- [ ] 57. Derived methods can't be used as values
- [ ] 58. Updating a nominal record
- [ ] 59. Names of builtin types
- [ ] 60. An exposed type that uses a private type
- [ ] 61. `expect` inside a type's `.{ }` block
- [ ] 62. `//` and `%` with negative numbers
- [ ] 63. `foo : _` for a method the compiler can't derive
- [ ] 64. An annotation with no value
- [ ] 65. `where` clause details
- [ ] 66. Unused type parameters
- [ ] 67. Using a nominal type through an alias
- [ ] 68. Where `??` field defaults are allowed
- [ ] 69. A crash inside an `expect`
- [ ] 70. `dbg` in optimised builds

**Builtins and JSON**

- [ ] 71. Sorting and comparing strings, floats, tuples and records
- [ ] 72. `Json.to_str` rejects floats
- [ ] 73. JSON functions with no doc comment
- [ ] 74. `Iter.custom`: yielding more items than promised crashes
- [ ] 75. `Iter.custom`: the crash message doesn't point at the count
- [ ] 76. JSON form of tags with payloads
- [ ] 77. "Record Fields Not Known" error
- [ ] 78. Writing your own format
- [ ] 79. Which operations crash
- [ ] 80. Sort stability
- [ ] 81. What number parsing accepts
- [ ] 82. `Str.reserve` walk-through
- [ ] 83. Builtin types with no introduction
- [ ] 84. 283 API entries with no doc comment
- [ ] 85. Edge cases the doc comments don't cover
- [ ] 86. SIMD types
- [ ] 87. Codecs for wrapped values, and parsers built on derived ones
- [ ] 88. Broken links and names

**Modules, packages and platforms**

- [ ] 89. What a host must provide
- [ ] 90. Who releases reference-counted arguments passed to the host
- [ ] 91. The `provides` example doesn't compile
- [ ] 92. `roc bundle` leaves out the host files
- [ ] 93. "Anonymous Recursion" caused by `?`
- [ ] 94. Types allowed at the host boundary
- [ ] 95. Tag unions sent to a host
- [ ] 96. Layout of `targets` files
- [ ] 97. `provides` can export constants
- [ ] 98. What counts as the same package
- [ ] 99. "Infinite Type" error
- [ ] 100. How to write a platform
- [ ] 101. "Type inference never needs hints"
- [ ] 102. What `roc bundle` finds by itself
- [ ] 103. Platforms exposing nested types
- [ ] 104. Header and import path rules

## Not in this issue

These came up in the same review but are left out, because they don't apply to 0.1.0 or aren't docs gaps:

- **2 topics where the 0.1.0 docs are right for 0.1.0**, and only `main` has moved on:
  - Generic constants such as `empty : List(a)`: 0.1.0 rejects them, as the types page says.
  - Values shown in a failed `expect`: 0.1.0 doesn't show them, as the statements page says. See issue 14149.
- **3 parts of gaps above that only `main` has:** cross-building headerless apps for OpenBSD (8), loading files, imports and effects in the REPL (9), and `roc docs --port` (19).
- **14 topics already written on `main` but not in 0.1.0**, such as `expect!`, glue specs and `List.cycle`. They need a site update, not new text.
  - `/docs/main/` is labelled as the docs for the main branch, but it serves the 0.1.0 text, the same as `/docs/stable/`.
- **8 features that look unfinished or possibly deliberate**, such as the `win_gui` target input and nested pattern alternatives like `Ok(1 | 2)`. They shouldn't be documented until settled.
- **Docs problems that already have their own issue:** issue 13733 (formatting of single-line `if` examples), issue 11712 (say that `List` is an array), issue 12383, issue 12385 and issue 12386 (examples), issue 11522, issue 12113 and issue 12168 (docs search, sidebar and code snippets).
- **Probable bugs**, for separate issues:
  - `roc fmt` with no path formats only `main.roc`, though `roc fmt --help` says it formats every `.roc` file in the folder.
  - `roc build --output` with a folder fails at link time. It is shown under 19.
  - `ROC_INSTALL_DIR` means one thing to the install script and another to `roc install`. It is noted under 6.
  - `roc bundle` leaving out host files. It is under 92, as a question.

## Details: Command line and tooling

### 1. Warnings make commands exit with code 2

- **Missing:** `roc check`, `roc build`, `roc test` and running an app all exit with code 2 when they succeed but print a warning; errors exit 1.
- **Where readers look:** https://www.roc-lang.org/tutorial ("Other useful commands"), `roc --help`, https://www.roc-lang.org/docs/stable/langref/statements
- One unused variable fails a CI step or a `roc main.roc && next` chain.
- When running an app, code 2 looks like the app's own exit code, though the app finished normally.

**main.roc**

```roc
main! = |_args| {
    unused = 5
    echo!("hi")
    Ok({})
}

expect 1 + 1 == 2
```

```console
$ roc check --no-cache main.roc
── ● unused variable ────────────────────────────────────────────── main.roc:2:5

Variable unused is defined here and then never used.

unused = 5
^^^^^^

If you don't need this variable, prefix it with an underscore like _unused to
suppress this warning.

── 0 errors and 1 warning ───────────────────────────────────────────── main.roc

$ echo $?
2
$ roc --no-cache main.roc
── ● unused variable ────────────────────────────────────────────── main.roc:2:5
…
── 0 errors and 1 warning ───────────────────────────────────────────── main.roc

hi
$ echo $?
2
$ roc test --no-cache main.roc
── ● unused variable ────────────────────────────────────────────── main.roc:2:5
…
All (1) tests passed in 7.1 ms.
$ echo $?
2
$ roc build --no-cache main.roc
── ● unused variable ────────────────────────────────────────────── main.roc:2:5
…
0 errors and 1 warning found in 165ms while successfully building:

    main
$ echo $?
2
```

Without the `unused = 5` line, `roc check --no-cache main.roc` prints `No errors found …` and exits 0.

### 2. Hot reload and `--watch`

- **Missing:** `roc app.roc` watches the source and hot reloads by default (at the default `--opt=dev`), and `check`, `test` and `build` take `--watch`.
- **Where readers look:** https://www.roc-lang.org/tutorial, https://www.roc-lang.org/docs/stable/langref/platforms
- **Wrong:** https://www.roc-lang.org/fast says "In the future, hot code loading can make the feedback loop even faster".
- Not watched: apps run from a URL, installed shorthands, and headerless apps (see 20).
- The docs should say when watching starts, which inputs it watches, and how to turn it off.
- **No example:** the default watch needs an app with a platform host. What `--help` shows:

```console
$ roc check --help | grep -- --watch
      --watch        Re-run when source inputs change
$ roc build --help | grep -- --watch
      --watch                        Rebuild when source inputs change
$ roc test --help | grep -- --watch
      --watch                         Re-run when source inputs change
```

### 3. Passing arguments to an app

- **Wrong:** two examples tell readers to run `roc -- input.txt`; Roc reads the first argument as the source file, and everything after the source file, `--` included, goes to the app.
- **Where readers look:** https://www.roc-lang.org/examples/CommandLineArgs/README.html (`roc -- some_argument`), https://www.roc-lang.org/examples/CommandLineArgsFile/README.html (`roc -- input.txt`, and `roc main.roc -- input.txt` in the code comment and error text)
- The tutorial has it right (`roc main.roc hello world`), and so does `roc --help`: `[ARGS_FOR_APP]... Arguments to pass into the app being run, exactly as written`.

**main.roc** (and an `input.txt` holding the word `hello`)

```roc
main! = |args| {
    echo!(Str.inspect(args))
    Ok({})
}
```

```console
$ roc --no-cache main.roc input.txt
["input.txt"]
$ roc --no-cache main.roc -- input.txt
["--", "input.txt"]
$ roc --no-cache -- input.txt
── ✗ unexpected statement ──────────────────────────────────────── input.txt:1:1

I was parsing a statement, and this token cannot start a statement here.

hello
^^^^^
…
── 1 error and 0 warnings ──────────────────────────────────────────── input.txt

$ echo $?
1
```

### 4. Optimisation levels

- **Incomplete:** no docs page lists the four `--opt` values (`dev`, `interpreter`, `speed`, `size`), or says that running an app, `roc test` and `roc repl` default to `dev`.
- **Where readers look:** https://www.roc-lang.org/tutorial, https://www.roc-lang.org/docs/stable/langref/types
- The pages name only `--opt=speed`. The statements page says `roc build` makes an optimized program by default, but not which level that is.
- `--help` has all of it, so only the docs pages are missing it:

```console
$ roc --help | grep -- --opt
      --opt=<opt>                    Execution mode: dev (native dev backend, fast compilation), interpreter (interpreted, no code generation), speed (LLVM, optimized for execution speed), or size (LLVM, optimized for binary size) [default: dev]
…
$ roc build --help | grep -- --opt
      --opt=<opt>                    Build mode: dev (native dev backend, fast compilation), interpreter (interpreted, no code generation), speed (LLVM, optimized for execution speed), or size (LLVM, optimized for binary size) [default: speed]
…
```

### 5. CPU needed by default builds

- **Missing:** default x86-64 builds need an x86-64-v3 (AVX2-era) CPU with AES and PCLMULQDQ, and arm64 builds need AES, DotProd and SHA-256, so a program built on a new machine may not run on an older server.
- **Where readers look:** https://www.roc-lang.org/install/linux, https://www.roc-lang.org/faq, https://www.roc-lang.org/docs/stable/langref/modules ("targets")
- `--help` says only "A v1 in the name (x64v1musl) targets the oldest CPUs of that architecture"; it doesn't say the default needs a recent CPU.
- Issue 10538 asks for one page on supported systems and hardware, which would cover this.
- **No example** of the failure: it needs an older CPU. The `v1` build that avoids it works:

**main.roc**

```roc
main! = |_args| {
    echo!("hi")
    Ok({})
}
```

```console
$ roc build --no-cache --target=x64v1musl --output=hello-v1 main.roc
0 errors and 0 warnings found in 148ms while successfully building:

    hello-v1
$ ./hello-v1
hi
```

### 6. Installer and PATH

- **Incomplete:** after the install script, the next step on the Linux and macOS pages is "In a new terminal … `roc hello.roc`", which fails if the reader pressed Enter at the PATH question, because it defaults to No.
- **Where readers look:** https://www.roc-lang.org/install/linux, https://www.roc-lang.org/install/macos, https://www.roc-lang.org/install/windows, https://www.roc-lang.org/install/other
- The script unpacks Roc into the current folder; the page doesn't say so.
- On No, the script prints the `export PATH=...` line to run; the page doesn't mention it.
- No page gives upgrade or uninstall steps.
- The Windows page doesn't say there is no Windows arm64 build of 0.1.0 (the PowerShell script says "There is no Windows arm64 build in this release").
- The script reads `ROC_INSTALL_DIR` as the folder to copy `roc` into; `roc install` reads the same variable as the root for installed apps (see 7 and 10).
- **No example:** this is the install script. The relevant lines of https://roc-lang.org/install_roc.sh:

```sh
87: tar -xf "$FILE"
…
92: if [ -n "${ROC_INSTALL_DIR:-}" ]; then
93:     mkdir -p "$ROC_INSTALL_DIR"
94:     cp "$EXTRACT_DIR/roc" "$ROC_INSTALL_DIR"
…
135:        printf 'Would you like me to add Roc to your PATH automatically? [y/N] '
136:        read -r ANSWER </dev/tty || ANSWER="n"
…
157:    echo "ℹ️  No problem! To run Roc in the current terminal, run:"
158:    echo
159:    echo "   export PATH=\"\$PATH:$INSTALL_DIR\""
```

### 7. Installing and running apps by URL

- **Missing:** no docs page covers `roc install NAME URL`, `roc run NAME` or `roc run URL`.
- **Where readers look:** https://www.roc-lang.org/docs/stable/langref/packages, https://www.roc-lang.org/tutorial
- Installs belong to the compiler version that made them, so they disappear from view after an upgrade.
- There is no uninstall command, and nothing says where installs live (`ROC_INSTALL_DIR`, see 10). Issue 13932 asks for a way to replace an installed app.
- **No example** of an install: it needs a published app bundle. What `--help` says:

```console
$ roc install --help
Install a Roc app or glue spec from a bundle URL under a shorthand name

Usage: roc install [OPTIONS] <SHORTHAND> <URL>

Downloads the bundle, verifies its content hash, and builds it with
--opt=speed. An app becomes an optimized binary that `roc run
<SHORTHAND>` executes with no compile step; a glue spec becomes an
optimized plugin dylib that `roc glue <SHORTHAND> ...` loads directly.
Installations persist outside the cache and are scoped to the compiler
version that installed them.
…
$ roc uninstall
── ✗ shorthand requires run ────────────────────────────────────────────────────

`uninstall` looks like an installed shorthand, and running one requires the
`run` subcommand.
…
```

### 8. Target list and cross-compiling

- **Missing:** no docs page lists the target names, explains musl against glibc, or tells app authors they can build for another OS.
- **Where readers look:** https://www.roc-lang.org/docs/stable/langref/modules ("targets", which shows a few names for platform authors only), https://www.roc-lang.org/faq
- `roc --help` does list every target, including MinGW and the BSDs.
- glibc targets can only be built on Linux.

**main.roc**

```roc
main! = |_args| {
    echo!("hi")
    Ok({})
}
```

```console
$ roc build --no-cache --target=x64win --output=hello-x64win main.roc
0 errors and 0 warnings found in 181ms while successfully building:

    hello-x64win
$ roc build --no-cache --target=arm64mac --output=hello-arm64mac main.roc
0 errors and 0 warnings found in 160ms while successfully building:

    hello-arm64mac
$ roc build --no-cache --target=x64freebsd --output=hello-x64freebsd main.roc
0 errors and 0 warnings found in 149ms while successfully building:

    hello-x64freebsd
$ file hello-x64win hello-arm64mac
hello-x64win:   PE32+ executable (console) x86-64, for MS Windows, 5 sections
hello-arm64mac: Mach-O 64-bit arm64 executable, flags:<NOUNDEFS|DYLDLINK|TWOLEVEL|PIE>
```

### 9. REPL commands

- **Missing:** the tutorial covers `roc repl` and `:q` only; `:help`, `:defs`, `:t`, `:exit` and piped input aren't documented.
- **Where readers look:** https://www.roc-lang.org/tutorial ("REPL")
- `x + 2` prints `3.0`, because number literals default to `Dec`; a reader may not expect that.

```console
$ printf ':help\nx = 1\n:t x\n:defs\nx + 2\n:q\n' | roc repl
Enter an expression or definition.

Commands:
  :help               Show this help
  :quit, :q, :exit    Exit the REPL
  :defs               Print the currently known definitions
  :t <identifier>     Print the type of a given identifier

assigned `x`
x : Dec

x : Dec
x = 1


3.0
```

### 10. Environment variables and colour

- **Missing:** no docs page and no `--help` text lists `ROC_CACHE_DIR`, `ROC_INSTALL_DIR`, `NO_COLOR`, `FORCE_COLOR`, `ROC_HIGH_CONTRAST`, or the proxy variables used for downloads.
- **Where readers look:** `roc --help`, https://www.roc-lang.org/tutorial, https://www.roc-lang.org/install/linux

**main.roc**

```roc
main! = |_args| {
    echo!("hi")
    Ok({})
}
```

```console
$ roc --help | grep -c -e ROC_CACHE_DIR -e ROC_INSTALL_DIR -e NO_COLOR -e FORCE_COLOR -e ROC_HIGH_CONTRAST -e _PROXY
0
$ ROC_CACHE_DIR=./my-cache roc main.roc
hi
$ ls my-cache
files-v2
tmp
```

### 11. Nightly builds

- **Missing:** the site mentions nightly builds but never says where to get one or what the `-safe` builds are.
- **Where readers look:** https://www.roc-lang.org/install/other, https://www.roc-lang.org/docs/stable/langref/modules (talks about nightly version strings)
- **No example:** this is about where releases are published (github.com/roc-lang/nightlies). The install pages should link it and say what `-safe` means.

### 12. `roc fmt` options and rewrites

- **Wrong:** the tutorial says "By design, `roc fmt` has no configuration options at all", but it has `--check` and `--stdin`.
- **Incomplete:** some rewrites aren't documented: it sorts `exposing` lists, drops a final `return`, and puts each argument on its own line after a trailing comma. The records page says the comma rule for records only.
- **Where readers look:** https://www.roc-lang.org/tutorial ("Other useful commands"), https://www.roc-lang.org/docs/stable/langref/records, https://www.roc-lang.org/friendly (also says "no configuration options")
- Other pages cover parentheses around `if` conditions (if-else) and nightly versions in headers (modules, the only page that mentions `--check`).

**main.roc**

```roc
import Color exposing [zeta, alpha]

double = |x| {
    return x * 2
}

add = |a, b,| a + b

main! = |_args| {
    echo!((double(1) + add(zeta, alpha)).to_str())
    Ok({})
}
```

```console
$ roc fmt --check main.roc
The following file(s) failed `roc fmt --check`:    main.roc
You can fix this with `roc fmt FILENAME.roc`.Took 0.6 ms.
$ echo $?
1
$ roc fmt --stdin < main.roc
import Color exposing [alpha, zeta]

double = |x| {
	x * 2
}

add = |
	a,
	b,
| a + b

main! = |_args| {
	echo!((double(1) + add(zeta, alpha)).to_str())
	Ok({})
}
```

### 13. Debugging with gdb or lldb

- **Missing:** nothing says `roc build --debug` adds debug info, or that the binary carries a gdb pretty-printer script.
- **Where readers look:** https://www.roc-lang.org/tutorial ("Crashing and debugging")

**main.roc**

```roc
main! = |_args| {
    echo!("hi")
    Ok({})
}
```

```console
$ roc build --no-cache --debug --output=hello main.roc
0 errors and 0 warnings found in 142ms while successfully building:

    hello
$ readelf -SW hello | grep -o '\.debug_gdb_scripts'
.debug_gdb_scripts
```

### 14. Language server features

- **Missing:** https://www.roc-lang.org/editors covers setup, but not what the server does (hover, go to definition, completion, references, rename, inlay hints, code actions, formatting), nor that rename changes only the current file.
- **Where readers look:** https://www.roc-lang.org/editors
- The command is `roc experimental-lsp` (issue 11800 suggests renaming it).

**init.sh** (asks the server what it supports)

```sh
body='{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"processId":null,"rootUri":null,"capabilities":{}}}'
printf 'Content-Length: %d\r\n\r\n%s' ${#body} "$body" | roc experimental-lsp | grep -o '"[a-zA-Z]*Provider"'
```

```console
$ sh init.sh
"semanticTokensProvider"
"hoverProvider"
"definitionProvider"
"documentFormattingProvider"
"documentSymbolProvider"
"foldingRangeProvider"
"selectionRangeProvider"
"documentHighlightProvider"
"completionProvider"
"resolveProvider"
"referencesProvider"
"inlayHintProvider"
"codeActionProvider"
"renameProvider"
"prepareProvider"
```

### 15. What `roc test` counts and its options

- **Missing:** inline `expect`s that run are counted as tests, so one top-level `expect` can report three tests; and `--verbose`, `--main` and `--no-cache` are only in `roc test --help`.
- **Where readers look:** https://www.roc-lang.org/docs/stable/langref/statements ("Inline `expect`", which says only that `roc test` "reports how many passed and failed"), https://www.roc-lang.org/tutorial

**main.roc**

```roc
f = |x| {
    expect x > 0
    expect x < 100
    x + 1
}

expect f(1) == 2

main! = |_args| {
    echo!(f(5).to_str())
    Ok({})
}
```

```console
$ roc test --no-cache main.roc
All (3) tests passed in 14.8 ms.
$ roc test --no-cache --verbose main.roc
PASS: main.roc:7
PASS: main.roc:2
PASS: main.roc:3
All (3) tests passed in 15.1 ms.
```

### 16. `roc test` on a file without `main!`

- **Incomplete:** the tutorial says "A file run with `roc test` does not need a `main!` function", but not that `roc check` reports an error on that same file.
- **Where readers look:** https://www.roc-lang.org/docs/stable/langref/statements ("Top-level `expect`"), https://www.roc-lang.org/tutorial

**main.roc**

```roc
add = |a, b| a + b

expect add(1, 2) == 3
```

```console
$ roc test --no-cache main.roc
All (1) tests passed in 7.5 ms.
$ roc check --no-cache main.roc
── ✗ missing `main!` function ───────────────────────────────────────── main.roc

This file has no header and declares no types, so it is a default app, but it
has no main! function.

Add a main! function that takes 1 argument:

    main! = |arg| { ... }

If this file is meant to be imported by other files instead, declare a nominal
type named after the file.

── 1 error and 0 warnings ───────────────────────────────────────────── main.roc

$ echo $?
1
```

### 17. Cache locations

- **Missing:** nothing says where compiled output and downloaded packages are cached, that `ROC_CACHE_DIR` moves the build cache but not packages, or that there is no clean command.
- **Where readers look:** https://www.roc-lang.org/docs/stable/langref/packages (says only that packages are "cached, so each one only needs to be downloaded once"), https://www.roc-lang.org/install/linux
- Related: issue 13666 asks for a cache size limit or a prune command, and issue 12105 asks how to build offline from packages fetched earlier.
- Build output goes to `$XDG_CACHE_HOME/roc` or `~/.cache/roc`; packages go to `roc/packages` under the same folder.

**main.roc**

```roc
main! = |_args| {
    echo!("hi")
    Ok({})
}
```

```console
$ XDG_CACHE_HOME=./xdg roc main.roc
hi
$ find xdg -maxdepth 2
xdg
xdg/roc
xdg/roc/files-v2
xdg/roc/tmp
$ roc clean
── ✗ shorthand requires run ────────────────────────────────────────────────────

`clean` looks like an installed shorthand, and running one requires the `run`
subcommand.

To run the installed shorthand, use: roc run clean
If you meant a local file named `clean`, write it as `./clean` instead.

```

### 18. `roc bump` usage

- **Missing:** the packages page has one sentence on `roc bump`, with no example, and doesn't say `--old` is required or that changing a field default is a major change.
- **Where readers look:** https://www.roc-lang.org/docs/stable/langref/packages ("Package Versions")

**old/main.roc** and **new/main.roc**

```roc
package [Settings] {}
```

**old/Settings.roc** (in **new/Settings.roc** the default is `?? 5`)

```roc
Settings := [].{
    Config := { retries : U8 ?? 3 }
}
```

```console
$ roc bump
── ✗ missing flag value ────────────────────────────────────────────────────────

No value was supplied for the --old flag.

$ roc bump --no-cache --old old --old-version 1.0.0 new/main.roc
Comparing old (old, 1.0.0) with new/main.roc (new)...

---- Settings - MAJOR ----

    - Settings.Config : := { retries : Num.U8 ?? 3 }
    + Settings.Config : := { retries : Num.U8 ?? 5 }

This is a MAJOR change.

1.0.0 -> 2.0.0
```

### 19. Other flags and commands

- **Missing:** no docs page mentions `roc loc`, `roc licenses`, `roc build --output`, `--wasm-memory`, `--wasm-stack-size`, `--timings`, or `roc docs --search-config`; all are in `--help`.
- **Where readers look:** https://www.roc-lang.org/tutorial ("Other useful commands")
- **Probable bug, not a docs gap:** `roc build --help` says `--output` takes a folder if it ends in a slash; that fails at link time.

**main.roc**: the file from 15.

```console
$ roc loc main.roc
Application: 12 | 10 without comments or blank lines
Counted in 1ms
$ roc build --help | grep -- --output
      --output=<output>              The full path to the output binary, including filename. To specify directory only, specify a path that ends in a directory separator (e.g. a slash)
$ mkdir out
$ roc build --no-cache --output=out/ main.roc
ld.lld: error: cannot open output file out/: Is a directory
── ✗ linker failed ─────────────────────────────────────────────────────────────

The linker failed while building for target x64musl.

Error: LinkFailed

$ echo $?
1
```

### 20. `--watch` and `--timings` when running an app

- **Missing:** running an app accepts `--watch` and `--timings`, but they have no help text, so `roc --help` doesn't list them.
- **Where readers look:** `roc --help`
- `roc --watch` on a headerless app runs once and exits, with no message saying it isn't watching.
- `roc docs` calls the same flag `--time`, and rejects `--timings`.

**main.roc**

```roc
main! = |_args| {
    echo!("hi")
    Ok({})
}
```

```console
$ roc --help | grep -c -e --watch -e --timings
0
$ roc --watch --no-cache main.roc
hi
$ echo $?
0
$ roc --timings --no-cache main.roc
…
roc build                                        15ms, peak RSS 84MB
…
$ roc docs --timings main.roc
── ✗ unknown flag ──────────────────────────────────────────────────────────────

roc docs does not have a `--timings` flag.

To use a file named `--timings`, write it as `./--timings`.
…
$ echo $?
1
```

## Details: Language syntax

### 21. Calling a function stored in a record field

- **Missing:** `r.f(x)` is always a method call, so calling a function kept in a record field needs `(r.f)(x)`, and the error doesn't suggest that.
- **Where readers look:** records, "Accessing Fields" (https://www.roc-lang.org/docs/stable/langref/records), static-dispatch (https://www.roc-lang.org/docs/stable/langref/static-dispatch) and the tutorial.

**main.roc**

```roc
main! = |_args| {
    r = { double: |n| n * 2 }
    echo!(r.double(21.U64).to_str())
    Ok({})
}
```

```console
$ roc check --no-cache main.roc
── ✗ missing method ────────────────────────────────────────────── main.roc:3:13

This double method is being called on a value whose type doesn't have that
method.

echo!(r.double(21.U64).to_str())
        ^^^^^^

The value's type, which does not have a method named double, is:

    { double: a -> a }
      where [
        a.from_numeral : Numeral -> Try(a, [InvalidNumeral(Str)]),
        a.times : a, a -> a,
      ]

── 1 error and 0 warnings ───────────────────────────────────────────── main.roc

$ echo $?
1
```

**fixed.roc** is the same with `(r.double)(21.U64)`:

```console
$ roc --no-cache fixed.roc
42
$ echo $?
0
```

### 22. The `...` placeholder

- **Missing:** `...` is a real expression that type-checks as anything and crashes with "not implemented" when it runs. The tutorial uses it (for example `simplify_fraction = |r| { ... }`) without saying so.
- The tutorial also uses `...` directly inside a type's `.{ }` block. There it is a syntax error ("unexpected associated expression").
- **Where readers look:** expressions (https://www.roc-lang.org/docs/stable/langref/expressions), statements "crash", and the tutorial.
- If the compiler can evaluate the call at compile time, it is a "compile time crash" error instead.

**main.roc**

```roc
simplify : U64 -> U64
simplify = |_n| ...

main! = |args| {
    echo!("before\n")
    echo!(simplify(List.len(args)).to_str())
    Ok({})
}
```

```console
$ roc check --no-cache main.roc
No errors found in 7ms for main.roc
$ echo $?
0
$ roc --no-cache main.roc
before
Roc application crashed with this message:

	not implemented

$ echo $?
1
```

### 23. What can follow `|>`

- **Wrong:** operators says "The thing after `|>` has to be a function's name (like `parse` or `List.map`), not some other expression", yet its own example pipes into a call, `List.map(normalize)`.
- **Where readers look:** operators, the pipe section (https://www.roc-lang.org/docs/stable/langref/operators).
- The parser's own rule: the right side must start with a value name, a tag name, or a parenthesized expression.
- So a lambda works only in parentheses, `3 |> (|n| n + 1)`, as the tutorial shows.

**call.roc**

```roc
normalize : U64 -> U64
normalize = |n| n * 10

main! = |_args| {
    echo!(Str.inspect([1.U64, 2] |> List.map(normalize)))
    Ok({})
}
```

**paren.roc** and **bare.roc**

```roc
main! = |_args| {
    echo!((3.U64 |> (|n| n + 1)).to_str())
    Ok({})
}
```

```roc
main! = |_args| {
    echo!((3.U64 |> |n| n + 1).to_str())
    Ok({})
}
```

```console
$ roc --no-cache call.roc
[10, 20]
$ echo $?
0
$ roc --no-cache paren.roc
4
$ echo $?
0
$ roc check --no-cache bare.roc
── ✗ expected pipe target ──────────────────────────────────────── bare.roc:2:21

I was parsing a pipe expression, and I expected a name or parenthesized
expression after `|>`.

echo!((3.U64 |> |n| n + 1).to_str())
                ^

The right side of a pipe must start with a value name, tag name, or
parenthesized expression.

For example:
    value |> next

I found | here.
…
── 12 errors and 0 warnings ─────────────────────────────────────────── bare.roc

$ echo $?
1
```

### 24. Record builders

- **Incomplete:** the language reference never describes `{ a: x, b: y }.Type`, or that `Type` needs a `map2` method. Only the [RecordBuilder example](https://www.roc-lang.org/examples/RecordBuilder/README.html) explains it.
- **Where readers look:** the tutorial's "Additional resources" links "record builders" to records (https://www.roc-lang.org/docs/stable/langref/records), which never mentions them. static-dispatch's method table doesn't list `map2` either. Linking the example from both would fix most of this.

**main.roc**

```roc
Field(a) := [Field(a)].{
    map2 : Field(a), Field(b), (a, b -> c) -> Field(c)
    map2 = |Field(x), Field(y), f| Field(f(x, y))
}

main! = |_args| {
    Field(built) = { name: Field.Field("Ada"), age: Field.Field(36.U64) }.Field
    echo!(Str.inspect(built))
    Ok({})
}
```

**nomap2.roc**

```roc
Single := [Single(U64)]

main! = |_args| {
    built = { a: Single.Single(1), b: Single.Single(2) }.Single
    echo!(Str.inspect(built))
    Ok({})
}
```

```console
$ roc --no-cache main.roc
{ age: 36, name: "Ada" }
$ echo $?
0
$ roc check --no-cache nomap2.roc
── ✗ record builder not supported ────────────────────────────── nomap2.roc:4:13

The type Single is used in a record builder expression, but does not implement
map2.

built = { a: Single.Single(1), b: Single.Single(2) }.Single
        ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^

Hint: To use Single as a record builder, add a map2 method to its type module.

── 1 error and 0 warnings ─────────────────────────────────────────── nomap2.roc

$ echo $?
1
```

### 25. Reserved words

- **Missing:** no page lists the reserved words, and some of them can't be record field names.
- **Where readers look:** naming (https://www.roc-lang.org/docs/stable/langref/naming), records, and the tutorial.
- The 0.1.0 keywords: `and`, `app`, `as`, `break`, `crash`, `dbg`, `else`, `expect`, `exposes`, `exposing`, `for`, `for!`, `generates`, `has`, `hosted`, `if`, `implements`, `import`, `imports`, `in`, `interface`, `match`, `module`, `or`, `package`, `packages`, `platform`, `provides`, `requires`, `return`, `targets`, `var`, `where`, `while`, `with`.
- Some have no visible use in the language, such as `has` and `implements`.
- Issue 13892 asked to allow the header words (`module`, `targets`, `app` and others) as names. That is done on `main`, after 0.1.0, and shortens the list there.

**main.roc**

```roc
main! = |_args| {
    config = { module: "core", targets: 2 }
    echo!(Str.inspect(config))
    Ok({})
}
```

```console
$ roc check --no-cache main.roc
── ✗ unexpected expression syntax ──────────────────────────────── main.roc:2:16

I was parsing an expression, and this token cannot start an expression here.

config = { module: "core", targets: 2 }
           ^^^^^^

Expressions can be names, literals, tags, records, lists, tuples, lambdas,
blocks, conditionals, matches, or function calls.

For example:
    add(1, 2)

I found module here.
That word is reserved by Roc, so it cannot be used as a name in this position.
…
── 6 errors and 0 warnings ──────────────────────────────────────────── main.roc

$ echo $?
1
```

### 26. Unsetting an optional field

- **Missing:** `{ ..r, opt: _ }` makes a copy of `r` without the optional field `opt`. On a required field it is an error.
- **Where readers look:** records, "Optional Fields" (https://www.roc-lang.org/docs/stable/langref/records).

**main.roc**

```roc
Attrs : { count : U64, label ?: Str }

main! = |_args| {
    a : Attrs
    a = { count: 3, label: "x" }
    b : Attrs
    b = { ..a, label: _ }
    echo!(Str.inspect(b))
    Ok({})
}
```

**required.roc**

```roc
main! = |_args| {
    a : { count : U64 }
    a = { count: 3 }
    b = { ..a, count: _ }
    echo!(Str.inspect(b))
    Ok({})
}
```

```console
$ roc --no-cache main.roc
{ count: 3, label: <missing> }
$ echo $?
0
$ roc check --no-cache required.roc
── ✗ unset of required field ───────────────────────────────── required.roc:4:16

The count field is required, but it is being unset as if it were optional.

b = { ..a, count: _ }
           ^^^^^^^^

Unsetting a field selects the missing state of an optional field—but a required
field is always present, so there is no missing state to select. You cannot
change whether a field is required or optional here. To get a record without
this field, construct a new record that omits it.

── 1 error and 0 warnings ───────────────────────────────────────── required.roc

$ echo $?
1
```

### 27. Doc comment rules

- **Wrong:** the page gives three rules that the compiler doesn't follow, and leaves out one it does.
  - It says doc comments are for top-level definitions; nested ones are documented too.
  - It says each line begins with `"## "`, with a space; `##` with no space works.
  - It says the definition must be on the very next line; a blank line in between is fine.
  - It doesn't say that `###` is never a doc comment.
- **Where readers look:** comments-and-docs, "Doc Comments" (https://www.roc-lang.org/docs/stable/langref/comments-and-docs).

**main.roc**

```roc
package [Shapes] {}
```

**Shapes.roc**

```roc
Shapes := [].{
    ##No space after the hashes.
    area : U64 -> U64
    area = |n| n * n

    ## A blank line follows this comment.

    perimeter : U64 -> U64
    perimeter = |n| n * 4

    ### Three hashes.
    volume : U64 -> U64
    volume = |n| n * n * n

    Inner := [].{
        ## Nested two levels down.
        depth : U64
        depth = 2
    }
}
```

```console
$ roc docs --no-cache main.roc

Generated docs for main.roc
$ echo $?
0
$ grep -a -o "<p>[^<]*</p>" generated-docs/index.html
<p>No space after the hashes.</p>
<p>A blank line follows this comment.</p>
<p>Nested two levels down.</p>
<p>Made by people who like to make nice things.</p>
```

`volume` is listed with no description.

### 28. Code in doc comments

- **Wrong:** the tutorial says doc comments "can include code blocks by adding five spaces after `##`". `roc docs` renders that as a normal paragraph. Only a fenced block, as comments-and-docs says, becomes code.
- **Where readers look:** the tutorial (https://www.roc-lang.org/tutorial) and comments-and-docs, "Code Blocks in Doc Comments" (https://www.roc-lang.org/docs/stable/langref/comments-and-docs).

**main.roc**

```roc
package [Shapes] {}
```

**Shapes.roc**

````roc
Shapes := [].{
    ## Indented five spaces, as the tutorial says:
    ##
    ##     square(3) == 9
    square : U64 -> U64
    square = |n| n * n

    ## Fenced, as the language reference says:
    ##
    ## ```
    ## cube(2) == 8
    ## ```
    cube : U64 -> U64
    cube = |n| n * n * n
}
````

```console
$ roc docs --no-cache main.roc

Generated docs for main.roc
$ echo $?
0
$ grep -a -A3 "class=\"entry-doc\"" generated-docs/index.html
            <div class="entry-doc">
                <p>Indented five spaces, as the tutorial says:</p>
                <p>square(3) == 9</p>
            </div>
--
            <div class="entry-doc">
                <p>Fenced, as the language reference says:</p>
                <pre><code>cube(2) == 8</code></pre>
            </div>
```

### 29. Module doc comments

- **Missing:** `##` lines at the top of a file become the module's description in `roc docs`.
- **Where readers look:** comments-and-docs (https://www.roc-lang.org/docs/stable/langref/comments-and-docs) and modules.

**main.roc**

```roc
package [Shapes] {}
```

**Shapes.roc**

```roc
## Helpers for squares and cubes.
## This text becomes the module's description.

Shapes := [].{
    square : U64 -> U64
    square = |n| n * n
}
```

```console
$ roc docs --no-cache main.roc

Generated docs for main.roc
$ echo $?
0
$ grep -a -A2 'class="module-doc"' generated-docs/index.html
        <div class="module-doc">
                <p>Helpers for squares and cubes.
This text becomes the module&#39;s description.</p>
```

### 30. `var $x` without a value

- **Incomplete:** naming says "Variables are declared by writing `var` before their first assignment". A bare `var $x` is also allowed, as long as every path assigns it before it is read.
- **Where readers look:** naming, "`var` keyword" (https://www.roc-lang.org/docs/stable/langref/naming), and statements, "Reassignment with `var`".

**main.roc**

```roc
main! = |args| {
    var $size
    if List.len(args) > 1 {
        $size = "many"
    } else {
        $size = "few"
    }
    echo!($size)
    Ok({})
}
```

**one_branch.roc** is the same, but the `else` branch is `{}`.

```console
$ roc --no-cache main.roc
few
$ echo $?
0
$ roc check --no-cache one_branch.roc
── ✗ reading uninitialized var ───────────────────────────── one_branch.roc:8:11

This reads $size before every path has assigned it a value.

echo!($size)
      ^^^^^

── 1 error and 0 warnings ─────────────────────────────────────── one_branch.roc

$ echo $?
1
```

### 31. Destructuring an optional field

- **Missing:** destructuring an optional field binds it as `Try(T, [MissingField])`.
- **Where readers look:** records, "Optional Fields" (https://www.roc-lang.org/docs/stable/langref/records), and pattern-matching.

**main.roc**

```roc
Attrs : { count : U64, label ?: Str }

label_of : Attrs -> Try(Str, [MissingField])
label_of = |r| {
    { label, .. } = r
    label
}

main! = |_args| {
    echo!(Str.inspect(label_of({ count: 1, label: "one" })))
    echo!(" ")
    echo!(Str.inspect(label_of({ count: 2 })))
    Ok({})
}
```

```console
$ roc --no-cache main.roc
Ok("one") Err(MissingField)
$ echo $?
0
```

### 32. Type suffix on string literals

- **Incomplete:** a string literal takes a type suffix, `"Roc".Name`, as number literals do. The type needs a `from_quote` method. Only the [CustomLiterals example](https://www.roc-lang.org/examples/CustomLiterals/README.html) shows it.
- **Where readers look:** strings (https://www.roc-lang.org/docs/stable/langref/strings). It covers `from_quote`, and numbers covers suffixes, but neither mentions this.

**main.roc**

```roc
Name := [Name(Str)].{
    from_quote : Str -> Try(Name, [BadQuotedBytes(Str)])
    from_quote = |str| Ok(Name(str))
}

main! = |_args| {
    n = "Roc".Name
    echo!(Str.inspect(n))
    Ok({})
}
```

```console
$ roc --no-cache main.roc
Name("Roc")
$ echo $?
0
```

### 33. Spaces around `-`

- **Missing:** `x -1` is not a subtraction. `-1` is read as a negative number literal, so `x -1` is two expressions in a row.
- **Where readers look:** operators (https://www.roc-lang.org/docs/stable/langref/operators). numbers says `-1` is a literal but not what that means here. if-else notes that `0 -n` "looks like subtraction".
- Inside parentheses, `(x -1)` is read as a tuple and gives a different error.

**main.roc**

```roc
main! = |_args| {
    x = 7.I64
    y = x -1
    echo!(y.to_str())
    Ok({})
}
```

```console
$ roc check --no-cache main.roc
── ✗ type mismatch ─────────────────────────────────────────────── main.roc:3:11

This number is being used where a non-number type is needed.

y = x -1
      ^^

Other code expects this to have the type:

    {}

── 1 error and 0 warnings ───────────────────────────────────────────── main.roc

$ echo $?
1
```

### 34. The list of expression types

- **Wrong:** expressions lists the kinds of expression, then says "There are no other types of expressions in the language". The list leaves out `if`, `match`, `crash`, field access and others.
- **Where readers look:** expressions, "Types of Expressions" (https://www.roc-lang.org/docs/stable/langref/expressions).

**main.roc** uses `if`, `match`, `crash` and field access as expressions:

```roc
main! = |args| {
    count = List.len(args)
    size = if count > 1 "many" else "few"
    word = match count {
        1000 => crash "too many arguments"
        _ => size
    }
    point = { x: 1.U64, y: 2.U64 }
    echo!("${word} ${point.x.to_str()}")
    Ok({})
}
```

```console
$ roc --no-cache main.roc
few 1
$ echo $?
0
```

### 35. Leading zeros

- **Wrong:** numbers says "zeros at the very beginning of the number never change the number", which reads as if `007` were allowed. It is an error.
- **Where readers look:** numbers, "Number Literals" (https://www.roc-lang.org/docs/stable/langref/numbers).
- The error has no file position in 0.1.0. That was reported in issue 13366, which was closed after the release.

**main.roc**

```roc
main! = |_args| {
    agent = 007.U64
    echo!(agent.to_str())
    Ok({})
}
```

```console
$ roc check --no-cache main.roc
── ✗ leading zero ──────────────────────────────────────────────────────────────

Numbers cannot have leading zeros.

── 1 error and 0 warnings ───────────────────────────────────────────── main.roc

$ echo $?
1
```

### 36. Renaming in `exposing`

- **Missing:** an exposed name can be renamed: `import Color exposing [to_str as color_name]`.
- **Where readers look:** modules, "Exposing" (https://www.roc-lang.org/docs/stable/langref/modules).

**Color.roc**

```roc
Color := [Red, Green].{
    to_str : Color -> Str
    to_str = |c| match c {
        Red => "red"
        Green => "green"
    }
}
```

**main.roc**

```roc
import Color exposing [to_str as color_name]

main! = |_args| {
    echo!(color_name(Color.Red))
    Ok({})
}
```

```console
$ roc --no-cache main.roc
red
$ echo $?
0
```

### 37. Function types with no arguments, or that return functions

- **Missing:** `() -> T`, the type of a function with no arguments, is used without explanation. Nothing says a function type that returns a function needs parentheses: `U64 -> (U64 -> U64)`.
- **Where readers look:** functions (https://www.roc-lang.org/docs/stable/langref/functions), whose `make_adder : U64 -> (U64 -> U64)` example has the parentheses without saying they are required; static-dispatch uses `() -> Counter`.

**main.roc**

```roc
make_adder : U64 -> U64 -> U64
make_adder = |amount| |n| n + amount

main! = |_args| {
    echo!(make_adder(2)(3).to_str())
    Ok({})
}
```

**fixed.roc**

```roc
make_adder : U64 -> (U64 -> U64)
make_adder = |amount| |n| n + amount

answer : () -> U64
answer = || 42

main! = |_args| {
    add2 = make_adder(2)
    echo!("${add2(3).to_str()} ${answer().to_str()}")
    Ok({})
}
```

```console
$ roc check --no-cache main.roc
── ✗ ambiguous function type ───────────────────────────────────── main.roc:1:25

I was parsing a function type, and multiple arrows need parentheses.

make_adder : U64 -> U64 -> U64
                        ^^

Use parentheses to say whether the function returns another function or takes a
function as an argument.

For example:
    a -> (b -> c)
    (a -> b) -> c
…
── 13 errors and 1 warning ──────────────────────────────────────────── main.roc

$ echo $?
1
$ roc --no-cache fixed.roc
5 42
$ echo $?
0
```

### 38. Precedence of comparison operators

- **Wrong:** the precedence table puts `==` `!=` `<` `<=` `>` `>=` on one row. The parser gives each its own level, from highest to lowest: `==`, `!=`, `<`, `>`, `<=`, `>=`.
- **Where readers look:** operators, "Precedence" (https://www.roc-lang.org/docs/stable/langref/operators).
- It may be the parser that should change.
- In the example, `1.U64 < 2.U64 == True` groups as `1.U64 < (2.U64 == True)`, so the error points at `True`. Grouped left to right, it would compile.
- The page says these operators "can't be chained", but the example isn't rejected for that.

**main.roc**

```roc
main! = |_args| {
    b = 1.U64 < 2.U64 == True
    echo!(Str.inspect(b))
    Ok({})
}
```

```console
$ roc check --no-cache main.roc
── ✗ type mismatch ─────────────────────────────────────────────── main.roc:2:26

This expression is used in an unexpected way.

b = 1.U64 < 2.U64 == True
                     ^^^^

It has the type:

    [True]

But you are trying to use it as:

    U64

── 1 error and 0 warnings ───────────────────────────────────────────── main.roc

$ echo $?
1
```

### 39. The same name twice in one pattern

- **Missing:** a pattern can't bind one name twice, such as `(a, a)`. The error's hint is good; the docs don't say it.
- **Where readers look:** pattern-matching (https://www.roc-lang.org/docs/stable/langref/pattern-matching) and naming.

**main.roc**

```roc
first : (U64, U64) -> U64
first = |(a, a)| a

main! = |_args| {
    echo!(first((1, 2)).to_str())
    Ok({})
}
```

```console
$ roc check --no-cache main.roc
── ✗ duplicate name in pattern ─────────────────────────────────── main.roc:2:14

The name a is bound more than once in this pattern.

first = |(a, a)| a
             ^

It was first bound here:

first = |(a, a)| a
          ^

Each name in a pattern must be different. To check whether two values are
equal, give them different names and compare them in a guard:

    (a, b) if a == b => ...

── 1 error and 0 warnings ───────────────────────────────────────────── main.roc

$ echo $?
1
```

### 40. Warnings for a redundant `return` and a trailing `?`

- **Missing:** a `return` on a function's last expression, and a `?` on it, each give a warning. A warning on its own makes the command exit with code 2.
- A trailing `?` usually comes with a type mismatch as well, as in the second example, so that one exits with code 1.
- **Where readers look:** statements, `return` (https://www.roc-lang.org/docs/stable/langref/statements), and operators, `?`.

**main.roc**

```roc
double : U64 -> U64
double = |n| {
    return n * 2
}

main! = |_args| {
    echo!(double(2).to_str())
    Ok({})
}
```

**trailing.roc**

```roc
parse : Str -> Try(U64, [BadNumStr])
parse = |s| U64.from_str(s)?

main! = |_args| {
    echo!(Str.inspect(parse("7")))
    Ok({})
}
```

```console
$ roc --no-cache main.roc
── ● redundant return ───────────────────────────────────────────── main.roc:3:5

This return is unnecessary because its value is already the function's final
expression.

return n * 2
^^^^^^^^^^^^

Remove `return` or run `roc fmt` to remove it automatically.

── 0 errors and 1 warning ───────────────────────────────────────────── main.roc

4
$ echo $?
2
$ roc check --no-cache trailing.roc
── ● trailing `?` ──────────────────────────────────────────── trailing.roc:2:28

It's usually a mistake to use a postfix ? on a value being returned implicitly
at the end of a function.

parse = |s| U64.from_str(s)?
                           ^
…
── ✗ type mismatch ─────────────────────────────────────────── trailing.roc:2:13

This ? unwraps to a value whose type doesn't match what is needed here.

parse = |s| U64.from_str(s)?
            ^^^^^^^^^^^^^^^^

On success, this ? unwraps to:

    U64

But this position needs:

    Try(U64, [BadNumStr])

── 1 error and 1 warning ────────────────────────────────────────── trailing.roc

$ echo $?
1
```

### 41. Byte order mark

- **Missing:** a source file can't start with a UTF-8 byte order mark. Some Windows editors add one.
- **Where readers look:** the tutorial's setup steps (https://www.roc-lang.org/tutorial) and modules.

**main.roc** starts with the bytes `ef bb bf`:

```console
$ printf '\xef\xbb\xbfmain! = |_args| {\n    echo!("hi")\n    Ok({})\n}\n' > main.roc
$ roc check --no-cache main.roc
── ✗ utf-8 byte order mark ──────────────────────────────────────── main.roc:1:1

This file starts with a UTF-8 byte order mark (BOM), an invisible encoding
marker. Roc source files must use UTF-8 without a BOM. Remove the BOM or save
the file as UTF-8 without BOM in your editor.

﻿main! = |_args| {
^

── 1 error and 0 warnings ───────────────────────────────────────────── main.roc

$ echo $?
1
```

## Details: Language types and behaviour

### 42. A pure function passed where `=>` is expected

- **Missing:** a function annotated with `->` is rejected where an effectful `=>` function is expected, but an unannotated function or a lambda around it is accepted.
- **Where readers look:** functions, "`->` and `=>` in function type annotations": https://www.roc-lang.org/docs/stable/langref/functions
- The error's hint names the cause but not the lambda workaround. Issue 11036 is about the opposite case, an effectful callback where a pure one is expected.

**main.roc**

```roc
apply! : (Str => {}), Str => {}
apply! = |f!, s| f!(s)

pure_annotated : Str -> {}
pure_annotated = |_s| {}

pure_unannotated = |_s| {}

main! = |_args| {
    apply!(pure_unannotated, "a")
    apply!(|s| pure_annotated(s), "b")
    apply!(pure_annotated, "c")
    Ok({})
}
```

```console
$ roc check --no-cache main.roc
── ✗ type mismatch ────────────────────────────────────────────── main.roc:12:12

The first argument being passed to this function has the wrong type.

apply!(pure_annotated, "c")
       ^^^^^^^^^^^^^^

This argument has the type:

    Str -> {}

But apply! needs the first argument to be:

    Str => {}

Hint: This function is pure, but an effectful function is expected.

── 1 error and 0 warnings ───────────────────────────────────────────── main.roc
$ echo $?
1
```

### 43. Evaluation order

- **Missing:** nothing says that arguments, operands, list items and record fields are evaluated in the order they are written.
- **Where readers look:** expressions: https://www.roc-lang.org/docs/stable/langref/expressions
- Record fields run in source order even though the record prints them sorted.

**main.roc**

```roc
show = |label, n| {
    dbg label
    n
}

add = |a, b| a + b

main! = |_args| {
    sum = add(show("arg 1", 1), show("arg 2", 2))
    op = show("left", 1) + show("right", 2)
    list = [show("item 1", 1), show("item 2", 2)]
    rec = { zz: show("field zz", 1), aa: show("field aa", 2) }
    echo!(Str.inspect((sum, op, list, rec)))
    Ok({})
}
```

```console
$ roc --no-cache main.roc
[dbg] "arg 1"
[dbg] "arg 2"
[dbg] "left"
[dbg] "right"
[dbg] "item 1"
[dbg] "item 2"
[dbg] "field zz"
[dbg] "field aa"
(3.0, 3.0, [1.0, 2.0], { aa: 2.0, zz: 1.0 })
$ echo $?
0
```

### 44. Which crashes become compile errors

- **Incomplete:** the pages give only the general rule. They don't say that a crash in an unused top-level constant is a compile error, also in an imported module, while a crash in a branch chosen at runtime is not. Issue 12412 asks for part of this: what happens when only some arguments are known at compile time.
- **Where readers look:** compile-time and errors: https://www.roc-lang.org/docs/stable/langref/compile-time and https://www.roc-lang.org/docs/stable/langref/errors

**main.roc**

```roc
import Util

unused_local : U64
unused_local = {
    crash "boom local"
}

main! = |_args| {
    echo!(Util.safe.to_str())
    Ok({})
}
```

**Util.roc**

```roc
Util := [].{
    safe = 42
    unused_bad : U64
    unused_bad = {
        crash "boom in import"
    }
}
```

```console
$ roc check --no-cache main.roc
── ✗ compile time crash ─────────────────────────────────────────── main.roc:5:5

This definition crashed during compile-time evaluation.

crash "boom local"
^^^^^^^^^^^^^^^^^^

The crash happened with this message:

    boom local

── ✗ compile time crash ───────────────────────────────────────── ./Util.roc:5:9

This definition crashed during compile-time evaluation.

crash "boom in import"
^^^^^^^^^^^^^^^^^^^^^^

The crash happened with this message:

    boom in import

── 2 errors and 0 warnings ──────────────────────────────────────────── main.roc
$ echo $?
1
```

A crash in a branch that is only chosen at runtime passes `roc check` and crashes when run:

**runtime.roc**

```roc
fail : Str -> U64
fail = |msg| crash msg

main! = |args| {
    n = if List.len(args) > 100 { fail("never taken") } else { 1 }
    echo!("n is ${n.to_str()}")
    m = if List.len(args) < 100 { fail("taken at runtime") } else { 2 }
    echo!("m is ${m.to_str()}")
    Ok({})
}
```

```console
$ roc check --no-cache runtime.roc
No errors found in 7ms for runtime.roc
$ echo $?
0
$ roc --no-cache runtime.roc
n is 1Roc application crashed with this message:

	taken at runtime
$ echo $?
1
```

### 45. Using a name on its own right-hand side

- **Incomplete:** the page describes shadowing as a warning, but `y = y + 1` is also an error ("invalid assignment to itself").
- **Where readers look:** naming, "Shadowing": https://www.roc-lang.org/docs/stable/langref/naming
- The error message itself explains it well.

**main.roc**

```roc
main! = |_args| {
    y = 1
    z = {
        y = y + 1
        y
    }
    echo!(z.to_str())
    Ok({})
}
```

```console
$ roc check --no-cache main.roc
── ● duplicate definition ───────────────────────────────────────── main.roc:4:9

The name y is being redeclared here.

y = y + 1
^

In this scope, y was already defined in main.roc:2:5.

y = 1
^

── ✗ invalid assignment to itself ──────────────────────────────── main.roc:4:13

The value y is assigned to itself, which would cause an infinite loop at
runtime.

y = y + 1
    ^

Only functions can reference themselves (for recursion). For non-function
values, the right-hand side must be fully computable without referring to the
value being assigned.

── ● unused variable ────────────────────────────────────────────── main.roc:2:5

Variable y is defined here and then never used.

y = 1
^

If you don't need this variable, prefix it with an underscore like _y to
suppress this warning.

── 1 error and 2 warnings ───────────────────────────────────────────── main.roc
$ echo $?
1
```

### 46. Passing a narrower tag union where a wider one is expected

- **Incomplete:** the page says in passing that a call's result can be used as a wider union. It doesn't say that other values can't. The errors page explains the rule, but only for `Try`.
- **Where readers look:** tag-unions, "Structural Tag Unions": https://www.roc-lang.org/docs/stable/langref/tag-unions
- Passing a function call's result straight to a `[A, B, C]` parameter works.
- Passing an annotated `[A, B]` local, a `[A, B]` argument that is passed on, or a `List([A, B])` is a type mismatch.
- Returning that annotated local or argument from a function whose return type is `[A, B, C]` works.

**passing_on.roc**

```roc
mk : U64 -> [A, B]
mk = |n| if n == 0 A else B

h : [A, B, C] -> Str
h = |x| match x {
    A => "a"
    B => "b"
    C => "c"
}

via_call = |n| h(mk(n))

via_local = |n| {
    x : [A, B]
    x = mk(n)
    h(x)
}

via_arg : [A, B] -> Str
via_arg = |x| h(x)

via_list : List([A, B]) -> List(Str)
via_list = |l| l.map(h)

main! = |_args| {
    echo!(via_call(0))
    Ok({})
}
```

```console
$ roc check --no-cache passing_on.roc
── ✗ type mismatch ───────────────────────────────────────── passing_on.roc:16:7

The first argument being passed to this function has the wrong type.

h(x)
  ^

This argument has the type:

    [A, B]

But h needs the first argument to be:

    [A, B, C]

── ✗ type mismatch ──────────────────────────────────────── passing_on.roc:20:17

The first argument being passed to this function has the wrong type.

via_arg = |x| h(x)
                ^

This argument has the type:

    [A, B]

But h needs the first argument to be:

    [A, B, C]

── ✗ type mismatch ──────────────────────────────────────── passing_on.roc:23:16

The value this method is called on and the first argument of this call to map
have types that conflict with each other.

via_list = |l| l.map(h)
               ^

The value this method is called on has the type:

    List([A, B])

via_list = |l| l.map(h)
                     ^

But the first argument has the type:

    [A, B, C] -> Str

Each fits the type of map by itself, but that type needs them to agree with
each other:

    List(a), (a -> b) -> List(b)

── 3 errors and 0 warnings ────────────────────────────────────── passing_on.roc
$ echo $?
1
```

**returning.roc**

```roc
mk : U64 -> [A, B]
mk = |n| if n == 0 A else B

from_local : U64 -> [A, B, C]
from_local = |n| {
    x : [A, B]
    x = mk(n)
    x
}

from_arg : [A, B] -> [A, B, C]
from_arg = |x| x

main! = |_args| {
    echo!(Str.inspect((from_local(0), from_arg(B))))
    Ok({})
}
```

```console
$ roc --no-cache returning.roc
(A, B)
$ echo $?
0
```

### 47. Return types are already open

- **Incomplete:** the tag-unions page doesn't say that tag unions in return types are already open, that writing `..` there gives a "redundant open tag union" warning, or that a callback's result is not open.
- **Where readers look:** tag-unions: https://www.roc-lang.org/docs/stable/langref/tag-unions
- static-dispatch mentions the warning in passing, and the errors page covers callback results for `Try` only.

**main.roc**

```roc
open : U64 -> [A, B, ..]
open = |n| if n == 0 A else B

closed : U64 -> [A, B]
closed = |n| if n == 0 A else B

wide : [A, B, C] -> Str
wide = |x| match x {
    A => "a"
    B => "b"
    C => "c"
}

apply : (U64 -> [A, B]), U64 -> Str
apply = |cb, n| wide(cb(n))

main! = |_args| {
    echo!(Str.inspect((wide(closed(0)), wide(open(1)), apply(closed, 0))))
    Ok({})
}
```

```console
$ roc check --no-cache main.roc
── ● redundant open tag union ──────────────────────────────────── main.roc:1:22

This tag union has an explicit `..`, but it is already implicitly open.

open : U64 -> [A, B, ..]
                     ^^

Tag unions in output positions, like the return type of a function, are
automatically open. Remove the .. or bind it to a named type variable like
..others if you want to refer to the extension elsewhere.

── ✗ type mismatch ────────────────────────────────────────────── main.roc:15:22

The first argument being passed to this function has the wrong type.

apply = |cb, n| wide(cb(n))
                     ^^^^^

This argument has the type:

    [A, B]

But wide needs the first argument to be:

    [A, B, C]

── 1 error and 1 warning ────────────────────────────────────────────── main.roc
$ echo $?
1
```

### 48. Warning on a constant `if` condition

- **Missing:** `if debug` with a constant `debug` gives an "unconditional condition" warning, so the common debug-flag pattern makes the run exit with code 2.
- **Where readers look:** if-else: https://www.roc-lang.org/docs/stable/langref/if-else, and compile-time.

**main.roc**

```roc
debug = False

main! = |_args| {
    if debug {
        echo!("debugging")
    } else {
        {}
    }
    echo!("done")
    Ok({})
}
```

```console
$ roc --no-cache main.roc
── ● unconditional condition ────────────────────────────────────── main.roc:4:8

This if condition is known at compile time, so this conditional will always
make the same choice.

if debug {
   ^^^^^

── 0 errors and 1 warning ───────────────────────────────────────────── main.roc

done
$ echo $?
2
```

### 49. Warning on an endless loop

- **Incomplete:** the loops page presents `while True` loops as normal, but one with no exit gives the "infinite loop never exits" warning, and code after it gives "unreachable code".
- **Where readers look:** loops, "Infinite Loops": https://www.roc-lang.org/docs/stable/langref/loops

**main.roc**

```roc
main! = |_args| {
    while True {
        echo!("tick")
    }
    Ok({})
}
```

```console
$ roc check --no-cache main.roc
── ● infinite loop never exits ──────────────────────────────────── main.roc:2:5

This infinite loop has no return, ?, crash, or break that exits this loop, so
it will run forever and hang the program.

while True {
    echo!("tick")
}

── ● unreachable code ───────────────────────────────────────────── main.roc:5:5

This code will never run, because the code before it always ends with a return,
crash, or break, or loops forever.

Ok({})
^^^^^^

Remove this code, or change the code before it so that it can finish.

── 0 errors and 2 warnings ──────────────────────────────────────────── main.roc
$ echo $?
2
```

### 50. An inline `expect` that fails at compile time

- **Incomplete:** the page says a failed inline `expect` is reported and the program continues. It doesn't say that one that fails during compile-time evaluation is reported as a compile error ("compile time expect failed"), which also makes `roc check` fail.
- **Where readers look:** statements, "Inline `expect`": https://www.roc-lang.org/docs/stable/langref/statements
- In this example the app still runs and prints `5` after the error, then exits with code 1.

**main.roc**

```roc
value : U64
value = {
    x = 5
    expect x == 6
    x
}

main! = |_args| {
    echo!(value.to_str())
    Ok({})
}
```

```console
$ roc --no-cache main.roc
── ✗ compile time expect failed ─────────────────────────────────── main.roc:4:5

This expect failed during compile-time evaluation.

expect x == 6
^^^^^^^^^^^^^

The expect failed with this message:

    expect failed

── 1 error and 0 warnings ───────────────────────────────────────────── main.roc

5
$ echo $?
1
```

### 51. `Str.inspect` on an opaque value

- **Wrong:** the page says that without a `to_inspect` method, `Str.inspect` shows the value's structure. An opaque (`::`) value prints `<opaque>`.
- **Where readers look:** static-dispatch, "`to_inspect`": https://www.roc-lang.org/docs/stable/langref/static-dispatch

**main.roc**

```roc
Secret :: { pin : U64 }.{
    make : U64 -> Secret
    make = |p| { pin: p }
}

main! = |_args| {
    echo!(Str.inspect(Secret.make(1234)))
    Ok({})
}
```

```console
$ roc --no-cache main.roc
<opaque>
$ echo $?
0
```

### 52. Types declared inside functions

- **Missing:** types can be declared inside a function body, with limits: for example a local type that uses the function's type variable can't leave the function.
- **Where readers look:** types: https://www.roc-lang.org/docs/stable/langref/types
- The docs should list the limits (captured values, field defaults, escaping types).

**main.roc**

```roc
outer = |n| {
    Pair : (U64, U64)
    p : Pair
    p = (n, n)
    p
}

main! = |_args| {
    echo!(Str.inspect(outer(3)))
    Ok({})
}
```

```console
$ roc --no-cache main.roc
(3, 3)
$ echo $?
0
```

**escape.roc**

```roc
make : a -> _
make = |x| {
    Local := [L(a)]
    Local.L(x)
}

main! = |_args| {
    _ = make(1)
    Ok({})
}
```

```console
$ roc check --no-cache escape.roc
── ✗ local type escapes ───────────────────────────────────────── escape.roc:2:1

The type of make uses Local, a type that depends on the type variable a of make.

make = |x| {
^^^^

Its type is:

    a -> Local

Local is declared here:

Local := [L(a)]
^^^^^

Because Local depends on a from make, each use of make at a different a gives
it a different type, so it can't be used outside make.

Hint: Declare Local at the top level with a type parameter, like Local(a), so
each use says which a it means.

── 1 error and 0 warnings ─────────────────────────────────────────── escape.roc
$ echo $?
1
```

### 53. Mutual recursion between local functions

- **Incomplete:** the page doesn't say that mutually recursive functions work only at the top level. Local ones are an error. The statements page ("Assignment Order") gives the general rule, but doesn't mention functions.
- **Where readers look:** functions, "Mutually Recursive Functions": https://www.roc-lang.org/docs/stable/langref/functions

**main.roc**

```roc
main! = |_args| {
    is_even = |n| if n == 0 True else is_odd(n - 1)
    is_odd = |n| if n == 0 False else is_even(n - 1)
    echo!(Str.inspect(is_even(10)))
    Ok({})
}
```

```console
$ roc check --no-cache main.roc
── ✗ mutually recursive local definitions ──────────────────────── main.roc:2:39

The local definitions is_even and is_odd are mutually recursive, which isn't
supported for local definitions.

is_even = |n| if n == 0 True else is_odd(n - 1)
                                  ^^^^^^

Local definitions are evaluated in order and can only refer to themselves or to
earlier definitions. Move these mutually recursive definitions to the top
level, where mutual recursion is supported.

── 1 error and 0 warnings ───────────────────────────────────────────── main.roc
$ echo $?
1
```

### 54. NaN and `==`

- **Incomplete:** NaN isn't equal to itself, so a NaN `Dict` key can be inserted but never found. Only the FAQ says so, in its answer about comparing functions.
- **Where readers look:** numbers, "Fractions": https://www.roc-lang.org/docs/stable/langref/numbers, and dictionaries-and-sets.
- Issue 13844 is about NaN in `F64.max` and `F64.min`, which aren't documented either.

**main.roc**

```roc
main! = |_args| {
    nan = 0.0.F64 / 0.0.F64
    d = Dict.empty().insert(nan, "x")
    echo!(Str.inspect((nan == nan, d.len(), d.get(nan))))
    Ok({})
}
```

```console
$ roc --no-cache main.roc
(False, 1, Err(KeyNotFound))
$ echo $?
0
```

### 55. Number literals that don't fit their type

- **Missing:** `300.U8`, `-1.U8` and a `Dec` with too many decimal places are each an "invalid number" error, not wrapped or rounded.
- **Where readers look:** numbers: https://www.roc-lang.org/docs/stable/langref/numbers

**main.roc**

```roc
a = 300.U8
b = -1.U8
c = 1.12345678901234567890123.Dec
main! = |_args| {
    echo!(Str.inspect((a, b, c)))
    Ok({})
}
```

```console
$ roc check --no-cache main.roc
── ✗ invalid number ─────────────────────────────────────────────── main.roc:1:5

This number literal does not fit in the inferred type.

a = 300.U8
    ^^^^^^

The inferred type is:

    U8

── ✗ invalid number ─────────────────────────────────────────────── main.roc:2:5

This number literal does not fit in the inferred type.

b = -1.U8
    ^^^^^

The inferred type is:

    U8

── ✗ invalid number ─────────────────────────────────────────────── main.roc:3:5

This number literal does not fit in the inferred type.

c = 1.12345678901234567890123.Dec
    ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^

The inferred type is:

    Dec

── 3 errors and 0 warnings ──────────────────────────────────────────── main.roc
$ echo $?
1
```

### 56. When `map` can be derived

- **Wrong:** the page states the rule in terms of type parameters. The real rule is about payloads: exactly one direct payload may take up space. So `[Good(a), Bad(Str)]` can't derive `map`.
- **Where readers look:** static-dispatch, compiler-derived methods: https://www.roc-lang.org/docs/stable/langref/static-dispatch
- The error message states the real rule.

**main.roc**

```roc
Res(a) := [Good(a), Bad(Str)].{
    map : _
}

main! = |_args| {
    r : Res(U64)
    r = Good(1)
    echo!(Str.inspect(r.map(|x| x + 1)))
    Ok({})
}
```

```console
$ roc check --no-cache main.roc
── ✗ type does not support map ─────────────────────────────────── main.roc:8:25

This type does not have an unambiguous direct tag payload for compiler-derived
mapping.

echo!(Str.inspect(r.map(|x| x + 1)))
                    ^^^

The type is:

    Res(U64)

The compiler can derive map when exactly one direct tag payload is
non-zero-sized and every other direct payload is zero-sized.

If every payload is zero-sized, one tag must have exactly one payload and every
other tag must have no payloads. Opaque payload types always count as
non-zero-sized, and nested values are not searched for a different payload to
transform.

── 1 error and 0 warnings ───────────────────────────────────────────── main.roc
$ echo $?
1
```

### 57. Derived methods can't be used as values

- **Missing:** a compiler-derived method such as `P.is_eq` can't be passed to a function. Wrapping it in a lambda, `|a, b| P.is_eq(a, b)`, works.
- **Where readers look:** static-dispatch, "Compiler-Derived Methods": https://www.roc-lang.org/docs/stable/langref/static-dispatch

**main.roc**

```roc
P := { x : U64 }.{
    is_eq : _
}

apply2 = |f, a, b| f(a, b)

main! = |_args| {
    p : P
    p = { x: 1 }
    echo!(Str.inspect(apply2(|a, b| P.is_eq(a, b), p, p)))
    echo!(Str.inspect(apply2(P.is_eq, p, p)))
    Ok({})
}
```

```console
$ roc check --no-cache main.roc
── ✗ derived method used as value ─────────────────────────────── main.roc:11:30

The compiler derives is_eq for this type, so it can only be called directly,
not used as a value.

echo!(Str.inspect(apply2(P.is_eq, p, p)))
                         ^^^^^^^

Call it here with its arguments instead.

── 1 error and 0 warnings ───────────────────────────────────────────── main.roc
$ echo $?
1
```

### 58. Updating a nominal record

- **Missing:** `P.{ ..p, x: 5 }` is an error when `p` is already a `P`. Write `{ ..p, x: 5 }` instead (line 9 below, which passes).
- **Where readers look:** records, record update: https://www.roc-lang.org/docs/stable/langref/records

**main.roc**

```roc
P := { x : U64, y : U64 }

main! = |_args| {
    p : P
    p = { x: 1, y: 2 }
    q : P
    q = P.{ ..p, x: 5 }
    r : P
    r = { ..p, x: 6 }
    echo!(Str.inspect((q, r)))
    Ok({})
}
```

```console
$ roc check --no-cache main.roc
── ✗ invalid nominal record ────────────────────────────────────── main.roc:7:11

I'm having trouble with this nominal type that wraps a record.

q = P.{ ..p, x: 5 }
      ^^^^^^^^^^^^^

The record I found is:

    P

But the nominal type expects:

    { x: U64, y: U64 }

── 1 error and 0 warnings ───────────────────────────────────────────── main.roc
$ echo $?
1
```

### 59. Names of builtin types

- **Missing:** declaring a type named after a builtin type (such as `Str`) gives a warning and hides the builtin. A module file named after one (such as `Str.roc`) is an error.
- **Where readers look:** naming and modules: https://www.roc-lang.org/docs/stable/langref/naming and https://www.roc-lang.org/docs/stable/langref/modules

**main.roc**

```roc
Str := [Foo]

main! = |_args| {
    echo!("hi")
    Ok({})
}
```

```console
$ roc check --no-cache main.roc
── ● builtin type shadowed ──────────────────────────────────────── main.roc:1:1

The type Str shadows a builtin type.

Str := [Foo]
^^^^^^^^^^^^

This may make the builtin type inaccessible in this scope.

── 0 errors and 1 warning ───────────────────────────────────────────── main.roc
$ echo $?
2
```

A module file named `Str.roc`:

**main.roc**

```roc
import Str
main! = |_args| {
    echo!("hi")
    Ok({})
}
```

**Str.roc**

```roc
Str := [].{
    x = 1
}
```

```console
$ roc check --no-cache main.roc
…
── ✗ reserved module name ──────────────────────────────────────────── ./Str.roc

This file is named Str.roc, but Str is the name of a builtin type.

Module names that match builtin types are reserved for those types, so no
module can be named Str.

Rename this module to something else.

── 1 error and 1 warning ────────────────────────────────────────────── main.roc
$ echo $?
1
```

- The part left out above is a confusing "duplicate definition" warning for `import Str` that points into a temporary file under `~/.cache/roc/tmp/`.

### 60. An exposed type that uses a private type

- **Missing:** an exposed type whose fields or payloads name a type that isn't exposed gives a warning. The fixes are to expose the inner type, make the outer type opaque with `::`, or move the inner type into the outer type's associated block.
- **Where readers look:** modules, "Type Modules": https://www.roc-lang.org/docs/stable/langref/modules

**Shape.roc**

```roc
Kind := [Round, Square]

Shape := {
    kind : Kind,
    size : U64,
}
```

```console
$ roc check --no-cache Shape.roc
── ● private type in exposed field ────────────────────────────── Shape.roc:4:12

The kind field of Shape refers to Kind, but Kind is private to this module.

kind : Kind,
       ^^^^

Other modules can see this field because Shape is exposed and not opaque, but
they cannot name this private type.



Hint: Expose the referenced type, make Shape opaque with ::, or move the type
into Shape's associated block.

── 0 errors and 1 warning ──────────────────────────────────────────── Shape.roc
$ echo $?
2
```

### 61. `expect` inside a type's `.{ }` block

- **Missing:** an `expect` can go inside a type's associated block, and `roc test` runs it.
- **Where readers look:** types and statements: https://www.roc-lang.org/docs/stable/langref/types and https://www.roc-lang.org/docs/stable/langref/statements
- The docs should also say that `dbg`, `crash`, `return` and loops can't go directly in the block. Each is an "invalid statement" error.

**Counter.roc**

```roc
Counter := { n : U64 }.{
    inc : Counter -> Counter
    inc = |c| { n: c.n + 1 }

    expect inc({ n: 1 }).n == 3
}
```

```console
$ roc test --no-cache Counter.roc

── ✗ fail ────────────────────────────────────────────────────── Counter.roc:5:5

expect inc({ n: 1 }).n == 3
^^^^^^^^^^^^^^^^^^^^^^^^^^^

Ran 1 tests in 7.2 ms.:
    0 passed
    1 failed
    0 compiler errors
$ echo $?
1
```

### 62. `//` and `%` with negative numbers

- **Missing:** `//` truncates toward zero and `%` takes the sign of the dividend. Only the API doc comments say so.
- **Where readers look:** numbers and operators: https://www.roc-lang.org/docs/stable/langref/numbers and https://www.roc-lang.org/docs/stable/langref/operators

**main.roc**

```roc
main! = |_args| {
    a : I64
    a = -7
    echo!(Str.inspect((a // 2, a % 2, 7.I64 // -2, 7.I64 % -2)))
    Ok({})
}
```

```console
$ roc --no-cache main.roc
(-3, -1, -3, 1)
$ echo $?
0
```

### 63. `foo : _` for a method the compiler can't derive

- **Wrong:** the page calls `_` as the whole type of any other method a compile-time error. It is a warning ("unsupported generated method"), and the run exits with code 2.
- **Where readers look:** static-dispatch: https://www.roc-lang.org/docs/stable/langref/static-dispatch

**main.roc**

```roc
Model := { value : Str }.{
    foo : _
}

main! = |_args| {
    echo!("hi")
    Ok({})
}
```

```console
$ roc --no-cache main.roc
── ● unsupported generated method ───────────────────────────────── main.roc:2:5

The compiler cannot generate the associated method main.Model.foo.

foo : _
^^^^^^^

Using _ as the entire annotation requests a compiler-generated implementation.
The compiler currently supports this for is_eq, to_hash, parser_for,
encoder_for, map, and map!.

── 0 errors and 1 warning ───────────────────────────────────────────── main.roc

hi
$ echo $?
2
```

### 64. An annotation with no value

- **Missing:** a type annotation with no definition gives a warning, and using that name is an error.
- **Where readers look:** statements: https://www.roc-lang.org/docs/stable/langref/statements

**used.roc**

```roc
lonely : U64 -> U64

main! = |_args| {
    echo!(lonely(1).to_str())
    Ok({})
}
```

```console
$ roc check --no-cache used.roc
── ● declaration has no value ───────────────────────────────────── used.roc:1:1

This declaration has a type annotation but no implementation.

lonely : U64 -> U64
^^^^^^^^^^^^^^^^^^^

Add a value body here, or put hosted functions in a platform type module so
they are published through the host boundary.

── ✗ reference has no value ────────────────────────────────────── used.roc:4:11

This refers to a declaration that has a type annotation but no implementation,
so there is no value here to use.

echo!(lonely(1).to_str())
      ^^^^^^

Give that declaration a value body, or stop referring to it here.

── 1 error and 1 warning ────────────────────────────────────────────── used.roc
$ echo $?
1
```

### 65. `where` clause details

- **Missing:** the pages don't say that a `where` clause can require an effectful method (`=>`), that `_` can stand for a whole method type, that listing the same entry twice is allowed, or that the receiver must appear in the annotated type.
- **Where readers look:** static-dispatch, "Where Clauses", and types: https://www.roc-lang.org/docs/stable/langref/static-dispatch

**works.roc**

```roc
Dog := [Dog].{
    speak! : Dog => {}
    speak! = |_| echo!("woof")

    name : Dog -> Str
    name = |_| "Rex"
}

# An effectful method in a where clause
call_speak! : a => {} where [a.speak! : a => {}]
call_speak! = |x| x.speak!()

# `_` as the whole method type
greet : a -> Str where [a.name : _]
greet = |x| "Hi, ${x.name()}"

# The same entry twice
twice : a -> Str where [a.name : a -> Str, a.name : a -> Str]
twice = |x| x.name()

main! = |_args| {
    call_speak!(Dog.Dog)
    echo!(" ${greet(Dog.Dog)} ${twice(Dog.Dog)}")
    Ok({})
}
```

```console
$ roc --no-cache works.roc
woof Hi, Rex Rex
$ echo $?
0
```

A receiver that doesn't appear in the annotated type:

**receiver.roc**

```roc
foo : {} -> {} where [a.decode : {} -> {}]
foo = |_| {}

main! = |_args| {
    foo({})
    Ok({})
}
```

```console
$ roc check --no-cache receiver.roc
── ✗ unbound where receiver ────────────────────────────────── receiver.roc:1:23

The type variable a is not introduced by this annotation's type or a connected
method constraint, so this where clause cannot add the decode method to it.

foo : {} -> {} where [a.decode : {} -> {}]
                      ^^^^^^^^^^^^^^^^^^^

A where clause receiver must be introduced by the annotation's type, or by the
method type of a receiver that is already connected to the annotation. Connect
a to the annotation, or remove this constraint.

── 1 error and 0 warnings ───────────────────────────────────────── receiver.roc
$ echo $?
1
```

### 66. Unused type parameters

- **Missing:** a type parameter that isn't used, as in `Id(a) := U64`, is allowed with no warning, and it keeps `Id(User)` and `Id(Order)` apart.
- **Where readers look:** types: https://www.roc-lang.org/docs/stable/langref/types

**main.roc**

```roc
Id(a) := U64

User := []
Order := []

user_id : Id(User)
user_id = Id.(1)

takes_order : Id(Order) -> Str
takes_order = |_| "order"

main! = |_args| {
    echo!(takes_order(user_id))
    Ok({})
}
```

```console
$ roc check --no-cache main.roc
── ✗ type mismatch ────────────────────────────────────────────── main.roc:13:23

The first argument being passed to this function has the wrong type.

echo!(takes_order(user_id))
                  ^^^^^^^

This argument has the type:

    Id(User)

But takes_order needs the first argument to be:

    Id(Order)

── 1 error and 0 warnings ───────────────────────────────────────────── main.roc
$ echo $?
1
```

### 67. Using a nominal type through an alias

- **Incomplete:** the page says an alias and its type are interchangeable, but doesn't show that with `Pt : Point`, the alias also works for record construction (`Pt.{ x: 1 }`), tags (`Col.Red`) and methods (`Pt.show(p)`).
- **Where readers look:** types, "Type Aliases": https://www.roc-lang.org/docs/stable/langref/types

**main.roc**

```roc
Point := { x : U64 }.{
    show : Point -> Str
    show = |p| p.x.to_str()
}

Color := [Red, Green].{
    name : Color -> Str
    name = |c| match c {
        Red => "red"
        Green => "green"
    }
}

Pt : Point
Col : Color

main! = |_args| {
    p = Pt.{ x: 1 }
    c = Col.Red
    echo!("${Pt.show(p)} ${Col.name(c)}")
    Ok({})
}
```

```console
$ roc --no-cache main.roc
1 red
$ echo $?
0
```

### 68. Where `??` field defaults are allowed

- **Incomplete:** the page says a defaulted field is a field in a nominal record. It doesn't say that a default in a structural record type, an alias or a nested record is an error.
- **Where readers look:** records, "Defaulted Fields": https://www.roc-lang.org/docs/stable/langref/records
- Below, the default in `Opts` is accepted and the one in `f`'s annotation isn't.

**main.roc**

```roc
Opts := { verbose : Bool ?? False, n : U64 }

f : { a : U64 ?? 1 } -> U64
f = |r| r.a

main! = |_args| {
    o : Opts
    o = { n: 1 }
    echo!(Str.inspect(o))
    Ok({})
}
```

```console
$ roc check --no-cache main.roc
── ✗ default not allowed in structural record ───────────────────── main.roc:3:7

Field defaults (??) are only allowed on the fields of a nominal record type
declaration's backing record, not in structural record types (type aliases,
inline annotations, or nested records).

f : { a : U64 ?? 1 } -> U64
      ^^^^^^^^^^^^

Hint: A default belongs to one named type, so declare a nominal type (with :=)
whose backing record carries the default, and use that type here.

── 1 error and 0 warnings ───────────────────────────────────────────── main.roc
$ echo $?
1
```

### 69. A crash inside an `expect`

- **Missing:** a crash during a top-level `expect` fails only that test. The other tests still run.
- **Where readers look:** statements, "Top-level `expect`": https://www.roc-lang.org/docs/stable/langref/statements

**main.roc**

```roc
boom : U64 -> U64
boom = |n| if n > 0 { crash "crashed in test" } else 0

expect boom(1) == 0

expect 1 + 1 == 2
```

```console
$ roc test --no-cache --verbose main.roc
PASS: main.roc:6
Roc application crashed with this message:

	crashed in test


── ✗ fail ───────────────────────────────────────────────────────── main.roc:4:1

expect boom(1) == 0
^^^^^^^^^^^^^^^^^^^

Ran 2 tests in 7.2 ms.:
    1 passed
    1 failed
    0 compiler errors
$ echo $?
1
```

### 70. `dbg` in optimised builds

- **Incomplete:** the page mentions only the warning. The `dbg` output stays in the built program, and `roc build` (default `--opt=speed`) exits with code 2.
- **Where readers look:** statements, "dbg": https://www.roc-lang.org/docs/stable/langref/statements

**main.roc**

```roc
main! = |args| {
    n = List.len(args)
    dbg n
    echo!("done")
    Ok({})
}
```

```console
$ roc build --no-cache main.roc --output=app
── ● `dbg` in optimized build ───────────────────────────────────── main.roc:3:5

This optimized build was compiled from a dbg statement.

dbg n
^^^^^

Builds with --opt=speed keep dbg output, but dbg is intended for debugging.

To build for debugging, use --opt=dev.

0 errors and 1 warning found in 166ms while successfully building:

    app
$ echo $?
2
$ ./app
[dbg] 0
done
$ echo $?
0
```

## Details: Builtins and JSON

### 71. Sorting and comparing strings, floats, tuples and records

- **Missing:** `.sort()` on a list of strings, floats, tuples or records is a compile error, and so is `"a" < "b"`; no page says so.
- **Where readers look:** [lists](https://www.roc-lang.org/docs/stable/langref/lists/), [strings](https://www.roc-lang.org/docs/stable/langref/strings/), the method table in [static dispatch](https://www.roc-lang.org/docs/stable/langref/static-dispatch/), and `List.sort` on the [List API page](https://www.roc-lang.org/docs/stable/List/).
- `sort` needs an `order_relative_to` method. That method is missing from the static-dispatch table, which says it lists every such method.
- Integers and `Dec` sort fine. `Str` has no `order_relative_to` at all, so strings need a hand-written comparator.
- `sort_with` with your own comparator works for floats.
- Related: issue 7667 asks for a better error when comparing two strings, and roc-lang/examples issue 240 asks for an example that sorts strings.

**main.roc**

```roc
main! = |_args| {
    words = ["b", "a"].sort()
    floats = [2.5.F64, 1.0].sort()
    less = "a" < "b"
    echo!(Str.inspect((words, floats, less)))
    Ok({})
}
```

```console
$ roc check --no-cache main.roc
── ✗ missing method ────────────────────────────────────────────── main.roc:3:14

A where clause requires the order_relative_to method here, but the type being
used doesn't have that method.

floats = [2.5.F64, 1.0].sort()
         ^^^^^^^^^^^^^^^^^^^^^

The value's type, which does not have a method named order_relative_to, is:

    F64

Hint: For this to work, the type would need to have a method named
order_relative_to associated with it in the type's declaration.

── ✗ missing method ────────────────────────────────────────────── main.roc:2:14

This string's type never resolved to a concrete type, so it has no
order_relative_to method.

words = ["b", "a"].sort()
         ^^^

Its type needs all of these:

    item where [item.order_relative_to : item, item -> [After, Before, Same]]

Hint: None of the built-in string types have a method named order_relative_to.

── ✗ missing method ────────────────────────────────────────────── main.roc:4:12

This string's type never resolved to a concrete type, so it has no is_lt method
for < to call.

less = "a" < "b"
       ^^^

Its type needs all of these:

    a where [a.is_lt : a, a -> Bool]

Hint: None of the built-in string types support <.

── 3 errors and 0 warnings ──────────────────────────────────────────── main.roc
$ echo $?
1
```

**compound.roc** does the same with tuples and records:

```roc
main! = |_args| {
    tuples = [(2.U8, 1.U8), (1, 2)].sort()
    records = [{ a: 2.U8 }, { a: 1 }].sort()
    echo!(Str.inspect((tuples, records)))
    Ok({})
}
```

```console
$ roc check --no-cache compound.roc
── ✗ missing method ────────────────────────────────────────── compound.roc:2:14

A where clause requires the order_relative_to method here, but the type being
used doesn't have that method.

tuples = [(2.U8, 1.U8), (1, 2)].sort()
         ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^

The value's type, which does not have a method named order_relative_to, is:

    (U8, U8)

── ✗ missing method ────────────────────────────────────────── compound.roc:3:15

A where clause requires the order_relative_to method here, but the type being
used doesn't have that method.

records = [{ a: 2.U8 }, { a: 1 }].sort()
          ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^

The value's type, which does not have a method named order_relative_to, is:

    { a: U8 }

── 2 errors and 0 warnings ──────────────────────────────────────── compound.roc
$ echo $?
1
```

**works.roc**

```roc
main! = |_args| {
    floats = [2.5.F64, 1.0].sort_with(|x, y| if x < y Before else if x > y After else Same)
    echo!(Str.inspect(floats))
    Ok({})
}
```

```console
$ roc --no-cache works.roc
[1, 2.5]
$ echo $?
0
```

### 72. `Json.to_str` rejects floats

- **Wrong:** the parsers page says "Strings, numbers, and `Bool`" encode automatically, but a value that contains an `F32` or `F64` is a type error with `Json.to_str`.
- **Where readers look:** [parsers, "Which Types Can Be Parsed"](https://www.roc-lang.org/docs/stable/langref/parsers/).
- `Json.to_str_try` works. It returns `Err` for infinity and NaN. The language reference never mentions it.

**main.roc**

```roc
main! = |_args| {
    echo!(Json.to_str({ x: 1.5.F64 }))
    Ok({})
}
```

```console
$ roc check --no-cache main.roc
── ✗ type mismatch ─────────────────────────────────────────────── main.roc:2:11

The encode_f64 method on JsonEncoding has an incompatible type.

echo!(Json.to_str({ x: 1.5.F64 }))
      ^^^^^^^^^^^

The method encode_f64 has the type:

    F64, JsonEncodeState -> Try(JsonEncodeState, [Infinity, NaN,
    NegativeInfinity])

But I need it to have the type:

    F64, JsonEncodeState -> Try(JsonEncodeState, [])

── 1 error and 0 warnings ───────────────────────────────────────────── main.roc
$ echo $?
1
```

**works.roc**

```roc
main! = |_args| {
    json = Json.to_str_try({ x: 1.5.F64 })?
    echo!(json)
    Ok({})
}
```

```console
$ roc --no-cache works.roc
{"x":1.5}
$ echo $?
0
```

### 73. JSON functions with no doc comment

- **Missing:** `Json.to_str`, `Json.parse`, `Json.parse_trailing_commas`, `Json.parser_camel` and `HttpHeader.parse` have no doc comment.
- **Where readers look:** the [Encoding API page](https://www.roc-lang.org/docs/stable/Encoding/).
- 115 of the entries on that page have no doc comment (see 84). Issue 5096 asks for an example on every builtin function.
- **No example:** this is missing text. Each of these needs a one-line description and an example.

### 74. `Iter.custom`: yielding more items than promised crashes

- **Incomplete:** the iterators page says the count passed to `Iter.custom` as `Ok(n)` must be exact, but not what happens if it isn't: collecting more than `n` items crashes the program.
- **Where readers look:** `Iter.custom` on the [Iter API page](https://www.roc-lang.org/docs/stable/Iter/), and [iterators](https://www.roc-lang.org/docs/stable/langref/iterators/).
- `Iter.custom` has no doc comment. `Stream.custom` has one, and it does say what happens when a stream yields more than its count.

**main.roc**

```roc
main! = |_args| {
    # Promises 1 item, then yields 3.
    items : List(I64)
    items = Iter.custom(0.I64, Ok(1), |s| if s < 3 Ok((s, s + 1)) else Err(NoMore)).collect()
    echo!(Str.inspect(items))
    Ok({})
}
```

```console
$ roc --no-cache main.roc
Roc application crashed with this message:

	Integer subtraction overflowed
$ echo $?
1
```

### 75. `Iter.custom`: the crash message doesn't point at the count

- **Missing:** when the count is too small, the crash says "Integer subtraction overflowed", which doesn't mention `Iter.custom` or the count.
- **Where readers look:** `Iter.custom` on the [Iter API page](https://www.roc-lang.org/docs/stable/Iter/).
- The example in 74 shows this message. Until the message changes, the doc comment should say what it means.

### 76. JSON form of tags with payloads

- **Missing:** the parsers page shows only tags without a payload (`"Active"`); it doesn't say a tag with one payload becomes `{"Tag":value}` and one with several becomes `{"Tag":[...]}`.
- **Where readers look:** [parsers](https://www.roc-lang.org/docs/stable/langref/parsers/) and [tag unions](https://www.roc-lang.org/docs/stable/langref/tag-unions/).

**main.roc**

```roc
Shape : [One(I64), Pair(I64, I64), Zero]

main! = |_args| {
    shapes : List(Shape)
    shapes = [One(3), Pair(1, 2), Zero]
    echo!(Json.to_str(shapes))
    Ok({})
}
```

```console
$ roc --no-cache main.roc
[{"One":3},{"Pair":[1,2]},"Zero"]
$ echo $?
0
```

### 77. "Record Fields Not Known" error

- **Missing:** an unannotated function that reads a field and then encodes the same record is an error until you annotate it or destructure the record.
- **Where readers look:** [parsers](https://www.roc-lang.org/docs/stable/langref/parsers/).
- The error message itself explains it well. The page should mention the rule and the two fixes.

**main.roc**

```roc
label = |r| "${r.name}: ${Json.to_str(r)}"

main! = |_args| {
    echo!(label({ name: "x" }))
    Ok({})
}
```

```console
$ roc check --no-cache main.roc
── ✗ record fields not known ───────────────────────────────────── main.roc:1:27

This encodes a record whose full set of fields is not known.

label = |r| "${r.name}: ${Json.to_str(r)}"
                          ^^^^^^^^^^^

Its type is:

    { name: _field, .. }

The record's type comes only from the fields this definition uses, and the
record is part of the definition's own type, so callers could use it with other
fields too. An encoder needs the exact set of fields.

Hint: Destructure the record to list every field, for example { name, email } =
record, or add a type annotation that lists them.

── 1 error and 0 warnings ───────────────────────────────────────────── main.roc
$ echo $?
1
```

**works.roc**

```roc
label : { name : Str } -> Str
label = |r| "${r.name}: ${Json.to_str(r)}"

main! = |_args| {
    echo!(label({ name: "x" }))
    Ok({})
}
```

```console
$ roc --no-cache works.roc
x: {"name":"x"}
$ echo $?
0
```

### 78. Writing your own format

- **Incomplete:** the "Other Formats" section names only a few of the methods a format needs; the full set is only in `#` comments at the top of the builtins source.
- **Where readers look:** [parsers, "Other Formats"](https://www.roc-lang.org/docs/stable/langref/parsers/) and the [Encoding API page](https://www.roc-lang.org/docs/stable/Encoding/).
- **No example:** a working format is long. The page should list every method a format type must have, with its type.

### 79. Which operations crash

- **Wrong:** the errors page lists integer overflow, division by zero and running out of memory, then says "Each of these has a non-crashing alternative"; running out of memory has none, and neither do `negate`, `abs`, `rem_by`, `mod_by` and `div_trunc_by`.
- **Where readers look:** [errors](https://www.roc-lang.org/docs/stable/langref/errors/), [numbers](https://www.roc-lang.org/docs/stable/langref/numbers/), and the [Num API page](https://www.roc-lang.org/docs/stable/Num/).
- The sentence about memory is already fixed on `main` (PR 13797).
- `Dec` has no `times_try` (issue 12561). `Dec.negate` doesn't crash on the lowest `Dec`; it returns it unchanged (issue 13843).
- The integer types have `plus_try`, `minus_try`, `times_try`, `div_try`, `div_ceil_try` and `pow_try` only.
- On the Num page, the doc comments for integer `plus`, `minus`, `times`, `rem_by`, `mod_by` and `div_trunc_by` don't say they can crash. Those for `negate`, `abs`, `pow`, `div_by` and `div_ceil_by` do.

**main.roc**

```roc
main! = |args| {
    # Depends on the arguments, so it isn't evaluated at compile time.
    x = if List.len(args) > 100 0 else -128.I8
    echo!(Str.inspect(x.negate()))
    Ok({})
}
```

```console
$ roc --no-cache main.roc
Roc application crashed with this message:

	Integer negation overflowed
$ echo $?
1
```

**notry.roc**

```roc
main! = |_args| {
    echo!(Str.inspect((-128.I8).negate_try()))
    Ok({})
}
```

```console
$ roc check --no-cache notry.roc
── ✗ missing method ───────────────────────────────────────────── notry.roc:2:33

This negate_try method is being called on a value whose type doesn't have that
method.

echo!(Str.inspect((-128.I8).negate_try()))
                            ^^^^^^^^^^

The value's type, which does not have a method named negate_try, is:

    I8

Hint: For this to work, the type would need to have a method named negate_try
associated with it in the type's declaration.

── 1 error and 0 warnings ──────────────────────────────────────────── notry.roc
$ echo $?
1
```

### 80. Sort stability

- **Missing:** `sort`, `sort_with`, `sort_reversed` and `sort_with_reversed` don't say whether equal items keep their order.
- **Where readers look:** the [List API page](https://www.roc-lang.org/docs/stable/List/).
- Only `sort_by` and `sort_by_reversed` say equal items keep their input order.
- The example below keeps the order, but a small example can't show that the sort is stable in general. The doc comments should say.

**main.roc**

```roc
main! = |_args| {
    by_key = |(a, _), (b, _)| a.order_relative_to(b)
    pairs = [(2.U8, "first"), (1, "x"), (2, "second"), (2, "third")]
    echo!(Str.inspect(pairs.sort_with(by_key)))
    Ok({})
}
```

```console
$ roc --no-cache main.roc
[(1, "x"), (2, "first"), (2, "second"), (2, "third")]
$ echo $?
0
```

### 81. What number parsing accepts

- **Missing:** the `from_str` doc comments don't say that integers and floats accept hex (`0x1F`), that underscores (`1_0`) are accepted, that floats accept `nan`, or that `Dec.from_str` rejects hex and more than 18 decimal places.
- Issue 13614 reports the `Dec` and hex case as an inconsistency.
- **Where readers look:** `from_str` on the [Num API page](https://www.roc-lang.org/docs/stable/Num/).

**main.roc**

```roc
main! = |_args| {
    echo!(Str.inspect((
        I64.from_str("0x1F"),
        Dec.from_str("0x1F").is_ok(),
        I64.from_str("1_0"),
        F64.from_str("nan").is_ok(),
        Dec.from_str("0.123456789012345678").is_ok(),
        Dec.from_str("0.1234567890123456789").is_ok(),
    )))
    Ok({})
}
```

```console
$ roc --no-cache main.roc
(Ok(31), False, Ok(10), True, True, False)
$ echo $?
0
```

### 82. `Str.reserve` walk-through

- **Wrong:** the `Str.reserve` doc comment says each `concat` in a chain allocates exactly the bytes it needs (26, then 44, then 45); `concat` grows the buffer geometrically, so those sizes are wrong.
- **Where readers look:** `Str.reserve` on the [Str API page](https://www.roc-lang.org/docs/stable/Str/).
- **No example:** capacity isn't visible from Roc code. This comes from reading the string builtins, not from a measurement.
- The comment should describe the growth without exact numbers, or use numbers that match it.

### 83. Builtin types with no introduction

- **Missing:** `Str`, `List`, `Dict`, `Set`, `Iter`, `Try`, `Bool`, `Box`, `Num` and the number types have no description at the top of their API pages.
- **Where readers look:** the [builtin API pages](https://www.roc-lang.org/docs/stable/).
- **No example:** this is missing text. Each type needs a short description with a link to its language reference page.

### 84. 283 API entries with no doc comment

- **Missing:** 283 entries on the live API pages have no doc comment.
- **Where readers look:** the [builtin API pages](https://www.roc-lang.org/docs/stable/).
- Per module:
  - Num: 135 (the number types themselves, `Numeral`'s methods, and `parser_for`, `encoder_for` and the `range_*` methods on each number type).
  - Encoding: 115 (mostly `Json` helpers).
  - Str: 9 (including `is_empty`).
  - Iter: 7 (`custom`, `iter`, `next`, `map`, `keep_if`, `drop_if`, `fold`).
  - Dict: 5.
  - Bool, Box, Crypto, List, Set and Try: 2 each (List: `parser_for` and `for_each!`).
- Issue 5096 is related: it asks for an example on every builtin function.
- The full list per entry can be supplied.
- **No example:** this is missing text.

### 85. Edge cases the doc comments don't cover

- **Missing:** what `Str.split_first` and `Str.split_last` do with an empty separator, what `Str.trim` counts as whitespace, and how float rounding breaks ties.
- **Where readers look:** the [Str](https://www.roc-lang.org/docs/stable/Str/) and [Num](https://www.roc-lang.org/docs/stable/Num/) API pages.
- `Range.step_by`'s doc comment doesn't say what a step of 0 does. The numbers page does (the range is empty), and so does `Iter.step_by`'s doc comment.
- The output below shows: an empty separator matches at the start (`split_first`) or the end (`split_last`); `trim` removes non-ASCII spaces too (U+00A0 and U+3000); ties round away from zero.

**main.roc**

```roc
main! = |_args| {
    echo!(Str.inspect((
        "abc".split_first(""),
        "abc".split_last(""),
        "\u(00A0)x\u(3000)".trim().count_utf8_bytes(),
        F64.round_to_i64_try(2.5),
        F64.round_to_i64_try(-2.5),
    )))
    Ok({})
}
```

```console
$ roc --no-cache main.roc
(Ok({ after: "abc", before: "" }), Ok({ after: "", before: "abc" }), 1, Ok(3), Ok(-3))
$ echo $?
0
```

### 86. SIMD types

- **Missing:** `U8x16` and the other SIMD types appear only on the Num API page; the numbers page doesn't mention them.
- **Where readers look:** [numbers](https://www.roc-lang.org/docs/stable/langref/numbers/).
- **No example:** one line with a link to the [Num API page](https://www.roc-lang.org/docs/stable/Num/) would do.

### 87. Codecs for wrapped values, and parsers built on derived ones

- **Missing:** the parsers page shows only a record-backed type; it doesn't show that `Username := Str.{ encoder_for : _ }` encodes as a plain string, or that a custom `parser_for` can call a derived one.
- **Where readers look:** [parsers](https://www.roc-lang.org/docs/stable/langref/parsers/) and [static dispatch](https://www.roc-lang.org/docs/stable/langref/static-dispatch/).

**main.roc**

```roc
Username := Str.{ encoder_for : _ }

main! = |_args| {
    echo!(Json.to_str({ user: Username.("sam") }))
    Ok({})
}
```

```console
$ roc --no-cache main.roc
{"user":"sam"}
$ echo $?
0
```

**parser.roc**

```roc
Flag := [On, Off].{
    parser_for : _
}

# A custom parser built on Flag's derived one.
Wrap := [W(Flag)].{
    parser_for = |encoding| {
        parse_flag = Flag.parser_for(encoding)
        |state| {
            parsed = parse_flag(state)?
            Ok({ value: W(parsed.value), rest: parsed.rest })
        }
    }
}

main! = |args| {
    parsed : Try(Wrap, _)
    parsed = Json.parse(args.first() ?? "")
    match parsed {
        Ok(W(On)) => echo!("On")
        Ok(W(Off)) => echo!("Off")
        Err(_) => echo!("error")
    }
    Ok({})
}
```

```console
$ roc --no-cache parser.roc '"On"'
On
$ echo $?
0
```

### 88. Broken links and names

- **Wrong:** some links on the API pages render as plain text, and an example uses a function that doesn't exist.
- **Where readers look:**
  - The [Stream API page](https://www.roc-lang.org/docs/stable/Stream/) shows `[Stream.fold!]`, `[Stream.for_each!]` and `[Stream.collect!]` as literal text. Links to names ending in `!` don't render.
  - `List.len` on the [List API page](https://www.roc-lang.org/docs/stable/List/) shows "#U64", "#I64" and "#I32" as literal text.
  - The [TryOperatorDesugaring example](https://www.roc-lang.org/examples/TryOperatorDesugaring/README.html), marked "Validated with Roc 0.1.0", says `x + 1` desugars to `Num.add(x, 1)`. There is no `Num.add`. The open roc-lang/examples PR 257 changes this to `x.plus(1)`.

**main.roc**

```roc
main! = |_args| {
    echo!(Str.inspect(Num.add(1, 2)))
    Ok({})
}
```

```console
$ roc check --no-cache main.roc
── ✗ does not exist ────────────────────────────────────────────── main.roc:2:23

Num.add does not exist.

echo!(Str.inspect(Num.add(1, 2)))
                  ^^^^^^^

── 1 error and 0 warnings ───────────────────────────────────────────── main.roc
$ echo $?
1
```

## Details: Modules, packages and platforms

### 89. What a host must provide

- **Incomplete:** the platforms page says the host provides `malloc` and `free`; the real contract is six functions, `roc_alloc`, `roc_dealloc`, `roc_realloc`, `roc_dbg`, `roc_expect_failed` and `roc_crashed`, and no page gives their signatures or rules.
- **Where readers look:** [platforms, "Memory management"](https://www.roc-lang.org/docs/stable/langref/platforms/) and [modules, "Platform Modules"](https://www.roc-lang.org/docs/stable/langref/modules/).
- In C terms, the 0.1.0 signatures are:
  - `void *roc_alloc(size_t length, size_t alignment)`
  - `void roc_dealloc(void *ptr, size_t alignment)`
  - `void *roc_realloc(void *ptr, size_t new_length, size_t alignment)`
  - `void roc_dbg(const uint8_t *bytes, size_t len)`
  - `void roc_expect_failed(const uint8_t *bytes, size_t len)`
  - `void roc_crashed(const uint8_t *bytes, size_t len)`
- The page should also say what each must do, for example whether `roc_crashed` may return.
- **No example:** it needs a host binary.

### 90. Who releases reference-counted arguments passed to the host

- **Missing:** when Roc calls a hosted function, the host owns every reference-counted argument and must release it, store it or return it.
- **Where readers look:** [platforms](https://www.roc-lang.org/docs/stable/langref/platforms/), [boxes](https://www.roc-lang.org/docs/stable/langref/boxes/), and [modules, "Hosted type modules"](https://www.roc-lang.org/docs/stable/langref/modules/).
- The rule is written only in the comments of the files that `roc glue` generates.
- **No example:** it needs a host binary.

### 91. The `provides` example doesn't compile

- **Wrong:** the modules page's platform header uses `provides { "roc__entrypoint": main }`; `roc__` is a reserved prefix, and `main` comes from the app, so it can't be provided directly.
- **Where readers look:** [modules, "Platform Modules" and "provides"](https://www.roc-lang.org/docs/stable/langref/modules/).
- The page also says `provides` lists "Roc functions" (see 97).

**main.roc** (the page's header, with `exposes`, `packages` and `targets` filled in)

```roc
platform "my-platform"
    requires { main : Str -> Str }
    exposes []
    packages {}
    provides { "roc__entrypoint": main }
    targets: {
        inputs_dir: "targets/",
        x64musl: { inputs: ["libhost.a", app] },
    }
```

```console
$ roc check --no-cache main.roc
── ✗ required value in provides ────────────────────────────────── main.roc:5:35

main is supplied by the app through the platform's requires section, so
provides cannot expose it to the host directly.

provides { "roc__entrypoint": main }
                              ^^^^

Define a platform-local entrypoint which forwards to main, then reference that
entrypoint from provides. For example:

main_for_host = main

── ✗ invalid hosted section ────────────────────────────────────────────────────

The platform header uses the linker symbol roc__entrypoint, but the roc__
prefix is reserved for symbols the Roc compiler generates internally. Pick a
different symbol.

── 2 errors and 0 warnings ──────────────────────────────────────────── main.roc
$ echo $?
1
```

A version that compiles:

```roc
platform "my-platform"
    requires { main : Str -> Str }
    exposes []
    packages {}
    provides { "entrypoint": main_for_host }
    targets: {
        inputs_dir: "targets/",
        x64musl: { inputs: ["libhost.a", app] },
    }

main_for_host : Str -> Str
main_for_host = main
```

```console
$ roc check --no-cache main.roc
No errors found in 4ms for main.roc
$ echo $?
0
```

### 92. `roc bundle` leaves out the host files

- **Missing:** `roc bundle` checks that the files in `targets` exist, but doesn't put them in the bundle and doesn't warn.
- **Where readers look:** [packages, "URL Packages"](https://www.roc-lang.org/docs/stable/langref/packages/) and [modules, "targets"](https://www.roc-lang.org/docs/stable/langref/modules/).
- This may be a bug rather than a docs gap. Please confirm which: either the docs should say how host files get into a platform bundle, or `roc bundle` should add them.

**main.roc** is the version that compiles from 91. The host file is a placeholder:

```console
$ mkdir -p targets/x64musl out
$ echo 'not a real library' > targets/x64musl/libhost.a
$ roc bundle --output-dir out main.roc
Created: out/BBzLE4U17Yt9rv1LTQ1E8N63swoLo4xNHbeRLrFLePxA.tar.zst
Compressed size: 246 bytes
Uncompressed size: 285 bytes
Compression ratio: 1.16:1
Time: 1 ms
$ echo $?
0
$ tar --zstd -tf out/*.tar.zst
main.roc
```

- Expected: `targets/x64musl/libhost.a` in the bundle as well.
- Without the file, the same command fails with "missing target file" (see 96), so `roc bundle` knows about it.

### 93. "Anonymous Recursion" caused by `?`

- **Missing:** a bare `?` in a higher-order function, combined with `? Tag` in its callback, gives an "Anonymous Recursion" error, and the hint (use a nominal type) points the wrong way.
- **Where readers look:** [errors, "Returning Errors Early (with `?`)"](https://www.roc-lang.org/docs/stable/langref/errors/), [operators](https://www.roc-lang.org/docs/stable/langref/operators/) and [types](https://www.roc-lang.org/docs/stable/langref/types/).
- Tagging the outer `?` as well fixes it (`fixed.roc` below).
- Issue 11469 and issue 11470 reported similar cases and are closed. This one still fails in 0.1.0.

**main.roc**

```roc
transaction = |execute, operation| {
    _ = execute("BEGIN")?
    operation({})
}

save = |execute|
    transaction(
        execute,
        |{}| {
            _ = execute("INSERT") ? InsertFailed
            Ok({})
        },
    )

main! = |_args| {
    save(|_sql| Ok({}))?
    echo!("saved")
    Ok({})
}
```

```console
$ roc check --no-cache main.roc
── ✗ anonymous recursion ────────────────────────────────────────── main.roc:6:1

I am inferring a recursive type that has no name somewhere in save.

save = |execute|
    transaction(
        execute,
        |{}| {
            _ = execute("INSERT") ? InsertFailed
            Ok({})
        },
    )

Here is the type I'm inferring. You will see <RecursiveType> for parts of the
type that repeat.

    [InsertFailed(<RecursiveType>)]

Hint: Recursive types are only allowed through nominal types. If you need a
recursive data structure, define a nominal type using :=.

── ✗ anonymous recursion ───────────────────────────────────────── main.roc:15:1
…
── 2 errors and 0 warnings ──────────────────────────────────────────── main.roc
$ echo $?
1
```

**fixed.roc** is the same file with line 2 changed to `_ = execute("BEGIN") ? BeginFailed`:

```console
$ roc --no-cache fixed.roc
saved
$ echo $?
0
```

### 94. Types allowed at the host boundary

- **Incomplete:** the modules page says type variables in a hosted function must be inside a `Box`, but not that functions crossing the boundary must be boxed, that `..` and `?:` fields aren't allowed, that provided functions can't have type variables, or that host errors must be rebuilt to widen them.
- **Where readers look:** [modules, "Hosted type modules"](https://www.roc-lang.org/docs/stable/langref/modules/), [platforms](https://www.roc-lang.org/docs/stable/langref/platforms/) and [boxes](https://www.roc-lang.org/docs/stable/langref/boxes/).
- The boxing rule covers functions inside `Iter` and `Stream` too.

**main.roc**

```roc
platform "my-platform"
    requires { main : Str -> Str }
    exposes []
    packages {}
    provides { "entry": main_for_host, "adder": make_adder, "ident": identity, "opt": with_default }
    targets: {
        inputs_dir: "targets/",
        x64musl: { inputs: ["libhost.a", app] },
    }

main_for_host : Str -> Str
main_for_host = main

make_adder : U64 -> (U64 -> U64)
make_adder = |n| |m| n + m

identity : a -> a
identity = |x| x

with_default : { size ?: U64 } -> U64
with_default = |_r| 0
```

```console
$ roc check --no-cache main.roc
── ✗ hosted function requires boxed lambda ─────────────────────── main.roc:15:1

Host-visible functions must be boxed.

make_adder = |n| |m| n + m
^^^^^^^^^^

signature -> result contains an unboxed function value. Make that value the
immediate payload of its own Box, or box a record, tuple, list, tag, or user
type that holds it. An argument or result of a boxed function does not count,
because the host passes and receives those values itself.

── ✗ polymorphic provided function ─────────────────────────────── main.roc:18:1

A function provided to the host cannot have type variables.

identity = |x| x
^^^^^^^^

Its type is:
a -> a

The host cannot instantiate a polymorphic Roc function. Give this entrypoint a
monomorphic type; platform abstract aliases are allowed.

── ✗ host boundary forbids optional fields ─────────────────────── main.roc:21:1

Host-bound types cannot contain `?:` record fields.

with_default = |_r| 0
^^^^^^^^^^^^

Replace each ?: field with a required field whose value explicitly represents
absence before it crosses the host boundary.

── 3 errors and 0 warnings ──────────────────────────────────────────── main.roc
$ echo $?
1
```

### 95. Tag unions sent to a host

- **Wrong:** the tag unions page says a tag union sent to the host must be closed with the unimplemented `..[]`; a plain `[A, B]` already works, and adding `..` is what's rejected. Issue 12666 tracks `..[]`.
- **Where readers look:** [tag unions, "Closed Tag Unions" and "Limitations"](https://www.roc-lang.org/docs/stable/langref/tag-unions/).

**main.roc**

```roc
platform "my-platform"
    requires { main : Str -> Str }
    exposes []
    packages {}
    provides { "entry": main_for_host, "closed": closed, "open": open }
    targets: {
        inputs_dir: "targets/",
        x64musl: { inputs: ["libhost.a", app] },
    }

main_for_host : Str -> Str
main_for_host = main

closed : U64 -> [Small, Big]
closed = |n| if n > 10 Big else Small

open : U64 -> [Small, Big, ..]
open = |n| if n > 10 Big else Small
```

```console
$ roc check --no-cache main.roc
── ✗ host boundary requires closed rows ────────────────────────── main.roc:18:1

Host-bound types cannot contain open record or tag-union rows.

open = |n| if n > 10 Big else Small
^^^^

Close every record and tag-union row in this type before it crosses the host
boundary.

── 1 error and 0 warnings ───────────────────────────────────────────── main.roc
$ echo $?
1
```

Only `open` is reported; `closed` is accepted.

### 96. Layout of `targets` files

- **Incomplete:** the modules page doesn't say that each target's files go in a folder named after the target, `<inputs_dir>/<target>/`.
- **Where readers look:** [modules, "targets"](https://www.roc-lang.org/docs/stable/langref/modules/).
- The page says `inputs_dir` "contains the files for each target", but not that there is a folder per target.
- The page also doesn't list the values `import_memory` takes (`Zeroed`, `Uninitialized` or `No`).

**main.roc** is the version that compiles from 91. Here `libhost.a` is put straight in `targets/`:

```console
$ mkdir -p targets out
$ echo x > targets/libhost.a
$ roc bundle --output-dir out main.roc
── ✗ missing target file ───────────────────────────────────────────────────────

The targets section declares file x64musl for target x64musl but this file
doesn't exist.

Expected file at: targets/x64musl

Either add the missing file or remove it from the targets section.
$ echo $?
1
$ mkdir targets/x64musl
$ roc bundle --output-dir out main.roc
── ✗ missing target file ───────────────────────────────────────────────────────

The targets section declares file libhost.a for target x64musl but this file
doesn't exist.

Expected file at: targets/x64musl/libhost.a

Either add the missing file or remove it from the targets section.
$ echo $?
1
```

- The first message also calls the folder `x64musl` a "file".

### 97. `provides` can export constants

- **Incomplete:** the modules page says `provides` "lists the Roc functions the host can call"; a non-function value can be provided too, and the host reads it as data.
- **Where readers look:** [modules, "provides"](https://www.roc-lang.org/docs/stable/langref/modules/).
- The example only shows that `roc check` accepts it. Reading the value from a host needs a host binary.

**main.roc**

```roc
platform "my-platform"
    requires { main : Str -> Str }
    exposes []
    packages {}
    provides { "entry": main_for_host, "answer_for_host": answer_for_host }
    targets: {
        inputs_dir: "targets/",
        x64musl: { inputs: ["libhost.a", app] },
    }

main_for_host : Str -> Str
main_for_host = main

answer_for_host : I64
answer_for_host = 42
```

```console
$ roc check --no-cache main.roc
No errors found in 4ms for main.roc
$ echo $?
0
```

### 98. What counts as the same package

- **Incomplete:** the packages page explains how versions are chosen, but not that packages are matched by their URL without the version and hash, or that version `0.0.0` is reserved.
- That packages can't depend on each other in a cycle is said only in passing, in the modules page's design notes about Rust.
- Issue 13612 asks to change part of the version rules.
- **Where readers look:** [packages, "Package Versions"](https://www.roc-lang.org/docs/stable/langref/packages/).
- **No example:** it needs published package URLs.

### 99. "Infinite Type" error

- **Incomplete:** no page mentions the "infinite type" error, and the message gives no cause or hint (issue 13734 is about its length). The functions page ("Recursion and Type Variables") explains the cause in this example, but doesn't name the error.
- **Where readers look:** [types](https://www.roc-lang.org/docs/stable/langref/types/) and [errors](https://www.roc-lang.org/docs/stable/langref/errors/).

**main.roc**

```roc
wrap_forever = |x| wrap_forever([x])

main! = |_args| {
    echo!("hi")
    Ok({})
}
```

```console
$ roc check --no-cache main.roc
── ✗ infinite type ──────────────────────────────────────────────── main.roc:1:1

I am inferring a weird self-referential type.

wrap_forever = |x| wrap_forever([x])
^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^

Here is my best effort at writing down the type. You will see <RecursiveType>
for parts of the type that repeat infinitely.

    List(<RecursiveType>)

── 1 error and 0 warnings ───────────────────────────────────────────── main.roc
$ echo $?
1
```

### 100. How to write a platform

- **Missing:** there is no guide to writing a platform; the platforms page says "There is not yet an official guide about how to create a platform".
- **Where readers look:** [platforms](https://www.roc-lang.org/docs/stable/langref/platforms/), the [tutorial](https://www.roc-lang.org/tutorial) and the [examples](https://www.roc-lang.org/examples).
- The page lists example platforms, and the tutorial links templates for Rust, Zig and Go.
- The open roc-lang/examples PR 333 adds a platform authoring example.
- **No example:** this is a missing page. 89 to 97 list facts such a guide needs.

### 101. "Type inference never needs hints"

- **Wrong:** the types page says the compiler "can figure out the type of every value in your program without any type annotations at all" and that "type inference never needs hints"; some programs need an annotation.
- **Where readers look:** [types, "Roc's Type System"](https://www.roc-lang.org/docs/stable/langref/types/), [/faq](https://www.roc-lang.org/faq) and [/friendly](https://www.roc-lang.org/friendly).
- 77 shows a second case.

**main.roc**

```roc
main! = |args| {
    match Json.parse(args.first() ?? "") {
        Ok(n) => echo!(Str.inspect(n))
        Err(_) => echo!("not a number")
    }
    Ok({})
}
```

```console
$ roc check --no-cache main.roc
── ✗ missing method ────────────────────────────────────────────── main.roc:2:11

This parser_for call is on a value of type _val, which never resolved to a
concrete type, so it has no parser_for method.

match Json.parse(args.first() ?? "") {
      ^^^^^^^^^^

Using the value somewhere that requires a specific type, or annotating it, will
give it one.

── 1 error and 0 warnings ───────────────────────────────────────────── main.roc
$ echo $?
1
```

**works.roc** adds an annotation:

```roc
main! = |args| {
    parsed : Try(U64, _)
    parsed = Json.parse(args.first() ?? "")
    match parsed {
        Ok(n) => echo!(Str.inspect(n))
        Err(_) => echo!("not a number")
    }
    Ok({})
}
```

```console
$ roc --no-cache works.roc 42
42
$ echo $?
0
```

### 102. What `roc bundle` finds by itself

- **Wrong:** the packages page says to list every file (`roc bundle main.roc Parser.roc Encoder.roc`); `roc bundle main.roc` follows imports and adds the imported files itself. The tutorial already uses the short form.
- **Where readers look:** [packages](https://www.roc-lang.org/docs/stable/langref/packages/).
- Every file must be inside the folder that holds `main.roc`. The page doesn't say so.

**main.roc**

```roc
package [Helper] {}
```

**Helper.roc**

```roc
import Other

Helper := {}.{
    value : Str
    value = Other.name
}
```

**Other.roc**

```roc
Other := {}.{
    name : Str
    name = "x"
}
```

```console
$ mkdir out
$ roc bundle --output-dir out main.roc
Created: out/3sx4YnaPZPcJbphPjnMcxGeuE6r5agA1o3ZkB1svPo4J.tar.zst
Compressed size: 204 bytes
Uncompressed size: 136 bytes
Compression ratio: 0.67:1
Time: 6 ms
$ echo $?
0
$ tar --zstd -tf out/*.tar.zst
main.roc
Helper.roc
Other.roc
```

### 103. Platforms exposing nested types

- **Missing:** a platform can expose a type nested in a module, as in `exposes [Container.Blub]`; apps then import it as `pf.Blub`.
- **Where readers look:** [modules, "exposes"](https://www.roc-lang.org/docs/stable/langref/modules/).

**platform/main.roc**

```roc
platform "blub"
    requires {} { main! : {} => U64 }
    exposes [Container.Blub]
    packages {}
    provides { "roc_main": main_for_host! }
    targets: {}

import Container

main_for_host! : {} => U64
main_for_host! = |_| main!({})
```

**platform/Container.roc**

```roc
Container :: [].{
    Blub :: [].{
        answer : U64
        answer = 42
    }

    internal : U64
    internal = 99
}
```

**app.roc**

```roc
app [main!] { pf: platform "platform/main.roc" }

import pf.Blub

main! = |_| Blub.answer
```

```console
$ roc check --no-cache app.roc
No errors found in 6ms for app.roc
$ echo $?
0
```

### 104. Header and import path rules

- **Incomplete:** the packages page gives only the naming rules for shorthands; it doesn't say a shorthand can't repeat, a path can't use `${...}` or escapes, a platform path can't be absolute, or that an import's name must match the file name's case.
- **Where readers look:** [packages, "Shorthands"](https://www.roc-lang.org/docs/stable/langref/packages/) and [modules](https://www.roc-lang.org/docs/stable/langref/modules/).
- The examples use the `platform` folder from 103. The case rule isn't shown, because it matters only on file systems that ignore case.

**dup.roc**

```roc
app [main!] { pf: platform "platform/main.roc", pf: "platform/main.roc" }

import pf.Blub

main! = |_| Blub.answer
```

```console
$ roc check --no-cache dup.roc
── ✗ duplicate package shorthand ────────────────────────────────── dup.roc:1:49

I was parsing a dependency record, and this name was already given to an
earlier dependency in the same record.

app [main!] { pf: platform "platform/main.roc", pf: "platform/main.roc" }
                                                ^^^^^^^^^^^^^^^^^^^^^^^

Each name in a dependency record refers to exactly one platform or package, so
every entry needs its own name. Remove this entry, or rename one of the two.

For example:
    { json: "../json/main.roc", json_old: "../json_old/main.roc" }

── 1 error and 0 warnings ────────────────────────────────────────────── dup.roc
$ echo $?
1
```

**interp.roc**

```roc
app [main!] { pf: platform "${"platform"}/main.roc" }

import pf.Blub

main! = |_| Blub.answer
```

```console
$ roc check --no-cache interp.roc
── ✗ dependency source not plain ─────────────────────────────── interp.roc:1:28

I was parsing a dependency entry, and its path or URL uses string interpolation
or an escape sequence.

app [main!] { pf: platform "${"platform"}/main.roc" }
                           ^^^^^^^^^^^^^^^^^^^^^^^^

Dependency sources are read exactly as they are written, so write the path or
URL out in full, without ${...} or \ escapes.

For example:
    json: "../json/main.roc"

── 1 error and 0 warnings ─────────────────────────────────────────── interp.roc
$ echo $?
1
```

**abs.roc**

```roc
app [main!] { pf: platform "/opt/platform/main.roc" }

import pf.Blub

main! = |_| Blub.answer
```

```console
$ roc check --no-cache abs.roc
── ✗ absolute platform path ────────────────────────────────────────────────────

Absolute paths are not allowed for platform specifications.

    /opt/platform/main.roc

Tip: Use a relative path like ../path/to/platform or a URL.

── 1 error and 0 warnings ────────────────────────────────────────────── abs.roc
$ echo $?
1
```
