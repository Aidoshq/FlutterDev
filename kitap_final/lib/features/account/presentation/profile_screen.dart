import '../../../core/widgets/kitap_startup.dart';

import 'package:flutter/cupertino.dart'
    show CupertinoDatePicker, CupertinoDatePickerMode;

import 'dart:convert';

import '../data/session_repository.dart';
import '../../../core/api/api_client.dart';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/settings_model.dart';
import '../../../core/theme/app_theme.dart';
import 'about_screen.dart';

import 'package:flutter/services.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/storage/account_scope.dart';
import '../../../core/storage/account_cloud_store.dart';

const _ink = Color(0xFF151713);
const _mint = Color(0xFFB4CCC0);
final _authBusy = ValueNotifier<bool>(false);

class LocalProfile {
  const LocalProfile({
    this.name = '',
    this.city = '',
    this.birthday = '',
    this.photo = '',
    this.reminder = false,
    this.hour = 20,
    this.minute = 0,
  });
  final String name, city, birthday, photo;
  final bool reminder;
  final int hour, minute;
  bool get isComplete => name.trim().isNotEmpty && city.trim().isNotEmpty;
  String get displayName => name.trim().isEmpty ? 'Reader' : name;
  String get initial => displayName.characters.first.toUpperCase();
  LocalProfile copyWith({
    String? name,
    String? city,
    String? birthday,
    String? photo,
    bool? reminder,
    int? hour,
    int? minute,
  }) => LocalProfile(
    name: name ?? this.name,
    city: city ?? this.city,
    birthday: birthday ?? this.birthday,
    photo: photo ?? this.photo,
    reminder: reminder ?? this.reminder,
    hour: hour ?? this.hour,
    minute: minute ?? this.minute,
  );
  factory LocalProfile.fromJson(Map<String, dynamic> j) => LocalProfile(
    name: j['name'] as String? ?? '',
    city: j['city'] as String? ?? '',
    birthday: j['birthday'] as String? ?? '',
    photo: j['photo'] as String? ?? '',
    reminder: j['reminder'] == true,
    hour: j['hour'] as int? ?? 20,
    minute: j['minute'] as int? ?? 0,
  );
  Map<String, dynamic> toJson() => {
    'name': name,
    'city': city,
    'birthday': birthday,
    'photo': photo,
    'reminder': reminder,
    'hour': hour,
    'minute': minute,
  };
  Uint8List? get photoBytes {
    try {
      return photo.isEmpty ? null : base64Decode(photo);
    } catch (_) {
      return null;
    }
  }
}

class LocalProfileStore {
  static final revision = ValueNotifier<int>(0);
  static String get _key => AccountScope.key(AccountCloudStore.profileKey);

  static Future<LocalProfile> load() async {
    final key = _key;
    final user = SessionRepository.instance.currentUser;
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(key);
    final profile = raw == null
        ? const LocalProfile()
        : LocalProfile.fromJson(
            Map<String, dynamic>.from(jsonDecode(raw) as Map),
          );
    final authName = user?.displayName?.trim() ?? '';
    if (profile.name.trim().isEmpty && authName.isNotEmpty) {
      return profile.copyWith(name: authName);
    }
    return profile;
  }

  static Future<void> save(LocalProfile profile) async {
    final key = _key;
    final cloud = AccountCloudStore.current();
    final prefs = await SharedPreferences.getInstance();
    final value = jsonEncode(profile.toJson());
    if (!await prefs.setString(key, value)) {
      throw StateError('Could not save profile');
    }
    revision.value++;
    await cloud?.write(AccountCloudStore.profileKey, value);
  }
}

class ReadingReminders {
  static const _channel = MethodChannel('kitap/reading_reminders');
  static Future<bool> enable(
    int hour,
    int minute, {
    bool request = true,
  }) async =>
      await _channel.invokeMethod<bool>('schedule', {
        'hour': hour,
        'minute': minute,
        'request': request,
      }) ??
      false;
  static Future<void> cancel() async {
    await _channel.invokeMethod<void>('cancel');
  }

  static Future<bool> test() async =>
      await _channel.invokeMethod<bool>('test') ?? false;
}

