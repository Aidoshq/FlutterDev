# Practice 08 — A Little of Everything

A Flutter reading list app reviewing Dart collections, state management, responsive layout, typed navigation, and form validation.

## Run

```sh
flutter pub get
dart format .
flutter analyze
flutter test
flutter run -d chrome
```

## Features

- Five seeded books, 1220 pages, four unread at startup.
- All / Unread / Read filters, checkboxes and live statistics.
- Themed book cards with overflow-safe text.
- Book detail screen with a read toggle and confirmed deletion.
- Add book form with four validators and an optional year.

The app stores its data in memory; persistence is not required for this practice.

## Submission screenshots

- `screenshot_list.png`: Unread filter with the long title visible (use a phone-sized viewport).
- `screenshot_form.png`: empty form after pressing Save, showing three validation messages.

## Verification

Run the commands above and perform the UI checks on your machine. The source archive does not include generated screenshots or claimed execution results.
