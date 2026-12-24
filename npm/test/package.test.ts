import assert from 'node:assert/strict';
import { readdirSync, readFileSync } from 'node:fs';
import { test } from 'node:test';
import { fileURLToPath } from 'node:url';

import { build } from 'esbuild';
import type { Book } from 'seforim-offline';
import { rashi } from 'seforim-offline/rashi';
import { tanya } from 'seforim-offline/tanya';

const books = new URL('../../lib/books/', import.meta.url);

test('every book has every line the Dart package has', async () => {
  for (const folder of readdirSync(books)) {
    const module = folder.replaceAll('_', '-');
    const exports = (await import(`seforim-offline/${module}`)) as Record<string, Book>;
    const [book] = Object.values(exports);
    assert.ok(book);
    const files = readdirSync(new URL(`${folder}/`, books)).filter((f) => f !== 'index.json');
    assert.deepEqual(book.parts.map((p) => `${p.id}.json`).sort(), files.sort());
    for (const info of book.parts) {
      const json = readFileSync(new URL(`${folder}/${info.id}.json`, books), 'utf8');
      const inDart = [...json.matchAll(/^\{"id":"([a-z2-7]{8})"/gm)].map((m) => m[1]);
      const { sections } = await info.load();
      assert.deepEqual(sections.flatMap((s) => s.lines.map((l) => l.id)), inDart);
      assert.deepEqual(
        sections.map(({ number, title }) => ({ number, title })),
        info.sections,
      );
    }
  }
});

test('reads a line in full', async () => {
  const { sections } = await tanya.part('part-i-likkutei-amarim').load();
  const line = sections[0]?.lines[0];
  assert.ok(line);
  assert.deepEqual(line.address, [1, 1]);
  // Compared by letters: vowels on one letter can be stored in either order.
  const bold = line.text.slice(...(line.bold[0] ?? [0, 0]));
  assert.equal(bold.replace(/[^א-ת]/g, ''), 'תניא');
  assert.deepEqual(line.marks[0], { offset: 0, label: '[מ: כד כסלו]' });
});

test('an unknown part throws', () => {
  const anyId: Book = rashi;
  assert.throws(() => anyId.part('nope'), RangeError);
});

test('a bundle holds only the book it imports, with each part loaded on demand', async () => {
  const { metafile } = await build({
    stdin: {
      contents: `import { tanya } from 'seforim-offline/tanya';
        const part = await tanya.part('part-i-likkutei-amarim').load();
        console.log(part.sections.length);`,
      resolveDir: fileURLToPath(new URL('.', import.meta.url)),
    },
    bundle: true,
    splitting: true,
    format: 'esm',
    outdir: 'out',
    write: false,
    metafile: true,
  });
  const inputs = Object.keys(metafile.inputs).filter((i) => i.includes('dist/'));
  const other = inputs.filter((i) => !/dist\/(index\.js|tanya\.js|books\/tanya\/)/.test(i));
  assert.deepEqual(other, []);
  // The entry has the contents; the text is in files of its own.
  const entry = Object.values(metafile.outputs).find((o) => o.entryPoint === '<stdin>');
  assert.ok(entry && entry.bytes < 50_000, `the entry is ${entry?.bytes} bytes`);
});

test("its version is the Dart package's", () => {
  const pubspec = readFileSync(new URL('../../pubspec.yaml', import.meta.url), 'utf8');
  const manifest = readFileSync(new URL('../package.json', import.meta.url), 'utf8');
  const { version } = JSON.parse(manifest) as { version: string };
  assert.equal(/^version: (.+)$/m.exec(pubspec)?.[1], version);
});