String _message(Object e) => e is ApiException
    ? switch (e.code) {
        'email-already-in-use' => 'This email already has an account.',
        'invalid-email' => 'Enter a valid email.',
        'weak-password' => 'Choose a stronger password.',
        'invalid-credential' ||
        'wrong-password' ||
        'user-not-found' => 'Incorrect email or password.',
        'network-request-failed' => 'No connection. Try again.',
        _ => e.message,
      }
    : 'Could not complete this action. Try again.';
void _toast(BuildContext context, String message) =>
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));

class AccountGate extends StatefulWidget {
  const AccountGate({super.key, required this.app, required this.theme});
  final Widget app;
  final ThemeData theme;

  @override
  State<AccountGate> createState() => _AccountGateState();
}

class _AccountGateState extends State<AccountGate> {
  final _startup = Future<void>.delayed(const Duration(seconds: 2));

  @override
  Widget build(BuildContext context) => FutureBuilder<void>(
    future: _startup,
    builder: (context, snapshot) {
      if (snapshot.connectionState == ConnectionState.done) {
        return _AccountGateBody(app: widget.app, theme: widget.theme);
      }

      return MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Scaffold(
          backgroundColor: _mint,
          body: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.menu_book_rounded, size: 85, color: _ink),
                const SizedBox(height: 18),
                const Text(
                  'kitap.',
                  style: TextStyle(
                    fontSize: 58,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -3,
                    color: _ink,
                  ),
                ),
                const Text('Your next chapter.'),
                const SizedBox(height: 30),
                const CircularProgressIndicator(color: _ink),
              ],
            ),
          ),
        ),
      );
    },
  );
}

class _AccountGateBody extends StatelessWidget {
  const _AccountGateBody({required this.app, required this.theme});
  final Widget app;
  final ThemeData theme;
  @override
  Widget build(BuildContext context) => StreamBuilder<SessionUser?>(
    stream: SessionRepository.instance.authStateChanges(),
    builder: (context, snapshot) => ValueListenableBuilder<bool>(
      valueListenable: _authBusy,
      builder: (context, busy, _) {
        if (snapshot.connectionState == ConnectionState.waiting && !busy) {
          return MaterialApp(
            theme: theme,
            home: const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            ),
          );
        }
        final user = snapshot.data;
        if (busy || user == null) {
          return Builder(
            builder: (context) {
              final settings = context.watch<SettingsModel?>();
              final authTheme = settings == null
                  ? theme
                  : (settings.darkMode ? AppTheme.dark : AppTheme.light);
              return MaterialApp(
                debugShowCheckedModeBanner: false,
                theme: authTheme,
                home: const _AuthScreen(),
              );
            },
          );
        }
        return _ScopedApp(
          key: ValueKey(user.uid),
          uid: user.uid,
          app: app,
          theme: theme,
        );
      },
    ),
  );
}

class _ScopedApp extends StatefulWidget {
  const _ScopedApp({
    super.key,
    required this.uid,
    required this.app,
    required this.theme,
  });
  final String uid;
  final Widget app;
  final ThemeData theme;
  @override
  State<_ScopedApp> createState() => _ScopedAppState();
}

