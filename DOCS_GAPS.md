# Roc documentation gaps

Checked on 2026-12-22 against `roc-lang/roc` main at 7b23e01d28, which was the latest commit on GitHub.
Every row was then checked again against release 0.1.0, which the live site serves. The results are in `docs-gaps-0.1.0/`.
Report only: nothing in the Roc repo was changed, and no issues or PRs were opened.

**105 gaps need new or corrected text:** 41 Missing, 43 Partial, 18 Outdated, 3 Example only. By priority: 21 High, 57 Medium, 27 Low.
100 of them are also gaps for a 0.1.0 reader, 3 partly, and 2 apply to main only.
Another 14 topics are already written but not on the live site. They have their own section.

## Why the live docs are behind

`/docs/main/` is labelled as the docs for the main branch, but it serves the text of release 0.1.0, the same as `/docs/stable/`.

- The website repo, `roc-lang/www.roc-lang.org`, builds those docs with the compiler pinned in `website/build_website.roc:3`, and the pin is `0.1.0` (tag commit ee835686f9).
- Main has moved 2,359 commits since then.
- Merging docs into the Roc repo doesn't update the site. Someone has to change the pin, and the workflow that could do it has its schedule turned off.
- Fixing the pin would publish the 14 topics under "Written but not deployed". It would fix none of the gaps in the main table.

## Checked against 0.1.0

- 100 rows are also a gap at 0.1.0.
- 3 rows are a gap at 0.1.0 with a part that applies to main only:
  - Target list: OpenBSD cross-builds (PR 13787).
  - REPL commands: loading a file, imports and effects (PR 14070).
  - Other flags: `roc docs --port` (PR 13964).
- 2 rows apply to main only. The 0.1.0 page is right for 0.1.0:
  - Generic constants (PR 13549).
  - Output of a failed `expect` (PR 13979), and with it the issue 14149 paragraph.
- How it was checked:
  - Most rows: the 0.1.0 compiler was run on small programs.
  - The rest: the 0.1.0 source and docs were read.
- Written but not deployed: all 14 rows are absent at 0.1.0 and present on main.
- The results per row are in `docs-gaps-0.1.0/`.
- The tutorial's code blocks were also run on 0.1.0. All but 2 of the 107 work, given the context the tutorial assumes. See `docs-gaps-0.1.0/tutorial.md`.
- Removed after that run: the row "`roc test` without `main!`". The tutorial does document it. One part is still a gap, and is now in the `roc test` row: `roc check` reports an error on the same file.
- Reviewed a second time on 2026-12-22 against the live reference, tutorial, examples and API pages (most read in full, the rest searched by keyword). Rows whose text said more than the pages or the compiler bear out were corrected.
- Upstream issue draft 65 covers the 103 rows that apply to 0.1.0. It has 104 gaps, because it splits the `roc test` row in two.

## The 10 most important gaps

Ranked by how likely a user is to hit them and how hard they are to work out alone.

1. **Warnings make commands exit with code 2.** This applies to `roc check`, `build`, `test` and running an app, even when the app itself finished normally. One unused variable can fail CI, and neither the site nor `--help` says so.
2. **Strings and floats can't be sorted with `.sort()`, and strings can't be compared with `<`.** All are compile errors. The method that sorting needs, `order_relative_to`, is missing from the table that claims to list every such method.
3. **`Json.to_str` rejects floats.** The parsers page says all numbers can be encoded. You need `Json.to_str_try`, which the language reference never mentions.
4. **Calling a function stored in a record field needs `(r.f)(x)`.** `r.f(x)` is always a method call, and the error doesn't suggest the fix.
5. **The install steps can fail at hello world.** The installer's PATH question defaults to No, and the page's next command assumes `roc` is on the PATH.
6. **`roc app.roc` hot reloads by default.** Nothing on the site says so, and `/fast` calls it a future feature. The `--watch` flags aren't mentioned either.
7. **Two examples pass arguments to apps in a way that doesn't work.** `roc -- input.txt` treats `input.txt` as the source file, and `roc main.roc -- x` passes `--` to the app. The tutorial has it right.
8. **A pure function annotated `->` is rejected where `=>` is expected.** A lambda around it is accepted. The functions page doesn't mention this.
9. **Default builds need a recent CPU, and no docs page lists the targets.** `roc --help` does list them. A program built on a new machine may not run on an older server. The `v1` targets exist for that.
10. **Platform authors lack the basic contract.** The six functions a host must define have no documented signatures, nothing says who releases reference-counted arguments, and the reference's own `provides` example doesn't compile.

One further gap ranks with these but is already reported: the docs call showing values in failed `expect`s "a planned feature", though it now works on main (issue 14149). It applies to main only.

## Full table

How to read it:

- **Docs pages checked:** every item was searched for in the language reference (repo and live), the tutorial, FAQ and examples. The column names the pages where it would belong or was partly covered. A bare name such as `records` means that language reference page.
- **Ran:** I ran it myself. **Ran by agent:** one of the review agents ran it. Both used the installed nightly 7b8f42a3, which is 104 commits older than the commit above. Rows without either rest on the cited code, tests or docs, although agents ran some of those too.
- Line numbers are for commit 7b23e01d28.
- PR and issue numbers are in `roc-lang/roc`. Open one at `https://github.com/roc-lang/roc/pull/NUMBER`, which also works for issues.

### Command line and tooling

