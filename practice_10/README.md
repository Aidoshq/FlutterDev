# Students Async — Practice 10

Flutter practice: fake asynchronous API, four UI states, FutureBuilder, countdown streams, and safe saving.

## Setup (source overlay)

Create the platform project on your machine using `flutter create students_async`.
Copy this archive's `lib/`, `pubspec.yaml`, `analysis_options.yaml`, `NOTES.md` and `README.md` into the generated project, replacing the corresponding files. Copy the included `test/widget_test.dart` over the default counter test.

Run `flutter pub get`, `dart format .`, `flutter analyze`, and `flutter run -d chrome` (or use a connected device).

## Verification

- By hand: wait for the list; press the reload icon twice (on a fresh app) to get the third request's error; press Retry to recover. For the empty state, temporarily change the home API to FakeApi(empty: true).
- FutureBuilder: open, wait, and toggle Compact ten times. Verify that only one fetch is logged. To test the error and Retry, temporarily force FakeApi.fetchStudents to throw, then restore it.
- Countdown: select B and leave at 7; verify logging stops. Repeat with A.
- Save: on a fresh app, open By hand and save; reopen and save again. The second save fails and shows a SnackBar. The API instance persists in HomeScreen to keep the save counter across visits.
- Fill in NOTES.md with actual console evidence. The deliberate broken-code experiments are not enabled in the final source.

No Flutter SDK was available in the source preparation environment; local build, analyze, formatting and screenshots are pending.
