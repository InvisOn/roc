# Docs gaps checked against 0.1.0: "Language: syntax" and top-10 items 4 and 8

- Release: tag `0.1.0`, commit `ee835686f9`.
- Docs read with `git show 0.1.0:docs/langref/<page>.md`. Line numbers below are for 0.1.0.
- Tutorial: the live page https://www.roc-lang.org/tutorial (it isn't in the Roc repo).
- "Ran" means I ran the 0.1.0 compiler (`roc check`, `Roc compiler version 0.1.0`).
- The section has 20 rows, not 18. All 20 are covered below.

## Summary

- Real gap: 22 (all 20 rows, plus top-10 items 4 and 8)
- Not a gap at 0.1.0: 0
- Only on main: 0
- Main-branch claims to fix: 1 (row 3, `|>` target). See also the notes at the end.

## Rows

### 1. Function in a record field

- Docs at 0.1.0: Yes, the gap is there. records.md and static-dispatch.md never say how to call a function stored in a field. The tutorial doesn't either.
- Behaviour at 0.1.0: Same. `r.f(1)` gives "missing method … `{ f: Dec -> Dec }`" with no hint. `(r.f)(1)` works.
- Verdict: Real gap.
- Evidence: ran (`t1.roc`, `t2.roc`). `0.1.0:src/check/report.zig:2720` ("Missing Method").

### 2. `...` placeholder

- Docs at 0.1.0: Yes. No langref page mentions `...` as an expression. The tutorial uses it in code (for example `simplify_fraction = |r| { ... }`) without explaining it.
- Behaviour at 0.1.0: Same. `z = ...` fails with "compile time crash … not implemented".
- Verdict: Real gap.
- Evidence: ran (`t2.roc`). `0.1.0:test/snapshots/crash_and_ellipsis_test.md` exists.

### 3. Target of `|>`

- Docs at 0.1.0: Yes, same text: "The thing after `|>` has to be a function's name … not some other expression" (`0.1.0:docs/langref/operators.md:188`). The page's own example uses `|> List.map(normalize)`, which is a call, not a name.
- Behaviour at 0.1.0: Same as main, but more precise than the row says:
  - `3 |> (|n| n + 1)` works.
  - `3 |> |n| n + 1` (no parentheses) is a parse error: "expected pipe target … must start with a value name, tag name, or parenthesized expression".
  - The tutorial shows only the parenthesized form and says to add the parentheses.
- Verdict: Real gap.
- Evidence: ran (`t2.roc`, `t3.roc`).
- Main claim: "A lambda works" is too broad. Only a parenthesized lambda works, on main too (`7b23e01d28:src/parse/AST.zig:640`; the main snapshot `pipe_postfix_precedence.md` uses `value |> (|x| x)`).

### 4. Record builders

- Docs at 0.1.0: Yes. No langref page mentions `{ … }.Type` or `map2`. The live tutorial's "Additional resources" links "record builders" to `/docs/stable/langref/records/`, which doesn't cover them. The live RecordBuilder example explains both in full.
- Behaviour at 0.1.0: Same. `{ a: …, b: … }.Q` without `map2` gives "record builder not supported … does not implement map2". With a `map2` it calls `Q.map2`.
- Verdict: Real gap.
- Evidence: ran (`B.roc`, `B2.roc`). `0.1.0:src/parse/Parser.zig:7516`; `0.1.0:test/snapshots/expr/record_builder_suffix.md`.

### 5. Reserved words

- Docs at 0.1.0: Yes. No list on any page.
- Behaviour at 0.1.0: Same. `module`, `targets`, `has` and `implements` all fail as record field names ("That word is reserved by Roc"). The 0.1.0 list is the same as main's except main adds `expect!`.
- Verdict: Real gap.
- Evidence: ran (`t8.roc`, `t10.roc`). `0.1.0:src/parse/tokenize.zig:570-605`.

### 6. Unsetting an optional field

