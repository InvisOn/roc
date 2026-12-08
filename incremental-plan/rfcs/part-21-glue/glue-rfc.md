# Part 21: `roc glue` output for 32-bit Arm

- **Status:** Draft (2026-12-08), for review
- **Scope:** Branch
- **Plan row:** 21
- **Branch:** `arm32/glue` (not yet made)
- **Fork PR:** not yet
- **Parent:** none
- **Base:** `arm32/docs` (`05951a6a30`, fork PR 34)
- **Head:** not yet

## Abstract

- The glue that `roc glue` generates does not compile for 32-bit Arm.
  - The Zig glue fails its own alignment checks for `RocDec` and the SIMD vector types.
  - The C glue uses `__int128`, which C compilers do not have on 32-bit Arm.
  - The Rust glue's `RocDec` check would fail the same way: Rust aligns `i128` to 8 there.
- The cause in all three: Roc lays out Dec, I128, U128 and the 128-bit vectors 16-aligned on every target. The generated glue relies on the host language's own alignment for these types, which is 16 on every target the glue supports today but 8 on 32-bit Arm.
- This part makes the glue state the 16-byte alignment itself, gives C a 128-bit type on targets without `__int128`, and adds arm32 to the glue tests.
- Nothing should change in the glue for x86_64, aarch64 or wasm32 except spelling: the same sizes, alignments and offsets. Their existing locks and runtime tests will show that.

## Problem

Found by the platform survey (2026-12-08), reproduced today with the `roc` from part 20 and the repo's own lock files compiled for `arm-linux-musleabihf` (`generic+v7a+vfp3+neon`):

- **Zig, `test/glue/zig_abi_lock.zig`:** two compile errors, "RocDec alignment mismatch" and "Roc SIMD alignment mismatch". The same lock compiles for x86_64.
- **What the host languages give on 32-bit Arm** (measured):
  - Zig: `@alignOf(i128)` is 8, and every `@Vector` of 16 bytes is 8. A `u8` then an `i128` in an `extern struct` puts the `i128` at offset 8.
  - C (clang): `__int128 is not supported on this target`. NEON's `uint8x16_t` is 8-aligned.
  - Rust: `i128` is 8-aligned on `armv7` (not measured here; no Rust arm target is installed yet).
- **What Roc does:** `Layout.alignment` gives 16 for I128, U128, Dec and every vector, on every target (`src/layout/layout.zig`, tested for each pointer width). So in a record `{ a : U8, b : Dec }`, Roc puts `b` at offset 16 on arm32.
- **The glue's 32-bit layouts are already right.** The glue platform hands the generators both pointer widths (`alignment32`, `discriminant_offset(Pointer32)`), and wasm32 uses them. Only the types the generators name for 128-bit values are wrong on arm32.
- **Calls are already right.** The arm32 C ABI classifier (`src/layout/abi/arm32.zig`, part 7 D2) passes I128, U128 and Dec as 16-byte composites with 8-byte passing alignment, and vectors in q registers. Checked today with clang for arm32: a struct of 16 bytes marked 16-aligned is passed exactly that way (four words, rounded to an even register), and a vector typedef marked 16-aligned still goes in `q0`. So forcing 16 in memory does not change any call.

## What the reference has

- Nothing. The reference branch predates the glue's current generators.

## Size

- Not measured. An estimate, about 300 to 450 lines:
  - the three generators: about 60 to 120 lines
  - the expected C header (`test/glue/fx_platform_cglue_expected.h`), regenerated
  - the lock lists in `build.zig`: about 10 lines
  - an arm32 target for the glue runtime tests: about 150 lines
  - CI: about 10 lines

## Decisions

### D1. How the Zig and C glue state 16-byte alignment

- **Status:** Proposed
- **Context:** Zig and C can mark a field's or a type's alignment. On every target the glue supports today the mark changes nothing; on 32-bit Arm it raises 8 to 16.
- **Alternatives:**
  1. **Mark it on every target.** Zig: `num: i128 align(16)` in `RocDec`, and `align(16)` on every I128 and U128 field. C: `ROC_ALIGNAS(16)` on the same fields, and `__attribute__((aligned(16)))` on the vector typedefs.
     - Cost: the generated text changes on every target, so the expected C header is regenerated.
     - Benefit: one output for all targets, and the glue states Roc's layout instead of depending on the host compiler's.
  2. **Mark it only on 32-bit Arm,** behind `builtin.cpu.arch == .arm` in Zig and `#if defined(__arm__)` in C.
     - Cost: a target branch in each type the glue emits; the generators grow a second spelling for every 128-bit field.
     - Benefit: the output for other targets stays byte for byte the same.
- **Recommendation:** Alternative 1.

### D2. What the C glue uses for I128, U128 and Dec without `__int128`

