/// Brings the books into `lib/books/` from Sefaria's API, or for a book Sefaria
/// doesn't have, from its transcript in `tool/text/`.
///
///     dart run tool/import.dart            # every book
///     dart run tool/import.dart tanya      # some
///
/// Run it again to update: lines keep the ids they have.
library;

import 'dart:convert';
import 'dart:io';

import 'package:seforim_offline/seforim_offline.dart';

import 'src/books.dart';
import 'src/clean.dart';
import 'src/line_ids.dart';
import 'src/transcript.dart';

typedef Json = Map<String, Object?>;

final _client = HttpClient()..userAgent = 'seforim_offline importer';

Future<void> main(List<String> args) async {
  final chosen = args.isEmpty
      ? books
      : [for (final a in args) books.firstWhere((b) => b.sefer.id == a)];
  final taken = {for (final s in Sefer.values) ..._oldLines(s).keys};
  for (final book in chosen) {
    await _import(book, taken);
  }
  _client.close();
}

Directory _folder(Sefer s) => Directory('lib/books/${s.id}');

/// Every line already imported for [s], id to part id and text, in order.
Map<String, ({String part, String text})> _oldLines(Sefer s) {
  final folder = _folder(s);
  if (!folder.existsSync()) return {};
  return {
    for (final f in folder.listSync().whereType<File>())
      if (!f.path.endsWith('index.json'))
        for (final section
            in (jsonDecode(f.readAsStringSync()) as Json)['sections']!
                as List<Object?>)
          for (final line in (section! as Json)['lines']! as List<Object?>)
            (line! as Json)['id']! as String: (
              part: f.uri.pathSegments.last.replaceFirst('.json', ''),
              text: (line as Json)['text']! as String,
            ),
  };
}

Future<void> _import(BookSource book, Set<String> taken) async {
  final transcript = book.transcript;
  final written = {
    if (transcript != null)
      for (final p in readTranscript(File(transcript.path).readAsStringSync()))
        p.id: p,
  };
  final leaves = transcript == null
      ? await _leaves(book)
      : [
          for (final p in written.values)
            (
              id: p.id,
              ref: '${book.en}, ${p.en}',
              title: {'he': p.he, 'en': p.en},
              group: null,
              depth: p.chapters.length > 1 ? 2 : 1,
              sectionName: null,
            ),
        ];
  final old = _oldLines(book.sefer);
  final gone = {
    for (final l in old.values) l.part,
  }.difference({for (final l in leaves) l.id});
  if (gone.isNotEmpty) {
    throw StateError(
      '${book.sefer.id}: the source no longer has $gone. If a part was renamed, '
      'rename its file to match so its lines keep their ids; if it was '
      'removed, delete the file.',
    );
  }

  final editions = <String, Json>{};
  final parts = <Json>[];
  final files = <String, String>{};
  var count = 0;
  // Eight at a time: quick, and light on Sefaria.
  for (var i = 0; i < leaves.length; i += 8) {
    final batch = leaves.skip(i).take(8).toList();
    final texts = transcript == null
        ? await Future.wait([for (final l in batch) _text(book, l)])
        : [
            for (final l in batch)
              {
                'versionTitle': book.editions.keys.single,
                'versionSource': transcript.source,
                'license': book.editions.values.single,
                'text': switch (written[l.id]!.chapters) {
                  [final only] => only,
                  final chapters => chapters,
                },
              },
          ];
    for (final (n, leaf) in batch.indexed) {
      final version = texts[n];
      // Wikisource's edition has a page, so a source, for each text.
      final edition = '${version['versionTitle']} ${version['versionSource']}';
      editions.putIfAbsent(
        edition,
        () => {
          'title': version['versionTitle'],
          'source': version['versionSource'],
          'license': version['license'],
        },
      );
      final sections = _sections(leaf, version['text']! as List<Object?>);
      final lines = [for (final s in sections) ...s.lines];
      final ids = assignIds(
        seed: '${book.sefer.id}|${leaf.id}',
        old: [
          for (final MapEntry(key: id, value: l) in old.entries)
            if (l.part == leaf.id) (id: id, text: l.text),
        ],
        texts: [for (final l in lines) l.clean.text],
        taken: taken,
      ).iterator;
      count += lines.length;
      files[leaf.id] = _partJson(sections, ids);
      parts.add({
        'id': leaf.id,
        'ref': leaf.ref,
        'title': leaf.title,
        if (leaf.group != null) 'group': leaf.group,
        'edition': editions.keys.toList().indexOf(edition),
        'sections': [
          for (final s in sections)
            {'number': s.number, if (s.title != null) 'title': s.title},
        ],
      });
    }
  }

  final folder = _folder(book.sefer)..createSync(recursive: true);
  for (final MapEntry(key: id, value: json) in files.entries) {
    File('${folder.path}/$id.json').writeAsStringSync(json);
  }
  File('${folder.path}/index.json').writeAsStringSync(
    '{"title":${jsonEncode({'he': book.he, 'en': book.en})},\n'
    '"editions":${jsonEncode(editions.values.toList())},\n'
    '"parts":[\n${parts.map(jsonEncode).join(',\n')}\n]}\n',
  );
  stdout.writeln('${book.sefer.id}: ${parts.length} parts, $count lines');
}

/// One line of text per line of the file, so an update's diff can be read.
String _partJson(List<_Section> sections, Iterator<String> ids) {
  String line(_Line l) => jsonEncode({
    'id': (ids..moveNext()).current,
    'at': l.at,
    'text': l.clean.text,
    if (l.clean.bold.isNotEmpty) 'bold': l.clean.bold,
    if (l.clean.small.isNotEmpty) 'small': l.clean.small,
    if (l.clean.marks.isNotEmpty)
      'marks': [
        for (final (at, label) in l.clean.marks) [at, label],
      ],
  });
  String section(_Section s) =>
      '{"number":${s.number},'
      '${s.title == null ? '' : '"title":${jsonEncode(s.title)},'}'
      '"lines":[\n${s.lines.map(line).join(',\n')}\n]}';
  return '{"sections":[\n${sections.map(section).join(',\n')}\n]}\n';
}

