/// A part of a transcript: its chapters, each a list of lines in the markup
/// `cleanLine` reads.
typedef WrittenPart = ({
  String id,
  String he,
  String en,
  List<List<String>> chapters,
});

final _part = RegExp(r'^# ([a-z0-9-]+) \| (.+) \| (.+)$');
final _chapter = RegExp(r'^## (\d+)$');
final _page = RegExp(r'\{([^{}]+)\}');

/// Reads a transcript of a printed book:
///
///     # part-id | Hebrew title | English title
///     ## 1
///     {ה,א}<b>והנה</b> a line of the corpus on each line
///
/// `##` starts a chapter, numbered from 1; a part without chapters has none.
/// A page of the printed book starts at its name in braces. Empty lines are
/// for the reader. Throws [FormatException] on anything out of place.
List<WrittenPart> readTranscript(String source) {
  final parts = <WrittenPart>[];
  for (final line in source.split(RegExp(r'\r?\n'))) {
    if (line.trim().isEmpty) continue;
    if (_part.firstMatch(line) case final m?) {
      parts.add((id: m[1]!, he: m[2]!, en: m[3]!, chapters: []));
      continue;
    }
    if (parts.isEmpty) throw FormatException('A line before any part', line);
    final chapters = parts.last.chapters;
    if (_chapter.firstMatch(line) case final m?) {
      if (int.parse(m[1]!) != chapters.length + 1) {
        throw FormatException('A chapter out of order', line);
      }
      chapters.add([]);
      continue;
    }
    if (line.startsWith('#')) throw FormatException('A bad heading', line);
    if (chapters.isEmpty) chapters.add([]);
    chapters.last.add(
      line.replaceAllMapped(
        _page,
        (m) => '<i data-overlay="Pages" data-value="${m[1]}"></i>',
      ),
    );
  }
  return parts;
}
