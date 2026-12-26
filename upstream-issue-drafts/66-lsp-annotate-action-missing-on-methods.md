# LSP: "Annotate with its inferred type" isn't offered on a type's methods

> **Status 2026-12-26:** seen on x86_64 Linux with release 0.1.0 and with a Debug compiler built from `main` `7b23e01d28` plus local changes. Those don't touch the language server's code, only one of its test files. Still applies (upstream `main` `8cff64c759`, from reading): `src/lsp/cir_queries.zig` is unchanged. Not filed. No existing issue or PR found (searched again 2026-12-26).

> **Upstream or ours:** Upstream. It happens with the 0.1.0 release.

**What happens**

- With the cursor on a method's name, the language server doesn't offer "Annotate with its inferred type". Usually it offers nothing at all. For a type declared inside a function, it offers only the expect test for the enclosing function.
- A method here means any definition in a type's `.{ }` block: functions, effectful functions and constants, in `:=` and `::` types, in nested types, and in types declared inside a function.
- It makes no difference whether the file is a type module, an app with a platform, or an app with no header.
- Selecting the whole file doesn't offer it either.
- The inlay hint with the method's type is missing too. Its parameters do get hints.
- Top-level functions, and local values inside a method, are offered the action.
- Hover on the method's name shows its type, so the type is known.

**Repro**

`Counter.roc`:

    Counter := { n : I64 }.{
        inc = |c| Counter.{ n: c.n + 1 }
    }

    helper = |x| Str.concat(x, "!")

`ask.py` (Python 3, no packages) sends the requests an editor sends, and writes the file with the edit applied to `edited/`:

    """python3 ask.py ROC FILE LINE COLUMN   (1-based, as an editor shows them)"""
    import json, os, subprocess, sys, threading

    roc, path = sys.argv[1], os.path.abspath(sys.argv[2])
    line, column = int(sys.argv[3]) - 1, int(sys.argv[4]) - 1
    source = open(path).read()
    uri = "file://" + path
    server = subprocess.Popen([roc, "experimental-lsp"], stdin=subprocess.PIPE,
                              stdout=subprocess.PIPE, stderr=subprocess.DEVNULL)
    timeout = threading.Timer(60, server.kill)
    timeout.daemon = True
    timeout.start()

    def send(message):
        body = json.dumps({"jsonrpc": "2.0", **message}).encode()
        server.stdin.write(b"Content-Length: %d\r\n\r\n" % len(body) + body)
        server.stdin.flush()

    def ask(number, method, params):
        send({"id": number, "method": method, "params": params})
        while True:
            length = 0
            while (header := server.stdout.readline().strip()):
                if header.lower().startswith(b"content-length:"):
                    length = int(header.split(b":")[1])
            if not length:
                sys.exit("the server stopped")
            reply = json.loads(server.stdout.read(length))
            if reply.get("id") == number:
                return reply["result"]

    def show(method, params, result):
        shown = {k: v for k, v in params.items() if k != "textDocument"}
        print(method, json.dumps(shown))
        print("  ->", json.dumps(result).replace(uri, "file:///" + os.path.basename(path)))

    document = {"uri": uri}
    cursor = {"line": line, "character": column}
    ask(1, "initialize", {"processId": None, "rootUri": None, "capabilities": {}})
    send({"method": "initialized", "params": {}})
    send({"method": "textDocument/didOpen", "params": {"textDocument": {
        "uri": uri, "languageId": "roc", "version": 1, "text": source}}})

    params = {"textDocument": document, "range": {"start": cursor, "end": cursor},
              "context": {"diagnostics": []}}
    actions = ask(2, "textDocument/codeAction", params)
    show("codeAction", params, actions)
    params = {"textDocument": document, "position": cursor}
    show("hover", params, ask(3, "textDocument/hover", params))
    params = {"textDocument": document, "range": {
        "start": {"line": line, "character": 0}, "end": {"line": line, "character": 0}}}
    show("inlayHint", params, ask(4, "textDocument/inlayHint", params))
    server.kill()

    for action in actions:
        if action["title"].startswith("Annotate"):
            edit = action["edit"]["changes"][uri][0]
            lines = source.split("\n")
            lines.insert(edit["range"]["start"]["line"], edit["newText"].rstrip("\n"))
            os.makedirs("edited", exist_ok=True)
            open(os.path.join("edited", os.path.basename(path)), "w").write("\n".join(lines))
            print("wrote", os.path.join("edited", os.path.basename(path)))

