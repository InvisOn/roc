# DOCS_GAPS.md checked against Roc 0.1.0: builtins, JSON, modules, packages and platforms

- 0.1.0 is tag `0.1.0`, commit ee835686f9. Main is 7b23e01d28.
- "Ran" means I ran the 0.1.0 compiler (`roc version` prints `0.1.0`) on a small program.
- "Read" means I read the 0.1.0 source or docs through git.
- The live site checks were done with curl on 2026-12-22. `/docs/main/langref/types` still says "type inference never needs hints", `/docs/main/langref/statements` has no `expect!`, and `/docs/main/langref/parsers` has no `Null`. So the site serves the 0.1.0 text.

## Counts

- Builtins and JSON (17 rows): 17 Real gap.
- Modules, packages and platforms (16 rows): 16 Real gap.
- Top-10 items 2, 3 and 10: 3 Real gap.
- Written but not deployed (14 rows): 14 Only on main. Two of them were partly at 0.1.0 already (see rows 8 and 9 of that section).
- Probable bugs (5): 3 also at 0.1.0, 1 not in 0.1.0 (`roc bump --help`), 1 only partly checked (`ROC_INSTALL_DIR`).

## Builtins and JSON

### B1. Sorting and comparing strings, floats, tuples, records
- Docs at 0.1.0: Yes. The method table at 0.1.0 `docs/langref/static-dispatch.md:64-87` has no `order_relative_to`. The file is the same on main. The `List.sort` doc comment is the same (0.1.0 `Builtin.roc:4189`).
- Behaviour at 0.1.0: Same. Ran:
  - `["b", "a"].sort()`: "missing method ... order_relative_to".
  - `[2.5.F64, 1.0].sort()`, and sorting tuples and records: the same error.
  - `"a" < "b"`: "None of the built-in string types support <."
  - `[3.I64, 1, 2].sort()` passes, and so does sorting `Dec`.
  - `sort_with` with a hand-written F64 comparator passes.
- Verdict: Real gap.

### B2. `Json.to_str` with floats
- Docs at 0.1.0: Yes. The claim is at 0.1.0 `docs/langref/parsers.md:43-45` ("Strings, numbers, and `Bool`"), not line 53. No `to_str_try` in the langref.
- Behaviour at 0.1.0: Same. Ran:
  - `Json.to_str({ x: 1.5.F64 })` gives "The encode_f64 method on JsonEncoding has an incompatible type".
  - `Json.to_str_try` passes (0.1.0 `Builtin.roc:266`).
- Verdict: Real gap.

### B3. Undocumented JSON functions
- Docs at 0.1.0: Yes. No doc comment on `to_str`, `parse`, `parse_trailing_commas` or `parser_camel` (0.1.0 `Builtin.roc:253`, `:275`, `:292`, `:309`), or on `HttpHeader.parse` (0.1.0 `Builtin.roc:2145`).
- Behaviour at 0.1.0: Same (read).
- Verdict: Real gap.

### B4. `Iter.custom` count
- Docs at 0.1.0: Partly covered. The iterators page says the count must be exact, "because collecting relies on the iterator producing exactly that many items". It doesn't say what happens otherwise. The rest is only a `#` comment, at 0.1.0 `Builtin.roc:3208`.
- Behaviour at 0.1.0: Same. Ran: with `Ok(1)` and 3 items, it crashes with "Integer subtraction overflowed". That message doesn't point at the count.
- Verdict: Real gap.

### B5. JSON form of tags with payloads
- Docs at 0.1.0: Yes. 0.1.0 `parsers.md:52` covers only tags without a payload.
- Behaviour at 0.1.0: Same. Ran: `{"One":3}`, `{"Pair":[1,2]}` and `"Zero"`.
- Verdict: Real gap.

### B6. "Record Fields Not Known"
- Docs at 0.1.0: Yes. Not in the 0.1.0 langref.
- Behaviour at 0.1.0: Same. Ran: "record fields not known", with the hint to destructure or annotate.
- Verdict: Real gap.

