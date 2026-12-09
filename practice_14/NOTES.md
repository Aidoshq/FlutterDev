# Practice 12 — Survive a Restart

## Level 1 — Package Evaluation

Package information reviewed on November 26, 2026.

- **shared_preferences:** Verified publisher flutter.dev, latest release October 2026 (2.5.6), supports all six platforms, 160 pub points, maintained through the Flutter package repository, depends on platform-specific implementations, BSD-3-Clause license.
- **flutter_secure_storage:** Verified publisher steenbakker.dev, latest release approximately September 2026 (11.2.0), supports all six platforms, 160 pub points, has open issues and recent maintenance updates, depends on platform-specific secure storage implementations and meta, BSD-3-Clause license.
- **path_provider:** Verified publisher flutter.dev, latest release approximately June 2026 (2.1.6), supports Android, iOS, Linux, macOS and Windows, 160 pub points, maintained through the Flutter package repository, depends on platform-specific filesystem implementations, BSD-3-Clause license.
- **image_picker:** Verified publisher flutter.dev, latest release October 2026 (1.2.4), supports all six platforms, 160 pub points, maintained through the Flutter package repository, depends on platform-specific image picker implementations, Apache-2.0 and BSD-3-Clause licenses.
- **permission_handler:** Verified publisher baseflow.com, latest release approximately September 2026 (13.0.2), supports Android, iOS, Web and Windows, 160 pub points, has open issues and recent maintenance activity, depends on platform-specific permission implementations and meta, MIT license.
- **url_launcher:** Verified publisher flutter.dev, latest release October 2026 (6.3.3), supports all six platforms, 160 pub points, maintained through the Flutter package repository, depends on platform-specific URL launcher implementations, BSD-3-Clause license.

### Dependency Management

The constraint `^1.2.0` accepts versions greater than or equal to 1.2.0 and lower than 2.0.0.

The pubspec.lock file must be committed because it records the exact resolved dependency versions and helps developers reproduce the same build.

### Build Compatibility Issue

The latest permission_handler Android dependency required compileSdk 37, while our project used compileSdk 36 and Android Gradle Plugin 9.1.0.

The problem was resolved by using:

- permission_handler: 12.0.3
- permission_handler_android: 13.0.1

After changing the dependency version, the application successfully launched on a physical Samsung Android device.

## Level 2 — Persistent Settings

SharedPreferencesAsync stores the dark mode setting and the selected city filter.

The settings are loaded in main() before runApp() to prevent a flash of the wrong theme.

SettingsModel extends ChangeNotifier and calls notifyListeners() before writing changes to persistent storage.

## Level 3 — Secure Storage

The application uses fake authentication.

The authentication token is stored through FlutterSecureStorage instead of SharedPreferences.

ApiClient automatically reads the token and attaches the Authorization: Bearer header.

Signing out removes the token from secure storage.

Ordinary preferences are not appropriate for sensitive tokens because unencrypted application preferences may be exposed through backups or privileged device access.

On iOS, Keychain data may survive application uninstallation. On Android, removing the device lock screen may invalidate authentication-bound encryption keys, depending on their configuration.

## Level 4 — Offline Cache

UsersCache stores the last successful API response in users.json inside the application Documents directory.

When a network request fails with NoConnectionException, UserRepository attempts to load the saved users.

If cached data is available, the application displays a stale-data banner and provides a Retry button.

If there is no saved data, the application displays a connection error.

The Temporary directory is unsuitable because the operating system may delete its contents.

## Level 5 — Device Permissions

The camera permission is requested only when the user presses Take photo.

Permission responses are handled individually:

- Granted: open the camera.
- Denied: display an explanatory message.
- Permanently denied: display a dialog with an Open settings button.
- Restricted or limited: explain the access restriction.

Cancelling image selection returns null and is handled safely.

The selected profile image is copied to the application Documents directory, and its path is saved in preferences.

On iOS, the camera permission prompt normally appears once. After denial, the user must change permission in Settings. The additional Photos permission state is limited access.

