# Review: Compile whole procedures for arm32

- **Now (2026-12-26):** every recommended fix was taken (see the Outcome in
  `part-14-turn-on-rfc.md`). Part 14 is in upstream PR 14096, which is open
  for review. A record of that review, not of today's code.

Commit: `3e9e88863d` (parent `a1d8dd39f9`)

Line numbers are for files at `3e9e88863d`.

I found no wrong encodings, no flag clobbering, no register leaks and no
change to x86_64 or aarch64 output. The findings are about project rules,
dead code, comments and tests.

## Findings

### 1. New code compares `isa` with `==` and `!=`

- **Severity:** minor (breaks a design.md rule)
- **Where:** `src/backend/dev/LirCodeGen.zig:17066`, `:17095`
  (`if (comptime isa != .arm32) unreachable;`) and `:17108`
  (`comptime std.debug.assert(isa == .arm32);`).
- **What is wrong:** design.md, "Dev Backend Instruction Sets", says:
  "The driver never compares `isa` with `==` or `!=`". Every
  instruction-set choice must be an exhaustive `switch (isa)`. No lint
  catches this (`ci/zig_lints.zig` does not check it). The parent branch
  already has 5 sites like this (`arm32FrameLocals`, `emitArm32Prologue`,
  `emitArm32TailExit`, `procHoldsVector`, line 7163). This commit adds 3
  more.
- **Failure scenario:** a strict upstream reviewer cites design.md and
  asks for the change. No wrong code results today.
- **Suggested fix:** in the `.pair` arms, write
  `switch (isa) { .arm32 => {...}, .aarch64, .x86_64 => unreachable, // loadCondOperand gives a pair only on a 4-byte word }`.
  In `emitMaskedWordCompare`, use the same exhaustive switch, or fold it
  into the `.pair` arm's `.arm32` branch. Fixing the 5 older sites in the
  same series would keep the rule consistent.
- **Confidence:** high that it breaks the written rule. Medium that a
  reviewer would block on it, since the branch already does it elsewhere.

### 2. The arm32 unit-image reference kinds and the format bump cannot be reached

- **Severity:** question
- **Where:** `src/backend/dev/UnitImage.zig:43` (format 9 to 10),
  `:207-212` (`arm32_branch24`, `arm32_pc_sequence`), the `applyRef` arms,
  and `src/backend/dev/LirCodeGen.zig` `codeRefEdges` arm32 arm.
- **What is wrong:** no arm32 unit image can be built.
  `ObjectFileCompiler.buildUnitImage` asserts the target is x86_64 or
  aarch64 (`ObjectFileCompiler.zig:449`). The unit-image ELF reader
  rejects any machine other than `EM_X86_64` and `EM_AARCH64`
  (`UnitImage.zig:1868`). So the new kinds have no producer, and
  `patch_link` never sees them. The format bump still invalidates every
  cached x86_64 and aarch64 unit image, with no change in what they
  contain.
- **Failure scenario:** none at run time. A reviewer asks why the format
  changes for code that no path reaches, and whether the kinds will match
  the arm32 ELF reader once it exists (that reader would have to map
  `R_ARM_CALL`/`R_ARM_JUMP24` and `R_ARM_MOVW_PREL_NC`/`R_ARM_MOVT_PREL` to
  these kinds, and nothing tests that yet).
- **Suggested fix:** the `codeRefEdges` arm only has to compile, because
  `composeWithCodeGen` calls it behind a run-time `options.unit_image`.
  Two choices:
  - Cost of keeping the kinds: a format bump now and dead code until arm32
    images exist. Benefit: the patching is written and tested.
  - Cost of `.arm32 => unreachable, // unit images are built only for x86_64 and aarch64 (buildUnitImage)`
    and moving the kinds and the bump to the part that adds arm32 unit
    images: that later part carries them. Benefit: no cache invalidation
    and no dead code.

  Recommendation: the second, or keep the kinds and say in the commit
  message that they are for a later part.
- **Confidence:** high on the facts. Whether to keep the kinds is a
  judgment call.

### 3. `CondOperand` took over `emitJumpIfNotEqual`'s doc comment

