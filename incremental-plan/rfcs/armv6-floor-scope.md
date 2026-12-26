# Scope: an ARMv6 floor for arm32 (Raspberry Pi 1, Zero, Zero W)

> **Scope:** ARMv6 Linux boards (Raspberry Pi 1, Zero, Zero W), not ARMv6-M microcontrollers. Those are a goal of their own since 2026-12-21.
>
> **Decision (2026-12-13):** the owner decided not to support ARMv6. arm32 stays ARMv7-A + VFPv3-D32 + NEON. Kept for reference.
>
> **Re-estimate (2026-12-22):** section 9 re-estimates two shapes, ARMv6 *in addition to* ARMv7 (A) and ARMv6 *instead of* ARMv7 (B), at `d42e0d80ea`, an earlier commit of the arm32 PR. It is a re-estimate, not a change of decision. ARMv6-M (Cortex-M0) stays out of scope.

- **Status:** Scoping only. No code changed.
- **Code checked at:** first `arm32/glue`, commit `96bb33f183`, on
  2026-12-09. Re-checked on 2026-12-22 at `d42e0d80ea`, an earlier commit of
  the arm32 PR, and on 2026-12-26 at the PR's head `7b22a23dff`.
  - The arm32 PR is upstream PR 14096, open for review: 159 commits on
    upstream `db3240967f`.
  - A `path:line` marked **(tip)** is at `7b22a23dff`.
  - The estimates of section 9 are from 2026-12-22 and weren't redone. The
    code they count has barely changed since.
  - Every other `path:line` is still at `96bb33f183`. Section 3.12 lists
    what moved or changed.
- **Toolchain checked:** Zig 0.17.1 (its LLVM), GCC 13
  (`arm-linux-gnueabihf-gcc`), qemu-arm 8.2.2, rustup's target list.
- **Date:** 2026-12-09; re-checked 2026-12-22 and 2026-12-26.
- The floor is unchanged at the tip: `.v7a, .vfp3, .neon`
  (`src/target/mod.zig:886` (tip)).
- The arm32 PR is dev backend only: on arm32, `roc build` uses `dev` by
  default and refuses `--opt=size` and `--opt=speed`. LLVM compiles no Roc
  code for arm32.

## 1. The floor that is actually needed

The request was "ARMv7-A so the Pi 1, Zero and Zero W are supported".
ARMv7-A can't do that: those boards are ARMv6.

### The CPU

- Pi 1, Zero and Zero W use the BCM2835 SoC, with an ARM1176JZF-S core
  (public board documentation; not checked here).
- Zig's CPU table gives `arm1176jzf_s` three features: `slowfpvmlx`,
  `v6kz` and `vfp2` (`lib/std/Target/arm.zig:1819-1827` in Zig 0.17.1).
  `slowfpvmlx` is a tuning flag, not an instruction.
- `v6kz` is `has_v6k` plus `trustzone` (`arm.zig:1155-1161`).
  - `has_v6k` builds on `has_v6`, then `has_v5te` (`arm.zig:565-578`).
  - It has no `has_v6t2`, so no Thumb-2 and none of the ARMv6T2
    instructions (`has_v6t2` is what adds `thumb2`, `arm.zig:586-593`).
  - It has no `db` feature, so no `dmb`/`dsb`/`isb`. `v7a` brings `db`
    (`arm.zig:1195-1205`).
- `vfp2` is `fp64` plus `vfp2sp` plus `fpregs` (`arm.zig:1617-1630`).
  - No `d32`: only d0 to d15 (16 double registers, "D16").
  - No `neon`.
- No `hwdiv_arm` (integer divide). Today's floor already lacks it.
- The core implements Thumb-1 only (Zig's `v6kz` has no `thumb2`).

### What `zig cc` writes for that CPU (checked)

- `zig cc -target arm-linux-musleabihf -mcpu=arm1176jzf_s` writes these
  build attributes: `Tag_CPU_arch: v6`, `Tag_THUMB_ISA_use: Thumb-1`,
  `Tag_FP_arch: VFPv2`, no `Tag_Advanced_SIMD_arch`,
  `Tag_ABI_VFP_args: VFP registers`.

### The floor, stated

- **ARMv6KZ (A32 only), VFPv2 with 16 double registers, no NEON, no
  Thumb-2, no integer divide, hard-float (AAPCS32 VFP variant),
  little-endian.**
- Raspberry Pi OS 32-bit ("armhf") is built for ARMv6 with VFPv2 and
  hard-float. That's why it runs on every Pi (Raspberry Pi
  documentation; not checked here).
- The same floor also covers ARMv7 cores without NEON or with only
  VFPv3-D16, for example some Cortex-A9 and Cortex-A5 parts. VFPv3 is a
  superset of VFPv2. The current floor excludes these
  (`limitations.md` item 1).
- The Pi Zero 2 W is a different chip (Cortex-A53). Today's floor already
  covers it when it runs a 32-bit system.

### How it differs from today's floor

- Today: ARMv7-A, VFPv3-D32, NEON, no integer divide
  (`src/target/mod.zig:296-301`, `:877-881`, `design.md:31222-31225`).
- The new floor removes:
  - the ARMv6T2/ARMv7 base instructions;
  - d16 to d31;
  - every NEON instruction;
  - `dmb`/`dsb`. The dev backend emits none (see 3.4).

## 2. Recommended approach, in one place

- Add a second arm32 CPU level: `v1` twins named `arm32v1linux` and
  `arm32v1musl`, at the ARMv6KZ + VFPv2-D16 floor.
- Keep `arm32linux` and `arm32musl` at ARMv7-A + VFPv3-D32 + NEON.
- At `v1`:
  - constants and PC-relative addresses use ARMv6 sequences;
  - vectors live in memory;
  - SIMD lowers to scalar A32 per lane;
  - the C ABI passes vectors by lane, as Zig, Clang and Rust do there.
- Split the work into three follow-up PRs after the main arm32 PR
  merges (section 7).
- Total: about 3,000 to 4,500 lines (section 6, 2026-12-09).
- Re-estimated at the tip: about 3,300 to 4,900 lines and 23 to 33
  working days (section 9).

## 3. What depends on the current floor

### 3.1 The CPU contract, targets, the `v1` twin rule and tests

- `CpuLevel` documents arm32 as one level with no `v1` twin, and
  excludes ARMv6 by name (`src/target/mod.zig:267-300` (tip), arm32 at
  `:294-299` (tip)).
- `RocTarget` has only `arm32linux` and `arm32musl`
  (`src/target/mod.zig:469-470` (tip)).
- `baselineCpuTarget` returns null for both (`src/target/mod.zig:698`
  (tip); the function is at `:659`).
- `llvmPrivateRuntimeTarget` returns null for arm32
  (`src/target/mod.zig:745` (tip)). Unchanged by this work: 32-bit targets have
  no LLVM build. Still so in the arm32 PR (`src/target/mod.zig:706-745`
  (tip)).
- `cpuContract`:
  - The arm32 arm uses `std.Target.arm.cpu.generic` with an empty
    baseline (`src/target/mod.zig:854` (tip)).
  - The baseline is filled with `.v7a, .vfp3, .neon`
    (`src/target/mod.zig:886` (tip)).
  - Nothing is added above the baseline (`src/target/mod.zig:925`), so
    `requiredRuntimeCpuFeatures` is empty.