| Item | Status | 0.1.0 | What's missing | Evidence | Docs pages checked | Where it should go | Priority |
|---|---|---|---|---|---|---|---|
| Exit code 2 on warnings | Missing | Gap | `check`, `build`, `test` and running an app all exit 2 when they succeed with warnings. This breaks `&&` chains and CI and looks like the app's own exit code. Errors exit 1. | `src/cli/main.zig:17367`; `src/cli/test/parallel_cli_runner.zig:6697`; PR 8883. Ran. | tutorial, statements, errors, install | New command-line page; tutorial "Other useful commands" | High |
| Hot reload and `--watch` | Missing | Gap | `roc app.roc` watches and reloads by default at `--opt=dev`. Not for URL, installed or headerless apps. `check`, `test` and `build` take `--watch`. The `/fast` page still calls hot loading a future feature. | `src/cli/cli_args.zig:1576`; `src/cli/cli_args.zig:983`; `src/cli/cli_args.zig:1051`; `src/cli/cli_args.zig:1134`; PR 9739, PR 10144, PR 12675. Code only, not run. | tutorial, platforms, /fast | New command-line page; platforms; fix /fast | High |
| Passing arguments to an app | Outdated | Gap | Everything after the source file goes to the app, including `--`. The CommandLineArgs and CommandLineArgsFile examples say `roc -- input.txt`, which treats `input.txt` as the source file. The tutorial's own example (`roc main.roc hello world`) is right. | `src/cli/cli_args.zig:1500`; PR 12660. Ran. | tutorial, both examples | The two examples | High |
| Optimisation levels | Partial | Gap | The four `--opt` values are never listed, nor that run, test and REPL default to `dev`. The pages name only `--opt=speed`; statements says `roc build` optimizes by default, but not at which level. | `src/cli/cli_args.zig:125`; `src/cli/cli_args.zig:129`; PR 9254, PR 9698 | tutorial, types, statements, /friendly | New command-line page | High |
| CPU needed by default builds | Missing | Gap | Default x86-64 builds need AVX2-era CPUs plus AES and PCLMULQDQ; arm64 needs AES, DotProd and SHA-256. `v1` targets run on older CPUs. Tracked in issue 10538. | `src/target/mod.zig:285`; PR 10302, PR 10565 | modules, install, FAQ | New command-line page; modules "targets" | High |
| Installer and PATH | Partial | Gap | The installer unpacks Roc into the current folder, and the PATH question defaults to No, so the next step on the page (`roc hello.roc`) fails if you press Enter. The script does print the `export PATH=...` line after you answer No, but the page doesn't mention it. Windows ARM64 is unavailable. No upgrade or uninstall steps. | live install_roc.sh:135 (website repo, not this one) | install pages | Install pages | High |
| Installing and running apps by URL | Missing | Gap | `roc install NAME URL`, `roc run NAME` and `roc run URL`. Installs belong to one compiler version, and there is no uninstall command. The repo's platforms page covers glue specs only. | `src/cli/cli_args.zig:925`; `src/cli/install.zig:165`; PR 10289. Ran by agent. | packages, platforms, tutorial | New command-line page; packages | Medium |
| Target list and cross-compiling | Partial | Gap, partly main only | No docs page lists the target names (including MinGW and the BSDs); `roc --help` does. No musl/glibc explanation, and app authors aren't told they can build for another OS. glibc targets can only be built on Linux. Main only: cross-building for OpenBSD fails at 0.1.0 (PR 13787 came later). | `src/cli/cli_args.zig:3295`; `src/target/mod.zig:420`; `src/cli/main.zig:11659`; PR 13787, PR 10637 | modules, install, FAQ | New command-line page; modules "targets" | Medium |
| REPL commands | Partial | Gap, partly main only | `:t`, `:defs`, `:help`, `:q`, imports, effects, loading `main.roc` or a named file, piped input. Only plain `roc repl` is covered. Main only: loading a file, imports and effects (PR 14070); the rest works at 0.1.0. | `src/cli/ReplSession.zig:895`; `src/cli/main.zig:20174`; PR 9755, PR 14070, PR 11701. Ran by agent. | tutorial, strings | Tutorial "REPL" | Medium |
| Environment variables and colour | Missing | Gap | `ROC_CACHE_DIR`, `ROC_INSTALL_DIR`, `NO_COLOR`, `FORCE_COLOR`, `ROC_HIGH_CONTRAST`, and proxy variables for downloads. None are in `--help` either. | `src/cli/CliCtx.zig:299`; `src/unbundle/download.zig:484`; `src/cli/install.zig:170`; PR 10267, PR 9985 | all pages | New command-line page | Medium |
| Nightly builds | Partial | Gap | The site mentions nightlies but never says where to get one or what the `-safe` builds are. | Release notes at github.com/roc-lang/nightlies; the only mention in this repo is `docs/langref/modules.md` | install, docs home, modules | Install pages | Medium |
| `roc fmt` options and rewrites | Partial | Gap | The tutorial and /friendly say there are no configuration options, but there are `--check` (mentioned only in modules, for nightly versions) and `--stdin`. Also missing: the trailing-comma rule beyond records, and that it sorts `exposing` lists, drops a redundant `return` and rewrites old syntax. if-else covers the parentheses it adds. | `src/cli/cli_args.zig:1078`; `src/fmt/fmt.zig:8035`; `src/fmt/fmt.zig:9166`; `test/snapshots/formatting/trailing_comma_layout.md` | tutorial, records, if-else, modules, editors, /friendly | Short formatting page | Medium |
| Debugging with gdb or lldb | Missing | Gap | `roc build --debug` adds debug info, and ELF builds embed a gdb pretty-printer. | `src/cli/cli_args.zig:977`; `src/cli/main.zig:10256`; PR 9616 | tutorial "Crashing and debugging" | Same tutorial section | Medium |
| Language server features | Partial | Gap | Editor setup is covered; what works isn't (hover, rename, inlay hints, code actions), nor that rename covers only the current file. | `src/lsp/README.md:6`; `src/lsp/capabilities.zig:100`; PR 10945, PR 10946 | editors | /editors | Medium |
| `roc test` options and results | Partial | Gap | Inline `expect`s that run are counted as tests, so one top-level `expect` can report "Ran 3 tests". Also `--verbose`, `--main`, `--no-cache`, and that an app missing the `main!` its platform requires can still be tested. The tutorial covers files with no platform, but not that `roc check` reports an error on them. | `src/cli/main.zig:19604`; `src/cli/test/parallel_cli_runner.zig:4723`; `src/cli/cli_args.zig:1043`; `test/cli/AppWithoutEntrypoint.roc`; PR 11141, PR 10855. Ran. | statements, tutorial | statements "Inline `expect`" | Medium |
| Cache locations | Missing | Gap | Where compiled output and packages are cached, that `ROC_CACHE_DIR` doesn't move packages, and that there is no clean command. | `src/compile/cache_config.zig:482`; `src/compile/compile_build.zig:147`; PR 13907 | packages, install | New command-line page; packages | Low |
| `roc bump` usage | Partial | Gap | No example, and nothing says `--old` is required. Changing a field default counts as a major change. | `src/cli/cli_args.zig:1198`; `src/cli/test/parallel_cli_runner.zig:6729`; PR 10320 | packages | packages "Package Versions" | Low |
| Other flags and commands | Missing | Gap, partly main only | `roc loc`, `roc licenses`, `--timings`, `--output`, `--wasm-memory`, `--wasm-stack-size`, `roc docs --port` and `--search-config`. Most are in `--help`. Main only: `--port` (PR 13964). `roc docs --serve` is documented, in comments-and-docs. | `src/cli/cli_args.zig:1164`; `src/cli/cli_args.zig:985`; `src/cli/cli_args.zig:1152`; PR 12792, PR 13964 | all pages | New command-line page | Low |
| Run-level `--watch` and `--timings` | Missing | Gap | Both are accepted when running an app but have no help text, so `roc --help` doesn't list them. `roc --watch` on a headerless app runs once with no message. `roc docs` uses `--time` where other commands use `--timings`. | `src/cli/cli_args.zig:908`; `src/cli/cli_args.zig:909`; `src/cli/cli_args.zig:1156`. Ran on 0.1.0. | all pages | New command-line page | Low |

