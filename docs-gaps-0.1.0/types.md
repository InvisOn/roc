# Language: types and behaviour, checked against 0.1.0

Checked on 2026-12-22.

- Rows from `DOCS_GAPS.md`, section "Language: types and behaviour", plus the paragraph about issue 14149.
- 0.1.0 means tag `0.1.0`, commit `ee835686f9`.
- "Ran" means the program was run with the released 0.1.0 compiler (`roc version`: `0.1.0`).
- Docs pages: `docs/langref/` at 0.1.0 was compared with main `7b23e01d28`. The pages for these rows match, apart from changes that don't touch these rows. `functions`, `if-else`, `loops`, `numbers`, `records` and `static-dispatch` are the same on both, so their line numbers are the same.
- The live site was fetched for `statements` and `types`. It still shows the 0.1.0 text ("a planned feature", "Only functions are generalized").

## Summary

- Real gap: 29 rows.
- Only on main: 2 rows (1 and 4), plus the issue 14149 paragraph.
- Not a gap at 0.1.0: none.

## 1. Generic constants

- Docs at 0.1.0: No gap. The 0.1.0 page is correct for 0.1.0.
- Behaviour at 0.1.0: Different. 0.1.0 rejects `empty : List(a)` with "value is not polymorphic".
- Verdict: Only on main.
- Evidence:
  - Ran `t01b.roc`: 0.1.0 gives an error. The nightly prints `1 1`.
  - `0.1.0:docs/langref/types.md:46`
  - `0.1.0:src/check/test/value_binding_generalization_test.zig:24`: "an annotated empty list is not polymorphic", which expects rejection.
- Main claim to fix: the evidence names PR 12108.
  - PR 12108 is in 0.1.0, and it brought in the rejection.
  - Acceptance came with PR 13549 ("stored-images-and-poly-constants", merged 2026-11-26), which is after 0.1.0.
  - `test/echo/polymorphic_constant_empty.roc` doesn't exist at 0.1.0.

## 2. Pure function where `=>` is expected

- Docs at 0.1.0: Yes. `0.1.0:docs/langref/functions.md:115` doesn't say this.
- Behaviour at 0.1.0: Same.
  - An annotated `->` function is rejected, with the hint "This function is pure, but an effectful function is expected".
  - An unannotated function and a lambda are accepted.
- Verdict: Real gap.
- Evidence: ran `t02_arrow.roc` and `t02b_arrow_ok.roc`.

## 3. Evaluation order

- Docs at 0.1.0: Yes. `0.1.0:docs/langref/expressions.md:131` doesn't state an order.
- Behaviour at 0.1.0: Same. Record fields, arguments, operands and list items all run in the order written.
- Verdict: Real gap.
- Evidence:
  - Ran `t03a.roc`, `t03b.roc` and `t03c.roc` (the three `test/echo` files, which exist at 0.1.0).
  - Ran `t03d.roc`, which checks arguments, operands and items.

## 4. Output of a failed `expect`

- Docs at 0.1.0: No gap. `0.1.0:docs/langref/statements.md:246` calls the values "a planned feature", which is true for 0.1.0.
- Behaviour at 0.1.0: Different. A failure shows only the expression, with no values and no diagram.
- Verdict: Only on main.
- Evidence:
  - Ran `roc test t04_expect.roc`: no values. The nightly shows the diagram.
  - PR 13979 was merged 2026-12-17, after 0.1.0.
  - `src/cli/expect_diagram.zig` doesn't exist at 0.1.0.

## 5. Which crashes become compile errors

- Docs at 0.1.0: Yes. `0.1.0:docs/langref/errors.md:199` and `0.1.0:docs/langref/expressions.md:172` give only the general rule.
- Behaviour at 0.1.0: Same.
  - A crash in an unused constant is a compile error, both in the app and in an imported module.
  - A crash in a branch chosen at runtime is not.
- Verdict: Real gap.
- Evidence:
  - Ran `t05/main.roc`, which reports both "compile time crash" errors.
  - Ran `t05b.roc`, which crashes only at runtime.
  - `0.1.0:src/eval/test/eval_comptime_finalization_tests.zig:847` and `:849`

