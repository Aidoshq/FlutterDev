# Practice 13 - Where Things Go

Flutter Users App focused on architecture and testing.

## Features

- Feature-first architecture
- Repository interfaces
- Dependency injection
- Fake repository
- Offline caching
- Custom API exceptions
- Unit and widget testing
- Regression testing

## Architecture

UI -> UsersModel -> UserRepository -> API / Cache

## Run

    flutter pub get
    flutter run

## Demo mode

    flutter run --dart-define=USE_FAKES=true

## Quality checks

Formatted 36 files (0 changed) in 0.11 seconds.
Analyzing practice_13...                                        
No issues found! (ran in 1.2s)
00:00 +0: loading /Users/aidanamukhadilova/Documents/lab4-flutter-dev/practice_13/test/core/api/api_client_test.dart
00:00 +0: /Users/aidanamukhadilova/Documents/lab4-flutter-dev/practice_13/test/features/users/users_screen_test.dart: Shows offline error and Retry
00:00 +1: /Users/aidanamukhadilova/Documents/lab4-flutter-dev/practice_13/test/features/users/users_screen_test.dart: Shows offline error and Retry
00:00 +2: /Users/aidanamukhadilova/Documents/lab4-flutter-dev/practice_13/test/features/users/users_screen_test.dart: Shows offline error and Retry
00:00 +3: /Users/aidanamukhadilova/Documents/lab4-flutter-dev/practice_13/test/features/users/users_screen_test.dart: Shows offline error and Retry
00:00 +4: /Users/aidanamukhadilova/Documents/lab4-flutter-dev/practice_13/test/features/users/users_screen_test.dart: Shows offline error and Retry
00:00 +5: /Users/aidanamukhadilova/Documents/lab4-flutter-dev/practice_13/test/features/users/users_screen_test.dart: Shows offline error and Retry
00:00 +6: /Users/aidanamukhadilova/Documents/lab4-flutter-dev/practice_13/test/features/users/users_screen_test.dart: Shows offline error and Retry
00:00 +7: /Users/aidanamukhadilova/Documents/lab4-flutter-dev/practice_13/test/features/users/users_screen_test.dart: Shows offline error and Retry
00:00 +8: /Users/aidanamukhadilova/Documents/lab4-flutter-dev/practice_13/test/features/users/users_screen_test.dart: Shows offline error and Retry
00:00 +9: /Users/aidanamukhadilova/Documents/lab4-flutter-dev/practice_13/test/features/users/users_screen_test.dart: Shows offline error and Retry
00:00 +10: /Users/aidanamukhadilova/Documents/lab4-flutter-dev/practice_13/test/features/users/users_screen_test.dart: Shows offline error and Retry
00:00 +11: /Users/aidanamukhadilova/Documents/lab4-flutter-dev/practice_13/test/features/users/users_screen_test.dart: Shows offline error and Retry
00:00 +12: /Users/aidanamukhadilova/Documents/lab4-flutter-dev/practice_13/test/features/users/repository_contract_test.dart: 404 maps to NotFoundException
00:00 +13: /Users/aidanamukhadilova/Documents/lab4-flutter-dev/practice_13/test/features/users/repository_contract_test.dart: 500 maps to ServerException
00:00 +14: /Users/aidanamukhadilova/Documents/lab4-flutter-dev/practice_13/test/features/users/repository_contract_test.dart: SocketException maps to NoConnectionException
00:00 +15: /Users/aidanamukhadilova/Documents/lab4-flutter-dev/practice_13/test/features/users/repository_contract_test.dart: getById returns a user
00:00 +16: /Users/aidanamukhadilova/Documents/lab4-flutter-dev/practice_13/test/features/users/repository_contract_test.dart: create sends POST and returns created user
00:00 +17: /Users/aidanamukhadilova/Documents/lab4-flutter-dev/practice_13/test/features/users/user_parsing_test.dart: Parses nested user JSON correctly
00:00 +18: /Users/aidanamukhadilova/Documents/lab4-flutter-dev/practice_13/test/features/users/user_parsing_test.dart: Rejects string instead of integer id
00:00 +19: /Users/aidanamukhadilova/Documents/lab4-flutter-dev/practice_13/test/features/users/user_repository_test.dart: Repository maps invalid latitude to BadResponseException
00:00 +20: /Users/aidanamukhadilova/Documents/lab4-flutter-dev/practice_13/test/features/users/user_repository_test.dart: UsersModel handles invalid latitude without crashing
00:00 +21: /Users/aidanamukhadilova/Documents/lab4-flutter-dev/practice_13/test/features/users/geo_test.dart: Geo parses valid coordinates
00:00 +22: /Users/aidanamukhadilova/Documents/lab4-flutter-dev/practice_13/test/features/users/geo_test.dart: Geo rejects incorrect latitude type
00:00 +23: All tests passed!
## Practice 14 — Ship It


### Environments

```sh
flutter run
flutter run --dart-define=USE_FAKES=true
flutter run --dart-define-from-file=env/local.json
flutter build apk --release --dart-define-from-file=env/prod.json
```

Staging: `flutter run --dart-define-from-file=env/staging.json`.

### Pre-release checklist (mark only after verification)

- [ ] Application ID / namespace: `kz.aidoshq.users`.
- [ ] SDK and version values from Flutter; version bumped to `1.0.1+2`.
- [ ] Private key ignored, backed up, and release signer verified.
- [ ] Build-time environment files and fake mode tested offline.
- [ ] About shows version, mode, environment, host and licenses.
- [ ] Developer host chooser debug-only and persisted.
- [ ] Custom launcher and adaptive icon generated.
- [ ] Splash including Android 12 generated.
- [ ] Display name Users and main INTERNET permission verified.
- [ ] Analyze, format, tests and layer checks pass.
- [ ] Signed split APK with obfuscation and matching symbols archived privately.
- [ ] Release installed from file on real phone; mobile data, offline cache, permission denial and rotation tested.
- [ ] AAB built; release and arm64 APK published on GitHub.
- [ ] About release and GitHub release screenshots committed; peer installation verified.

This checklist is reconstructed from the practice handout; compare with the lecture's original fourteen boxes if available.
