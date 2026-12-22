# Command line and tooling: checked against 0.1.0

Scope: the "Command line and tooling" table (19 rows), "Why the live docs are behind", and items 1, 5, 6, 7 and 9 of "The 10 most important gaps" in `DOCS_GAPS.md`.

How it was checked:

- Release 0.1.0 is tag `0.1.0`, commit `ee835686f9` (2026-11-23).
- Source and docs were read through git objects (`git show 0.1.0:...`, `git grep ... 0.1.0`).
- "Ran" means I ran the 0.1.0 compiler (`roc version` prints `0.1.0`).
- The repo's docs at 0.1.0 are `docs/langref/*.md` and `docs/mini-tutorial-new-compiler.md`. The live tutorial, install pages, examples and `/fast` live in other repos, so I fetched those pages from roc-lang.org.
- `docs/mini-tutorial-new-compiler.md` at 0.1.0 is not the live `/tutorial`. The live tutorial has different headings ("Installation", "REPL", "Hello, World!", ...). On main the file is now a redirect to the live tutorial.
- Most PRs cited for these rows are in 0.1.0. Four are not: 13787, 13907, 13964 and 14070. They are noted in the rows they affect.

Verdict counts are at the end.

## Command line and tooling

### 1. Exit code 2 on warnings

- Docs at 0.1.0: Different.
  - The repo's mini-tutorial says shadowing gives "a compile-time warning with exit code 2" and that CI will fail.
  - It doesn't say this holds for every warning, or for `roc check`, `build`, `test` and running an app.
  - That file was never on the live site. The live tutorial and `--help` don't mention it.
- Behaviour at 0.1.0: Same.
  - An unused variable makes `roc check` and `roc build` exit 2.
  - Running the app also exits 2 after it prints its output normally.
  - `roc test` exits 2 when all tests pass but a warning is shown. The warning here was the "module header deprecated" one.
  - With no warnings, the same files exit 0.
- Verdict: Real gap.
- Evidence:
  - Ran: `gaps-cli/warn.roc`, `gaps-cli/ok.roc` and `gaps-cli/t/Inl.roc`.
  - `0.1.0:docs/mini-tutorial-new-compiler.md:126-127`
  - PR 8883 is in 0.1.0.

### 2. Hot reload and `--watch`

- Docs at 0.1.0: Yes, the gap is there.
  - No 0.1.0 doc mentions watch or hot reload.
  - The live `/fast` page says "In the future, hot code loading can make the feedback loop even faster".
- Behaviour at 0.1.0: Same.
  - `run.watch = run.explicit_watch or run.opt == .dev`.
  - URL sources and installed shorthands are not watched, and an explicit `--watch` on them is an error.
  - Default (headerless) apps never hot reload.
  - `check`, `test` and `build` show `--watch` in their `--help`.
  - A detail missing from the row: the run-level `--watch` and `--timings` flags have no help text, so top-level `roc --help` doesn't list them.
  - `roc --watch ok.roc` on a headerless app just runs once and exits 0, with no message (ran).
- Verdict: Real gap.
- Evidence:
  - `0.1.0:src/cli/cli_args.zig:1430`, `:773-774`, `:847`, `:914`, `:994`
  - `0.1.0:src/cli/main.zig:2005-2043`, `:2652-2656`, `:3496`
  - Ran `roc --watch ok.roc`. Did not run hot reload on a platform app, because that needs a platform host.
  - PRs 9739, 10144 and 12675 are all in 0.1.0.

### 3. Passing arguments to an app

- Docs at 0.1.0: Yes, the gap is there.
  - The live CommandLineArgs example shows `roc -- some_argument`.
  - The live CommandLineArgsFile example shows `roc -- input.txt` (twice) and `roc main.roc -- input.txt`.
  - The 0.1.0 repo docs don't describe how arguments are passed. The live tutorial shows it correctly (`roc main.roc hello world`).
- Behaviour at 0.1.0: Same.
  - `roc args.roc -- x` gives the app `["--", "x"]`.
  - `roc -- input.txt` compiles `input.txt` as Roc source and fails with a parse error (exit 1).
- Verdict: Real gap.
- Evidence:
  - Ran `gaps-cli/args.roc` and `gaps-cli/input.txt`.
  - `0.1.0:src/cli/cli_args.zig:1621-1624` is the unit test that expects `--` to be passed to the app.
  - PR 12660 is in 0.1.0.

