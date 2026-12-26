# Draft: Zig assumes 4 KiB pages for 32-bit Arm Linux, so AArch32 programs abort on 16 KiB-page arm64 kernels

> **Status 2026-12-26:** still applies to Zig: `master` has the same 4 KiB (from reading `lib/std/heap.zig`, 2026-12-26). Upstream PR 14096 avoids it for Roc: every executable and archive sets `page_size_max` to 64 KiB on 32-bit Arm Linux, so the page size comes from the kernel. Codeberg was searched on 2026-12-21: no report found.

> **Upstream or ours:** Upstream Zig's standard library (`lib/std/heap.zig`), not Roc. Roc's own fix, overriding `std_options.page_size_max` for 32-bit Arm Linux, is in upstream PR 14096; this draft is for Zig.

> **Relevance to our arm32 work:** direct. Without the fix, every arm32 `roc` command aborts on a Raspberry Pi 5 running the default 64-bit Raspberry Pi OS kernel (16 KiB pages). Found in testing-plan phase B, 2026-12-16.

Not filed. For Zig (the project's tracker moved from GitHub to Codeberg; check where it takes issues now).

| | |
|---|---|
| Still an issue? | Yes, in Zig 0.17.1 (`lib/std/heap.zig` lines 699 and 863). The same on Zig's `master` (2026-12-26). |
| Already upstream? | No match found on GitHub (`gh search issues --repo ziglang/zig` for "page_size_max", "page_size_max arm", "16K pages arm 32-bit munmap", "page size"; 2026-12-16). The closest, unrelated: 22975 (PageAllocator alignment when remapping), 7952 (cap allocator alignments to page size). Codeberg: none found (2026-12-21). |
| Fixed on our stack? | Yes, for Roc's own binaries, in upstream PR 14096, by overriding `std_options.page_size_max`; Zig's default stays wrong for everyone else. |
| Before filing | Search Codeberg once more. |

---

**Title:** `std.heap.page_size_max` is 4 KiB for arm-linux, but arm64 kernels with 16 KiB or 64 KiB pages run 32-bit Arm programs

**What happens**

For `.linux` with `.arm`, `.armeb`, `.thumb` and `.thumbeb`, both `page_size_min_default` and `page_size_max_default` are `4 << 10`. So `std.heap.pageSize()` is the constant 4096 and never asks the kernel.

An arm64 kernel built with 16 KiB pages (for example the default Raspberry Pi 5 kernel, `6.18.50+rpt-rpi-2712`) still runs AArch32 programs. There, `std.heap.page_allocator` over-maps for an alignment larger than 4 KiB and then unmaps the 4 KiB-aligned ends. The kernel rejects the `munmap` with `EINVAL`, and `std.posix.munmap` treats `EINVAL` as `unreachable`:

```
mmap2(0xf6ac9000, 12288, PROT_READ|PROT_WRITE, MAP_PRIVATE|MAP_ANONYMOUS, -1, 0) = 0xf6ac8000
munmap(0xf6aca000, 4096)                = -1 EINVAL (Invalid argument)
thread 32980 panic: reached unreachable code
```

**Reproduction**

```zig
const std = @import("std");

pub fn main() !void {
    const pa = std.heap.page_allocator;
    const a = try pa.alignedAlloc(u8, .fromByteUnits(8192), 8192);
    const b = try pa.alloc(u8, 12288);
    pa.free(b);
    pa.free(a);
    std.debug.print("ok\n", .{});
}
```

Built with `zig build-exe -target arm-linux-musleabihf -OReleaseSafe` (Zig 0.17.1):

| Machine | Result |
|---|---|
| Raspberry Pi 5, 64-bit kernel, 16 KiB pages | `panic: reached unreachable code` in `std.posix.munmap` via `PageAllocator.alloc` |
| Raspberry Pi 3, 32-bit kernel, 4 KiB pages | `ok` |
| qemu-arm on x86-64 (4 KiB host pages) | `ok` |

With `pub const std_options: std.Options = .{ .page_size_max = 64 << 10 };` the same program prints `ok` on all three, and `std.heap.pageSize()` returns 16384 on the Pi 5.

**Expected**

`page_size_max_default` for 32-bit Arm Linux should be 64 KiB, as it already is for `.aarch64` Linux: arm64 kernels can be built with 4, 16 or 64 KiB pages, and with `CONFIG_COMPAT` they run AArch32 programs at that page size. `page_size_min` can stay 4 KiB.
