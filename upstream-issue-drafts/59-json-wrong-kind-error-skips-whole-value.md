# Draft: a failed JSON primitive now skips the whole value to name its kind, so custom JSON parsers go quadratic and the interpreter overflows its stack

> **Status 2026-12-26:** partly fixed (upstream `main` `8cff64c759`, from reading). The stack overflow (repro 2) is fixed by PR 14133, merged 2026-12-21, which closed 13918: `skip_json_value` is now a loop. The quadratic time (repro 1) still applies: `json_value_kind` (`src/build/roc/Builtin.roc:357-359`) still skips the whole value. Not run. No issue found for the quadratic time.

> **Upstream or ours:** Upstream. Commit `7be76061a7` ("Report the expected and found kinds for JSON of the wrong shape", PR 13917, merged as `b165e7051f`). Shown with pure upstream compilers, none of our commits.

> **Relevance to our arm32 work:** it explains both roc-openapi changes in the package run at our rebased tip: `roc test package/main.roc` about 5.5 times slower under qemu (dev backend), and a stack overflow under the arm32 interpreter where the old compiler passed all 384 expects.

Not filed. For roc-lang/roc.

| | |
|---|---|
| Still an issue? | Yes on `b165e7051f`, measured. Upstream `main` `24baf3ba40` (2026-12-16) has the same `wrong_kind`, `json_value_kind` and `skip_json_value` (checked by reading; its only JSON change since is whitespace trimming after an empty tag payload). |
| Already upstream? | Related, not the same: open 13918, "`Json.parse` overflows the stack on deeply nested arrays in a skipped field" (`skip_json_array` recurses once per level). That needs a skipped field; since `7be76061a7` every failed primitive skips, so a depth-limited parser that never skips a field overflows too. No issue or PR for the slowdown. `gh issue list`/`gh pr list` for "wrong_kind", "skip_json_value", "json wrong shape slow", "Json parse quadratic", "json error path" (2026-12-17). |
| Fixed on our stack? | No. Not our code. |
| Before filing | Rerun repro 1 on the newest `main`. Take the stack overflow out of the title and text: it is fixed. |

---

**Title:** JSON wrong-kind errors skip the whole remaining value: parsers that try kinds in turn become O(depth × size), and the interpreter overflows its stack

**What happens**

- Since PR 13917, a JSON primitive that fails (`parse_str`, `parse_list_start`, `parse_bool`, `parse_null`, the number parsers, `parse_dict_start`) calls `wrong_kind` / `wrong_number` to build its message (`src/build/roc/Builtin.roc:337`).
- These call `json_value_kind`, which first runs `skip_json_value` over the whole value at the cursor, to check it is well-formed (`Builtin.roc:357-359`):
  ```roc
  json_value_kind = |encoding, raw| {
  	trimmed = json_trim_start(raw)
  	_ = Json.skip_json_value(encoding, JsonState.Input(trimmed))?
  ```
- So a failed primitive costs O(size of the value at the cursor) instead of O(1).
- `skip_json_value` recurses once per nesting level (`skip_json_array`, `Builtin.roc:1163`), so a failed primitive also costs stack in proportion to that value's depth.
- The PR says: "That check runs only after a primitive has already failed, so successful parses do the same work as before." That holds for derived parsers, not for custom `parser_for` parsers.
- A custom parser for a dynamic JSON value cannot peek at the next byte (the state is opaque), so it tries each kind in turn and uses the failure as control flow, as roc-openapi's `JsonValue` does. Each level of an array then pays for a failed `parse_str` that skips everything inside it:
  - a successful parse of a document nested `d` deep is now O(d²);
  - a deep document the parser means to reject at a depth limit now recurses to the document's full depth inside the builtin, and overflows.

**Repro 1, quadratic** (`Tree.roc`, no platform)

```roc
## A JSON array of arrays and strings, parsed the way a custom parser
## for a dynamic JSON value does it: try a string, and if that fails, a list.
Tree := [Leaf(Str), Node(List(Tree))].{
	parser_for = |encoding| |state| parse_tree(encoding, state)
}

parse_tree = |encoding, state|
	match Json.parse_str(encoding, state) {
		Ok({ value, rest }) => Ok({ value: Tree.(Leaf(value)), rest })
		Err(_) =>
			match Json.parse_list_start(encoding, state) {
				Ok(Uncounted(rest)) => parse_items(encoding, rest, [])
				Ok(Counted({ rest, len: _ })) => parse_items(encoding, rest, [])
				Err(err) => Err(err)
			}
	}

parse_items = |encoding, state, items|
	match Json.parse_list_next(encoding, state) {
		Err(err) => Err(err)
		Ok(Done(rest)) => Ok({ value: Tree.(Node(items)), rest })
		Ok(Item(item_state)) =>
			match parse_tree(encoding, item_state) {
				Err(err) => Err(err)
				Ok({ value, rest }) =>
					match Json.parse_list_after_item(encoding, rest) {
						Ok(Continue(next)) => parse_items(encoding, next, items.append(value))
						Ok(Done(after)) => Ok({ value: Tree.(Node(items.append(value))), rest: after })
						Err(err) => Err(err)
					}
			}
	}

nested : U64 -> Str
nested = |depth| Str.repeat("[", depth).concat(Str.repeat("]", depth))

parse_text : Str -> Try(Tree, [InvalidJson(Str)])
parse_text = |text| Json.parse(text)

expect parse_text(nested(4_000)).is_ok()
```