## 6. Reusing a name on its right-hand side

- Docs at 0.1.0: Yes. `0.1.0:docs/langref/naming.md:59` describes only the warning.
- Behaviour at 0.1.0: Same. `y = y + 1` gives "invalid assignment to itself" (an error) as well as the duplicate-definition warning.
- Verdict: Real gap.
- Evidence: ran `t06.roc`.

## 7. Widening a tag union

- Docs at 0.1.0: Yes. The errors page explains this only for `Try`. `tag-unions` says in passing that a call's result can be used as a wider union.
- Behaviour at 0.1.0: Same.
  - A call's result passed to a `[A, B, C]` parameter is accepted.
  - An annotated local, a passed-on argument and a `List` are each a type mismatch.
- Verdict: Real gap.
- Evidence: ran `t07c.roc`. 0.1.0 and the nightly give the same 3 errors.
- Note on the main row's wording:
  - The failures happen when the value is passed where a wider union is expected.
  - Returning an annotated `[A, B]` local, or an `[A, B]` argument, from a function whose return type is `[A, B, C]` is accepted on both 0.1.0 and the nightly (`t07_local.roc`, `t07_arg.roc`).
  - The new text should say which case it means.

## 8. Return types are already open

- Docs at 0.1.0: Yes, in `tag-unions`. `static-dispatch` mentions the redundant `..` warning in passing, and the errors page covers callback results for `Try` only.
- Behaviour at 0.1.0: Same.
  - `[A, B, ..]` in a return type gives the "redundant open tag union" warning.
  - A call's result is usable as a wider union.
  - A callback's result is not.
- Verdict: Real gap.
- Evidence: ran `t08.roc`.

## 9. Warning on constant conditions

- Docs at 0.1.0: Yes. `if-else` is the same as on main.
- Behaviour at 0.1.0: Same. `if debug` gives the "unconditional condition" warning, and the run exits with code 2.
- Verdict: Real gap.
- Evidence: ran `t09.roc`.

## 10. Warning on endless loops

- Docs at 0.1.0: Yes. `0.1.0:docs/langref/loops.md:167` is the same as on main.
- Behaviour at 0.1.0: Same. `roc check` gives "infinite loop never exits" and exits with code 2.
- Verdict: Real gap.
- Evidence: ran `roc check t10.roc`.

## 11. Inline `expect` at compile time

- Docs at 0.1.0: Yes. `0.1.0:docs/langref/statements.md:292` says the program continues.
- Behaviour at 0.1.0: Same. A failure during compile-time evaluation gives "compile time expect failed", an error, and the run exits with code 1. The program does continue, as the page says: it still runs and prints its output.
- Verdict: Real gap.
- Evidence:
  - Ran `t11.roc`.
  - `0.1.0:src/eval/test/eval_comptime_finalization_tests.zig:841`

## 12. Inspecting opaque values

- Docs at 0.1.0: Yes. `0.1.0:docs/langref/static-dispatch.md:171` says "shows the value's structure".
- Behaviour at 0.1.0: Same. Prints `<opaque>`.
- Verdict: Real gap.
- Evidence: ran `t12.roc`.

## 13. Types declared in functions

- Docs at 0.1.0: Yes.
- Behaviour at 0.1.0: Same.
  - A local type alias works.
  - Ran only the basic case. The limits come from tests that are unchanged between 0.1.0 and main.
- Verdict: Real gap.
- Evidence:
  - Ran `t13.roc`.
  - `0.1.0:test/snapshots/type_local_declarations.md` and `0.1.0:src/check/test/local_type_escape_test.zig` are both unchanged on main.
  - PR 12057 is in 0.1.0.

## 14. Local mutual recursion

- Docs at 0.1.0: Yes. `0.1.0:docs/langref/functions.md:335` shows top-level functions only. The statements page ("Assignment Order") says local names can only refer to earlier ones, without mentioning functions.
- Behaviour at 0.1.0: Same. Gives the error "mutually recursive local definitions".
- Verdict: Real gap.
- Evidence: ran `t14.roc`.

