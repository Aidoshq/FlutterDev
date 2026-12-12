import '../../../core/storage/account_scope.dart';
import '../../../core/env.dart';
import '../../../core/storage/account_cloud_store.dart';

import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

import '../../catalogue/data/gutendex_book_repository.dart';

import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../domain/reader_journal.dart';
import '../domain/reader_highlight.dart';
import '../domain/reader_repository.dart';

class AssetReaderRepository
    implements ReaderRepository, ReaderJournal, ReaderHighlightStore {
  AssetReaderRepository(this.preferences, {this.ebookId})
    : _key = AccountScope.key(
        'reader.gutenberg.${ebookId ?? 1342}.chapters.v2',
      ),
      _cloud = AccountCloudStore.current();
  final SharedPreferencesAsync preferences;
  final int? ebookId;
  String get asset => ebookId == null
      ? 'assets/books/pride_and_prejudice.txt'
      : 'assets/books/pg$ebookId.txt';
  // The chapter-based page map differs from the old flat pagination.
  final String _key;
  final AccountCloudStore? _cloud;
  String get _cloudKey => 'reader.gutenberg.${ebookId ?? 1342}.chapters.v2';

  Future<void> _saveValue(String field, Object value) async {
    final key = '$_key.$field';
    if (value is int) {
      await preferences.setInt(key, value);
    } else if (value is double) {
      await preferences.setDouble(key, value);
    } else if (value is String) {
      await preferences.setString(key, value);
    }
    await _cloud?.write('$_cloudKey.$field', value);
  }

  @override
  Future<String> loadText() async {
    final id = ebookId ?? 1342;
    const bundled = {1342, 11, 84, 174, 1260, 98};
    if (bundled.contains(id)) return rootBundle.loadString(asset);

    final directory = await getApplicationSupportDirectory();
    final folder = Directory('${directory.path}/kitap_books');
    await folder.create(recursive: true);
    final file = File('${folder.path}/pg$id.txt');
    if (await file.exists()) {
      final text = await file.readAsString();
      if (text.trim().isNotEmpty) return text;
    }

    if (Env.useFakes) {
      throw StateError('Book is not downloaded');
    }
    final metadataUri = await GutendexBookRepository.textUriFor(id);
    final urls = <Uri>{
      ?metadataUri,
      Uri.https('www.gutenberg.org', '/ebooks/$id.txt.utf-8'),
      Uri.https('www.gutenberg.org', '/cache/epub/$id/pg$id.txt'),
    };
    for (final uri in urls) {
      try {
        final response = await http
            .get(uri)
            .timeout(const Duration(seconds: 20));
        if (response.statusCode != 200) continue;
        final type = response.headers['content-type'] ?? '';
        if (type.contains('text/html') || type.contains('zip')) continue;
        final text = utf8.decode(response.bodyBytes);
        if (text.trim().isEmpty || !text.toLowerCase().contains('gutenberg')) {
          continue;
        }
        final temp = File('${file.path}.tmp');
        await temp.writeAsString(text, flush: true);
        await temp.rename(file.path);
        return text;
      } catch (_) {
        // Try the next supported Gutenberg text URL.
      }
    }
    throw StateError('Could not download this book. Connect and retry.');
  }

  @override
  Future<int> loadBookmark() async =>
      await preferences.getInt('$_key.position') ?? 0;
  @override
  Future<void> saveBookmark(int page) => _saveValue('position', page);
  @override
  Future<double> loadProgress() async =>
      await preferences.getDouble('$_key.progress') ?? 0;
  @override
  Future<void> saveProgress(double progress) =>
      _saveValue('progress', progress);
  @override
  Future<List<ReaderMark>> loadMarks() async {
    final raw = await preferences.getString('$_key.marks');
    if (raw == null) return [];
    final value = jsonDecode(raw);
    if (value is! List) return [];
    return value.map(ReaderMark.fromJson).whereType<ReaderMark>().toList();
  }

  @override
  Future<void> saveMarks(List<ReaderMark> marks) => _saveValue(
    'marks',
    jsonEncode(marks.map((mark) => mark.toJson()).toList()),
  );

  @override
  Future<List<ReaderHighlight>> loadHighlights() async {
    final raw = await preferences.getString('$_key.highlights.v1');
    if (raw == null) return [];
    final value = jsonDecode(raw);
    if (value is! List) return [];
    return value
        .map(ReaderHighlight.fromJson)
        .whereType<ReaderHighlight>()
        .toList();
  }

  @override
  Future<void> saveHighlights(List<ReaderHighlight> highlights) => _saveValue(
    'highlights.v1',
    jsonEncode(highlights.map((item) => item.toJson()).toList()),
  );
}