### Language: syntax

| Item | Status | 0.1.0 | What's missing | Evidence | Docs pages checked | Where it should go | Priority |
|---|---|---|---|---|---|---|---|
| Function in a record field | Missing | Gap | `r.f(x)` is always a method call and fails with "missing method". You need `(r.f)(x)`, and the error doesn't say so. | `test/snapshots/records/record_function_field_method_syntax.md`; `src/check/report.zig:2768`; PR 10229. Ran. | records, static-dispatch, tutorial | records "Accessing Fields" | High |
| `...` placeholder | Example only | Gap | A real expression that crashes with "not implemented". The tutorial uses it, mostly without explaining it; a few uses have a comment such as "the rest is the same as before". Two of its uses are directly inside a type's `.{ }` block, where `...` is a syntax error. | `src/parse/Parser.zig:4048`; `test/snapshots/crash_and_ellipsis_test.md`; PR 12244. Ran. | expressions, statements, tutorial, AllSyntax | expressions; statements "crash" | High |
| Target of `\|>` | Outdated | Gap | operators.md says it must be a function's name, "not some other expression", yet its own example pipes into a call, `List.map(normalize)`. A lambda works only in parentheses, `3 \|> (\|n\| n + 1)`, as the tutorial shows; without them it is a parse error ("expected a name or parenthesized expression"). Same on 0.1.0 and main. | `docs/langref/operators.md:188`; `src/parse/AST.zig:640`; `test/snapshots/pipe_postfix_precedence.md`; PR 11147. Ran. | operators, tutorial | operators, Pipe section | High |
| Record builders | Example only | Gap | The tutorial sends readers to the records page for `{ a: x, b: y }.Type`, which never mentions it, or that the type needs `map2`. The RecordBuilder example explains both, but neither page links to it. | `src/parse/Parser.zig:7659`; `test/snapshots/expr/record_builder_suffix.md`; PR 11516 | records, static-dispatch, RecordBuilder example | records; method table | High |
| Reserved words | Missing | Gap | No list. Some have no visible use (`has`, `implements`), and `module` or `targets` can't even be record field names. issue 13892 may shrink the list. | `src/parse/tokenize.zig:580`; `src/parse/AST.zig:454`. Ran. | naming, records, tutorial | naming | Medium |
| Unsetting an optional field | Missing | Gap | `{ ..r, opt: _ }` leaves the field out. It is an error on required and defaulted fields. design.md still heads this "In Progress". | `test/snapshots/record_unset_field.md`; `src/check/report.zig:4493`; PR 10834. Ran. | records, pattern-matching, AllSyntax | records "Optional Fields" | Medium |
| Doc comment rules | Outdated | Gap | The page says top-level only, a space after `##`, and no blank line before the definition. Nested items, `##` without a space and blank lines all work; `###` never does. | `docs/langref/comments-and-docs.md:36`; `src/base/doc_comment.zig:50` | comments-and-docs, tutorial | comments-and-docs | Medium |
| Code in doc comments | Partial | Gap | The tutorial says to indent code five spaces after `##`. comments-and-docs uses fenced code blocks instead. | `docs/langref/comments-and-docs.md:65`; live tutorial. Ran on 0.1.0: `roc docs` shows the indented code as a plain paragraph. | tutorial, comments-and-docs | Tutorial | Low |
| Module doc comments | Missing | Gap | `##` lines at the top of a file document the module. | `src/docs/extract.zig:64`. Ran by agent. | comments-and-docs, modules | comments-and-docs | Medium |
| `var $x` without a value | Outdated | Gap | naming.md says `var` goes before the first assignment. A bare `var $x` is allowed if every path assigns it before it is read. | `docs/langref/naming.md:125`; `src/canonicalize/ModuleEnv.zig:2411`; PR 9674. Ran. | naming, statements | naming; statements "Reassignment" | Medium |
| Destructuring an optional field | Missing | Gap | `{ x }` binds an optional field as `Try(U8, [MissingField])`. | `test/snapshots/record_optional_destructure.md` | records, pattern-matching | records "Optional Fields" | Medium |
| Type suffix on strings | Example only | Gap | `"Roc".Tag`, as with numbers; qualified types work too. The CustomLiterals example shows it; the reference doesn't. | `src/parse/Parser.zig:5164`; `test/snapshots/typed_string_suffix.md`; PR 11517 | strings, static-dispatch, CustomLiterals example | strings | Medium |
| Spaces around `-` | Missing | Gap | `x -1` isn't a subtraction, because `-1` is read as a negative number. In a block it is two expressions in a row, which gives a type mismatch; in parentheses it is a syntax error. | `src/parse/tokenize.zig:1602`; `test/snapshots/minus_no_space_in_call.md` | operators, numbers, if-else | operators | Medium |
| List of expression types | Outdated | Gap | "There are no other types of expressions" follows a list without `if`, `match`, `crash`, field access and others. | `docs/langref/expressions.md:34`; `test/snapshots/expr/crash_in_match_branch.md`; PR 10644 | expressions, statements | expressions | Medium |
| Leading zeros | Outdated | Gap | The page reads as if `007` were allowed; it is an error. | `docs/langref/numbers.md:8`; `src/parse/tokenize.zig:916` | numbers | numbers | Medium |
| Renaming in `exposing` | Missing | Gap | `import Color exposing [to_str as color_name]`. | `src/parse/Parser.zig:1069`; `src/canonicalize/Can.zig:8864`. Ran by agent. | modules, naming, statements | modules "Exposing" | Medium |
| Function types with no arguments or nested arrows | Partial | Gap | `() -> T` is unexplained, and `a -> (b -> c)` needs its parentheses. | `src/parse/AST.zig:607`; `docs/langref/functions.md:139` | functions, static-dispatch | functions | Low |
| Comparison precedence | Outdated | Gap | The table puts all six operators on one row and says they can't be chained; the parser gives each its own level, so `1 < 2 == True` groups as `1 < (2 == True)`. Possibly the code is what should change. | `docs/langref/operators.md:47`; `src/parse/Parser.zig:7704` | operators | operators | Low |
| Same name twice in one pattern | Missing | Gap | `(a, a)` is an error. | `src/canonicalize/ModuleEnv.zig:2881`; PR 11885 | pattern-matching, naming | pattern-matching | Low |
| Redundant `return` and trailing `?` warnings | Missing | Gap | Both warn, which also means exit code 2. A trailing `?` usually comes with a type mismatch too, and then the exit code is 1. | `src/canonicalize/ModuleEnv.zig:4157`; `src/canonicalize/ModuleEnv.zig:4063`; PR 12117, PR 11056 | operators, statements | operators; statements | Low |
| Byte order mark | Missing | Gap | A source file can't start with a UTF-8 BOM. | `src/parse/AST.zig:259`; `test/snapshots/utf8_bom.md` | modules, tutorial | Tutorial setup | Low |