- **Status:** Proposed
- **Context:** C has no 128-bit integer on 32-bit Arm. The type must be 16 bytes, 16-aligned, little-endian, and pass as a composite (part 7 D2).
- **Alternatives:**
  1. **A two-word struct where `__int128` is missing:** `typedef struct { uint64_t lo; int64_t hi; } ROC_ALIGNAS(16) RocI128;` (and `uint64_t hi` for `RocU128`), chosen with `#if defined(__SIZEOF_INT128__)`. `RocDec` holds a `RocI128`.
     - Cost: on 32-bit Arm a C host sees a struct, not an integer, and does its own 128-bit arithmetic.
     - Benefit: other targets keep `__int128`, and C hosts written for them do not change.
  2. **The two-word struct on every target.**
     - Cost: breaks every existing C host that uses these fields as integers.
     - Benefit: one spelling.
- **Recommendation:** Alternative 1. `__SIZEOF_INT128__` is the compiler's own statement that the type exists, not a guess.

### D3. How the Rust glue gets 16-byte alignment

- **Status:** Proposed
- **Context:** Rust cannot mark a field's alignment, only a type's (`#[repr(C, align(16))]`). `i128` and `u128` are 16-aligned on x86_64 and aarch64 and 8-aligned on `armv7`.
- **Alternatives:**
  1. **`#[repr(C, align(16))]` on `RocDec` and the vector types, and on 32-bit Arm only, aligned newtypes for I128 and U128:** `pub type RocI128 = i128;` elsewhere, and a `#[repr(C, align(16))]` struct with `From`/`Into` on `target_arch = "arm"`.
     - Cost: on 32-bit Arm, Rust hosts convert I128 and U128 fields; two definitions of each behind `cfg`.
     - Benefit: other targets keep plain `i128` and `u128`.
  2. **Aligned newtypes on every target.**
     - Cost: changes the field types every existing Rust host uses.
     - Benefit: one definition.
- **Recommendation:** Alternative 1, the same rule as D2: unchanged where the type works today.

### D4. Whether the Zig glue's vector check stays exact

- **Status:** Proposed
- **Context:** Zig cannot raise a `@Vector` type's alignment, only a field's or a variable's. Zig 0.17 also rejects vectors in `extern struct`, so the Zig glue never puts a vector inside an aggregate (the existing layout-probe skip). A Zig host meets vectors only as arguments, results, and through pointers into Roc memory, which is 16-aligned.
- **Alternatives:**
  1. **Check that 16 is a multiple of the vector's alignment** (it is 16 or 8), and keep the exact size check.
     - Cost: the check no longer pins 16.
     - Benefit: true on every target. Roc's 16-aligned memory satisfies any smaller requirement, and arguments and results pass by register, not by memory alignment.
  2. **Wrap each vector in an `extern struct` with an `align(16)` field.**
     - Cost: Zig 0.17 rejects it; not possible today.
     - Benefit: none now.
- **Recommendation:** Alternative 1.

### D5. How the glue is tested on arm32

- **Status:** Proposed
- **Alternatives:**
  1. **The lock checks only:** arm32 in the Zig and C lock lists in `build.zig`, and a Rust lock for `armv7-unknown-linux-musleabihf`.
     - Cost: about 10 lines; CI installs one more Rust target.
     - Benefit: proves the generated types compile and their sizes, alignments and offsets match Roc's.
  2. **The locks, and an arm32 target for the glue runtime tests:** each of the five glue platforms, with a Zig, C and Rust host, built for `arm32musl` with `--opt=dev` and run under `qemu-arm-static -cpu cortex-a9`. It runs in the arm32 Linux lane of `ci_cross_compile.yml`.
     - Cost: about 150 more lines in the CLI test runner; 15 more cases in that lane.
     - Benefit: only a run proves that the dev backend and a real host agree across the boundary: the Dec split over registers and stack, vectors in q registers, 16-aligned fields read at the right offsets.
  3. **The locks now, and the runtime cases only on the Pis** (the testing plan).
     - Cost: a boundary bug shows up only on hardware, late.
     - Benefit: less runner code.
- **Recommendation:** Alternative 2.

## Risks

- **Zig's arm32 C ABI.** Zig 0.17 mislowers one aggregate argument on arm64 (the existing skip, upstream issue 10392). If it mislowers one on arm32, the runtime test will show it. A skip like arm64's is the precedent; the alternative is reporting it to Zig and waiting.
- **Rust's `improper_ctypes` lint** may warn about `i128` in `extern` signatures on arm32. The lock compiles with `-D warnings`, so it would fail. Check this first.

## Checks

- The three generators' existing locks, on every target they cover today.
- The new arm32 locks (Zig, C, Rust).
- The glue runtime tests: native and wasm32 as today, and arm32 under qemu (D5).
- The expected C header, regenerated and reviewed as a diff.
- Format, tidy, and the label scan.