- The twin rule test (`src/target/mod.zig:1239` (tip)) needs a twin only
  where Roc's contract goes above Zig's own choice.
  - Zig's arm baseline is `baseline` = `v7a`
    (`lib/std/Target/arm.zig:1947-1953`). `v7a` pulls in `neon`
    (`arm.zig:1195-1205`), so today's floor equals Zig's choice and the
    rule asks for no twin (comment at `src/target/mod.zig:1203`).
  - An ARMv6 twin sits *below* Zig's choice. The test doesn't forbid
    that, but the comment and `design.md:35351` ("Every target
    for which Roc raises the architecture floor has a `v1` twin") have
    to say why arm32 has one anyway.
- The test "v1 targets ask LLVM for the architecture baseline"
  (`src/target/mod.zig:1276` (tip)) requires an empty
  `cpu_features_add` for every `v1` target.
  - With model `generic` (no features, `lib/std/Target/arm.zig:2569-2573`) and baseline
    `{v6kz, vfp2}`, `applyToQuery` would add the missing baseline
    features (`src/target/mod.zig:324-339` (tip)), and that test would fail.
  - With model `arm1176jzf_s`, the baseline is the model's own set, so
    the add set should be empty. Not verified: it needs a build.
- The arm32 contract test (`src/target/mod.zig:1381` (tip)) checks
  `v7a, vfp3, d32, neon` and no twin. It splits into one test per level.
- `CpuLevel.v1`'s doc says "the oldest revision of the architecture"
  (`src/target/mod.zig:268-269` (tip)). ARMv6 isn't arm's oldest revision
  (ARMv4T and ARMv5 exist). The wording has to become "the oldest
  revision Roc supports" for arm32.
- The help text lists the arm32 names (`src/target/mod.zig:1346-1347` (tip)).
- Host CPU detection (`src/target/host_cpu.zig`):
  - The compile-time check skips `.arm` (`:110` (tip)).
  - `detect` returns `.v1` for `.arm` (`:187` (tip)).
  - `level()` returns `.default` early for a target with no twin
    (`:153` (tip)).
  - With a twin, an arm detector must report exactly the default level's
    features: `requiredRuntimeCpuFeatures` would become
    `{v7a, vfp3, d32, neon}` plus dependencies.
  - On Linux that's `getauxval(AT_HWCAP)`: `HWCAP_NEON`, `HWCAP_VFPv3`,
    `HWCAP_VFPD32`. NEON implies ARMv7-A, since Advanced SIMD exists only
    from ARMv7.
  - Bit numbers, checked in the cross toolchain's `asm/hwcap.h`:
    `HWCAP_VFP` 6, `HWCAP_NEON` 12, `HWCAP_VFPv3` 13, `HWCAP_VFPv3D16`
    14, `HWCAP_VFPD32` 19, `HWCAP_IDIVA` 17.
  - HWCAP has no ARMv6-or-ARMv7 bit. `AT_PLATFORM` (`"v6l"`, `"v7l"`)
    names the architecture; NEON implies ARMv7.
- The tests run under qemu's `cortex-a9` (all (tip)):
  - `design.md:35116-35121` ("arm32 Testing");
  - `build.zig:1022`, `:1028`, `:3420`;
  - `ci/arm32_linked_tests.zig:11`, `:836`, `:894-897`;
  - `ci/check_arm32_programs.sh:26`;
  - `src/cli/test/parallel_cli_runner.zig:12918`, `:22857`;
  - `.github/actions/minici-shard/action.yml:87`;
  - `.github/workflows/ci_cross_compile.yml:129-148`.
  - The unit and eval lanes also build with
    `-Dcpu=generic+v7a+vfp3+neon` (`design.md:35145-35155` (tip)).
- **qemu model for ARMv6:** `qemu-arm-static -cpu arm1176` exists
  (qemu 8.2.2, `-cpu help`).
  - Checked: a static musl program built for `cortex_a9` with a vector
    add dies with SIGILL under `-cpu arm1176`, and the same program built
    for `arm1176jzf_s` runs and prints the right answer.
  - Checked: a lone `movw` raises SIGILL under `-cpu arm1176` and runs
    under `-cpu cortex-a9`.

### 3.2 The encoder and code generator: ARMv7, VFPv3 and NEON instructions

Method: all 269 instructions of the encoding oracle
(`ci/arm32_encoding_oracle.s`) were assembled with
`zig cc -target arm-linux-musleabihf -mcpu=arm1176jzf_s`. LLVM's
assembler then rejects every form the CPU lacks. Today the oracle tool
assembles with no `-mcpu`, which means Zig's `v7a` default
(`ci/arm32_encoding_oracle.zig:228`).

**ARMv6T2+ base instructions: 6 mnemonics (10 oracle lines rejected
with "requires: armv6t2").**

1. `movw`: `Emit.movw` (`src/backend/dev/arm32/Emit.zig:592` (tip)).
2. `movt`: `Emit.movt` (`Emit.zig:599` (tip)).
   - Both are used by `movRegImm32` (`Emit.zig:617-628` (tip)), which
     has 147 call sites outside `Emit.zig` and the oracle tests, tests
     included (was 135):
     - `LirCodeGen.zig`: 112;
     - `arm32/CodeGen.zig`: 16;
     - `CallingConvention.zig`: 12;
     - `FrameBuilder.zig`: 7.
   - New at the tip: branch-island veneers and extern stubs use them
     directly (`arm32/CodeGen.zig:599-604` (tip), see 3.12).
   - Both are used by `pcRelAddress` (`Emit.zig:1062` (tip)), the only way
     arm32 code forms a data or code address (23 uses at the tip, tests
     included, was 18):
     - `CodeGen.emitLoadDataAddress` (`arm32/CodeGen.zig:545-550`), with 8
       call sites in `LirCodeGen.zig` (for example `:18065`, `:18876`,
       `:25050`, `:25419`);
     - `LirCodeGen.zig:14768`, `:14825`, `:14892`, `:25661` (internal
       code, procedure, RC-helper and message addresses).
   - Both are rewritten in place by `CodeGen.patchPcRelAddress`
     (`arm32/CodeGen.zig:515-529`), called at `LirCodeGen.zig:21899` and
     `:27257`.
   - The relocations `R_ARM_MOVW_PREL_NC`/`R_ARM_MOVT_PREL` depend on
     them:
     - `src/backend/dev/object/elf.zig:85-86`, `:593-604`, `:1097-1098`;
     - `src/backend/dev/Relocation.zig:26-31`, `:50-59`, `:259-260`;
     - `src/backend/dev/RunImage.zig:171-172`, `:899-900`;
     - `src/machine_code_shim/main.zig:274-275`, `:301-302`;
     - `ci/arm32_link_smoke.zig:8`, `:128`, `:153-154`.
3. `rbit`: `Emit.rbitRegReg` (`Emit.zig:900` (tip)). Used by
   `emitWordCtz` (`LirCodeGen.zig:11869-11878` (tip)) for
   count-trailing-zeros, and by tests at `LirCodeGen.zig:32705`,
   `:32707`, `:32733`, `:34465` (tip).
4. `mls`: `Emit.mlsRegRegRegReg` (`Emit.zig:843` (tip)). No callers
   outside the encoder and oracle (grep, 0 uses).
5. `ubfx`: `Emit.ubfx` (`Emit.zig:963` (tip)). No callers (0 uses).
6. `sbfx`: `Emit.sbfx` (`Emit.zig:968` (tip)). No callers (0 uses).

**ARMv6-legal, checked by the assembler (no change needed):**

- `clz` (ARMv5T), `rev`/`rev16`, `uxtb`/`uxth`/`sxtb`/`sxth`, `umaal`,
  `umull`/`smull`/`umlal`/`smlal`, `ldrd`/`strd`, `push`/`pop`,
  `bx`/`blx` (register), `bkpt`, `udf`, and `nop` (the hint form
  `0xE320F000`, which needs ARMv6K; ARM1176 is ARMv6KZ, `Emit.zig:1007-1009`).
- The run-image jump stub `ldr pc, [pc, #-4]`
  (`src/machine_code_shim/main.zig:767-772`) is ARMv4. A load into pc
  switches to Thumb from ARMv5T.

**Barriers and exclusives:**

- The arm32 backend emits no `dmb`, `dsb`, `isb`, `ldrex` or `strex`
  (grep over `src/backend/dev/arm32/`, 0 hits).
- `LirCodeGen.zig` emits no inline atomic: RC atomicity goes through
  helper variants (`LirCodeGen.zig:131-152`).

**VFP (scalar float):**

- Every scalar VFP form the encoder has is VFPv2 when its registers are
  d0 to d15:
  - `vadd`/`vsub`/`vmul`/`vdiv`/`vsqrt`/`vabs`/`vneg`;
  - `vcmp`/`vcmpe` (including `#0`);
  - `vmrs APSR_nzcv`;
  - `vcvt` F32/F64 and S32/U32;
  - `vmov` core to S/D;
  - `vldr`/`vstr`, `vpush`/`vpop`.
  - Code: `Emit.zig:1198-1478`.
- The assembler rejected 13 oracle lines only because they name d16 to
  d31 ("operand must be a register in range [d0, d15]"). The same
  encodings with low registers are legal.
- The encoder has no `vmov` immediate (VFPv3) and no fixed-point
  `vcvt` (VFPv3). Grep found neither.
- `vmov.32 rN, dM[x]` (a 32-bit lane) is VFPv2 for d0 to d15. The 8- and
  16-bit lane forms are NEON.

**NEON: 18 emitters.**

- The emitters (`Emit.zig:1488-1765`):
  - `vmovQ`, `neonThreeSameQ`, `neonThreeSameD`, `neonLogicQ`,
    `neonThreeDiff`, `neonTwoMiscQ`, `neonNarrow`;
  - `neonShiftRightQ`, `neonShiftLeftQ`, `vshrn`, `neonShiftLeftLong`;
  - `vmovI8Q`, `vextQ`, `vtbl`, `vdupQFromCore`;
  - `vmovCoreFromLane` (8/16-bit forms), `vld1Q`, `vst1Q`.
- They have 98 call sites outside `Emit.zig` and the oracle tests, tests
  included, at the tip (88 in `LirCodeGen.zig`, 10 in
  `arm32/CodeGen.zig`; was 119). The 18 emitters are unchanged.
- The assembler rejected 41 oracle lines with "requires: NEON", and 47
  more NEON forms as invalid instructions for this CPU.
- Driver users:
  - the NEON SIMD lowering, `LirCodeGen.zig:7230-7913`
    (`neonQ` through `generateSimdListCallNeon`), with 25 `.arm32 =>`
    dispatch arms in `LirCodeGen.zig:4800-7950`;
  - the vector memory ops `emitLoadV128`/`emitStoreV128`/`emitMoveV128`
    (`arm32/CodeGen.zig:645-720`), which use `vld1`/`vst1`/`vorr q`;
  - the `.neon` memory form (`Emit.zig:356`).

**The compile-time floor check:**

- `arm32.Emit` refuses to compile for an arm `RocTarget` whose floor
  lacks NEON or D32 (`Emit.zig:398-416` (tip)). It also refuses a floor
  with integer divide. A `v1` twin fails this at
  once. The check has to become per level and move to run-time
  asserts, because the level is run-time data (next bullet).

**The level is run-time data:**

- The generator is instantiated per `Abi`, and the CPU level is a
  run-time field (`src/backend/dev/isa.zig:52-57`;
  `LirCodeGen.zig:290`, `:496`).
- x86_64 already picks its `v1` lowerings at run time
  (`LirCodeGen.zig:4874`, `:4988`, `:5251`, `:5622` and others).
- `arm32.Emit` and `arm32.CodeGen` hold no level today. `movRegImm32`,
  `pcRelAddress`, `patchPcRelAddress`, `emitWordCtz`, the vector memory
  ops and the float masks all need one.

### 3.3 The register model

- `VECTOR_ONLY_FLOAT_MASK`: d16, d18, ..., d30, that is q8 to q15
  (`arm32/CodeGen.zig:75-77` (tip)).
- `INITIAL_FREE_FLOAT` includes it (`arm32/CodeGen.zig:80` (tip)), and so
  do `init`/`reset` (`:111`, `:131` (tip)).
- `allocVector` prefers q8 to q15 (`arm32/CodeGen.zig:155` (tip)).
- `NUM_FLOAT_REGS = 32` (`arm32/CodeGen.zig:64` (tip)).
- `CALLER_SAVED_FLOAT` lists d16 to d31 (`arm32/Call.zig:71-75` (tip)). That's
  harmless if they are never allocated, because no code saves
  caller-saved float registers. The Call tests at `arm32/Call.zig:118-127`
  check that the two masks cover all 32.
- The scalar float temporaries d0, d2, d4 and d6 (`arm32/CodeGen.zig:70`)
  and the callee-saved d8 to d15 (`arm32/Call.zig:66`) all exist on
  VFPv2-D16. Nothing else needs D32.
- At `v1`:
  - the vector-only mask is empty;
  - `allocVector` must never be reached, because vectors are not
    register residents at `v1` (see 3.4), which is an invariant;
  - `vector_reg` locations are never assigned. `design.md:31340-31342`
    says a vector "may" use one, so memory-only is allowed.

### 3.4 SIMD (part 18)

- All 56 SIMD operations lower to NEON (`rfcs/part-18-simd/simd-rfc.md`;
  `LirCodeGen.zig:7230-7913`).
- **The upstream precedent: `wasm32v1`.**
  - It represents a SIMD value as a pointer to its 16 bytes of lane
    storage, and lowers each operation to exact scalar instructions per
    lane (`design.md:35739-35746`).
  - Emitting a vector instruction at `v1` is a compiler invariant
    violation (`design.md:35749-35751`).
  - Its lowering is about 700 lines (`src/backend/wasm/WasmCodeGen.zig:15917-16610`).
  - Its C ABI passes vector arguments "scalarized by lane"
    (`src/layout/abi/call.zig:182-183`; `placementWasm`,
    `call.zig:1071-1081`), copying LLVM's wasm MVP legalization.
- **Proposed `v1` lowering on arm32:**
  - Vectors live in 16-byte, 16-aligned stack slots (part 21's
    realigned frames already give these).
  - Each operation loads lanes into core registers with
    `ldr`/`ldrh`/`ldrb`/`ldrsh`/`ldrsb`, computes them with A32
    instructions, and stores the result lanes.
  - 64-bit lanes are register pairs, using the existing Wide64 helpers.
  - Saturating, rounding, widening, narrowing, dot, sum, bitmask,
    shuffle, table lookup and carryless multiply each need a per-lane
    loop or an unrolled sequence.
  - A move is four `ldr`/`str` (or `ldm`/`stm`).
- Allocatable core registers are r0 to r10, minus r9 and r10 in
  entrypoints (`arm32/Call.zig:74-81`). Register pressure is
  real for two-operand ops on 64-bit lanes.
- Size: about 1,300 to 2,000 lines with tests. A32 is wordier than wasm
  per operation, and wasm's version is about 700.
- **Not recommended:** calling out-of-line builtins per operation.
  - `design.md:35745-35746` describes `wasm32v1` as "ordinary
    instruction legalization: there is no runtime operation descriptor,
    evaluator call, or alternate source decoder".
  - `design.md:35729` says the codegen check "rejects deleted
    scalar-evaluator and load helpers from dev binaries".
  - Upstream removed helper-call SIMD on purpose.

**The C ABI for vectors without NEON (checked; this is the biggest
open question).**

- AAPCS32's VFP variant puts 128-bit "containerized vectors" in q0 to q3,
  which are the d0 to d7 pairs. Those exist on VFPv2-D16, so the
  registers themselves are present.
- But the compilers disagree when NEON is absent:
  - **GCC 13** (`-march=armv6kz -mfpu=vfp -mfloat-abi=hard`) passes
    `vector_size(16)` arguments in s0 to s15, as with NEON. A vector
    argument's lanes come from `s0`/`s1`; a 2-vector struct's second
    vector is in `s4..s7`.
  - **Clang, Zig and LLVM** (`zig cc -mcpu=arm1176jzf_s`, and Zig
    `export fn` with `@Vector`) scalarize:
    - Each lane is a separate word-sized integer argument in r0 to r3,
      then on the stack. A `u8x16` takes 16 argument words.
    - The first lane starts at an even core register: `m0(int, u8x16)`
      reads lane 0 from r2.
    - `u8x16` and `u16x8` results come back through a hidden result
      pointer in r0. `u32x4` and `u64x2` results come back in r0 to r3.
    - A struct holding vectors passes the same way: lanes in core
      registers, then the stack.
  - **Rust** uses LLVM, so it would scalarize like Clang. Not compiled
    here, and Rust glue refuses vectors on 32-bit Arm anyway
    (`src/glue/src/RustGlue.roc:1500-1501`).
- Today the arm32 C ABI always uses VFP registers for a vector
  (`placementArm32`, `src/layout/abi/call.zig:897-901`).
- `isa.Abi.cAbi()` maps arm32 to `layout.abi.Target.arm32` whatever the
  level (`src/backend/dev/isa.zig:93-100`). Wasm chooses its ABI target
  by level instead (`WasmCodeGen.zig:1854`, `:7784`, `:7842`).

### 3.5 Second level versus a lower single floor

**Alternative A: a `v1` twin (`arm32v1linux`, `arm32v1musl`) at ARMv6.**

- What: keep `arm32linux` and `arm32musl` at ARMv7-A + NEON. Add twins at
  ARMv6KZ + VFPv2-D16, the same pattern as `x64v1*`, `arm64v1*` and
  `wasm32v1`.
- Cost:
  - two more targets in every table: names, family, triple, help text,
    `dev_object_targets`, test platforms, CI;
  - an arm32 host CPU detector;
  - a second SIMD lowering and a second C ABI variant;
  - two more embedded object sets in the `roc` binary;
  - a second qemu lane in CI.
- Benefit:
  - Pi 2 to 5 keep NEON SIMD and ARMv7 code (`movw`/`movt`, LLVM-built
    builtins with NEON);
  - follows upstream's existing twin pattern and the design's purpose
    for the default level (`src/target/mod.zig:281-283`);
  - part 18's NEON work stays in use.

**Alternative B: lower the one arm32 floor to ARMv6.**

- What: change `cpuContract` to `arm1176jzf_s` + `v6kz` + `vfp2`. Replace
  the NEON lowering with the scalar one and `movw`/`movt` with ARMv6
  sequences. No new targets.
- Cost:
  - every Pi 2 to 5 loses NEON SIMD: each vector operation becomes
    several scalar instructions per lane (not measured);
  - every constant above 16 bits takes up to four instructions instead
    of two;
  - builtins, the Boxy runtime and compiler-rt get built for ARMv6, so
    LLVM can't use ARMv7 or NEON in them;
  - part 18's NEON lowering (about 840 driver lines and 770 encoder and
    oracle lines) becomes dead code, to delete;
  - it contradicts the design's statement that the default level exists
    to give SIMD native instructions (`design.md:35314-35340` on per-target floors,
    `src/target/mod.zig:281-283`).
