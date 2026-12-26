# Draft: Twenty eval unit tests and 17 wasm backend unit tests assume a 64-bit host

> **Status 2026-12-26:** still applies (upstream `main` `8cff64c759`, from reading): the tests have no host gate, and `src/eval/mod.zig:18` still says wasm is available everywhere. Upstream PR 14096 makes wasm unavailable on 32-bit hosts and skips the 17 wasm backend tests there. It doesn't change the 20 eval tests: its arm32 CI leaves the whole eval unit test suite out (`src/build/arm32_unit.zig`). No issue found.

> **Upstream or ours:** Upstream. The tests are upstream code.

> **Relevance to our arm32 work:** None directly. The tests fail only when the eval unit tests are built to run on a 32-bit host, which nothing does today, CI included (upstream PR 14096's arm32 CI leaves this suite out). The arm32 dev backend is not involved: the failures are in each test's wasm step or in its hard-coded 64-bit layouts. Found while classifying the arm32 eval unit test failures (2026-12-12); the owner chose to note these rather than change upstream's tests in our stack. The 17 wasm backend tests in section 3 were found on 2026-12-15, once the backend unit tests ran on arm32. Our stack skips them on 32-bit hosts.

Not filed. For roc-lang/roc.

| | |
|---|---|
| Still an issue? | Yes (2026-12-12, upstream `main` at `c26ff895f6`, by reading the code: every test named below exists there unchanged in substance). Seen failing on our stack's tip under `qemu-arm-static -cpu cortex-a9`; not run on upstream. |
| Already upstream? | No issue or PR found (searched 2026-12-26). |
| Fixed on our stack? | No, on purpose. The section 3 tests are skipped on 32-bit hosts, not fixed. `WasmCodeGen.zig` and the table encoder are unchanged from upstream `444f83c5ba`. |
| Before filing | Reproduce on upstream with the eval module's unit tests built for a 32-bit target. |

---

**Title:** Some eval and wasm backend unit tests assume a 64-bit host

**What happens**

Built for a 32-bit host (for example `arm-linux-musleabihf`, run under qemu), 20 of the eval module's unit tests fail. So do 17 of the backend module's wasm unit tests. The code they test is not at fault; the tests assume the host is 64-bit.

**1. Tests that run wasm without asking whether the host can (12)**

They fail with `wasm instantiate failed: Uninstantiable64BitLimitsOn32BitArch`. bytebox reserves a wasm module's whole linear memory up front; Roc's wasm modules declare no maximum, so that is wasm32's full 4 GiB, which a 32-bit process cannot hold. Tables hit the same error (see section 3). `eval.backendAvailable(.wasm)` (`src/eval/mod.zig:15-22`) returns true on every hosted build, and these tests run wasm unconditionally.

- `src/eval/test/boxy_dyn_lir_test.zig`, 11 "boxy wasm" tests, among them "boxy wasm: a generic identity over I64 and Str" and "boxy wasm unary argument storage supports caller reuse and deferred calls".
- `src/eval/compile_time_finalization.zig`: "inspected runners consume frozen string slots on every backend".

**2. Tests with a hard-coded 64-bit width or layout (8)**

Each ends on an invariant.

- `src/eval/const_store_writer.zig`, 4 tests ("pointer memoization is scoped to one root", "stores each string's own bytes when strings share an allocation", "stores every NaN as Roc's one NaN", "stores a 20KB scalar list's items once in its image"): they build a `.u64` source program on any host, which the native root export rejects ("an image's source evaluation is not at the host's width").
- `src/eval/frozen_root_transcode.zig`:
  - "distinguishes zero-sized capture contexts of one function": a `.u64` source program, as above.
  - "promotes inline strings when target width shrinks" and "preserves failure flag and message using explicit field offsets": they build inline strings of 16 and 12 bytes; a 32-bit host's inline limit is 11 bytes, so the string constructor's assert fires.
- `src/eval/compile_time_finalization.zig`, "shared frozen erased callables execute on interpreter dev and LLVM": it hand-builds a 28-byte callable payload from `2 * word` and `4 * word` offsets; a 32-bit host's header needs 32 bytes ("static callable omitted its payload header").

**3. Wasm backend unit tests that instantiate modules under bytebox (17)**

The same error, in the backend module's tests. They have no host gate, so they fail the same way on any 32-bit host.

- Memory: their fixtures declare no memory maximum, as above.
- Tables: bytebox runs its page check on table limits too (`instance.zig:1077`, `verifyLimitsAreInstantiable`).
  - With no maximum, that check takes 65536 pages, which is 4 GiB.
  - Table limits count elements, not pages, so this looks like a bytebox bug.
  - Roc's wasm encoder always writes its table with no maximum (`src/backend/wasm/WasmModule.zig:4265`, `0x00 // limits: no max`).
  - So a module with a table fails even when it declares a memory maximum.
- The tests, all in `src/backend/wasm/WasmCodeGen.zig`:
  - 8 "issue 12198: ..." tests and 2 "issue 13020: ..." tests.
  - "a procedure emitted split computes what its direct emission computes".
  - "copies and zero fills of every width write exactly their bytes with bounded code".
  - "issue 12922 aggregate branch storage depends on live values not branch count".
  - "issue 12922 a snapshot survives its owner's next definition across a back edge".
  - "aliases of an immutable record share its bytes, so the frame does not grow with them".
  - "a ref.local of a record that is written again is a copy of the bytes it saw".
  - "issue 12782: 128-bit narrowing try conversions write the discriminant where the result layout keeps it".
- Seen with a memory maximum added to the fixtures: 11 of the 17 pass, and the 6 whose modules have a table still fail. With a table maximum as well, all 17 pass.

**Possible fix**

- Wasm: make `backendAvailable(.wasm)` false where bytebox cannot instantiate Roc's modules (hosted builds with a 32-bit `usize`), and have these tests skip their wasm step when it is false, as they already skip the dev backend on hosts without one.
- Wasm backend tests: skip them where `usize` is narrower than 64 bits, with the reason stated. The wasm they produce does not depend on the host, so 64-bit CI keeps full coverage. Separately, report the table page check to bytebox.
- Layout: build the source programs at the host's width, size inline strings from the host's inline limit, and build the payload from the real header layout, or skip these tests on 32-bit hosts with a stated reason.

**Environment**

Seen on a fork's tip (arm32 dev backend work) with the eval module's unit tests built for `arm-linux-musleabihf` (`-Dcpu=generic+v7a+vfp3+neon`) and run under `qemu-arm-static -cpu cortex-a9`; Zig 0.17.1.
