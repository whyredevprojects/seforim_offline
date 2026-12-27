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
    this.transcript,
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

  /// Instead of a text of Sefaria's: a file in this repository, in the format
  /// `transcript.dart` reads. Its one edition is the first of [editions].
  final Transcript? transcript;

  /// Sefaria's version titles, each with what Sefaria must say its license is.
  /// The first one a text has is used. The import stops if the license is
  /// anything else, so a change of license is never picked up unnoticed.
  final Map<String, String> editions;
}

/// A text typed or scanned from a printed book, and where the book is from.
typedef Transcript = ({String path, String source});

const _kehot = {'Kehot Publication Society': 'CC-BY-NC'};
const _torah = ['Genesis', 'Exodus', 'Leviticus', 'Numbers', 'Deuteronomy'];

/// The names of the two parts of Nach in Sefaria's categories.
const _nach = ['Prophets', 'Writings'];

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
    Sefer.derechChaim,
    he: 'דרך חיים',
    en: 'Derech Chaim',
    transcript: (
      path: 'tool/text/derech_chaim.txt',
      source: 'https://www.hebrewbooks.org',
    ),
    // The edition says "All rights reserved"; the text is from 1819.
    editions: {'Kehot Publication Society, 2012': 'unknown'},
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
  BookSource(
    Sefer.nach,
    he: 'נביאים וכתובים',
    en: 'Nach',
    category: ['Tanakh'],
    groups: _nach,
    editions: {"Tanach with Ta'amei Hamikra": 'Public Domain'},
  ),
  BookSource(
    Sefer.rashiNach,
    he: 'רש"י על נ"ך',
    en: 'Rashi on Nach',
    category: ['Tanakh', 'Rishonim on Tanakh', 'Rashi'],
    groups: _nach,
    // Those with vowels. Every sefer has exactly one of them.
    editions: {
      'Sefaria Vocalized Edition': 'CC0',
      'The Book of Joshua, Metsudah Publications, 1997': 'CC-BY',
      // Sefaria has Kings I under this name with a space at its end.
      'The Metsudah Tanach series, Lakewood, N.J': 'CC-BY',
      'The Metsudah Tanach series, Lakewood, N.J ': 'CC-BY',
      'The Metsudah Five Megillot, Lakewood, N.J., 2001': 'CC-BY',
    },
  ),
  // There are no Metzudos on Rus, Eichah and Esther. Sefaria has no edition
  // of them with vowels.
  BookSource(
    Sefer.metzudasDavid,
    he: 'מצודת דוד',
    en: 'Metzudas David',
    category: ['Tanakh', 'Acharonim on Tanakh', 'Metzudat David'],
    groups: _nach,
    editions: {'On Your Way': 'Public Domain'},
  ),
  BookSource(
    Sefer.metzudasTzion,
    he: 'מצודת ציון',
    en: 'Metzudas Tzion',
    category: ['Tanakh', 'Acharonim on Tanakh', 'Metzudat Zion'],
    groups: _nach,
    editions: {'On Your Way': 'Public Domain'},
  ),
];
