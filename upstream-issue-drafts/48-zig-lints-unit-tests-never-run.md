# The unit tests in `ci/zig_lints.zig` never run

> **Status 2026-12-26:** still applies (upstream `main` `8cff64c759`, from reading): `build.zig:2895` builds the lint only as an executable. Upstream PR 14096 adds a case to one of these tests but no test compile either. No issue or PR found.

## What happens
- `ci/zig_lints.zig` has its own `test` blocks. For example:
  - "raw .w64 lint allows only code for one instruction set"
  - two others; 3 tests at `7a684b27af`.
- `build.zig` only builds `zig_lints` as an executable, and runs it as `run-check-zig-lints`.
- No build step compiles the file as a test. So CI never runs these tests, and a lint change that breaks one still passes.

## Where
- At `upstream/main` `77e4768287`, in `build.zig`:
  - line 2797: `zig_lints` is an executable;
  - lines 4937 and 4953: `ci/tidy.zig` and `ci/restamp_zig_cache.zig` each get a test compile, registered with `test_suites`.
  - `ci/zig_lints.zig` gets no test compile.

## How to see it
- Break one of the lint's tests on purpose, for example by changing its expected output.
- `zig build run-check-zig-lints` still passes, and so does every test step.
- `zig test ci/zig_lints.zig` fails.

## Suggested fix
- Give `ci/zig_lints.zig` a test compile like the ones for `ci/tidy.zig` and `ci/restamp_zig_cache.zig`, so the test steps run it.

## How we found it
- While changing the raw `.w64` lint for the arm32 backend, we added a test case to it.
- We had to run it with `zig test ci/zig_lints.zig` by hand.
