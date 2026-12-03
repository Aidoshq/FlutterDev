import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import 'package:practice_12/core/api/api_client.dart';
import 'package:practice_12/features/users/user.dart';
import 'package:practice_12/features/users/fake_users_repository.dart';
import 'package:practice_12/features/users/users_model.dart';
import 'package:practice_12/features/users/users_screen.dart';
import 'package:practice_12/features/settings/settings_model.dart';

class OfflineRepository extends FakeUserRepository {
  @override
  Future<({List<User> items, bool fromCache})> getAll() async {
    await Future<void>.delayed(const Duration(milliseconds: 300));

    throw NoConnectionException();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  testWidgets('Shows offline error and Retry', (tester) async {
    final model = UsersModel(OfflineRepository());

    final settings = SettingsModel(
      SharedPreferencesAsync(),
      dark: false,
      city: null,
    );

    addTearDown(model.dispose);
    addTearDown(settings.dispose);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: model),
          ChangeNotifierProvider.value(value: settings),
        ],
        child: const MaterialApp(home: UsersScreen()),
      ),
    );

    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    expect(find.text('No internet connection'), findsOneWidget);

    expect(find.text('Retry'), findsOneWidget);

    await tester.tap(find.text('Retry'));
    await tester.pump();

    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    expect(find.text('Retry'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
  });
}