- **Severity:** minor
- **Where:** `src/backend/dev/LirCodeGen.zig:17017-17040`
- **What is wrong:** `CondOperand` and the three helpers were inserted
  between `emitJumpIfNotEqual`'s 17-line `///` block ("Emit jump if not
  equal ... RETURNS: The patch location ...") and the function. The block
  now runs straight into `CondOperand`'s own `///` lines, so Zig treats it
  as one doc comment on `CondOperand`, and `emitJumpIfNotEqual`
  (line 17114) has none.
- **Failure scenario:** generated docs and editor hovers show the
  branch-patching text on `CondOperand`. A reviewer reading the diff sees
  a doc block that ends in the middle of another one.
- **Suggested fix:** insert the new declarations above the
  "Emit jump if not equal" block, or move that block down to sit directly
  above `fn emitJumpIfNotEqual`.
- **Confidence:** high.

### 4. The masked compare always tests the low word, unlike its doc comment and the commit message

- **Severity:** minor
- **Where:** `src/backend/dev/LirCodeGen.zig:17078-17081` (doc comment),
  `:17097` (low-word call). The commit message also says "tests only the
  words its mask reaches".
- **What is wrong:** the comment says "In a pair, a word whose part of
  the mask is zero is not tested". The code skips only the high word. With
  a mask such as `0x1_0000_0000`, it still emits MOV, MOV #0, AND, CMP for
  the low word. That compares 0 with 0 and always sets `eq`, so the result
  is correct, but 4 instructions are wasted and the comment is wrong.
- **Failure scenario:** no wrong code. A reader trusts the comment, or a
  later change "fixes" the code to match the comment but leaves the high
  compare as CMPEQ after a skipped low compare. CMPEQ would then read
  stale flags.
