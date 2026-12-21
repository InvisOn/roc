# Upstream bugs fixed as part of the arm32 work

Written 2026-12-21. Bugs that were in upstream Roc's own code, and that this
work fixed or got fixed.

- Bugs in our own arm32 code are not listed.
- "Upstream" is roc-lang/roc `main` at `b047e3cb4b`, checked by reading.
- Commits are on `arm32-ARMv7-A-rebased6`. Their hashes change with a rebase;
  the titles don't.
- Bugs that are still open are in `upstream-issue-drafts/`.

## 1. Fixed in the arm32 PR (upstream draft PR 14096)

Items marked **round 6** are not in the pushed branch yet.

### Can go wrong for users

1. **`memset` misreads its fill value on 32-bit Arm** (round 6)
   - Effect: an optimised `roc` running on 32-bit Arm could build wrong
     programs at `--opt=speed`, for any target. Truncating the Dec -1.75 to
     I64 gave -2668881150727506022.
   - Cause: `src/fast_mem.zig` declares the value as one byte. C passes an
     `int`.
   - Fix: `edd0837f89`, "Read memset's fill value as a C int".
2. **`roc run` could call a hosted function that was never linked**
   - Effect: a crash through a null pointer, when a hosted function sits in
     an archive member of its own.
   - Cause: the interpreter's host executable refers to hosted functions
     weakly, and a weak reference never pulls in an archive member.
   - Fix: `06c47c294b`, "Test hosted call shapes, and root hosted symbols in
     interpreter links".
3. **A cached `roc run` host skipped the check for missing hosted functions**
   - Effect: a second app could reuse a host without a function it calls.
   - Cause: the cache key left out which hosted functions the app calls.
   - Fix: `fd0b36def4`, "Key the run host by the hosted functions it roots,
     and tighten the CLI and glue". Issue draft 45.

### Wrong in the code, but no upstream target shows it today

4. **Vector values could be read from an unwritten stack slot** after a crash
   check or a failed-expect check. No program reaches it today.
   - Fix: `b643da2f05`, "Save vector locals before a crash or failed-expect
     branch".
5. **A SIMD multiply guessed its result type** from its operand when the
   layout had none. AGENTS.md forbids such fallbacks.
   - Fix: `a9fc806404`, "Treat a SIMD multiply's result kind as an
     invariant".
6. **A vector entrypoint result was stored as an `I128`.** It happened to work
   on 64-bit machines.
   - Fix: `6c16c8249f`, "Store a vector entrypoint result as a vector, not an
     i128".
7. **Closures used the compiler's own word size for the frame marker**, not
   the target's.
   - Fix: `1c7da668c0`, "Mark frame callables with the target's frame marker".
8. **The glibc stub wrote `ret` for 32-bit Arm**, which has no such
   instruction. Only `.arm` is fixed. Issue draft 16.
   - Fix: `332986c48c`, "Add arm32 targets to the test platforms and roc
     build".

### `roc` or its tests on a 32-bit machine

9. **The compiler doesn't compile for 32-bit targets.** Upstream's nightly
   32-bit jobs fail on these `u64` and `usize` mixes.
   - Fix: `ef8f9850ca`, "Fix u64 and usize mixes a 32-bit host build
     reaches", and `419db13686`, "Compile two unit tests on 32-bit targets"
     (round 6).
   - On our branch, everything in the 32-bit Arm job now compiles with
     `-Dno-bin`, which skips linking. The full job and the 32-bit x86 one
     have not run yet.
10. **Compile-time constants were read at the wrong width** on a 32-bit
    machine, which stopped the compiler.
    - Fix: `76ee4ebd31`, "Read a stored constant's image at the 64-bit
      layout".
11. **The wasm test backend claimed to work on 32-bit machines**, where
    bytebox can't reserve 4 GiB.
    - Fix: `be80624437`, "Report the wasm eval backend unavailable on 32-bit
      hosts". Issue draft 07.
12. **Unit tests assumed a 64-bit machine.** Some are fixed and some are
    skipped. Issue draft 47.
    - Fix: `32578c3492`, "Let the backend unit tests run on a 32-bit host",
      and `37922216ef`, "Pad to the serialized interner's alignment in a
      round-trip test".
13. **The `fx` test host used 64-bit layouts** for handles and `Try` results.
    - Fix: `2668ac7ae7`, "Read 32-bit handles and Try results correctly in
      the fx test host".

### Found while adding optimised builds

14. **The debugger script's section type can't be assembled for Arm.** `@`
    starts a comment there, so `@progbits` broke `--debug` builds. No upstream
    target shows it, because upstream has no 32-bit Arm target.
    - Fix: `8f580506a9`, "Spell the gdb script's section type so Arm assembles
      it" (round 6).

## 2. Fixed upstream by others, after we reported them

All were filed by us and are closed as completed.

- 11995: default-platform glibc programs built with `--opt=dev` crash at
  startup
- 12176: an LSP test depends on the contents of `/tmp`
- 12179: a syntax error makes `roc check` check a nearby `main.roc` instead
- 12197: segfault in `fuzz-build`
- 12198: wasm `List.sublist` cuts a `U64` start index to 32 bits
- 12199: the snapshot tool hashes programs that failed to type-check
- 12200: a passing backend test shows up as a failed command
- 12201: `run-check-git-lints` pads a file name with NUL bytes
- 12202: no prerequisite list says a MiniCI step needs Node.js
- 12207: the fuzzing guide's install command no longer works
- 12479: relocation patching guesses the instruction set from the code bytes
- 12480: a loaded LIR image has no recursive-graph keys
- 12483: extra shifts before storing a single byte
- 12500: the deep "curried lambdas" test needs three times the memory
- 12520: the nested procedure path pool grows quadratically
- 12531: `dev_object` snapshot hashes depend on the compiler build
- 12532: `list_get_unsafe` cuts an `I128` or `Dec` index to 64 bits
- 13648: list length wraps and crashes the compiler

## 3. Found by us, fixed upstream before we filed them

- 03, instruction cache not flushed before running new code: PR 13277
- 38, erased callables laid out with the compiler's word size: PR 12932
- 42, a segfault on aarch64 Linux with 16 KiB pages: PR 13739
- 49, the ARC checker's false alarm on a codec helper: PR 14034
- 54, a float just below 0.5 rounds up: PR 13906
- 56, a wrong sign in the signed `mod_by` docs: PR 13883
- 21, 22, 28, 34 and 37: PR 12557

The numbers are issue drafts. The deleted ones are in this branch's history,
the last six in commit `57daaee73c`.

## 4. Fixed on the fork only, not in the arm32 PR

- **Stale line numbers in the type-checker pattern check:** fork PR 5, open,
  out of date. Issue draft 26.
- **`dev_object` snapshots hide real code-generation errors:** fork PR 7,
  open. Issue draft 02.
- **A relocation's size follows the compiler's machine, not the target:** fork
  PR 3, closed. Issue draft 12.

## 5. Not Roc

- **Zig passes some structs wrongly on 32-bit Arm:** reported by us as Zig
  issue 37018. The Zig glue now refuses such functions instead of passing
  garbage (`fbb7f040bf`, round 6).
- **bytebox can read outside a wasm memory, and crash:** five commits on our
  local branch `32-bit-hosts`. Not published yet.