- Benefit:
  - one arm32 level, one CI lane, no host detector, no extra targets;
  - matches how Raspberry Pi OS 32-bit is built.

**Recommendation:** A. The performance cost of B lands on every
current Pi to serve boards from 2012 to 2017. A matches the existing
twin pattern.

Re-estimated at the tip on 2026-12-22: see section 9.

### 3.6 Builtins, the Boxy runtime and compiler-rt

- `dev_object_targets` lists `arm32musl` and `arm32linux`
  (`build.zig:337-346`).
  - Each object is compiled for `llvmTargetQuery()` (`build.zig:6924-6926`).
  - A comptime check requires a twin's objects to be listed when a
    target has a twin (`build.zig:348-360`).
  - Add `arm32v1musl` and `arm32v1linux`. They are compiled for the
    ARMv6 query automatically.
- The builtins have no NEON-specific code on 32-bit Arm:
  - `utf8.zig` uses the DFA everywhere except aarch64
    (`src/builtins/utf8.zig:43-51`);
  - `sha256.zig` takes the portable path on `.arm`
    (`src/builtins/sha256.zig:31`).
- Atomics are `@atomicRmw`/`@atomicLoad` in `src/builtins/utils.zig:378`,
  `:616`, `:674`, `:861`.
  - Checked: Zig 0.17.1 at `-mcpu=arm1176jzf_s` lowers them to
    `ldrex`/`strex` with the ARMv6 CP15 barrier
    `mcr p15, #0, r1, c7, c10, #5`, and calls no `__sync` helper.
