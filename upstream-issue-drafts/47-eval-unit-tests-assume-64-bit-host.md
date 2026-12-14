# Draft: Twenty eval unit tests assume a 64-bit host

> **Upstream or ours:** Upstream. The tests are upstream code.

> **Relevance to our arm32 work:** None directly. The tests fail only when the eval unit tests are built to run on a 32-bit host, which nothing does today, CI included. The arm32 dev backend is not involved: the failures are in each test's wasm step or in its hard-coded 64-bit layouts. Found while classifying the arm32 eval unit test failures (2026-12-12); the owner chose to note these rather than change upstream's tests in our stack.

Not filed. For roc-lang/roc.

| | |
|---|---|
| Still an issue? | Yes (2026-12-12, upstream `main` at `c26ff895f6`, by reading the code: every test named below exists there unchanged in substance). Seen failing on our stack's tip under `qemu-arm-static -cpu cortex-a9`; not run on upstream. |
| Already upstream? | Not searched yet. |
| Fixed on our stack? | No, on purpose. |
| Before filing | Search issues and PRs; reproduce on upstream with the eval module's unit tests built for a 32-bit target. |

---

**Title:** Some eval unit tests assume a 64-bit host

**What happens**

Built for a 32-bit host (for example `arm-linux-musleabihf`, run under qemu), 20 of the eval module's unit tests fail. The code they test is not at fault; the tests assume the host is 64-bit.

**1. Tests that run wasm without asking whether the host can (12)**

They fail with `wasm instantiate failed: Uninstantiable64BitLimitsOn32BitArch`. bytebox reserves a wasm module's whole linear memory up front; Roc's wasm modules declare no maximum, so that is wasm32's full 4 GiB, which a 32-bit process cannot hold. `eval.backendAvailable(.wasm)` (`src/eval/mod.zig:15-22`) returns true on every hosted build, and these tests run wasm unconditionally.

- `src/eval/test/boxy_dyn_lir_test.zig`, 11 "boxy wasm" tests, among them "boxy wasm: a generic identity over I64 and Str" and "boxy wasm unary argument storage supports caller reuse and deferred calls".
- `src/eval/compile_time_finalization.zig`: "inspected runners consume frozen string slots on every backend".

**2. Tests with a hard-coded 64-bit width or layout (8)**

Each ends on an invariant.

- `src/eval/const_store_writer.zig`, 4 tests ("pointer memoization is scoped to one root", "stores each string's own bytes when strings share an allocation", "stores every NaN as Roc's one NaN", "stores a 20KB scalar list's items once in its image"): they build a `.u64` source program on any host, which the native root export rejects ("an image's source evaluation is not at the host's width").
- `src/eval/frozen_root_transcode.zig`:
  - "distinguishes zero-sized capture contexts of one function": a `.u64` source program, as above.
  - "promotes inline strings when target width shrinks" and "preserves failure flag and message using explicit field offsets": they build inline strings of 16 and 12 bytes; a 32-bit host's inline limit is 11 bytes, so the string constructor's assert fires.
- `src/eval/compile_time_finalization.zig`, "shared frozen erased callables execute on interpreter dev and LLVM": it hand-builds a 28-byte callable payload from `2 * word` and `4 * word` offsets; a 32-bit host's header needs 32 bytes ("static callable omitted its payload header").

**Possible fix**

- Wasm: make `backendAvailable(.wasm)` false where bytebox cannot instantiate Roc's modules (hosted builds with a 32-bit `usize`), and have these tests skip their wasm step when it is false, as they already skip the dev backend on hosts without one.
- Layout: build the source programs at the host's width, size inline strings from the host's inline limit, and build the payload from the real header layout, or skip these tests on 32-bit hosts with a stated reason.

**Environment**

Seen on a fork's tip (arm32 dev backend work) with the eval module's unit tests built for `arm-linux-musleabihf` (`-Dcpu=generic+v7a+vfp3+neon`) and run under `qemu-arm-static -cpu cortex-a9`; Zig 0.17.1.
