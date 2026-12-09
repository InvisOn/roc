# arm32 limitations

What the arm32 dev backend and its glue can't do, as of the stack tip
`arm32/glue` (part 22, PR 36). Checked against the code on 2026-12-09.

Each item says what the limit is, why, and where it is written down.

## Targets and CPUs

1. **One CPU floor: ARMv7-A with VFPv3-D32 and NEON, no integer
   divide.**
   - Excluded: ARMv6 (Raspberry Pi 1 and Zero), and ARMv7 cores without
     NEON or with only VFPv3-D16 (some Cortex-A5 and A9 parts).
   - Why: one floor keeps the encoder and builtins simple; Cortex-A8
     and A9 have no divide instruction.
   - Integer division and 64-bit-integer-to-float conversion call
     compiler-rt's `__aeabi_*` routines.
   - Written down: `design.md`, "arm32 Code Generation"; part 15 RFC.
   - Lowering it for the Pi 1, Zero and Zero W (ARMv6, VFPv2, no NEON) is
     scoped in [rfcs/armv6-floor-scope.md](rfcs/armv6-floor-scope.md).
2. **No `v1` twin of the floor**, unlike x64 and arm64. Left out in
   part 15.
3. **Linux only, hard-float only, little-endian only.** The targets are
   `arm32linux` (glibc) and `arm32musl`. No soft-float (armel), no
   big-endian, no Windows, macOS or Android.
4. **No Thumb code.** The dev backend emits A32 only. Thumb functions
   are reached only through the linker (`blx` or a veneer) and the
   relocatable loader's stub.

## Programs

5. **Dev backend only: no `--opt=speed` or `--opt=size`.** The LLVM
   backend refuses 32-bit targets: `roc build --target=arm32musl`
   without `--opt=dev` stops with "roc build --opt=speed requires a
   64-bit native host target, but arm32musl has 32-bit pointers"
   (checked at `96bb33f183`, 2026-12-09). `roc build`'s default is
   `speed`, so arm32 builds must pass `--opt=dev`.
   - The LLVM run shim already knows arm32's data layout and C ABI
     (part 16), which an LLVM arm32 build would reuse.
   - Written down: README, "`--opt=speed` for arm32" (possible later
     work); part 15 RFC.
6. **Code size limit: 32 MiB - 4.** `b` and `bl` reach only ±32 MiB.
   A program, unit or compile-time evaluation with more code is refused
   with `error.CodeTooLarge`, reported to the user. Calls to the host
   and to linked builtins go through the linker, which can add range
   thunks, so they don't count.
   - Written down: `design.md`, "arm32 Limits".
7. **No default platform.** The default platform has process-entry code
   for x86_64 and aarch64 only, so a program without a platform header
   reports `UnsupportedTarget` on arm32.
   - Written down: `src/cli/main.zig` (`forTarget` doc comment); part
     15 RFC, "Found while implementing".
8. **No unit images on arm32.** Dev builds link without the cached unit
   images x86_64 and aarch64 use, so dev links are slower on a Pi.
   - Written down: part 16 RFC; `LirCodeGen.zig` (`.arm32 =>
     unreachable` with "unit images are built only for x86_64 and
     aarch64").

## Glue

9. **Rust glue: no SIMD vectors on 32-bit Arm.** Stable Rust has no
   NEON vector types there: `core::arch::arm` sits behind the unstable
   feature `stdarch_arm_neon_intrinsics`, so they need nightly Rust.
   (On aarch64 they've been stable since Rust 1.59.)
   - A byte-array stand-in would pass in core registers where Roc
     passes q registers, so the glue doesn't fake it.
   - A platform that exchanges vectors with Roc gets a `compile_error!`
     that says why. Platforms without vectors work on stable Rust.
   - Checked 2026-12-09: Rust 1.99.0 and 1.100.1 both reject
     `core::arch::arm::uint8x16_t` with `error[E0658]` for
     `armv7-unknown-linux-musleabihf`. The `neon` target feature is
     itself unstable on that target.
   - Upstream has no written "stable Rust only" rule, but assumes it:
     CI pins stable 1.99.0 (`.github/actions/setup-rust/action.yml`),
     and `build.zig` and
     `test/wasm/issue_10827_strong_intrinsic_host/platform/wasm_host.zig`
     describe platform hosts as stable Rust. No Rust code uses
     `#![feature(...)]`.
   - Lifted when Rust stabilises `core::arch::arm`'s NEON types.
   - Written down: `src/glue/src/RustGlue.roc` (about line 1478);
     commit "Give the Rust glue 16-aligned 128-bit types on 32-bit Arm".
10. **Rust glue: 128-bit integers are wrappers on 32-bit Arm.** Rust
   aligns `i128`/`u128` to 8 there, and Roc to 16. `RocI128` and
   `RocU128` are plain `i128`/`u128` elsewhere and 16-aligned wrappers
   with `From` conversions on 32-bit Arm, so host code converts
   explicitly there.
11. **C glue needs NEON on 32-bit Arm.** Without NEON it stops with
    `#error`. That matches the CPU floor (item 1).
12. **C glue: 128-bit integers are structs on 32-bit Arm.** C compilers
    have no `__int128` there. `RocI128`/`RocU128` are a 16-aligned
    struct of two words, which AAPCS32 passes as Roc does. Host code
    can't use C arithmetic on them directly.

## Not yet verified

These are testing gaps, not missing features. The testing plan covers
them.

13. **No run on real hardware yet.** Every arm32 test so far runs under
    `qemu-arm-static -cpu cortex-a9`. Pi 3 and Pi 5 runs wait for the
    testing plan and the owner's OK.
14. **CI builds the `fx` cases for arm32 but runs none of them.** The
    optional arm32 lane (`.github/workflows/ci_cross_compile.yml`) runs
    the linked tests, the glue runtime tests, the SIMD corpus and the
    stack-alignment check under qemu, all at `--opt=dev`. The fork has
    no CI, so macOS and Windows coverage of shared changes comes only
    from upstream CI on the final PR.
