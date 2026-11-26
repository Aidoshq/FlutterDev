import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/api/api_client.dart';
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

const useFakes = bool.fromEnvironment('USE_FAKES', defaultValue: false);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final prefs = SharedPreferencesAsync();
  final dark = await prefs.getBool('darkMode') ?? false;
  final city = await prefs.getString('cityFilter');

  final store = SecureStore();
  final token = await store.readToken();

  final UsersRepository repository;

  if (useFakes) {
    repository = FakeUsersRepository();
  } else {
    final api = ApiClient(http.Client(), store);
    repository = UserRepository(api, UsersCache());
  }

  runApp(
    MultiProvider(
      providers: [
        Provider<UsersRepository>.value(value: repository),
        ChangeNotifierProvider(
          create: (_) => SettingsModel(prefs, dark: dark, city: city),
        ),
        ChangeNotifierProvider(create: (_) => AuthModel(store, token)),
        ChangeNotifierProvider(
          create: (context) => UsersModel(context.read<UsersRepository>()),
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
      title: 'Users App',
      theme: ThemeData(
        colorSchemeSeed: Colors.indigo,
        brightness: Brightness.light,
        useMaterial3: true,
      ),
      darkTheme: ThemeData(
        colorSchemeSeed: Colors.indigo,
        brightness: Brightness.dark,
        useMaterial3: true,
      ),
      themeMode: dark ? ThemeMode.dark : ThemeMode.light,
      home: signedIn || useFakes ? const UsersScreen() : const LoginScreen(),
    );
  }
}