### Language: types and behaviour

| Item | Status | 0.1.0 | What's missing | Evidence | Docs pages checked | Where it should go | Priority |
|---|---|---|---|---|---|---|---|
| Generic constants | Outdated | Main only | "Only functions are generalized", with `empty : List(a)` shown as an error. The current compiler accepts it. The live text was right for 0.1.0. | `docs/langref/types.md:44`; `src/check/test/value_binding_generalization_test.zig:27`; `test/echo/polymorphic_constant_empty.roc`; PR 13549, after 0.1.0. PR 12108, in 0.1.0, made the compiler reject it. Ran. | types, naming | types "Generalization" | High |
| Pure function where `=>` is expected | Missing | Gap | A function annotated `->` is rejected; an unannotated one or a lambda is accepted. | `src/check/unify.zig:2194`; PR 11255. Ran. | functions | functions, "`->` and `=>`" | High |
| Evaluation order | Missing | Gap | Nothing says operands, arguments, fields and items run in the order written. | `test/echo/record_fields_evaluate_in_source_order.roc`; `test/echo/crash_after_call_operand.roc`; `test/echo/crash_after_list_item.roc`. Ran for fields. | expressions, records, operators | expressions "Evaluation" | High |
| Output of a failed `expect` | Outdated | Main only | The page calls showing actual values "a planned feature"; it now prints a diagram. Already reported in issue 14149. | `docs/langref/statements.md:256`; `src/cli/expect_diagram.zig:1`; PR 13979. Ran. | statements, tutorial, /friendly | statements; tutorial; /friendly | High |
| Which crashes become compile errors | Partial | Gap | A crash in an unused constant is reported, including in imported modules. One in a branch chosen at runtime isn't. | `src/eval/test/eval_comptime_finalization_tests.zig:847`; `test/echo/guarded_root_runtime_failures.roc` | compile-time, errors | compile-time | High |
| Reusing a name on its right-hand side | Partial | Gap | `y = y + 1` is an error, not just the shadowing warning described. The error message explains it well. | `src/canonicalize/ModuleEnv.zig:2424`; `test/snapshots/issue/self_referential_variable_8942.md`. Ran. | naming, statements | naming "Shadowing" | Medium |
| Widening a tag union | Partial | Gap | A call's result can be passed where a larger union is expected; an annotated local, a passed-on argument or a `List` can't. Returning any of them from a function annotated with the larger union works. The errors page explains it for `Try` only; tag-unions says in passing that a call's result can be used as a wider union. | `src/check/test/type_checking_integration.zig:9849`; PR 12161, PR 11994, PR 11519 | tag-unions, errors | tag-unions "Structural Tag Unions" | Medium |
| Return types are already open | Partial | Gap | tag-unions doesn't say it, nor that adding `..` there gives a "Redundant Open Tag Union" warning, which only static-dispatch mentions. A callback's result is not open; errors says so for `Try` only. | `src/check/report.zig:2628`; PR 11743, PR 12154 | tag-unions, static-dispatch, errors | With the row above | Medium |
| Warning on constant conditions | Missing | Gap | `if debug` with a constant `debug` warns, so the common debug-flag pattern exits 2. | `src/check/report.zig:7245`; `src/check/test/type_checking_integration.zig:5767`; PR 9816 | if-else, compile-time | if-else; compile-time | Medium |
| Warning on endless loops | Partial | Gap | `while True` with no exit warns, though the loops page presents endless loops as normal. | `src/canonicalize/ModuleEnv.zig:4042`; `docs/langref/loops.md:167`; PR 9672. Ran. | loops | loops "Infinite Loops" | Medium |
| Inline `expect` at compile time | Partial | Gap | A failure during compile-time evaluation is reported as a compile error, so `roc check` fails and a run exits with 1. The program still runs. | `src/eval/test/eval_comptime_finalization_tests.zig:846` | statements | statements "Inline `expect`" | Medium |
| Inspecting opaque values | Outdated | Gap | The page says `Str.inspect` shows the structure; an opaque value prints `<opaque>`. The AllSyntax example's output shows this, without explaining it. | `docs/langref/static-dispatch.md:171`; `src/eval/test/eval_tests.zig:3325` | static-dispatch, types | static-dispatch "`to_inspect`" | Medium |
| Types declared in functions | Missing | Gap | Allowed, with limits on captured values, field defaults and escaping types. | `test/snapshots/type_local_declarations.md`; `src/check/test/local_type_escape_test.zig:35`; PR 12057 | types, records | types | Medium |
| Local mutual recursion | Partial | Gap | Mutually recursive functions only work at the top level. statements "Assignment Order" gives the general rule for local names, but doesn't mention functions. | `test/snapshots/local_let_mutual_recursion.md`; PR 9512 | functions, statements | functions "Mutually Recursive Functions" | Medium |
| NaN and `==` | Partial | Gap | NaN isn't equal to itself, so a NaN `Dict` key can't be found. Only the FAQ says so, in its answer about comparing functions. | `test/builtin-oracles/targets/listho/listHoEq.roc:169` | numbers, dictionaries-and-sets, FAQ | numbers "Fractions" | Medium |
| Literals that don't fit | Partial | Gap | `300.U8`, `-1.U8` or too many `Dec` places is an "Invalid Number" error, not wrapping or rounding. | `src/check/test/literal_typing_rule_test.zig:91`; PR 12313 | numbers | numbers | Medium |
| Deriving `map` | Outdated | Gap | The rule is about payloads (exactly one that takes up space), not type parameters, so `[Good(a), Bad(Str)]` is rejected. | `docs/langref/static-dispatch.md:135`; `src/check/report.zig:3786`; PR 10201 | static-dispatch | static-dispatch | Medium |
| Derived methods as values | Missing | Gap | `P.is_eq` can't be passed to a function; `\|a, b\| P.is_eq(a, b)` can. | `src/check/report.zig:6491`; `test/snapshots/derived_method_value_use_issue_11769.md`; PR 11803 | static-dispatch | "Compiler-Derived Methods" | Medium |
| Updating a nominal record | Missing | Gap | `P.{ ..p, x: 5 }` is an error when `p` is already a `P`; write `{ ..p, x: 5 }`. | `src/check/report.zig:1236`; `test/snapshots/issue/issue_10195_nominal_record_update_rewrapped.md`; PR 10373 | records | records, record update | Medium |
| Names of builtin types | Missing | Gap | A module can't be named after a builtin type; declaring such a type warns and hides the builtin. | `src/canonicalize/ModuleEnv.zig:3784`; `src/canonicalize/Can.zig:8533`; PR 12980, PR 13184 | naming, modules, types | naming; modules | Medium |
| Exposed type using a private type | Missing | Gap | Gives a warning. The fixes are to expose it, make the type opaque with `::`, or nest it. | `src/canonicalize/ModuleEnv.zig:3220`; PR 9490 | modules, types | modules "Type Modules" | Medium |
| `expect` inside a `.{ }` block | Missing | Gap | `roc test` runs it, and `dbg`, `crash`, `return` and loops can't go directly in the block. | `src/canonicalize/Can.zig:5019`; `test/snapshots/expect_in_associated_block.md`; PR 10811, PR 10754 | types, statements | types; statements | Medium |
| `//` and `%` with negatives | Partial | Gap | `//` truncates toward zero and `%` takes the dividend's sign. Only the API pages say so. | `src/build/roc/Builtin.roc:8772` | numbers, operators | numbers | Low |
| `foo : _` for other names | Outdated | Gap | Described as a compile error; it is a warning. | `src/check/report.zig:6510`; `docs/langref/static-dispatch.md:115`; PR 10676 | static-dispatch | static-dispatch | Low |
| Annotation with no value | Missing | Gap | Declaring one warns; using it is an error. | `src/check/report.zig:5960`; `src/check/report.zig:6447`; PR 10318 | statements, modules | statements | Low |
| `where` clause details | Missing | Gap | Effectful methods (`=>`), `_` as a whole method type, duplicate entries, and receivers that must appear in the type. | `src/check/test/where_clause_test.zig:46`; `test/snapshots/where_clause_underscore_method_type_issue_11156.md`; `src/check/report.zig:2649`; PR 11190, PR 10551, PR 10984 | static-dispatch, types | "Where Clauses" | Low |
| Unused type parameters | Missing | Gap | `Id(a)` with `a` unused is allowed and keeps types apart. | `test/snapshots/pass/bare_underscore_in_nominal_headers.md`; `src/canonicalize/ModuleEnv.zig:2637`; PR 11106 | types, naming | types | Low |
| Nominal types through an alias | Partial | Gap | `Pt : Point` allows `Pt.{ x: 1 }`, `Pt.Tag` and `Pt.method(...)`. The page says an alias and its type are interchangeable, but shows none of these. | `src/check/test/issue_12958_test.zig:1`; PR 12980 | types | types "Type Aliases" | Low |
| Where `??` defaults are allowed | Partial | Gap | Only on a nominal type's own fields. The page says a defaulted field is in a nominal record, but not that a default anywhere else is an error. | `src/canonicalize/ModuleEnv.zig:3649`; `test/snapshots/record_default_structural_rejected.md`; PR 10834 | records | records "Defaulted Fields" | Low |
| Crash inside an `expect` | Missing | Gap | A crash or stack overflow fails only that test. Said for `expect!` only. | `src/cli/test/fx_platform_test.zig:2302`; PR 11016 | statements | statements | Low |
| `dbg` in optimised builds | Partial | Gap | The output stays in the program; the page only mentions the warning. | `src/compile/compile_build.zig:3893`; PR 9842 | statements | statements "dbg" | Low |

