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
