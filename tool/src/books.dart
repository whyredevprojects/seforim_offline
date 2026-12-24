import 'package:seforim_offline/seforim_offline.dart';

/// Which of Sefaria's texts make up a book, and which edition to take.
final class BookSource {
  const BookSource(
    this.sefer, {
    required this.he,
    required this.en,
    this.titles = const [],
    this.category,
    required this.editions,
    required this.license,
  });

  final Sefer sefer;
  final String he;
  final String en;

  /// Sefaria's index titles.
  final List<String> titles;

  /// Instead of [titles]: a category of Sefaria's whose subcategories starting
  /// with `Seder` hold the titles, and name the groups.
  final String? category;

  /// Sefaria's version titles. The first one a text has is used.
  final List<String> editions;

  /// What Sefaria must say the license is. The import stops if it says
  /// anything else, so a change of license is never picked up unnoticed.
  final String license;
}

const _kehot = ['Kehot Publication Society'];
const _torah = ['Genesis', 'Exodus', 'Leviticus', 'Numbers', 'Deuteronomy'];

const books = [
  BookSource(
    Sefer.tanya,
    he: 'תניא',
    en: 'Tanya',
    titles: ['Tanya'],
    editions: _kehot,
    license: 'CC-BY-NC',
  ),
  BookSource(
    Sefer.derechMitzvosecha,
    he: 'דרך מצותיך',
    en: 'Derech Mitzvosecha',
    titles: ['Derekh Mitzvotekha'],
    editions: _kehot,
    license: 'CC-BY-NC',
  ),
  BookSource(
    Sefer.likuteiTorah,
    he: 'לקוטי תורה',
    en: 'Likutei Torah',
    titles: ['Likkutei Torah'],
    editions: _kehot,
    license: 'CC-BY-NC',
  ),
  BookSource(
    Sefer.torahOr,
    he: 'תורה אור',
    en: 'Torah Or',
    titles: ['Torah Ohr'],
    editions: _kehot,
    license: 'CC-BY-NC',
  ),
  BookSource(
    Sefer.gateOfUnity,
    he: 'שער היחוד',
    en: 'The Gate of Unity',
    titles: ['The Gate of Unity'],
    editions: ['Neirot, 2023'],
    license: 'unknown',
  ),
  BookSource(
    Sefer.mishnah,
    he: 'משנה',
    en: 'Mishnah',
    category: 'Mishnah',
    // The one vowelized edition that isn't under full copyright. The public
    // domain one ("Mishnah, ed. Romm, Vilna 1913") has no vowels.
    editions: ['Torat Emet 357'],
    license: 'CC-BY-NC',
  ),
  BookSource(
    Sefer.chumash,
    he: 'חומש',
    en: 'Chumash',
    titles: _torah,
    editions: ["Tanach with Ta'amei Hamikra"],
    license: 'Public Domain',
  ),
  BookSource(
    Sefer.rashi,
    he: 'רש"י על התורה',
    en: 'Rashi on Chumash',
    titles: [
      'Rashi on Genesis',
      'Rashi on Exodus',
      'Rashi on Leviticus',
      'Rashi on Numbers',
      'Rashi on Deuteronomy',
    ],
    editions: [
      "Pentateuch with Rashi's commentary by M. Rosenbaum and A.M. "
          'Silbermann, 1929-1934',
      // Sefaria has Numbers only in this revision of the same edition.
      "Pentateuch with Rashi's commentary by M. Rosenbaum and A.M. "
          'Silbermann -- corrected vocalization',
    ],
    license: 'Public Domain',
  ),
];
