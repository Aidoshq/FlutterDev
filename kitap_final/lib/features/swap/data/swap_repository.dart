import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/api/api_client.dart';
import '../../../core/env.dart';
import '../../account/data/session_repository.dart';

typedef SwapRow = Map<String, dynamic>;

class SwapRepository {
  static String? get uid => SessionRepository.instance.currentUser?.uid;
  static String get _token =>
      SessionRepository.instance.currentUser?.token ?? '';
  static final _prefs = SharedPreferencesAsync();
  static int _next = 0;
  static String _id() => '${DateTime.now().microsecondsSinceEpoch}-${_next++}';
  static bool isMine(Map<String, String> row) =>
      uid != null && row['ownerId'] == uid;
  static Future<List<SwapRow>> _read(String key) async {
    final raw = await _prefs.getString('kitap.fake.swap.$key');
    if (raw == null) {
      return key == 'listings'
          ? [
              {
                'id': 'demo-book',
                'ownerId': 'demo-reader',
                'ownerName': 'Demo Reader',
                'title': 'Jane Eyre',
                'author': 'Charlotte Brontë',
                'condition': 'Good',
                'city': 'Almaty',
                'wanted': 'Alice in Wonderland',
                'createdAt': 0,
              },
            ]
          : [];
    }
    return (jsonDecode(raw) as List)
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
  }

  static Future<void> _write(String key, List<SwapRow> rows) =>
      _prefs.setString('kitap.fake.swap.$key', jsonEncode(rows));
  static Future<List<SwapRow>> _get(String path) async {
    final raw = await ApiClient.request('GET', path, token: _token);
    return (raw as List)
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
  }

  static Stream<List<T>> _poll<T>(Future<List<T>> Function() load) async* {
    while (true) {
      yield await load();
      await Future<void>.delayed(const Duration(seconds: 2));
    }
  }

  static Stream<List<Map<String, String>>> watch() => _poll(() async {
    final rows = Env.useFakes
        ? await _read('listings')
        : await _get('/listings');
    return rows
        .map(
          (row) => <String, String>{
            for (final key in [
              'id',
              'ownerId',
              'ownerName',
              'title',
              'author',
              'condition',
              'city',
              'wanted',
            ])
              key: row[key]?.toString() ?? '',
          },
        )
        .toList();
  });
  static Future<void> save(
    Map<String, String> row,
    String name, {
    Map<String, String>? existing,
  }) async {
    final data = <String, dynamic>{
      'ownerName': name,
      for (final field in ['title', 'author', 'condition', 'city', 'wanted'])
        field: row[field] ?? '',
    };
    if (existing != null && !isMine(existing)) {
      throw StateError('Not your listing');
    }
    if (!Env.useFakes) {
      await ApiClient.request(
        existing == null ? 'POST' : 'PUT',
        existing == null ? '/listings' : '/listings/${existing['id']}',
        token: _token,
        body: data,
      );
      return;
    }
    final rows = await _read('listings');
    if (existing == null) {
      rows.insert(0, {
        ...data,
        'id': _id(),
        'ownerId': uid,
        'createdAt': DateTime.now().millisecondsSinceEpoch,
      });
    } else {
      final index = rows.indexWhere(
        (r) => r['id'] == existing['id'] && r['ownerId'] == uid,
      );
      if (index < 0) throw StateError('Listing not found');
      rows[index] = {...rows[index], ...data};
    }
    await _write('listings', rows);
  }

  static Future<void> remove(Map<String, String> row) async {
    if (!isMine(row)) throw StateError('Not your listing');
    if (!Env.useFakes) {
      await ApiClient.request(
        'DELETE',
        '/listings/${row['id']}',
        token: _token,
      );
      return;
    }
    final rows = await _read('listings');
    rows.removeWhere((r) => r['id'] == row['id'] && r['ownerId'] == uid);
    await _write('listings', rows);
  }

  static Future<String> open(Map<String, String> entry, String name) async {
    if (entry['ownerId'] == uid) throw StateError('Own listing');
    if (!Env.useFakes) {
      final result = await ApiClient.request(
        'POST',
        '/chats',
        token: _token,
        body: {'listingId': entry['id'], 'requesterName': name},
      );
      return (result as Map)['id'] as String;
    }
    final rows = await _read('chats');
    final id = '${entry['id']}_$uid';
    if (!rows.any((r) => r['id'] == id)) {
      rows.add({
        'id': id,
        'bookTitle': entry['title'],
        'ownerId': entry['ownerId'],
        'ownerName': entry['ownerName'],
        'requesterId': uid,
        'requesterName': name,
        'lastMessage': '',
        'updatedAt': 0,
      });
      await _write('chats', rows);
    }
    return id;
  }

  static Stream<List<SwapRow>> watchChats(String userId) => _poll(() async {
    final rows = Env.useFakes ? await _read('chats') : await _get('/chats');
    return rows
        .where((r) => r['ownerId'] == userId || r['requesterId'] == userId)
        .toList();
  });
  static Stream<List<SwapRow>> watchMessages(String chatId) => _poll(() async {
    final rows = Env.useFakes
        ? await _read('messages.$chatId')
        : await _get('/chats/$chatId/messages');
    return rows.take(100).toList();
  });
  static Future<void> send(String chatId, String text, String userId) async {
    if (uid != userId || text.trim().isEmpty || text.length > 1000) {
      throw StateError('Invalid message');
    }
    if (!Env.useFakes) {
      await ApiClient.request(
        'POST',
        '/chats/$chatId/messages',
        token: _token,
        body: {'text': text},
      );
      return;
    }
    final chats = await _read('chats');
    final chat = chats.firstWhere(
      (r) =>
          r['id'] == chatId && (r['ownerId'] == uid || r['requesterId'] == uid),
    );
    final time = DateTime.now().millisecondsSinceEpoch;
    final rows = await _read('messages.$chatId');
    rows.insert(0, {
      'id': _id(),
      'senderId': uid,
      'text': text,
      'createdAt': time,
    });
    await _write('messages.$chatId', rows);
    chat['lastMessage'] = text;
    chat['updatedAt'] = time;
    await _write('chats', chats);
  }
}
