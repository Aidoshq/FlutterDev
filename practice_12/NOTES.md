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