- **Suggested fix:** either correct the comment and commit message ("a
  high word whose part of the mask is zero is not tested"), or skip the
  low word when its mask is zero and give the high compare `.al` in that
  case. RFC D3 only asks for the high-half shortcut, so correcting the
  comment is enough.
- **Confidence:** high.

### 5. No test of the arm32 C ABI split argument or the indirect result

- **Severity:** important (test coverage of new ABI behaviour)
- **Where:** `src/backend/dev/LirCodeGen.zig:16812-16854` (sret and
  `.split` arms). The only test reference is `_ = &CG.generateCAbiCall;`
  at `:27710`, which only checks that it compiles.
- **What is wrong:** this commit is the first to run `generateCAbiCall` on
  arm32: the sret pointer in r0, the split value, and the `.registers` and
  `.stack_value` arms with AAPCS32 indices. No test checks any bytes. The
  code looks right to me: the lowering reserves r0 for an indirect result
  (`call.zig:651`), `setReturnByPointer` takes index 0 first, the register
  pieces use their own offsets, and the stack part is copied from
  `slot_off + value_offset` for `stack.size` bytes without reading past the
  value. But a regression in any of these would pass every test.
- **Failure scenario:** a change that copies the stack part from
  `slot_off` instead of `slot_off + split.value_offset` passes the suite.
  A hosted function taking a 5-word struct after one integer argument then
  gets its first two words twice and loses its last two.
- **Suggested fix:** add byte tests like the existing arm32 ones:
  - A hosted call with `(U32, {U32 x5})`: expect r0 from the first slot,
    r1-r3 from the struct's first 12 bytes, and 8 bytes stored at
    `[sp, #0]` from struct offset 12.
  - A hosted call returning a 20-byte struct: expect r0 = fp + ret_slot
    and the first argument in r1.
- **Confidence:** high that the coverage is missing. Medium-high that the
  code is correct today.

### 6. The trap-procedure test and the masked-compare tests are weak

- **Severity:** minor
- **Where:** `src/backend/dev/LirCodeGen.zig:28540` (trap test) and
  `:28449` (masked test).
- **What is wrong:**
  - The trap test only checks that a `udf #0` word appears somewhere after
    offset 0, and checks the region and registry entries. It does not pin
    the prologue, that the trap comes right after it with no parameter
    binding in between, or the epilogue.
  - The masked test covers masks `0x8` and `0x1_0000_0008`. It does not
    cover a mask with a zero low half (`0x1_0000_0000`), which finding 4 is
    about. It does not cover the one-word masked path on arm32 either: the
    `.one` arm with `emitCmpImm`, which may emit CMN or use the address
    scratch register. RFC D3's Consequences list byte tests for "a 4-byte
    condition", and only the switch compare has one.
- **Failure scenario:** a change that emits code before the trap, such as
  spilling a vector argument, still passes as long as it compiles. A wrong
  one-word masked compare on arm32 is caught only by end-to-end runs.
- **Suggested fix:** compare the trap procedure's full bytes with an
  expected `Emit` sequence (push {fp, lr}; mov fp, sp; sub sp; str of the
  RocOps register; udf #0; epilogue). Add the `0x1_0000_0000` mask and a
  4-byte condition with a mask that needs MOVW to the masked test.
- **Confidence:** high.

## Checked and found correct

- `applyRef` `arm32_branch24`: distance = target - site - 8. It rejects
  distances that are not whole words and distances outside i24 words
  (±32 MiB), and keeps the condition, opcode and link bit (top byte). The
  tests check both ends of the range.
- `applyRef` `arm32_pc_sequence`: distance = target - site - 16 (the ADD is
  8 bytes in, and PC reads as its address + 8), matching
  `patchPcRelAddress`. `arm32MovImmediate` puts imm4 in bits 16-19 and
  imm12 in bits 0-11. I checked by hand that `0xe3023345`, `0xe3403001`,
  `0xe30f3ff0` and `0xe34f3fff` are right.
- `RefKind.width` (4 and 12), `isPageRelative` and `moved` are exhaustive
  and match the field sizes.
- Expect site: `ldr rd, [pc, #0]` at start reads start + 8, `b` with offset
  8 at start + 4 lands at start + 12, and the relocation is at start + 8.
  `adjustOffset` moves it when the prologue is put in front. ELF writes
  `R_ARM_ABS32` with the literal as its in-place REL addend. The
  `literal32` oracle line and encoding test match.
- Flags between CMP and CMPEQ: `movRegImm32` emits MOV, MVN, MOVW or MOVT,
  `movRegReg` emits MOV, and `andRegRegReg` emits AND, all with S = 0, so
  none of them sets flags. The comment at line 17071 names only MOVW and
  MOVT, but MOV and MVN are also safe. CMPEQ runs only when the low words
  matched, so `ne` from the low compare survives.
- Registers: the pair (2) plus `expected` (1), or plus compare and mask
  (2), are all freed. `freeCondOperand` frees exactly what
  `loadCondOperand` took. With the register pool being a bitmask, freeing
  the compare register before the jump instead of after leaves x86_64 and
  aarch64 allocation and bytes unchanged.
- `widths.word_width` and `widths.scalar_width` are both `.w64` on every
  64-bit ABI (`Abi.ptrBitWidth`), so the switch-compare change does not
  alter x86_64 or aarch64 output. `procHoldsVector` returns `false` at
  comptime off arm32. Every other shared change is an `.arm32` arm, a
  merged `.arm32, .x86_64 => {}` arm, or a reworded aarch64 invariant
  message.
- `compileProcSpec` trap path: `ret_ptr_slot` is set to null and restored
  at the end. The existing errdefer covers `emitTrap` failing. The frame,
  epilogue, region, registry entry and unwind record are produced as for
  any procedure.
- arm32 frame: `arm32_initial_stack_offset` and `arm32FrameLocals` match
  `generateCode`. `emitArm32Prologue` returns the aligned allocation. The
  shared tail exit restores r4-r10 with small fp-relative LDRs, which never
  use LR as scratch, then `bx lr` returns to the BL. `patchCall` checks
  there is a BL at the patched site.
- AAPCS32 split: register indices come from the shared lowering (C.5 only
  while the stack is empty), and the sret pointer takes r0 through
  `setReturnByPointer` before the explicit indices, which start at 1. The
  split stack part is copied from `value_offset` for `stack.size` bytes.
- `codeRefEdges` arm32 gives BL sites `arm32_branch24` and MOVW sites
  `arm32_pc_sequence`. The test shows the unit image patches the same bytes
  the code generator writes. An arm32 `inline_call` is unreachable, and
  `emitCallToOffset` and `patchAssembledRef` agree.
- Every new `unreachable` has a reason on the same line. There is no new
  `else` on a `switch (isa)`. There is no `std.mem.indexOf` (the test uses
  `std.mem.find`).
