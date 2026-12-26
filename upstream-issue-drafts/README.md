# Upstream issue drafts

Drafts of issues for roc-lang/roc, one per problem found during the arm32 work. A few are for other projects.

The arm32 work is upstream PR 14096, open since 2026-12-21. Its branch is `arm32-ARMv7-A` on the fork (fork PR #79). "Our arm32 branch" and "our stack" below mean that branch or an earlier version of it.

**Filed:** 01 (11995), 04 (12200), 05 (12479), 06 (12202), 08 (12198), 09 (12199), 17 (12201), 29 (12176), 30 (12197), 31 (12179), 32 (12207), 10 (12480), 13 (12481), 19 (12483), 11 (12499), 33 (12500), 35 (12520), 36 (12531), 14 (12532) and 45 (14695, with 15004 for its related part). Someone else filed 39 (12635) and 40 (12636) on 2026-10-26; both closed 2026-10-29. Upstream fixed 21, 22, 28, 34 and 37 (PR 12557, `f6c6cfb3d2`) before we filed them. Once a draft is filed or fixed, it is removed from this folder. Older versions are in this branch's history.

**Status 2026-12-26 (newest check).** Upstream `main` at `8cff64c759`, and upstream PR 14096 at `7b22a23dff`. The code was read and issues and PRs were searched. For 47, the PR's list of test suites was read. For 50, 58 and 61 the logs of upstream's Nightly Gate were read, up to the run of 2026-12-25 (51843943915, `a7e0ec9eff`). Nothing was run, except draft 26's script. Each draft has the detail in its first line. Where this list and older text below disagree, this list is right.

- **Still applies, and PR 14096 doesn't fix it:**
  - 02, 12, 26, 41, 44, 46, 48, 52, 55
  - 47: the PR skips the wasm backend tests on 32-bit hosts, but the 20 eval tests stay as they are
  - 51: PR 14038 by someone else is open for this kind of bug
  - 66
- **Still applies, and PR 14096 fixes it:**
  - 07: four small places are left on `main`
  - 16: for `.arm` only
  - 45: filed by us as issues 14695 and 15004, both open
  - 57 (Zig): the PR works around it for Roc
- **Partly fixed upstream:**
  - 50 and 58: the panics are fixed by PR 14034. The dict capture tests still failed on 2026-12-21, on allocation counts. They haven't been reached in a run since.
  - 59: the stack overflow is fixed by PR 14133. The quadratic time is left.
- **Seems fixed by chance:** 61. The error is gone from the nightly runs since 2026-12-24.
- **Reported by someone else:**
  - 64: issue 14421, open
  - 67, case 2: issue 14404, open. Case 1 isn't reported.
- **Already reported:** 53, as Zig issue 37018 on Codeberg, by us
- **Filed:** the bytebox draft, as bytebox issue 92, open
- **Can't tell without a run:** 27, 60, 63
- **Probably not a bug:** 15
- **Not filed, gaps not checked again:** 65. Its list of related issues is updated.

**Not drafted (nightly runs up to 2026-12-25):**

- The two 32-bit `zig-cross-compile` jobs still fail to compile (`u64` used as `usize`). PR 14096 fixes those lines.
- Since the run of 2026-12-22 the arm job also fails the interpreter shim's import check, on `__aeabi_unwind_cpp_pr0`. The x86 job fails the same check on `__udivdi3` (seen 2026-12-25).
- `DerivedCodecRepeatedNominals.roc` still panicked at `speed` on 2026-12-21. The Windows job passes since 2026-12-22. The Linux and macOS jobs haven't reached it since.

**Status 2026-12-21.** Upstream `main` at `61b6369956`. The code was read and issues and PRs were searched. For 20, 23, 24, 25, 49, 50 and 58 the logs of upstream's Nightly Gate of 2026-12-20 (run 50668546404, `01b14128e8`) were read. Nothing was run, except draft 26's script.

- **Still applies:**
  - 02, 12, 26, 41, 44, 46, 48, 52, 55, 59: also on our arm32 branch
  - 16, 45, 47: fixed on our arm32 branch only (16 for `.arm`)
  - 51: a draft PR by someone else, 14038, is open for this kind of bug
  - 57 (Zig): Roc works around it on our arm32 branch
- **Partly fixed:**
  - 07: two small places are left, both fixed on our arm32 branch
  - 50 and 58: the panics are fixed by PR 14034; the dict capture test still fails, on allocation counts
- **Fixed upstream** (drafts deleted 2026-12-21, last in commit `57daaee73c`):
  - 03: PR 13277
  - 38: PR 12932
  - 42: PR 13739
  - 43: issue 13648, closed; PR 13891
  - 49: PR 14034
  - 54: PR 13906
  - 56: PR 13883
- **No longer seen in the nightly run** (drafts deleted 2026-12-21, same commit): 20, 23, 24, 25
- **Already reported:** 53, as Zig issue 37018 on Codeberg, by us
- **Can't tell without a run:** 27, 60
- **Probably not a bug:** 15

**Not drafted then (seen in the same nightly run):** the two 32-bit `zig-cross-compile` jobs fail to compile (`u64` used as `usize`), and `DerivedCodecRepeatedNominals.roc` panics at `speed` ("checked record cursor was missing sealed field label", the test for issue 11563). No issue was found for either.

**Checked before that:** 2026-11-01, against upstream `main` at `f7bef6b38f`. Every draft's code was read there and upstream's issues and PRs were searched (updated since 2026-10-15). Nothing was run, and the CI drafts (20, 23, 24, 25, 27) were not rechecked against CI runs. Results:

- 39 and 40 were filed by someone else (12635, 12636) and closed 2026-10-29. 12635: "No longer reproduces" (rtfeldman). 12636: closed with no comment. Neither links a PR. 12649 (merged 2026-10-27) runs every size and speed CLI case in CI, so the gap that hid both is closed. Both drafts are removed.
- 16: PR 12513 was closed unmerged on 2026-10-25. Its author said their next, larger PR will include the change. The stub still writes `ret` for `.arm`.
- Every other draft (02, 03, 07, 12, 15, 20, 23, 24, 25, 26, 27, 38, 41, 42) is unchanged upstream, with no issue or PR.
- Filed issues: 12479, 12480, 12483, 12500, 12520, 12531 and 12532 are closed as completed. 12481 and 12499 are open with no comments or linked PRs.

The 2026-10-20 check read every draft's code too, plus upstream's Nightly Gate run of 2026-10-19 for the CI drafts. "By reading the code" means nobody ran anything, unless a draft says a test was run. Earlier checks: 2026-10-20 at `5fc587cf51`, 2026-10-17 at `43b87451c5`, 2026-10-10 at `faecf66d88`, and first on 2026-10-02 at `d16a6598e4`.

**Not to be filed (owner, 2026-10-24):** the owner will not file the drafts that are here now (02, 03, 07, 12, 15, 16, 20, 23, 24, 25, 26, 27), and will likely fix them as part of their own arm32 implementation. They stay here as notes for that work. New problems still get a draft, under the same rules as before.

**New, for the owner to decide (2026-10-24):** 38, static data and the wasm code generator lay out erased callables with the compiler host's constants (`static_data.zig:1404`, `WasmCodeGen.zig:2790` and others). Seems latent: the values agree today because of rounding, and for the wasm metadata offset because the compiler registers the offset it chose. Same family as 07.

**Also new (2026-10-24):** 39, the LLVM backend crashes building wasm32v1 code that passes a vector ("scalar parameter split into 16 register pieces"). 40, a cached wasm32 dev build serves only one of a URL package's exports from its object pack. Both come from CLI tests that CI never runs, because CI filters `--include-llvm` tests to names with `[size]` or `[speed]`. Both were filed by someone else and closed (see "Checked before that"), and removed from this folder.

**New (2026-10-26):** 41, generated exit code mixes `exit` and `exit_group`: the glibc stub's `abort` and the LLVM backend's x86_64 `_start` call `exit`, while the aarch64 `_start` and the default Linux runtime call `exit_group`. Found in fold step 7's reference check; `dispatch/isa` (fork PR #9 after its next push) now uses `exit_group` for the 32-bit ARM stub.

**Also new (2026-10-26):** 42, compile-time evaluation segfaults on aarch64 Linux with 16 KiB pages: `HostSplice.link` aligns the static data to `page_size_min`, so making the code executable also protects the start of the static data. Found on the aarch64 device in fold step 7; fix in fork PR #10 (`b1df3f9f18`). Not to be filed for now (owner, 2026-10-27).

**Changed (2026-10-28):** 03 is to be filed after all, as an issue; its fix (the instruction cache flush, `200333a587`) goes into the shared-driver PR. The draft is updated against `main` at `bad769be8e` and is reviewed with the owner before filing.

**New (2026-12-02):** 43, growing a list of zero-sized items never checks the new length (N-144). Filed as issue 13648; fork PR 23, the proposed fix, is closed. The draft holds that PR's review notes.

**Also new (2026-12-02):** 44, the LLVM backend returns `error.CompilationFailed` when its builder or function is missing (232 lines plus `builderAndWip`), where design.md requires a debug assertion and `unreachable`. Found by the automated review of fork PR 23, which copied the pattern once. Same rule as the design-violation audit's error-return notes.

## Preferred filing order (kept for reference)

Written in October 2026. 03, 20, 23, 24 and 25 are fixed or gone since, and their drafts are deleted. See the status list at the top.

Proven bugs with a test come first, then bugs that only matter on 32-bit, then CI problems. Each line says why it sits where it does. The fork PR is the fix, tested on InvisOn/roc, which can be offered with the issue.

1. **26**, stale line-number exclusions. 10 of the 11 entries exempt nothing anymore, and a script in the draft proves it (rechecked 2026-10-24). Fix: fork PR #5.
2. **02**, the snapshot tool records real compile errors as "not implemented". It hides failures from the snapshot test. Fix: fork PR #7.
3. **03**, no instruction cache flush before JIT code runs. Upstream gets away with it today mostly by luck. Fix: fork PR #8, not yet tested on aarch64, so test it there before filing.
4. **07**, 32-bit host readiness. Matters only for a 32-bit target or host, and it is the biggest draft, so file it once the smaller ones have landed.
5. **12**, abs64 relocation sized by the host. Matters only for a compiler running on a 32-bit machine. Fix: fork PR #3.
6. **27**, minici artifact download fails now and then. Minor, a rerun passes.
7. **23**, full-CI Linux jobs get killed. Upstream's own Nightly Gate shows it every night, so an issue adds little.

Don't file these yet:

- **16**, glibc stub writes `ret` for arm. Upstream PR 12513 was closed unmerged (2026-10-25); its author said their next PR will include the change. File the issue only if that PR doesn't come or leaves it out.
- **15**, U64 discriminant load. Probably not a bug, see the draft. Confirm it with a test first, or drop it.
- **20**, **24** and **25**. Probably fixed (20, 24) or unknown (25). Rerun them on current `main` first, and drop the ones that pass.

Before filing any of them, follow "Before filing" in the draft itself and check it on current `main`.

The table below covers drafts 01 to 40 and was last checked on 2026-11-01. "Our reference" is an older arm32 branch, not PR 14096. For the current state, and for drafts 41 and up, see the status list at the top.

| File | Why it matters to our arm32 work | Reported? | Still an issue? (2026-10-20, upstream `main` `5fc587cf51`, code reading; rechecked 2026-11-01 at `f7bef6b38f`, line numbers updated) | Already upstream? (all issues and PRs searched 2026-10-20; again 2026-11-01) | Fixed on our reference? (`e44053abb1`) |
|---|---|---|---|---|---|
| `02-snapshot-tool-errors-as-not-implemented.md` | While arm32 code generation was unfinished, real arm32 compile errors were recorded as "not implemented" instead of failing. Our reference fixes it. | no | yes: `src/snapshot_tool/main.zig:3978`, `else \|_\|` still sets `supported = false` | none. 12199 (our 09) is a different snapshot-tool bug | yes, `d910f7aa39`: `processDevObjectSnapshot` already skips unsupported targets before compiling, so any compile error left is real; it now logs the error and fails the snapshot instead of recording `NOT_IMPLEMENTED` |
| `03-icache-not-flushed-before-jit.md` (removed) | Needed for arm32. Without the flush, newly written code doesn't run reliably on 32-bit ARM. Our reference adds it. | no | yes: `ExecutableMemory.zig:404-408` calls `mprotect`, no flush | none for `ExecutableMemory`. 11193 and 11452 (merged) gave only the machine-code shim its flush | yes, `49bf1449b9`: the shim's flush moved from `src/machine_code_shim/instruction_cache.zig` to `src/backend/dev/instruction_cache.zig` so both share it, and `protectExecutable` calls it before `mprotect` (`ExecutableMemory.zig:409`), which flushes with the `cacheflush` syscall on 32-bit ARM; every error set listing `ExecutableMemory`'s errors gains `FlushInstructionCacheFailed` |
| `07-32-bit-host-readiness.md` | A 64-bit machine compiling for arm32 is exactly where the two word sizes differ. Our reference fixes these places. | no | yes: `LirCodeGen.zig:8410, 8423, 14298, 14305, 14639, 14792` (and the other `builtins.erased_callable` uses near them); `eval/mod.zig:18`; `compile_time_host.zig:39` stamp (could be added) | none. 9436 (closed) was the same habit in the LIR interpreter | yes: `f4af9e372d` uses the target's `word_size` for the Debug string alignment check, the erased-call descriptor array and the drop-pointer offset; `d69fb5eb7f` derives erased-callable payload offsets from the builtins structs scaled by the target word (`erased_layout`), with a compile-time check that every field is pointer-sized; `1344ce3159` makes `backendAvailable(.wasm)` false on 32-bit hosts |
| `12-abs64-relocation-sized-by-host.md` | Matters only for a compiler running on arm32. Our reference doesn't change it. | no | yes: `Relocation.zig:253-264` branches on `@sizeOf(usize)` | none | no (`Relocation.zig:403-404`); matters to us only for a compiler running on arm32 |
| `15-u64-discriminant-load.md` | None in particular. Noticed while reading the backend. | no | probably not: the 8-byte load happens only for a `U64` target, and upstream always reads discriminants into `U32` locals; the refcount helper masks | none | no (`LirCodeGen.zig:13898`); unconfirmed |
| `16-glibc-stub-ret-for-other-arches.md` | `arm32linux` uses the glibc stub, and `ret` is not a 32-bit ARM instruction. Our reference gives arm its own stub. | no | yes: `glibc_stub.zig:24, 93, 100` write `ret` for `.aarch64_be, .arm, .wasm32, .other` | PR 12513 fixed `.arm`; closed unmerged 2026-10-25, its author plans to include it in their next PR | yes, `4010c2a45e`: `.arm` gets its own stub body, `mov r0, #0` / `bx lr` (`glibc_stub.zig:24, 103`); `.aarch64_be, .wasm32, .other` still write `ret` |
| `20-llvm-range-iteration-abort.md` (removed) | It failed a job in our CI. arm32 doesn't use the LLVM backend, so it's unrelated to our code. | no | **probably fixed**: upstream's Nightly Gate 2026-10-19, `eval-llvm (macos-15)`: 17 failures, all `LlvmBackendUnavailable` (wide UTF decoding, a Fluxsort case), none of the range cases. Not rerun on the Pi 5 | none | not ours (upstream CI) |
| `23-full-ci-linux-jobs-killed.md` (removed) | The arm32 eval steps come after the job that gets killed, so they never run on GitHub. We run them in a separate, smaller job. | no | yes, on upstream's own Nightly Gate (fails every night 2026-10-16..19; 2026-10-19 `zig-cross-compile (arm-linux-musleabihf)` exit 143, runner shutdown); visible to upstream, low value to file | none filed; upstream's own Nightly Gate shows it every night | not ours (upstream CI) |
| `24-releasefast-test-failures.md` (removed) | They failed our CI. We had to trace them to upstream before we could trust our own results. | no | **probably fixed**; not rerun | none | not ours (upstream tests) |
| `25-macos-15-intel-glue-failures.md` (removed) | It fails in our CI. Unrelated to our code. | no | unknown: `zig-tests (macos-15-intel)` was cancelled after 6 h on 2026-10-19; the `LlvmBackendUnavailable` part now shows in `eval-llvm (macos-15)` | none | not ours (upstream CI) |
| `26-stale-line-number-exclusions.md` | Our changes move lines in the checked files, so the skipped lines land on the wrong code and the check passes or fails for the wrong reason. | no | yes, rechecked 2026-10-24 on `b9ec1d6645`: 10 of 11 entries excuse nothing (script in the draft) | none (searched 2026-10-24) | fix in fork PR #5 (open): the check fails on unused entries, and the ten stale ones are removed |
| `27-minici-artifact-download.md` | It sometimes fails our PR's CI run before any test runs. A rerun passes. | no | yes (2026-10-02); minor | none | not ours (upstream CI) |
| 39: The LLVM backend crashes building wasm32v1 code that passes a vector (removed) | None directly. Found testing fold step 5 with `--include-llvm`. | yes, by someone else: 12635 (closed, no longer reproduces) | — | — | — |
| 40: A cached wasm32 dev build serves only one of a URL package's exports from its object pack (removed) | None today; check in part 8 once arm32 builds use URL packages. | yes, by someone else: 12636 (closed) | — | — | — |
| 01: Default-platform glibc programs built with `--opt=dev` crash at startup (removed) | Found bringing up `arm32linux`, where the dev backend is the only backend. Our reference fixes it for every target. | yes, 11995 (closed) | — | — | — |
| 04: A passing backend unit test prints a WASM merge message that zig build shows as a failed command (removed) | It made our backend test runs report failure with every test passing. Our reference fixes it. | yes, 12200 (closed) | — | — | — |
| 05: Relocation patching guesses the instruction set from the code bytes (removed) | A byte test can't tell a third instruction set apart, so arm32 needed the caller to pass it. Our reference does that. | yes, 12479 (closed) | — | — | — |
| 06: No prerequisite list mentions MiniCI's `run-test-repl-wasm` needs Node.js (removed) | We lost time to missing tools the first times we ran minici. | yes, 12202 (closed) | — | — | — |
| 08: wasm miscompile `List.sublist` narrows a `U64` start index to 32 bits (removed) | Doesn't affect arm32. Found while studying how the other 32-bit target (wasm) handles 64-bit values. | yes, 12198 (closed) | — | — | — |
| 09: The snapshot tool hashes `dev_object` programs that failed to type-check (removed) | We made this mistake ourselves: a snapshot we added had a type error and was hashed anyway. | yes, 12199 (closed) | — | — | — |
| 10: A loaded LIR image has no recursive-graph keys in its layout store (removed) | We hit it building the oracle that hashes every eval case's machine code. We took another route. | yes, 12480 (closed) | — | — | — |
| 11: Procedure symbol names change with every change to the compiler's source (removed) | Our 64-bit oracle compares machine code byte for byte, but the names differ between any two compilers. We rename symbols before comparing. | yes, 12499 (open) | — | — | — |
| 13: Fallback in dev backend (a string result stored from one register) (removed) | None in particular. Found while reading the backend for word-size assumptions. | yes, 12481 (open) | — | — | — |
| 17: `run-check-git-lints` pads a file name with NUL bytes (removed) | Seen in the lint output on our branch. Cosmetic. | yes, 12201 (closed) | — | — | — |
| 19: Dev backend: extra shifts before storing a single byte (removed) | None in particular. Noticed while reading the backend. | yes, 12483 (closed) | — | — | — |
| 29: LSP integration test depends on the contents of `/tmp` (removed) | None to arm32. It failed a minici phase during one of our syncs. | yes, 12176 (closed) | — | — | — |
| 30: Segfault in `fuzz-build` (removed) | It blocks AFL++ fuzzing of the dev backend. Our arm32 `setjmp` is written the same way and would break the same way. | yes, 12197 (closed) | — | — | — |
| 31: A syntax error in an app file makes `roc check` check a nearby `main.roc` instead (removed) | None to arm32. Found while confirming draft 29. | yes, 12179 (closed) | — | — | — |
| 32: `apt install afl++` in the fuzzing guide no longer works since Zig 0.17 (removed) | It blocks AFL++ fuzzing of the dev backend before draft 30's crash is even reached. | yes, 12207 (closed) | — | — | — |
| 33: The deep "curried lambdas" eval test now needs three times the memory (removed) | It blocks our sync. The test now needs more memory than a 32-bit process can have, so it fails on arm32. | yes, 12500 (closed) | — | — | — |
| 35: The nested procedure path pool grows with the square of nesting depth (removed) | It blocks our sync. Since `55a9d652c1` the deep "closures nested as call arguments" test runs out of memory on arm32. | yes, 12520 (closed) | — | — | — |
| 36: `dev_object` snapshot hashes depend on the compiler build (removed) | It blocks our sync. Three of our `dev_object` snapshots fail minici after every merge since `16a3cb76e5`. | yes, 12531 (closed) | — | — | — |
| 14: `list_get_unsafe` quietly cuts an i128 or Dec index down to 64 bits (removed) | None in particular. Found while reading the backend for word-size assumptions. Fix offered as fork PR #6. | yes, 12532 (closed) | — | — | — |

Every draft is about upstream's code or CI. None is a bug in our reference branch; those were fixed there and are listed in the verification note's findings table.

Some drafts can't fail upstream today:

- 07 and 12 matter only for a 32-bit machine or target.
- 03, 10, 11 and 16 are in upstream code that nothing upstream currently reaches, or reaches only by luck.

Each draft's first lines say which case it is.

**Deleted 2026-10-02:** 18, the type checker panic on basic-cli 0.22.2. Someone else reported it as 11640, and 11671 fixed it. It no longer happens on the nightly with basic-cli 0.22.2 or 0.23.0.

**Not drafted:**

- Deleting part of `.zig-cache/o` breaks Zig's cache. That is how Zig behaves, not a Roc bug.
- Suggestions rather than bugs: stop committing prebuilt binaries, report peak memory per test, and the byte-for-byte comparison oracle. See `projects/big/arm32-dev-backend-upstream-now.md`.

**New (2026-12-12):** 45, a cached `roc run` host skips the missing hosted symbol check, so an app calling a hosted function the host lacks crashes on a null call instead of an error; it also notes that upstream's `roc run` link roots no hosted symbols (our #48 fixes that part). 46, a hot reload that starts calling a hosted function is not checked against the already-linked host. Both found while fixing C48-1, by reading the code at `c26ff895f6`; the owner chose to fix only our part and note these (new rule: an issue that doesn't affect us and isn't our code gets a draft here).

**New (2026-12-12):** 47, twenty eval unit tests assume a 64-bit host: 12 run wasm under bytebox unconditionally (it cannot reserve 4 GiB in a 32-bit process), and 8 hard-code 64-bit widths or layouts. Found while classifying the arm32 eval unit test failures (lane G); the owner chose to note them rather than change upstream's tests (rule: an issue that doesn't affect us and isn't our code gets a draft here).

**New (2026-12-12):** 48, the unit tests in `ci/zig_lints.zig` never run: `build.zig` builds the lint only as an executable, while `ci/tidy.zig` and `ci/restamp_zig_cache.zig` get test compiles. Found while writing the lint fixup into our #67, whose new test case had to be run by hand.

**New (2026-12-15):** 49, 50 and 51, found by the testing plan's phase A run at our tip `5cf6e24bc6` (`reviews/testing-tip/phase-a.md`). 49: ARC invariant "payload read of discriminant 1 on a value proven to hold discriminant 0" in `boxy.codec.parse_helper`, at `--opt=size`/`speed` with `--specialize=no` (the padded nominal and Json field name echo tests). 50: issue 12957's dict-capture test panics in ARC ("ARC field take reached an absent aggregate resource") at `size`/`speed`. Upstream `main` `444f83c5ba` fails both the same way. 51: `--opt=speed` crashes when a string pattern capture outlives its heap source; shown by our new fx spec `string_pattern_captures.roc` (from `5d0d67be95`), which upstream's compiler also fails.

**Also new (2026-12-15):** 52, the glue unit image cache test fails under `--glue-opt size` and `speed`: the runner adds `--opt=size|speed` to the test's `roc glue` runs, and only `--opt=dev` runs from unit images. Upstream code, same as at `444f83c5ba`; not yet run there.

**New (2026-12-15):** 53, for Zig, not Roc: on arm32 Zig 0.17.1 passes a 4-byte-aligned `extern struct` with a field wider than 4 bytes as if it were 8-byte aligned (`src/codegen/arm/abi.zig`), so a C-ABI callee reads it from the wrong registers. Found by the fx test host's padding spec under qemu.

**New (2026-12-15):** 54, `F32`/`F64` `round_to_*_try` rounds the largest float below 0.5 up to 1 (`floor(x + 0.5)` in `Builtin.roc`). Upstream builtin code; reproduces on `b165e7051f` with the interpreter and dev. Found while designing the arm32 gap test package.

**New (2026-12-16):** 55, a 32-bit `roc test --opt=dev` runs out of address space with 12 or more CPUs: two worker pools each start one thread per CPU, and each thread reserves a 64 MiB stack plus a 65 MiB evaluation stack. Upstream code, same sizing on `b165e7051f`. Found when 70 of 240 package test commands failed under qemu on 16 CPUs; all pass with `--jobs=4`.

**New (2026-12-16):** 56, the signed `mod_by` doc comments say the result is "always in the range `0` up to … the absolute value of the divisor" and also that it takes the divisor's sign; the code follows the second (`I8.mod_by(7, -3) == -2`). Upstream docs only. Found while writing the arm32 gap test package.

**New (2026-12-16):** 57, for Zig, not Roc: `std.heap.page_size_max` is 4 KiB for 32-bit Arm Linux, so on an arm64 kernel with 16 KiB pages (the Pi 5's default) `page_allocator` unmaps a 4 KiB piece, gets `EINVAL`, and hits `unreachable`. Every arm32 `roc` command aborts there; Roc's own binaries are being fixed in our stack by overriding `page_size_max`. Found in phase B on the Pi 5.

**New (2026-12-16):** 58, upstream `main` `0107675934` fails 4 of its own `run-test-cli` tests at `--opt=speed`/`size`: `boxy_padded_records` (certifier "payload read of discriminant 1 on a value proven to hold discriminant 0", like closed 13720) and `app_closure_dict_capture.roc` ("ARC field take reached an absent aggregate resource", like open 13722). Reproduced with upstream alone. Found in the rebased tip's checks.

**New (2026-12-17):** 59, since `7be76061a7` (PR 13917, in `b165e7051f`) a failed JSON primitive runs `skip_json_value` over the whole value to name its kind, so a custom parser that tries kinds in turn (roc-openapi's `JsonValue`) is O(depth × size) and the recursive skip overflows the interpreter's stack. Explains roc-openapi's 20-times slowdown (0.9 to 21 s, ReleaseFast, native) and its new arm32 interpreter stack overflow. Related to open 13918. Not fixed on `main` `24baf3ba40`.

**New (2026-12-21, entry added late):** 60, `roc test` exits 1 and prints nothing when a platform with isolated inputs has no target this machine can run and the file has an `expect!`. The expected report is never printed. Not yet checked with an upstream build.

**New (2026-12-22):** 61, the nightly `zig build -Dtarget=x86-linux-musl` fails because `src/lir/LIR.zig:2202` asserts that `LirProcSpec` is 256 bytes, which isn't so on 32-bit x86. With our PR's `u64`/`usize` fixes it is the only error left there.

**New (2026-12-22):** 63, `roc build --opt=speed` stops with "ownership balance grows without bound" on a valid program that builds at `size` and `dev`. Seen with a Debug compiler on our base, for `x64musl` too. Not tried on newer `main`.

**New (2026-12-22):** 64, the default platform's crash backtrace names `Echo.line!` instead of `main!` at `size` and `speed`. Seen on `x64musl` too. Not tried on newer `main`.

**New (2026-12-22):** 65, one issue for the 104 documentation gaps that apply to release 0.1.0, grouped by area, 91 of them with an example run on 0.1.0. They are the 103 rows of `DOCS_GAPS.md` that apply to 0.1.0, with the `roc test` row split in two. Every example was run again and every gap compared with the live pages. Existing issues were searched: none covers a whole gap, and the related ones are linked. Too long for one issue body: the summary and checklist go in the body, each area as a comment.

**New (2026-12-22):** 66, the language server doesn't offer "Annotate with its inferred type" on a type's methods, and shows no inlay hint for their type. It compares the source text `inc` with the stored name `Counter.inc`. Seen on 0.1.0 and `main` `7b23e01d28`.

**New (2026-12-22):** 67, the same action can insert an annotation that `roc check` rejects: `value : _a` on a local value, and `main! : _arg => [Ok({})]` in an app with no header. Seen on 0.1.0 and `main` `7b23e01d28`.

**New (2026-12-22):** `bytebox-memory-init-bounds.md`, for `rdunnington/bytebox`, not Roc. `memory.init` crashes instead of trapping when an offset is near 2 GiB, and `memorySlice` checks its bounds wrongly. Filed: https://github.com/rdunnington/bytebox/issues/92.
