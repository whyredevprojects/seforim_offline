import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';

typedef OldLine = ({String id, String text});

final _notLetters = RegExp('[^א-ת]');

String _letters(String s) => s.replaceAll(_notLetters, '');

/// Gives every line of [texts] an id: the one it had in [old] when it is
/// still the same line, even if edited or moved by lines added before it, and
/// otherwise a new one that isn't in [taken]. Adds the ids to [taken].
///
/// Lines are paired in order. When one is split, the piece most like the
/// original keeps the id.
List<String> assignIds({
  required String seed,
  required List<OldLine> old,
  required List<String> texts,
  required Set<String> taken,
}) {
  final before = [for (final l in old) _letters(l.text)];
  final after = [for (final t in texts) _letters(t)];
  final ids = List<String?>.filled(texts.length, null);
  for (final (o, n) in _pair(before, after)) {
    ids[n] = old[o].id;
  }
  taken.addAll(old.map((l) => l.id));
  final result = <String>[];
  for (var n = 0; n < ids.length; n++) {
    result.add(ids[n] ?? _newId('$seed|${after[n]}', taken));
  }
  return result;
}

String _newId(String seed, Set<String> taken) {
  const alphabet = 'abcdefghijklmnopqrstuvwxyz234567';
  for (var i = 0; ; i++) {
    final hash = sha256.convert(utf8.encode('$seed|$i')).bytes;
    final id = [for (final b in hash.take(8)) alphabet[b & 31]].join();
    if (taken.add(id)) return id;
  }
}

Iterable<(int, int)> _pair(List<String> a, List<String> b) sync* {
  var start = 0;
  while (start < min(a.length, b.length) && a[start] == b[start]) {
    yield (start, start);
    start++;
  }
  var endA = a.length, endB = b.length;
  while (endA > start && endB > start && a[endA - 1] == b[endB - 1]) {
    yield (--endA, --endB);
  }
  if (endA == start || endB == start) return;

  final pairsA = [for (var i = start; i < endA; i++) _bigrams(a[i])];
  final pairsB = [for (var i = start; i < endB; i++) _bigrams(b[i])];
  final rows = pairsA.length, cols = pairsB.length;
  final same = [
    for (final x in pairsA) [for (final y in pairsB) _likeness(x, y)],
  ];
  // The in-order pairing with the greatest total likeness.
  final best = [for (var i = 0; i <= rows; i++) List.filled(cols + 1, 0.0)];
  for (var i = rows - 1; i >= 0; i--) {
    for (var j = cols - 1; j >= 0; j--) {
      best[i][j] = [
        best[i + 1][j],
        best[i][j + 1],
        if (same[i][j] >= 0.5) best[i + 1][j + 1] + same[i][j],
      ].reduce(max);
    }
  }
  for (var i = 0, j = 0; i < rows && j < cols;) {
    if (best[i][j] == best[i + 1][j]) {
      i++;
    } else if (best[i][j] == best[i][j + 1]) {
      j++;
    } else {
      yield (start + i++, start + j++);
    }
  }
}

Set<int> _bigrams(String s) => {
  if (s.length == 1) s.codeUnitAt(0),
  for (var i = 0; i + 1 < s.length; i++)
    s.codeUnitAt(i) << 16 | s.codeUnitAt(i + 1),
};

/// 0 for nothing in common, 1 for the same letter pairs.
double _likeness(Set<int> a, Set<int> b) {
  if (a.isEmpty || b.isEmpty) return a.isEmpty && b.isEmpty ? 1 : 0;
  final (small, large) = a.length < b.length ? (a, b) : (b, a);
  return 2 * small.where(large.contains).length / (a.length + b.length);
}
