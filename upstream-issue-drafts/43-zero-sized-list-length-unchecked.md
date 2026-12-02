# Draft: Growing a list of zero-sized items never checks the new length

> **Upstream or ours:** Upstream. Found as N-144 while reading for part 13. Fork PR 23 fixes it.

> **Relevance to our arm32 work:** arm32 needs the same limit as wasm32, 2^31 - 1 (part 13's D3). The dev backend's check must use the target's limit, not the compiler's.

Not filed. For roc-lang/roc. Fix: fork PR 23, branch `fix/zero-sized-list-length` (`44a00c9cf0`), on top of upstream `main` at `5d70fbd339`.

| | |
|---|---|
| Still an issue? | Yes, on upstream `main` at `5d70fbd339` (2026-12-02). The PR description has the reproductions: on wasm32, five operations wrap the length at 2^32. On 64-bit, a count of 2^64 - 1 gives a length of 0 with `--opt=speed`, and crashes the compiler with `--opt=dev` and `--opt=interpreter`. |
| Already upstream? | Not searched yet. |
| Fixed on our reference branch? | No. |
| Before filing | Search upstream's issues and PRs. Decide on the review notes below, and offer PR 23 as the fix rather than filing an issue on its own. |

## Review of fork PR 23 (2026-12-02)

Two reviews, an automated one and a critical reading, found no correctness bugs. Checked:

- The dev, wasm and LLVM checks compare the count with the room left, so they cannot overflow. The dev backend's saturating subtract is right on both x86_64 and aarch64.
- The `Builtin.roc` wrappers pass the real number of items added: `append_sublist` clamps its count to the source, and `append_range_within` adds exactly `count` items.
- `insert`, `repeat` and `join` grow through `list_append_unsafe`, which is now checked. `join` adds its total with `U64` addition, which already crashes on overflow.
- The automated review's one finding, `self.builder orelse return error.CompilationFailed` in the LLVM append path, is not new. It replaces a `builderAndWip()` call that returns the same error, and the line already appears 117 times in `MonoLlvmCodeGen.zig`. The file-wide pattern is draft 44.

Nothing was built or run for the review.

Things to raise, all minor:

1. **The dev backend's limit comes from the compiler's machine.** `emitZstGrowLen` loads `RocList.max_zero_sized_capacity`, which is `maxInt(usize) >> 1` on the machine the compiler runs on. The dev backend's targets are all 64-bit (`target_ptr_size = 8`), so on a 32-bit compiler the limit would be 2^31 - 1 for a 64-bit target. The LLVM backend derives it from the target instead (`maxZstCapacity()`). The PR copies the existing `emitBoundZstCapacity` (`LirCodeGen.zig:15744` on `5d70fbd339`), so this is not new. Both sites are added to draft 07.
2. **The crash message talks about allocating.** "Attempted to allocate a collection larger than the platform address space" is a little odd for a list that allocates nothing. Using the existing message is consistent, and the PR description argues for it.
3. **A deliberate behaviour change.** On 64-bit, the longest such list goes from 2^64 - 1 to 2^63 - 1, so a length of 2^63 now crashes. It is right, because a capacity word cannot hold that length, but reviewers should sign off on it.
4. **One register more than needed.** `emitZstListOneLonger` loads the constant 1 into a register. A form of the check that takes an immediate would save one. Trivial.
