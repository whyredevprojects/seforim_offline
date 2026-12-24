import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter/widgets.dart';
import 'package:seforim_offline/seforim_offline.dart';

final library = SeforimLibrary(rootBundle.loadString);

/// Tanya's first chapter, then what happens for a book this app left out.
Future<List<String>> read() async {
  final tanya = await library.book(Sefer.tanya);
  final part = await library.part(tanya.part('part-i-likkutei-amarim'));
  final chapter = part.section(1);
  final lines = [
    '${tanya.title.he}, ${chapter.title}',
    for (final line in chapter.lines) line.text,
  ];
  try {
    await library.book(Sefer.mishnah);
    lines.insert(0, 'Mishnah is in the build, and should not be.');
  } on BookNotBundled {
    lines.insert(0, 'משנה: לא נכלל');
  }
  return lines;
}

void main() => runApp(const Example());

class Example extends StatefulWidget {
  const Example({super.key});

  @override
  State<Example> createState() => _ExampleState();
}

class _ExampleState extends State<Example> {
  final _lines = read();

  @override
  Widget build(BuildContext context) => WidgetsApp(
    color: const Color(0xFFFFFFFF),
    textStyle: const TextStyle(color: Color(0xFF222222), fontSize: 22),
    builder: (context, _) => ColoredBox(
      color: const Color(0xFFFFFFFF),
      child: Directionality(
        textDirection: TextDirection.rtl,
        child: FutureBuilder(
          future: _lines,
          builder: (context, snapshot) => ListView(
            padding: const EdgeInsets.all(24),
            children: [
              if (snapshot.hasError) Text('${snapshot.error}'),
              for (final line in snapshot.data ?? const <String>[])
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(line),
                ),
            ],
          ),
        ),
      ),
    ),
  );
}
