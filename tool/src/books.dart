import 'package:seforim_offline/seforim_offline.dart';

/// Which of Sefaria's texts make up a book, and which edition to take.
final class BookSource {
  const BookSource(
    this.sefer, {
    required this.he,
    required this.en,
    this.titles = const [],
    this.category = const [],
    this.groups = const [],
    required this.editions,
  });

  final Sefer sefer;
  final String he;
  final String en;

  /// Sefaria's index titles.
  final List<String> titles;

  /// Instead of [titles]: the way through Sefaria's categories to one whose
  /// subcategories hold the titles, and name the groups.
  final List<String> category;

  /// How the names of the subcategories to take from [category] begin.
  final List<String> groups;

  /// Sefaria's version titles, each with what Sefaria must say its license is.
  /// The first one a text has is used. The import stops if the license is
  /// anything else, so a change of license is never picked up unnoticed.
  final Map<String, String> editions;
}

const _kehot = {'Kehot Publication Society': 'CC-BY-NC'};
const _torah = ['Genesis', 'Exodus', 'Leviticus', 'Numbers', 'Deuteronomy'];

const books = [
  BookSource(
    Sefer.tanya,
    he: 'תניא',
    en: 'Tanya',
    titles: ['Tanya'],
    editions: _kehot,
  ),
  BookSource(
    Sefer.derechMitzvosecha,
    he: 'דרך מצותיך',
    en: 'Derech Mitzvosecha',
    titles: ['Derekh Mitzvotekha'],
    editions: _kehot,
  ),
  BookSource(
    Sefer.likuteiTorah,
    he: 'לקוטי תורה',
    en: 'Likutei Torah',
    titles: ['Likkutei Torah'],
    editions: _kehot,
  ),
  BookSource(
    Sefer.torahOr,
    he: 'תורה אור',
    en: 'Torah Or',
    titles: ['Torah Ohr'],
    editions: _kehot,
  ),
  BookSource(
    Sefer.gateOfUnity,
    he: 'שער היחוד',
    en: 'The Gate of Unity',
    titles: ['The Gate of Unity'],
    editions: {'Neirot, 2023': 'unknown'},
  ),
  BookSource(
    Sefer.mishnah,
    he: 'משנה',
    en: 'Mishnah',
    category: ['Mishnah'],
    groups: ['Seder '],
    // The one vowelized edition that isn't under full copyright. The public
    // domain one ("Mishnah, ed. Romm, Vilna 1913") has no vowels.
    editions: {'Torat Emet 357': 'CC-BY-NC'},
  ),
  BookSource(
    Sefer.rambam,
    he: 'משנה תורה',
    en: 'Mishneh Torah',
    category: ['Halakhah', 'Mishneh Torah'],
    // Not `Commentary`, which is in the same category.
    groups: ['Introduction', 'Sefer '],
    editions: {
      // With vowels.
      'Torat Emet 363': 'CC-BY-NC',
      // Sefaria has Sefer Ahavah only in this release of the same edition.
      'Torat Emet 370': 'CC-BY-NC',
      // The introduction and the lists of mitzvos, which Torat Emet lacks.
      'Wikisource Mishneh Torah': 'CC-BY-SA',
    },
  ),
  BookSource(
    Sefer.chumash,
    he: 'חומש',
    en: 'Chumash',
    titles: _torah,
    editions: {"Tanach with Ta'amei Hamikra": 'Public Domain'},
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
    editions: {
      "Pentateuch with Rashi's commentary by M. Rosenbaum and A.M. "
              'Silbermann, 1929-1934':
          'Public Domain',
      // Sefaria has Numbers only in this revision of the same edition.
      "Pentateuch with Rashi's commentary by M. Rosenbaum and A.M. "
              'Silbermann -- corrected vocalization':
          'Public Domain',
    },
  ),
];