- Integer divide was already absent, so the `__aeabi_*` path
  (`src/builtins/native_runtime_libcalls.zig:158`, `:245`;
  `design.md:31245-31250`) is unchanged.
- No source change is expected in the builtins. Only new build entries
  are needed.
- The test platforms' cross targets query `.cpu_arch = .arm` with no CPU
  model, which gives `v7a` (`build.zig:86-106`).
  - Hosts and musl's `libc.a` for a `v1` entry must use the ARMv6 query.
  - Checked: musl's `libc.a` built by `zig cc -mcpu=arm1176jzf_s` runs
    under `qemu -cpu arm1176`.

### 3.7 Glue

- **C glue:**
  - Without NEON it stops with `#error "Roc on 32-bit Arm needs NEON for
    its vector types"`, after the `__ARM_NEON` branch
    (`src/glue/src/CGlue.roc:1772`).
  - At `v1` it needs a branch matching the ABI decision.
  - With the LLVM-compatible ABI, the generic `vector_size(16)` typedefs
    plus 16-alignment work for Clang and `zig cc` hosts, but GCC hosts
    would mismatch (3.4).
  - The 128-bit integer struct (`CGlue.roc:1770`) doesn't depend on NEON.
- **Zig glue:**
  - It checks `@alignOf(@Vector) == 8` on `.arm`
    (`src/glue/src/ZigGlue.roc:2565-2577`). Checked: `@alignOf(@Vector(16,
    u8))` is still 8 at `arm1176jzf_s`.
  - Zig's own `callconv(.c)` scalarizes vectors at ARMv6 (checked, 3.4),
    so Zig hosts agree with the LLVM-compatible ABI.
- **Rust glue:**
  - It already refuses vectors on `target_arch = "arm"`
    (`src/glue/src/RustGlue.roc:1500-1501`).
  - The ARMv6 Rust targets are `arm-unknown-linux-gnueabihf` and
    `arm-unknown-linux-musleabihf` (both in `rustup target list`).
  - `rustc --print cfg` for the musl one shows no v7 or NEON feature.
  - The repo pins `armv7-unknown-linux-musleabihf`:
    - `build.zig:3327` (the arm32 Rust lock);
    - `src/cli/test/parallel_cli_runner.zig:8231` (glue runtime target,
      with `zig_cpu = "generic+v7a+vfp3+neon"` at `:8230`);
    - `.github/actions/setup-rust/action.yml:27`.
  - A `v1` glue runtime target needs the ARMv6 triple and
    `zig_cpu = "arm1176jzf_s"`.

### 3.8 Linking and targets

- The LLVM triples are already the ARMv6-neutral `arm-unknown-linux-gnueabihf`
  and `arm-unknown-linux-musleabihf` (`src/target/mod.zig:994-995`). The
  level is carried by the CPU model, as for x64 and arm64 `v1`
  (comment at `:969-970`).
- The dynamic loader is `ld-linux-armhf.so.3` (`src/target/mod.zig:223`),
  the same path on ARMv6 and ARMv7 armhf (Raspberry Pi OS uses it; not
  checked here).
- glibc and musl: Zig builds both from source for the target CPU, so an
  ARMv6 query gives ARMv6 start files and `libc.a`. Checked for musl
  (3.6). For glibc only the build is assumed, not verified.
- ELF build attributes are fixed at ARMv7, Thumb-2, VFPv3-D32 and NEONv1
  (`src/backend/dev/object/elf.zig:1310-1329` (tip)).
  - At `v1` they must be what `zig cc` writes for `arm1176jzf_s`
    (Tag_CPU_arch v6, Thumb-1, VFPv2, no Advanced SIMD tag).
  - Otherwise a linker merging attributes marks the program ARMv7.
