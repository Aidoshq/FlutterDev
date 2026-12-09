# Users — a Flutter REST client

A mobile client for browsing user profiles with city filtering, offline cache, demo authentication and customizable themes.

| User list | Offline state |
|---|---|
| ![list](docs/list.png) | ![offline](docs/offline.png) |

## Run it

From the repository root:

```bash
cd practice_14
flutter pub get
flutter run --dart-define=USE_FAKES=true
flutter run --dart-define-from-file=env/prod.json
```

Release APK (ARM64): [Releases](https://github.com/Aidoshq/FlutterDev/releases) — try it on a compatible Android phone.

## Architecture

- `practice_14/lib/features/` — screens, ChangeNotifier models and repositories by feature.
- `practice_14/lib/core/api/` — ApiClient, HTTPS, a ten-second timeout and typed API exceptions.
- Repository interfaces support HTTP and fake implementations for testing and demos.
- Shared preferences store settings; secure storage handles the demo token; file cache supports offline data.
- `flutter test`: 23 tests passed in the original Practice 14 release verification; rerun for the current revision.

## Team

| Area | Owner | Reviewer |
|---|---|---|
| Users client, release packaging | Aidana Mukhadilova | Not yet recorded |

## Decisions

- Store the Future instead of starting it on each rebuild (Practice 10).
- Keep HTTP behind the repository interface (Practices 11–14).
- Preserve the same application ID and signing key for updates (Practice 14).
- Keep release symbols and signing credentials out of Git.

Additional interview materials: [Practice 15](practice_15/README.md).