- Docs at 0.1.0: Yes. records.md "Optional Fields" (`0.1.0:docs/langref/records.md:229`) has no `x: _`.
- Behaviour at 0.1.0: Same. `{ ..a, label: _ }` on an optional field passes. On a required field it gives "unset of required field". design.md at 0.1.0 also heads it "In Progress" (`0.1.0:design.md:16597`).
- Verdict: Real gap.
- Evidence: ran (`t4.roc`, `t5.roc`). Defaulted-field error read in code: `0.1.0:src/check/report.zig:1171`.

### 7. Doc comment rules

- Docs at 0.1.0: Yes, same text: top-level only (`comments-and-docs.md:36`), `"## "` with a space (`:38`), next line must be the definition (`:40`).
- Behaviour at 0.1.0: Same as main. `src/base/doc_comment.zig` is identical at 0.1.0 and main: the space is optional, blank lines before the definition are skipped, `###` is never a doc line. Nested children are extracted.
- Verdict: Real gap.
- Evidence: read code. `0.1.0:src/base/doc_comment.zig:14-33` and `:50-64`.

### 8. Module doc comments

- Docs at 0.1.0: Yes. comments-and-docs.md doesn't mention them.
- Behaviour at 0.1.0: Same. `##` lines at the top of the file become the module doc.
- Verdict: Real gap.
- Evidence: read code. `0.1.0:src/docs/extract.zig:64-69` and `:588-600`.

### 9. `var $x` without a value

- Docs at 0.1.0: Yes, same text: "`var` before their first assignment" (`0.1.0:docs/langref/naming.md:116`).
- Behaviour at 0.1.0: Same. A bare `var $x` assigned on both `if` branches passes. Assigned on one branch only, reading it gives "reading uninitialized var".
- Verdict: Real gap.
- Evidence: ran (`t9.roc`). `0.1.0:src/canonicalize/ModuleEnv.zig:2133`.

### 10. Destructuring an optional field

- Docs at 0.1.0: Yes. Not in records.md or pattern-matching.md.
- Behaviour at 0.1.0: Same. `{ label, .. } = r` binds `label` as `Try(Str, [MissingField])`. The snapshot is the same at 0.1.0 and main.
- Verdict: Real gap.
- Evidence: ran (`t6.roc`). `0.1.0:test/snapshots/record_optional_destructure.md`.

### 11. Type suffix on strings

- Docs at 0.1.0: Yes. strings.md (`:149-156`) and static-dispatch.md cover `from_quote` but not the `"Roc".Tag` suffix. numbers.md covers suffixes only for numbers. The live CustomLiterals example shows a string suffix (`"02:59:57".Time`).
- Behaviour at 0.1.0: Same. `"Roc".Tag` works when `Tag` has `from_quote`.
- Verdict: Real gap.
- Evidence: ran (`t7.roc`). `0.1.0:test/snapshots/typed_string_suffix.md` is identical to main.

### 12. Spaces around `-`

- Docs at 0.1.0: Yes. operators.md doesn't say it. numbers.md says `-1` is a literal but not what that means for `x -1`.
- Behaviour at 0.1.0: `x -1` isn't a subtraction. What the error is depends on where it is:
  - In parentheses, `(x -1)` is a parse error ("expected tuple separator … I found -1 here").
  - In a block, `y = x -1` is two expressions in a row and gives a type mismatch.
- Verdict: Real gap.
- Evidence: ran (`t6.roc`, and gap 33 in upstream issue draft 65).

### 13. List of expression types

- Docs at 0.1.0: Yes, same text. The list (`0.1.0:docs/langref/expressions.md:20-32`) has no `if`, `match`, `crash`, field access or others, and line 34 says "There are no other types of expressions".
- Behaviour at 0.1.0: Same. `if`, `match` and `crash` are expressions.
- Verdict: Real gap.
- Evidence: read docs and code. `0.1.0:test/snapshots/expr/crash_in_match_branch.md` exists.

### 14. Leading zeros

- Docs at 0.1.0: Yes, same text: "zeros at the very beginning of the number never change the number" (`0.1.0:docs/langref/numbers.md:8`).
- Behaviour at 0.1.0: Same. `007` gives "Numbers cannot have leading zeros."
- Verdict: Real gap.
- Evidence: ran (`t8.roc`). `0.1.0:src/parse/AST.zig:247`.

### 15. Renaming in `exposing`