### Builtins and JSON

| Item | Status | 0.1.0 | What's missing | Evidence | Docs pages checked | Where it should go | Priority |
|---|---|---|---|---|---|---|---|
| Sorting and comparing strings, floats, tuples, records | Missing | Gap | Sorting a list of strings, floats, tuples or records with `.sort()` is a compile error, and so is `"a" < "b"`. Integers and `Dec` sort. `order_relative_to`, which `sort` needs, is missing from a table that claims to list every such method. `sort_with` works. | `src/build/roc/Builtin.roc:4069`; `src/build/roc/Builtin.roc:4411`; `docs/langref/static-dispatch.md:64`; PR 10975, PR 9832. Ran. | lists, strings, numbers, static-dispatch, List and Sort API | lists "Sorting"; method table; `List.sort` doc comment | High |
| `Json.to_str` with floats | Outdated | Gap | The page says all numbers encode automatically. A value containing `F32` or `F64` is a type mismatch; you need `Json.to_str_try`, which the reference never mentions. | `docs/langref/parsers.md:53` (`:43-45` at 0.1.0); `src/build/roc/Builtin.roc:215`; `src/build/roc/Builtin.roc:266`; `test/cli/JsonEncodeNumberEdgeCases.roc`; PR 10519. Ran. | parsers, Encoding API | parsers | High |
| Undocumented JSON functions | Partial | Gap | `Json.to_str`, `Json.parse`, `parse_trailing_commas`, `parser_camel` and `HttpHeader.parse` have no doc comment; 115 of 129 entries on that page don't. | `src/build/roc/Builtin.roc:253`; `src/build/roc/Builtin.roc:275`; `src/build/roc/Builtin.roc:292`; `src/build/roc/Builtin.roc:309`; `src/build/roc/Builtin.roc:2242`; PR 9869 | Encoding API, parsers | Doc comments | Medium |
| `Iter.custom` count | Partial | Gap | Collecting more than `Ok(n)` items crashes. The iterators page says the count must be exact, but not what happens if it isn't, and `Iter.custom` has no doc comment. | `src/build/roc/Builtin.roc:3313` | iterators, Iter API | `Iter.custom` doc comment; iterators | Medium |
| Crash message from `Iter.custom` | Missing | Gap | Too small a count crashes with "Integer subtraction overflowed", which doesn't point at the count. | `src/build/roc/Builtin.roc:3313`. Ran on 0.1.0. | iterators, Iter API | `Iter.custom` doc comment | Low |
| JSON form of tags with payloads | Partial | Gap | One payload gives `{"One":3}`, several `{"Pair":[1,2]}`. | `test/cli/JsonTagUnionProtocol.roc:66`; PR 10198 | parsers, tag-unions | parsers | Medium |
| "Record Fields Not Known" | Missing | Gap | Using `r.name` and then `Json.to_str(r)` in an unannotated function is an error until you destructure or annotate. | `src/check/report.zig:4411`; `src/check/test/derived_codec_local_record_row_test.zig:141`; PR 12058 | parsers | parsers | Medium |
| Writing your own format | Partial | Gap | The full set of methods a format needs is only in `#` comments. | `src/build/roc/Builtin.roc:2`; `docs/langref/parsers.md:170`; PR 12933, PR 13784, PR 10198 | parsers, Encoding API | parsers "Other Formats" | Medium |
| Which operations crash | Partial | Gap | On the Num page, the doc comments for integer `plus`, `minus`, `times`, `rem_by`, `mod_by` and `div_trunc_by` don't say they can crash; those for `negate`, `abs`, `pow`, `div_by` and `div_ceil_by` do. The repo's errors page wrongly says each integer operation has a `Try` version; `negate`, `abs`, `rem_by`, `mod_by` and `div_trunc_by` don't. At 0.1.0 it also says running out of memory has one. | `docs/langref/errors.md:186`; `errors.md:182-187` at 0.1.0 | errors, numbers, Num API | errors; doc comments | Medium |
| Sort stability | Partial | Gap | Four of the six sort functions don't say equal items keep their order. | `src/build/roc/Builtin.roc:4411`; `src/build/roc/Builtin.roc:25641`; PR 12314 | List API | Doc comments | Medium |
| Number parsing | Partial | Gap | `from_str` accepts `1_0`, and for integers and floats `0x1F`; floats accept `nan`. `Dec.from_str` rejects hex (issue 13614) and more than 18 decimal places. | `src/build/roc/Builtin.roc:17554`; PR 10612. Ran by agent. | Num API | Doc comments | Medium |
| `Str.reserve` walk-through | Outdated | Gap | The buffer sizes given don't match how `concat` grows. From the code, not measured. | `src/build/roc/Builtin.roc:2748`; `src/builtins/str.zig:458` | Str API | Doc comment | Medium |
| Types with no introduction | Missing | Gap | Str, List, Dict, Set, Iter, Try, Bool, Box, Num and the number types have no description on their API pages. | `src/build/roc/Builtin.roc:4071` | API pages | Doc comments | Medium |
| 283 entries with no doc comment | Partial | Gap | Num 135, Encoding 115, Str 9, Iter 7 (including `map`, `keep_if`, `fold`), Dict 5, others 12. Full list in the appendix. | `src/build/roc/Builtin.roc:3494`; `src/build/roc/Builtin.roc:3520`; `src/build/roc/Builtin.roc:3606`; `src/build/roc/Builtin.roc:2355`; `src/build/roc/Builtin.roc:4804` | API pages | Doc comments | Medium |
| Edge cases | Partial | Gap | Empty separators in `split_first` and `split_last`, what `Str.trim` treats as whitespace, rounding ties for floats. `Range.step_by`'s doc comment doesn't cover a step of 0, but the numbers page does ("or when its step is not positive"). | `src/build/roc/Builtin.roc:2558`; `src/build/roc/Builtin.roc:7537`; `src/builtins/str.zig:2085` | Str, List, Num API | Doc comments | Low |
| SIMD types | Missing | Gap | `U8x16` and the others are only on the Num API page. | `src/build/roc/Builtin.roc:20059`; PR 10314 | numbers | numbers, one line and a link | Low |
| Codecs for wrapped values, or built on derived ones | Partial | Gap | `Username := Str.{ encoder_for : _ }` encodes as a string, and a custom `parser_for` can call a derived one. | `test/cli/JsonNominalScalarRoundTrip.roc`; `test/cli/JsonCustomParserOverDerived.roc`; PR 10495, PR 11803 | parsers, static-dispatch | parsers; static-dispatch | Low |
| Broken links and names | Outdated | Gap | Links to names ending in `!` don't render on the Stream page, and the TryOperatorDesugaring example uses `Num.add`, which doesn't exist. | `src/build/roc/Builtin.roc:3809-3818` (Stream links); `src/build/roc/Builtin.roc:4077` is the number links in `List.len` | Stream and List API, examples | Docs generator; example | Low |

