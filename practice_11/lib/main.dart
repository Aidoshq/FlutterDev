import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/api/api_client.dart';
import 'core/api/api_exception.dart';
import 'features/users/user.dart';
import 'features/users/user_repository.dart';
import 'features/users/users_model.dart';
import 'features/users/users_screen.dart';

const sample =
    r'''{"id":1,"name":"Leanne Graham","username":"Bret","email":"Sincere@april.biz","address":{"street":"Kulas Light","suite":"Apt. 556","city":"Gwenborough","zipcode":"92998-3874","geo":{"lat":"-37.3159","lng":"81.1496"}},"phone":"1-770-736-8031 x56442","website":"hildegard.org","company":{"name":"Romaguera-Crona","catchPhrase":"Multi-layered client-server neural-net","bs":"harness real-time e-markets"}}''';
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final example = User.fromJson(jsonDecode(sample) as Map<String, dynamic>);
  debugPrint(example.toString());
  final repo = UserRepository(ApiClient.live());
  // Opt in to live GET/404/POST experiments without posting on normal startup.
  if (const bool.fromEnvironment('API_PROBE')) {
    try {
      final users = await repo.getAll();
      for (final user in users) {
        debugPrint(user.name);
      }
      try {
        await repo.getById(999);
      } on NotFoundException {
        debugPrint('not found');
      }
      final created = await repo.create(
        User.draft(
          name: 'Test User',
          username: 'testuser',
          email: 'test@example.com',
        ),
      );
      debugPrint('Created id: ${created.id}');
    } on ApiException catch (e) {
      debugPrint('API probe: $e');
    }
  }
  runApp(
    ChangeNotifierProvider(
      create: (_) {
        final model = UsersModel(repo);
        unawaited(model.load());
        return model;
      },
      child: const App(),
    ),
  );
}

class App extends StatelessWidget {
  const App({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'Users API',
    theme: ThemeData(
      colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
    ),
    home: const UsersScreen(),
  );
}
