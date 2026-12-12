# Kitap — Your Next Chapter

Kitap is a Flutter mobile application that combines digital reading,
personal library management, and book exchange between users.

Developed as a Flutter Development Final Project.

## Features

### Authentication and Profile
- Email and password registration and login
- Firebase Authentication
- Editable user profile and profile photo
- City detection using geolocation
- Persistent authentication session
- Account-specific data storage

### Book Catalogue
- Real REST API integration with Gutendex
- Book covers, authors and descriptions
- Search and genre filtering
- Loading, empty and error states
- Offline catalogue caching

### Digital Reader
- Full-text books from Project Gutenberg
- Chapter-based navigation
- Adjustable font size and reading themes
- Reading progress tracking
- Bookmarks and text highlighting
- Offline reading for bundled and downloaded books

### Personal Library
- Add and remove books
- Track reading progress
- To Read, Reading and Finished categories
- Local persistence and cloud synchronization

### Book Swap
- Create, edit and delete book exchange listings
- Browse books offered by other users
- Specify preferred books for exchange
- Private real-time chats
- Firebase Firestore security rules

### Additional Features
- Daily reading reminders
- Android notification permissions
- Custom splash screen and application icon
- Custom navigation bar

## Technology Stack

| Technology | Purpose |
|---|---|
| Flutter | Mobile UI |
| Dart | Programming language |
| Provider | State management |
| ChangeNotifier | Reactive UI updates |
| Firebase Auth | User authentication |
| Cloud Firestore | Cloud storage and real-time chats |
| SharedPreferences | Local persistence |
| HTTP | REST API requests |
| Gutendex API | Book catalogue |
| Project Gutenberg | Book content |
| Geolocator | Location services |
| Geocoding | City detection |
| Image Picker | Profile photos |
| MethodChannel | Native Android reminders |

## Architecture

The project follows a feature-based layered architecture
with the Repository pattern.

```text
lib/
├── core/
│   ├── storage/
│   ├── theme/
│   └── widgets/
├── features/
│   ├── account/
│   ├── catalogue/
│   ├── library/
│   ├── reader/
│   └── swap/
├── firebase_options.dart
└── main.dart
```

The main data flow is:

```text
UI → ChangeNotifier → Repository → Data Source
```

Data sources include REST APIs, local storage and Firebase.

## Security

- Firebase UID identifies each authenticated user.
- Personal cloud data is restricted to its owner.
- Only listing owners can edit or delete their listings.
- Private chats are restricted to their participants.
- Passwords are managed by Firebase Authentication.
- Location coordinates are not stored in user profiles.

## Installation

### Run from source

```bash
git clone https://github.com/Aidoshq/FlutterDev.git
cd FlutterDev/kitap_final
flutter pub get
flutter run
```

### Build Android APK

```bash
flutter build apk --release
```

APK output:

```text
build/app/outputs/flutter-apk/app-release.apk
```

The release APK is intended for distribution through GitHub Releases.

## Testing

```bash
flutter analyze
flutter test
```

Test coverage includes:
- Widget rendering
- Library persistence
- Reader functionality
- Chapter navigation
- Text highlighting

## Platform

Android is the primary target platform.
Development and testing were performed using Android Studio
and a physical Android device.

## Data Sources

- https://gutendex.com/
- https://www.gutenberg.org/
- https://openlibrary.org/

## Author

Aidana Mukhadilova

Information Systems

Flutter Development — Final Project, 2026

**Kitap — Your Next Chapter.**