The application uses url_launcher to open email addresses, telephone numbers and websites. Failed launch attempts display an explanatory message.

## Conclusion

This practice demonstrates persistent settings, secure authentication storage, offline caching, runtime permissions and safe interaction with native device APIs.

The application was successfully launched on a physical Android device.
# Practice 13 — Where Things Go

## Level 1 — Feature-first Architecture

The application is organized into core and feature folders.
Screens, models, repositories and reusable widgets have
separate responsibilities.

The tool/check_layers.sh script checks architectural boundaries.
HTTP dependencies belong to the data layer, not the UI.

## Level 2 — Interfaces and Dependency Injection

UserRepository defines the getAll, getById and create contract.

HttpUserRepository works with the REST API and local cache.
FakeUserRepository provides controlled test data.

UsersModel receives its repository through constructor injection.
main.dart is the composition root.

Without dependency injection, the arrange step of the unit test
would be difficult because the model would construct its own
network dependency.

## Level 3 — Unit Testing

Tests cover:
- JSON serialization and deserialization
- Nested User, Address and Geo models
- Invalid JSON field types
- UsersModel loading and error handling
- City filtering
- Cached data state
- HTTP 404 and 500 responses
- SocketException
- Repository methods

MockClient replaces real HTTP requests during testing.

Tests follow Arrange, Act, Assert.

## Level 4 — Widget Extraction

Extracted widgets:
- UsersHeader
- CityFilter
- UserTile
- OfflineBanner
- UsersEmptyView
- UsersErrorView
- LoginHeader
- LoginFields
- LoginButton

Separate widgets support const constructors, independent
rebuild scopes, reuse and isolated testing.

Widget test experiment:
Changing Retry to Try again caused the widget test to fail.
The failing expectation was reported at
users_screen_test.dart, line 60.

After restoring Retry, all tests passed again.

## Level 5 — Debugging

### Reproduced error

type 'double' is not a subtype of type 'String' in type cast

Stack trace:
package:practice_12/features/users/geo.dart 9:37
new Geo.fromJson

test/features/users/geo_test.dart 13:21
main.<fn>

### Analysis

The latitude field was intentionally changed from a String
to a double.

The first application frame points to Geo.fromJson,
line 9, column 37.

The recorded trace was produced by a unit test.

### Fix

Geo.fromJson remains strict because the server response
must follow the expected data contract.

The repository catches TypeError and maps it to:

BadResponseException('users: lat is not a String')

UsersModel handles the exception instead of allowing
an uncontrolled crash.

The repository is the correct place to translate parsing
failures into application-level exceptions.

### Regression testing

Regression tests verify that malformed latitude data
produces BadResponseException and is handled by UsersModel.

## Latest verified results

- Flutter analyze: No issues found.
- Flutter test: 23 tests passed.
- Dart format: 36 files, 0 changed.
- Architecture check: no violations reported.
## Practice 14 — release notes


- 1.0.1 is the human-facing version; 2 is the build number. Increase the build number on every store upload.
- Build-time values are constants, unlike shared preferences, which are mutable at runtime. Developer host controls are debug-only to avoid accidental production changes.
- The signing key must stay private. A leaked self-managed app signing key may permit unauthorized signed updates; Play App Signing separates the upload key from the app signing key.
- History cleanup examples (do not run unless a secret was committed): `git filter-repo --path PATH --invert-paths` then coordinated `git push --force-with-lease`. Rotate compromised credentials first.
- Obfuscated stack traces need the exact corresponding build symbols. Example: `flutter symbolize -i crash.txt -d releases/1.0.1+2/symbols/app.android-arm64.symbols`.
- Keystore backup location (not password): [record actual backup].
- Release certificate verification: [record actual output].
- Debug APK size: [measure]. Arm64 release APK size: [measure].
- Real phone, mobile data, offline cache, camera denial, rotation: [record actual results].
- GitHub Release URL: [record].
