# CLAUDE.md

Hebrew texts from Sefaria as one Dart package, read offline. See
[README.md](README.md) for use, licenses and how to import.

- **Never declare assets in `pubspec.yaml`.** That would put every book in every
  app's build. Apps list the books they want; `tool/check_example_build.sh`
  guards it.
- **A book's folder stays flat.** Flutter doesn't descend into subfolders of a
  listed asset folder.
- **Line ids are permanent.** Timings made elsewhere point at them. Never edit
  or regenerate `lib/books/` by hand or from empty; import over what is there,
  so `tool/src/line_ids.dart` can carry the ids over. Part ids are file names
  and just as permanent.
- **Derech Chaim is not from Sefaria**: `tool/text/derech_chaim.txt` is its source.
  Correct that against the scan and import it; don't edit its JSON.
- **The package stays pure Dart**, with no dependency on Flutter or on any
  app's models. The lessons apps' reader model is a dev dependency, to test the
  README's recipe.
- **Every edition's license is pinned** in `tool/src/books.dart`. Don't loosen
  a pin to get an import through; the license changed, so ask.
- **`npm/` is built from `lib/books/`**, which stays the only copy of the text.
  Each book is a separate import and each part a dynamic one; an entry point
  that reaches every book would undo that. The two APIs match: change them
  together.
- Don't publish to pub.dev or npm without the owner's go-ahead. Versions there can't
  be taken back.