### 4. Optimisation levels

- Docs at 0.1.0: Yes, the gap is there.
  - The docs name only `--opt=speed`: `0.1.0:docs/langref/types.md:467`, the mini-tutorial at lines 312 and 339, and the live tutorial and `/friendly`.
  - The statements page says `roc build` makes an optimized program by default, but not at which level.
  - `--help` does list all four values and the defaults: `dev` for run, test and REPL, and `speed` for `build`.
- Behaviour at 0.1.0: Same.
  - `default_build_opt = .speed` and `default_dev_opt = .dev`.
- Verdict: Real gap. It is a docs gap only, because `--help` covers it.
- Evidence:
  - `0.1.0:src/cli/cli_args.zig:125-129`
  - Ran `roc --help` and `roc build --help`.

### 5. CPU needed by default builds

- Docs at 0.1.0: Yes, the gap is there.
  - No doc mentions AVX2, AES, the CPU level or `v1` targets.
  - `--help` says "A v1 in the name (x64v1musl) targets the oldest CPUs". It doesn't say that default builds need a recent CPU.
- Behaviour at 0.1.0: Same.
  - The CPU-level comment is word for word the same as on main: x86-64-v3 plus AES and PCLMULQDQ, and arm64 with AES, DotProd and SHA-256.
  - `roc build --target=x64v1musl` works.
- Verdict: Real gap.
- Evidence:
  - `0.1.0:src/target/mod.zig:265-293`
  - Ran the `x64v1musl` build.
  - PRs 10302 and 10565 are in 0.1.0.

### 6. Installer and PATH

- Docs at 0.1.0: Yes, the gap is there. The live install pages are the 0.1.0 install pages: both install scripts pin `VERSION="0.1.0"`.
- Behaviour at 0.1.0: Same.
  - The script runs `tar -xf` in the current folder, at line 87.
  - The PATH question is `[y/N]`, at line 135, so pressing Enter means No.
  - The Linux page's next step is "In a new terminal ... `roc hello.roc`", which then fails.
  - One detail the row leaves out: on No, the script prints the `export PATH=...` line to run. The web page still doesn't mention it.
  - The PowerShell script says "There is no Windows arm64 build in this release".
  - No page gives upgrade or uninstall steps.
- Extra finding, not in the row: the shell installer reads `ROC_INSTALL_DIR` as the folder to copy the `roc` binary into. The 0.1.0 compiler reads the same variable as the root for `roc install` apps.
  - So someone who keeps it exported after installing gets installed apps under their binary folder.
  - Installer: `install_roc.sh:91-96`.
  - Compiler: `0.1.0:src/cli/install.zig:163-170`.
- Verdict: Real gap.
- Evidence:
  - Fetched `https://roc-lang.org/install_roc.sh` and `https://roc-lang.org/install_roc.ps1`.
  - Read the live `/install/linux` and `/install/windows` pages.

### 7. Installing and running apps by URL

- Docs at 0.1.0: Yes, the gap is there. There is no `roc install` text in 0.1.0 `docs/langref`.
- Behaviour at 0.1.0: Same.
  - `roc install --help` says installs "are scoped to the compiler version that installed them".
  - There is no uninstall command in `roc --help`.
  - `roc run` accepts a URL or a shorthand.
- Verdict: Real gap.
- Evidence:
  - `0.1.0:src/cli/install.zig:5`, `:163-170`, `:208-210`
  - `0.1.0:src/cli/main.zig:2001`, `:2039`
  - Ran `roc install --help`.
  - PR 10289 is in 0.1.0.

### 8. Target list and cross-compiling

- Docs at 0.1.0: Yes, the gap is there.
  - `docs/langref/modules.md` "targets" shows only examples (`x64musl`, `arm64mac`, `x64win` and others) for platform authors.
  - `roc --help` at 0.1.0 does list all target names, including MinGW and the three BSDs.
- Behaviour at 0.1.0: Mostly the same, with one difference.
  - Same: glibc targets can only be built on Linux (`unsupported_glibc_cross`).
  - Same: a headerless app cross-builds to `x64freebsd` and `x64glibc`.
  - Different: at 0.1.0 a headerless app can't be cross-built for `x64openbsd`. The error says Roc "does not ship an OpenBSD sysroot". PR 13787, which added this, is not in 0.1.0.
