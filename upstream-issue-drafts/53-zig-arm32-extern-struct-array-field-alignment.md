# Draft: Zig passes a 4-aligned extern struct with a field wider than 4 bytes as 8-aligned on arm32

> **Status 2026-12-26:** already reported: this is the same bug as Zig issue 37018 (Codeberg, open), which we filed 2026-09-30 with a nested struct. Zig `master` still has the code on lines 50 and 70 (from reading). Don't file a second issue; the array and union shapes here could be added there.

> **Upstream or ours:** Zig toolchain bug, in the arm C ABI classifier (`src/codegen/arm/abi.zig`). Not Roc code. Reproduces with Zig 0.17.1 alone, no Roc involved.

> **Relevance to our arm32 work:** the fx test host's `PaddedSpacedArgs` (`test/fx/platform/host.zig`) was `extern struct { first: u32, _pad: [2]u32, second: u32 }`. Zig read it from r2 instead of r1, so `test/fx/host_interop_generic_padding.roc` printed `1296236545` instead of `3344` for arm32musl. Our fix writes the padding as two `u32` fields (`reviews/armv7-a/fix-a.patch`).

Not filed on its own. For Zig (codeberg.org/ziglang/zig).

| | |
|---|---|
| Still an issue? | Yes in Zig 0.17.1 (run 2026-12-15). Zig `master` at `b9bd1ca0be` (2026-12-14) has the same classifier code; not run there. |
| Already upstream? | Yes: Codeberg issue 37018, open, filed by us 2026-09-30. The search below missed it. |
| Fixed on our stack? | Avoided in the test host by using scalar padding fields. The Zig bug stays. |
| Before filing | Build the repro with a current Zig `master` build. |

---

**Title:** arm C ABI: extern struct with a field wider than 4 bytes but 4-byte aligned is passed as 8-aligned (`[N x i64]`)

**What happens**

- `extern struct { a: u32, pad: [2]u32, b: u32 }` has size 16 and alignment 4.
- Passed by value to a `callconv(.c)` function after one `u32`, AAPCS32 puts it in r1, r2, r3 and the first stack word.
- Zig lowers the struct as `[2 x i64]`. That makes it 8-aligned, so it starts at r2 (even register) and skips r1.
- clang and gcc both read the same C struct from r1. So a Zig function called from C (or the reverse) reads the wrong words.

**Repro**

`repro.zig`:

```zig
const S = extern struct { a: u32, pad: [2]u32, b: u32 };

export fn f(r: u32, x: S) callconv(.c) u32 {
    return r +% x.a *% 100 +% x.b;
}
```

```
zig build-obj -target arm-linux-musleabihf -mcpu cortex_a9 -O ReleaseSmall -femit-llvm-ir=zig.ll -femit-bin=zig.o repro.zig
```

LLVM IR signature:

```
define private i32 @repro.f(i32 %0, [2 x i64] %1) unnamed_addr #0 {
```

Disassembly (`a` read from r2, `b` from `[sp, #4]`):

```
00000000 <f>:
   0:	e3a01064 	mov	r1, #100	@ 0x64
   4:	e0200192 	mla	r0, r2, r1, r0
   8:	e59d1004 	ldr	r1, [sp, #4]
   c:	e0800001 	add	r0, r0, r1
  10:	e12fff1e 	bx	lr
```

**The same struct in C**

`repro.c`:

```c
#include <stdint.h>
struct S { uint32_t a; uint32_t pad[2]; uint32_t b; };

uint32_t f(uint32_t r, struct S x) {
    return r + x.a * 100 + x.b;
}
```

`zig cc -target arm-linux-musleabihf -mcpu=cortex_a9 -Os`, LLVM IR:

```
define dso_local i32 @f(i32 noundef %0, [4 x i32] %1) local_unnamed_addr #0 {
```

Disassembly (`a` read from r1, `b` from `[sp]`):

