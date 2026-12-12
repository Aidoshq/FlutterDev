import '../../../core/storage/account_scope.dart';

import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../account/presentation/profile_screen.dart';

import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/theme/app_theme.dart';

const _ink = Color(0xFF151713);
const _lavender = Color(0xFFDCD8ED);

class _SwapStore {
  static final revision = ValueNotifier<int>(0);
  static String get _noticeKey => AccountScope.key('kitap.swap.notices.v1');

  static Future<List<Map<String, String>>> _read(String key) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(key);
    if (raw == null) return [];
    return (jsonDecode(raw) as List)
        .map((e) => Map<String, String>.from(e as Map))
        .toList();
  }

  static Future<void> _write(String key, List<Map<String, String>> rows) async {
    final prefs = await SharedPreferences.getInstance();
    if (!await prefs.setString(key, jsonEncode(rows))) {
      throw StateError('Could not save data');
    }
    revision.value++;
  }

  static Future<List<Map<String, String>>> notices() => _read(_noticeKey);
  static Future<void> notify(String title, String body) async {
    final rows = await notices();
    rows.insert(0, {'title': title, 'body': body, 'read': 'false'});
    await _write(_noticeKey, rows);
  }

  static Future<void> markRead() async {
    final rows = await notices();
    for (final row in rows) {
      row['read'] = 'true';
    }
    await _write(_noticeKey, rows);
  }
}

class _SwapRepository {
  static CollectionReference<Map<String, dynamic>> get _collection =>
      FirebaseFirestore.instance.collection('swap_listings');

  static String? get uid => FirebaseAuth.instance.currentUser?.uid;

  static bool isMine(Map<String, String> row) =>
      uid != null && row['ownerId'] == uid;

  static Stream<List<Map<String, String>>> watch() => _collection
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map(
        (snapshot) => snapshot.docs.map((doc) {
          final data = doc.data();
          return <String, String>{
            'id': doc.id,
            for (final field in [
              'ownerId',
              'ownerName',
              'title',
              'author',
              'condition',
              'city',
              'wanted',
            ])
              field: data[field] as String? ?? '',
          };
        }).toList(),
      );

  static Future<void> save(
    Map<String, String> row,
    LocalProfile profile, {
    Map<String, String>? existing,
  }) async {
    final userId = uid;
    if (userId == null) throw StateError('Sign in first');
    final data = <String, dynamic>{
      'ownerName': profile.displayName,
      for (final field in ['title', 'author', 'condition', 'city', 'wanted'])
        field: row[field] ?? '',
    };
    if (existing == null) {
      await _collection.add({
        ...data,
        'ownerId': userId,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } else {
      if (!isMine(existing)) throw StateError('Not your listing');
      await _collection.doc(existing['id']!).update(data);
    }
  }

  static Future<void> remove(Map<String, String> row) async {
    if (!isMine(row)) throw StateError('Not your listing');
    await _collection.doc(row['id']!).delete();
  }
}

class HomeNotificationsButton extends StatelessWidget {
  const HomeNotificationsButton({super.key});

  @override
  Widget build(BuildContext context) {
    final foreground = Theme.of(context).colorScheme.onSurface;
    return ValueListenableBuilder<int>(
      valueListenable: _SwapStore.revision,
      builder: (context, _, child) => FutureBuilder<List<Map<String, String>>>(
        future: _SwapStore.notices(),
        builder: (context, snapshot) {
          final unread = (snapshot.data ?? [])
              .where((n) => n['read'] == 'false')
              .length;
          return IconButton(
            tooltip: 'Notifications',
            style: IconButton.styleFrom(
              backgroundColor: foreground.withValues(alpha: .07),
              foregroundColor: foreground,
            ),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const _NotificationsScreen(),
              ),
            ),
            icon: Badge(
              isLabelVisible: unread > 0,
              label: Text('$unread'),
              child: const Icon(Icons.notifications_none_rounded),
            ),
          );
        },
      ),
    );
  }
}

