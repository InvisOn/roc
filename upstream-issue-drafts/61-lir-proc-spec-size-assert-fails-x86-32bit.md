# `zig build -Dtarget=x86-linux-musl` fails: `LirProcSpec` isn't 256 bytes on 32-bit x86

> **Status 2026-12-22:** still in upstream `main` `7b23e01d28` (line 2202). Not filed. No existing issue or PR found.

> **Upstream or ours:** Upstream. Our branch doesn't change `src/lir`, and upstream's own nightly fails on the same line.

The nightly job `zig-cross-compile (x86-linux-musl)` fails on `main`, for example at `01b14128e8` (run 50668546404) and `298674c63c` (run 50527502590).

`src/lir/LIR.zig:2202` checks the size of a struct at compile time:

    comptime {
        std.debug.assert(@sizeOf(LirProcSpec) == 256);
    }

On x86-linux-musl the size is different, so everything that uses `LirProcSpec` stops compiling:

    src/lir/LIR.zig:2202:25: note: called at comptime here

23 compile steps fail on this in the run at `01b14128e8`. The same nightly also fails on a few `u64`/`usize` mixes (`macho.zig`, `elf.zig`, `eh_frame.zig`, `coordinator.zig`). The arm32 pull request, 14096, fixes those. With them fixed, this check is the only error left for x86.

32-bit Arm passes the check. A likely reason is that `u64` is aligned to 4 bytes in 32-bit x86 and to 8 on Arm (not verified).

Reproduce: `zig build -Dtarget=x86-linux-musl -Dno-bin`

Possible fix: check the size only where `u64` is aligned to 8 bytes, or state the size for both.