### B7. Writing your own format
- Docs at 0.1.0: Yes. 0.1.0 `parsers.md:114-151` ("Other Formats") names only a few methods. The `#` comments at the top of `Builtin.roc` are the same in 0.1.0 and main (lines 2-60 are identical).
- Behaviour at 0.1.0: Same (read).
- Verdict: Real gap.

### B8. Which operations crash
- Docs at 0.1.0: Different, and worse. 0.1.0 `errors.md:182-187` lists overflow, division by zero and running out of memory, then says "Each of these has a non-crashing alternative". That is wrong for running out of memory too, not just for `negate` and the others. Main narrowed it to integer operations (main `errors.md:186`) and added a line saying memory has no alternative.
- Behaviour at 0.1.0: Same.
  - Ran: `(-128.I8).negate()` crashes with "Integer negation overflowed".
  - Ran later: `Dec.lowest.negate()` doesn't crash. It returns `Dec.lowest` (issue 13843).
  - Read: the I8 methods at 0.1.0 have `plus_try`, `minus_try`, `times_try`, `div_try`, `div_ceil_try` and `pow_try`. There is no `negate_try`, `abs_try`, `rem_by_try`, `mod_by_try` or `div_trunc_by_try`. Main has the same list.
- Verdict: Real gap.

### B9. Sort stability
- Docs at 0.1.0: Yes. The six sort doc comments at 0.1.0 `Builtin.roc:4189-4224` are the same as main `:4410-4445`. Only `sort_by` and `sort_by_reversed` mention order.
- Behaviour at 0.1.0: Same (read).
- Verdict: Real gap.

### B10. Number parsing
- Docs at 0.1.0: Yes. The `from_str` doc comments don't mention these cases (for example 0.1.0 `Builtin.roc:7722-7730`).
- Behaviour at 0.1.0: Same. Ran:
  - `I64.from_str("0x1F") == Ok(31)` passes.
  - `I64.from_str("1_0") == Ok(10)` passes.
  - `F64.from_str("nan")` gives `Ok`.
  - `Dec.from_str("0x1F")` is `Err`, unlike the integer and float versions (issue 13614).
  - `Dec.from_str` with 19 decimal places is `Err`.
  - `Dec.from_str` with 18 decimal places is `Ok`.
- Verdict: Real gap.

### B11. `Str.reserve` walk-through
- Docs at 0.1.0: Yes. The same text is at 0.1.0 `Builtin.roc:2633-2671`.
- Behaviour at 0.1.0: Same (read). `concat` already grew the buffer geometrically (0.1.0 `src/builtins/str.zig:492-531`).
- Verdict: Real gap.

### B12. Types with no introduction
- Docs at 0.1.0: Yes. There is no `##` before `Str ::` (0.1.0 `Builtin.roc:2233`), `Iter(item) ::` (`:3200`), or `List`.
- Behaviour at 0.1.0: not about behaviour.
- Verdict: Real gap.

### B13. 283 entries with no doc comment
- Docs at 0.1.0: Yes. `Iter.map`, `keep_if` and `fold` have no comment (0.1.0 `Builtin.roc:3365`, `:3391`, `:3425`).
- I counted with a rough rule: a method signature not directly after a `##` line. That gives 351 at 0.1.0 and 349 on main, with nearly the same count for each type. The rule differs from the appendix's, so only the comparison matters here.
- Behaviour at 0.1.0: not about behaviour.
- Verdict: Real gap.