- Verdict: Real gap. For a 0.1.0 reader, the OpenBSD part doesn't apply.
- Evidence:
  - `0.1.0:src/cli/main.zig:11231`
  - `0.1.0:docs/langref/modules.md:535-616`
  - Ran builds for `x64openbsd`, `x64freebsd`, `x64glibc` and `x64v1musl`.

### 9. REPL commands

- Docs at 0.1.0: Yes, the gap is there. The live tutorial covers only `:q`, and the 0.1.0 langref has no REPL section.
- Behaviour at 0.1.0: Different.
  - Same: `:help`, `:q`, `:defs` and `:t` work, and piped input works.
  - Not in 0.1.0: loading `main.roc` or a named file. `roc repl main.roc` gives "unexpected argument".
  - Not in 0.1.0: running effects. `echo!` is "not defined".
  - Imports of a root module also come with PR 14070, which is not in 0.1.0.
- Verdict: Real gap for the commands. "Only on main" for loading files, imports and effects.
- Evidence:
  - Ran `printf ':help\nx = 1\n:t x\n:defs\n1 + 2\n:q\n' | roc repl`, `echo!` in the REPL, and `roc repl main.roc`.
  - PRs 9755 and 11701 are in 0.1.0.
- Side note, not checked further: `1 + 2` prints `3.0` in the 0.1.0 REPL.

### 10. Environment variables and colour

- Docs at 0.1.0: Yes, the gap is there. None of them are in the docs or in `--help`.
- Behaviour at 0.1.0: Same.
  - `NO_COLOR`, `FORCE_COLOR` and `ROC_HIGH_CONTRAST` are read in `CliCtx.zig`.
  - `ROC_CACHE_DIR` is read in `cache_config.zig`, and `ROC_INSTALL_DIR` in `install.zig`.
  - Downloads use the proxy environment variables.
- Verdict: Real gap.
- Evidence:
  - `0.1.0:src/cli/CliCtx.zig:298-301`
  - `0.1.0:src/compile/cache_config.zig:468-470`
  - `0.1.0:src/cli/install.zig:170`
  - `0.1.0:src/unbundle/download.zig:208-213` (`initProxiesFromEnv`)
  - Code read only.

### 11. Nightly builds

- Docs at 0.1.0: Yes, the gap is there.
  - `docs/langref/modules.md:703-718` talks about nightly version strings.
  - The repo's mini-tutorial says to "install a nightly build". The live install pages don't mention nightlies and install 0.1.0.
  - No page says where to get a nightly, or what `-safe` builds are.
- Behaviour at 0.1.0: Not applicable, because this is about release distribution.
- Verdict: Real gap. It matters less for a 0.1.0 user, since the install pages now give a release.
- Evidence:
  - `0.1.0:docs/langref/modules.md:703-718`
  - `0.1.0:docs/mini-tutorial-new-compiler.md:18`
  - Read the live `/install/other`.

### 12. `roc fmt` options and rewrites

- Docs at 0.1.0: Yes, the gap is there.
  - The docs mention `roc fmt --check` only for the nightly-version case.
  - The live tutorial says "`roc fmt` has no configuration options at all", and `/friendly` says the same.
  - Some rewrites are documented: parentheses around `if` conditions (if-else), nightly versions (modules), and the trailing comma for records only (records).
- Behaviour at 0.1.0: Same.
  - `--check` exits 1 on an unformatted file.
  - `--stdin` exists.
  - The formatter sorts `module [zeta, alpha]` into `[alpha, zeta]`.
  - It drops a final `return`.
  - It splits a lambda with a trailing comma into one argument per line.
- Verdict: Real gap.
- Evidence:
  - Ran `gaps-cli/fmt/Foo.roc`.
  - `0.1.0:src/cli/cli_args.zig:941-948`
  - `0.1.0:docs/langref/modules.md:718`

### 13. Debugging with gdb or lldb

- Docs at 0.1.0: Yes, the gap is there. No doc mentions gdb, lldb or `--debug`.
- Behaviour at 0.1.0: Same.
  - `roc build --debug` exists.
  - The LLVM backend puts the gdb pretty-printer into `.debug_gdb_scripts`.
