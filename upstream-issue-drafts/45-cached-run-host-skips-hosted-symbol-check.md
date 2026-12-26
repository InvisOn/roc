# Draft: A cached `roc run` host skips the missing hosted symbol check

> **Status 2026-12-26:** filed by us on 2026-12-24 as issue 14695, open. The related part below is issue 15004, also ours and open. Both still apply (upstream `main` `8cff64c759`, from reading): `shimHostExeCacheDigest` (`src/cli/main.zig:2501`) has no hosted-call input, and the `roc run` link (line 2764) names no hosted symbols. Upstream PR 14096 fixes both, from reading: the called functions are in the cache key, and the link asks for them by name.

> **Upstream or ours:** Upstream. The check and the cache are upstream code.

> **Relevance to our arm32 work:** None directly: every test host we use defines every hosted function its platform declares. Found while fixing C48-1 (our #48 made the `roc run` link root the hosted functions the app calls); the owner chose to fix only our part and note this one (2026-12-12). Putting the called functions in the cache key fixed this one too.

Filed: issue 14695, and issue 15004 for the related part.

| | |
|---|---|
| Still an issue? | Yes (2026-12-12, upstream `main` at `c26ff895f6`, by reading the code; nothing was run). |
| Already upstream? | Yes: issues 14695 and 15004. |
| Fixed on our stack? | Yes, in upstream PR 14096. |
| Before filing | Nothing: filed. Issue 14695 has a reproduction. |

---

**Title:** A cached `roc run` host skips the missing hosted symbol check

**What happens**

Before `roc run` links its host executable, it checks that the platform's host inputs define every hosted function the app calls (`verifyHostInputSymbols`). A missing one is reported as an error naming the symbol. The check runs only inside the link. When the executable comes from the run-host cache, there is no link, so there is no check.

The cache key (`shimHostExeCacheDigest`) covers the platform's host inputs and the checked host interface, but not which hosted functions the app calls. So:

1. App A calls only hosted functions the host defines. `roc run` checks, links and caches the host.
2. App B, on the same platform, also calls a hosted function the host does not define. `roc run` restores A's host and skips the check.
3. The shim references hosted functions weakly, so B's call goes through a null pointer and crashes, instead of reporting the missing symbol.

**Where** (upstream `main` at `c26ff895f6`)

- `src/cli/main.zig:2857`: `if (shim_host.restore(ctx))` takes the cached executable; the `else` branch calls `shim_host.link` (2864, 2874).
- `src/cli/main.zig:2640`: `verifyHostInputSymbols(ctx, host_input_paths.items, referenced_hosted_symbols, ...)`, inside `RunShimHost.link`.
- `src/cli/main.zig:2412`: `shimHostExeCacheDigest`, with no hosted-call input.
- `src/cli/main.zig:8768-8771`: the check's doc says a missing hosted symbol "would otherwise resolve weakly to null and crash at the call".

**Related, same link:** the `roc run` link does not root hosted symbols (no `.force_undefined_symbols`, `src/cli/main.zig:2648-2659`), while the `roc build` link does (`src/cli/main.zig:11552-11581`). A hosted function in a host archive member nothing else pulls in resolves to null under `roc run` even when the host defines it. Our stack fixes this one (commit "Test hosted call shapes, and root hosted symbols in interpreter links"), with the app's called functions in the cache key.

**Possible fix**

Check the app's called hosted functions on every run, cache hit or not; or put them in the cache key so a host linked after a passing check is reused only by apps calling the same set.

**Environment**

- OS: Pop!_OS 24.04 LTS, x86_64