### B14. Edge cases
- Docs at 0.1.0: Yes for empty separators in `split_first` and `split_last` (0.1.0 `Builtin.roc:2452-2460`), `Str.trim` whitespace (`:2277-2281`), and float rounding ties.
- A `Range` step of 0 is covered by the numbers page ("Ranges": a range is empty "when its step is not positive"), but not by the doc comment of `Range.step_by` (`:7137`).
- `Iter.step_by(0)` is not a gap. It is documented in both versions: "A step of `0` yields an empty iterator." That is at 0.1.0 `Builtin.roc:3613-3619` and main `:3794-3801`.
- Behaviour at 0.1.0: Same. Ran: `Iter.step_by(0)` gives `[]`, as documented. The rest I read.
- Verdict: Real gap for the separators, `Str.trim` and rounding. Not a gap for the step functions, apart from the short doc comment.

### B15. SIMD types
- Docs at 0.1.0: Yes. `U8x16` is not in 0.1.0 `numbers.md`. It is in the API at 0.1.0 `Builtin.roc:19545`.
- Behaviour at 0.1.0: Same (read).
- Verdict: Real gap.

### B16. Codecs for wrapped values, or built on derived ones
- Docs at 0.1.0: Yes. 0.1.0 `parsers.md:69-86` shows only a record-backed `Point`.
- Behaviour at 0.1.0: Same.
  - Ran: `Json.to_str(Username.("sam"))` gives `"\"sam\""`.
  - Read: `test/cli/JsonCustomParserOverDerived.roc` exists at 0.1.0.
- Verdict: Real gap.

### B17. Broken links and names
- Docs at 0.1.0: Yes.
  - The `[Stream.fold!]`, `[Stream.for_each!]` and `[Stream.collect!]` links are at 0.1.0 `Builtin.roc:3628-3637`.
  - The `#U64`, `#I64` and `#I32` links in `List.len` are the same.
  - The live TryOperatorDesugaring example still says `Num.add(x, 1)` and is marked "Validated with Roc `0.1.0`".
- Behaviour at 0.1.0: Same. There is no `Num` type at 0.1.0 either.
- Verdict: Real gap.

## Modules, packages and platforms

### M1. What a host must provide
- Docs at 0.1.0: Yes. 0.1.0 `platforms.md:90` mentions only `malloc` and `free`.
- Behaviour at 0.1.0: Same (read). The same six functions are at 0.1.0 `src/builtins/host_abi.zig:69-74`.
- Verdict: Real gap.

### M2. Who releases arguments passed to the host
- Docs at 0.1.0: Yes. Not in the 0.1.0 `platforms.md`, `boxes.md` or `modules.md`.
- Behaviour at 0.1.0: Same (read). The ownership text is in the 0.1.0 glue at `src/glue/src/CGlue.roc:1236-1246`.
- Verdict: Real gap.

### M3. `provides` example is invalid
- Docs at 0.1.0: Yes. The example is at 0.1.0 `modules.md:476` and `:532`.
- Behaviour at 0.1.0: Same. Ran `roc check` on that header and got both errors:
  - "required value in provides": `main` is supplied by the app.
  - "invalid hosted section": the `roc__` prefix is reserved.
- Verdict: Real gap.

### M4. `roc bundle` omits host files
- Docs at 0.1.0: Yes. Not mentioned in 0.1.0 `packages.md`.
- Behaviour at 0.1.0: Same. Ran:
  - With `targets/x64musl/libhost.a` present, the bundle holds only `main.roc`.
  - With the file missing, bundling fails with "missing target file".
- Verdict: Real gap.

### M5. "Anonymous Recursion" from `?`
- Docs at 0.1.0: Yes.
- Behaviour at 0.1.0: Same (read). The 0.1.0 snapshot `test/snapshots/issue/issue_11469_mirror_bare_try_in_higher_order_fn.md` has the same two reports and the same nominal-type hint as main.
- Verdict: Real gap.

### M6. Types allowed at the host boundary
- Docs at 0.1.0: Partly covered.
  - 0.1.0 `modules.md:661` already says type variables in a hosted function can only appear inside a `Box`. Main keeps that line at `:748`.
  - Nothing covers boxing functions, `..`, `?:`, provided type variables or widening errors.