// ---------------------------------------------------------------- structure

/// A text of Sefaria's that isn't divided into named texts any further.
typedef _Leaf = ({
  String id,
  String ref,
  Json title,
  Json? group,
  int depth,
  String? sectionName,
});

typedef _Line = ({String at, CleanLine clean});
typedef _Section = ({int number, String? title, List<_Line> lines});

Future<List<_Leaf>> _leaves(BookSource book) async {
  final titles = <(String, Json?)>[for (final t in book.titles) (t, null)];
  if (book.category.isNotEmpty) {
    var inside = await _get('index') as List<Object?>;
    for (final category in book.category) {
      final found = inside.cast<Json>().firstWhere(
        (c) => c['category'] == category,
      );
      inside = found['contents']! as List<Object?>;
    }
    for (final c in inside.cast<Json>()) {
      final name = c['category'] as String?;
      if (name == null || !book.groups.any(name.startsWith)) continue;
      final group = {'he': c['heCategory'], 'en': name};
      for (final t in (c['contents']! as List<Object?>).cast<Json>()) {
        titles.add((t['title']! as String, group));
      }
    }
  }

  final leaves = <_Leaf>[];
  void walk(Json node, String root, String ref, Json title, Json? group) {
    final children = node['nodes'] as List<Object?>?;
    if (children == null) {
      final depth = node['depth']! as int;
      final names = (node['heSectionNames'] as List<Object?>?)?.cast<String>();
      // The book's own name says nothing in the name of one of its parts.
      final name = ref == root ? root : ref.substring(root.length + 2);
      leaves.add((
        id: name
            .toLowerCase()
            .replaceAll("'", '')
            .replaceAll(RegExp('[^a-z0-9]+'), '-'),
        ref: ref,
        title: title,
        group: group,
        depth: depth,
        sectionName: depth > 1 ? names?.first : null,
      ));
      return;
    }
    final inner = ref == root ? group : title;
    for (final child in children.cast<Json>()) {
      if (child['default'] == true) {
        walk(child, root, ref, title, inner);
      } else {
        final own = {'he': child['heTitle'], 'en': child['title']};
        walk(child, root, '$ref, ${child['title']}', own, inner);
      }
    }
  }

  for (final (title, group) in titles) {
    final index = await _get('v2/index/${_path(title)}') as Json;
    final names = {'he': index['heTitle'], 'en': title};
    walk(index['schema']! as Json, title, title, names, group);
  }
  return leaves;
}

List<_Section> _sections(_Leaf leaf, List<Object?> text) {
  Iterable<_Line> lines(Object? node, List<int> at) sync* {
    if (node is List<Object?>) {
      for (final (i, child) in node.indexed) {
        yield* lines(child, [...at, i + 1]);
      }
      return;
    }
    final clean = cleanLine(node as String? ?? '');
    if (clean.text.isNotEmpty) yield (at: at.join(':'), clean: clean);
  }

  if (leaf.depth == 1) {
    return [(number: 1, title: null, lines: lines(text, []).toList())];
  }
  return [
    for (final (i, s) in text.indexed)
      if (lines(s, [i + 1]).toList() case final found when found.isNotEmpty)
        (
          number: i + 1,
          title: '${leaf.sectionName ?? 'פרק'} ${hebrewNumber(i + 1)}',
          lines: found,
        ),
  ];
}

/// 1 to 499 in Hebrew letters.
String hebrewNumber(int n) {
  final hundreds = ['', 'ק', 'ר', 'ש', 'ת'][n ~/ 100];
  final rest = n % 100;
  if (rest == 15) return '$hundredsטו';
  if (rest == 16) return '$hundredsטז';
  final tens = ['', 'י', 'כ', 'ל', 'מ', 'נ', 'ס', 'ע', 'פ', 'צ'][rest ~/ 10];
  final ones = ['', 'א', 'ב', 'ג', 'ד', 'ה', 'ו', 'ז', 'ח', 'ט'][rest % 10];
  return '$hundreds$tens$ones';
}

// ---------------------------------------------------------------- Sefaria

Future<Json> _text(BookSource book, _Leaf leaf) async {
  for (final MapEntry(key: edition, value: license) in book.editions.entries) {
    final answer =
        await _get(
              'v3/texts/${_path(leaf.ref)}'
              '?version=${Uri.encodeQueryComponent('hebrew|$edition')}',
            )
            as Json;
    final versions = answer['versions']! as List<Object?>;
    if (versions.isEmpty) continue;
    final version = versions.first! as Json;
    if (version['license'] != license) {
      throw StateError(
        '${leaf.ref}: the license is now "${version['license']}", '
        'not "$license"',
      );
    }
    return version;
  }
  throw StateError('${leaf.ref}: none of the editions exist');
}

String _path(String ref) => Uri.encodeComponent(ref.replaceAll(' ', '_'));

Future<Object?> _get(String path) async {
  final uri = Uri.parse('https://www.sefaria.org/api/$path');
  for (var attempt = 1; ; attempt++) {
    try {
      final response = await (await _client.getUrl(uri)).close();
      final body = await utf8.decodeStream(response);
      if (response.statusCode != 200) {
        throw HttpException('${response.statusCode}', uri: uri);
      }
      return jsonDecode(body);
    } on IOException {
      if (attempt == 4) rethrow;
      await Future<void>.delayed(Duration(seconds: 1 << attempt));
    }
  }
}
