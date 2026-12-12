import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'account_scope.dart';

/// Mirrors private account data to Firestore. Preferences remain the local
/// source for the existing screens and offline reader.
class AccountCloudStore {
  AccountCloudStore._(this.uid, this._prefix);

  final String uid;
  final String _prefix;
  final _prefs = SharedPreferencesAsync();
  static const profileKey = 'kitap.profile.v1';
  static const libraryKey = 'kitap.library.v1';
  static final _readerKey = RegExp(
    r'^reader\.gutenberg\.[0-9]+\.chapters\.v2\.(position|progress|marks|highlights\.v1)$',
  );

  static AccountCloudStore? current() {
    if (Firebase.apps.isEmpty) return null;
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || AccountScope.uid != user.uid) return null;
    return AccountCloudStore._(user.uid, AccountScope.key(''));
  }

  bool get _active =>
      FirebaseAuth.instance.currentUser?.uid == uid && AccountScope.uid == uid;

  CollectionReference<Map<String, dynamic>> get _items => FirebaseFirestore
      .instance
      .collection('users')
      .doc(uid)
      .collection('kitap_data');

  bool _allowed(String key) =>
      key == profileKey || key == libraryKey || _readerKey.hasMatch(key);

  bool _valid(String key, Object? value) {
    if (key.endsWith('.position')) return value is int && value >= 0;
    if (key.endsWith('.progress')) {
      return value is num && value.isFinite && value >= 0 && value <= 1;
    }
    return value is String;
  }

  String _pendingKey(String key) => 'kitap.cloud.pending.$uid.$key';

  Future<void> _send(String key, String encoded, String token) async {
    if (!_active) return;
    try {
      await _items.doc(key).set({'value': encoded});
      if (await _prefs.getString(_pendingKey(key)) == token) {
        await _prefs.remove(_pendingKey(key));
      }
    } catch (error) {
      debugPrint('Kitap cloud sync failed for $key: $error');
      rethrow;
    }
  }

  /// Android Firestore queues offline writes. Keep a per-key retry marker too.
  Future<void> write(String key, Object value) async {
    if (!_active || !_allowed(key) || !_valid(key, value)) return;
    final encoded = jsonEncode(value);
    if (utf8.encode(encoded).length > 800000) {
      throw StateError('Cloud data is too large');
    }
    final token = jsonEncode([DateTime.now().microsecondsSinceEpoch, encoded]);
    await _prefs.setString(_pendingKey(key), token);
    await _send(
      key,
      encoded,
      token,
    ).timeout(const Duration(milliseconds: 1200), onTimeout: () {});
  }

  Future<void> _apply(
    String key,
    Object value,
    SharedPreferences legacy,
  ) async {
    if (!_active) return;
    final localKey = '$_prefix$key';
    if (key == profileKey) {
      if (!await legacy.setString(localKey, value as String)) {
        throw StateError('Could not cache profile');
      }
    } else if (value is String) {
      await _prefs.setString(localKey, value);
    } else if (key.endsWith('.position') && value is int) {
      await _prefs.setInt(localKey, value);
    } else if (value is num) {
      await _prefs.setDouble(localKey, value.toDouble());
    }
  }

  /// Restore once before the account's screens and repositories are mounted.
  /// Existing server values win except when a local write is still pending.
  Future<void> restore() async {
    if (!_active) return;
    final legacy = await SharedPreferences.getInstance();
    final all = await _prefs.getAll();
    final local = <String, Object>{};
    for (final entry in all.entries) {
      if (!entry.key.startsWith(_prefix)) continue;
      final key = entry.key.substring(_prefix.length);
      final Object? value = entry.value;
      if (_allowed(key) && value != null && _valid(key, value)) {
        local[key] = value;
      }
    }
    final profile = legacy.getString('$_prefix$profileKey');
    if (profile != null) local[profileKey] = profile;

    final pending = <String, String>{};
    for (final key in local.keys) {
      final token = all[_pendingKey(key)];
      if (token is String) pending[key] = token;
    }

    QuerySnapshot<Map<String, dynamic>>? snapshot;
    try {
      snapshot = await _items.get().timeout(const Duration(seconds: 5));
    } on TimeoutException {
      // No network: keep local data, and retry pending writes below.
    } on FirebaseException catch (error) {
      if (error.code != 'unavailable' && error.code != 'deadline-exceeded') {
        rethrow;
      }
    }
    if (!_active) return;

    final remoteKeys = <String>{};
    if (snapshot != null) {
      for (final doc in snapshot.docs) {
        final key = doc.id;
        if (!_allowed(key)) continue;
        remoteKeys.add(key);
        if (pending.containsKey(key)) continue;
        if (snapshot.metadata.isFromCache && local.containsKey(key)) continue;
        final raw = doc.data()['value'];
        if (raw is! String) continue;
        final value = jsonDecode(raw);
        if (_valid(key, value) && value != null) {
          await _apply(key, value, legacy);
        }
      }
    }

    // An old device can upload its existing data on the first online login.
    // Never assume a missing cached document is missing on the server.
    final confirmed = snapshot != null && !snapshot.metadata.isFromCache;
    final writes = <Future<void>>[];
    for (final entry in local.entries) {
      if (!_active) break;
      if (pending.containsKey(entry.key) ||
          (confirmed && !remoteKeys.contains(entry.key))) {
        writes.add(write(entry.key, entry.value));
      }
    }
    await Future.wait(writes);
  }
}