class HomeSwapBanner extends StatelessWidget {
  const HomeSwapBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _lavender,
        borderRadius: BorderRadius.circular(24),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final artworkWidth = (constraints.maxWidth * .30)
              .clamp(56.0, 104.0)
              .toDouble();
          final artwork = SizedBox(
            width: artworkWidth,
            height: 108,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: SizedBox(
                width: 108,
                height: 108,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: const [
                    Positioned(
                      left: 13,
                      top: 14,
                      child: _MiniBook(
                        color: Color(0xFF655475),
                        angle: -.20,
                        title: 'Jane\nEyre',
                      ),
                    ),
                    Positioned(
                      left: 47,
                      top: 21,
                      child: _MiniBook(
                        color: Color(0xFF526D4C),
                        angle: .17,
                        title: 'Classic\nstories',
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
          final content = Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Give books a second life.',
                style: TextStyle(
                  color: _ink,
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Swap your physical books for something new.',
                style: TextStyle(
                  color: Color(0xFF575267),
                  fontSize: 13,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 12),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: _ink,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  minimumSize: const Size(0, 44),
                ),
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => const _SwapScreen()),
                ),
                child: const FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Text(
                        'Swap books',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      SizedBox(width: 8),
                      Icon(Icons.arrow_forward_rounded, size: 17),
                    ],
                  ),
                ),
              ),
            ],
          );
          if (constraints.maxWidth < 210 ||
              MediaQuery.textScalerOf(context).scale(14) > 23) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                content,
                const SizedBox(height: 8),
                Center(child: artwork),
              ],
            );
          }
          return Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(child: content),
              const SizedBox(width: 12),
              artwork,
            ],
          );
        },
      ),
    );
  }
}

class _MiniBook extends StatelessWidget {
  const _MiniBook({
    required this.color,
    required this.angle,
    required this.title,
  });
  final Color color;
  final double angle;
  final String title;
  @override
  Widget build(BuildContext context) => Transform.rotate(
    angle: angle,
    child: Container(
      width: 44,
      height: 70,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Container(
        decoration: BoxDecoration(border: Border.all(color: Colors.white38)),
        alignment: Alignment.center,
        child: Text(
          title,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontFamily: 'serif',
            fontSize: 9,
            color: Colors.white,
          ),
        ),
      ),
    ),
  );
}

AppBar _bar(BuildContext context, String title) => AppBar(
  centerTitle: true,
  backgroundColor: Theme.of(context).scaffoldBackgroundColor,
  surfaceTintColor: Colors.transparent,
  leading: IconButton(
    tooltip: 'Back',
    onPressed: () => Navigator.maybePop(context),
    icon: const Icon(Icons.chevron_left_rounded),
  ),
  title: Text(
    title,
    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
  ),
);

class _NotificationsScreen extends StatefulWidget {
  const _NotificationsScreen();
  @override
  State<_NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<_NotificationsScreen> {
  late Future<List<Map<String, String>>> _items = _SwapStore.notices();
  bool _busy = false;
  Future<void> _markRead() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await _SwapStore.markRead();
      if (mounted) setState(() => _items = _SwapStore.notices());
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not update notifications.')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: _bar(context, 'Notifications'),
    body: SafeArea(
      child: FutureBuilder<List<Map<String, String>>>(
        future: _items,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: TextButton(
                onPressed: () => setState(() => _items = _SwapStore.notices()),
                child: const Text('Retry'),
              ),
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final rows = snapshot.data!;
          if (rows.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.notifications_none_rounded, size: 52),
                    SizedBox(height: 16),
                    Text('You’re all caught up.'),
                    Text(
                      'Book swap updates will appear here.',
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            );
          }
          return ListView(
            padding: const EdgeInsets.all(24),
            children: [
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: _busy ? null : _markRead,
                  child: const Text('Mark all as read'),
                ),
              ),
              for (final row in rows)
                Card(
                  elevation: 0,
                  child: ListTile(
                    leading: Icon(
                      row['read'] == 'false'
                          ? Icons.notifications_active_outlined
                          : Icons.notifications_none_rounded,
                    ),
                    title: Text(row['title'] ?? ''),
                    subtitle: Text(row['body'] ?? ''),
                  ),
                ),
            ],
          );
        },
      ),
    ),
  );
}

class _SwapScreen extends StatefulWidget {
  const _SwapScreen();
  @override
  State<_SwapScreen> createState() => _SwapScreenState();
}

class _SwapScreenState extends State<_SwapScreen> {
  late Stream<List<Map<String, String>>> _items = _SwapRepository.watch();
  bool _busy = false;

