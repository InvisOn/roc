# Part 14 probe: what turning arm32 on needs

- **Now (2026-12-26):** the RFC it fed is `part-14-turn-on-rfc.md`. Part 14
  is implemented and in upstream PR 14096, which is open for review. A record
  of that day, not of today's code.

Draft input for the part 14 RFC. Measured on 2026-12-05 against
`arm32/collections` at `a1b932e888`, in a scratch worktree whose edits are
not kept.

## Method

1. The arm32 build test also references `compileAllProcSpecs`,
   `generateStmt` and `generateLowLevel`.
2. Each unwritten arm32 arm became a stub that returns its arm's type, so
   Zig checks the code after it. (A `@panic` stub hides that code, because
   Zig does not check code after a branch that never returns.)
3. Each SIMD function returns at once on arm32, as D5's error would make it.
4. Rebuild until clean, about 1 minute per round, 21 rounds.
5. Then `isaOfCpuArch` maps `.arm` to `.arm32`, and `zig build roc` builds
   the whole compiler: no errors, 2.2 minutes.

## Findings

1. **Unwritten arms, not SIMD (15):** `compileProcSpec` (8),
   `compileAllProcSpecs`, `compileProcSpecsInOrder`, `codeRefEdges`,
   `emitRelocatableExpectSite`, `generateCAbiCall` (2), and the branch
   island arm in `generateStmt`, which is empty as on x86_64.
2. **`generateCAbiCall`'s result pointer:** the AArch64 `XR` register is
   named under a run-time `if`, so arm32 needs that flag to be false at
   compile time.
3. **8-byte compares in `generateStmt`, not marked by any compile error
   before (10 uses, 4 places):** the two `switch_stmt` compares of a
   branch value, and the masks of `switch_initialized_payload` and
   `decref_if_initialized`. A condition wider than a word needs a pair
   compare, as the reference's `emitSwitchCondCompare` does.
4. **SIMD (D5):** 51 functions call x86_64 or AArch64 emitters that arm32
   lacks (`simdTwoReg`, `movdqaRegReg`, `vexRegRegReg`, and others), or
   use 64-bit widths. D5's error must keep them out of the arm32 build at
   compile time, not only report a program that uses SIMD.
5. **Run-time `unreachable`s that turning arm32 on reaches:**
   `ObjectFileCompiler.compileToPieces`, `composeObject` and
   `crossCompileDispatch` (each `.arm32_aapcs_vfp => unreachable`), the
   `isa.zig` test's `.arm32` arm, and the `compileToObjectFile` comment.
   `builtin_unit.zig`, `snapshot_tool` and the CLI's phase names already
   handle any ISA.
6. **Not probed:** run time. A built compiler would panic in the
   `compileProcSpec` stubs, so linked tests come after those arms.
