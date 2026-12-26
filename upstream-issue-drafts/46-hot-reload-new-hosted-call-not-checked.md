# Draft: A hot reload that starts calling a hosted function is not checked against the linked host

> **Status 2026-12-26:** still applies (upstream `main` `8cff64c759`, from reading): design.md line 38918 still compares only the host interface identity. The same in upstream PR 14096. Issue 14695 (draft 45) is about the cached host, not about reloading. No issue or PR found.

> **Upstream or ours:** Upstream. Hot reload and its host check are upstream code.

> **Relevance to our arm32 work:** None directly: `roc --watch` runs the dev backend on the machine itself, and our test hosts define every hosted function they declare. Found while fixing C48-1; the owner chose to fix only our part and note this one (2026-12-12).

Not filed. For roc-lang/roc.

| | |
|---|---|
| Still an issue? | Yes (2026-12-12, upstream `main` at `c26ff895f6`, by reading the code; nothing was run). |
| Already upstream? | No issue or PR found (searched 2026-12-26). |
| Fixed on our stack? | No, on purpose. |
| Before filing | Write a reproduction under `roc --watch`. |

---

**Title:** A hot reload that starts calling a hosted function is not checked against the linked host

**What happens**

`roc --watch` links the host executable once and keeps it. Each successful rebuild checks only that the checked host interface identity still matches (design.md, "Hot Loading For Default Dev-Shim Runs": "A successful rebuild validates that the checked host interface identity still matches the already-linked host shim"). The identity covers the platform's whole hosted table, entrypoints and host boundary layouts (`checkedInterpreterHostIdentity`), not which hosted functions the program calls.

The link checks and keeps only the hosted functions the first program called. So when an edit makes the program call a hosted function for the first time:

- If the host does not define it, the rebuild is accepted and the call goes through the shim's weak reference to null, instead of reporting the missing symbol.
- If the host defines it in an archive member the first link did not pull in, the same happens.

**Where** (upstream `main` at `c26ff895f6`)

- `design.md:34881-34883`: the rebuild compares the checked host interface identity only.
- `src/cli/main.zig:1859-1888`: `checkedInterpreterHostIdentity`, hashing the whole hosted table, not the called set.
- `src/cli/main.zig:2640`: `verifyHostInputSymbols` with the called set, only in the first link.

**Possible fix**

On each rebuild, check the new image's called hosted functions against the symbols the linked host defines, and report a missing one (keeping the previous image active), as an interface change is reported today.

**Environment**

- OS: Pop!_OS 24.04 LTS, x86_64
