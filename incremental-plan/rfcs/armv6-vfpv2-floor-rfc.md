# RFC: an ARMv6 + VFPv2 CPU floor for arm32

> **Scope:** ARMv6 Linux boards (Raspberry Pi 1, Zero, Zero W), not ARMv6-M microcontrollers. Those are a goal of their own since 2026-12-21.
>
> **Decision (2026-12-13):** the owner decided not to support ARMv6. arm32 stays ARMv7-A + VFPv3-D32 + NEON. Kept for reference.
>
> **Re-estimate (2026-12-22):** "Re-estimate at the tip" below compares ARMv6 *in addition to* ARMv7 (A) and *instead of* it (B) at `d42e0d80ea`, an earlier commit of the arm32 PR. It is a re-estimate, not a change of decision. ARMv6-M (Cortex-M0) stays out of scope.

- **Status:** Draft
- **Scope:** Branch (possible later work; not in the plan yet)
- **Plan row:** none (a follow-up after the main arm32 PR merges; see
  "Recommendation")
- **Branch:** none. Research only, no code changed.
- **Fork PR:** not yet
- **Parent:** none
- **Base:** `7a684b27af`
- **Head:** `2c0d056d06` (`arm32-v2/glue`). Every `path:line` below is at
  this commit unless it says otherwise.
- **Builds on:** [armv6-floor-scope.md](armv6-floor-scope.md) (2026-12-09,
  commit `96bb33f183`). This RFC re-checks it at the restacked tip, adds
  what it left out, and turns it into decisions. It does not repeat its
  per-call-site counts unless they changed.
- **Toolchain checked:** Zig 0.17.1 (its LLVM), GCC 13
  (`arm-linux-gnueabihf-gcc`), `qemu-arm-static` with `-cpu arm1176`.
- **Date:** 2026-12-13.
- **Re-checked:** 2026-12-22, against `d42e0d80ea`, an earlier commit of
  the arm32 PR, and 2026-12-26, against the PR's head `7b22a23dff`. Read
  through git objects only. A `path:line` marked **(tip)** is at
  `7b22a23dff`; the rest are still at `2c0d056d06`.
  - The arm32 PR is upstream PR 14096, open for review: 159 commits on
    upstream `db3240967f`.
  - The estimates are from 2026-12-22 and weren't redone.
  - The floor is unchanged: `.v7a, .vfp3, .neon`
    (`src/target/mod.zig:886` (tip)), contract test at `:1381` (tip).
  - The C glue still stops with `#error` without NEON
    (`src/glue/src/CGlue.roc:1805` (tip)).
  - What changed that matters: "What changed by the tip" below.
  - The arm32 PR is dev backend only. On arm32, `roc build` uses `dev`
    by default, and `--opt=size`, `--opt=speed` and `--fuzz` are refused.
  - LLVM compiles no Roc code for arm32.

## Abstract

The arm32 dev backend today targets one CPU floor: ARMv7-A with
VFPv3-D32 and NEON, no integer divide. The Raspberry Pi 1, Zero and
Zero W are ARMv6 (ARM1176JZF-S, VFPv2, no NEON, no Thumb-2), so they
can't run anything it emits. Lowering the floor needs ARMv6 forms for
four things the backend uses: `movw`/`movt` constants, the `movw`/`movt`
PC-relative address and its two relocations, `rbit` for
count-trailing-zeros, and the whole NEON SIMD lowering with its d16 to
d31 registers. Scalar floating point needs no change. The runtime
(sljmp, trampolines, stubs, cache flush, loader) needs only one test
helper and one relocation changed. The recommended shape is a `v1`
twin, `arm32v1linux` and `arm32v1musl`, chosen by the user's target,
with SIMD lowered to ARMv6's own 32-bit SIMD instructions on core
registers. ARMv7 users keep NEON and pay nothing at run time. The
design follows upstream's existing `v1` pattern (`x64v1*`, `arm64v1*`,
`wasm32v1`): explicit target data, no run-time dispatch. Effort:
about 22 to 32 working days (2026-12-13), re-estimated at the tip as 23
to 33 days, as three follow-up PRs after the main arm32 PR merges. One
lower floor instead (B) is about 17 to 24 days, and costs every ARMv7
user SIMD speed ("Re-estimate at the tip").

## Problem

- The current floor is written in four places that agree:
  - the CPU contract: `.v7a, .vfp3, .neon` (`src/target/mod.zig:877-882`);
  - the `CpuLevel` doc (`src/target/mod.zig:293-297`);
  - the encoder's compile-time floor check (`src/backend/dev/arm32/Emit.zig:398-416` (tip));
  - the ELF build attributes (`src/backend/dev/object/elf.zig:1310-1329` (tip)).
- The request named "ARMv7-A + VFPv3-D16 with optional NEON" as today's
  floor. That isn't what the code says:
  - NEON is required, not optional (`Emit.zig:409-410`).
  - D32 is required (`Emit.zig:411-412`), because vectors live in q8 to
    q15 (`arm32/CodeGen.zig:71-77`).
  - ARMv7-A + VFPv3-D16 without NEON is the Debian armhf floor (below),
    not ours.
