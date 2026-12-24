/**
 * Turns `lib/books/`, the Dart package's data, into modules under `dist/`: one
 * per book (`seforim-offline/tanya`) and one per part, which the book imports
 * only when asked for its text.
 */
import { mkdirSync, readdirSync, readFileSync, rmSync, writeFileSync } from 'node:fs';

import type { IndexJson } from '../src/index.ts';

const books = new URL('../../lib/books/', import.meta.url);
const dist = new URL('../dist/', import.meta.url);

for (const folder of readdirSync(books)) {
  const read = (id: string): string =>
    readFileSync(new URL(`${folder}/${id}.json`, books), 'utf8').trim();
  const index = JSON.parse(read('index')) as IndexJson;
  const ids = index.parts.map((p) => p.id);
  // derech_mitzvosecha: the module is derech-mitzvosecha, its export
  // derechMitzvosecha.
  const module = folder.replaceAll('_', '-');
  const name = folder.replace(/_(.)/g, (_, c: string) => c.toUpperCase());

  const parts = new URL(`books/${module}/`, dist);
  rmSync(parts, { recursive: true, force: true });
  mkdirSync(parts, { recursive: true });
  for (const id of ids) {
    writeFileSync(new URL(`${id}.js`, parts), `export default ${read(id)};\n`);
  }

  const imports = ids.map((id) => `  '${id}': () => import('./books/${module}/${id}.js'),`);
  writeFileSync(
    new URL(`${module}.js`, dist),
    `import { defineBook } from './index.js';\n\n` +
      `export const ${name} = /* @__PURE__ */ defineBook(${JSON.stringify(index)}, {\n` +
      `${imports.join('\n')}\n});\n`,
  );
  writeFileSync(
    new URL(`${module}.d.ts`, dist),
    `import type { Book } from './index.js';\n\n` +
      `/** ${index.title.he} */\n` +
      `export declare const ${name}: Book<\n${ids.map((id) => `  | '${id}'`).join('\n')}\n>;\n`,
  );
}