### Modules, packages and platforms

| Item | Status | 0.1.0 | What's missing | Evidence | Docs pages checked | Where it should go | Priority |
|---|---|---|---|---|---|---|---|
| What a host must provide | Partial | Gap | No signatures or rules for `roc_alloc`, `roc_dealloc`, `roc_realloc`, `roc_dbg`, `roc_expect_failed`, `roc_crashed`. The page mentions only `malloc` and `free`. | `src/builtins/host_abi.zig:68`; PR 11192, PR 11885 | platforms, modules | platforms "What a host must provide" | High |
| Who releases arguments passed to the host | Partial | Gap | The host owns every reference-counted argument and must release, store or return it. | `src/glue/src/CGlue.roc:1758`; `design.md:35464` | platforms, boxes | platforms, with the row above | High |
| `provides` example is invalid | Outdated | Gap | `roc__` is a reserved prefix, and the example names `main`, which the app supplies. Both are errors. | `docs/langref/modules.md:476`; `docs/langref/modules.md:532`; `src/check/Check.zig:23247`; `src/canonicalize/ModuleEnv.zig:2567`; PR 10352 | modules | modules "provides" | High |
| `roc bundle` omits host files | Missing | Gap | It checks that `targets` files exist but doesn't add them or warn. Possibly a bug, so ask the maintainers first. | `src/cli/main.zig:8083`. Ran by agent. | packages, modules | packages "URL Packages" | High |
| "Anonymous Recursion" from `?` | Missing | Gap | Mixing a bare `?` with `? Tag` across callbacks triggers it, and the hint suggests the wrong fix. | `test/snapshots/issue/issue_11469_mirror_bare_try_in_higher_order_fn.md`; `src/check/report.zig:5395` | errors, operators, types | errors "Returning Errors Early" | Medium |
| Types allowed at the host boundary | Partial | Gap | Functions must be inside a `Box` (including in `Iter` and `Stream`); no `..` or `?:` fields; provided functions can't have type variables; host errors must be rebuilt to widen them. | `src/check/report.zig:5690`; `src/check/report.zig:5737`; `src/cli/test/parallel_cli_runner.zig:4350`; PR 12932, PR 13193, PR 12118 | modules, platforms, boxes | modules "Hosted type modules" | Medium |
| Tag unions sent to a host | Outdated | Gap | The page says this needs the unimplemented `..[]`. A plain `[A, B]` works; adding `..` is the error. | `docs/langref/tag-unions.md:145`; `src/cli/test/parallel_cli_runner.zig:4350`; `src/cli/test/parallel_cli_runner.zig:4355`; PR 10434 | tag-unions | tag-unions "Closed Tag Unions" | Medium |
| Layout of `targets` files | Partial | Gap | Files go in `<inputs_dir>/<target>/`. Also the `import_memory` values (`Zeroed`, `Uninitialized`, `No`). `macos-sysroot` is covered. | `src/cli/targets_validator.zig:165`; `src/compile/targets_config.zig:41`; `src/cli/linker.zig:525` | modules | modules "targets" | Medium |
| `provides` can export constants | Partial | Gap | A non-function value becomes data the host can read. | `test/static-data-host/platform/main.roc`; `src/glue/platform/ProvidedExport.roc` | modules | modules "provides" | Medium |
| What counts as the same package | Partial | Gap | Matching is by URL without version and hash, and `0.0.0` is reserved. That packages can't form a cycle is said only in the modules page's design notes about Rust. | `src/compile/package_resolution.zig:1696`; `src/compile/package_resolution.zig:1759` | packages, modules | packages "Package Versions" | Medium |
| "Infinite Type" error | Partial | Gap | No page names the error, and the message gives no cause or hint. functions "Recursion and Type Variables" explains one cause, a function that calls itself with a bigger type. | `src/check/report.zig:5324`; `test/snapshots/local_binding_infinite_type.md` | types, errors, functions | types | Medium |
| How to write a platform | Missing | Gap | The platforms page itself says there is no official guide yet. It lists example platforms, and the tutorial links templates for Rust, Zig and Go. | `docs/langref/platforms.md:184` | platforms, tutorial, examples | New guide | Medium |
| "Always inferred" claims | Outdated | Gap | /faq and /friendly say annotations are never needed. At 0.1.0 the language reference says so too ("type inference never needs hints"), and the live site shows it. Main dropped that claim as wrong. | PR 14097; `docs/langref/types.md:8-19` at 0.1.0 | /faq, /friendly, types | /faq; /friendly | Medium |
| What `roc bundle` finds by itself | Partial | Gap | It follows imports and imported files, so listing modules isn't needed, though packages.md says to list every file. The tutorial uses plain `roc bundle main.roc`. Everything must be inside `main.roc`'s folder. | `docs/langref/packages.md:61`; `src/cli/main.zig:8203`; PR 11957, PR 11080 | packages, tutorial | packages | Low |
| Platforms exposing nested types | Missing | Gap | `exposes [Container.Blub]`. | `test/cli/issue_10667_nested_platform_exposes/platform/main.roc`; PR 10696 | modules | modules "exposes" | Low |
| Header and import path rules | Partial | Gap | No repeated shorthands, no `${...}` in paths, no absolute platform path, and import names must match file case. | `src/parse/AST.zig:552`; `src/compile/package_resolution.zig:1786`; `src/compile/coordinator.zig:6428`; PR 12307, PR 10515 | packages, modules | packages "Shorthands"; modules | Low |