- The boards this would unlock:
  - Pi 1, Pi Zero and Zero W use the BCM2835 with one ARM1176JZF-S core
    ([Raspberry Pi processors page](https://www.raspberrypi.com/documentation/computers/processors.html)).
  - Raspberry Pi OS 32-bit images say they support "All Raspberry Pi
    models", and the Legacy 32-bit images name the Zero, Zero W, 1A+
    and 1B+ ([Raspberry Pi OS page](https://www.raspberrypi.com/software/operating-systems/),
    read 2026-12-13).
  - The 64-bit images don't list the Pi 1, Zero or Zero W.
- Without this work no Roc program built for `arm32musl` runs on those
  boards. Since the arm32 PR's CPU-floor check, `roc` and programs without a
  platform header print why and exit. A program with a platform host still
  dies with SIGILL at its first `movw`, unless the host checks the CPU.

### Breakages you can run

Commit `2c0d056d06`. No arm32 build was run for this RFC (no build
machine was free that day). These use only `zig cc` and qemu, from any
directory.

1. A `movw` is illegal on ARMv6:

   ```
   printf '.syntax unified\n.arm\nmovw r0, #1\n' > t.s
   zig cc -target arm-linux-musleabihf -mcpu=arm1176jzf_s -c t.s
   ```

   - Got: `error: instruction requires: armv6t2`.
   - The scope note also ran a lone `movw` under `qemu-arm-static -cpu
     arm1176`: SIGILL (scope note 3.1).
   - Cause: `Emit.movRegImm32` (`Emit.zig:617-627`) and
     `Emit.pcRelAddress` (`Emit.zig:1062-1069`).

2. The same check, run on each instruction family the backend or
   runtime might use (one `zig cc -mcpu=arm1176jzf_s` assemble each):

   - Rejected: `movw`, `movt`, `rbit`, `mls`, `ubfx`, `bfi`, `bfc`,
     `sdiv`, `dmb`, `dsb`, `isb`, `pldw`, `vmov.f32 s0, #1.0`,
     `vadd.f64 d16, ...`, `vcvtb`, `vfma`.
   - Accepted: `mcr p15, 0, rX, c7, c10, 5` (the ARMv6 barrier),
     `ldrex`/`strex`, `ldrexb`, `ldrexd`/`strexd`, `clrex`, `pld`,
     `vldmia r0, {d0-d7}`, `vmov r0, r1, d15`, `vmov.32 r0, d1[1]`,
     `nop`, `yield`, `ldrd`, `umaal`, `rev`, `clz`, `sxth`, `uxtb16`,
     `blx r0`, `bx lr`, `vcvtr`, `vmsr fpscr`, and the ARMv6 SIMD32
     family (`uadd8`, `sel`, `usad8`, `ssat`, `usat16`, `qadd16`,
     `smlad`, `pkhbt`).

3. LLVM's assembler is not a complete oracle for VFP levels:

   - It accepted `vcvt.f64.s32 d0, d0, #16` (fixed-point VCVT, a VFPv3
     instruction) at `-mcpu=arm1176jzf_s`.
   - The same instruction, built into a static program, raised SIGILL
     under `qemu-arm-static -cpu arm1176`.
   - The backend never emits it (no emitter exists; see the list of
     `pub fn`s in `Emit.zig`), so this only matters for the oracle
     method (D7).

4. Debian-family armhf userlands are ARMv7:

   ```
   zig cc -target arm-linux-gnueabihf -mcpu=arm1176jzf_s -o hg h.c
   qemu-arm-static -cpu arm1176 -L /usr/arm-linux-gnueabihf ./hg
   ```

   - Got: SIGILL. With `-cpu cortex-a9` it prints `hi`.
   - Ubuntu's cross `ld-linux-armhf.so.3` states `Tag_CPU_arch: v7`,
     `Tag_THUMB_ISA_use: Thumb-2`, `Tag_FP_arch: VFPv3-D16`, and has 255
     `movw`/`movt`.
   - So `arm32linux` programs on ARMv6 need Raspberry Pi OS's own glibc,
     not Debian's. The program itself built fine for ARMv6 (attributes
     `v6`, `Thumb-1`, `VFPv2`).
   - The static musl build of the same program runs under
     `-cpu arm1176`.

## What this enables

- Roc programs on Pi 1, Zero and Zero W running Raspberry Pi OS 32-bit
  (follows directly).
- Roc programs on ARMv7 boards without NEON or with only VFPv3-D16,
  for example some Cortex-A9 and Cortex-A5 parts: VFPv3-D16 is a
  superset of VFPv2 (follows directly, but is a claim to test; D2).
- Alpine's and Raspberry Pi OS's ARMv6 hard-float userlands as targets
  (follows directly, untested). Alpine's own page refused automated
  reads (HTTP 403), so its armhf baseline is not verified here.
- An `arm32v1` C-ABI target in `layout.abi` that LLVM builds for arm32
  could reuse later (possible later, not planned). The arm32 PR has no
  LLVM build for arm32.
- Running `roc` itself on a Pi Zero (possible later, not planned; scope
  note 3.9 found it likely impractical at 512 MB).

## Background

### The two floors, from Zig's target data

Checked in `lib/std/Target/arm.zig` of Zig 0.17.1.

- `arm1176jzf_s` = `slowfpvmlx`, `v6kz`, `vfp2` (`arm.zig:1819-1827`).
  `slowfpvmlx` is tuning only.
- `v6kz` = `has_v6k` + `trustzone` (`arm.zig:1155-1161`). No `has_v6t2`,
  so no Thumb-2 and no ARMv6T2 instructions (`arm.zig:586-593`).
- `vfp2` = `fp64` + `vfp2sp` (`arm.zig:1617-1623`). No `d32`, no `neon`.
- `v7a` brings `db` (barriers), `dsp`, `has_v7` and `neon`
  (`arm.zig:1195-1205`); `neon` pulls in `vfp3` (`arm.zig:870-875`),
  and `vfp3` pulls in `d32` (`arm.zig:1632-1660`).
- Zig's arm `baseline` model is `v7a` (`arm.zig:1947-1953`); `generic`
  has no features (`arm.zig:2569-2573`).
- `arm1136jf_s` is plain `v6` + `vfp2` (`arm.zig:1787-1795`): ARMv6
  without the K extensions.

### Distribution conventions

- **Debian armhf:** "requires at least an Armv7 CPU with Thumb-2 and
  VFP3D16"; NEON not required; ARMv6 + VFPv2 "will not be supported"
  ([Debian wiki, ArmHardFloatPort](https://wiki.debian.org/ArmHardFloatPort)).
- **Raspbian / Raspberry Pi OS 32-bit:** "compiled for the ARMv6+VFP
  CPU" with `-march=armv6 -mfpu=vfp -mfloat-abi=hard`, because Debian
  armhf needs a later architecture than the Pi 1 has
  ([Raspbian FAQ](https://www.raspbian.org/RaspbianFAQ)).
- Both are hard-float (AAPCS32 VFP variant) and use the same loader
  name, `ld-linux-armhf.so.3` (`src/target/mod.zig:223`). So one Roc
  `Abi` (`arm32_aapcs_vfp`, `src/backend/dev/isa.zig:69`) covers both.
- Soft-float armel is a different ABI and no current Pi userland needs
  it (out of scope).

### VFPv2 against VFPv3-D16

- VFPv3 adds `vmov` immediate, fixed-point `vcvt`, and optionally d16
  to d31 (ARM ARM, DDI 0406C, "VFP extension versions"; not re-read
  here, but confirmed by the assembler for `vmov` immediate and by
  qemu for fixed-point `vcvt`).
- The backend's scalar float emitters are all VFPv2 forms on d0 to d15
  (scope note 3.2; `Emit.zig` `vaddF32` through `vpop`): add, sub, mul,
  div, sqrt, abs, neg, compare, `vmrs APSR_nzcv`, the round-toward-zero
  `vcvt` forms, core moves, `vldr`/`vstr`, `vpush`/`vpop`.
- Scalar floats use d0, d2, d4, d6 (`arm32/CodeGen.zig:69`) and save
  d8 to d15 (`arm32/Call.zig:78`). All exist on VFPv2.
- **Subnormals.** The ARM1176's VFP11 passes some subnormal and NaN
  cases to support code in the kernel when flush-to-zero is off
  (ARM1176JZF-S TRM, DDI 0301, VFP chapter; Linux `arch/arm/vfp/`).
  Results stay IEEE 754, only slower. Not verified here.
- **RunFast mode** (flush-to-zero plus default NaN) would avoid the
  bounces but changes results. Roc pins bit-identical results
  (`design.md:35319-35330`), so Roc must never set it. The backend
  never writes FPSCR (no `vmsr` emitter), so Linux's default stays.
- **Short vectors** (FPSCR LEN/STRIDE) are VFPv2-era. AAPCS32 requires
  LEN = 0 at calls, and the backend never changes it. No impact.

### ARMv6 has its own SIMD

- ARMv6 added 32-bit SIMD on core registers: `uadd8`, `usub8`,
  `uqadd8`, `qsub16`, `uhadd8`, `sel`, `usad8`/`usada8`, `ssat16`,
  `usat16`, `smlad`, `smuad`, `pkhbt`, `uxtb16` and others (ARM ARM
  DDI 0406C, "Parallel addition and subtraction instructions"; the
  assembler accepted each at `arm1176jzf_s`).
- `uadd8` ran correctly under `qemu -cpu arm1176`
  (`0x01FF7F80 + 0x01010101` gave `0x02008081`).
- The scope note proposed one scalar lane at a time. These instructions
  do four 8-bit or two 16-bit lanes per instruction, which matters
  for D5.

### What changed since the scope note

- The stack was restacked onto `arm32-v2/*`. Line numbers moved; the
  facts in scope note 3.1 to 3.8 still hold at `2c0d056d06`.
- `movRegImm32` call sites: 145 outside the encoder and oracle (was
  135).
- New runtime code the scope note did not cover, now checked (next
  section): sljmp, `rocCallTrampoline`, the eval stack switch, the
  cache flush, `HostSplice` stubs and the relocatable loader's arm32
  support.
- `zig build run-test-arm32-unit` now runs the sljmp, base and loader
  unit tests under qemu (`build.zig:2293`, `:4954-4957`). The sljmp
  test helper uses `movw`/`movt`, so that lane breaks under
  `-cpu arm1176` (inventory item 9).
- The relocatable loader applies only the dev backend's arm32
  relocation kinds (`vendor/relocatable_loader/elf.zig:308-315`). A new
  PC-relative relocation must be added there too (inventory item 2).
- New findings: the ARMv6 SIMD32 lowering (D5), the LLVM assembler gap
  (Breakage 3, D7), the Debian armhf loader (Breakage 4), and the
  floor's correct name (Problem).

### What changed by the tip (2026-12-22, checked again 2026-12-26)

- **Branch islands and veneers:** new `movw`/`movt` users, and the
  extern stub's `add pc` interworking is ARMv7-only (inventory 15).
- **`.ARM.exidx` unwind tables:** no ARMv7 dependency (inventory 16).
- **AAPCS32 register budget:** unchanged. r0 to r10 allocatable, r11
  frame pointer, r12 scratch, LR for far addresses and constants
  (`design.md:35008-35017` (tip)). Scalar float registers all exist on
  VFPv2-D16.
- **NEON SIMD lowering:** still the only one; 98 emitter calls (was 119).
- **Glue:** C `#error` without NEON (`CGlue.roc:1805` (tip)); Rust
  refuses vectors on 32-bit Arm with `compile_error!`
  (`RustGlue.roc:1480-1490` (tip)); Rust runtime triple
  `armv7-unknown-linux-musleabihf` (`build.zig:3843` (tip)).
- **The shim's `__aeabi_*` runtime:** built per target query (inventory
  13).
- **CI:** five arm32 shards per pull request (inventory 18).
- **CPU-floor check:** in the PR (`4a825c160d`); it would need a per-level
  mask (inventory 17).
- **`R_ARM_REL32`:** already plumbed through writer, loader and run
  image, so the PC-relative work is smaller (inventory 2).
- **`movRegImm32`:** 147 call sites (was 145).

## Inventory: what depends on ARMv7, VFPv3-D32 or NEON

Each item: where, the ARMv6 replacement, cost, test impact.

1. **`movw`/`movt` constants.**
   - Where: `Emit.movRegImm32` (`Emit.zig:617-628` (tip)), 147 call
     sites at the tip (was 145), including `emitAddImm`
     (`Emit.zig:365` (tip)) for out-of-range offsets.
   - Replacement: `mov` + up to three `orr` with modified immediates
     (four always suffice), or `mvn` + `bic`; or a literal load (D3).
   - Cost: up to 4 instructions instead of 2 for values that need it.
     Not measured how many constants need 3 or 4.
   - Tests: oracle entries; unit tests per level; every SIMD and float
     constant path runs it.
2. **The PC-relative address.**
   - Where: `Emit.pcRelAddress` (`Emit.zig:1062` (tip)), 23 uses at the
     tip, tests included (`LirCodeGen.zig:15161`, `:15218`, `:15285`,
     `:26801`; `CodeGen.emitLoadDataAddress`, `arm32/CodeGen.zig:659`;
     `emitDirectCall`, `arm32/CodeGen.zig:540` (all tip)).
     In-place patch `CodeGen.patchPcRelAddress` (`arm32/CodeGen.zig:629`
     (tip)), used at `LirCodeGen.zig:22964` and `:28449` (tip).
   - New at the tip: veneers and extern stubs in branch islands
     (`arm32/CodeGen.zig:599-625` (tip)) use `movw`/`movt` directly, and
     the extern stub's `add pc` relies on ARMv7 interworking (item 15).
   - Relocations: `R_ARM_MOVW_PREL_NC`/`R_ARM_MOVT_PREL` in
     `object/elf.zig:88-89`, `:604-607`; `Relocation.zig:27-60`,
     `:260-261`; `RunImage.zig:172-174` (format v13, `:35`);
     `machine_code_shim/main.zig:274-275`, `:301-302`; the loader
     (`vendor/relocatable_loader/elf.zig:313-314`, `:499-500`,
     `arm.zig:24-36`).
   - Replacement: `ldr rd, [pc, #4]`; `add rd, pc, rd`; `b` over the
     literal; `.word S - P` with `R_ARM_REL32` (D4). The same
     inline-literal shape already exists for expect sites
     (`LirCodeGen.zig:25480-25492`, `Emit.literal32` at `Emit.zig:997`).
   - Cost: 16 bytes instead of 12; one extra branch.
   - At the tip `R_ARM_REL32` is already plumbed: the ELF writer maps
     arm32 to it (`object/elf.zig:383-388` (tip), used by `.eh_frame`),
     the loader applies it with its REL addend
     (`vendor/relocatable_loader/elf.zig:311`, `:328` (tip)), and the
     run image has `linked_data_rel32` (`RunImage.zig:173` (tip),
     format v14 at `:36`). What remains is the arm32 code path, the
     shim's arm32 apply and the in-place patch.
   - Tests: link smoke, run image, shim, loader unit tests, and the
     patch test (`arm32/CodeGen.zig:1240-1250`).
3. **`rbit` in count-trailing-zeros.**
   - Where: `emitWordCtz` (`LirCodeGen.zig:11869-11878` (tip)), and
     64-bit ctz tests at `:32705-32733`, `:34465` (tip).
   - Replacement: `sub t, x, #1`; `bic t, t, x`; `clz t, t`;
     `rsb dst, t, #32`. Gives 32 for zero with no branch.
   - Cost: 4 instructions instead of 2, one temporary.
   - Tests: a ctz case table at both levels, zero included.
4. **`mls`, `ubfx`, `sbfx`.**
   - Where: `Emit.zig:843`, `:963`, `:968`. No callers outside the
     encoder and oracle (grep, 0 uses).
   - Replacement: none needed. Assert they are never called at `v1`.
5. **NEON SIMD lowering.**
   - Where: the driver's NEON helpers (`LirCodeGen.zig:6413`,
     `:7651-7823` (tip)) and 88 NEON emitter calls in `LirCodeGen.zig`
     plus 10 in `arm32/CodeGen.zig` (tip; was 119 in all). The 18 NEON
     emitters, `Emit.zig:1526-1830` (tip).
   - Replacement: memory-resident vectors and an ARMv6 lowering (D5).
   - Cost: the largest item; see Discussion.
   - Tests: the SIMD differential corpus at `v1` under `-cpu arm1176`.
6. **Vector registers and memory ops.**
   - Where: `VECTOR_ONLY_FLOAT_MASK` d16 to d30 and `allocVector`
     (`arm32/CodeGen.zig:75-80`, `:155` (tip)); `emitLoadV128`,
     `emitStoreV128`, `emitMoveV128` use `vld1`/`vst1`/`vorr q`
     (`arm32/CodeGen.zig:736-805` (tip)); `NUM_FLOAT_REGS = 32` (`:64`
     (tip)); `CALLER_SAVED_FLOAT` lists d16 to d31 (`arm32/Call.zig:71-75`
     (tip)).
   - Replacement at `v1`: no vector ever in a register (an invariant);
     moves become `ldm`/`stm` of four words.
   - Tests: the masks' tests (`arm32/CodeGen.zig:780-800`,
     `arm32/Call.zig:119-131`) per level.
7. **Barriers and exclusives.**
   - The backend emits no `dmb`/`dsb`/`isb`/`ldrex`/`strex`/`clrex`
     (grep over `src/backend/dev/arm32/`, 0 hits). Atomic RC goes
     through helpers.
   - The builtins' atomics compile, at `arm1176jzf_s`, to
     `ldrex`/`strex` and the CP15 barrier (scope note 3.6). `ldrexd`,
     `strexd` and `clrex` are ARMv6K, so they exist on the ARM1176
     (assembler, and `ldrexd` + `clrex` ran under `-cpu arm1176`).
   - The instruction-cache flush calls the Linux `cacheflush` syscall
     on arm (`src/backend/dev/instruction_cache.zig:15-21`), which the
     kernel provides on ARMv6 too. Only the aarch64 path uses
     `dsb`/`isb` (`:153-170`).
   - Replacement: none.
8. **`ldrd`/`strd`, alignment, `pld`.**
   - The backend emits no `ldrd`/`strd` (0 callers of `ldrdRegMem`,
     `strdRegMem`) and no `pld`.
   - ARMv6 with SCTLR.U set (as Linux sets it) allows unaligned
     `ldr`/`ldrh`; `ldrd`, `ldm`, `vldr` need word alignment (ARM ARM
     DDI 0406C, Appendix on ARMv6 differences; not re-read here).
   - A `v1` vector op uses `ldr`/`ldm` on 16-aligned slots and
     byte/half/word loads on list data. The SIMD `load` from a
     `List(U8)` at any offset must use byte loads or unaligned `ldr`
     only (D5).
   - Tests: Pi Zero runs read `/proc/cpu/alignment` (Testing).
9. **The runtime.**
   - sljmp: `stmia`/`vstmia d8-d15`/`bx lr` (`src/sljmp/linux.zig:145-167`
     (tip)), all ARMv6 + VFPv2. Its test helper uses `movw`/`movt`
     (`linux.zig:197-204` (tip)): replace with `ldr =` or `mov`/`orr`.
   - `rocCallTrampoline`: `push`, `vldmia {d0-d7}`, `blx`, `vstmia
     {d0-d3}` (`src/eval/host_trampoline.S:256-268` (tip)). ARMv6-legal.
   - The eval stack switch: `push`/`blx`/`pop` (`src/base/eval_stack.zig:207-221`).
     ARMv6-legal.
   - `HostSplice` and run-image jump stubs: `ldr pc, [pc, #-4]`
     (`src/backend/dev/HostSplice.zig:496-504`,
     `machine_code_shim/main.zig:908` (tip)). ARMv5T interworking; legal.
   - The cache-flush self-test writes `mov r0, #v; bx lr`
     (`instruction_cache.zig:192-193`). Legal.
   - Signal context SP read (`src/base/signal_handler.zig:417`): no
     instruction. No change.
10. **Interworking and Thumb.**
    - `bx`/`blx` register forms (`Emit.zig:1019-1030`), `R_ARM_CALL`,
      and the stubs' `ldr pc` all work on ARMv6 (ARMv5T rules).
    - The loader decides Thumb from the symbol's type
      (`vendor/relocatable_loader/elf.zig:512-530` (tip), `armThumbBit`). ARMv6 hosts
      built by GCC default to A32 but may be Thumb-1; the rules are the
      same.
    - Except the extern stub's `add pc` (item 15): an ALU write to PC
      interworks only from ARMv7.
11. **ELF build attributes.**
    - Fixed at ARMv7, Thumb-2, VFPv3-D32, NEONv1
      (`object/elf.zig:1310-1329` (tip)).
    - At `v1`: `CPU_arch` 6 (v6KZ), `THUMB_ISA_use` 1, `FP_arch` 2
      (VFPv2), no `Advanced_SIMD_arch`. That is what `zig cc` writes
      for `arm1176jzf_s` (checked). The attributes section becomes
      per level, so the ELF writer needs the level.
12. **VFPv3-only float forms.**
    - `vmov` immediate and fixed-point `vcvt`: no emitter exists. No
      change.
13. **Integer divide.**
    - Already absent from today's floor; `__aeabi_*` calls
      (`design.md:31272-31276`; at the tip `design.md:35035-35042`)
      are unchanged.
    - The machine-code shim's private compiler-rt
      (`src/machine_code_shim/compiler_rt.zig` (tip)) and the compiler's
      own are built for the target's LLVM query, so a `v1` target needs
      them built for the ARMv6 query. No source change expected.
14. **The LLVM backend data layout.**
    - `e-m:e-p:32:32-Fi8-i64:64-v128:64:128-a:0:32-n32-S64`
      (`src/backend/llvm/MonoLlvmCodeGen.zig:229`). It doesn't depend on
      the CPU. No change. The run shim's C ABI for vectors does change
      at `v1` (D6).
    - In the arm32 PR the LLVM backend compiles no arm32 procedures
      (`MonoLlvmCodeGen.compilesProceduresFor`,
      `MonoLlvmCodeGen.zig:15516` (tip)), so only the run shim uses
      this layout.
15. **Branch-island veneers and extern stubs** (new at the tip).
    - Where: `emitVeneerPlaceholder`, `patchVeneer`,
      `emitExternStubCode` (`arm32/CodeGen.zig:599-625` (tip));
      `BranchIslands.zig`; `design.md:35205-35239` (tip).
    - Today a veneer is `movw r12` / `movt r12` / `add pc, pc, r12`.
      An extern stub is the same with the `movw`/`movt` relocation pair,
      and relies on the `add` switching to Thumb for a Thumb symbol.
    - On ARMv6 an ALU write to PC does not interwork. Checked: an
      `add pc` to a Thumb function returned the right value under
      `qemu-arm-static -cpu cortex-a9` and garbage under `-cpu arm1176`.
    - Replacement, checked under both CPUs with correct results:
      - in-image veneer: `ldr r12, [pc, #0]` / `add pc, pc, r12` /
        `.word`, still 12 bytes (targets are always A32 Roc code);
      - extern stub: `ldr r12, [pc, #4]` / `add r12, pc, r12` /
        `bx r12` / `.word S - P` with `R_ARM_REL32`, 16 bytes.
    - The island bookkeeping takes the per-level sizes.
    - Tests: the veneer and island tests per level; the large-program
      CLI test (37 MB of code) under `-cpu arm1176`.
16. **`.ARM.exidx` unwind tables** (new at the tip).
    - `src/backend/dev/object/arm_exidx.zig` (tip) describes only core
      registers (r4 to r10, fp, lr) with `__aeabi_unwind_cpp_pr1`.
    - EHABI32 is the same on ARMv6. No change.
17. **The CPU-floor check** (in the PR, `4a825c160d`).
    - An entry function reads `AT_HWCAP`, prints a message below the floor
      and exits with status 1 (`src/target/arm32_floor_check.zig` (tip)).
      `roc` and programs without a platform header run it. Its mask is the
      target's floor:
      - today `HWCAP_NEON` (bit 12) and `HWCAP_VFPv3` (13). It leaves out
        `HWCAP_VFPD32` (19), which a 64-bit kernel doesn't report;
      - at ARMv6 `HWCAP_VFP` (6). HWCAP has no ARMv6/ARMv7 bit;
        `AT_PLATFORM` (`v6l`, `v7l`) names it if needed.
      - Bit numbers checked in the cross toolchain's `asm/hwcap.h`.
    - With a twin it needs the level, and can name the `v1` target in
      its message.
18. **CI and the unit suite** (grown at the tip).
    - Five MiniCI shards on every pull request: `linux-arm32`,
      `linux-arm32-unit`, `linux-arm32-eval-1` to `-3`
      (`src/build/minici.zig:183-187` (tip)).
    - The unit and eval lanes build with `-Dcpu=generic+v7a+vfp3+neon`
      (`design.md:35145-35155` (tip)); qemu runs `-cpu cortex-a9` in
      `build.zig:1022`, `:1028`, `:3420`, `ci/arm32_linked_tests.zig:836`,
      `:897`, `ci/check_arm32_programs.sh:26`,
      `src/cli/test/parallel_cli_runner.zig:12918`, `:22857` (all tip).
    - A `v1` lane doubles that, or runs nightly.

## Discussion

Constraints, in order:

1. **Acceptable upstream.** Upstream already has the pattern: a
   default-level target plus a `v1` twin, with the level as run-time
   data in one generator instantiation (`design.md:31148-31160`), and
   `wasm32v1` as the model for "no SIMD unit"
   (`design.md:35823-35845`). A change that copies it is the easiest
   to accept.
2. **AGENTS.md: no fallbacks, heuristics or guessing.** Choosing a
   lowering from the target's explicit `CpuLevel` is legalization, as
   x64 `v1` does (`self.cpu_level == .v1`, 31 sites in
   `LirCodeGen.zig`). Run-time CPU dispatch in generated code is ruled
   out, and `design.md:35367-35373` explains why SIMD has no seam for
   it anyway.
3. **AGENTS.md: invariants.** Emitting an ARMv6T2, VFPv3 or NEON
   instruction at `v1`, or placing a vector in a register there, is a
   compiler bug: a debug assertion, `unreachable` in release.
4. **No new environment variables.** None is needed.
5. **Bit-identical results** (`design.md:35319-35330`): every `v1`
   lowering is exact; floors change only speed.
6. **Review size:** about 2,000 lines per part.
7. **Plan order:** after the main arm32 PR merges, as follow-up
   upstream PRs (scope note section 7).

### Alternatives considered

- **Run-time dispatch** (one binary probes HWCAP and picks NEON or not).
  Rejected because AGENTS.md forbids fallbacks and heuristics, and
  inlined SIMD has no dispatch seam (`design.md:35367-35373`).
- **Out-of-line helper call per SIMD operation at `v1`.** Rejected
  because upstream removed helper-call SIMD on purpose; `wasm32v1` is
  "ordinary instruction legalization" (`design.md:35829-35833`).
- **Refuse SIMD programs at `v1`.** Rejected because "every operation
  Roc can express works at both levels ... never of rejecting the
  program" (`src/target/mod.zig:262-266`).
- **Soft-float (armel) target.** Rejected because Pi OS 32-bit is
  hard-float (Raspbian FAQ) and armel is a separate ABI no Pi needs.
- **Emit Thumb-1 for density.** Rejected because it adds an encoder for
  no correctness gain; A32 runs on every ARMv6 core.

## Decisions

### D1. Shape of the floor

- **Status:** Proposed
- **Context:**
  - Today: one level, ARMv7-A + VFPv3-D32 + NEON, no twin
    (`src/target/mod.zig:691-692`, test at `:1337-1356`).
  - The Pi 1 and Zero need ARMv6KZ + VFPv2-D16.
- **Alternatives:**
  1. **(a) Keep ARMv7 only.**
     - What: no code; keep `limitations.md` item 1.
     - Cost: Pi 1, Zero and Zero W stay unsupported.
     - Benefit: nothing to build, test or review; the collapse stays
       its current size.
     - Effort: about 0.5 day (docs only).
  2. **(b) Lower the one floor to ARMv6 + VFPv2.**
     - What: `cpuContract` becomes `arm1176jzf_s` with `{v6kz, vfp2}`;
       replace NEON with the ARMv6 lowering; delete the NEON code.
     - Cost:
       - every ARMv7 Pi (2 to 5) loses NEON SIMD; scalar or SWAR code
         is several instructions per NEON one (not measured);
       - longer constants and addresses for everyone;
       - builtins, Boxy runtime and compiler-rt built for ARMv6, so
         LLVM can't use `movw`, Thumb-2 or NEON in them;
       - part 18's NEON work (about 690 driver lines,
         `LirCodeGen.zig:7167-7850`, plus 300 encoder lines) is deleted;
       - every arm32 snapshot hash changes (11 files under
         `test/snapshots/`, for example
         `dev_object_type_module.md:103-104`);
       - contradicts the stated purpose of the default level, "to give
         the SIMD builtins native instructions"
         (`src/target/mod.zig:281-283`).
     - Benefit: one level, one qemu lane, no host detector, no new
       targets; matches Raspberry Pi OS 32-bit.
     - Effort: about 15 to 22 days (2026-12-13); 17 to 24 at the tip.
  3. **(c) A `v1` twin with a per-lane scalar SIMD lowering.**
     - What: add `arm32v1linux` and `arm32v1musl` at ARMv6KZ + VFPv2;
       keep `arm32linux`/`arm32musl` as they are. SIMD at `v1` works
       one lane at a time, like `wasm32v1`.
     - Cost: two targets in every table, a host detector, a second
       SIMD lowering, a second C-ABI variant, two more embedded object
       sets in `roc` (size not measured), a second qemu lane (about
       +21 minutes for the eval corpus, `.workspaces/timings`,
       2026-12-13).
     - Benefit: ARMv7 users keep everything; follows the twin pattern.
     - Effort: about 20 to 30 days (2026-12-13); 21 to 31 at the tip.
  4. **(d) A `v1` twin with an ARMv6 SIMD32 lowering.**
     - What: as (c), but 8- and 16-bit lane operations use ARMv6's
       parallel instructions on whole words (`uadd8`, `uqsub16`,
       `usub8` + `sel` for compare, min and max, `usad8` for sums of
       differences, `ssat16`/`usat16` for narrowing). 32- and 64-bit
       lanes, shuffles, table lookup and carryless multiply stay
       per-lane.
     - Cost: as (c), plus encoder entries for about 20 parallel
       instructions and their oracle lines; a little more review.
     - Benefit: as (c), and the most common SIMD work (byte and
       halfword lanes, the codec kernels `design.md:35311-35315` names)
       takes about a quarter of (c)'s instructions and fewer registers.
       Expected faster; not measured.
     - Effort: about 22 to 32 days (2026-12-13); 23 to 33 at the tip.
- **Recommendation:** Alternative 4, (d).
  - (b) moves the cost onto every current Pi to serve boards from 2012
    to 2017.
  - (d) costs only a few days over (c) and gives a much better `v1`.
  - (d) can land as (c) first if review size forces it: the SIMD32
    forms replace per-lane bodies one operation at a time.
- **Consequences:**
  - `design.md:35414` ("Every target for which Roc raises the
    architecture floor has a `v1` twin") and the twin-rule test comment
    (`src/target/mod.zig:1195-1205`) must say why arm32 has a twin below
    Zig's own baseline.
  - `CpuLevel.v1`'s doc, "the oldest revision of the architecture"
    (`src/target/mod.zig:268`), becomes "the oldest revision Roc
    supports".

### D2. Exactly which ARMv6

- **Status:** Proposed
- **Context:**
  - ARMv6KZ is the Pi's core. Plain ARMv6 (ARM1136) lacks the K
    extensions: `ldrexd`/`strexd`/`clrex`, the `nop`/`yield` hints.
  - The twin test requires an empty `cpu_features_add` for every `v1`
    target (`src/target/mod.zig:1231-1251`).
- **Alternatives:**
  1. **ARMv6KZ + VFPv2, model `arm1176jzf_s`.**
     - Cost: excludes ARM1136JF-S boards (rare).
     - Benefit: exactly the Pi; `zig cc -mcpu=arm1176jzf_s` is the
       oracle's flag; the add set should be empty (not verified, needs
       a build).
  2. **Plain ARMv6 + VFPv2, model `arm1136jf_s`.**
     - Cost: builtins' 64-bit atomics lose `ldrexd`; Zig falls back to
       kernel helpers or locks (not checked); `nop` must be
       `mov r0, r0`.
     - Benefit: a few more boards.
- **Recommendation:** Alternative 1.
- **Consequences:** VFPv3-D16 ARMv7 boards without NEON also meet this
  floor. State it as a claim only after a `-cpu cortex-a8`-style lane
  with NEON off is found; qemu has no such model (its `-cpu help` lists
  `cortex-a7/8/9`, all with NEON), so leave it unclaimed at first.

### D3. Constants at `v1`

- **Status:** Proposed
- **Context:** `movRegImm32` picks the instructions from the value only
  (`Emit.zig:614-616`). That rule must stay.
- **Alternatives:**
  1. **`mov`/`mvn` + up to three `orr`/`bic`.**
     - Cost: up to 4 instructions.
     - Benefit: no data in code, no relocation, no pool.
  2. **Inline literal: `ldr rd, [pc]; b +4; .word`.**
     - Cost: 3 words always, a branch, data in the instruction stream
       (as expect sites already do).
     - Benefit: fixed size.
  3. **Per-procedure literal pool (as LLVM does).**
     - Cost: pool placement within ±4 KiB, a new patch kind.
     - Benefit: smallest code.
- **Recommendation:** Alternative 1. Most constants already take one
  instruction (`ModImm`); the rest take 2 to 4 with no new machinery.

### D4. PC-relative addresses at `v1`

- **Status:** Proposed
- **Context:** Only `movw`/`movt` forms an address today (item 2).
- **Alternatives:**
  1. **Inline literal with `R_ARM_REL32`.**
     - What: `ldr rd, [pc, #4]` / `add rd, pc, rd` / `b +0` / `.word`.
       The `add` reads PC as the word's address, so the word is
       `S - P` with addend 0.
     - Cost: 16 bytes; a new relocation in ELF writer, REL addend
       check, run image (format bump), shim, loader and
       `patchPcRelAddress`.
     - Benefit: one word to patch; reuses the expect-site shape.
  2. **`mov` + `orr` chain of the offset.**
     - Cost: not relocatable by any standard ELF type.
     - Benefit: none worth it. Rejected.
  3. **Literal pool per procedure.**
     - Cost: as D3 alternative 3.
     - Benefit: 8 bytes per site.
- **Recommendation:** Alternative 1.

### D5. The SIMD lowering at `v1`

- **Status:** Proposed (follows D1)
- **Context:**
  - 56 operations (`rfcs/part-18-simd/simd-rfc.md`), today NEON only.
  - Allocatable core registers are r0 to r10
    (`design.md:31246-31247`).
- **Alternatives:**
  1. **Per lane** (D1 option c): about 1,300 to 2,000 lines (scope note).
  2. **SIMD32 where it fits, per lane elsewhere** (D1 option d): about
     1,500 to 2,300 lines.
- **Recommendation:** Alternative 2.
- **Consequences:**
  - Vectors live in 16-aligned stack slots at `v1`; a vector reaching
    `allocVector` is an invariant.
  - Every operation follows the pinned meaning, including shift counts
    past the lane width and out-of-range table indices.
  - A NEON emitter called at `v1` is an invariant. The emitters'
    floor check (`Emit.zig:402-416`) moves from compile time to a
    debug assertion on the level, because the level is run-time data.

### D6. The vector C ABI at `v1`

- **Status:** Proposed
- **Context:**
  - Re-checked today: GCC (`-march=armv6kz -mfpu=vfp -mfloat-abi=hard`)
    passes a `vector_size(16)` argument in s0 to s3 (`get0` reads `s0`
    and `s3`).
  - Zig/Clang at `arm1176jzf_s` pass it lane by lane in core registers
    (`get0` adds `r0` and `r3`; `m0(int, u8x16)` reads lane 0 from
    `r2`).
  - Today arm32 always uses VFP registers for a vector
    (`src/layout/abi/arm32.zig:80`, `:131`). `isa.Abi.cAbi()` maps
    arm32 to `.arm32` whatever the level (`isa.zig:97-106`).
- **Alternatives:**
  1. **LLVM-compatible: a new `layout.abi.Target.arm32v1`**, chosen
     from the level as wasm does with `wasm32v1` (`call.zig:183-184`).
     - Cost: new placement code; GCC-built hosts mismatch.
     - Benefit: matches Zig glue and `zig cc`, which Roc's test hosts
       use, and Rust (LLVM).
  2. **GCC-compatible: keep VFP registers.**
     - Cost: Zig and Clang hosts mismatch; Zig glue can't use
       `@Vector` at `v1`.
     - Benefit: no new ABI code.
- **Recommendation:** Alternative 1, with the C glue's `#error`
  (`src/glue/src/CGlue.roc:1794`, inside the vector typedef string)
  replaced by a branch that names the compiler split.

### D7. The oracle at `v1`

- **Status:** Proposed
- **Context:** The oracle assembles with no `-mcpu`, so Zig's `v7a`
  (`ci/arm32_encoding_oracle.zig`). LLVM's assembler wrongly accepts
  fixed-point `vcvt` at `arm1176jzf_s` (Breakage 3).
- **Alternatives:**
  1. **A second oracle pass with `-mcpu=arm1176jzf_s` for entries
     marked `v1`, plus a qemu `-cpu arm1176` run of the linked tests.**
     - Cost: a marker per entry; one more oracle run in MiniCI.
     - Benefit: the assembler proves encodings; qemu catches what the
       assembler lets through.
  2. **Assembler only.**
     - Cost: misses VFPv3 forms LLVM accepts.
     - Benefit: simpler.
- **Recommendation:** Alternative 1, plus a disassembly scan of `v1`
  binaries for out-of-floor mnemonics (as `run-test-simd-differential`
  does for x64 and arm64 `v1`, `design.md:35791`).

## Risks

### R1. The vector C ABI split between compilers

- **Likelihood:** High (it exists today, checked)
- **Impact:** Medium (only hosts that pass vectors)
- **How we'd notice:** a C-ABI test per compiler; glue runtime tests.
- **Mitigation:** D6; glue says which compiler matches.
- **If it happens:** document the supported host compilers.

### R2. The `v1` SIMD lowering is large and register-hungry

- **Likelihood:** Medium
- **Impact:** High (wrong bits break invariant 1)
- **How we'd notice:** the SIMD differential corpus and eval corpus at
  `v1` under `-cpu arm1176`.
- **Mitigation:** memory-resident vectors; per-operation tests; land
  per-lane first if needed.
- **If it happens:** fix before the targets become user-visible (the
  targets come last in the plan).

### R3. qemu is not an ARM1176

- **Likelihood:** Medium
- **Impact:** Medium
- **How we'd notice:** Pi Zero runs (not run; listed for the testing
  plan).
- **Mitigation:** count alignment fix-ups and VFP bounces on hardware.
- **If it happens:** findings become fixes with failing tests first.

### R4. Upstream declines a twin for 2012–2017 boards

- **Likelihood:** Medium
- **Impact:** Medium (the work stays in the fork)
- **How we'd notice:** maintainer review of the RFC before code.
- **Mitigation:** ask before writing the parts; keep it out of the main
  arm32 PR.
- **If it happens:** keep (a).

### R5. Binary and CI growth

- **Likelihood:** High
- **Impact:** Low to Medium
- **How we'd notice:** `roc` size and CI time per run.
- **Mitigation:** run the `v1` qemu lanes nightly only. At the tip the
  default-level arm32 lanes run on every pull request, in five MiniCI
  shards (`src/build/minici.zig:183-187` (tip)), so a `v1` copy on every
  pull request would add five more.
- **If it happens:** trim which suites run at `v1`.

### R6. Raspberry Pi OS's glibc is the only glibc that runs

- **Likelihood:** High (Breakage 4)
- **Impact:** Low
- **How we'd notice:** `arm32v1linux` builds run only on Pi OS, not
  Debian armhf.
- **Mitigation:** CI runs `arm32v1musl`; `arm32v1linux` is built only,
  as `arm32linux` is today (`design.md:31316-31318`).
- **If it happens:** document it.

## Testing

Planned, not run. From the repo root.

- **Fail before, pass after, per changed lowering** (each test fails on
  today's tip at `v1`, because the encoder emits ARMv6T2 or NEON):
  - `movRegImm32` at `v1`: a table of values needing 1 to 4
    instructions; oracle entries assembled with `-mcpu=arm1176jzf_s`.
  - PC-relative address at `v1`: emit, patch, link smoke, run image,
    shim and loader tests resolve `R_ARM_REL32` to the same target as
    the `movw`/`movt` pair.
  - ctz at `v1`: 0, 1, `0x80000000`, all ones, and 64-bit halves.
  - Every SIMD operation at `v1`: the differential corpus.
  - The vector C-ABI placement at `v1` against `zig cc` output.
  - The ELF attributes per level against `zig cc -mcpu=arm1176jzf_s`.
  - The sljmp test helper with no `movw`/`movt`.
- **The qemu `arm1176` lane:** the same steps as the `cortex-a9` lane
  (`.github/workflows/ci_cross_compile.yml:117-257`) with
  `-cpu arm1176` and `arm32v1musl`:

  ```
  zig build run-check-arm32-linked
  zig build run-test-arm32-unit
  qemu-arm-static -cpu arm1176 ./simd-differential-arm32v1
  qemu-arm-static -cpu arm1176 eval-runner-arm32v1/bin/eval-test-runner
  zig build run-test-cli -- --suite glue --glue-target arm32v1
  ```

  - Expected: `PASS simd differential`; eval corpus 2688 pass, 0 fail
    (today's `cortex-a9` count, 2026-12-13).
  - The `cortex-a9` lane keeps testing the default level and must also
    reject `v1`-only assumptions.
- **Floor scan:** disassemble every `arm32v1*` binary and fail on
  `movw`, `movt`, `rbit`, `mls`, `ubfx`, `sbfx`, `bfi`, `bfc`, `dmb`,
  `dsb`, `isb`, any NEON form, any d16 to d31 operand, `vmov`
  immediate, fixed-point `vcvt`, `vfma`, `vcvtb`/`vcvtt`, `sdiv`,
  `udiv`, and Thumb-2 code. Libc's own run-time-selected code (musl's
  `__a_barrier_v7`, which holds `dmb`) must be excluded by symbol, not
  by pattern.
- **Pi Zero (or Pi 1) runs, for the testing plan, not run:**
  - every arm32 suite, built for `arm32v1musl`, on Raspberry Pi OS
    32-bit Lite;
  - `/proc/cpu/alignment` before and after each suite;
  - VFP support-code use: time a subnormal-heavy float case;
  - instruction-cache flush paths many times in one process (testing
    plan "Instruction-cache flush");
  - `dmesg` for undefined-instruction messages;
  - memory: 512 MB, so a memory cap as for the Pi 3;
  - the `arm32v1linux` int app against Pi OS's glibc.
  - Performance at ReleaseFast only, after checking the build mode.

## Re-estimate at the tip: A against B (2026-12-22)

- A re-estimate at `d42e0d80ea`, an earlier commit of the arm32 PR, not a
  change of decision. The owner's
  decision of 2026-12-13, "no ARMv6", stands.
- Full working, risks and testing: scope note section 9
  ([armv6-floor-scope.md](armv6-floor-scope.md)). Who it reaches:
  [armv6-device-coverage.md](armv6-device-coverage.md).

**A. ARMv6 in addition to ARMv7** (D1 (d), the `v1` twin).

- What: add `arm32v1linux`/`arm32v1musl` at ARMv6KZ + VFPv2-D16; keep
  today's targets as they are.
- Cost:
  - about 3,300 to 4,900 lines, 23 to 33 working days;
  - two more targets, a host detector, a second vector C ABI;
  - `roc` grows by two embedded object sets (not measured);
  - five more qemu CI shards, or a nightly `v1` lane.
- Benefit:
  - ARMv7 programs don't change at all: same bytes, same speed;
  - additive after the main PR merges; follows the twin pattern.

**B. ARMv6 instead of ARMv7** (D1 (b), one lower floor).

- What: the one arm32 floor becomes ARMv6KZ + VFPv2-D16; ARMv7 forms
  and the NEON lowering are replaced in place.
- Cost:
  - about 3,400 to 5,300 lines touched (1,000 to 1,500 of them
    deleted NEON code), 17 to 24 working days;
  - every Pi 2 to 5 on a 32-bit OS loses NEON SIMD (several times
    slower on SIMD-heavy code; not measured);
  - bigger code for every program: PC-relative addresses 12 to 16
    bytes, extern stubs 12 to 16, non-immediate constants 4–8 to 8–16
    bytes, ctz 2 to 4 instructions;
  - builtins, runtime and libc built for ARMv6 (a few percent; not
    measured); the ARMv6 CP15 barrier is deprecated on ARMv8 CPUs in
    32-bit mode (not verified);
  - rewrites code the main PR's reviewers just read; reverses
    `CpuLevel`'s stated purpose; all 11 arm32 snapshot files change;
  - the vector C ABI choice breaks either NEON-built hosts or
    Zig/Clang ARMv6 hosts.
- Benefit:
  - one arm32 target that runs on every Pi: simplest for a beginner
    with a Pi Zero;
  - no new targets, detector or level plumbing; one qemu lane set.

**C. Still no ARMv6.**

- What: the arm32 PR documents the floor, and its CPU-floor check names
  the Pi 1, Zero and Zero W.
- Cost: those boards can't run Roc programs.
- Benefit: no work; the main PR lands as is.

**Testing for either:** `qemu-arm-static -cpu arm1176` runs ARMv6 code
(checked); A doubles the qemu steps, B moves them to `arm1176` and
keeps one `cortex-a9` lane; a Pi Zero or Pi 1 run needs the owner's OK
and isn't in any plan.

**Recommendation:** C for the main arm32 PR. If ARMv6 is wanted after
it merges, A, asked upstream first. B saves about 6 to 9 days but makes
every ARMv7 user pay for the Pi 1 and Zero.

## Recommendation

- **D1:** (d), a `v1` twin with an ARMv6 SIMD32 lowering.
- **D2:** ARMv6KZ + VFPv2, model `arm1176jzf_s`.
- **D3:** `mov`/`mvn` + `orr`/`bic` constants.
- **D4:** inline literal with `R_ARM_REL32`.
- **D5:** SIMD32 where it fits, per lane elsewhere; vectors in memory.
- **D6:** LLVM-compatible vector C ABI (`layout.abi.Target.arm32v1`).
- **D7:** two oracle passes, qemu `arm1176`, and a floor scan.

Follow-up PRs, after the main arm32 PR merges (sizes re-estimated at
the tip; 2026-12-13 sizes in brackets):

1. **The arm32 CPU level in the backend** (inventory 1 to 4, 6, 11,
   15; D3, D4; the sljmp helper). `Emit`, `CodeGen` and the ELF writer
   take the level; the ARMv6 veneer and extern stub; the
   `R_ARM_REL32` code path (writer, loader and run image already have
   it). No user-visible target. About 700 to 1,000 lines; 7 to 10 days
   [600 to 900; 6 to 9].
2. **SIMD and the C ABI at `v1`** (inventory 5; D5, D6). About 1,700
   to 2,500 lines; 10 to 14 days. May split in two at the 2,000-line
   limit.
3. **`arm32v1linux`/`arm32v1musl`** (targets, contract, the AT_HWCAP
   host detector in `src/target/host_cpu.zig:110`, `:187` (tip), the
   CPU-floor check per level (inventory 17), `dev_object_targets` at
   `build.zig:371-379` (tip), the shim's compiler-rt, test platforms at
   `build.zig:84-110` (tip) and `test/*/platform/main.roc`, glue
   targets, the Rust ARMv6 triples, the `arm1176` CI lanes (inventory
   18), snapshots, docs). About 900 to 1,400 lines; 6 to 9 days [800 to
   1,300; 6 to 9].

Effort basis: line estimates from the scope note, scaled by the pace
of parts 21 and 22, plus the full per-commit check list. They are
rough; none of this was built.

Open questions for the owner (answered 2026-12-13: (a) stands, so 2 to 6
no longer need an answer):

1. Is ARMv6 worth doing at all, or does (a) stand?
2. Twin (d) or one lower floor (b)?
3. Ask upstream before writing code (suggested), or build it in the
   fork first?
4. Is a Pi Zero or Pi 1 available for the testing plan?
5. The vector C ABI at `v1`: LLVM-compatible (suggested) or GCC?
6. Claim NEON-less ARMv7 boards too, without a qemu model to test
   them?