## 15. NaN and `==`

- Docs at 0.1.0: Yes. `0.1.0:docs/langref/numbers.md:181` mentions NaN but not equality. The live FAQ says NaN isn't equal to itself and can't be got out of a `Dict` or `Set`.
- Behaviour at 0.1.0: Same.
  - `nan == nan` is `False`.
  - `Dict.get(nan)` gives `Err(KeyNotFound)` after inserting `nan`.
- Verdict: Real gap.
- Evidence: ran `t15.roc`.

## 16. Literals that don't fit

- Docs at 0.1.0: Yes. `numbers` is the same as on main.
- Behaviour at 0.1.0: Same. `300.U8`, `-1.U8` and a `Dec` with too many decimal places each give "invalid number".
- Verdict: Real gap.
- Evidence: ran `t16.roc`.

## 17. Deriving `map`

- Docs at 0.1.0: Yes. `0.1.0:docs/langref/static-dispatch.md:136` gives the type-parameter rule.
- Behaviour at 0.1.0: Same. `[Good(a), Bad(Str)]` gives "type does not support map", and the message states the payload rule.
- Verdict: Real gap.
- Evidence: ran `t17.roc`.

## 18. Derived methods as values

- Docs at 0.1.0: Yes.
- Behaviour at 0.1.0: Same.
  - Passing `P.is_eq` gives "derived method used as value".
  - Wrapping it in a lambda works.
- Verdict: Real gap.
- Evidence: ran `t18.roc`.

## 19. Updating a nominal record

- Docs at 0.1.0: Yes. `records` is the same as on main.
- Behaviour at 0.1.0: Same.
  - `P.{ ..p, x: 5 }` gives "invalid nominal record".
  - `{ ..p, x: 6 }` works.
- Verdict: Real gap.
- Evidence: ran `t19.roc` and `t19b.roc`.

## 20. Names of builtin types

- Docs at 0.1.0: Yes.
- Behaviour at 0.1.0: Same.
  - `Str := [Foo]` gives the "builtin type shadowed" warning.
  - A module file named `Str.roc` gives the "reserved module name" error.
- Verdict: Real gap.
- Evidence: ran `t20.roc` and `t20m/main.roc`.
- Side note: at 0.1.0, `import Str` also gives a confusing "duplicate definition" warning that points into a temporary file under `~/.cache/roc/tmp/`. This wasn't checked on main.

## 21. Exposed type using a private type

- Docs at 0.1.0: Yes. `0.1.0:docs/langref/modules.md` doesn't mention it.
- Behaviour at 0.1.0: Same. It's a warning, with the same hint: expose the type, make it opaque with `::`, or move it into the associated block.
- Verdict: Real gap.
- Evidence: read code, not run.
  - `0.1.0:src/canonicalize/Can.zig:7569`
  - `0.1.0:src/canonicalize/ModuleEnv.zig:2923`
  - PR 9490 is in 0.1.0.

## 22. `expect` inside a `.{ }` block

- Docs at 0.1.0: Yes.
- Behaviour at 0.1.0: Same. `roc test` ran the failing `expect` inside `Counter := {...}.{ }`.
- Verdict: Real gap.
- Evidence:
  - Ran `roc test t22/Counter.roc`.
  - `0.1.0:src/canonicalize/Can.zig:4340`
  - `0.1.0:test/snapshots/expect_in_associated_block.md`. Its diff to main is only the new expect-diagram capture.
  - The limits were run later: `dbg`, `crash`, `return`, `for` and `break` directly in the block are each an "invalid statement" error.

## 23. `//` and `%` with negatives

- Docs at 0.1.0: Yes. Only the API docs say it: `0.1.0:src/build/roc/Builtin.roc:8372` and `:8381`.
- Behaviour at 0.1.0: Same.
  - `-7 // 2` is `-3`, and `-7 % 2` is `-1`.
  - `7 // -2` is `-3`, and `7 % -2` is `1`.
- Verdict: Real gap.
- Evidence: ran `t23.roc`.

