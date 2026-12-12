import 'core/widgets/kitap_startup.dart';

import 'features/account/data/session_repository.dart';
import 'core/env.dart';
import 'features/account/presentation/profile_screen.dart';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/theme/app_theme.dart';
import 'core/theme/settings_model.dart';
import 'core/widgets/main_shell.dart';
import 'features/catalogue/data/fake_book_repository.dart';
import 'features/catalogue/data/gutendex_book_repository.dart';
import 'features/catalogue/presentation/catalogue_model.dart';
import 'features/library/data/fake_library_repository.dart';
import 'features/library/presentation/library_model.dart';
import 'features/reader/data/asset_reader_repository.dart';
import 'features/reader/domain/reader_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SessionRepository.instance.init();
  final settings = await SettingsModel.load();
  final theme = settings.darkMode ? AppTheme.dark : AppTheme.light;
  runApp(
    ChangeNotifierProvider.value(
      value: settings,
      child: KitapStartup(
        theme: theme,
        child: AccountGate(app: const KitapApp(), theme: theme),
      ),
    ),
  );
}

class KitapApp extends StatelessWidget {
  const KitapApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => CatalogueModel(
            Env.useFakes
                ? FakeBookRepository(paged: true)
                : GutendexBookRepository(),
          )..loadBooks(),
        ),
        ChangeNotifierProvider(
          create: (_) => LibraryModel(FakeLibraryRepository())..load(),
        ),
        Provider<ReaderRepositoryFactory>(
          create: (_) {
            final preferences = SharedPreferencesAsync();
            return (int ebookId) =>
                AssetReaderRepository(preferences, ebookId: ebookId);
          },
        ),
      ],
      child: MaterialApp(
        title: 'Kitap',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode:
            context.watch<SettingsModel?>()?.themeMode ?? ThemeMode.light,
        home: const MainShell(),
      ),
    );
  }
}
