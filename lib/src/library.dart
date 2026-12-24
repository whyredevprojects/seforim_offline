import 'dart:convert';

import 'models.dart';

/// Reads an asset as text. In a Flutter app this is `rootBundle.loadString`.
typedef LoadText = Future<String> Function(String key);

/// Reads the books an app ships.
///
/// Nothing is cached here: `rootBundle` keeps the text it loads, and an app
/// knows best how long it needs a parsed part.
final class SeforimLibrary {
  const SeforimLibrary(this._load);

  final LoadText _load;

  /// The contents of [sefer]. Throws [BookNotBundled] when the app doesn't
  /// ship it.
  Future<Book> book(Sefer sefer) async =>
      Book.fromJson(sefer, await _read(sefer, 'index'));

  /// The text of [info].
  Future<Part> part(PartInfo info) async =>
      Part.fromJson(info, await _read(info.sefer, info.id));

  Future<Map<String, Object?>> _read(Sefer sefer, String name) async {
    final String source;
    try {
      source = await _load('${sefer.assetFolder}$name.json');
    } catch (e) {
      // rootBundle throws a FlutterError, which is an Error, for a missing
      // asset.
      throw BookNotBundled(sefer, e);
    }
    return jsonDecode(source) as Map<String, Object?>;
  }
}

/// A book's file could not be read, normally because the app doesn't list the
/// book in its pubspec.
final class BookNotBundled implements Exception {
  const BookNotBundled(this.sefer, this.cause);

  final Sefer sefer;
  final Object cause;

  @override
  String toString() =>
      'Could not read ${sefer.id}. To ship it, add this under '
      '"flutter: assets:" in the app\'s pubspec.yaml:\n'
      '    - ${sefer.assetFolder}\n'
      'Cause: $cause';
}