- New relocation for the ARMv6 PC-relative address:
  - Proposed sequence: an inline literal word.
  - The same pattern already exists for expect sites:
    `ldr rd, [pc]; b +8; .word` (`LirCodeGen.zig:25585-25597`).
  - Add an `add rd, pc, rd` after it, with an `R_ARM_REL32` (type 3) on
    the word.
  - Cheaper at the tip than first thought. Already there (all (tip)):
    - `Relocation.zig:37`, the `rel32` kind;
    - `object/elf.zig:383-388`, `pcRel32` maps arm32 to `R_ARM_REL32`
      (used today by `.eh_frame`);
    - `vendor/relocatable_loader/elf.zig:311`, `:328`, the loader
      applies `REL32` with its REL addend;
    - `RunImage.zig:173`, `linked_data_rel32`.
  - Still needed: the arm32 code path that emits it, the shim's apply
    for arm32, and the in-place patch.
- Constants: replace `movw`/`movt` with `mov` + up to three `orr`. Each
  8-bit chunk at an even rotation is a modified immediate, so four
  instructions always suffice.
  - The choice depends only on the value, as today's choice does
    (`Emit.zig:580-582`).
  - Frames are built after the body (`DeferredFrameBuilder`), so
    variable-length constants don't break prologue patching.

### 3.9 Running the compiler on a Pi Zero

- There is an arm32 `roc` binary from part 19 (`arm32-p19-split`, built
  2026-12-07). Its build mode was not checked; it carries debug info.
  - The file is 602 MB.
  - `.text` is about 192 MB and `.rodata` about 255 MB (embedded objects
    for every target).
  - Its attributes say ARMv7 and NEON, so it wouldn't run on an ARM1176.
- Pi 1 and Zero have 256 MB (early Pi 1 Model A) or 512 MB of RAM,
  shared with the GPU, and one 700 MHz to 1 GHz core (public board
  data; not checked here).
- Two more embedded target sets would grow `.rodata` further.
- The compiler's own build for the Pi Zero needs
  `-Dtarget=arm-linux-musleabihf -Dcpu=arm1176jzf_s`. Not tried.
  Building `roc` for arm32 already ran a 31 GiB build machine out of
  memory once with too many parallel jobs.
- **Conclusion:**
  - Cross-compiling from another machine (`--target=arm32v1musl
    --opt=dev`) is the realistic path.
  - Running `roc` on the device is not verified and likely impractical.
    A smaller release build with fewer embedded targets might fit;
    not measured.
  - Performance was not measured. No ReleaseFast arm32 compiler exists
    here.
- If `roc` does run on an ARMv6 board, compile-time evaluation and the
  REPL run code the compiler generates in its own process. Host
  detection (3.1) must then pick `v1` there, or the process dies with
  SIGILL.

### 3.10 Tests and CI

These assume the floor today (see 3.1 for the `cortex-a9` lines):

- the encoding oracle (`ci/arm32_encoding_oracle.s`; tool at
  `ci/arm32_encoding_oracle.zig:228`);
- the link smoke (`ci/arm32_link_smoke.zig`);
- the linked tests (`ci/arm32_linked_tests.zig:322-324`);
- the SIMD corpus, the stack-alignment check, the eval runner and the
  int app (`.github/workflows/ci_cross_compile.yml:95-141`, `:190-237`);
- the glue runtime target
  (`src/cli/test/parallel_cli_runner.zig:8225-8235`, `:20540`);
- the contract tests (`src/target/mod.zig:1336-1356`).

New ones needed:

- Oracle entries for the `v1` sequences, assembled with
  `-mcpu=arm1176jzf_s`. That proves each `v1` encoding is ARMv6-legal.
- A `v1` lane of each qemu step with `-cpu arm1176`: linked tests, SIMD
  corpus, eval runner, int app, glue runtime.
- A "no instruction above the floor" scan of `arm32v1musl` binaries,
  as `run-test-simd-differential` does for x64 and arm64 `v1`
  (`design.md:35707-35712`).
- Object-mode unit tests per level for `movRegImm32`, the PC-relative
  address and its patch, ctz, and the vector memory ops.
- A C ABI test pinning the chosen vector placement at `v1`, against
  `zig cc` (and GCC, if GCC is chosen).
- CI time: the eval corpus under qemu took about 22 minutes at part 21
  (`.workspaces/timings`). A second level adds about as much again.

### 3.11 Thumb

- The backend emits A32 only (`design.md:31226-31229`).
- Interworking uses `bx`/`blx` register forms (`Emit.zig:976-993`,
  ARMv4T/ARMv5T), `R_ARM_CALL` (which the linker may turn into `blx`;
  ARMv5T), and the stub's `ldr pc` (ARMv5T interworking). All work on
  ARM1176.
- The build attribute `Tag_THUMB_ISA_use = 2` ("Thumb-2 permitted";
  `src/backend/dev/object/elf.zig:1321` (tip)) must be 1 (Thumb-1) at
  `v1`.
- **New at the tip, and an ARMv7-only assumption:** an extern stub in a
  branch island ends in `add pc, pc, r12`, and relies on that `add`
  switching to Thumb for a Thumb symbol (`arm32/CodeGen.zig:599-624`
  (tip); `design.md:35233-35234` (tip)).
  - An ALU write to PC interworks only from ARMv7. On ARMv6 it is a
    plain branch.
  - Checked: an `add pc, r12, #0` to a Thumb function returned 42 under
    `qemu-arm-static -cpu cortex-a9` and garbage (0) under `-cpu arm1176`.
  - So the ARMv6 extern stub needs `bx r12`, not `add pc` (see 3.12).

### 3.12 What changed by the arm32 PR tip (`7b22a23dff`)

Checked 2026-12-22 and 2026-12-26 through git objects only; nothing built.

**Branch islands and veneers (new ARMv7 users):**

- Calls that don't reach go through veneers in branch islands
  (`src/backend/dev/BranchIslands.zig`, `design.md:35205-35239` (tip)).
- A veneer is `movw r12` / `movt r12` / `add pc, pc, r12`, 12 bytes
  (`emitVeneerPlaceholder`, `arm32/CodeGen.zig:599-604` (tip)).
  Patched by `patchVeneer` (`:613`).
- A far call to a placed procedure is `pcRelAddress` + `blx r12` in
  place (`emitDirectCall`, `arm32/CodeGen.zig:540-550` (tip)).
- An extern stub is a veneer whose `movw`/`movt` carry the
  `R_ARM_MOVW_PREL_NC`/`R_ARM_MOVT_PREL` pair (`emitExternStubCode`,
  `:621-625` (tip)).
- ARMv6 forms, assembled for `arm1176jzf_s` and run under both
  `-cpu arm1176` and `-cpu cortex-a9` (scratch test, correct results):
  - in-image veneer: `ldr r12, [pc, #0]` / `add pc, pc, r12` /
    `.word target - (word + 4)`. Still 12 bytes; targets are always A32
    Roc code, so no interworking is needed.
  - extern stub: `ldr r12, [pc, #4]` / `add r12, pc, r12` / `bx r12` /
    `.word S - P`. 16 bytes. `bx` interworks on ARMv6.
  - PC-relative address: `ldr rd, [pc, #4]` / `add rd, pc, rd` / `b`
    over / `.word S - P`. 16 bytes. The assembler wrote `R_ARM_REL32`
    for the word.
- The island bookkeeping (reach, sizes) must use the per-level veneer
  and stub sizes.

**`.ARM.exidx` unwind tables (no change):**

- `src/backend/dev/object/arm_exidx.zig` (tip) describes only core
  registers saved by the prologue (r4 to r10, fp, lr), with personality
  routine `__aeabi_unwind_cpp_pr1`.
- EHABI32 is the same on ARMv6. Nothing in it names VFPv3, NEON or
  ARMv7.

**The AAPCS32 register budget (no change for scalars):**

- Allocatable core registers r0 to r10; r11 frame pointer; r12 scratch;
  LR holds out-of-range addresses and large constants
  (`design.md:35008-35017` (tip)).
- Float temporaries d0, d2, d4, d6, callee-saved d8 to d15: all exist on
  VFPv2-D16. Only the vector-only q8 to q15 need D32.
- At ARMv6 the SIMD lowering has only r0 to r10 for lanes. The budget
  is the same as at the old check; it stays the main pressure on a
  per-lane lowering.