## Written but not deployed

These need a site update, not new writing. Stable is right to leave them out, because they came after 0.1.0.

| Written in the repo | Where | PRs |
|---|---|---|
| `expect!`, `roc test --pure` | `docs/langref/statements.md:289` | PR 14050 |
| Isolated hosts | `docs/langref/modules.md:639` | PR 14050 |
| Glue, writing and installing glue specs | `docs/langref/platforms.md:112` | PR 13836 |
| Non-exhaustive tag unions | `docs/langref/tag-unions.md:241` | PR 14094 |
| Patterns on compile-time values | `docs/langref/compile-time.md:72` | PR 13855 |
| JSON `null`, and newer error messages | `docs/langref/parsers.md:77` | PR 13994, PR 13917 |
| Unused record fields, `quantity: _quantity` | `docs/langref/naming.md:49` | PR 13995 |
| Type variables in hosted functions; wasm memory limits | `docs/langref/modules.md:749` | PR 14085, PR 13396 |
| Limits of type inference | `docs/langref/types.md` | PR 14097 |
| `roc bump` when the old version doesn't compile | `docs/langref/packages.md` | PR 13874 |
| No alternative to crashing when out of memory | `docs/langref/errors.md` | PR 13797 |
| `List.cycle` | `src/build/roc/Builtin.roc:4149` | PR 13922 |
| `Iter.empty`, `Iter.first`, `Iter.keep_oks`, `Iter.keep_errs` | `src/build/roc/Builtin.roc:3348` | PR 13922, PR 12256, PR 12368 |
| `Try.join`, `Try.join_map`, `Try.join_map!` | `src/build/roc/Builtin.roc:6329` | PR 13699 |

About a dozen other sections are live with older wording.

## Unfinished or possibly deliberate

- **`win_gui` target input:** accepted, but the linker always asks for a console program (`src/cli/linker.zig:873`). Don't document it until that is settled.
- **Nested pattern alternatives such as `Ok(1 | 2)`:** they parse, then fail with "not yet implemented" (`src/canonicalize/Can.zig:18834`).
- **`..[]`, `continue` and subscripts:** the docs already mark these as planned.
- **`encode` and `decode` methods on builtins:** possibly left over from an older design.
- **JSON helper functions and Dict internals on the API pages:** they look internal but are published.
- **NaN in float `max` and `min`:** the behaviour is still open (issue 13844).
- **Identical float results on every target:** the code aims for this, but the design note promising it was removed.
- **`experimental-lsp`, `--fuzz`, `--keep-temp`, and the hidden `--watch` and `--timings` on `roc run`:** experimental or developer-facing.

## Probable bugs found on the way

These aren't website gaps, but are worth raising with the maintainers. An agent ran the first two and the last; the others come from reading the code. The first and last were also reproduced on 0.1.0.

