import 'package:test/test.dart';

import '../tool/import.dart' show hebrewNumber;
import '../tool/src/clean.dart';
import '../tool/src/line_ids.dart';
import '../tool/src/transcript.dart';

void main() {
  group('cleanLine', () {
    test('keeps what the markup said as offsets', () {
      final line = cleanLine(
        '<i data-overlay="Vilna Pages" data-value="א,א"></i> '
        '<b>השמים כסאי</b> להבין <small>הגהה<br>וזהו</small>',
      );
      expect(line.text, 'השמים כסאי להבין הגהה וזהו');
      expect(line.bold, [
        [0, 10],
      ]);
      expect(line.small, [
        [17, 26],
      ]);
      expect(line.marks, [(0, 'א,א')]);
    });

    test('a mark falls at the word after it', () {
      final line = cleanLine(
        'אחד <i data-overlay="Vilna Pages" data-value="ב"></i> שנים',
      );
      expect(line.text, 'אחד שנים');
      expect(line.marks, [(4, 'ב')]);
    });

    test('drops stray whitespace, direction marks and odd ayins', () {
      expect(cleanLine(' \u200fﬠל\u00a0 כן: \n').text, 'על כן:');
    });

    test('leaves a drawing out', () {
      final line = cleanLine('כתב <img src="data:image/png;base64,iVBO=">זה');
      expect(line.text, 'כתב זה');
    });

    test('stops at markup it does not know', () {
      expect(() => cleanLine('<sup>1</sup>א'), throwsFormatException);
      expect(() => cleanLine('א&nbsp;ב'), throwsFormatException);
    });
  });

  group('assignIds', () {
    const verses = [
      'בראשית ברא אלהים',
      'והארץ היתה תהו ובהו',
      'ויאמר אלהים יהי אור',
    ];
    List<String> assign(List<String> texts, [List<OldLine> old = const []]) =>
        assignIds(seed: 'x', old: old, texts: texts, taken: {});
    final ids = assign(verses);
    final old = [for (final (i, id) in ids.indexed) (id: id, text: verses[i])];

    test('the same text gives the same ids', () {
      expect(assign(verses), ids);
      expect(ids.toSet(), hasLength(3));
    });

    test('an added line leaves the others their ids', () {
      final now = assign([
        verses[0],
        'שורה חדשה לגמרי',
        ...verses.skip(1),
      ], old);
      expect([now[0], now[2], now[3]], ids);
      expect(ids, isNot(contains(now[1])));
    });

    test('an edited line keeps its id', () {
      expect(
        assign([verses[0], 'וְהָאָרֶץ הייתה תהו ובהו', verses[2]], old),
        ids,
      );
    });

    test('a removed line gives its id to no other', () {
      expect(assign([verses[0], verses[2]], old), [ids[0], ids[2]]);
    });

    test('of a split line, the larger piece keeps the id', () {
      final now = assign([verses[0], 'והארץ', 'היתה תהו ובהו', verses[2]], old);
      expect(now[2], ids[1]);
      expect(ids, isNot(contains(now[1])));
    });

    test('repeated lines get ids of their own', () {
      expect(assign(['כמו', 'כמו']).toSet(), hasLength(2));
    });
  });

  group('readTranscript', () {
    test('reads parts, chapters and pages', () {
      final parts = readTranscript(
        '# introduction | הקדמה | Introduction\n{ב,א}כתיב\n\n'
        '# gate | שער | Gate\n## 1\n<b>הנה</b> א\nב\n## 2\nג {ה,א}ד\n',
      );
      expect([for (final p in parts) p.id], ['introduction', 'gate']);
      expect(parts[0].chapters.single, hasLength(1));
      expect([for (final c in parts[1].chapters) c.length], [2, 1]);
      final line = cleanLine(parts[1].chapters[1].single);
      expect(line.text, 'ג ד');
      expect(line.marks, [(2, 'ה,א')]);
    });

    test('stops at anything out of place', () {
      const part = '# gate | שער | Gate\n';
      for (final bad in ['א', '$part## 2\nא', '$part# x\nא']) {
        expect(() => readTranscript(bad), throwsFormatException, reason: bad);
      }
    });
  });

  test('hebrewNumber', () {
    expect([1, 15, 16, 53, 119, 150].map(hebrewNumber), [
      'א',
      'טו',
      'טז',
      'נג',
      'קיט',
      'קנ',
    ]);
  });
}
