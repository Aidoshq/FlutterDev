import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:developer' as developer;

import 'package:path_provider/path_provider.dart';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/api/api_client.dart';
import '../domain/book.dart';
import '../domain/book_repository.dart';
import 'fake_book_repository.dart';

class GutendexBookRepository
    implements PagedBookRepository, CatalogueFailureSource {
  static const _key = 'kitap.catalogue.gutendex.v1';
  static const _timeout = Duration(seconds: 4);
  final _prefs = SharedPreferencesAsync();
  Uri? _next;
  bool _stale = false;
  DateTime? _updatedAt;
  String? _refreshError;

  @override
  String? get refreshError => _refreshError;

  @override
  bool get hasMore => _next != null;
  @override
  bool get isStale => _stale;
  @override
  DateTime? get cacheUpdatedAt => _updatedAt;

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
    if (value is! List || value.any((item) => item is! Map)) {
      throw const FormatException('Invalid catalogue results');
    }
    return value.map((item) => Map<String, dynamic>.from(item as Map)).toList();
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

  static Uri? _nextUri(Object? raw) {
    if (raw == null) return null;
    if (raw is! String) throw const FormatException('Invalid next page');
    final uri = Uri.tryParse(raw);
    if (uri == null ||
        uri.host != 'gutendex.com' ||
        (uri.path != '/books/' && uri.path != '/books') ||
        (uri.scheme != 'https' && uri.scheme != 'http')) {
      throw const FormatException('Invalid next page URL');
    }
    return uri.replace(scheme: 'https');
  }

  Future<List<Map<String, dynamic>>> _fetch(Uri uri) async {
    final List<Map<String, dynamic>> rows;
    final Uri? next;
    try {
      final response = await http.get(uri).timeout(_timeout);
      final body = ApiClient.decodeResponse(response);
      if (body is! Map) throw const FormatException('Invalid catalogue root');
      rows = _rows(body['results']).where(_eligible).toList();
      next = _nextUri(body['next']);
    } on SocketException {
      throw const NoConnectionException();
    } on http.ClientException {
      throw const NoConnectionException();
    } on TimeoutException {
      throw const RequestTimeoutException();
    } on FormatException catch (error) {
      developer.log('Invalid catalogue field', name: 'catalogue', error: error);
      throw const BadResponseException();
    }
    final previous = await _cachedRows();
    final byId = <int, Map<String, dynamic>>{};
    for (final row in [...previous, ...rows]) {
      if (_eligible(row)) byId[row['id'] as int] = row;
    }
    _updatedAt = DateTime.now();
    await _writeCache(byId.values.toList());
    _next = next == uri ? null : next;
    _stale = false;
    return rows;
  }

  @override
  Future<List<Book>> getBooks() async {
    final local = await FakeBookRepository().getBooks();
    _next = null;
    _stale = false;
    _refreshError = null;
    try {
      final uri = Uri.https('gutendex.com', '/books/', {
        'languages': 'en',
        'copyright': 'false',
        'mime_type': 'text/plain',
        'topic': 'fiction',
      });
      return _merge(local, await _fetch(uri));
    } catch (error) {
      developer.log(
        'Catalogue refresh failed',
        name: 'catalogue',
        error: error,
      );
      _stale = true;
      _refreshError = switch (error) {
        NoConnectionException() => 'Offline catalogue · could not connect.',
        UnauthorizedException() =>
          'Catalogue access rejected (HTTP 401). Retry.',
        ApiException(:final message) => message,
        _ => 'Could not refresh catalogue. Retry.',
      };
      return _merge(local, await _cachedRows());
    }
  }

  @override
  Future<List<Book>> getNextPage() async {
    final next = _next;
    if (next == null) return [];
    return _merge([], await _fetch(next));
  }

  Future<File> _cacheFile() async {
    final directory = await getApplicationSupportDirectory();
    await directory.create(recursive: true);
    return File('${directory.path}/kitap_catalogue.json');
  }

  Future<void> _writeCache(List<Map<String, dynamic>> rows) async {
    try {
      final file = await _cacheFile();
      final temp = File('${file.path}.tmp');
      await temp.writeAsString(
        jsonEncode({
          'updatedAt': _updatedAt?.toIso8601String(),
          'results': rows,
        }),
        flush: true,
      );
      await temp.rename(file.path);
      // Keep old preferences in sync for migration and metadata lookups.
      await _prefs.setString(_key, jsonEncode(rows));
    } catch (error) {
      developer.log('File cache write failed', name: 'catalogue', error: error);
      // The catalogue remains readable even if the cache cannot be written.
      try {
        await _prefs.setString(_key, jsonEncode(rows));
      } catch (cacheError) {
        developer.log(
          'Preferences cache write failed',
          name: 'catalogue',
          error: cacheError,
        );
      }
    }
  }

  Future<List<Map<String, dynamic>>> _cachedRows() async {
    try {
      final file = await _cacheFile();
      if (await file.exists()) {
        final body = jsonDecode(await file.readAsString());
        if (body is Map) {
          final rows = _rows(body['results']);
          final timestamp = body['updatedAt'];
          if (timestamp is String) _updatedAt = DateTime.tryParse(timestamp);
          return rows;
        }
      }
    } catch (error) {
      developer.log('File cache read failed', name: 'catalogue', error: error);
      // Fall back to the preferences cache created by older versions.
    }
    try {
      final raw = await _prefs.getString(_key);
      return raw == null ? [] : _rows(jsonDecode(raw));
    } catch (error) {
      developer.log(
        'Preferences cache read failed',
        name: 'catalogue',
        error: error,
      );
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