class _ScopedAppState extends State<_ScopedApp> {
  late Future<void> _ready = _prepare();
  Future<void> _prepare() async {
    await AccountScope.prepare(widget.uid);
    await AccountCloudStore.current()?.restore();
    final p = await LocalProfileStore.load();
    if (p.reminder) {
      try {
        await ReadingReminders.enable(p.hour, p.minute, request: false);
      } catch (_) {}
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<void>(
    future: _ready,
    builder: (context, s) {
      if (s.connectionState == ConnectionState.done && !s.hasError) {
        return widget.app;
      }
      return MaterialApp(
        theme: widget.theme,
        home: Scaffold(
          body: Center(
            child: s.hasError
                ? TextButton(
                    onPressed: () => setState(() => _ready = _prepare()),
                    child: const Text('Retry'),
                  )
                : const CircularProgressIndicator(),
          ),
        ),
      );
    },
  );
}

AppBar _bar(BuildContext context, String title) => AppBar(
  centerTitle: true,
  backgroundColor: Theme.of(context).scaffoldBackgroundColor,
  surfaceTintColor: Colors.transparent,
  leading: IconButton(
    tooltip: 'Back',
    icon: const Icon(Icons.chevron_left_rounded),
    onPressed: () => Navigator.maybePop(context),
  ),
  title: Text(
    title,
    style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
  ),
);

class ProfileAvatar extends StatelessWidget {
  const ProfileAvatar({super.key, required this.profile, this.radius = 42});
  final LocalProfile profile;
  final double radius;
  @override
  Widget build(BuildContext context) {
    final bytes = profile.photoBytes;
    return CircleAvatar(
      radius: radius,
      backgroundColor: _mint,
      foregroundColor: _ink,
      backgroundImage: bytes == null ? null : MemoryImage(bytes),
      child: bytes == null
          ? Text(
              profile.initial,
              style: TextStyle(
                fontSize: radius * .72,
                fontWeight: FontWeight.w700,
              ),
            )
          : null,
    );
  }
}

class HomeProfileButton extends StatelessWidget {
  const HomeProfileButton({super.key});
  @override
  Widget build(BuildContext context) => ValueListenableBuilder<int>(
    valueListenable: LocalProfileStore.revision,
    builder: (context, value, child) => FutureBuilder<LocalProfile>(
      future: LocalProfileStore.load(),
      builder: (context, snapshot) => IconButton(
        tooltip: 'Profile',
        onPressed: () => Navigator.of(
          context,
        ).push(MaterialPageRoute<bool>(builder: (_) => const ProfileScreen())),
        icon: ProfileAvatar(
          profile: snapshot.data ?? const LocalProfile(),
          radius: 20,
        ),
      ),
    ),
  );
}

class _ProfileFields extends StatefulWidget {
  const _ProfileFields({super.key, required this.initial});
  final LocalProfile initial;
  @override
  State<_ProfileFields> createState() => _ProfileFieldsState();
}

class _ProfileFieldsState extends State<_ProfileFields> {
  late final _name = TextEditingController(text: widget.initial.name);
  late final _city = TextEditingController(text: widget.initial.city);
  late String _birthday = widget.initial.birthday;
  late String _photo = widget.initial.photo;
  bool _locating = false;
  bool _picking = false;
  bool get busy => _locating || _picking;
  LocalProfile get value => widget.initial.copyWith(
    name: _name.text.trim(),
    city: _city.text.trim(),
    birthday: _birthday,
    photo: _photo,
  );
  Future<void> _pick() async {
    if (busy) return;
    setState(() => _picking = true);
    try {
      final file = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 480,
        maxHeight: 480,
        imageQuality: 75,
      );
      if (file == null || !mounted) return;
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      if (bytes.length > 500000) {
        _toast(context, 'Choose a smaller image.');
        return;
      }
      setState(() => _photo = base64Encode(bytes));
    } catch (_) {
      if (mounted) _toast(context, 'Could not open your photo.');
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  Future<void> _locate() async {
    if (busy) return;
    setState(() => _locating = true);
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        if (mounted) {
          _toast(context, 'Turn on location services or enter your city.');
        }
        return;
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        if (mounted) {
          _toast(
            context,
            'Location not allowed. You can enter your city manually.',
          );
        }
        return;
      }
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.low,
          timeLimit: Duration(seconds: 25),
        ),
      );
      final places = await Geocoding().placemarkFromCoordinates(
        position.latitude,
        position.longitude,
      );
      final city = places.isEmpty ? '' : (places.first.locality ?? '').trim();
      if (!mounted) return;
      if (city.isEmpty) {
        _toast(context, 'City not found. Enter it manually.');
        return;
      }
      _city.text = city;
      setState(() {});
    } catch (_) {
      if (mounted) {
        _toast(context, 'Could not find your city. Enter it manually.');
      }
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  Future<void> _date() async {
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate:
          DateTime.tryParse(_birthday) ?? DateTime(now.year - 18, 1, 1),
      firstDate: DateTime(1900),
      lastDate: DateTime(now.year, now.month, now.day),
    );
    if (date != null && mounted) {
      setState(
        () => _birthday =
            '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}',
      );
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _city.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Center(
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            ProfileAvatar(key: ValueKey(_photo), profile: value, radius: 44),
            if (_picking)
              const Positioned.fill(
                child: Center(child: CircularProgressIndicator()),
              ),
            Positioned(
              bottom: -3,
              right: -3,
              child: IconButton.filled(
                tooltip: 'Choose photo',
                onPressed: busy ? null : _pick,
                icon: const Icon(Icons.camera_alt_outlined, size: 20),
              ),
            ),
          ],
        ),
      ),
      if (_photo.isNotEmpty)
        TextButton(
          onPressed: () => setState(() => _photo = ''),
          child: const Text('Remove photo'),
        ),
      const SizedBox(height: 22),
      TextFormField(
        controller: _name,
        onChanged: (_) => setState(() {}),
        maxLength: 60,
        textCapitalization: TextCapitalization.words,
        decoration: const InputDecoration(
          labelText: 'Full name',
          border: OutlineInputBorder(),
          counterText: '',
        ),
        validator: (v) => (v ?? '').trim().isEmpty ? 'Enter your name' : null,
      ),
      const SizedBox(height: 14),
      TextFormField(
        controller: _city,
        maxLength: 80,
        decoration: const InputDecoration(
          labelText: 'City',
          border: OutlineInputBorder(),
          counterText: '',
        ),
        textCapitalization: TextCapitalization.words,
      ),
      TextButton.icon(
        onPressed: busy ? null : _locate,
        icon: const Icon(Icons.my_location_rounded),
        label: Text(_locating ? 'Finding city…' : 'Use my location'),
      ),
      const Text(
        'Only your city is saved, not your coordinates.',
        style: TextStyle(fontSize: 12),
      ),
      const SizedBox(height: 14),
      OutlinedButton.icon(
        onPressed: _date,
        icon: const Icon(Icons.cake_outlined),
        label: Text(_birthday.isEmpty ? 'Date of birth (optional)' : _birthday),
      ),
      if (_birthday.isNotEmpty)
        TextButton(
          onPressed: () => setState(() => _birthday = ''),
          child: const Text('Clear date'),
        ),
    ],
  );
}