- `roc fmt --help` says it formats all `.roc` files in the folder; with no path it formats only `main.roc` (`src/cli/cli_args.zig:1077`).
- `roc build --help` says `--output` can be a folder; that fails with a linker error (`src/cli/cli_args.zig:973`).
- `roc bump --help` says the old package must compile, which is no longer true (`src/cli/cli_args.zig:1209`). This is not a bug at 0.1.0: the change came with PR 13874.
- `ROC_INSTALL_DIR` means one thing to the installer script and another to `roc install` (`src/cli/install.zig:170`).
- `roc bundle` leaving out host files may be a bug as well as a docs gap (`src/cli/main.zig:8083`).

## Not fully verified

- **Nothing was run on the exact commit.** No matching binary exists, and the compiler wasn't built. Tests used the nightly described above.
- **Hot reload, CPU failures on old machines, glue, proxies and real hosts** weren't run. Those rows rest on code and tests.
- **macOS and Windows behaviour** comes from reading code and scripts.
- **Ignoring a result with `_ =`:** a block line whose value isn't `{}` is an error. Only the loops page mentions it, and no test was found.
- **I/O on `/fast` and `/functional`:** the pages seem to disagree about whether I/O can block. Which is right wasn't established.
- **Existing docs work:** the search was finished on 2026-12-22. All open issues and PRs in `roc-lang/roc` were read by title and searched by text, as were closed ones updated since June 2026. The open ones in `roc-lang/www.roc-lang.org` and `roc-lang/examples` were read by title. No issue covers a whole gap; the related ones are listed in upstream issue draft 65.

## What this doesn't cover

**Merged PRs, 2025-12-22 to 2026-12-22.** All 2,570 were screened by title and changed files, but almost no diffs were read in full.

| Merged | PRs | How closely they were read |
|---|---|---|
| 2026-10-20 to 2026-12-22 | 631 | 76 descriptions; the combined docs and CLI changes, not each diff |
| 2026-09-21 to 2026-10-19 | 361 | Extracts from about 229 diffs |
| 2026-08-21 to 2026-09-20 | 361 | Condensed diffs for 64, short extracts for 170 |
| 2026-07-15 to 2026-08-20 | 398 | Extracts from 253 diffs |
| 2025-12-22 to 2026-07-14 | 819 | 165 descriptions; parts of 14 diffs |

A change with no new message, test, help text or docs could have been missed. The oldest and newest ranges were read least closely.

**Not reviewed:**

- The example programs weren't run.
- Doc comments on the smaller integer types, F32 and the SIMD types were only compared by script or sampled.
- Most syntax error messages were judged by title.
- VS Code and Zed extension settings, the web playground, Zulip, and platforms' own docs such as basic-cli.

## Appendix: API entries with no doc comment

From the live 0.1.0 pages. Line numbers are in `src/build/roc/Builtin.roc`.

- Bool (2): parser_for, encoder_for
- Box (2): parser_for, encoder_for
- Crypto (2): DigestBytesErr, DigestHexErr
- Dict (5): parser_for, encoder_for, DictBucket, DictData, DictMetadata
- Iter (7): custom 3314, iter 3341, next 3474, map 3494, keep_if 3520, drop_if 3537, fold 3606
- List (2): parser_for 4072, for_each! 4804
- Set (2): parser_for, encoder_for
- Str (9): parser_for, encoder_for, is_empty 2355, Utf8Problem, Utf16Problem, Utf32Problem, and is_eq on each of those three
- Try (2): parser_for, encoder_for
- Hasher, Sort, Stream: none
- Num (135):
  - types: RawOrder, Numeral, U8, I8, U16, I16, U32, I32, U64, I64, U128, I128, Dec, F32, F64 (15)
  - Numeral: is_negative, digits_before_pt, digits_after_pt, digits_after_pt_count (4; langref/numbers.md covers these)
  - all 10 integer types and Dec: parser_for, encoder_for, range_len_if_known, range_iter, range_exclusive_to, range_inclusive_to, range_exclusive_from, range_inclusive_from (88)
  - U16, I16, U32, I32, U64, I64, U128 only: encode, decode (14; the other number types have a one-line doc)
  - F32, F64: parser_for, encoder_for, is_eq, range_len_if_known, range_iter, range_exclusive_to, range_inclusive_to (14)
- Encoding (115 live, 116 generated):
  - types: FieldName, FieldName.FieldNames, ParseTagUnionSpec, Json, HttpHeader
  - FieldName.name; FieldNames: rename_fields, shortest_name, longest_name, iter, for_size
  - HttpHeader: parser_for, parse, parse_str, parse_u64, parse_record_field_from_headers, take_header_value, underscores_to_dashes
  - Json: the 98 names in the next list
  - Json (98; * = not on the live page): parse_str, parse_bool, parse_u8, parse_i8, parse_u16, parse_i16, parse_u32, parse_i32, parse_u64, parse_i64, parse_u128, parse_i128, parse_dec, parse_f32, parse_f64, parse_null, parse_list_start, parse_list_next, parse_list_after_item, parse_tuple_start, parse_tuple_next, parse_tuple_end, encode_str, encode_bool, encode_u8, encode_i8, encode_u16, encode_i16, encode_u32, encode_i32, encode_u64, encode_i64, encode_u128, encode_i128, encode_dec, encode_f32, encode_f64, encode_null, encode_record, encode_tuple, encode_list, encode_dict, to_str, parse, parse_trailing_commas, parser_camel, invalid_json, json_kind_description*, json_item_count*, parse_json_bool, parse_json_null, parse_list_next_from_json, parse_list_after_item_from_json, parse_tuple_end_from_json, parse_json_number, dec_from_json_number, split_json_number_exponent, dec_from_json_exponent_parts, json_dec_digits_are_zero, trim_json_dec_leading_zeros, normalize_json_dec_digits, parse_json_key_unsigned_int, parse_json_key_signed_int, parse_json_key_number, encode_json_number, write_record_field, write_dict_entry, write_sequence_item, append_json_string_bytes, append_json_quoted_string, append_json_string_byte, append_json_unicode_escape, hex_digit_byte, parse_record_start_from_json, parse_record_after_field_from_json, parse_json_object_key, snake_to_camel, upper_first_ascii, skip_json_value, skip_json_object, skip_json_array, parse_tag_union_from_json, start_string_tag_payloads, next_string_tag_payload, finish_string_tag_payloads, next_object_tag_payload, finish_object_tag_payloads, finish_tag_payload, consume_empty_json_object, is_json_scalar, is_json_number, is_json_u64_literal, is_json_unsigned_int_literal, is_json_signed_int_literal, is_json_digit, is_json_digit_one_to_nine, is_json_exponent_marker, is_json_sign