## 24. `foo : _` for other names

- Docs at 0.1.0: Yes. `0.1.0:docs/langref/static-dispatch.md:116` calls it a compile-time error.
- Behaviour at 0.1.0: Same. It gives the "unsupported generated method" warning, and the run exits with code 2.
- Verdict: Real gap.
- Evidence: ran `t24.roc`.

## 25. Annotation with no value

- Docs at 0.1.0: Yes.
- Behaviour at 0.1.0: Same.
  - Declaring one gives the "declaration has no value" warning.
  - Using it gives the "reference has no value" error.
- Verdict: Real gap.
- Evidence: ran `t25.roc` and `t25b.roc`.

## 26. `where` clause details

- Docs at 0.1.0: Yes. `0.1.0:docs/langref/types.md:114` and `0.1.0:docs/langref/static-dispatch.md:433` are the same as on main.
- Behaviour at 0.1.0: Same. All four behaviours have tests at 0.1.0.
- Verdict: Real gap.
- Evidence: read code, not run. All in `0.1.0:src/check/test/where_clause_test.zig`:
  - Effectful methods: line 46.
  - Duplicate entries: lines 298 and 315.
  - `_` as a whole method type: lines 729 and 804.
  - Receivers: line 196.
  - Also `0.1.0:src/check/report.zig:2611` ("Unbound Where Receiver").

## 27. Unused type parameters

- Docs at 0.1.0: Yes.
- Behaviour at 0.1.0: Same.
  - `Id(a) := U64` with `a` unused gives no warning.
  - `Id(UserTag)` and `Id(OrderTag)` don't match.
- Verdict: Real gap.
- Evidence: ran `t27.roc`. It also has an unrelated `user = 1` error from wrapping the nominal type.

## 28. Nominal types through an alias

- Docs at 0.1.0: Yes. `0.1.0:docs/langref/types.md:378` says an alias and its type are interchangeable, but shows none of these uses.
- Behaviour at 0.1.0: Same. `Pt.{ x: 1 }`, `Col.Red`, `Pt.show(p)` and `Col.name(c)` all work.
- Verdict: Real gap.
- Evidence: ran `t28.roc`.

## 29. Where `??` defaults are allowed

- Docs at 0.1.0: Yes. `0.1.0:docs/langref/records.md:388` is the same as on main. It says a defaulted field is in a nominal record, but not that one elsewhere is an error.
- Behaviour at 0.1.0: Same.
  - A default in a structural record annotation gives "default not allowed in structural record".
  - A default on a nominal type's own fields works.
- Verdict: Real gap.
- Evidence: ran `t29.roc`.

## 30. Crash inside an `expect`

- Docs at 0.1.0: Different. 0.1.0 has no `expect!`, so its docs say nothing about crashes in tests at all. Main says it for `expect!` only.
- Behaviour at 0.1.0: Same for plain `expect`. A crash fails only that test, and the other test still passes.
- Verdict: Real gap.
- Evidence:
  - Ran `roc test t30.roc --verbose`: 1 passed, 1 failed.
  - Ran `t30b.roc`: `expect!` is a parse error at 0.1.0.

## 31. `dbg` in optimised builds

- Docs at 0.1.0: Yes. `0.1.0:docs/langref/statements.md:227` mentions only the warning.
- Behaviour at 0.1.0: Same.
  - `roc build` (default `--opt=speed`) keeps the `dbg` output, so the binary printed `[dbg] 2`.
  - The warning text itself says "Builds with --opt=speed keep dbg output".
- Verdict: Real gap.
- Evidence: ran `roc build t31.roc --output=t31_opt`, then ran `./t31_opt a b`.

## Paragraph: issue 14149 (values in failed `expect`s)

- Docs at 0.1.0: No gap. "a planned feature" is accurate for 0.1.0 (`0.1.0:docs/langref/statements.md:246`).
- Behaviour at 0.1.0: Different. No values are shown (see row 4).
- Verdict: Only on main. It matters once the site moves past 0.1.0.
- Evidence: ran `t04_expect.roc`. PR 13979 is after 0.1.0.
