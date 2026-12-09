import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/api/api_client.dart';
import 'core/env.dart';
import 'core/storage/secure_store.dart';
import 'features/auth/auth_model.dart';
import 'features/auth/login_screen.dart';
import 'features/settings/settings_model.dart';
import 'features/users/user_repository.dart';
import 'features/users/users_repository.dart';
import 'features/users/fake_users_repository.dart';
import 'features/users/users_cache.dart';
import 'features/users/users_model.dart';
import 'features/users/users_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = SharedPreferencesAsync();
  final dark = await prefs.getBool('darkMode') ?? false;
  final city = await prefs.getString('cityFilter');
  final activeHost = kDebugMode
      ? (await prefs.getString('developerApiHost') ?? Env.host)
      : Env.host;
  final store = SecureStore();
  final token = await store.readToken();
  final api = Env.useFakes
      ? null
      : ApiClient.withDefaultClient(store, host: activeHost);
  final UserRepository repository = api == null
      ? FakeUserRepository()
      : HttpUserRepository(api, UsersCache());

  runApp(
    MultiProvider(
      providers: [
        Provider<UserRepository>.value(value: repository),
        ChangeNotifierProvider(
          create: (_) => SettingsModel(
            prefs,
            dark: dark,
            city: city,
            apiHost: activeHost,
            onHostChanged: (host) {
              api?.host = host;
            },
          ),
        ),
        ChangeNotifierProvider(create: (_) => AuthModel(store, token)),
        ChangeNotifierProvider(
          create: (context) => UsersModel(context.read<UserRepository>()),
        ),
      ],
      child: const App(),
    ),
  );
}

class App extends StatelessWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context) {
    final dark = context.watch<SettingsModel>().dark;
    final signedIn = context.watch<AuthModel>().signedIn;
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Users',
      theme: ThemeData(
        colorSchemeSeed: const Color(0xFFD66A99),
        brightness: Brightness.light,
        scaffoldBackgroundColor: const Color(0xFFFFF5F8),
        useMaterial3: true,
      ),
      darkTheme: ThemeData(
        colorSchemeSeed: const Color(0xFFD66A99),
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF21151D),
        useMaterial3: true,
      ),
      themeMode: dark ? ThemeMode.dark : ThemeMode.light,
      home: signedIn || Env.useFakes
          ? const UsersScreen()
          : const LoginScreen(),
    );
  }
}
