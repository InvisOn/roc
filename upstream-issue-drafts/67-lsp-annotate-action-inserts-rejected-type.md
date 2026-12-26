# LSP: "Annotate with its inferred type" can insert an annotation that `roc check` rejects

> **Status 2026-12-26:** case 2 is reported by someone else as issue 14404 (2026-12-23), open. Case 1 isn't reported; issues 14407 and 14451, both open, are about other annotations for local values that don't compile. Both cases were seen on x86_64 Linux with release 0.1.0 and with a Debug compiler built from `main` `7b23e01d28` plus local changes. Those don't touch the language server's code, only one of its test files. The code that writes the annotation is unchanged on upstream `main` `8cff64c759`. Not filed. If filed, leave case 2 out.

> **Upstream or ours:** Upstream. It happens with the 0.1.0 release.

**What happens**

A file passes `roc check`. After accepting the code action, it doesn't. Two cases were found:

- **Case 1:** a local value whose type is still a type variable, in a method or in a top-level function.
- **Case 2:** `main!` in an app with no header.

`src/lsp/README.md` says about these actions: "handing the author source that does not compile is worse than offering nothing."

**Script**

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

In an editor: open the file, put the cursor on the name, ask for code actions and accept "Annotate ... with its inferred type". (The editor steps were not tried in an editor. The script sends the same requests.)

## Case 1: a local value with a type variable

`Wrap.roc`:

    Wrap := { n : I64 }.{
        get = |w| {
            value = w.n
            value
        }
    }

    wrap = |w| {
        value = w.n
        value
    }

Line 3 is in a method and line 9 is in a top-level function:

    roc check --no-cache Wrap.roc
    python3 ask.py roc Wrap.roc 3 9
    roc check --no-cache edited/Wrap.roc
    python3 ask.py roc Wrap.roc 9 5
    roc check --no-cache edited/Wrap.roc

**Expected:** an annotation that passes, or no action. `value : _` passes.

**Actual:** it inserts `value : _a`, which is rejected.

Both compilers print this:

    $ roc check --no-cache Wrap.roc
    No errors found for Wrap.roc
    $ python3 ask.py roc Wrap.roc 3 9
    codeAction {"range": {"start": {"line": 2, "character": 8}, "end": {"line": 2, "character": 8}}, "context": {"diagnostics": []}}
      -> [{"title": "Annotate 'value' with its inferred type", "kind": "refactor.rewrite", "edit": {"changes": {"file:///Wrap.roc": [{"range": {"start": {"line": 2, "character": 0}, "end": {"line": 2, "character": 0}}, "newText": "        value : _a\n"}]}}}]
    hover {"position": {"line": 2, "character": 8}}
      -> {"contents": {"kind": "markdown", "value": "```roc\n_a\n```"}, "range": {"start": {"line": 2, "character": 8}, "end": {"line": 2, "character": 13}}}
    inlayHint {"range": {"start": {"line": 2, "character": 0}, "end": {"line": 2, "character": 0}}}
      -> [{"position": {"line": 2, "character": 13}, "label": ": _a", "kind": 1, "paddingLeft": false, "paddingRight": false, "textEdits": [{"range": {"start": {"line": 2, "character": 0}, "end": {"line": 2, "character": 0}}, "newText": "        value : _a\n"}]}]
    wrote edited/Wrap.roc
    $ roc check --no-cache edited/Wrap.roc
    ── ✗ value is not polymorphic ────────────────────────────── edited/Wrap.roc:3:9

    The type annotation on value says it can be used at many types, but value isn't
    defined as a function (like |x| ...), so it can only have one type.

    value : _a
    ^^^^^^^^^^

    If you want me to infer its type, write _ in place of each type variable, or
    write a concrete type.

    If you want to use it at many types, make it a function that takes {}:
        value : {} -> _a
        value = |{}| w.n
    Then call it as value({}) wherever you use it.

    ── 1 error and 0 warnings ────────────────────────────────────── edited/Wrap.roc
    $ python3 ask.py roc Wrap.roc 9 5
    codeAction {"range": {"start": {"line": 8, "character": 4}, "end": {"line": 8, "character": 4}}, "context": {"diagnostics": []}}
      -> [{"title": "Annotate 'value' with its inferred type", "kind": "refactor.rewrite", "edit": {"changes": {"file:///Wrap.roc": [{"range": {"start": {"line": 8, "character": 0}, "end": {"line": 8, "character": 0}}, "newText": "    value : _a\n"}]}}}]
    hover {"position": {"line": 8, "character": 4}}
      -> {"contents": {"kind": "markdown", "value": "```roc\n_a\n```"}, "range": {"start": {"line": 8, "character": 4}, "end": {"line": 8, "character": 9}}}
    inlayHint {"range": {"start": {"line": 8, "character": 0}, "end": {"line": 8, "character": 0}}}
      -> [{"position": {"line": 8, "character": 9}, "label": ": _a", "kind": 1, "paddingLeft": false, "paddingRight": false, "textEdits": [{"range": {"start": {"line": 8, "character": 0}, "end": {"line": 8, "character": 0}}, "newText": "    value : _a\n"}]}]
    wrote edited/Wrap.roc
    $ roc check --no-cache edited/Wrap.roc
    ── ✗ value is not polymorphic ────────────────────────────── edited/Wrap.roc:9:5

    The type annotation on value says it can be used at many types, but value isn't
    defined as a function (like |x| ...), so it can only have one type.

    value : _a
    ^^^^^^^^^^

    If you want me to infer its type, write _ in place of each type variable, or
    write a concrete type.

    If you want to use it at many types, make it a function that takes {}:
        value : {} -> _a
        value = |{}| w.n
    Then call it as value({}) wherever you use it.

    ── 1 error and 0 warnings ────────────────────────────────────── edited/Wrap.roc