```sh
roc test --opt=dev --no-cache Tree.roc
```

`roc` built with `-Doptimize=ReleaseFast`, x86_64 Linux, reported test time:

| Depth | `64b67d755e` (parent) | `7be76061a7` |
|---|---|---|
| 2,000 | 17 ms | 329 ms |
| 4,000 | 19 ms | 1,203-1,316 ms |
| 8,000 | 22 ms | 5,049 ms |

Each doubling of the depth takes 4 times as long.

**Repro 2, stack overflow** (`Deep.roc`, no platform)

```roc
parse_text : Str -> Try(Str, [InvalidJson(Str)])
parse_text = |text| Json.parse(text)

expect parse_text(Str.repeat("[", 100_000)).is_err()
```

```sh
roc test --opt=interpreter --no-cache Deep.roc
```

- `64b67d755e`: passes.
- `7be76061a7`: `This Roc program overflowed its stack memory.`, exit 134.
- `--opt=dev` passes on both: its native stack is deep enough for 100,000 levels.
- Before, `parse_str` failed at the first `[` without reading further.

**Found in a real package:** roc-openapi (`niclas-ahden/roc-openapi`, commit `09f948b9393b1c3ad026e8ee40fe81fb9bb37384`).

- `roc test --opt=dev --no-cache package/main.roc` (384 expects), ReleaseFast, x86_64:
  - `64b67d755e`: 0.89-0.92 s
  - `7be76061a7`: 21.6 s
  - `b165e7051f`: 20.3-21.5 s
  - `63a78d9de0` (the `main` merge before PR 13917): 0.89-0.90 s
  - `444f83c5ba` (older `main`): 0.88-0.92 s
- Almost all of it is one expect in `package/JsonValue.roc`: `expect parse_str(Str.repeat("[", 100_000)).is_err()`. Its parser stops at depth 2,000, and each of those 2,000 levels now skips the remaining 100,000 brackets: 21 s for that expect alone, 30 ms before.
- Every module that imports `JsonValue` runs that expect, so each takes about 21 s.
- `roc check` and the compile phases are unchanged (`--timings`: the time is all in "Dev Codegen + Execution").
- `roc test --opt=interpreter --no-cache package/main.roc`, ReleaseFast, x86_64:
  - `64b67d755e`: all 384 pass in 25.1 s, peak RSS 165 MiB.
  - `7be76061a7`: `This Roc program overflowed its stack memory.`, exit 134, after 18.3 s, peak RSS 220 MiB.
- The package's own comment on that expect: "A document far too deep fails rather than overflowing the stack."
- A 32-bit ARM build of the compiler (ReleaseSafe, under qemu) shows the same two changes: about 85 s before and 470-556 s after with `--opt=dev`, and a stack overflow with `--opt=interpreter` where the old compiler passes all 384.
- The same 32-bit ARM build with only `7be76061a7` reverted passes all 384 with `--opt=interpreter` (unreverted: stack overflow, exit 134), and passes the `Str.repeat("[", 100_000)` expect alone (unreverted: stack overflow).

**Possible fixes**

1. **Name the kind from the first byte,** without skipping the value: `"` a string, `{` an object, `[` a list, `t`/`f` a boolean, `n` null, `-` or a digit a number.
   - Cost: a malformed value may be named by its kind (`Expected a string, but found a list` for `[1,`), which the PR chose to avoid.
   - Benefit: a failed primitive is O(1) again, and needs no stack.
2. **Keep the check, but make it cheap:** check only the token at the cursor for scalars, and only the opening byte for lists and objects.
   - Cost: the same as 1 for lists and objects; a little more code.
   - Benefit: keeps the full check where it is O(token).
3. **Build the message once, at the top:** fail primitives with a cheap error, and let `Json.parse` classify the value once when it reports a failure.
   - Cost: the error must carry the position; a larger change.
   - Benefit: one skip per failed `Json.parse`, not one per failed primitive.
4. **Make `skip_json_value` iterative** (a depth counter instead of recursion).
   - Fixes the stack overflow here and in 13918, but not the quadratic time.

1 or 2 plus 4 fixes both.

**Test**

- An eval test like repro 1 at depth 4,000 with a time or step budget, and repro 2 under the interpreter.
- Both pass on `64b67d755e` and fail on `7be76061a7`.
