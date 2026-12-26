# Part 14 review: commit 1, "Refuse arm32 programs that use SIMD or outgrow its branches"

- **Now (2026-12-26):** every recommended fix was taken (see the Outcome in
  `part-14-turn-on-rfc.md`). Part 14 is in upstream PR 14096, which is open
  for review. The SIMD refusal it reviews was removed by part
  18. The whole-program size checks it reviews are gone too: far calls now
  go through veneers in branch islands (design.md "arm32 Limits").

Commit: `a1d8dd39f9` (parent `a1b932e888`). Line numbers are at that commit.

Read with: the commit message, design.md "arm32 Limits", AGENTS.md, and D1, D2
and the Testing section of `part-14-turn-on-rfc.md`.

## Findings

### 1. Entrypoint wrappers are emitted after the size checks, and their calls are patched at once

- **Severity:** important. The bug is real, but only a program near 32 MiB can hit it.
- **Where:**
  - `src/backend/dev/ObjectFileCompiler.zig:744`: the whole-program check sums `canonical.set.excerpts`.
  - `ObjectFileCompiler.zig:933`: after that, `final.generateEntrypointWrapper` appends each wrapper after the assembled excerpts.
  - `ObjectFileCompiler.zig:1554`: the unit-pieces path generates wrappers into `codegen` after `NativeProcCompiler.run` has returned.
  - `src/backend/dev/NativeProcCompiler.zig:567`: the size check that runs inside `run`.
  - `src/backend/dev/LirCodeGen.zig:25776` and `LirCodeGen.zig:13807`: the wrapper calls its procedure with `callCompiledOffsetWithArgInfos`, which reaches `emitCallToOffset` and `emitDirectCall`. That emits a BL to an offset already placed, so `branchOffset` runs right away.
  - design.md line 31253 and the commit message: both say "add no code after them".
- **What is wrong:** in `compileToObjectFile`, the kept excerpts are not the whole code. The entrypoint wrappers come after them, and so do any helpers the wrappers pull in. Each wrapper makes a backward BL to its procedure. `checkArm32Program` never counts the wrappers. The same gap exists in a unit's own compile: `run` checks `currentOffset()` before `compilePiecesWithCodeGen` adds the wrappers. Composition is exact, because there the wrappers are `.entrypoint` excerpts and are summed.
- **Failure scenario:** a `--specialization-strategy=lss` arm32 build keeps code that adds up to `code_limit - 8`. `arrange` places the entry procedure near offset 0. The wrapper then starts at about `code_limit - 8`, and its BL sits a few dozen bytes later, more than 32 MiB from its target. `branchOffset` reports an invariant: a panic in debug builds, undefined behaviour in release builds. The program should have been refused with `CodeTooLarge`. The same thing happens when a unit's procedures fill the buffer up to the limit.
- **Suggested fix:**
  - Make the checked size include every byte placed before any call to placed code is patched.
  - For `compileToObjectFile`, the simplest exact fix is to generate the wrappers in the first code generator, as the pieces path already does. They then become `.entrypoint` excerpts, and `retainReachable`, `arrange` and the sum all include them.
  - For the unit compile, the check must cover the wrappers too. One way: make the wrappers' calls symbolic references that `resolveAssembledSymbolicRefs` patches, then run the size check once, just before that resolution, after the wrappers are emitted.
  - Either way, correct design.md and the commit message where they say no code follows the excerpts.
- **Confidence:** high on the mechanism. I traced the wrapper call down to `branchOffset`. Low that any real program hits it today.

### 2. A capture-all whole-program compile skips the size check too

- **Severity:** minor.
- **Where:** `ObjectFileCompiler.zig:744` (`if (reachable) |_| try checkArm32Program(...)`).
- **What is wrong:** skipping the SIMD refusal when every procedure is captured makes sense. The size limit is different: it has nothing to do with reachability. When `final` assembles every staged excerpt, it patches calls between them, so too much code is just as unpatchable. `run` checks the first buffer, but not the message pool runs that `codegen.finishImage()` adds after that check (line 658). In `final`, `arrange` can then place those runs between procedures, and the wrappers come after everything (finding 1). So in capture-all mode, nothing checks the size of the code that `final` patches.
- **Failure scenario:** an arm32 compiler built with `initForExcerpts` (today only tests: `ObjectFileCompiler.zig:2048` and `2182`, `ctfe_code_identity_test.zig:394`, `native_artifact_parallel_test.zig:360`) gets a program just under the limit that has messages. It hits the `branchOffset` invariant instead of returning `CodeTooLarge`.
- **Suggested fix:** split `checkArm32Program` into a SIMD part and a size part. Run the size part on every arm32 path, and skip only the SIMD part when `reachable == null`.
- **Confidence:** high that the check is skipped. The real exposure is test-only today.

