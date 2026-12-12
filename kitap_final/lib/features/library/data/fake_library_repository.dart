import '../../../core/storage/account_scope.dart';
import '../../../core/storage/account_cloud_store.dart';

import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../catalogue/domain/book.dart';
import '../domain/library_entry.dart';
import '../domain/library_repository.dart';

abstract interface class LibraryLocalStore {
  Future<String?> read();
  Future<void> write(String value);
  Future<double?> readerProgress(int ebookId);
}

class PreferencesLibraryStore implements LibraryLocalStore {
  PreferencesLibraryStore(this.preferences);
  final SharedPreferencesAsync preferences;
  static String get key => AccountScope.key(AccountCloudStore.libraryKey);
  final String _localKey = key;
  final String _prefix = AccountScope.key('');
  final AccountCloudStore? _cloud = AccountCloudStore.current();

  @override
  Future<String?> read() => preferences.getString(_localKey);
  @override
  Future<void> write(String value) async {
    await preferences.setString(_localKey, value);
    await _cloud?.write(AccountCloudStore.libraryKey, value);
  }

  @override
  Future<double?> readerProgress(int ebookId) => preferences.getDouble(
    '${_prefix}reader.gutenberg.$ebookId.chapters.v2.progress',
  );
}

class FakeLibraryRepository implements LibraryRepository {
  FakeLibraryRepository({LibraryLocalStore? store})
    : _store = store ?? PreferencesLibraryStore(SharedPreferencesAsync());
  final LibraryLocalStore _store;

  Future<List<Map<String, dynamic>>> _read() async {
    final raw = await _store.read();
    if (raw == null) return [];
    final decoded = jsonDecode(raw);
    if (decoded is! List) throw const FormatException('Invalid library');
    return decoded
        .map((value) => Map<String, dynamic>.from(value as Map))
        .toList();
  }

  Future<void> _write(List<Map<String, dynamic>> rows) =>
      _store.write(jsonEncode(rows));

  Map<String, dynamic> _encode(LibraryEntry entry) {
    final book = entry.book;
    return {
      'id': book.id,
      'title': book.title,
      'author': book.author,
      'pages': book.pages,
      'coverId': book.coverId,
      'year': book.year,
      'isbn': book.isbn,
      'gutenbergId': book.gutenbergId,
      'genre': book.genre,
      'pagesRead': entry.pagesRead,
    };
  }

  LibraryEntry _decode(Map<String, dynamic> row) {
    final book = Book(
      id: row['id'] as String,
      title: row['title'] as String,
      author: row['author'] as String,
      pages: row['pages'] as int,
      coverId: row['coverId'] as int?,
      year: row['year'] as int?,
      isbn: row['isbn'] as String?,
      gutenbergId: row['gutenbergId'] as int?,
      genre: row['genre'] as String? ?? 'Other books',
    );
    return LibraryEntry(book: book, pagesRead: row['pagesRead'] as int);
  }

  // Import a changed reader position, including after an unexpected app exit.
  // Remember the last imported fraction so manual edits are not overwritten
  // unless the reader actually changes its saved position.
  Future<void> _refresh(List<Map<String, dynamic>> rows) async {
    var changed = false;
    for (final row in rows) {
      final id = row['gutenbergId'] as int?;
      final pages = row['pages'] as int;
      if (id == null || pages <= 0) continue;
      final stored = await _store.readerProgress(id);
      if (stored == null || !stored.isFinite) continue;
      final progress = stored.clamp(0.0, 1.0).toDouble();
      if (row['lastReaderProgress'] == progress) continue;
      row['lastReaderProgress'] = progress;
      row['pagesRead'] = progress >= 1
          ? pages
          : (progress * pages)
                .ceil()
                .clamp(0, pages > 1 ? pages - 1 : 1)
                .toInt();
      changed = true;
    }
    if (changed) await _write(rows);
  }

  @override
  Future<List<LibraryEntry>> getEntries() async {
    final rows = await _read();
    await _refresh(rows);
    return List.unmodifiable(rows.map(_decode));
  }

  @override
  Future<void> addEntry(LibraryEntry entry) async {
    final rows = await _read();
    if (rows.any((row) => row['id'] == entry.book.id)) return;
    rows.add(_encode(entry));
    await _write(rows);
  }

  @override
  Future<void> updateEntry(LibraryEntry entry) async {
    final rows = await _read();
    await _refresh(rows);
    final index = rows.indexWhere((row) => row['id'] == entry.book.id);
    if (index < 0) return;
    rows[index]['pagesRead'] = entry.pagesRead;
    await _write(rows);
  }

  @override
  Future<void> deleteEntry(String bookId) async {
    final rows = await _read();
    rows.removeWhere((row) => row['id'] == bookId);
    await _write(rows);
  }
}