**The NEON SIMD lowering:**

- Still the only arm32 SIMD lowering. 18 NEON emitters, 98 call sites
  outside the encoder (was 119): the driver was tidied, not shrunk in
  scope.
- `LirCodeGen.zig` has 240 `.arm32 =>` arms at the tip, NEON helpers at
  `:6413`, `:7662-7823` (tip). x86_64 `v1` checks `self.cpu_level == .v1`
  at 32 sites, so a run-time level in the generator has a precedent.

**Glue:**

- C glue still stops with `#error "Roc on 32-bit Arm needs NEON for its
  vector types"` (`src/glue/src/CGlue.roc:1805` (tip)). The portable
  vector typedefs are also guarded off on Arm without NEON (`:1835`).
- Rust glue still refuses vectors on 32-bit Arm, now with a
  `compile_error!` (`src/glue/src/RustGlue.roc:1480-1490` (tip)).
- The Rust glue runtime target is `armv7-unknown-linux-musleabihf`
  (`build.zig:3843`, `src/cli/test/parallel_cli_runner.zig:9451`,
  `.github/actions/setup-rust/action.yml:27` (all tip)).

**The machine-code shim's `__aeabi_*` runtime:**

- The shim has its own compiler-rt (`src/machine_code_shim/compiler_rt.zig`
  (tip)), and code run in the compiler's process uses the compiler's own
  (`design.md:35035-35042` (tip)).
- Both are built for the target's LLVM query. At ARMv6 they need the
  ARMv6 query; no source change expected.

**CI shards and the unit suite:**

- arm32 runs in MiniCI on every pull request, in five shards:
  `linux-arm32`, `linux-arm32-unit`, `linux-arm32-eval-1` to `-3`
  (`src/build/minici.zig:183-187`, `.github/workflows/ci_manager.yml:513-525`
  (tip)).
- `zig build run-test-arm32-unit` runs the Zig unit tests built for
  `arm32musl` under qemu (`src/build/arm32_unit.zig` (tip)). Its sljmp
  helper still uses `movw`/`movt` (`src/sljmp/linux.zig:197-204` (tip)).
- A second level doubles the qemu shards (five more), unless the second
  level runs nightly only.

**The CPU-floor check (in the PR, `4a825c160d`):**

- An entry function reads `AT_HWCAP`, prints a message when the CPU is
  below the floor and exits with status 1
  (`src/target/arm32_floor_check.zig` (tip)). `roc` and programs without a
  platform header run it. A platform's own host has to check for itself.
- Its message names the Pi 1, Zero and Zero W. It must know the target's
  floor:
  - today: `HWCAP_NEON` (12) and `HWCAP_VFPv3` (13). It leaves out
    `HWCAP_VFPD32` (19), which a 64-bit kernel doesn't report;
  - at ARMv6: `HWCAP_VFP` (6) only, plus `AT_PLATFORM` if ARMv5 should be
    refused.
- Under A it can also tell an ARMv6 user which target to use instead.

**Relocations:** `R_ARM_REL32` is already plumbed through the ELF writer,
the run image and the loader (3.8). This makes the PC-relative work
smaller than the 2026-12-09 estimate.

**Snapshots:** 11 snapshot files under `test/snapshots/` mention arm32
at the tip. Under B every one changes.

## 4. Invariants and AGENTS.md

- A `v1` lowering is chosen from the explicit CPU level that the target's
  contract gives. That is legalization, as for `wasm32v1` and x64 `v1`,
  not a fallback or a heuristic.
- Emitting an ARMv6T2, VFPv3-D32 or NEON instruction at `v1` is a
  compiler invariant: a debug assert, `unreachable` in release builds.
- A vector reaching a register at `v1` is the same kind of invariant.
- No new environment variable is needed.

## 5. Risks

1. **The vector C ABI without NEON is split between compilers**
   (checked). GCC uses s0 to s15; Clang, Zig and LLVM scalarize lanes
   into core registers. Whichever Roc picks, hosts from the other
   compiler silently mis-pass vectors. The glue can steer users but
   can't detect the compiler on every path.
2. **The scalar SIMD lowering is the biggest and riskiest item.** It's
   56 operations with 11 allocatable core registers and 64-bit lanes as
   pairs. The differential corpus covers it, but only under qemu unless
   hardware is available.
3. **No ARMv6 hardware in the plan.** qemu's `arm1176` checks
   instructions, but how faithfully it models the VFP11's bounced
   operations (handled by kernel support code on hardware), alignment
   and the `ldrd` rules on real silicon is not verified.
4. **Upstream acceptance.** It adds two targets, a host detector and a
   second SIMD lowering for boards from 2012 to 2017. The design text
   that ties `v1` twins to "raising the floor" and to "the oldest
   revision" needs rewording. Maintainers may decline or ask for it
   later.
5. **CI and binary cost.** It adds a second qemu lane (about +22
   minutes for the eval corpus) and two more embedded object sets in
   every `roc` binary.
6. Smaller ones:
   - the run-image and shim relocation set grows by one kind (format
     version bump);
   - `cpu_features_add` emptiness for the `v1` query depends on picking
     the `arm1176jzf_s` model (3.1, not verified).

## 6. Work items and size

### Group 1: CPU level in the arm32 backend (no new targets yet)

1. Give `arm32.Emit`/`CodeGen` the run-time CPU level, and make the floor
   check per level (`Emit.zig:366-383`): 60 to 100 lines.
2. The `v1` `movRegImm32` (`mov` + `orr`), with oracle entries and the
   oracle tool's ARMv6 pass: 120 to 180 lines.
3. The `v1` PC-relative address with `R_ARM_REL32`: encoder, ELF writer,
   addend check, run image, shim, `Relocation` patch,
   `patchPcRelAddress`, and the `LirCodeGen.zig:21899`/`:27257` sites;
   tests and link smoke: 200 to 300 lines.
4. `v1` ctz without `rbit` (for example `31 - clz(x & -x)` with a zero
   check, `LirCodeGen.zig:11588`): 30 to 60 lines.
5. Register model per level: empty vector mask, `NUM_FLOAT_REGS` use,
   vector memory ops through `ldm`/`stm` or `vldm`/`vstm` d0 to d15:
   60 to 120 lines.
6. Assert that `mls`/`ubfx`/`sbfx`/`rbit`/`movw`/`movt` and every NEON
   emitter are never called at `v1`: 20 to 40 lines.

- Subtotal: about 500 to 800 lines. Effort: one part, the size of part
  21 or 22.

### Group 2: SIMD and the C ABI at `v1`

7. Memory-only vector locals at `v1` (no `vector_reg`): 80 to 150 lines.
8. Scalar per-lane lowering of all 56 operations: 1,200 to 1,800 lines.
9. A `layout.abi.Target.arm32v1` placement (if the LLVM-compatible ABI
   is chosen):
   - lanes as words;
   - the even-register start;
   - result pointer for `u8x16`/`u16x8`, r0 to r3 for `u32x4`/`u64x2`;
   - vector aggregates;
   - `isa.Abi.cAbi()` taking the level, and its tests.
   - 200 to 350 lines.

- Subtotal: about 1,500 to 2,300 lines. Effort: one large part, the size
  of part 18 or bigger.

### Group 3: targets, detection, objects, glue, CI, docs

10. `arm32v1linux`/`arm32v1musl` in `RocTarget` and every switch, the
    contract (`arm1176jzf_s`, `{v6kz, vfp2}`; default level adds
    `{v7a, vfp3, neon}`), help text, CLI target lists and tests:
    200 to 300 lines.
11. arm32 host detector in `host_cpu.zig` (`AT_HWCAP`), with its
    compile-time coverage check and tests: 80 to 120 lines.
12. ELF attributes per level (`elf.zig:1121-1139`): 30 to 60 lines.
13. `dev_object_targets`, the test platforms' `v1` cross targets,
    `EmbeddedTargetObjects`, and platform `targets:` entries:
    100 to 200 lines.
14. Glue: C `v1` branch, Rust and Zig glue runtime targets for ARMv6,
    and locks: 60 to 150 lines.
