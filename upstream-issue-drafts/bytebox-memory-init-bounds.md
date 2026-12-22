> **For `rdunnington/bytebox`, not `roc-lang/roc`.** Filed on 2026-12-22: https://github.com/rdunnington/bytebox/issues/92. Reproduced on 2026-12-22 on `main` at 652b68f9, on x86_64 Linux with Zig 0.15.1. No existing issue covers it.

# `memory.init` crashes instead of trapping when an offset is near 2 GiB

`memory.init` with a memory or data offset near 2 GiB should trap. Instead it panics in Debug and segfaults in ReleaseFast, so a wasm module can crash the host program.

## Steps to reproduce

`init.wat`:

```wat
(module
  (memory 1)
  (data $d "\2a")
  (func (export "run") (param i32) (result i32)
    (memory.init $d (local.get 0) (i32.const 0) (i32.const 1))
    (i32.load8_u (i32.const 0))))
```

The same module without needing `wat2wasm`:

```console
$ echo 0061736d0100000001060160017f017f0302010005030100010707010372756e00000c01010a13011100200041004101fc08000041002d00000b0b040101012a | xxd -r -p > init.wasm
$ zig build -Dwasi=false
$ ./zig-out/bin/bytebox init.wasm --invoke run 65536
$ ./zig-out/bin/bytebox init.wasm --invoke run 2147483647
```

## Expected

Both calls trap with `TrapOutOfBoundsMemoryAccess`, because the memory is 65,536 bytes long. Node.js reports "memory access out of bounds" for the second one.

## Actual

- `65536` traps, as it should.
- `2147483647` in Debug:

  ```
  panic: integer overflow
  src/stack_ops.zig:1619:36: in run (bytebox)
      if (buffer.len < memory_offset + length or memory_offset < 0) {
  ```

- `2147483647` with `-Doptimize=ReleaseFast`: segmentation fault.

The data offset has the same problem, at line 1614. Swap `(local.get 0)` and `(i32.const 0)` in the `memory.init` line to see it.

## Cause

`memoryInit` in `src/stack_ops.zig` adds the offset and the length as `i32`. When the sum passes 2 GiB it overflows, before the comparison with the memory's size.

## Possible fix

Check the sign first and add in 64 bits:

```zig
if (data_offset < 0 or data.bytes.items.len < @as(i64, data_offset) + length) {
```

```zig
if (memory_offset < 0 or buffer.len < @as(i64, memory_offset) + length) {
```

With these two lines changed, both offsets trap in Debug and ReleaseFast, and valid calls still work.

## Also: `ModuleInstance.memorySlice`

The bounds check in `memorySlice` (`src/instance.zig:1292`) has two problems. Only the host program calls it, not wasm code.

```zig
if (offset + length < buffer.len) {
```

- **The sum can overflow.** `memorySlice(maxInt(usize), 2)` panics in Debug. In ReleaseFast it returns a 2-byte slice outside the memory instead of an empty one.
- **It refuses a slice that ends at the end of memory.** With one 65,536-byte page, `memorySlice(65535, 1)` and `memorySlice(0, 65536)` both return an empty slice.

This would fix both:

```zig
if (length <= buffer.len and offset <= buffer.len - length) {
```