- Behaviour at 0.1.0: Same (read). These all exist in 0.1.0 `src/check/report.zig`:
  - "Host-visible functions must be boxed".
  - "Hosted Type Variable Must Be Boxed".
  - "Polymorphic Provided Function" (`:5647`).
  - The closed-row and optional-field CLI tests at 0.1.0 `src/cli/test/parallel_cli_runner.zig:3595-3601`.
- Verdict: Real gap.

### M7. Tag unions sent to a host
- Docs at 0.1.0: Yes. 0.1.0 `tag-unions.md:115-160` is the same as main.
- Behaviour at 0.1.0: Same (read). The same closed-row tests are at 0.1.0 `parallel_cli_runner.zig:3595-3601`.
- Verdict: Real gap.

### M8. Layout of `targets` files
- Docs at 0.1.0: Yes. 0.1.0 `modules.md:549` doesn't say files go in a folder per target. The page does cover `macos-sysroot`. It names `import_memory` but not its values.
- Behaviour at 0.1.0: Same. Ran: "Expected file at: targets/x64musl/libhost.a".
- Verdict: Real gap.

### M9. `provides` can export constants
- Docs at 0.1.0: Yes. 0.1.0 `modules.md:528` says "lists the Roc functions".
- Behaviour at 0.1.0: Same (read). 0.1.0 `test/static-data-host/platform/main.roc` provides `answer_for_host : I64` and other constants.
- Verdict: Real gap.

### M10. What counts as the same package
- Docs at 0.1.0: Yes. 0.1.0 `packages.md:77-87` covers only version choice. The packages page also says each URL without a version is a separate package, and the modules page's design notes say packages can't depend on each other in a cycle.
- Behaviour at 0.1.0: Same (read). In 0.1.0 `src/compile/package_resolution.zig`:
  - "versionless URLs only ever match" themselves.
  - "reserved version 0.0.0".
  - The cycle check at `:1752`.
- Verdict: Real gap.

### M11. "Infinite Type" error
- Docs at 0.1.0: Partly covered. No page names the error. The functions page ("Recursion and Type Variables") explains one cause, polymorphic recursion.
- Behaviour at 0.1.0: Same (read). The same headline is at 0.1.0 `src/check/report.zig:5255`, and 0.1.0 `test/snapshots/local_binding_infinite_type.md` shows no hint.
- Verdict: Real gap.

### M12. How to write a platform
- Docs at 0.1.0: Yes. 0.1.0 `platforms.md:120` says there is no official guide yet. The page lists example platforms, and the live tutorial links templates for Rust, Zig and Go.
- Behaviour at 0.1.0: not about behaviour.
- Verdict: Real gap.

### M13. "Always inferred" claims
- Docs at 0.1.0: Different, and worse. The 0.1.0 langref makes the same claim.
  - 0.1.0 `types.md:8-9`: "can figure out the type of every value ... without any type annotations at all".
  - 0.1.0 `types.md:17-19`: "type inference never needs hints".
  - The live `/docs/main/langref/types` still shows "never needs hints".
  - Main removed these in PR 14097, which merged after 0.1.0 as 7f061d7307.
- Behaviour at 0.1.0: not run. PR 14097 only changed docs ("Remove claims that type inference never needs annotations"), so 0.1.0 behaves like main here.
- Verdict: Real gap. A 0.1.0 reader sees it in the langref too, not just on /faq and /friendly.

### M14. What `roc bundle` finds by itself
- Docs at 0.1.0: Different, and wrong. 0.1.0 `packages.md:57-69` tells you to list every file (`roc bundle main.roc Parser.roc Encoder.roc`). Main has the same text. The live tutorial uses plain `roc bundle main.roc` and says it bundles all the listed modules.
- Behaviour at 0.1.0: Same.
  - Ran: `roc bundle main.roc` on a package whose `Helper.roc` imports `Other.roc` put all three files in the bundle.
  - Read: the "outside the entry point directory" check is in 0.1.0 `src/cli/main.zig`.
