# Practice 11 — A Real Server
Flutter app with JSONPlaceholder, typed models, repository, injected HTTP client, Provider, error views and New user form.

Create a Flutter project named `users_api`, copy these files into it, then run:

```sh
flutter pub add http provider
flutter pub get
dart format .
flutter analyze
flutter test
flutter run
```

Use a native target (Android emulator or phone) for DevTools Network screenshots. Android release builds need the INTERNET permission in the main AndroidManifest.xml (debug Flutter templates include it in the debug manifest). For macOS, enable the com.apple.security.network.client entitlement for debug/profile and release if using that target.

Use `bash inspect_api.sh` for Level 1 and see NOTES.md for the required hands-on experiments. The optional `--dart-define=API_PROBE=true` prints repository probe results before runApp. No writes persist on JSONPlaceholder.