### 3. Composition with `roots == null` refuses SIMD, unlike a capture-all compile

- **Severity:** minor.
- **Where:** `ObjectFileCompiler.zig:1706`. `Composition.compose` gets `.every_proc = options.roots == null`.
- **What is wrong:** the commit message says "a library unit's pieces refuse nothing", and `compileToObjectFile` skips the SIMD refusal when it keeps every procedure. `composeWithCodeGen` refuses even when every procedure is a root, such as a library unit image (`buildUnitImage(.every_procedure)`). The arm32 Builtin unit keeps the SIMD procedures, so such a composition would always be refused.
- **Failure scenario:** none today. `buildUnitImage` asserts x86_64 or aarch64, and the only other `roots = null` caller is a test (`ObjectFileCompiler.zig:2108`, on x64). If any later part gives arm32 unit images (the RFC's D1 "Later parts" mentions this), every library image would fail with `UnsupportedSimd`.
- **Suggested fix:** skip the SIMD part when `options.roots == null`, as with capture-all. Or, if every arm32 composition is meant to refuse, say so in design.md and in the commit message. The size part should still run (see finding 2).
- **Confidence:** high on the inconsistency. No current failure.

### 4. The commit describes a trap that only arrives in the next commit

- **Severity:** minor.
- **Where:**
  - design.md line 31233: "The driver compiles each one to a trap instead of its body".
  - `src/backend/dev/CodeExcerpt.zig:255`: "its code is a trap".
  - `LirCodeGen.zig:782`: the field doc.
  - `LirCodeGen.zig:7163`: the `unreachable` reason, "vector_procs makes arm32 compile every procedure with a SIMD operation to a trap".
  - `ObjectFileCompiler.zig:166`: "compiles to traps".
- **What is wrong:** at `a1d8dd39f9`, `procHoldsVector` is read only by `extractPrepared`, for the mark. Nothing compiles a marked procedure to a trap. That comes in `3e9e88863d`, "Compile whole procedures for arm32". So at this commit the reason on the `unreachable` in `generateSimd` is false. It causes no harm yet, because `abiOfOrNull` gives no target the arm32 ABI (`ObjectFileCompiler.zig:390`, `420`, `1968`). But a reviewer reading this commit alone finds a guard whose stated reason does not exist.
- **Failure scenario:** someone cherry-picks or bisects to this commit with arm32 dispatch turned on. A procedure with a SIMD operation then compiles its body and reaches the `unreachable`.
- **Suggested fix:** move the trap (the `procHoldsVector` branch in `compileProcSpec`) into this commit, or reword these comments so they name the next commit's behaviour as still to come. Moving the trap is cleaner, since the guard and its reason would land together.
- **Confidence:** high.

### 5. Extracting again from an assembled image drops `holds_vector` for spliced procedures

- **Severity:** minor (it is also a question).
- **Where:** `CodeExcerpt.zig:1529`. A `.spliced_proc` region gets `holds_vector = false`, while lines 1509 to 1512 carry its `loc` and `name` through `assembledProcSource`.
- **What is wrong:** an excerpt placed from another set keeps its source name, but not its mark. In `compileToObjectFile`, any procedure missing from `procs_by_identity` (linked procedures and static initializers) is assembled as `.spliced_proc`. Excerpt capture (`ObjectFileCompiler.zig` around line 1010) and `verifyRoundTrip` extract again from `final`, so those excerpts come back unmarked. In a composition's `final`, every procedure is spliced.
- **Failure scenario:** no consumer today relies on a re-extracted mark: captured excerpts are only inspected by tests, and a composition's `final` is never extracted again. A future path that turns an assembled image back into pieces would silently lose the refusal.
- **Suggested fix:** carry the mark the same way as `loc` and `name`, through `assembledProcSource`. Or write down that only the first extraction carries it.
- **Confidence:** medium. The mechanism is certain, but its effect is only latent.

### 6. The tests cover the pure helpers but none of the new paths

- **Severity:** minor.
- **Where:**
  - `ObjectFileCompiler.zig:2252`: the only refusal test, which calls `checkArm32Program` directly.
  - `src/backend/dev/vector_procs.zig:670`.
  - `NativeProcCompiler.zig:567`.
- **What is wrong:**
  - Nothing tests that `NativeProcCompiler.run` returns `CodeTooLarge`.
  - Nothing tests that `extractPrepared` sets the mark from `vector_procs`.
  - Nothing tests that `composeObject` or `compileToObjectFile` return either error.
  - The RFC's Testing section asks for "a program returning a vector gets D1's error; an oversized object gets D2's".
  - The `vector_procs` test names closure captures in its doc but has no closure case, and it has no list case (which should not count).
  - The size test allocates 33.5 MiB, but the function only reads `.len`.
- **Failure scenario:** a later change could drop the `try` on one of the two `checkArm32Program` calls, or stop setting `vector_procs` on a lane, and every test would still pass.
- **Suggested fix:**
  - Add a closure-capture case and a list case to the `vector_procs` test.
  - Add a `run` test on the arm32 code generator that goes over the limit.
  - Add the two end-to-end error tests when arm32 dispatch turns on, and say in this commit's message that they come then. They cannot run before that, because `abiOfOrNull` refuses arm32.
- **Confidence:** high.

## Checked and found correct

- **The limit:** a branch at `S - 4` back to 0 spans `S + 4` bytes from PC + 8, and the reach is -32 MiB, so `S <= 32 MiB - 4`. The forward case is never the binding one. The test's `limit - 8 + 8` passes, and `+ 12` fails.
- **No padding:** `appendAssembledRegion` adds none on arm32. arm32's `finishImage` adds only the message pool, which is reached by movw/movt, not by a branch.
- **The mark survives copying:** `retainReachable`, `copyExcerpts`, `arrange` and `Composition` all copy each excerpt from its source (`excerpt = source`), so `holds_vector` survives into `canonical.set`.
- **UnitPieces format 9:** the mark byte follows only a `.proc` identity. The decoder accepts only 0 or 1 and otherwise returns `MalformedPieces`. A switch on a byte value with an `else` arm is allowed. The format version was bumped. The round-trip test covers true, false and a corrupt mark.
- **Memory:** `findVectorProcs` is `try`'d before its `defer deinit`. `deinit` on the empty bit set used off arm32 is safe (`resize` to 0). `vector_procs.find` has an `errdefer` for its result. The memo is freed.
- **Error sets:**
  - `RunError(CG)` is a switch over the ISAs with no `else`.
  - Off arm32, the `try` on `NativeProcCompiler.run` still gives only `OutOfMemory`, which `CompilationError` already contains.
  - The host-only callers of `run` (eval, inspected) are unchanged.
  - `retained` has an `errdefer`, so returning `CodeTooLarge` leaks nothing.
- **Code generator lanes:** they copy `vector_procs` from their source, and it is on the list of fields a lane keeps. `final` and `fresh` in `compileWithCodeGen` both set it, so `procHoldsVector`'s `orelse unreachable` holds on every arm32 code generator that extracts excerpts.
- **Bit set indexing:** the bit set is indexed by `@backingInt(proc_id)` over the same `proc_specs` that `extractPrepared` indexes.
- **`vector_procs.find`:**
  - Its switches list every layout tag with no `else`, and its `unreachable` has a same-line reason.
  - Recursion ends, because recursive layouts go through `box` or `list`, which return false.
  - `frame_locals` is documented as the complete local inventory.
- **`generateSimd`:** its comptime guard keeps every SIMD function out of the arm32 build, and the arm32 build test now references `generateLowLevel`.
- **CLI messages:**
  - All three program paths use `logProgramObjectFailure`: composition, root pieces and the whole-program compile.
  - `boxy_unit` reports `CodeTooLarge` for each module.
  - `compileToPieces` never returns `UnsupportedSimd`, so its generic arm is right.
  - The only other `compileToPieces` callers build unit images, which arm32 does not have.
- **AGENTS.md:** no fallback, heuristic or new environment variable was added. Compiler invariants use `unreachable` or `invariant`, and user-facing limits are returned as errors. The backend's reference counting is untouched.
