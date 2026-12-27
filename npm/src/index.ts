/** A name in Hebrew and, as Sefaria spells it, in English. */
export interface Title {
  readonly he: string;
  readonly en: string;
}

/** The printed or digital edition a text was taken from, and its license. */
export interface Edition {
  readonly title: string;
  /**
   * Where Sefaria, or for Derech Chaim this package, took the text from, as a
   * URL.
   */
  readonly source: string;
  /**
   * As Sefaria states it: `Public Domain`, `CC0`, `CC-BY`, `CC-BY-NC`,
   * `CC-BY-SA`, or `unknown`, which Sefaria asks developers to treat as
   * CC-BY-NC.
   */
  readonly license: string;
}

/** A book's contents. The text itself is in its parts, loaded one at a time. */
export interface Book<PartId extends string = string> {
  readonly title: Title;
  /** In the book's order. */
  readonly parts: readonly PartInfo<PartId>[];
  part(id: PartId): PartInfo<PartId>;
}

/** One file of a book: a parsha, a mitzvah, a tractate, a book of Chumash. */
export interface PartInfo<Id extends string = string> {
  /** Permanent, and unique in the book. */
  readonly id: Id;
  /**
   * Sefaria's name for this part, such as `Torah Ohr, Bereshit`. Sefaria
   * doesn't have Derech Chaim; its book of that name is the Maharal's.
   */
  readonly ref: string;
  readonly title: Title;
  /** What the book files this part under, such as a seder of Mishnah. */
  readonly group: Title | null;
  readonly edition: Edition;
  /** The chapters, without their text. */
  readonly sections: readonly SectionInfo[];
  /** Loads the text. */
  load(): Promise<Part>;
}

export interface SectionInfo {
  /** Counts from 1. */
  readonly number: number;
  /** In Hebrew, such as `פרק א`. Null in a part that has no chapters. */
  readonly title: string | null;
}

/** The text of a part. */
export interface Part {
  readonly sections: readonly Section[];
}

export interface Section extends SectionInfo {
  readonly lines: readonly Line[];
}

/** A paragraph, a verse, a mishnah, or one comment of Rashi. */
export interface Line {
  /**
   * Permanent and unique across every book. It stays with the line when
   * Sefaria edits the text or renumbers it.
   */
  readonly id: string;
  /**
   * Where Sefaria has the line within its part, counting from 1: chapter and
   * paragraph, or for a commentary chapter, verse and comment. It can change with an
   * update. In Derech Chaim, which Sefaria doesn't have, it is the chapter and
   * the sentence.
   */
  readonly address: readonly number[];
  /** Plain text on one line, never empty. */
  readonly text: string;
  /** Ranges of `text` printed bold, such as the words Rashi explains. */
  readonly bold: readonly Range[];
  /** Ranges of `text` printed small, such as the notes (הגהה) in Tanya. */
  readonly small: readonly Range[];
  /** Page and daily-portion marks that fall in this line. */
  readonly marks: readonly Mark[];
}

/** Offsets into a line's text, for `text.slice(start, end)`. */
export type Range = readonly [start: number, end: number];

export interface Mark {
  /** Where in the line's text the mark falls. */
  readonly offset: number;
  /**
   * As Sefaria has it: a page (`א,א`), or in Tanya the day's portion in a
   * regular (`[פ: …]`) or a leap (`[מ: …]`) year.
   */
  readonly label: string;
}

/** `index.json` in a book's folder. @internal */
export interface IndexJson {
  readonly title: Title;
  readonly editions: readonly Edition[];
  readonly parts: readonly {
    readonly id: string;
    readonly ref: string;
    readonly title: Title;
    readonly group?: Title;
    readonly edition: number;
    readonly sections: readonly SectionJson[];
  }[];
}

interface SectionJson {
  readonly number: number;
  readonly title?: string;
}

/** Any other file in a book's folder. @internal */
export interface PartJson {
  readonly sections: readonly (SectionJson & {
    readonly lines: readonly {
      readonly id: string;
      readonly at: string;
      readonly text: string;
      readonly bold?: readonly Range[];
      readonly small?: readonly Range[];
      readonly marks?: readonly (readonly [offset: number, label: string])[];
    }[];
  })[];
}

/** Used by the generated book modules. @internal */
export function defineBook(
  index: IndexJson,
  load: Readonly<Record<string, () => Promise<{ readonly default: PartJson }>>>,
): Book {
  const parts = index.parts.map((p): PartInfo => {
    const edition = index.editions[p.edition];
    const loadPart = load[p.id];
    if (!edition || !loadPart) throw new Error(`${p.id} is incomplete`);
    return {
      id: p.id,
      ref: p.ref,
      title: p.title,
      group: p.group ?? null,
      edition,
      sections: p.sections.map(sectionInfo),
      load: async () => readPart((await loadPart()).default),
    };
  });
  return {
    title: index.title,
    parts,
    part(id) {
      const found = parts.find((p) => p.id === id);
      if (!found) throw new RangeError(`No part "${id}"`);
      return found;
    },
  };
}

function sectionInfo(s: SectionJson): SectionInfo {
  return { number: s.number, title: s.title ?? null };
}

function readPart(json: PartJson): Part {
  return {
    sections: json.sections.map((s) => ({
      ...sectionInfo(s),
      lines: s.lines.map((l) => ({
        id: l.id,
        address: l.at.split(':').map(Number),
        text: l.text,
        bold: l.bold ?? [],
        small: l.small ?? [],
        marks: (l.marks ?? []).map(([offset, label]) => ({ offset, label })),
      })),
    })),
  };
}