Run it on the method `inc`, then on the top-level function `helper`:

    python3 ask.py roc Counter.roc 2 5
    python3 ask.py roc Counter.roc 5 1
    roc check --no-cache edited/Counter.roc

In an editor: open `Counter.roc`, put the cursor on `inc`, and ask for code actions. Then do the same on `helper`. (The editor steps were not tried in an editor. The script sends the same requests.)

**Expected**

- `inc` is offered "Annotate 'inc' with its inferred type", which inserts this above it:

      inc : { n: I64, .. } -> Counter

- Written in by hand, that line passes `roc check --no-cache`.

**Actual**

`inc` gets an empty list, and no hint for its own type. `helper` works.

Both compilers print this:

    $ roc check --no-cache Counter.roc
    No errors found for Counter.roc
    $ python3 ask.py roc Counter.roc 2 5
    codeAction {"range": {"start": {"line": 1, "character": 4}, "end": {"line": 1, "character": 4}}, "context": {"diagnostics": []}}
      -> []
    hover {"position": {"line": 1, "character": 4}}
      -> {"contents": {"kind": "markdown", "value": "```roc\n{ n: I64, .. } -> Counter\n```"}, "range": {"start": {"line": 1, "character": 4}, "end": {"line": 1, "character": 7}}}
    inlayHint {"range": {"start": {"line": 1, "character": 0}, "end": {"line": 1, "character": 0}}}
      -> [{"position": {"line": 1, "character": 12}, "label": ": { n: I64, .. }", "kind": 1, "paddingLeft": false, "paddingRight": false}]
    $ python3 ask.py roc Counter.roc 5 1
    codeAction {"range": {"start": {"line": 4, "character": 0}, "end": {"line": 4, "character": 0}}, "context": {"diagnostics": []}}
      -> [{"title": "Annotate 'helper' with its inferred type", "kind": "refactor.rewrite", "edit": {"changes": {"file:///Counter.roc": [{"range": {"start": {"line": 4, "character": 0}, "end": {"line": 4, "character": 0}}, "newText": "helper : Str -> Str\n"}]}}}, {"title": "Generate an expect test for 'helper'", "kind": "refactor.rewrite", "edit": {"changes": {"file:///Counter.roc": [{"range": {"start": {"line": 4, "character": 31}, "end": {"line": 4, "character": 31}}, "newText": "\n\n## TODO Replace these placeholder values with a case worth checking.\nexpect helper(\"\") == \"\""}]}}}]
    hover {"position": {"line": 4, "character": 0}}
      -> {"contents": {"kind": "markdown", "value": "```roc\nStr -> Str\n```"}, "range": {"start": {"line": 4, "character": 0}, "end": {"line": 4, "character": 6}}}
    inlayHint {"range": {"start": {"line": 4, "character": 0}, "end": {"line": 4, "character": 0}}}
      -> [{"position": {"line": 4, "character": 6}, "label": ": Str -> Str", "kind": 1, "paddingLeft": false, "paddingRight": false, "textEdits": [{"range": {"start": {"line": 4, "character": 0}, "end": {"line": 4, "character": 0}}, "newText": "helper : Str -> Str\n"}]}, {"position": {"line": 4, "character": 11}, "label": ": Str", "kind": 1, "paddingLeft": false, "paddingRight": false}]
    wrote edited/Counter.roc
    $ roc check --no-cache edited/Counter.roc
    No errors found for edited/Counter.roc

**Cause**

`src/lsp/cir_queries.zig:1071` and `:1085`, in `CollectBindingsContext.visitPatternPre`, on `main` `7b23e01d28`:

    const name = ctx.module_env.common.idents.getText(ident);
    ...
    if (!std.mem.eql(u8, source[region.start.offset..region.end.offset], name)) {
        return .continue_traversal;
    }

- This skips any binding whose source text isn't exactly its name.
- A method's name is stored with its type in front. `src/canonicalize/Can.zig:3847` creates it from `qualified_ident`.
- In a debugger, line 1085 compares the source text `inc` with the name `Counter.inc` for the file above. They never match, so the method is dropped.
- The code action and the inlay hints both use this list, so both lose it.

**Possible fix** (not tried)

- Compare with the method's written name. Rename had the same problem (issue 12832) and PR 13185 fixed it that way: `src/lsp/source_symbols.zig:91` looks the written name up in `env.method_defs`.
- A test could go in `src/lsp/test/handler_integration_tests.zig`, next to `codeActionsAnnotateNestedBinding` (line 6032), plus one for the hint. The tests there now have no method.

The action was added in PR 11069 and the hints in PR 10946.