```
00000000 <f>:
   0:	e59d2000 	ldr	r2, [sp]
   4:	e0820000 	add	r0, r2, r0
   8:	e3a02064 	mov	r2, #100	@ 0x64
   c:	e0200291 	mla	r0, r1, r2, r0
  10:	e12fff1e 	bx	lr
```

- gcc 13.3 (`arm-linux-gnueabihf-gcc -mcpu=cortex-a9 -Os`) also reads `a` from r1 and `b` from the first stack word.

**Shapes checked**

Each is passed as `fn (r: u32, x: S) callconv(.c)`. All have alignment 4 (checked with `@alignOf`).

- `{u32, [2]u32, u32}`, size 16:
  - Zig: `[2 x i64]`, reads from r2. Wrong.
  - clang: `[4 x i32]`, r1.
- `{[4]u32}`, size 16:
  - Zig: `[2 x i64]`, reads from r2. Wrong.
- `{u32, [3]u32, u32}`, size 20:
  - Zig: `[3 x i64]`, 24 bytes for a 20-byte struct, reads from r2. Wrong.
  - clang: `[5 x i32]`, r1.
- `{u32, [1]u32, u32}`, size 12:
  - Zig: `[3 x i32]`, r1. Correct.
- `{u32, u32, u32, u32}`, size 16:
  - Zig: `[4 x i32]`, r1. Correct.
- `{u32, extern struct {u32, u32}, u32}`, size 16 (not an array):
  - Zig: `[2 x i64]`, reads from r2. Wrong.
  - clang: `[4 x i32]`, r1.
- `extern union { a: [2]u32, b: u32 }`, size 8:
  - Zig: `[1 x i64]`, reads from r2. Wrong.
  - clang: `[2 x i32]`, r1.

**Expected vs actual (AAPCS32)**

- AAPCS32: a composite type's alignment is the largest alignment of its members. Here every member is 4-aligned, so the struct is 4-aligned.
- Only a composite with alignment 8 starts at an even core register (r0/r2) or an 8-aligned stack slot.
- Expected: the struct starts at r1, as clang and gcc do.
- Actual: Zig treats it as 8-aligned and starts at r2.

**Likely cause**

- `src/codegen/arm/abi.zig`, `classifyType`, struct case (Zig 0.17.1, line 50; same line on `master`):
  ```zig
  if (field_ty.abiSize(zcu) > 4) return Class.arrSize(bit_size, 64);
  ```
- It checks each field's size, not its alignment. A `[2]u32` field (size 8, alignment 4) picks the 64-bit array class.
- The struct's own alignment is already checked just above (line 42, `ty.abiAlignment(zcu).compare(.gt, .@"4")`).
- The union case has the same size check (line 70).
- Not checked: whether removing the loop, or making it check `abiAlignment`, is the whole fix.

**Tracker search (2026-12-15)**

- Codeberg (codeberg.org/ziglang/zig, issues API, open and closed), queries: "arm abi", "arm c abi", "arm32 struct", "aapcs", "array field abi", "extern struct array", "arm extern struct", "arm struct register".
- GitHub (github.com/ziglang/zig, issues search), queries: "arm abi struct array", "arm extern struct array field", "arm c abi struct alignment", "aapcs struct", "arm i64_array".
- No report of this bug found.
- Related, not the same:
  - Codeberg 36195 (closed, 0.17.0): array fields in extern structs on x86_64. Fixed by "x86_64: implement c abi for array fields" (`ba23bad838`), which changed only `src/codegen/x86_64/abi.zig`.
  - Codeberg 37341 (closed): aarch64 puts an `i128` wrapped in a struct in the wrong registers.
  - GitHub 12137 (open): wrong `@alignOf` for 16-byte vectors on arm.
  - Codeberg 35899 (closed): some f64 vector C ABI tests disabled on arm.

**Environment**

- x86_64 Linux host, cross-compiling. Zig 0.17.1 (release tarball).
- Target `arm-linux-musleabihf`, `-mcpu cortex_a9`. Other arm targets (soft float, big-endian, Thumb) not tried.
