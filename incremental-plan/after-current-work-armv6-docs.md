# After the current work: arm32 CPU floor in the online docs and an announcement

Owner decision (2026-12-13): Roc does not support ARMv6. Do this once the
current work (upstream rebase, arm32-v3) is done; it is not part of the
compiler stack.

## Online docs (roc-lang.org, outside this repo)
- arm32 needs ARMv7-A with NEON: Raspberry Pi 2 or later on a 32-bit OS.
- Not supported: Pi 1 (A, B, A+, B+), Zero, Zero W, Compute Module 1.
- Pi Zero owners: the Zero 2 W ($15) is covered.
- Pi 3 or later: a 64-bit OS lets you use `arm64linux` / `arm64musl`.
- "Illegal instruction" on a Pi 1 or Zero means this gap.

## Announcement post
- What arm32 support covers (which Pis, which OS), and what it does not.
- The same advice as above for ARMv6 owners and Pi 3+ owners.

## Sources
- rfcs/armv6-device-coverage.md (who is covered, numbers with sources)
- rfcs/armv6-vfpv2-floor-rfc.md (why ARMv6 needs a separate target)
