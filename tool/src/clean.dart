/// A line of Sefaria's HTML as plain text, with what the markup said kept
/// beside it as offsets.
final class CleanLine {
  CleanLine(this.text, this.bold, this.small, this.marks);

  final String text;
  final List<List<int>> bold;
  final List<List<int>> small;
  final List<(int, String)> marks;
}

final _tag = RegExp('<([^>]*)>');
final _mark = RegExp('^i data-overlay="[^"]*" data-value="([^"]*)"\$');
final _space = RegExp(r'\s');

/// Parses the few tags Sefaria uses in these books. Throws [FormatException]
/// on any other, so new markup is looked at instead of landing in the text.
CleanLine cleanLine(String html) {
  final out = StringBuffer();
  final bold = _Spans(), small = _Spans();
  final marks = <(int, String)>[];
  final pending = <String>[];
  var space = false;

  void addText(String s) {
    if (s.contains(RegExp('&#?[a-zA-Z0-9]+;')) || s.contains('<')) {
      throw FormatException('Unexpected markup', html);
    }
    for (final c in s.split('')) {
      if (_space.hasMatch(c)) {
        space = out.isNotEmpty;
        continue;
      }
      // Invisible: direction marks, which Hebrew doesn't need, and a joiner.
      if (c == '\u200e' || c == '\u200f' || c == '\u200d') continue;
      if (space) out.write(' ');
      space = false;
      marks.addAll(pending.map((m) => (out.length, m)));
      pending.clear();
      bold.at(out.length);
      small.at(out.length);
      // A typographic variant of ayin that few fonts have and no search finds.
      out.write(c == '\ufb20' ? 'ע' : c);
    }
  }

  var end = 0;
  for (final t in _tag.allMatches(html)) {
    addText(html.substring(end, t.start));
    end = t.end;
    final tag = t[1]!.trim();
    switch (tag) {
      case 'b' || 'strong':
        bold.depth++;
      case '/b' || '/strong':
        bold.depth--;
      case 'small' || 'smal': // The second is a typo in Sefaria's Tanya.
        small.depth++;
      case '/small':
        small.depth--;
      case 'br' || 'br/' || 'br /':
        addText(' ');
      case 'big' || '/big' || '/i':
        break;
      // The Rambam's three drawings of tefillin. A line is only text.
      case _ when tag == 'img' || tag.startsWith('img '):
        break;
      default:
        final mark = _mark.firstMatch(tag);
        if (mark == null) throw FormatException('Unexpected tag <$tag>', html);
        pending.add(mark[1]!);
    }
  }
  addText(html.substring(end));
  marks.addAll(pending.map((m) => (out.length, m)));
  return CleanLine(out.toString(), bold.ranges, small.ranges, marks);
}

final class _Spans {
  int depth = 0;
  final ranges = <List<int>>[];

  /// Counts the character at [offset] in if a tag is open.
  void at(int offset) {
    if (depth <= 0) return;
    // A space between two styled words belongs to the range.
    if (ranges.isNotEmpty && offset - ranges.last[1] <= 1) {
      ranges.last[1] = offset + 1;
    } else {
      ranges.add([offset, offset + 1]);
    }
  }
}
