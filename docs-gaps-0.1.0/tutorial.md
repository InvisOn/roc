# Tutorial code blocks: run on 0.1.0

All 114 code blocks of the live tutorial were tested on 2026-12-22: 107 Roc blocks, 4 shell commands and 3 sample outputs.

**Result:** 105 of the 107 Roc blocks behave as the tutorial says, given the context it assumes. The other 2 don't compile as printed, because of a placeholder. All shell commands and sample outputs are right.

## How it was checked

- Compiler: the official 0.1.0 release binary for Linux x86-64 (`roc version` prints `0.1.0`).
- Source: `website/content/tutorial/index.md` in `roc-lang/www.roc-lang.org`, last changed in commit a6da7e869a (2026-12-13). Line numbers below are for that file.
- 84 fragments: each was put in a file with the context it needs, such as definitions from an earlier block. Every result promised in a comment or in the text became an `expect`. All passed.
- To be sure those tests can fail, one `expect` in each of the 84 files was negated. All 84 then failed.
- 9 REPL blocks: piped into `roc repl`. All gave the output recorded in the tutorial source.
- 3 complete programs: run with `roc main.roc`. All printed the expected output.
- 2 blocks meant to be errors: both gave the type mismatch they should.
- The other 9 blocks: checked one by one, below.

## Blocks checked one by one

- Shadowing (line 312): gives the `duplicate definition` warning the text describes.
- Opaque `Rational` (1522) and the typical type module (1590): rejected as printed. With the placeholder filled in from the earlier block, both work.
- Package header (1618): `roc check` and `roc bundle main.roc` both succeed.
- App with a package (1640) and with two packages (1657): the package URL is a placeholder, so a local package was used instead. Both check, with a warning. They run once `...` is replaced by a body.
- `main!` annotation (1710): works. Arguments arrive as `["hello", "world"]`, and `Err(Exit(3))` exits with 3.
- basic-cli header (1736) and file-reading program (1749): both work, and the program prints the file's first line.

## Problems found

1. **Code in doc comments (line 100).** The tutorial says to add five spaces after `##`. `roc docs` renders that as an ordinary paragraph, not a code block.
2. **`...` inside a type's `.{ }` block (1522 and 1590).** 0.1.0 reports "unexpected associated expression". `...` is valid as an expression, for example in a function body, so readers may copy this.
3. **Unused variables.** These examples give warnings, and warnings make `roc check` and `roc test` exit with 2, which the tutorial doesn't mention:
   - the list pattern example (991): `a` twice, `head` and `tail`
   - the two package apps (1640 and 1657): `args`

Many fragments can't be pasted into a file as they are, because they are bare expressions or use names from earlier blocks. That is normal for a tutorial and isn't counted as a problem.

## Claims in the text

These were tested too, and all are right:

- `roc` with no file runs `main.roc`.
- An `Err` other than `Exit` is printed, and the program exits with 1.
- `roc build main.roc`, then `./main`, works.
- `roc test` works on a file with no `main!`, and also runs the `expect`s in imported files.
- A failing inline `expect` doesn't stop the program, but makes it exit with an error code. It is left out by `roc build` and `--opt=speed`.
- An effectful function without `!` in its name gives a warning, and a function annotated as pure can't call an effectful one.
- Records with different fields can't be compared, and destructuring without `..` rejects extra fields.
- Opaque types: fields and `Username.(...)` can't be used outside the module, and neither can a module's private helper function.
- Type aliases can't be recursive.
- `roc fmt` formats every `.roc` file in a folder.

## Not checked

- macOS and Windows.
- Claims about performance, memory or crashes from running out of memory.
- Links, apart from the packages and platform that the examples download.
