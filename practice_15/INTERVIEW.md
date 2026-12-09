# Interview Day — junior Flutter preparation

These are 20 rehearsal questions based on Practices 8–14, not a verified copy of the lecture's question bank (only positions 10 and 14 are specified in the assignment). Each answer has three sentences. Add a star after a timed answer takes over 40 seconds or starts with “it depends”. File references are relative to the indicated practice.

## 1. What is Flutter?
Flutter is a UI toolkit for building applications from a shared Dart codebase. In `practice_14/lib/main.dart`, MaterialApp defines the app's theme and starting screen. Flutter builds a widget tree and updates its rendered elements when widget configurations change.

## 2. StatelessWidget vs StatefulWidget?
A StatelessWidget has no separate mutable State object, whereas StatefulWidget creates one. In `practice_08/lib/library_screen.dart`, LibraryScreen uses State to own the book list and filter. A StatelessWidget can still rebuild when inherited dependencies change, and a State survives compatible widget rebuilds.

## 3. What is setState?
setState tells Flutter that local state has changed and schedules a rebuild. In `practice_08/lib/library_screen.dart`, toggling a book uses setState to update the reading status. Mutating the value alone does not schedule a rebuild, and the setState callback must be synchronous.

## 4. What is null safety?
Null safety separates nullable types from non-nullable types in Dart. In `practice_08/lib/models/book.dart`, a book's year is optional using int?. The null-aware operator ?? supplies a fallback without forcing a potentially unsafe assertion.

## 5. How do Flutter layout constraints work?
Parents send constraints down, children choose sizes within them, and parents position children. In `practice_08/lib/widgets/book_tile.dart`, Expanded limits the title column to the available row width. Without that constraint, long text may overflow even when maxLines is set.

## 6. How does Navigator return a result?
Navigator manages a stack of routes and returns a Future for a pushed route. In `practice_08/lib/library_screen.dart`, the list awaits a BookAction from DetailScreen. Popping with a typed result lets the parent own state changes while a normal Back can return null.

## 7. How do forms validate input?
Form groups fields and runs their validators when validate is called. In `practice_08/lib/add_book_screen.dart`, the form checks title, author, pages and optional year. Controllers belong to State and must be disposed when the screen is removed.

## 8. What is Future and async/await?
A Future represents one eventual value or error, while await suspends the current async function until it completes. In `practice_10/lib/api/fake_api.dart`, Future.delayed simulates a slow request. Await does not make CPU-intensive synchronous code nonblocking; such work can still block the isolate.

## 9. What is ChangeNotifier?
ChangeNotifier is a listenable object that notifies subscribers when its state changes. In `practice_14/lib/features/settings/settings_model.dart`, changes to dark mode and city are published with notifyListeners. It separates state management from widgets but requires explicit notification after meaningful changes.

## 10. What is the difference between watch, read and select?
Provider's watch subscribes to changes, read retrieves a value without subscribing, and select subscribes to a selected projection. In `practice_14/lib/main.dart`, App watches SettingsModel and AuthModel, while the UsersModel provider reads its repository. select can reduce rebuilds when unrelated fields change, provided the selected value has meaningful equality.

## 11. What is FutureBuilder?
FutureBuilder builds UI from the latest snapshot of a Future. In `practice_10/lib/students_future_screen.dart`, a stored Future supports loading, error and result states. Creating the Future inside build can restart the operation when unrelated UI state changes.

## 12. What is a Stream and why cancel a subscription?
A Stream produces a sequence of asynchronous events. In `practice_10/lib/countdown_screen.dart`, the manual countdown listens to events and cancels its subscription in dispose. StreamBuilder manages its own subscription, while a manual listener must be cleaned up by its owner.

## 13. What is a REST repository?
A repository exposes domain operations and hides the data source from UI code. In `practice_14/lib/features/users/users_repository.dart`, the HTTP repository works with ApiClient and the users cache. An interface allows a fake implementation to replace network access for tests and demonstrations.

## 14. What is the difference between JSON int and double?
Dart's JSON decoder can represent JSON numbers as int or double depending on their representation. In Practice 11's user model (`practice_11/lib/features/users/user.dart`), geographic coordinates arrive as strings and must be parsed into doubles. For numeric JSON fields that can have either numeric representation, converting through num.toDouble is safer than casting directly to double; strings still require parsing.

## 15. How are HTTP errors handled?
HTTP status codes and transport failures describe different kinds of unsuccessful requests. In `practice_14/lib/core/api/api_client.dart`, 404 maps to NotFoundException and server failures map to ServerException. A ten-second timeout bounds the client's wait and maps to NoConnectionException rather than leaving a spinner indefinitely.

## 16. Why use mounted after await?
mounted indicates whether a State or BuildContext still belongs to the widget tree. In `practice_08/lib/detail_screen.dart`, context.mounted is checked after the delete dialog completes. A repository or ChangeNotifier is not a widget State and should not depend on BuildContext for its business logic.

## 17. How does offline caching work?
Caching stores previously retrieved data locally so it can be reused when a request fails. In `practice_14/lib/features/users/users_cache.dart`, the users cache is separate from the screen. Cached data can be stale, so the UI should distinguish an offline result from a fresh server response.

## 18. Shared preferences vs secure storage?
Shared preferences store ordinary settings while secure storage is intended for sensitive values. In `practice_14/lib/features/settings/settings_model.dart`, preferences hold UI settings, while `lib/core/storage/secure_store.dart` handles the token. A locally stored demo token does not turn simulated authentication into real server-side authentication.

## 19. What is dependency injection and how do you test it?
Dependency injection supplies collaborators from outside a class instead of creating them internally. In `practice_14/lib/main.dart`, UsersModel receives a UserRepository through Provider, and `test/core/api/api_client_test.dart` checks client behavior. Fakes or mock clients allow deterministic success and failure tests without depending on a live network.

## 20. What makes an Android release different from debug?
A release build is optimized and signed for distribution, with a stable application ID and version. In `practice_14/android/app/build.gradle.kts`, release uses the custom signing configuration, and `lib/core/env.dart` reads build-time settings. ABI-split APKs target specific architectures, and obfuscated builds require matching symbols to interpret stack traces.

# Three stories

## Bug story — the missing application bundle
During Practice 14, all three release APKs were built, but Flutter reported that it could not strip native debug symbols when building the AAB. My first focus was the strip error itself rather than the SDK installation. The useful clue came from `flutter doctor -v`: Android command-line tools were missing and license status was unknown. After installing Android SDK components and resolving the toolchain checks, the AAB build succeeded at 52.3 MB. My new habit is to inspect the toolchain and exact failing build step before changing working application code.

## Design decision — repository interface
I kept the users screen independent of HTTP by using a repository interface and injecting it into UsersModel. The alternative was to issue HTTP calls directly in widgets, which would couple rendering to network details and make offline demonstrations and tests harder. In Practice 14, Env.useFakes selects FakeUserRepository or HttpUserRepository at startup while the UI continues using the same interface. This is why the app can display local demo users without network requests. The cost is a few additional classes, but the boundaries make testing and future changes easier.

## What I would do differently
Next time I would verify the Android release toolchain earlier, and run a signed smoke-test build before the final week. In Practice 14 the debug app and release APK worked, but the AAB validation revealed missing SDK command-line tools. I would also maintain the release checklist from the first build, keeping version-specific artifacts and real verification notes together. This would make the last release less dependent on troubleshooting during submission. I would still keep the key and passwords outside Git.
