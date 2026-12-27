import 'dart:io';

import 'package:seforim_offline/seforim_offline.dart';
import 'package:shaar_hayichud_data/shaar_hayichud_data.dart' as shaar;
import 'package:test/test.dart';

/// Reads the way `rootBundle` does, from this package's own folder.
final library = SeforimLibrary(
  (key) => File(
    key.replaceFirst('packages/seforim_offline/', 'lib/'),
  ).readAsString(),
);

void main() {
  test('every book reads whole, and every line id is unique', () async {
    final ids = <String>{};
    for (final sefer in Sefer.values) {
      final book = await library.book(sefer);
      expect(book.parts, isNotEmpty);
      expect({for (final p in book.parts) p.id}, hasLength(book.parts.length));
      for (final info in book.parts) {
        final part = await library.part(info);
        expect(
          [for (final s in part.sections) (s.number, s.title)],
          [for (final s in info.sections) (s.number, s.title)],
          reason: info.ref,
        );
        for (final line in part.sections.expand((s) => s.lines)) {
          expect(line.id, matches(r'^[a-z2-7]{8}$'));
          expect(ids.add(line.id), isTrue, reason: '${line.id} repeats');
          expect(line.text.trim(), line.text);
          expect(line.text, isNot(matches(RegExp(r'[<>\n]|^$'))));
          for (final span in [...line.bold, ...line.small]) {
            expect(span.start, lessThan(span.end));
            expect(span.end, lessThanOrEqualTo(line.text.length));
          }
          for (final mark in line.marks) {
            expect(mark.offset, inInclusiveRange(0, line.text.length));
          }
        }
      }
    }
  });

  test('the folders and the enum name the same books', () {
    expect(
      {
        for (final d in Directory('lib/books').listSync())
          d.uri.pathSegments.lastWhere((s) => s.isNotEmpty),
      },
      {for (final s in Sefer.values) s.id},
    );
  });

  test('has the whole of the books whose length is known', () async {
    Future<List<int>> chapters(Sefer sefer) async => [
      for (final p in (await library.book(sefer)).parts) p.sections.length,
    ];
    expect(await chapters(Sefer.chumash), [50, 40, 27, 36, 34]);
    expect(await chapters(Sefer.mishnah), hasLength(63));

    // The 24 seforim without the Chumash, where Sefaria counts 34: Shmuel,
    // Melachim, Divrei HaYamim and Ezra in two each, and Trei Asar in twelve.
    final nach = await library.book(Sefer.nach);
    expect(nach.parts, hasLength(34));
    expect(nach.part('psalms').sections, hasLength(150));
    var verses = 0;
    for (final info in nach.parts) {
      final part = await library.part(info);
      verses += part.sections.expand((s) => s.lines).length;
    }
    expect(verses, 17360);
    final names = {for (final p in nach.parts) p.ref};
    expect({
      for (final p in (await library.book(Sefer.rashiNach)).parts)
        p.ref.replaceFirst('Rashi on ', ''),
    }, names);
    for (final (sefer, name) in [
      (Sefer.metzudasDavid, 'Metzudat David on '),
      (Sefer.metzudasTzion, 'Metzudat Zion on '),
    ]) {
      expect({
        for (final p in (await library.book(sefer)).parts)
          p.ref.replaceFirst(name, ''),
      }, names.difference({'Ruth', 'Lamentations', 'Esther'}));
    }

    // The Hakdamah, and as far as the transcript goes.
    expect(await chapters(Sefer.derechChaim), [1, 16]);

    // 83 sets of halachos with 1,000 chapters by the Rambam's count, which has
    // no numbers for the order of prayer; then the four texts of the
    // introduction, the last of them an overview of the 14 books.
    final rambam = await chapters(Sefer.rambam);
    expect(rambam.take(4), [1, 1, 1, 14]);
    expect(rambam.skip(4), hasLength(84));
    expect(rambam.skip(4).reduce((a, b) => a + b), 1005);

    final tanya = await library.book(Sefer.tanya);
    expect(tanya.part('part-i-likkutei-amarim').sections, hasLength(53));
    expect(
      tanya.part('part-ii-shaar-hayichud-vehaemunah').sections,
      hasLength(12),
    );
    expect(tanya.part('part-iii-iggeret-hateshuvah').sections, hasLength(12));
    expect(tanya.part('part-iv-iggeret-hakodesh').sections, hasLength(32));
  });

  test('Rashi is found by the chapter and verse of the Chumash', () async {
    final rashi = await library.book(Sefer.rashi);
    final bereshis = await library.part(rashi.parts.first);
    final onFirstVerse = [
      for (final line in bereshis.section(1).lines)
        if (line.address[1] == 1) line,
    ];
    expect(onFirstVerse.length, greaterThan(1));
    final first = onFirstVerse.first;
    expect(
      first.text.substring(first.bold.first.start, first.bold.first.end),
      'בראשית.',
    );
  });

  test('a comment on Nach is on a verse that is there', () async {
    final verses = {
      for (final info in (await library.book(Sefer.nach)).parts)
        info.ref: {
          for (final s in (await library.part(info)).sections)
            for (final l in s.lines) l.address.join(':'),
        },
    };
    for (final sefer in [
      Sefer.rashiNach,
      Sefer.metzudasDavid,
      Sefer.metzudasTzion,
    ]) {
      for (final info in (await library.book(sefer)).parts) {
        final on = verses[info.ref.split(' on ').last]!;
        for (final s in (await library.part(info)).sections) {
          for (final l in s.lines) {
            expect(l.address, hasLength(3), reason: info.ref);
            expect(
              on,
              contains(l.address.take(2).join(':')),
              reason: '${info.ref} ${l.address.join(':')}',
            );
          }
        }
      }
    }
  });

  test('a book the app left out says what to add', () async {
    final empty = SeforimLibrary((_) async => throw StateError('no asset'));
    await expectLater(
      empty.book(Sefer.mishnah),
      throwsA(
        isA<BookNotBundled>().having(
          (e) => e.toString(),
          'message',
          contains('- packages/seforim_offline/books/mishnah/'),
        ),
      ),
    );
  });

  // The recipe in the README.
  test("a chapter goes into the lessons apps' text reader", () async {
    final tanya = await library.book(Sefer.tanya);
    final part = await library.part(tanya.part('part-i-likkutei-amarim'));
    final section = part.section(1);
    final shaar.Chapter chapter = [
      shaar.TextNode(
        children: [
          for (final l in section.lines) shaar.TextLine(id: l.id, text: l.text),
        ],
      ),
    ];
    expect(
      shaar.chapterFromJson([for (final n in chapter) n.toJson()]),
      chapter,
    );
  });
}