- Verdict: Real gap.
- Evidence:
  - `0.1.0:src/cli/cli_args.zig:841`
  - `0.1.0:src/backend/llvm/MonoLlvmCodeGen.zig:1224-1235`
  - `0.1.0:src/backend/llvm/debugger/roc_gdb.py:3`
  - Code read only.
  - PR 9616 is in 0.1.0.

### 14. Language server features

- Docs at 0.1.0: Yes, the gap is there. There is no LSP text in 0.1.0 docs.
- Behaviour at 0.1.0: Same.
  - The command is `roc experimental-lsp`.
  - It supports hover, definition, completion, inlay hints, code actions, rename and others.
  - The README says "Rename edits only the document it was asked about".
- Verdict: Real gap.
- Evidence:
  - `0.1.0:src/lsp/README.md:6-20` and `:129-131`
  - `0.1.0:src/lsp/capabilities.zig:100-110`
  - Code read only.
  - PRs 10945 and 10946 are in 0.1.0.

### 15. `roc test` options and results

- Docs at 0.1.0: Yes, the gap is there.
  - `docs/langref/statements.md:244` says `roc test` "reports how many passed and failed".
  - The docs don't say that inline `expect`s count as tests, and don't list the flags.
- Behaviour at 0.1.0: Same.
  - One top-level `expect` plus two inline `expect`s gives "All (3) tests passed".
  - `--verbose`, `--main` and `--no-cache` are in `roc test --help`.
- Verdict: Real gap.
- Evidence:
  - Ran `gaps-cli/t/Inl.roc`.
  - PR 11141 (commit bb7691cd95) is in 0.1.0.

### 16. `roc test` without `main!`

- Docs at 0.1.0: Yes, the gap is there.
- Behaviour at 0.1.0: Same for `roc test`, but the `roc check` part needs narrowing.
  - `roc test` on a headerless file with only functions and `expect`s passes.
  - `roc check` on that same file reports no errors and exits 0. That is true on 0.1.0 and on the installed nightly 7b8f42a3.
  - `roc check` reports an error only for an `app` header whose `main!` is missing. That is the `AppWithoutEntrypoint.roc` case.
- Verdict: Real gap.
- Correction (added when DOCS_GAPS.md was updated): the `roc check` result above came from a cached run. With `roc check --no-cache`, 0.1.0 reports the "missing `main!` function" error for that file, so the row's original wording is right.
- Second correction: the row was removed from DOCS_GAPS.md. The live tutorial says "A file run with `roc test` does not need a `main!` function", so the verdict above is wrong. Two parts are undocumented, and both are now part of row 15: the `app` header case, and that `roc check` reports an error on a file `roc test` accepts.
- Evidence:
  - Ran `gaps-cli/t/nomain.roc` with both compilers.
  - `0.1.0:test/cli/AppWithoutEntrypoint.roc:1-3`

### 17. Cache locations

- Docs at 0.1.0: Yes, the gap is there. The only mention is `packages.md:37`: "cached, so each one only needs to be downloaded once".
- Behaviour at 0.1.0: Same.
  - `ROC_CACHE_DIR` moves the build cache only.
  - Packages go to `XDG_CACHE_HOME/roc/packages` or `~/.cache/roc/packages`.
  - There is no clean command.
  - PR 13907 (package cache hardening) is not in 0.1.0. It didn't change these locations.
- Verdict: Real gap.
- Evidence:
  - `0.1.0:src/compile/cache_config.zig:468-500`
  - `0.1.0:src/compile/compile_build.zig:145-147`
  - Code read only.

### 18. `roc bump` usage

- Docs at 0.1.0: Yes, the gap is there. `packages.md:89-90` has one sentence and no example.
- Behaviour at 0.1.0: Same.
  - The usage line is `roc bump --old <OLD> ...`.
  - A changed field default is reported as MAJOR.
- Verdict: Real gap.
- Evidence:
  - `0.1.0:src/cli/cli_args.zig:1065-1093`
  - `0.1.0:src/cli/test/parallel_cli_runner.zig:5822`
  - Code read only.
  - PR 10320 is in 0.1.0.

### 19. Other flags and commands