15. CI: `-cpu arm1176` lanes, the floor scan, qemu CPU checks:
    150 to 300 lines.
16. Docs: `design.md` arm32 sections and target floors, `CpuLevel`,
    `limitations.md`, RFCs: 100 to 200 lines.

- Subtotal: about 700 to 1,300 lines. Effort: one part.

### Total

- About 2,700 to 4,400 lines, so roughly 3,000 to 4,500 with review
  fixes.
- About three parts, each under the 2,000-line review limit except
  possibly group 2.

## 7. How it fits the plan

- Three follow-up PRs after the main arm32 PR merges, in this order:
  1. the arm32 CPU level in the backend (group 1). It is tested by unit
     and oracle tests at `v1`, with no user-visible target;
  2. SIMD and the C ABI at `v1` (group 2);
  3. `arm32v1*` targets, detection, objects, glue, CI and docs (group
     3). This is where users can reach it.
- This order needs no temporary code: nothing is user-visible until
  every operation works at `v1`.
- **Before or after the collapse.** The collapsed branch is already about
  24,000 lines (README "Ultrareviews", as of 2026-12-09).
  - Since then: the main arm32 PR is upstream PR 14096 (fork PR #79),
    open for review, dev backend only, without ARMv6. If ARMv6 is ever revisited,
    only "after" is left.
  - Before: one upstream PR covers all of arm32. It gets bigger, and the
    review plan (5 review PRs) has to grow.
  - After: a follow-up upstream PR once the main one merges. Upstream
    reviews the twin as its own decision, and the main PR doesn't wait
    on it.
  - Suggestion: after. It's a new target pair, which upstream should
    agree to on its own.
- The testing plan would gain an ARMv6 board run, if one is available.

## 8. Open decisions for the owner

**Answered (2026-12-13):** none of these need an answer. ARMv6 Linux boards
are not supported.

1. **One floor or a twin?** Recommended: the twin (3.5, A).
2. **Target names.** Proposed: `arm32v1linux` and `arm32v1musl`, after
   `x64v1*`/`arm64v1*`.
3. **The vector C ABI at `v1`.**
   - LLVM-compatible (lanes in core registers, as Zig, Clang and Rust do,
     and as upstream's `wasm32v1` copies LLVM).
     - Cost: GCC-built hosts mismatch.
     - Benefit: matches Zig glue and `zig cc`, which the repo's hosts
       use.
   - AAPCS VFP registers (as GCC does; today's placement unchanged).
     - Cost: Zig and Clang hosts mismatch, so the Zig glue would need a
       non-`@Vector` form.
     - Benefit: no new ABI code.
   - Suggested: LLVM-compatible.
4. **C glue at `v1`.** Generic `vector_size(16)` typedefs with a comment
   naming the compiler split, or keep `#error` for vectors at `v1`.
5. **Where in the plan.** Parts 23 to 25 before the collapse, or a
   follow-up PR after the main one merges (suggested).
6. **Hardware.** Is a Pi 1 or Zero available for the testing plan? If
   not, ARMv6 is checked only under qemu.
7. **Scope of the claim.** Also state that the `v1` level covers
   NEON-less and VFPv3-D16 ARMv7 (Debian armhf-class boards)? That
   costs no extra code, but adds a claim to test.
8. **Constant materialization at `v1`.** `mov` + `orr` (no data in code;
   suggested) or literal words (fewer instructions for some values, but
   adds data to the code stream and a relocation-free literal form).

## 9. Re-estimate: ARMv6 in addition to ARMv7 (A) or instead of it (B)

- **Date:** 2026-12-22, at `d42e0d80ea`, an earlier commit of the arm32 PR.
- **This is a re-estimate, not a change of decision.** The owner's
  decision of 2026-12-13 ("no ARMv6") stands until the owner changes it.
- ARMv6-M (Cortex-M0) is a separate goal and is out of scope here.
- Who an ARMv6 floor would reach is in
  [armv6-device-coverage.md](armv6-device-coverage.md). This section is
  only the cost.
- Nothing was built. Estimates are lines changed (added plus deleted)
  and working days, including the full per-commit check list and one
  review round. They are rough.

### 9.1 The options

**A. ARMv6 in addition to ARMv7 (a `v1` twin).**

- What:
  - keep `arm32linux`/`arm32musl` at ARMv7-A + VFPv3-D32 + NEON;
  - add `arm32v1linux`/`arm32v1musl` at ARMv6KZ + VFPv2-D16, as
    `x64v1*`/`arm64v1*`/`wasm32v1` do;
  - the backend picks ARMv6 forms from the run-time `CpuLevel`, as
    x86_64 `v1` does (32 `cpu_level == .v1` sites in `LirCodeGen.zig`
    (tip)).
- Cost:
  - about 3,300 to 4,900 lines, 23 to 33 working days (9.2);
  - two more targets in every table, an arm32 host CPU detector, a
    second C ABI target;
  - two more embedded object sets in `roc` (size not measured);
  - five more qemu CI shards, or the `v1` lane nightly only.
- Benefit:
  - ARMv7 programs keep today's code, size and speed exactly;
  - follows upstream's twin pattern, and `CpuLevel`'s stated purpose
    for the default level (`src/target/mod.zig:279-283` (tip));
  - purely additive after the main PR merges: nothing already reviewed
    is rewritten;
  - the CPU-floor check can tell an ARMv6 user which target to use.

**B. ARMv6 instead of ARMv7 (one lower floor).**

- What:
  - `cpuContract` for both arm32 targets becomes `arm1176jzf_s` with
    `{v6kz, vfp2}`;
  - every ARMv7 form is replaced in place, with no level switch;
  - the NEON lowering is replaced by an ARMv6 one and deleted.
- Cost:
  - about 3,400 to 5,300 lines touched (2,400 to 3,800 added, 1,000 to
    1,500 deleted), 17 to 24 working days (9.2);
  - every 32-bit ARMv7/ARMv8 Pi (Pi 2 to 5) gets slower SIMD and
    slightly bigger code (9.3);
  - rewrites code the main PR's reviewers just read (the NEON lowering,
    veneers, the address sequence);
  - contradicts `CpuLevel`'s stated purpose for the default level;
  - all 11 arm32 snapshot files change.
- Benefit:
  - one arm32 target that runs on every Pi with a 32-bit OS: the
    simplest story for a beginner with a Pi Zero;
  - no new targets, no host detector, no level plumbing, one qemu lane;
  - matches how Raspberry Pi OS 32-bit itself is built.

**C. Still no ARMv6 (the decision of 2026-12-13).**

- What: no code. The arm32 PR documents the floor, and its CPU-floor check
  names the Pi 1, Zero and Zero W in its message.
- Cost: Pi 1, Zero and Zero W owners can't run Roc programs.
- Benefit: no work, no review, no CI time; the main PR lands as is.

### 9.2 Work and size

**A, as three follow-up PRs after the main PR merges:**

1. The CPU level in the arm32 backend, no user-visible target:
   - `Emit`/`CodeGen` take the level; the comptime floor check
     (`Emit.zig:398-416` (tip)) becomes per level;
   - `movRegImm32` at `v1`: `mov`/`mvn` + up to three `orr`/`bic`;
   - `pcRelAddress`, its patch, the in-image veneer and the extern stub
     at `v1` (forms in 3.12); island sizes per level; the code path for
     `R_ARM_REL32`, which the writer, run image and loader already have;
   - ctz without `rbit`;
   - register masks and vector memory ops per level;
   - ELF attributes per level (`object/elf.zig:1310-1329` (tip));
   - the sljmp test helper without `movw`/`movt`;
   - an oracle pass with `-mcpu=arm1176jzf_s`.
   - About 700 to 1,000 lines; 7 to 10 days. (2026-12-09 estimate:
     600 to 900. Veneers and stubs add work; `R_ARM_REL32` plumbing
     already exists and saves some.)
2. SIMD and the C ABI at `v1`:
   - vectors in 16-aligned stack slots;
   - ARMv6 SIMD32 instructions for 8- and 16-bit lanes, per lane
     elsewhere, for all operations of the SIMD RFC (56 there; not
     recounted at the tip);
   - a `layout.abi.Target.arm32v1` placement.
   - About 1,700 to 2,500 lines; 10 to 14 days. Unchanged. May split
     at the 2,000-line review limit.
3. Targets and the rest:
   - `arm32v1linux`/`arm32v1musl` in `RocTarget` and every switch; the
     contract; the twin tests and their design text;
   - an `AT_HWCAP` host detector (`src/target/host_cpu.zig:110`, `:187`
     (tip));
   - the CPU-floor check per target;
   - `dev_object_targets` (`build.zig:371-379` (tip)), the shim's
     compiler-rt, the test platforms' queries;
   - glue: a C branch for ARMv6, the Rust ARMv6 triple
     (`arm-unknown-linux-musleabihf`), Zig glue checks;
   - CI: the `-cpu arm1176` lanes (five shards today, or nightly only),
     a floor scan of `v1` binaries;
   - docs: `design.md` arm32 sections and target floors.
   - About 900 to 1,400 lines; 6 to 9 days. (Was 800 to 1,300: the
     CPU-floor check, the shim's compiler-rt and the larger CI shard set
     are new.)
- **Total A:** about 3,300 to 4,900 lines; 23 to 33 working days.

**B, as two or three follow-up PRs after the main PR merges:**

1. ARMv6 forms in place: the same items as A's first PR, without a
   level, plus the D16 register masks. About 500 to 800 lines; 5 to 7
   days.
2. SIMD at ARMv6 replacing NEON:
   - the same ARMv6 lowering as A's second PR: 1,500 to 2,300 lines
     added;
   - delete the NEON driver, the 18 emitters and their oracle lines:
     about 1,000 to 1,500 lines deleted (not counted exactly);
   - the vector C ABI decision (9.4, risk 2).
   - 9 to 13 days.
3. The floor itself: contract `arm1176jzf_s`/`{v6kz, vfp2}`, its test,
   `CpuLevel`'s doc, the floor check (`HWCAP_VFP`), the qemu lanes moved
   to `-cpu arm1176` plus one `cortex-a9` smoke lane, the unit and eval
   `-Dcpu`, the Rust triple, the C glue branch, 11 snapshot files,
   `design.md`. About 400 to 700 lines; 3 to 4 days.
- **Total B:** about 3,400 to 5,300 lines touched; 17 to 24 working
  days.
- B is cheaper in days mainly because it has no targets, host detector
  or level plumbing. It isn't smaller in lines, because it deletes the
  NEON code too.

### 9.3 What each does to ARMv7 programs

**A:** nothing. `arm32linux`/`arm32musl` code is byte-for-byte what it is
today. Only `roc` itself grows (two embedded object sets; not measured).

**B:** every arm32 program, on every Pi 2 to 5 running a 32-bit OS:

- Code size (from the instruction forms; not measured on real
  programs):
  - a PC-relative address: 12 to 16 bytes, plus one taken branch;
  - an extern stub: 12 to 16 bytes; in-image veneers stay 12;
  - a constant that is no modified immediate: today 4 or 8 bytes
    (`movw`, `movt`); at ARMv6 8 to 16 bytes (`mov` + up to three
    `orr`). How many constants need 3 or 4 instructions is not
    measured;
  - ctz: 2 to 4 instructions.
- Speed:
  - SIMD: each NEON operation (one to a few instructions on q
    registers) becomes stack loads, SWAR or per-lane A32 code and
    stores. Expected several times slower on SIMD-heavy code; not
    measured;
  - vectors live in memory, not q registers: more loads and stores;
  - builtins, the Boxy runtime, compiler-rt and musl get built for
    ARMv6, so LLVM can't use `movw`/`movt`, NEON or `dmb` in them.
    Expected a few percent; not measured;
  - the ARMv6 atomics barrier is `mcr p15, 0, r, c7, c10, 5`. On ARMv8
    CPUs running 32-bit code (Pi 3 to 5) it is a deprecated
    instruction. Under a 64-bit kernel it may trap and be emulated,
    which is slow. Not verified; it affects atomic reference counting
    only.
- Scalar float code doesn't change: every VFP form the backend emits is
  VFPv2 on d0 to d15.

### 9.4 Risks

Both A and B:

1. **The ARMv6 SIMD lowering** is the largest and riskiest item: r0 to
   r10 for lanes, 64-bit lanes as pairs, every operation exact. The
   SIMD corpus under `-cpu arm1176` covers it.
2. **The vector C ABI without NEON is split between compilers**
   (checked 2026-12-13): GCC passes a 128-bit vector in VFP registers,
   Clang/Zig/Rust pass it lane by lane in core registers.
   - Under A, `arm32v1` picks one; hosts from the other compiler
     mismatch.
   - Under B it is sharper: keeping today's VFP-register placement
     keeps NEON-built hosts on Pi 2 to 5 working and matches GCC on
     ARMv6, but Zig and Clang hosts built for ARMv6 mismatch. Picking
     the LLVM rule breaks today's NEON-built hosts.
3. **qemu is not an ARM1176.** It checks instructions, but how it models
   the VFP11's kernel-assisted subnormal cases and ARMv6 alignment is
   not verified. Only a Pi 1 or Zero run settles that.
4. **Upstream acceptance.** Ask before writing code. A adds two targets;
   B slows every 32-bit Pi.

A only:

5. Binary size of `roc` and CI time (five more qemu shards, or nightly
   only).

B only:

6. It rewrites merged, reviewed code, and every ARMv7 user pays for it.
7. The CP15 barrier on ARMv8 CPUs in 32-bit mode (9.3, not verified).

### 9.5 Testing

- **qemu:** `qemu-arm-static -cpu arm1176` exists (qemu 8.2.2) and runs
  ARMv6 code. Checked at the tip's forms:
  - `movw` raises SIGILL under `arm1176`;
  - an `add pc` to a Thumb function interworks under `cortex-a9` but not
    under `arm1176`;
  - the proposed veneer, extern stub and PC-relative forms gave the
    right results under both.
- **A:** every qemu step twice: `cortex-a9` for the default level,
  `arm1176` for `v1`. Plus a floor scan of `v1` binaries (no `movw`,
  `movt`, `rbit`, NEON, d16 to d31, VFPv3-only forms), a second oracle
  pass, and per-level unit tests.
- **B:** every qemu step moves to `arm1176`. Keep one `cortex-a9` lane
  (linked tests, SIMD corpus) for ARMv7's differences (interworking,
  alignment).
- **Hardware** (not in any plan; each Pi run needs the owner's OK):
  - a Pi Zero or Pi 1 on Raspberry Pi OS 32-bit Lite: every arm32
    suite, `/proc/cpu/alignment`, `dmesg` for undefined instructions, a
    subnormal-heavy float case;
  - for B also a Pi 3, 4 or 5 on a 32-bit OS, to measure the slowdown
    with a ReleaseFast compiler.

### 9.6 Recommendation

- **For the main arm32 PR: still no ARMv6 (C).** The PR is open for
  review; neither A nor B belongs in it.
- **If ARMv6 is wanted after it merges: A, not B.**
  - A leaves every ARMv7 program exactly as it is. B makes every 32-bit
    Pi 2 to 5 pay, in SIMD speed and code size, for the Pi 1 and Zero.
  - A is additive. B rewrites code upstream has just reviewed and
    reverses the default level's stated purpose.
  - B saves about 6 to 9 days, mostly targets and CI, and has a sharper
    C ABI problem.
  - Ask upstream before writing code (risk 4).
- **Done, whatever is decided:** the CPU-floor check in the arm32 PR
  names the Pi 1, Zero and Zero W in its message, so an ARMv6 user of
  `roc` or of a program without a platform header gets a clear reason
  instead of SIGILL. Under A it would later point
  them at `--target=arm32v1musl`.
- Whether ARMv6 is worth 23 to 33 days at all depends on who it reaches:
  see [armv6-device-coverage.md](armv6-device-coverage.md).
