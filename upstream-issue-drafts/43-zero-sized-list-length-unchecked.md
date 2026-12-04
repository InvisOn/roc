# Draft: Growing a list of zero-sized items never checks the new length

> **Upstream or ours:** Upstream. Found as N-144 while reading for part 13. Filed upstream as issue 13648. Fork PR 23, the proposed fix, is closed.

> **Relevance to our arm32 work:** arm32 needs the same limit as wasm32, 2^31 - 1. Part 13's D3 keeps upstream's unchecked growth on arm32 until issue 13648 is fixed. Its capacity bound already takes the target's limit, not the compiler's.

Filed as issue 13648, for roc-lang/roc. Fork PR 23 (branch `fix/zero-sized-list-length`, `44a00c9cf0` and `f10a0359de`, on top of upstream `main` at `5d70fbd339`) is closed. Its branch stays as a reference fix.

| | |
|---|---|
| Still an issue? | Yes, on upstream `main` at `5d70fbd339` (2026-12-02). The PR description has the reproductions: on wasm32, five operations wrap the length at 2^32. On 64-bit, a count of 2^64 - 1 gives a length of 0 with `--opt=speed`, and crashes the compiler with `--opt=dev` and `--opt=interpreter`. |
| Already upstream? | Yes: issue 13648, which we filed. |
| Fixed on our reference branch? | No. |
| Before filing | Filed. If upstream asks for a fix, offer PR 23's branch, with the review notes below. |

## Review of fork PR 23 (2026-12-02)

Two reviews, an automated one and a critical reading, found no correctness bugs. Checked:

- The dev, wasm and LLVM checks compare the count with the room left, so they cannot overflow. The dev backend's saturating subtract is right on both x86_64 and aarch64.
- The `Builtin.roc` wrappers pass the real number of items added: `append_sublist` clamps its count to the source, and `append_range_within` adds exactly `count` items.
- `insert`, `repeat` and `join` grow through `list_append_unsafe`, which is now checked. `join` adds its total with `U64` addition, which already crashes on overflow.
- The automated review's one finding, `self.builder orelse return error.CompilationFailed` in the LLVM append path, is not new. It replaces a `builderAndWip()` call that returns the same error, and the line already appears 117 times in `MonoLlvmCodeGen.zig`. The file-wide pattern is draft 44.

Nothing was built or run for the review.

Things to raise, all minor:

1. **The crash message talks about allocating.** "Attempted to allocate a collection larger than the platform address space" is a little odd for a list that allocates nothing. Using the existing message is consistent, and the PR description argues for it.
2. **A deliberate behaviour change.** On 64-bit, the longest such list goes from 2^64 - 1 to 2^63 - 1, so a length of 2^63 now crashes. It is right, because a capacity word cannot hold that length, but reviewers should sign off on it.