- Docs at 0.1.0: Yes, the gap is there.
- Behaviour at 0.1.0: Same, with one exception.
  - `roc loc`, `roc licenses`, `--output`, `--wasm-memory`, `--wasm-stack-size` and `roc docs --search-config` exist, and all are in `--help`.
  - `--timings` exists on `build` and `test`, and in their `--help`. On a plain run it is accepted but missing from top-level `--help`.
  - `roc docs` uses `--time` where other commands use `--timings`.
  - `roc docs --port` is not in 0.1.0: it came with PR 13964. 0.1.0 has `--serve` only, and comments-and-docs documents it.
- Verdict: Real gap. `--port` is "Only on main".
- Evidence:
  - Ran `roc --help`, `roc build --help` and `roc docs --help`.
  - `0.1.0:src/cli/cli_args.zig:770-775`, `:837-850`, `:1010-1012`

## Why the live docs are behind

- Claim: `/docs/main/` serves the 0.1.0 text, the same as `/docs/stable/`.
  - Verdict: Confirmed.
  - Evidence: I fetched `/docs/main/langref/` and `/docs/stable/langref/`. They differ only in the title ("Roc Nightly Docs" against "Roc Docs") and a banner on main ("You're viewing the docs for Roc's main branch ... See the docs for the latest stable release, 0.1.0").
  - Evidence: text added to `docs/langref/modules.md` after 0.1.0 (the `isolated` targets text) is on neither live page.
- Claim: the pin in `website/build_website.roc:3` is 0.1.0.
  - Verdict: Not checked directly. That file is in another repo, and these rules allow only roc-lang.org fetches.
  - Indirect support: both live install scripts pin `VERSION="0.1.0"`.
- Claim: tag 0.1.0 is commit ee835686f9.
  - Verdict: Confirmed with `git rev-parse 0.1.0^{commit}`.
- Claim: main has moved 2,359 commits since then.
  - Verdict: Confirmed with `git rev-list --count 0.1.0..7b23e01d28`.
- Claim: the workflow schedule is turned off.
  - Verdict: Not checked, because it is in the website repo.
- Claim: fixing the pin would fix none of the main-table gaps.
  - Verdict: True for this section. Every row here is also missing from the main-branch docs.

## Top-10 items in this section

- Item 1 (exit code 2): Real gap at 0.1.0. Ran. Same as row 1.
  - Nuance: "neither the site nor `--help` says so" is right. The 0.1.0 repo mini-tutorial said it for shadowing only, and that file was not on the site.
- Item 5 (installer and PATH): Real gap at 0.1.0. The live installer is the 0.1.0 one. Same as row 6.
- Item 6 (hot reload by default): Real gap at 0.1.0. Same as row 2. The `/fast` page still calls hot loading a future feature.
- Item 7 (passing arguments): Real gap at 0.1.0. Ran. Both live examples show `roc -- input.txt` or `roc -- some_argument`, and that fails at 0.1.0.
- Item 9 (CPU and targets): Real gap at 0.1.0. Same as rows 5 and 8.
  - Nuance: no doc page lists the targets, but `roc --help` does.

## Verdict counts (19 rows)

- Real gap: 18. Row 16 was removed later; see its second correction.
- Two of those rows also have parts that are "Only on main":
  - Row 9: loading a file into the REPL, imports and effects (PR 14070).
  - Row 19: `roc docs --port` (PR 13964).
- One row has a part that doesn't apply at 0.1.0:
  - Row 8: cross-building headerless apps for OpenBSD (PR 13787).
- Not a gap at 0.1.0: 1 (row 16).

## Main-branch claims that look wrong

- Row 16, `roc test` without `main!`: withdrawn. The claim below came from a cached run; `roc check --no-cache` does report the error, so the row is right.
  - Original note: "though `roc check` reports an error on it" is too broad.
  - For a headerless file with only functions and `expect`s, `roc check` exits 0 with "No errors found". That is true on 0.1.0 and on nightly 7b8f42a3.
  - The error comes only for an `app` header that names `main!` but doesn't define it (`test/cli/AppWithoutEntrypoint.roc`).
- Row 8 and top-10 item 9: "No list of target names" and "no page lists the targets" are right for the docs pages, but `roc --help` does list every target name. The text should say "no docs page".
- Row 6, installer: "the next step on the page (`roc hello.roc`) fails if you press Enter" is right, but the script itself prints the `export PATH=...` line to run. Not wrong, but incomplete.