The same happens with `items = [w.n, w.n]`, which gets `items : List(_a)`, and with `doubled = x + x`, which gets `doubled : a where [a.plus : a, a -> a]`.

**Cause**

- `src/lsp/syntax.zig:2768` (`main` `7b23e01d28`) writes the type as the checker prints it, and nothing checks whether it is allowed as an annotation there.
- `value` has one type, decided by the function around it. An annotation with a type variable says it works for every type.

## Case 2: `main!` in an app with no header

`main.roc`:

    main! = |_args| {
        echo!("hi")
        Ok({})
    }

Check it, apply the action, and check again:

    roc check --no-cache main.roc
    python3 ask.py roc main.roc 1 1
    roc check --no-cache edited/main.roc

**Expected:** an annotation that passes, or no action. `main! : _ => Try({}, _)` passes.

**Actual:** it inserts `main! : _arg => [Ok({})]`, which is rejected.

0.1.0:

    $ roc check --no-cache main.roc
    No errors found for main.roc
    $ python3 ask.py roc main.roc 1 1
    codeAction {"range": {"start": {"line": 0, "character": 0}, "end": {"line": 0, "character": 0}}, "context": {"diagnostics": []}}
      -> [{"title": "Annotate 'main!' with its inferred type", "kind": "refactor.rewrite", "edit": {"changes": {"file:///main.roc": [{"range": {"start": {"line": 0, "character": 0}, "end": {"line": 0, "character": 0}}, "newText": "main! : _arg => [Ok({})]\n"}]}}}]
    hover {"position": {"line": 0, "character": 0}}
      -> {"contents": {"kind": "markdown", "value": "```roc\nStr => {}\n```"}, "range": {"start": {"line": 0, "character": 0}, "end": {"line": 0, "character": 0}}}
    inlayHint {"range": {"start": {"line": 0, "character": 0}, "end": {"line": 0, "character": 0}}}
      -> [{"position": {"line": 0, "character": 5}, "label": ": _arg => [Ok({})]", "kind": 1, "paddingLeft": false, "paddingRight": false, "textEdits": [{"range": {"start": {"line": 0, "character": 0}, "end": {"line": 0, "character": 0}}, "newText": "main! : _arg => [Ok({})]\n"}]}]
    wrote edited/main.roc
    $ roc check --no-cache edited/main.roc
    ── ✗ type mismatch ───────────────────────────────────────── edited/main.roc:2:9

    The platform requires  main!  to have a specific type.

    main! = |_args| {
            ^^^^^^^

    Here it has the type:

        _arg => [Ok({})]

    But the platform requires:

        List(Str) => Try(_a, [Exit(I8)])
    The requirement is declared here:

    requires {} { main! : List(Str) => Try(_, [Exit(I8), ..]) }
                  ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^

    ── 1 error and 0 warnings ────────────────────────────────────── edited/main.roc

`main`:

    $ roc check --no-cache main.roc
    No errors found for main.roc
    $ python3 ask.py roc main.roc 1 1
    codeAction {"range": {"start": {"line": 0, "character": 0}, "end": {"line": 0, "character": 0}}, "context": {"diagnostics": []}}
      -> [{"title": "Annotate 'main!' with its inferred type", "kind": "refactor.rewrite", "edit": {"changes": {"file:///main.roc": [{"range": {"start": {"line": 0, "character": 0}, "end": {"line": 0, "character": 0}}, "newText": "main! : _arg => [Ok({})]\n"}]}}}]
    hover {"position": {"line": 0, "character": 0}}
      -> {"contents": {"kind": "markdown", "value": "```roc\nStr => {}\n```"}, "range": {"start": {"line": 0, "character": 0}, "end": {"line": 0, "character": 0}}}
    inlayHint {"range": {"start": {"line": 0, "character": 0}, "end": {"line": 0, "character": 0}}}
      -> [{"position": {"line": 0, "character": 5}, "label": ": _arg => [Ok({})]", "kind": 1, "paddingLeft": false, "paddingRight": false, "textEdits": [{"range": {"start": {"line": 0, "character": 0}, "end": {"line": 0, "character": 0}}, "newText": "main! : _arg => [Ok({})]\n"}]}]
    wrote edited/main.roc
    $ roc check --no-cache edited/main.roc
    ── ✗ type mismatch ───────────────────────────────────────── edited/main.roc:2:9

    The platform requires  main!  to have a specific type.

    main! = |_args| {
            ^^^^^^^

    Here it has the type:

        List(Str) => [Ok({})]

    But the platform requires:

        List(Str) => Try(_a, [Exit(I8)])
    The requirement is declared here:

    requires {} { main! : List(Str) => Try(_, [Exit(I8), ..]) }
                  ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^

    A plain tag union is never the same as a nominal type like Try, even when it
    has exactly its tags.

    Hint: To use Try here, write Try instead of the tag union type in the type
    annotation that says it's a plain tag union.

    ── 1 error and 0 warnings ────────────────────────────────────── edited/main.roc

**Cause:** the printed type is a plain tag union, and the default platform requires a `Try`. Why the server has that type and not the platform's has not been traced. Hover on `main!` shows `Str => {}`, which looks wrong too and has not been traced either.

**Possible fix** (not tried): for case 1, write `_` where the type variable belongs to the function around the value, or don't offer the action. The compiler's own error message suggests `_`. Tests could go next to `codeActionsAnnotateNestedBinding` in `src/lsp/test/handler_integration_tests.zig:6032`.

The action was added in PR 11069.
