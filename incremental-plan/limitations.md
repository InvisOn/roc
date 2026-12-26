# arm32 limitations

What the arm32 dev backend and its glue can't do. This is upstream PR 14096
(fork branch `arm32-ARMv7-A`, fork PR #79) at `7b22a23dff`. Checked against
the code on 2026-12-26, by reading.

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
   - Below the floor, `roc` and headerless apps print what the CPU lacks
     and exit with status 1 (`src/target/arm32_floor_check.zig`).
   - A program with a platform host still dies with SIGILL there, unless
     the host checks the CPU itself. The host starts before any Roc code.
   - Lowering it for the Pi 1, Zero and Zero W (ARMv6, VFPv2, no NEON) is
     scoped in [rfcs/armv6-floor-scope.md](rfcs/armv6-floor-scope.md).
     Decided 2026-12-13: not supported.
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
   backend compiles no Roc procedures for arm32: its argument-register
   counting (`markRegisterOverflow`) has no arm32 case.
   - With no `--opt`, `roc build` and `roc install` use the dev backend for
     arm32, as `run`, `test`, `repl` and `glue` do on every target. An
     explicit `--opt=size` or `--opt=speed` stops with an error.
   - `roc build --fuzz` is refused for arm32 too. It needs LLVM.
   - The LLVM run shim already knows arm32's data layout and C ABI
     (part 16), which an LLVM arm32 build would reuse.
   - Written down: `design.md`, "arm32 Default Backend"; README,
     "`--opt=speed` for arm32" (possible later work); part 15 RFC.
6. **Code size limit: about 32 MiB for one function.** A whole program can
   be any size.
   - Why: `b` reaches only ±32 MiB, and jumps inside one function don't go
     through a veneer.
   - Calls that don't reach go through branch islands, as on aarch64
     ([rfcs/arm32-code-size-limit.md](rfcs/arm32-code-size-limit.md)).
   - A function that is too large stops the build with
     `error.CodeTooLarge`. The user gets one error, which names the limit,
     and the module when it is known.
   - Written down: `design.md`, "arm32 Limits".
7. **Fixed in round 5: the default platform.** A program without a
   platform header now builds and runs on `arm32musl` and `arm32linux`
   ("Run programs without a platform header on 32-bit Arm Linux").
8. **No unit images on arm32.** Dev builds link without the cached unit
   images x86_64 and aarch64 use, so dev links are slower on a Pi.
   - Written down: part 16 RFC; `LirCodeGen.zig` (`.arm32 =>
     unreachable` with "unit images are built only for x86_64 and
     aarch64").

- **`roc` itself can't be built for `arm-linux-gnueabihf`.** (Added 21 Dec
  2026 as "No choice of glibc as the native target", unnumbered.)
  - `roc` picks its native target by the ABI it was built for, as on x86_64
    and aarch64. So a musl `roc` picks `arm32musl` on a glibc system too.
  - `build.zig` uses the musl LLVM bundle for the glibc triples. On 32-bit
    Arm that bundle doesn't link with glibc.
  - `--target=arm32linux` works.
  - Written down: `src/target/mod.zig` (`fromStdTarget`); the PR description.

- **`roc run` images are at most 256 MiB on a 32-bit host.** (Added 21 Dec
  2026, unnumbered.) An existing limit for all 32-bit hosts
  (`SHARED_MEMORY_SIZE` in `src/cli/main.zig`).

- **Portable SHA-256 and UTF-8 code in the builtins.** (Added 21 Dec 2026,
  unnumbered.) arm32 has no faster version. Performance only.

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
   - Written down: `src/glue/src/RustGlue.roc` (about line 1477);
     commit "Give the Rust glue 16-aligned 128-bit types on 32-bit Arm".
10. **Rust glue: 128-bit integers are wrappers on 32-bit Arm.** Rust
   aligns `i128`/`u128` to 8 there, and Roc to 16. `RocI128` and
   `RocU128` are plain `i128`/`u128` elsewhere and 16-aligned wrappers
   with `From` conversions on 32-bit Arm, so host code converts
   explicitly there.
11. **C glue needs NEON on 32-bit Arm, for a platform that exchanges
    vectors with Roc.** Without NEON it stops with `#error`. For other
    platforms the header leaves the vector types out and compiles.
12. **C glue: 128-bit integers are structs on 32-bit Arm.** C compilers
    have no `__int128` there. `RocI128`/`RocU128` are a 16-aligned
    struct of two words, which AAPCS32 passes as Roc does. Host code
    can't use C arithmetic on them directly.

- **Zig glue: some struct and 128-bit arguments are refused.** (Added 21 Dec
  2026, unnumbered.) Zig 0.17 passes some arguments wrongly on 32-bit Arm
  (Zig issue 37018).
  - Affected: some structs, and an `I128` or `U128` after other arguments
    already use the stack.
  - The generated Zig glue stops the build and names the function and the
    arguments.
  - The check is off for hosted functions in a `zig test` build.
  - The way out: write that function in C and list it in
    `roc_hosted_outside_zig`, or pass the value in a `Box`.
  - Written down: `src/glue/README.md`, "Zig Hosts on 32-bit Arm".

- **Zig hosts from outside this repo must set
  `std.Options.page_size_max`** to 64 KiB on 32-bit Arm Linux. (Added
  21 Dec 2026, unnumbered.) Without it they crash on a kernel with 16 KiB
  pages, such as a Raspberry Pi 5's. Everything in this repo sets it.

- **Fixed in round 5: C++ exceptions and Rust panics cross Roc frames on
  32-bit Arm Linux.** (Added 18 Dec 2026 as a limit, unnumbered so the
  items below keep their numbers.)
  - Objects now carry `.ARM.exidx` and `.ARM.extab` beside `.eh_frame`
    ("Let exceptions cross arm32 dev backend frames").
  - Still a limit: code the compiler runs in its own process isn't
    registered with an unwinder.

- **No scalar locals kept in registers across statements.** (Added 18 Dec
  2026, unnumbered.)
  - Upstream's dev backend now keeps 64-bit and 128-bit integers, Dec and
    pointers in callee-saved registers. arm32 keeps them in stack slots.
  - Why: a 64-bit value needs two registers there and a 128-bit value
    four, and only r4-r10 are callee-saved.
  - Later work: pointers in one register and 64-bit integers in pairs.
    The gain is not measured.

## Not yet verified

These are testing gaps, not missing features. The testing plan covers
them.

13. **Done: runs on real hardware.** The arm32 suites pass on a Raspberry
    Pi 3 and a Raspberry Pi 5, last at `6871a5fd30` (2026-12-23,
    [reviews/r12-final/](reviews/r12-final/)). Every round needs the owner's
    OK.
    - The linked and SIMD tests last ran there at `ace0761456`, an earlier
      commit.
    - The round at `7b22a23dff`, the PR's head, is not finished.
    - Not run there: the community packages, and SIMD inputs with F32
      denormals (see [testing-plan.md](testing-plan.md)).
14. **CI builds the `fx` cases for arm32 but runs only three of them.** They
    are `stack_alignment.roc`, `abi_call_shapes.roc` and
    `hosted_effect_opaque_with_data.roc` (`ci/check_arm32_programs.sh`).
    - Five MiniCI shards on every pull request also run the linked, unit and
      glue runtime tests, the SIMD corpus, a headerless app and the eval
      corpus, all under qemu.
    - The last finished round ran all 154 `fx` cases of its commit under qemu
      and on both Pis. There are 155 at `7b22a23dff`.
    - The fork has no CI. macOS and Windows coverage of shared changes comes
      only from upstream CI, on PR 14096.

- **No wasm in the eval tests on an arm32 host.** (Added 21 Dec 2026,
  unnumbered.) They run the interpreter and the dev backend only. bytebox
  reserves a wasm memory's whole maximum, 4 GiB, which a 32-bit host can't.
  Building wasm programs works.
  - A fix is planned as later work, not in the PR
    ([rfcs/bytebox-32-bit-hosts.md](rfcs/bytebox-32-bit-hosts.md)).

- **CI leaves some unit test suites out on arm32.** (Added 21 Dec 2026,
  unnumbered, when only four modules' tests ran.) The others all run, more
  than 8,500 tests.
  - Left out: the `eval`, `compile` and `unbundle` modules, the snapshot tool,
    and the suites whose binary contains `roc`.
  - Why: some assume a 64-bit host, some are too slow or too large.
  - Written down: `src/build/arm32_unit.zig`, with a reason for each.
