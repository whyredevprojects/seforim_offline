# seforim-offline

Hebrew texts from [Sefaria](https://www.sefaria.org) as an npm package, read
with no request to Sefaria. A bundle carries only the books it imports.

```sh
npm install seforim-offline
```

```ts
import { tanya } from 'seforim-offline/tanya';

const part = await tanya.part('part-i-likkutei-amarim').load();
for (const line of part.sections[0]!.lines) {
  console.log(line.id, line.text);
}
```

ES modules only, with TypeScript types.

| Import | Export | Sefer | License |
|---|---|---|---|
| `seforim-offline/tanya` | `tanya` | Tanya, all five parts | CC BY-NC |
| `seforim-offline/derech-mitzvosecha` | `derechMitzvosecha` | Derech Mitzvosecha | CC BY-NC |
| `seforim-offline/likutei-torah` | `likuteiTorah` | Likutei Torah | CC BY-NC |
| `seforim-offline/torah-or` | `torahOr` | Torah Or | CC BY-NC |
| `seforim-offline/derech-chaim` | `derechChaim` | Derech Chaim: the Hakdamah and chapters 1–16 | `unknown`: the edition says "All rights reserved" |
| `seforim-offline/gate-of-unity` | `gateOfUnity` | The Gate of Unity | not stated; treat as CC BY-NC |
| `seforim-offline/mishnah` | `mishnah` | Mishnah, with vowels | CC BY-NC |
| `seforim-offline/rambam` | `rambam` | Mishneh Torah, with vowels | CC BY-NC; the introduction CC BY-SA |
| `seforim-offline/chumash` | `chumash` | Chumash, with vowels and trop | Public domain |
| `seforim-offline/rashi` | `rashi` | Rashi on Chumash, with vowels | Public domain |
| `seforim-offline/nach` | `nach` | Nevi'im and Kesuvim, with vowels and trop | Public domain |
| `seforim-offline/rashi-nach` | `rashiNach` | Rashi on Nach, with vowels | CC0; Yehoshua, Melachim and the Megillos CC BY |
| `seforim-offline/metzudas-david` | `metzudasDavid` | Metzudas David on Nach | Public domain |
| `seforim-offline/metzudas-tzion` | `metzudasTzion` | Metzudas Tzion on Nach | Public domain |

**CC BY-NC means the project can't be commercial, and has to credit the
edition.** The credits are in `LICENSE`, and each part has its `edition`.

## How it stays small

Each book is a module of its own that holds only the contents: names, chapters
and editions. It loads the text of a part (a parsha, a tractate) with a dynamic
`import()`, which bundlers such as Vite, webpack and esbuild turn into a
separate file. So a page downloads a part when it asks for it, and a book you
never import isn't in the build at all.

## Lines

`id` is permanent, and the same in the
[Dart package](https://github.com/whyredevprojects/seforim_offline), so timings
or bookmarks made in one work in the other. `address` is the line's place in
Sefaria (`[chapter, paragraph]`; for Rashi and the
Metzudos, `[chapter, verse, comment]`) and
can change with an update. Derech Chaim isn't from Sefaria: it was read by OCR
from a scan and proofread, and its addresses are `[chapter, sentence]`.

Not made or endorsed by Sefaria.