- Verdict: Real gap.

### M15. Platforms exposing nested types
- Docs at 0.1.0: Yes.
- Behaviour at 0.1.0: Same (read). 0.1.0 `test/cli/issue_10667_nested_platform_exposes/platform/main.roc` has `exposes [Container.Blub]`, and the 0.1.0 CLI runner uses it.
- Verdict: Real gap.

### M16. Header and import path rules
- Docs at 0.1.0: Yes. 0.1.0 `packages.md:120-122` gives shorthand naming rules only.
- Behaviour at 0.1.0: Same (read). These messages are all in the 0.1.0 source:
  - "Duplicate Package Shorthand".
  - "Dependency Source Not Plain".
  - "Absolute Platform Path".
  - "Import Path Case Mismatch".
- Verdict: Real gap.

## The 10 most important gaps: items 2, 3 and 10

### T2. Strings and floats can't be sorted; strings can't be compared with `<`
- Same as B1.
- Docs at 0.1.0: Yes. Behaviour at 0.1.0: Same (ran).
- Verdict: Real gap.

### T3. `Json.to_str` rejects floats
- Same as B2.
- Docs at 0.1.0: Yes. Behaviour at 0.1.0: Same (ran).
- Verdict: Real gap.

### T10. Platform authors lack the basic contract
- Same as M1, M2 and M3.
- Docs at 0.1.0: Yes. Behaviour at 0.1.0: Same. M3 was ran; M1 and M2 were read.
- Verdict: Real gap.

## Written but not deployed

For each row, I checked that the text is missing at 0.1.0 and present on main, and that the PR merged after 0.1.0 (`git merge-base --is-ancestor`).

### W1. `expect!`, `roc test --pure`
- Missing at 0.1.0 `statements.md`; present at main `statements.md:289` and `:325`.
- PR 14050 merged after 0.1.0.
- Verdict: Only on main.

### W2. Isolated hosts
- Missing at 0.1.0 `modules.md`; present at main `modules.md:639`.
- PR 14050 merged after 0.1.0.
- Verdict: Only on main.

### W3. Glue
- No "glue" at all in 0.1.0 `platforms.md`; present at main `platforms.md:112`.
- PR 13836 merged after 0.1.0.
- Verdict: Only on main.

### W4. Non-exhaustive tag unions
- Missing at 0.1.0; present at main `tag-unions.md:241`.
- PR 14094 merged after 0.1.0.
- Verdict: Only on main.

### W5. Patterns on compile-time values
- The section is missing from 0.1.0 `compile-time.md`; present on main.
- PR 13855 merged after 0.1.0.
- Verdict: Only on main.

### W6. JSON `null`, and newer error messages
- Missing at 0.1.0. The 0.1.0 `parsers.md:23` still shows `Err(InvalidJson("Invalid JSON"))` for a type mismatch. Main has the new messages and a `### Null` section at `:77`.
- PRs 13994 and 13917 merged after 0.1.0.
- Verdict: Only on main.

### W7. Unused record fields, `quantity: _quantity`
- 0.1.0 `naming.md:40` has only the parameter form `_quantity`. The record form is at main `naming.md:49`.
- PR 13995 merged after 0.1.0.
- Verdict: Only on main.

### W8. Type variables in hosted functions; wasm memory limits
- Partly at 0.1.0:
  - The "only inside a `Box`" rule is already at 0.1.0 `modules.md:661`.
  - The wasm memory field names are already at 0.1.0 `modules.md:556-557`.
- New on main:
  - The rule for type variables in what a hosted function returns (main `modules.md:749`).
  - The memory size limits (main `modules.md:558-567`).
- PRs 14085 and 13396 merged after 0.1.0.
- Verdict: Only on main, for the parts the row means.

### W9. Limits of type inference
- At 0.1.0 the text says the opposite (0.1.0 `types.md:8-19`; see M13). Main removed the claim; it didn't add a new section.
- PR 14097 merged after 0.1.0.
- Verdict: Only on main.