class _AuthScreen extends StatefulWidget {
  const _AuthScreen();
  @override
  State<_AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<_AuthScreen> {
  final _form = GlobalKey<FormState>();
  final _fields = GlobalKey<_ProfileFieldsState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _register = false, _busy = false, _hide = true;
  Future<void> _submit() async {
    if (_busy ||
        _form.currentState?.validate() != true ||
        (_fields.currentState?.busy ?? false)) {
      return;
    }
    final profile = _fields.currentState?.value;
    final email = _email.text.trim(), password = _password.text;
    setState(() => _busy = true);
    _authBusy.value = true;
    try {
      if (_register) {
        final result = await SessionRepository.instance
            .createUserWithEmailAndPassword(email: email, password: password);
        final user = result.user;
        await AccountScope.prepare(user.uid);
        final old = await LocalProfileStore.load();
        final registered = profile!;
        await LocalProfileStore.save(
          old.copyWith(
            name: registered.name,
            city: registered.city,
            birthday: registered.birthday,
            photo: registered.photo,
          ),
        );
        await user.updateDisplayName(registered.name);
      } else {
        await SessionRepository.instance.signInWithEmailAndPassword(
          email: email,
          password: password,
        );
      }
    } catch (e) {
      if (mounted) _toast(context, _message(e));
    } finally {
      if (mounted) setState(() => _busy = false);
      _authBusy.value = false;
    }
  }

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Theme.of(context).scaffoldBackgroundColor,
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Form(
            key: _form,
            child: ListView(
              shrinkWrap: true,
              padding: const EdgeInsets.all(24),
              children: [
                Text(
                  'kitap.',
                  style: TextStyle(
                    fontSize: 45,
                    letterSpacing: -2,
                    fontWeight: FontWeight.w900,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  _register ? 'Your next chapter.' : 'Welcome back.',
                  style: const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 24),
                if (_register) ...[
                  _ProfileFields(key: _fields, initial: const LocalProfile()),
                  const SizedBox(height: 20),
                ],
                TextFormField(
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'Email',
                    border: OutlineInputBorder(),
                  ),
                  validator: (v) =>
                      (v ?? '').contains('@') ? null : 'Enter your email',
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _password,
                  obscureText: _hide,
                  decoration: InputDecoration(
                    labelText: 'Password',
                    border: const OutlineInputBorder(),
                    suffixIcon: IconButton(
                      onPressed: () => setState(() => _hide = !_hide),
                      icon: Icon(
                        _hide
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                      ),
                    ),
                  ),
                  validator: (v) =>
                      (v ?? '').length < 6 ? 'At least 6 characters' : null,
                ),
                const SizedBox(height: 24),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: _ink,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.all(16),
                  ),
                  onPressed: _busy ? null : _submit,
                  child: Text(
                    _busy
                        ? 'Please wait…'
                        : _register
                        ? 'Create account'
                        : 'Sign in',
                  ),
                ),
                TextButton(
                  onPressed: _busy
                      ? null
                      : () => setState(() => _register = !_register),
                  child: Text(
                    _register
                        ? 'Already have an account? Sign in'
                        : 'New here? Create an account',
                  ),
                ),
                const Text(
                  'Demo authentication. Use a fictional email and password; no real credentials are needed.',
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late Future<LocalProfile> _profile = LocalProfileStore.load();

  @override
  void initState() {
    super.initState();
    LocalProfileStore.revision.addListener(_onProfileRevision);
  }

  void _onProfileRevision() {
    if (!mounted) return;
    setState(() => _profile = LocalProfileStore.load());
  }

  @override
  void dispose() {
    LocalProfileStore.revision.removeListener(_onProfileRevision);
    super.dispose();
  }

  bool _busy = false;
  Future<void> _edit(LocalProfile p) async {
    final updated = await Navigator.of(context).push<LocalProfile>(
      MaterialPageRoute(builder: (_) => _EditProfile(initial: p)),
    );
    if (!mounted || updated == null) return;
    setState(() => _profile = Future.value(updated));
  }

  Future<void> _reminder(LocalProfile p, bool enabled) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      if (enabled) {
        if (!await ReadingReminders.enable(p.hour, p.minute)) {
          if (mounted) {
            _toast(context, 'Allow notifications in Android settings first.');
          }
          return;
        }
      } else {
        await ReadingReminders.cancel();
      }
      await LocalProfileStore.save(p.copyWith(reminder: enabled));
      if (mounted) setState(() => _profile = LocalProfileStore.load());
    } catch (e) {
      if (mounted) _toast(context, _message(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _time(LocalProfile p) async {
    final time = await _kitapTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: p.hour, minute: p.minute),
    );
    if (time == null || !mounted || _busy) return;
    setState(() => _busy = true);
    try {
      if (p.reminder &&
          !await ReadingReminders.enable(time.hour, time.minute)) {
        if (mounted) _toast(context, 'Allow notifications first.');
        return;
      }
      await LocalProfileStore.save(
        p.copyWith(hour: time.hour, minute: time.minute),
      );
      if (mounted) setState(() => _profile = LocalProfileStore.load());
    } catch (e) {
      if (mounted) _toast(context, _message(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _signOut() async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text('Sign out?'),
        content: const Text(
          'Your synced books and reading progress stay with your account.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(d, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(d, true),
            child: const Text('Sign out'),
          ),
        ],
      ),
    );
    if (yes != true || !mounted) return;
    setState(() => _busy = true);
    try {
      await ReadingReminders.cancel();
      await SessionRepository.instance.signOut();
    } catch (e) {
      if (mounted) _toast(context, _message(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: _bar(context, 'kitap. / profile'),
    body: SafeArea(
      child: FutureBuilder<LocalProfile>(
        future: _profile,
        builder: (context, s) {
          if (s.hasError) {
            return Center(
              child: TextButton(
                onPressed: () =>
                    setState(() => _profile = LocalProfileStore.load()),
                child: const Text('Retry'),
              ),
            );
          }
          if (s.connectionState != ConnectionState.done || !s.hasData) {
            return const KitapRefreshLoading(message: 'Updating your profile…');
          }

          final p = s.data!;
          return ListView(
            padding: const EdgeInsets.all(24),
            children: [
              Center(
                child: ProfileAvatar(
                  key: ValueKey(p.photo),
                  profile: p,
                  radius: 50,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                p.displayName,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 29,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                p.city.isEmpty ? 'Add your city' : p.city,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                SessionRepository.instance.currentUser?.email ?? '',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 13),
              ),
              const SizedBox(height: 20),
              OutlinedButton.icon(
                onPressed: _busy ? null : () => _edit(p),
                icon: const Icon(Icons.edit_outlined),
                label: const Text('Edit profile'),
              ),
              const SizedBox(height: 26),
              const Text(
                'Your reading time',
                style: TextStyle(fontSize: 21, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              Material(
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(22),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
                    SwitchListTile(
                      title: const Text('Reading reminders'),
                      subtitle: const Text('A little reading every day'),
                      value: p.reminder,
                      onChanged: _busy ? null : (v) => _reminder(p, v),
                    ),
                    ListTile(
                      leading: const Icon(Icons.schedule_rounded),
                      title: const Text('Reminder time'),
                      trailing: Text(
                        TimeOfDay(
                          hour: p.hour,
                          minute: p.minute,
                        ).format(context),
                      ),
                      onTap: _busy ? null : () => _time(p),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              const _AppearanceSettings(),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => const AboutScreen()),
                ),
                icon: const Icon(Icons.info_outline),
                label: const Text('About Kitap'),
              ),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFFAF4C48),
                ),
                onPressed: _busy ? null : _signOut,
                icon: const Icon(Icons.logout_rounded),
                label: const Text('Sign out'),
              ),
            ],
          );
        },
      ),
    ),
  );
}

class _EditProfile extends StatefulWidget {
  const _EditProfile({required this.initial});
  final LocalProfile initial;
  @override
  State<_EditProfile> createState() => _EditProfileState();
}

class _EditProfileState extends State<_EditProfile> {
  final _form = GlobalKey<FormState>();
  final _fields = GlobalKey<_ProfileFieldsState>();
  bool _busy = false;
  Future<void> _save() async {
    if (_busy ||
        _form.currentState?.validate() != true ||
        (_fields.currentState?.busy ?? true)) {
      return;
    }
    final p = _fields.currentState!.value;
    setState(() => _busy = true);
    try {
      await LocalProfileStore.save(p);
      if (mounted) Navigator.pop<LocalProfile>(context, p);
    } catch (e) {
      if (mounted) _toast(context, _message(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: _bar(context, 'Edit profile'),
    body: SafeArea(
      child: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            _ProfileFields(key: _fields, initial: widget.initial),
            const SizedBox(height: 24),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: _ink,
                foregroundColor: Colors.white,
              ),
              onPressed: _busy ? null : _save,
              child: _busy
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text('Save changes'),
            ),
          ],
        ),
      ),
    ),
  );
}

Future<TimeOfDay?> _kitapTimePicker({
  required BuildContext context,
  required TimeOfDay initialTime,
}) {
  var selected = initialTime;

  return showModalBottomSheet<TimeOfDay>(
    context: context,
    showDragHandle: true,
    backgroundColor: Theme.of(context).colorScheme.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
    ),
    builder: (sheet) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Your reading time',
              style: TextStyle(fontSize: 23, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            const Text(
              'A little reading every day.',
              style: TextStyle(fontSize: 13),
            ),
            SizedBox(
              height: 180,
              child: CupertinoDatePicker(
                mode: CupertinoDatePickerMode.time,
                use24hFormat: true,
                initialDateTime: DateTime(
                  2026,
                  1,
                  1,
                  initialTime.hour,
                  initialTime.minute,
                ),
                onDateTimeChanged: (value) {
                  selected = TimeOfDay(hour: value.hour, minute: value.minute);
                },
              ),
            ),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF151713),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.all(16),
                ),
                onPressed: () => Navigator.pop(sheet, selected),
                child: const Text('Save time'),
              ),
            ),
            TextButton(
              onPressed: () => Navigator.pop(sheet),
              child: const Text('Cancel'),
            ),
          ],
        ),
      ),
    ),
  );
}

class _AppearanceSettings extends StatelessWidget {
  const _AppearanceSettings();
  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsModel?>();
    if (settings == null) return const SizedBox.shrink();
    return SwitchListTile(
      title: const Text('Dark mode'),
      secondary: const Icon(Icons.dark_mode_outlined),
      value: settings.darkMode,
      onChanged: settings.saving
          ? null
          : (value) async {
              try {
                await settings.setDarkMode(value);
              } catch (error) {
                if (context.mounted)
                  _toast(context, 'Could not save theme. Try again.');
              }
            },
    );
  }
}
