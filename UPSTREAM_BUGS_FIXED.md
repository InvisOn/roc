# Upstream bugs fixed as part of the arm32 work

Written 2026-12-21, updated 2026-12-26. Bugs that were in upstream Roc's own code, and that this
work fixed or got fixed.

- Bugs in our own arm32 code are not listed.
- "Upstream" is roc-lang/roc `main` at `8cff64c759`, checked by reading.
- Commits are on the PR's branch, `arm32-ARMv7-A`, at `7b22a23dff`. Their
  hashes change with a rebase; the titles don't.
- Upstream has fixed none of the bugs in section 1 itself yet.
- Numbers don't change, so new entries (15 and up) are out of order.
- Bugs that are still open are in `upstream-issue-drafts/`.

## 1. Fixed in the arm32 PR (upstream PR 14096, open)

### Can go wrong for users

1. **`memset` misreads its fill value on 32-bit Arm**
   - Effect: an optimised `roc` running on 32-bit Arm could build wrong
     programs at `--opt=speed`, for any target. Truncating the Dec -1.75 to
     I64 gave -2668881150727506022.
   - Cause: `src/fast_mem.zig` declares the value as one byte. C passes an
     `int`.
   - Fix: `a47bdbbab0`, "Read memset's fill value as a C int".
2. **`roc run` could call a hosted function that was never linked**
   - Effect: a crash through a null pointer, when a hosted function sits in
     an archive member of its own.
   - Cause: the interpreter's host executable refers to hosted functions
     weakly, and a weak reference never pulls in an archive member.
   - Fix: `c8b886f48f`, "Test hosted call shapes, and root hosted symbols in
     interpreter links". Filed as upstream issue 15004, open.
3. **A cached `roc run` host skipped the check for missing hosted functions**
   - Effect: a second app could reuse a host without a function it calls.
   - Cause: the cache key left out which hosted functions the app calls.
   - Fix: `97f4f1f0f9`, "Key the run host by the hosted functions it roots,
     and tighten the CLI and glue". Issue draft 45.
15. **An aarch64 program with more than about 128 MiB of code could hang or
    crash**, though it built without an error.
    - Cause: the compiler didn't record calls that go through a branch island
      to a linked symbol, so linking could move or drop their stubs.
    - Fix: `bde35fa01b`, "Record calls to island stubs in unit images".
16. **The dev backend could stop with an internal error on a very large
    program**, when a function several MiB long starts with a call to a linked
    symbol.
    - Cause: the branch island for that call was planned too late.
    - Fix: `481494b4e7`, "Place branch islands in time for an excerpt's early
      calls".

### Wrong in the code, but no upstream target shows it today

4. **Vector values could be read from an unwritten stack slot** after a crash
   check or a failed-expect check. No program reaches it today.
   - Fix: `a9bbfeef17`, "Save vector locals before a crash or failed-expect
     branch".
5. **A SIMD multiply guessed its result type** from its operand when the
   layout had none. AGENTS.md forbids such fallbacks.
   - Fix: `a534b3bb8c`, "Treat a SIMD multiply's result kind as an
     invariant".
6. **A vector entrypoint result was stored as an `I128`.** It happened to work
   on 64-bit machines.
   - Fix: `ebfd328317`, "Store a vector entrypoint result as a vector, not an
     i128".
7. **Closures used the compiler's own word size for the frame marker**, not
   the target's.
   - Fix: `6322cab9b4`, "Mark frame callables with the target's frame marker".
8. **The glibc stub wrote `ret` for 32-bit Arm**, which has no such
   instruction. Only `.arm` is fixed. Issue draft 16.
   - Fix: `0016ea9d40`, "Add arm32 targets to the test platforms and roc
     build".
20. **The interpreter shim used thread-local storage**, which the default
    platform doesn't set up. Seen only on arm32, where
    `roc build --opt=interpreter` failed to link an app without a platform.
    - Fix: `65628dee48`, "Keep thread-local storage out of the interpreter
      shim".

### `roc` or its tests on a 32-bit machine

9. **The compiler doesn't compile for 32-bit targets.** Upstream's nightly
   32-bit jobs fail on these `u64` and `usize` mixes.
   - Fix: `211d0c3c69`, "Fix u64 and usize mixes a 32-bit host build
     reaches", `9b55df6beb`, "Compile two unit tests on 32-bit targets", and
     `9c21ce7364`, "Compile the compiler suites' tests on a 32-bit host".
   - The 32-bit Arm build passed on our branch at `6871a5fd30`, an earlier
     commit of the PR.
   - The 32-bit x86 job still fails with our fixes, on a size check in
     `src/lir/LIR.zig`. Issue draft 61.
10. **Compile-time constants were read at the wrong width** on a 32-bit
    machine, which stopped the compiler.
    - Fix: `99b53a4500`, "Read a stored constant's image at the 64-bit
      layout".
11. **The wasm test backend claimed to work on 32-bit machines**, where
    bytebox can't reserve 4 GiB.
    - Fix: `264032e0e3`, "Report the wasm eval backend unavailable on 32-bit
      hosts". Issue draft 07.
12. **Unit tests assumed a 64-bit machine.** Some are fixed and some are
    skipped. Issue draft 47.
    - Fix: `08bbdd6488`, "Let the backend unit tests run on a 32-bit host",
      `cbb36af2ca`, "Pad to the serialized interner's alignment in a
      round-trip test", and `11df9f0da8`, "Let the collections and builtins
      tests run on a 32-bit host".
13. **The `fx` test host used 64-bit layouts** for handles and `Try` results.
    - Fix: `8646651642`, "Read 32-bit handles and Try results correctly in
      the fx test host".
17. **A 32-bit `roc` building for a 64-bit target reserved too little stack
    for a loop's step slot**, so other values were overwritten.
    - Cause: the size came from the compiler's own word size.
    - Fix: `c0ed8768da`, "Size a loop step slot by the target's words in the
      dev backend".
18. **A 32-bit `roc` gave some constants other symbol names** than a 64-bit
    one, for the same program.
    - Cause: `src/check/const_store.zig` hashes two lengths at the compiler's
      own word size.
    - Fix: `c9ec330cf9`, "Hash stored types the same on 32-bit and 64-bit
      hosts".
19. **The eval tests claimed LLVM works in-process on 32-bit machines**, where
    the LLVM backend compiles no Roc code.
    - Fix: `8119d5412f`, "Report LLVM unavailable for in-process eval where it
      cannot compile procedures".

### Found while adding optimised builds

14. **The debugger script's section type can't be assembled for Arm.** `@`
    starts a comment there, so `@progbits` broke `--debug` builds. No upstream
    target shows it, because upstream has no 32-bit Arm target.
    - Not in the arm32 PR any more, which has no optimised arm32 builds. The
      fix, "Spell the gdb script's section type so Arm assembles it", belongs
      to later work on those.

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
  garbage (`212e5a8b53` and `7228933c8b`).
- **Zig assumes 4 KiB pages on 32-bit Arm Linux**, so `roc` aborted on a
  Raspberry Pi 5, whose kernel has 16 KiB pages. The PR sets the page size
  option in every executable (`1abd365278`). Issue draft 57, not filed.
- **bytebox can read outside a wasm memory, and crash:** the `memory.init`
  part is filed as issue 92 of `rdunnington/bytebox`. Our fixes are five
  commits that are not published yet.