  void _error(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _edit([Map<String, String>? existing]) async {
    if (_busy || (existing != null && !_SwapRepository.isMine(existing))) {
      return;
    }
    try {
      var profile = await LocalProfileStore.load();
      if (!mounted) return;
      if (!profile.isComplete) {
        await Navigator.of(context).push<bool>(
          MaterialPageRoute<bool>(builder: (_) => const ProfileScreen()),
        );
        if (!mounted) return;
        profile = await LocalProfileStore.load();
        if (!mounted || !profile.isComplete) return;
      }
      final value = await Navigator.of(context).push<Map<String, String>>(
        MaterialPageRoute(
          builder: (_) =>
              _ListingEditor(existing: existing, defaultCity: profile.city),
        ),
      );
      if (!mounted || value == null) return;
      await _save(
        () => _SwapRepository.save(value, profile, existing: existing),
        existing == null ? 'Listing created' : 'Listing updated',
        value['title'] ?? '',
      );
    } catch (_) {
      _error('Could not load your profile. Try again.');
    }
  }

  Future<void> _openChat(Map<String, String> entry) async {
    if (_busy || _SwapRepository.isMine(entry)) return;
    setState(() => _busy = true);
    try {
      final chatId = await _ChatRepository.open(entry);
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => _SwapChatScreen(
            chatId: chatId,
            otherName: entry['ownerName'] ?? 'Reader',
            bookTitle: entry['title'] ?? 'Book swap',
          ),
        ),
      );
    } on FirebaseException catch (e) {
      _error('Could not open chat: ${e.code}');
    } catch (_) {
      _error('Could not open chat. Check your connection or listing.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _remove(Map<String, String> entry) async {
    if (_busy || !_SwapRepository.isMine(entry)) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('Remove listing?'),
        content: Text(entry['title'] ?? ''),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;
    await _save(
      () => _SwapRepository.remove(entry),
      'Listing removed',
      entry['title'] ?? '',
    );
  }

  Future<void> _save(
    Future<void> Function() action,
    String event,
    String title,
  ) async {
    if (_busy) return;
    setState(() => _busy = true);
    final uid = _SwapRepository.uid;
    try {
      await action();
      if (uid != null && uid == _SwapRepository.uid) {
        try {
          await _SwapStore.notify(event, title);
        } catch (_) {
          _error('Listing saved, but notification could not be saved.');
        }
      }
    } on FirebaseException catch (e) {
      _error('Could not save changes: ${e.code}');
    } catch (_) {
      _error('Could not save changes. Try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: _bar(context, 'kitap. / swap'),
    body: SafeArea(
      child: StreamBuilder<List<Map<String, String>>>(
        stream: _items,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: TextButton(
                onPressed: () =>
                    setState(() => _items = _SwapRepository.watch()),
                child: const Text('Retry'),
              ),
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final rows = snapshot.data!;
          return ListView(
            padding: const EdgeInsets.all(24),
            children: [
              const Text(
                'Give books a second life.',
                style: TextStyle(fontSize: 27, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 8),
              const Text(
                'Find a new home for the books you have already read.',
              ),
              const SizedBox(height: 14),
              const Text(
                'Community listings · Visible to signed-in readers',
                style: TextStyle(fontSize: 12),
              ),
              const SizedBox(height: 20),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: _ink,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.all(16),
                ),
                onPressed: _busy ? null : () => _edit(),
                icon: const Icon(Icons.add),
                label: const Text('List a book'),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const SwapChatsScreen(),
                  ),
                ),
                icon: const Icon(Icons.chat_bubble_outline_rounded),
                label: const Text('My swap chats'),
              ),
              if (_busy) const LinearProgressIndicator(),
              const SizedBox(height: 24),
              Text(
                'All listings · ${rows.length}',
                style: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 12),
              if (rows.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 28),
                  child: Center(child: Text('No books listed yet.')),
                ),
              for (final entry in rows)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Container(
                    padding: const EdgeInsets.all(15),
                    decoration: BoxDecoration(
                      color: AppTheme.mint,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _SwapOwnerLabel(entry: entry),
                        const SizedBox(height: 12),

                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                entry['title'] ?? '',
                                style: const TextStyle(
                                  color: _ink,
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            if (_SwapRepository.isMine(entry))
                              IconButton(
                                tooltip: 'Edit listing',
                                color: _ink,
                                onPressed: _busy ? null : () => _edit(entry),
                                icon: const Icon(Icons.edit_outlined),
                              ),
                            if (_SwapRepository.isMine(entry))
                              IconButton(
                                tooltip: 'Remove listing',
                                color: _ink,
                                onPressed: _busy ? null : () => _remove(entry),
                                icon: const Icon(Icons.delete_outline),
                              ),
                          ],
                        ),
                        Text(
                          entry['author'] ?? '',
                          style: const TextStyle(color: _ink),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '${entry['condition']} · ${entry['city']}',
                          style: const TextStyle(color: _ink),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Looking for: ${entry['wanted']}',
                          style: const TextStyle(color: _ink),
                        ),
                        if (!_SwapRepository.isMine(entry)) ...[
                          const SizedBox(height: 12),
                          SizedBox(
                            width: double.infinity,
                            child: FilledButton.icon(
                              style: FilledButton.styleFrom(
                                backgroundColor: _ink,
                                foregroundColor: Colors.white,
                              ),
                              onPressed: _busy ? null : () => _openChat(entry),
                              icon: const Icon(
                                Icons.chat_bubble_outline_rounded,
                              ),
                              label: const Text('Want to swap'),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    ),
  );
}

class _ListingEditor extends StatefulWidget {
  const _ListingEditor({this.existing, this.defaultCity = ''});
  final String defaultCity;
  final Map<String, String>? existing;
  @override
  State<_ListingEditor> createState() => _ListingEditorState();
}

class _ListingEditorState extends State<_ListingEditor> {
  final _form = GlobalKey<FormState>();
  static const _fields = {
    'title': 'Book title',
    'author': 'Author',
    'city': 'City',
    'wanted': 'Book you want in return',
  };
  late final _values = <String, String>{
    'city': widget.defaultCity,
    ...?(widget.existing),
  };
  late String _condition = widget.existing?['condition'] ?? 'Good';
  void _submit() {
    if (_form.currentState?.validate() != true) return;
    _form.currentState!.save();
    Navigator.pop(context, <String, String>{
      ..._values,
      'condition': _condition,
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: _bar(
      context,
      widget.existing == null ? 'List a book' : 'Edit listing',
    ),
    body: SafeArea(
      child: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            for (final field in _fields.entries)
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: TextFormField(
                  initialValue: _values[field.key],
                  maxLength: 120,
                  decoration: InputDecoration(
                    labelText: field.value,
                    border: const OutlineInputBorder(),
                    counterText: '',
                  ),
                  validator: (value) =>
                      (value ?? '').trim().isEmpty ? 'Required' : null,
                  onSaved: (value) => _values[field.key] = (value ?? '').trim(),
                ),
              ),
            const Text(
              'Book condition',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                for (final condition in ['Like new', 'Good', 'Used'])
                  ChoiceChip(
                    label: Text(condition),
                    selected: _condition == condition,
                    onSelected: (_) => setState(() => _condition = condition),
                  ),
              ],
            ),
            const SizedBox(height: 24),
            FilledButton(onPressed: _submit, child: const Text('Save listing')),
          ],
        ),
      ),
    ),
  );
}

class _SwapOwnerLabel extends StatelessWidget {
  const _SwapOwnerLabel({required this.entry});
  final Map<String, String> entry;

  @override
  Widget build(BuildContext context) {
    final name = entry['ownerName'] ?? 'Reader';
    final mine = _SwapRepository.isMine(entry);
    return Row(
      children: [
        ProfileAvatar(profile: LocalProfile(name: name), radius: 17),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            '$name wants to swap',
            style: const TextStyle(
              color: _ink,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        if (mine)
          const Text(
            'Your listing',
            style: TextStyle(color: _ink, fontSize: 11),
          ),
      ],
    );
  }
}

class _ChatRepository {
  static CollectionReference<Map<String, dynamic>> get chats =>
      FirebaseFirestore.instance.collection('swap_chats');

  static String get uid => FirebaseAuth.instance.currentUser!.uid;

  static Future<String> open(Map<String, String> entry) async {
    final requester = uid;
    final owner = entry['ownerId']!;
    final listingId = entry['id']!;
    if (requester == owner) throw StateError('This is your own listing');
    final profile = await LocalProfileStore.load();
    if (uid != requester) throw StateError('Account changed');
    final ref = chats.doc('${listingId}_$requester');
    await FirebaseFirestore.instance.runTransaction<void>((tx) async {
      final existing = await tx.get(ref);
      if (existing.exists) return;
      // Read the current listing, rather than relying on an old screen snapshot.
      final listing = await tx.get(_SwapRepository._collection.doc(listingId));
      final data = listing.data();
      if (data == null || data['ownerId'] != owner) {
        throw StateError('This listing is no longer available');
      }
      tx.set(ref, {
        'listingId': listingId,
        'bookTitle': data['title'],
        'ownerId': owner,
        'ownerName': data['ownerName'],
        'requesterId': requester,
        'requesterName': profile.displayName,
        'members': [owner, requester],
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
        'lastMessage': '',
      });
    });
    return ref.id;
  }

  static Stream<QuerySnapshot<Map<String, dynamic>>> watchChats(
    String userId,
  ) => chats.where('members', arrayContains: userId).snapshots();

  static Future<void> send(String chatId, String text, String userId) async {
    if (uid != userId) throw StateError('Account changed');
    final chat = chats.doc(chatId);
    final message = chat.collection('messages').doc();
    final batch = FirebaseFirestore.instance.batch();
    batch.set(message, {
      'senderId': userId,
      'text': text,
      'createdAt': FieldValue.serverTimestamp(),
    });
    batch.update(chat, {
      'lastMessage': text,
      'updatedAt': FieldValue.serverTimestamp(),
    });
    await batch.commit();
  }
}

String _otherName(Map<String, dynamic> data, String uid) =>
    (data[data['ownerId'] == uid ? 'requesterName' : 'ownerName'] as String?) ??
    'Reader';

String _chatDate(dynamic value) {
  if (value is! Timestamp) return '';
  final d = value.toDate().toLocal();
  return '${d.day.toString().padLeft(2, '0')}.${d.month.toString().padLeft(2, '0')} '
      '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
}

/// Place this next to the existing Library navigation item.
class SwapChatsNavItem extends StatelessWidget {
  const SwapChatsNavItem({super.key});

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.transparent,
    child: InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: () => Navigator.of(
        context,
      ).push(MaterialPageRoute<void>(builder: (_) => const SwapChatsScreen())),
      child: const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.chat_bubble_outline_rounded,
              color: Colors.white70,
              size: 23,
            ),
            SizedBox(height: 5),
            Text(
              'Chats',
              style: TextStyle(color: Colors.white70, fontSize: 11),
            ),
          ],
        ),
      ),
    ),
  );
}

