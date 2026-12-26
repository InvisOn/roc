# Draft: a 32-bit `roc test` runs out of address space with 12 or more CPUs

> **Status 2026-12-26:** still applies (upstream `main` `8cff64c759`, from reading): the same 64 MiB budget and the same two pools (`src/compile/coordinator.zig:3743`, `src/eval/inspected.zig:3058`). The same in upstream PR 14096. No issue or PR found.

> **Upstream or ours:** Upstream code: the stack budget (`src/base/stack_budget.zig`), the per-thread evaluation stack (`src/base/eval_stack.zig`) and the two worker pools (`src/compile/coordinator.zig`, `src/eval/inspected.zig`). The sizing is the same on upstream `main` `b165e7051f`. Our only part, in upstream PR 14096, is the arm32 stack switch, which makes arm32 map evaluation stacks at all.

> **Relevance to our arm32 work:** an arm32 `roc` on a host with about 12 or more CPUs fails `roc test --opt=dev` before running any test. Under qemu on a 16-CPU machine, 70 of 240 package test commands failed this way. The Pis have 4 cores and should not hit it. Our qemu package runs use `--jobs=4` until this is settled.

Not filed. For roc-lang/roc.

| | |
|---|---|
| Still an issue? | Yes. Measured at our tip `6a73bdaa72` (base `444f83c5ba`). Upstream `main` `b165e7051f` has the same 64 MiB budget and the same two pools (checked by reading, 2026-12-16). |
| Already upstream? | No match found. `gh search issues --repo roc-lang/roc` for "address space 32-bit stack", "roc_stack_size" and "SystemResources thread" returned nothing (2026-12-16). |
| Fixed on our stack? | No. The fix changes an upstream rule (`stack_budget.zig:7-10`). |
| Before filing | Upstream has no 32-bit native target yet, so the repro needs our arm32 backend or another 32-bit build. Recheck the pool code on the newest `main`. |

---

**Title:** A 32-bit `roc test` runs out of address space: two worker pools × 129 MiB per thread

**What happens**

- On a 32-bit `roc`, `roc test --opt=dev` on a machine with 16 CPUs reports every test root as a compiler error, `dev test backend failed: SystemResources`.
- Sometimes it prints "ran out of memory trying to preallocate virtual address space" instead.
- The same file passes with `--jobs` 1, 2, 4, 8 and 12, and fails at 16.
- Real memory is not the limit: the resident size stays at 200-700 MB.

**Cause**

- Every thread that runs Roc code reserves 129 MiB of address space:
  - a 64 MiB thread stack (`src/base/stack_budget.zig:21`):
    ```zig
    pub const roc_stack_size: usize = 64 * 1024 * 1024;
    ```
  - a 65 MiB evaluation stack (64 MiB plus a 1 MiB guard), mapped the first time the thread runs compiled code and kept until the thread exits (`src/base/eval_stack.zig:132-152`).
- `roc test --opt=dev` holds two pools of such threads at once, each with one thread per CPU:
  - the coordinator's workers, alive through the test run (`src/compile/coordinator.zig`, the `workerThread` spawn loop);
  - the test-root workers (`src/eval/inspected.zig`, `optimizedTestWorkerCount` and the `boolRootWorker` spawns).
- With 16 CPUs that is 2 × 16 × 129 MiB ≈ 4 GiB, the whole 32-bit address space, before the `roc` image (about 251 MiB) and the heap.

**Evidence** (arm32 `roc` under `qemu-arm-static -cpu cortex-a9`, 16 CPUs)

- `qemu -d page`: the guest reaches 4,003 MiB mapped, 56 regions of 64 MiB (28 thread stacks and 28 evaluation stacks), then the next 64 MiB map fails.
- `qemu -strace`: musl's `pthread_create` gets `mmap2(NULL,67448832,...) = -1 ENOMEM`.
- The two messages:
  - `SystemResources`: `pthread_create` returns `EAGAIN`, which `std.Thread` maps to `error.SystemResources`; `roc test` reports every root of the batch as a compiler error.
  - "preallocate virtual address space": the evaluation stack's mmap fails first, returning `error.OutOfMemory`, and `main` prints that text for any `OutOfMemory`.
  - Which map fails first depends on the layout.
- A 4 MB 32-bit program that holds N threads, each with an S MiB stack and an S+1 MiB map: 32 × 64 MiB fails; 32, 64 and 80 × 16 MiB fit.

**Who hits it**

- Any 32-bit `roc` with about 12 or more CPUs: qemu-user on a desktop or in CI, and 32-bit userlands on many-core 64-bit Arm servers.
- A 32-bit kernel gives a process about 3 GiB, so there it fails earlier, at about 9 CPUs.

**Possible fixes**

1. **Size `roc_stack_size` by the target's pointer width,** for example 16 MiB on 32-bit.
   - `build.zig` imports `stack_budget.zig` by path, so there `builtin` is the build machine. The value must be a function of the target, not of `builtin`.
   - Cost: a 32-bit program overflows its stack at a smaller recursion depth, and the "same budget everywhere" rule (`stack_budget.zig:7-10`) becomes "same budget for each pointer width".
   - Benefit: small and deterministic; fits about 40 workers per pool.
2. **Run test roots on the coordinator's existing workers,** instead of starting a second pool.
   - Cost: a larger change, shared with the LLVM path. On 4 GiB it still fails from about 26 workers.
   - Benefit: half the threads and reservations on every host.
3. **Map the evaluation stack per run instead of per thread.**
   - Cost: an mmap, munmap and fresh page faults per root on every host.
   - Benefit: the peak follows the roots running, not the threads ever used.

1 fixes the 32-bit case; 2 is worth doing on its own merits.

**Test**

- A `base` test, run on a 32-bit target: hold 2 × 16 threads spawned with `spawnStackSize()`, each inside `eval_stack.run`, and expect no error.
- It fails at 64 MiB and passes at 16 MiB.
