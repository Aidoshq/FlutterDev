import 'dart:async';
import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/api/api_client.dart';
import '../../../core/env.dart';

class SessionUser {
  SessionUser({required this.uid, required this.email, required this.token});
  final String uid, email, token;
  String? displayName;

  factory SessionUser.fromJson(Map<String, dynamic> data) => SessionUser(
    uid: data['uid'] as String,
    email: data['email'] as String,
    token: data['token'] as String,
  )..displayName = data['name'] as String?;

  Map<String, dynamic> toJson() => {
    'uid': uid,
    'email': email,
    'token': token,
    'name': displayName,
  };

  Future<void> updateDisplayName(String name) async {
    displayName = name;
    await SessionRepository.instance.persist(this);
  }
}

class SessionResult {
  const SessionResult(this.user);
  final SessionUser user;
}

class SessionRepository {
  SessionRepository._();
  static final instance = SessionRepository._();
  final _storage = const FlutterSecureStorage();
  final _prefs = SharedPreferencesAsync();
  final _events = StreamController<SessionUser?>.broadcast();
  static String get _key => 'kitap.session.${Env.name}';
  SessionUser? currentUser;

  String _fakeUid(String email) =>
      'fake-${base64Url.encode(utf8.encode(email))}';
  String _identityKey(String uid) => 'kitap.fake.identity.$uid';

  Future<String?> _existingFakeName(String uid) async {
    final saved = await _prefs.getString(_identityKey(uid));
    if (saved != null) return saved;

    // Recover accounts created before the identity registry was added.
    // Preserve the exact UID and namespace used by the old application.
    final owner = await _prefs.getString('kitap.firstAccountUid');
    final prefix = owner == uid ? '' : 'account.$uid.';
    final legacy = await SharedPreferences.getInstance();
    await legacy.reload();
    final profile = legacy.getString('${prefix}kitap.profile.v1');
    if (profile != null) {
      var name = '';
      try {
        final value = jsonDecode(profile);
        if (value is Map && value['name'] is String) {
          name = value['name'] as String;
        }
      } on FormatException {
        // A damaged profile still belongs to the existing account.
      }
      await _prefs.setString(_identityKey(uid), name);
      return name;
    }
    final all = await _prefs.getAll();
    if (all.containsKey('${prefix}kitap.library.v1') ||
        all.keys.any((key) => key.startsWith('${prefix}reader.gutenberg.'))) {
      await _prefs.setString(_identityKey(uid), '');
      return '';
    }
    return null;
  }

  Future<void> init() async {
    ApiClient.onUnauthorized = (token) async {
      if (currentUser?.token == token) await signOut();
    };
    final raw = await _storage.read(key: _key);
    if (raw != null) {
      final user = SessionUser.fromJson(
        Map<String, dynamic>.from(jsonDecode(raw) as Map),
      );
      currentUser = user;
      if (Env.useFakes) {
        final name = await _existingFakeName(user.uid);
        user.displayName ??= name;
        await persist(user);
      }
    }
  }

  Stream<SessionUser?> authStateChanges() async* {
    yield currentUser;
    yield* _events.stream;
  }

  Future<void> persist(SessionUser user) async {
    if (Env.useFakes) {
      final key = _identityKey(user.uid);
      final name = user.displayName ?? await _prefs.getString(key) ?? '';
      await _prefs.setString(key, name);
    }
    await _storage.write(key: _key, value: jsonEncode(user.toJson()));
  }

  Future<SessionResult> _login(
    String email,
    String password, {
    required bool register,
  }) async {
    final normalized = email.trim().toLowerCase();
    if (!normalized.contains('@') || password.length < 6) {
      throw const ApiException(
        'invalid-credential',
        'Use a demo email and at least 6 characters.',
      );
    }
    // Demo authentication only. Real passwords are neither checked nor stored.
    final SessionUser user;
    if (Env.useFakes) {
      final uid = _fakeUid(normalized);
      final existingName = await _existingFakeName(uid);
      if (register && existingName != null) {
        throw const ApiException(
          'email-already-in-use',
          'Account already exists.',
        );
      }
      // Keep the documented demonstration account available on a clean install.
      if (!register &&
          existingName == null &&
          normalized != 'reader@kitap.test') {
        throw const ApiException('user-not-found', 'Create an account first.');
      }
      user = SessionUser(uid: uid, email: normalized, token: uid)
        ..displayName = existingName;
    } else {
      final data = await ApiClient.request(
        'POST',
        '/session',
        body: {'email': normalized},
      );
      user = SessionUser.fromJson(Map<String, dynamic>.from(data as Map));
    }
    await persist(user);
    currentUser = user;
    _events.add(user);
    return SessionResult(user);
  }

  Future<SessionResult> createUserWithEmailAndPassword({
    required String email,
    required String password,
  }) => _login(email, password, register: true);

  Future<SessionResult> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) => _login(email, password, register: false);

  Future<void> signOut() async {
    // Delete the active session, not the saved identity or account data.
    await _storage.delete(key: _key);
    currentUser = null;
    _events.add(null);
  }
}
