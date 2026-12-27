/// The books this package holds. An app ships one only if its pubspec lists
/// the book's [assetFolder].
enum Sefer {
  tanya('tanya'),
  derechMitzvosecha('derech_mitzvosecha'),
  likuteiTorah('likutei_torah'),
  torahOr('torah_or'),
  derechChaim('derech_chaim'),
  gateOfUnity('gate_of_unity'),
  mishnah('mishnah'),
  rambam('rambam'),
  chumash('chumash'),
  rashi('rashi'),

  /// Nevi'im and Kesuvim. With [chumash], all of Tanach.
  nach('nach'),
  rashiNach('rashi_nach'),
  metzudasDavid('metzudas_david'),
  metzudasTzion('metzudas_tzion');

  const Sefer(this.id);

  final String id;

  /// The line an app adds under `flutter: assets:` to ship this book.
  String get assetFolder => 'packages/seforim_offline/books/$id/';
}

/// A name in Hebrew and, as Sefaria spells it, in English.
final class Title {
  const Title({required this.he, required this.en});

  Title.fromJson(Map<String, Object?> json)
    : he = json['he']! as String,
      en = json['en']! as String;

  final String he;
  final String en;

  @override
  String toString() => en;
}

/// The printed or digital edition a text was taken from, and its license.
final class Edition {
  Edition.fromJson(Map<String, Object?> json)
    : title = json['title']! as String,
      source = json['source']! as String,
      license = json['license']! as String;

  final String title;

  /// Where Sefaria, or for Derech Chaim this package, took the text from, as a
  /// URL.
  final String source;

  /// As Sefaria states it: `Public Domain`, `CC0`, `CC-BY`, `CC-BY-NC`,
  /// `CC-BY-SA`, or `unknown`, which Sefaria asks developers to treat as CC-BY-NC.
  final String license;

  bool get isPublicDomain => license == 'Public Domain';
}

/// A book's contents. The text itself is in its [parts], loaded one at a time.
final class Book {
  Book.fromJson(this.sefer, Map<String, Object?> json)
    : title = Title.fromJson(json['title']! as Map<String, Object?>),
      parts = _parts(sefer, json);

  final Sefer sefer;
  final Title title;

  /// In the book's order.
  final List<PartInfo> parts;

  /// The part whose id is [id]. Throws [ArgumentError] if there is none.
  PartInfo part(String id) => parts.firstWhere(
    (p) => p.id == id,
    orElse: () => throw ArgumentError.value(id, 'id', 'no such part'),
  );

  static List<PartInfo> _parts(Sefer sefer, Map<String, Object?> json) {
    final editions = [
      for (final e in json['editions']! as List<Object?>)
        Edition.fromJson(e! as Map<String, Object?>),
    ];
    return List.unmodifiable([
      for (final p in json['parts']! as List<Object?>)
        PartInfo._(sefer, editions, p! as Map<String, Object?>),
    ]);
  }
}

/// One file of a book: a parsha, a mitzvah, a tractate, a book of Chumash.
final class PartInfo {
  PartInfo._(this.sefer, List<Edition> editions, Map<String, Object?> json)
    : id = json['id']! as String,
      ref = json['ref']! as String,
      title = Title.fromJson(json['title']! as Map<String, Object?>),
      group = switch (json['group']) {
        final Map<String, Object?> g => Title.fromJson(g),
        _ => null,
      },
      edition = editions[json['edition']! as int],
      sections = _sections(json['sections']! as List<Object?>);

  final Sefer sefer;

  /// Permanent, and unique in the book.
  final String id;

  /// Sefaria's name for this part, such as `Torah Ohr, Bereshit`. Sefaria
  /// doesn't have Derech Chaim; its book of that name is the Maharal's.
  final String ref;

  final Title title;

  /// What the book files this part under (a seder of Mishnah, a part of
  /// Tanya), or null.
  final Title? group;

  final Edition edition;

  /// The chapters, without their text. A part with no chapters has one
  /// section whose title is null.
  final List<SectionInfo> sections;

  static List<SectionInfo> _sections(List<Object?> json) => List.unmodifiable([
    for (final s in json) SectionInfo._(s! as Map<String, Object?>),
  ]);
}

final class SectionInfo {
  SectionInfo._(Map<String, Object?> json)
    : number = json['number']! as int,
      title = json['title'] as String?;

  /// Counts from 1.
  final int number;

  /// In Hebrew, such as `פרק א`.
  final String? title;
}

/// The text of a [PartInfo].
final class Part {
  Part.fromJson(this.info, Map<String, Object?> json)
    : sections = List.unmodifiable([
        for (final s in json['sections']! as List<Object?>)
          Section._(s! as Map<String, Object?>),
      ]);

  final PartInfo info;
  final List<Section> sections;

  /// The section numbered [number]. Throws [ArgumentError] if there is none.
  Section section(int number) => sections.firstWhere(
    (s) => s.number == number,
    orElse: () =>
        throw ArgumentError.value(number, 'number', 'no such section'),
  );
}

final class Section extends SectionInfo {
  Section._(super.json)
    : lines = List.unmodifiable([
        for (final l in json['lines']! as List<Object?>)
          Line._(l! as Map<String, Object?>),
      ]),
      super._();

  final List<Line> lines;
}

/// A paragraph, a verse, a mishnah, or one comment of Rashi.
final class Line {
  Line._(Map<String, Object?> json)
    : id = json['id']! as String,
      address = List.unmodifiable(
        (json['at']! as String).split(':').map(int.parse),
      ),
      text = json['text']! as String,
      bold = _spans(json['bold']),
      small = _spans(json['small']),
      marks = List.unmodifiable([
        for (final m in json['marks'] as List<Object?>? ?? const <Object?>[])
          Mark._(m! as List<Object?>),
      ]);

  /// Permanent and unique across every book: eight base32 characters. It
  /// stays with the line when Sefaria edits the text or renumbers it.
  final String id;

  /// Where Sefaria has the line within its part, counting from 1: chapter and
  /// paragraph, or for a commentary chapter, verse and comment. Unlike [id] it can
  /// change with an update. `'${info.ref} ${address.join(':')}'` is a
  /// reference Sefaria understands, except in Derech Chaim, where the address
  /// is the chapter and the sentence.
  final List<int> address;

  /// Plain text on one line, never empty.
  final String text;

  /// Ranges of [text] printed bold, such as the words Rashi explains.
  final List<TextSpanRange> bold;

  /// Ranges of [text] printed small, such as the notes (הגהה) in Tanya.
  final List<TextSpanRange> small;

  /// Page and daily-portion marks that fall in this line.
  final List<Mark> marks;

  static List<TextSpanRange> _spans(Object? json) => List.unmodifiable([
    for (final s in json as List<Object?>? ?? const <Object?>[])
      if (s case [final int start, final int end]) (start: start, end: end),
  ]);
}

/// Offsets into a line's text, [end] exclusive.
typedef TextSpanRange = ({int start, int end});

/// A mark in the margin of the printed book.
final class Mark {
  Mark._(List<Object?> json)
    : offset = json[0]! as int,
      label = json[1]! as String;

  /// Where in the line's text the mark falls.
  final int offset;

  /// As Sefaria has it: a page (`א,א`), or in Tanya the day's portion in a
  /// regular (`[פ: …]`) or a leap (`[מ: …]`) year.
  final String label;
}
