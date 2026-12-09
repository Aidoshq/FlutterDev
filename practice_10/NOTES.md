# Practice 10 — The Data Arrives Later

## Level 1 — Fake API
Expected order: A, C, B, 6 students.
Actual order: [record console output].

Future.delayed does not block the event loop.
Every third request throws NoConnectionException.

## Level 2 — Manual State Management
Four states: Loading, Error, Empty, Data.

Expected error without mounted:
setState() called after dispose()

The mounted check prevents updates to disposed widgets.

## Level 3 — FutureBuilder
The Future is stored in a field.
Changing the compact Switch does not create
a new API request.

## Level 4 — Countdown
Without cancel(): the stream continues after leaving.
With cancel(): the subscription stops.
StreamBuilder manages its subscription automatically.

## Level 5 — Error Handling
Expected unhandled error:
Unhandled Exception: Bad state: server rejected 6

The Save button awaits the API response,
handles StateError and prevents duplicate requests.
Navigation occurs only after successful saving.

## Verification
- Flutter analyze: No issues found.
- Flutter test: All tests passed.