class SwapChatsScreen extends StatefulWidget {
  const SwapChatsScreen({super.key});
  @override
  State<SwapChatsScreen> createState() => _SwapChatsScreenState();
}

class _SwapChatsScreenState extends State<SwapChatsScreen> {
  late final String? _uid = FirebaseAuth.instance.currentUser?.uid;
  late Stream<QuerySnapshot<Map<String, dynamic>>>? _stream = _uid == null
      ? null
      : _ChatRepository.watchChats(_uid);

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: _bar(context, 'kitap. / chats'),
    body: SafeArea(
      child: _uid == null
          ? const Center(child: Text('Sign in to see your chats.'))
          : StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: _stream,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(
                    child: TextButton(
                      onPressed: () => setState(
                        () => _stream = _ChatRepository.watchChats(_uid),
                      ),
                      child: const Text('Could not load chats. Retry'),
                    ),
                  );
                }
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final docs = snapshot.data!.docs.toList()
                  ..sort((a, b) {
                    final av = a.data()['updatedAt'];
                    final bv = b.data()['updatedAt'];
                    return (bv is Timestamp ? bv.millisecondsSinceEpoch : 0)
                        .compareTo(
                          av is Timestamp ? av.millisecondsSinceEpoch : 0,
                        );
                  });
                if (docs.isEmpty) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.chat_bubble_outline_rounded, size: 58),
                          SizedBox(height: 16),
                          Text(
                            'No conversations yet.',
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          SizedBox(height: 8),
                          Text(
                            'Find a book in Swap and tap Want to swap.',
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  );
                }
                return ListView.separated(
                  padding: const EdgeInsets.all(20),
                  itemCount: docs.length,
                  separatorBuilder: (context, index) =>
                      const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final doc = docs[index];
                    final data = doc.data();
                    final name = _otherName(data, _uid);
                    final last = data['lastMessage'] as String? ?? '';
                    return Card(
                      color: _lavender,
                      elevation: 0,
                      child: ListTile(
                        contentPadding: const EdgeInsets.all(14),
                        leading: ProfileAvatar(
                          profile: LocalProfile(name: name),
                          radius: 23,
                        ),
                        title: Text(
                          name,
                          style: const TextStyle(
                            color: _ink,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        subtitle: Text(
                          '${data['bookTitle'] ?? 'Book swap'}\n${last.isEmpty ? 'Start the conversation' : last}',
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: _ink),
                        ),
                        trailing: const Icon(
                          Icons.chevron_right_rounded,
                          color: _ink,
                        ),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => _SwapChatScreen(
                              chatId: doc.id,
                              otherName: name,
                              bookTitle:
                                  data['bookTitle'] as String? ?? 'Book swap',
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
    ),
  );
}

class _SwapChatScreen extends StatefulWidget {
  const _SwapChatScreen({
    required this.chatId,
    required this.otherName,
    required this.bookTitle,
  });
  final String chatId, otherName, bookTitle;
  @override
  State<_SwapChatScreen> createState() => _SwapChatScreenState();
}

class _SwapChatScreenState extends State<_SwapChatScreen> {
  final _controller = TextEditingController();
  late final _uid = _ChatRepository.uid;
  late final _messages = _ChatRepository.chats
      .doc(widget.chatId)
      .collection('messages')
      .orderBy('createdAt', descending: true)
      .limit(100)
      .snapshots();
  bool _sending = false;

  Future<void> _send() async {
    final text = _controller.text.trim();
    if (text.isEmpty || _sending) return;
    setState(() => _sending = true);
    try {
      await _ChatRepository.send(widget.chatId, text, _uid);
      if (mounted) _controller.clear();
    } on FirebaseException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Could not send: ${e.code}')));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not send. Try again.')),
        );
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: _bar(context, widget.otherName),
    body: SafeArea(
      child: Column(
        children: [
          Container(
            width: double.infinity,
            margin: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: _lavender,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Row(
              children: [
                const Icon(Icons.auto_stories_outlined, color: _ink),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Swapping: ${widget.bookTitle}',
                    style: const TextStyle(
                      color: _ink,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: _messages,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return const Center(
                    child: Text(
                      'Could not load messages. Reopen chat to retry.',
                    ),
                  );
                }
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final docs = snapshot.data!.docs;
                if (docs.isEmpty) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Text(
                        'Say hello! Discuss which books you want to exchange.',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  );
                }
                return ListView.builder(
                  reverse: true,
                  padding: const EdgeInsets.all(16),
                  itemCount: docs.length,
                  itemBuilder: (context, index) {
                    final data = docs[index].data();
                    final mine = data['senderId'] == _uid;
                    return Align(
                      alignment: mine
                          ? Alignment.centerRight
                          : Alignment.centerLeft,
                      child: Container(
                        constraints: BoxConstraints(
                          maxWidth: MediaQuery.sizeOf(context).width * .75,
                        ),
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: mine ? AppTheme.mint : _lavender,
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              data['text'] as String? ?? '',
                              style: const TextStyle(color: _ink, fontSize: 15),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              docs[index].metadata.hasPendingWrites
                                  ? 'Sending…'
                                  : _chatDate(data['createdAt']),
                              style: const TextStyle(color: _ink, fontSize: 10),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: TextField(
                    controller: _controller,
                    readOnly: _sending,
                    minLines: 1,
                    maxLines: 4,
                    maxLength: 1000,
                    decoration: InputDecoration(
                      hintText: 'Write a message…',
                      counterText: '',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  tooltip: 'Send message',
                  onPressed: _sending ? null : _send,
                  style: IconButton.styleFrom(
                    backgroundColor: _ink,
                    foregroundColor: Colors.white,
                  ),
                  icon: _sending
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.send_rounded),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}