- Docs at 0.1.0: Yes. modules.md "Exposing" (`:217-227`) has no `as`.
- Behaviour at 0.1.0: Same. `import Color exposing [to_str as color_name]`, then `color_name(Color.Red)` passes.
- Verdict: Real gap.
- Evidence: ran (`exp/Main.roc`, `exp/Color.roc`).

### 16. Function types with no arguments or nested arrows

- Docs at 0.1.0: Yes. `() -> Counter` appears unexplained (`0.1.0:docs/langref/static-dispatch.md:23`). `make_adder : U64 -> (U64 -> U64)` (`0.1.0:docs/langref/functions.md:139`) doesn't say the parentheses are required.
- Behaviour at 0.1.0: Same. `U64 -> U64 -> U64` gives "ambiguous function type … multiple arrows need parentheses". `z : () -> U64` with `z = || 3` passes.
- Verdict: Real gap.
- Evidence: ran (`t11.roc`, `t12.roc`).

### 17. Comparison precedence

- Docs at 0.1.0: Yes, same table: all six on one row (`0.1.0:docs/langref/operators.md:47`).
- Behaviour at 0.1.0: Same as main. Each operator has its own level (`==` 17, `!=` 15, `<` 13, `>` 11, `<=` 9, `>=` 7). `1 < 2 == True` groups as `1 < (2 == True)`.
- Verdict: Real gap.
- Evidence: ran (`t12.roc`). `0.1.0:src/parse/Parser.zig:7561-7563`.

### 18. Same name twice in one pattern

- Docs at 0.1.0: Yes. Not in pattern-matching.md or naming.md.
- Behaviour at 0.1.0: Same. `|(a, a)|` gives "duplicate name in pattern".
- Verdict: Real gap.
- Evidence: ran (`t13.roc`). `0.1.0:src/canonicalize/ModuleEnv.zig:2590`.

### 19. Redundant `return` and trailing `?` warnings

- Docs at 0.1.0: Yes. Neither warning is mentioned.
- Behaviour at 0.1.0: Same. Both warn. A trailing `?` usually comes with a type mismatch error too, and then the exit code is 1. A file whose only problem is a redundant `return` makes `roc check` exit with code 2; a clean file exits 0.
- Verdict: Real gap.
- Evidence: ran (`t13.roc`, `t15.roc`, `Q.roc`, `Q2.roc`). `0.1.0:src/canonicalize/Can.zig:9617` (trailing `?`).

### 20. Byte order mark

- Docs at 0.1.0: Yes. Neither the langref nor the tutorial mentions it.
- Behaviour at 0.1.0: Same. A file starting with a BOM gives "utf-8 byte order mark".
- Verdict: Real gap.
- Evidence: ran (`t14.roc`). `0.1.0:src/parse/AST.zig:254`.

## Top-10 items

### Item 4: calling a function stored in a record field

- Same as row 1: Real gap at 0.1.0. Ran.

### Item 8: a pure function annotated `->` where `=>` is expected

- Docs at 0.1.0: Yes. functions.md "`->` and `=>` in function type annotations" (`0.1.0:docs/langref/functions.md:115-123`) doesn't say a pure function can't be passed where `=>` is expected.
- Behaviour at 0.1.0: Same.
  - Passing `inc : U64 -> U64` to `apply! : (U64 => U64), U64 => U64` gives "type mismatch … This function is pure, but an effectful function is expected."
  - The lambda `|m| inc(m)` passes.
  - An unannotated `inc2 = |n| n + 1` passes.
- Verdict: Real gap.
- Evidence: ran (`E.roc`).

## Other notes

- The live tutorial says doc comments "can include code blocks by adding five spaces after `##`". comments-and-docs.md at 0.1.0 says to use fenced code blocks (three backticks). This conflict was added to DOCS_GAPS.md later ("Code in doc comments").
- The tutorial's `...` uses are partly explained by inline comments (`... # the rest is the same as before`). Others, such as `simplify_fraction = |r| { ... }`, are not. Row 2 holds, but "without explaining it" is true only for some uses. DOCS_GAPS.md now says so.
- The tutorial uses `...` directly inside a type's `.{ }` block twice. 0.1.0 rejects that as an "unexpected associated expression".
