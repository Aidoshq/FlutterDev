import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../domain/book.dart';
import '../domain/book_repository.dart';
import 'fake_book_repository.dart';

class GutendexBookRepository implements BookRepository {
  static const _key = 'kitap.catalogue.gutendex.v1';
  static const _timeout = Duration(seconds: 12);
  final _prefs = SharedPreferencesAsync();

  static Uri? _textUri(Map<String, dynamic> row) {
    final formats = row['formats'];
    if (formats is! Map) return null;
    for (final e in formats.entries) {
      final type = e.key.toString().toLowerCase();
      if (!type.startsWith('text/plain') || e.value is! String) continue;
      final uri = Uri.tryParse(e.value as String);
      if (uri == null || uri.scheme != 'https') continue;
      if (uri.host != 'www.gutenberg.org' && uri.host != 'gutenberg.org') {
        continue;
      }
      if (uri.path.endsWith('.zip')) continue;
      return uri;
    }
    return null;
  }

  static List<Map<String, dynamic>> _rows(Object? value) {
    if (value is! List) throw const FormatException('Invalid catalogue');
    return value
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  static String _genre(Map<String, dynamic> row) {
    final text = '${row['subjects']} ${row['bookshelves']}'.toLowerCase();
    if (text.contains('gothic') || text.contains('horror')) return 'Gothic';
    if (text.contains('fantasy') || text.contains('fairy tale')) {
      return 'Fantasy';
    }
    if (text.contains('romance') || text.contains('love stories')) {
      return 'Romance';
    }
    if (text.contains('historical')) return 'Historical';
    if (text.contains('detective') || text.contains('mystery')) {
      return 'Mystery';
    }
    if (text.contains('science fiction')) return 'Science fiction';
    return 'Fiction';
  }

  static String _author(Object? authors) {
    if (authors is! List) return 'Unknown author';
    final names = <String>[];
    for (final author in authors.whereType<Map>()) {
      final name = author['name']?.toString().trim() ?? '';
      if (name.isEmpty) continue;
      final parts = name.split(', ');
      names.add(parts.length == 2 ? '${parts[1]} ${parts[0]}' : name);
    }
    return names.isEmpty ? 'Unknown author' : names.join(', ');
  }

  static bool _eligible(Map<String, dynamic> row) {
    final authors = row['authors'];
    return row['copyright'] == false &&
        row['id'] is int &&
        row['title'] is String &&
        (row['title'] as String).trim().isNotEmpty &&
        authors is List &&
        authors.isNotEmpty &&
        authors.every(
          (a) =>
              a is Map &&
              a['death_year'] is int &&
              (a['death_year'] as int) <= 1955,
        ) &&
        _textUri(row) != null;
  }

  List<Book> _merge(List<Book> local, List<Map<String, dynamic>> rows) {
    final seen = local.map((b) => b.gutenbergId).toSet();
    return [
      ...local,
      for (final row in rows.where(_eligible))
        if (seen.add(row['id'] as int))
          Book(
            id: "pg${row['id']}",
            title: row['title'] as String,
            author: _author(row['authors']),
            pages: 100, // progress units, not a printed page count
            gutenbergId: row['id'] as int,
            genre: _genre(row),
          ),
    ];
  }

  @override
  Future<List<Book>> getBooks() async {
    final local = await FakeBookRepository().getBooks();
    try {
      final uri = Uri.https('gutendex.com', '/books/', {
        'languages': 'en',
        'copyright': 'false',
        'mime_type': 'text/plain',
        'topic': 'fiction',
      });
      final response = await http.get(uri).timeout(_timeout);
      if (response.statusCode != 200) {
        throw StateError('Catalogue HTTP ${response.statusCode}');
      }
      final body = jsonDecode(utf8.decode(response.bodyBytes));
      if (body is! Map) throw const FormatException('Invalid catalogue');
      final rows = _rows(body['results']).where(_eligible).toList();
      if (rows.isEmpty) throw const FormatException('No readable online books');
      // Keep previously cached metadata too, for older saved library entries.
      final previous = await _cachedRows();
      final byId = <int, Map<String, dynamic>>{};
      for (final row in [...previous, ...rows]) {
        if (_eligible(row)) byId[row['id'] as int] = row;
      }
      try {
        await _prefs.setString(_key, jsonEncode(byId.values.toList()));
      } catch (_) {
        /* Network results remain usable if cache writes fail. */
      }
      return _merge(local, byId.values.toList());
    } catch (_) {
      return _merge(local, await _cachedRows());
    }
  }

  Future<List<Map<String, dynamic>>> _cachedRows() async {
    try {
      final raw = await _prefs.getString(_key);
      return raw == null ? [] : _rows(jsonDecode(raw));
    } catch (_) {
      return [];
    }
  }

  static Future<Uri?> textUriFor(int ebookId) async {
    final rows = await GutendexBookRepository()._cachedRows();
    for (final row in rows) {
      if (row['id'] == ebookId) return _textUri(row);
    }
    return null;
  }
}