### W10. `roc bump` when the old version doesn't compile
- Missing at 0.1.0; present at main `packages.md:90-91`.
- PR 13874 merged after 0.1.0.
- Verdict: Only on main.

### W11. No alternative to crashing when out of memory
- At 0.1.0 the text says the opposite (0.1.0 `errors.md:184-187`; see B8). Present at main `errors.md:190-191`.
- PR 13797 merged after 0.1.0.
- Verdict: Only on main.

### W12. `List.cycle`
- Not in 0.1.0 `Builtin.roc`; present at main `:4149`.
- PR 13922 merged after 0.1.0.
- Verdict: Only on main.

### W13. `Iter.empty`, `Iter.first`, `Iter.keep_oks`, `Iter.keep_errs`
- None of the four is in 0.1.0 `Builtin.roc`. They are at main `:3348`, `:3486`, `:3563` and `:3589`.
- PRs 13922, 12256 (d6c6cf3e98) and 12368 (f41dea1dba) merged after 0.1.0.
- Verdict: Only on main.

### W14. `Try.join`, `Try.join_map`, `Try.join_map!`
- Not in 0.1.0; at 0.1.0 `join_map` exists only for List, Dict and Set. Present at main `:6329`, `:6340` and `:6364`.
- PR 13699 merged after 0.1.0.
- Verdict: Only on main.

## Probable bugs found on the way

### P1. `roc fmt --help` versus formatting with no path
- At 0.1.0: Same. Ran:
  - The help footer says ".roc files in the current working directory are formatted".
  - In a folder with `main.roc` and `Other.roc`, `roc fmt` formatted only `main.roc`.
  - Without `main.roc`, it printed "Failed to format main.roc: error.FileNotFound" and left `Other.roc` alone.

### P2. `roc build --output` with a folder
- At 0.1.0: Same help text (ran `--help`).
- Read: the code uses the path as given (0.1.0 `src/cli/main.zig:10153`, the same as main `:10548`). I didn't run a build, because that needs a platform host.
- Likely the same.

### P3. `roc bump --help` says the old package must compile
- At 0.1.0: Not a bug. The help text is the same, but at 0.1.0 it matched behaviour. The change that lets a non-compiling old package through (PR 13874) came after 0.1.0.

### P4. `ROC_INSTALL_DIR` means two things
- At 0.1.0: the compiler side is the same (0.1.0 `src/cli/install.zig:163-175`).
- The installer script isn't in this repo, and I didn't check it.

### P5. `roc bundle` leaves out host files
- At 0.1.0: Same (ran; see M4).

## Main-branch claims that look wrong or need fixing

1. **B14, `step_by(0)`.** `Iter.step_by` already documents step 0 ("yields an empty iterator", main `Builtin.roc:3794-3801`). The doc comment of `Range.step_by` (main `:7537`, the line the row cites) doesn't cover it, but the numbers page does. The row now says so.
2. **B17, evidence line.** Main `Builtin.roc:4077` is the `List.len` comment with `#U64`, `#I64` and `#I32` links. It is not the Stream page. The Stream `!` links are at main `Builtin.roc:3809-3818`; at 0.1.0 they are at `:3628-3637`.
3. **B2, line number.** For a 0.1.0 reader, the "all numbers" claim is at `parsers.md:43-45`. Line 53 is right for main only.
4. **B8 is understated for a 0.1.0 reader.** The 0.1.0 page also promises an alternative for running out of memory.
5. **M13 is understated for a 0.1.0 reader.** The live langref (`types.md:8-19`) makes the "never needs hints" claim too, not just /faq and /friendly.
6. **W8: part was already at 0.1.0.** The "Box only" rule and the wasm memory field names were in 0.1.0. Only the return-source rule and the size limits are new.
7. **Probable bug about `roc bump --help`.** It is a regression from PR 13874, not a long-standing bug.
