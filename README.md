# seforim_offline

Hebrew texts from [Sefaria](https://www.sefaria.org) as a Dart package. An app
reads them with no network, and ships only the books it uses. The same books are
an npm package, [`seforim-offline`](npm/README.md).

## Use

Add the package, then list the books you want in the app's `pubspec.yaml`:

```yaml
flutter:
  assets:
    - packages/seforim_offline/books/tanya/
    - packages/seforim_offline/books/rashi/
```

```dart
import 'package:flutter/services.dart' show rootBundle;
import 'package:seforim_offline/seforim_offline.dart';

final library = SeforimLibrary(rootBundle.loadString);

final tanya = await library.book(Sefer.tanya); // the contents only
final part = await library.part(tanya.part('part-i-likkutei-amarim'));
for (final line in part.section(1).lines) {
  print('${line.id} ${line.text}');
}
```

Asking for a book the app doesn't list throws `BookNotBundled`, whose message
is the line to add.

### Why the other books stay out

A Flutter package normally declares its assets in its own pubspec, and then
every app that depends on it gets them all. This package declares none. Its
books are under `lib/`, where Flutter lets the *app* list a dependency's files,
and the build copies what is listed. So the whole package is downloaded to the
developer's machine (about 13 MB), and the app gets its own books. CI builds
[`example/`](example), which lists two books, and fails if a third turns up.

## The books

| Folder | Sefer | Size | Compressed | Edition | License |
|---|---|---|---|---|---|
| `tanya` | Tanya, all five parts | 1.4 MB | 0.3 MB | Kehot | CC BY-NC |
| `derech_mitzvosecha` | Derech Mitzvosecha | 2.0 MB | 0.5 MB | Kehot | CC BY-NC |
| `likutei_torah` | Likutei Torah | 6.5 MB | 1.7 MB | Kehot | CC BY-NC |
| `torah_or` | Torah Or | 2.4 MB | 0.6 MB | Kehot | CC BY-NC |
| `derech_chaim` | Derech Chaim, by the Mitteler Rebbe: the Hakdamah and chapters 1–16 of Shaar HaTeshuvah | 0.2 MB | 0.1 MB | Kehot, 2012, from a scan | `unknown`; see below |
| `gate_of_unity` | The Gate of Unity (שער היחוד) | 0.5 MB | 0.1 MB | Neirot, 2023 | not stated; treat as CC BY-NC |
| `mishnah` | All 63 tractates, with vowels | 3.2 MB | 0.6 MB | Torat Emet | CC BY-NC |
| `rambam` | Mishneh Torah, all 14 books, with vowels, and the introduction | 12.9 MB | 2.5 MB | Torat Emet; the introduction Wikisource | CC BY-NC; the introduction CC BY-SA |
| `chumash` | Chumash, with vowels and trop | 1.6 MB | 0.4 MB | tanach.us | Public domain |
| `rashi` | Rashi on Chumash, with vowels | 2.8 MB | 0.8 MB | Rosenbaum and Silbermann | Public domain |
| `nach` | Nevi'im and Kesuvim, with vowels and trop | 4.8 MB | 1.3 MB | tanach.us | Public domain |
| `rashi_nach` | Rashi on Nach, with vowels | 6.6 MB | 1.7 MB | Sefaria; Metsudah on Yehoshua, Melachim and the five Megillos | CC0; Metsudah's CC BY |
| `metzudas_david` | Metzudas David, on all of Nach but Rus, Eichah and Esther | 5.8 MB | 1.6 MB | On Your Way | Public domain |
| `metzudas_tzion` | Metzudas Tzion, on the same | 2.3 MB | 0.6 MB | On Your Way | Public domain |

Chumash and Nach together are all of Tanach. An app that wants one sefer of it
lists that sefer's files and the contents instead of the folder:

```yaml
    - packages/seforim_offline/books/nach/index.json
    - packages/seforim_offline/books/nach/psalms.json
```

**CC BY-NC means the app can't be commercial, and has to credit the edition.**
[LICENSE](LICENSE) has the credits, and Flutter adds that file to an app's
licenses page by itself. `PartInfo.edition` has the same facts, to show beside
the text. The Rambam's introduction (the part before the first halachos, with the
lists of mitzvos) is CC BY-SA instead: credit Wikisource, and share any changed
version under the same license. Metsudah's Rashi is CC BY: credit it, also in
an app that is sold.

**Derech Chaim isn't from Sefaria.** It was read by OCR from a scan of Kehot's
2012 edition and proofread against it, so some misreadings may be left. The text
is from 1819, but the edition says "All rights reserved", so its license is given
as `unknown`. Its publisher's forewords aren't included.

## What's in a line

- `id` is permanent. Point at a line with it (timings, bookmarks); it stays
  when Sefaria edits or renumbers the text.
- `address` is the line's place in Sefaria today: `[chapter, paragraph]`, and
  for Rashi and the Metzudos `[chapter, verse, comment]`, which is how a comment
  is matched to its verse. In Derech Chaim it is `[chapter, sentence]`: a line
  there is a sentence, up to a printed full stop or colon.
- `text` is plain. What was bold or small in print, and the page and daily
  portion marks, are offsets into it.

### In the lessons apps

Their text reader takes `shaar_hayichud_data`'s `Chapter`, whose lines have the
same kind of id:

```dart
final Chapter chapter = [
  TextNode(children: [
    for (final l in section.lines) TextLine(id: l.id, text: l.text),
  ]),
];
```

## Updating and adding books

```sh
dart run tool/import.dart          # all books again
dart run tool/import.dart tanya    # one
```

Lines keep their ids, and the import stops if an edition's license changed. To
add a book, add it to `Sefer` and to `tool/src/books.dart`, import it, and add
its license to `LICENSE` and the table above.

Derech Chaim is imported from `tool/text/derech_chaim.txt`. To fix a misreading or
add the next chapters, change that file and run
`dart run tool/import.dart derech_chaim`; `tool/src/transcript.dart` describes the
format.

## Releasing

Raise `version` in `pubspec.yaml` and `npm/package.json` together (a test keeps
them equal), merge, then publish a GitHub release whose tag is that version, such as
`v0.4.0`. The tag starts two workflows, which publish to pub.dev and npm. The
first version of each is published by hand, by someone signed in:

```sh
dart pub publish                          # pub.dev
cd npm && npm ci && npm publish           # npm
```

After that, set this repository and `publish-npm.yml` as the package's
[trusted publisher](https://docs.npmjs.com/trusted-publishers/) on npmjs.com,
and on pub.dev's [Admin tab](https://pub.dev/packages/seforim_offline/admin)
enable publishing from GitHub Actions for `whyredevprojects/seforim_offline`
with the tag pattern `v{{version}}`.

Not made or endorsed by Sefaria.
