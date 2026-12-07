# Testing plan: the finished arm32 dev backend

- **Status:** started 2026-12-08. Only the items below are written; the
  rest of the plan (what each Pi adds over qemu, suites, ETAs, pass
  criteria) is still to do, after part 20.
- **Hardware:** a Raspberry Pi 3 and a Raspberry Pi 5, running 32-bit Arm
  code. Nothing runs on either without the owner's explicit OK.
- **Compiler:** `roc` built for arm32 (`-Dtarget=arm-linux-musleabihf
  -Dcpu=generic+v7a+vfp3+neon`), so compile-time evaluation, `roc test` and
  `roc app.roc` run the dev backend's native arm32 code in-process.

## Items queued while the parts were made

- The two-word masked compare has byte tests but no linked case (part 14).
- CI builds the arm32 `fx` cases but runs none of them (part 15).
- Upstream `main` fails the same 12 LSP rename tests on the desktop; check
  them on the Pis too (part 16).

## Community packages on the Pis, with the new backend

Run each package's tests with the arm32 `roc` on both Pis.

### How

1. **First on the desktop (x86_64), with the same compiler commit.** Clone
   each package at a pinned commit and run its tests. This gives each
   package's expected result, and shows which packages the current
   compiler cannot build (many may predate its syntax). A package that
   does not build is recorded, not fixed.
2. **Then on each Pi,** the same commits and commands.
3. **Pass:** every package's results on the Pi equal its desktop results:
   the same expects pass and the same fail. A crash, a hang, a wrong
   value, or a difference from the desktop is a finding.
4. **Record per package:** commit, command, expects run, pass, fail, time
   and peak memory on each machine.

### Packages

What to run: `roc test` on the package's modules for expects in source,
and each test app for expects in separate tests.

- [imclerran/roc-isodate](https://github.com/imclerran/roc-isodate): 927 expects over 4.3k lines; 8 of 10 modules
- [Karakatiza666/roc-s2-geometry](https://github.com/Karakatiza666/roc-s2-geometry): 2,901 expects in source plus 142 in separate tests; 44 of 45 modules
- [Karakatiza666/roc-cbor](https://github.com/Karakatiza666/roc-cbor): 224 in source plus 1,107 in 26 test files
- [Karakatiza666/roc-toml](https://github.com/Karakatiza666/roc-toml): 1,277 expects in 8 test apps; generator script `gen-toml-test.py`
- [lukewilliamboswell/roc-parser](https://github.com/lukewilliamboswell/roc-parser): 3,142 expects; 14 of 15 exposed modules (`Xml` has none)
- [Karakatiza666/roc-mcp-sdk](https://github.com/Karakatiza666/roc-mcp-sdk): 1,099 expects, mostly in separate test apps, plus an end-to-end suite
- [jaredramirez/roc-redis](https://github.com/jaredramirez/roc-redis): about 1,030 expects; 51 of 54 modules
- [lukewilliamboswell/roc-font](https://github.com/lukewilliamboswell/roc-font): 336 in source plus 816 in tests; 14 of 39 files untested by name
- [niclas-ahden/roc-openapi](https://github.com/niclas-ahden/roc-openapi): 384 expects; 7 of 7 modules
- [niclas-ahden/roc-url](https://github.com/niclas-ahden/roc-url): 396 expects over 2 modules, about 10 per 100 lines
- [niclas-ahden/roc-xml](https://github.com/niclas-ahden/roc-xml): 199 expects; 7 of 7 modules
- [Karakatiza666/roc-semver](https://github.com/Karakatiza666/roc-semver): 274 separate expects
- [Karakatiza666/roc-app-header](https://github.com/Karakatiza666/roc-app-header): 182 separate expects; 4 of 5 modules
- [Karakatiza666/roc-base58](https://github.com/Karakatiza666/roc-base58): 133 expects for a ~157-line module
- [Karakatiza666/roc-tar](https://github.com/Karakatiza666/roc-tar): 197 separate expects
- [Karakatiza666/roc-jwt](https://github.com/Karakatiza666/roc-jwt): 110 separate expects; 3 of 4 modules

### Notes

- `roc-toml`'s tests come from `gen-toml-test.py`. Run the generator on
  the desktop and copy its output; the Pis run only `roc`.
- `roc-mcp-sdk`'s end-to-end suite and `roc-redis` may need a server or
  network; run what needs no outside service, and record what was
  skipped.
