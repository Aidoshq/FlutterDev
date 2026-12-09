# Practice 11 — A Real Server

## Level 1 — Inspect the wire
Source: https://jsonplaceholder.typicode.com/users/1 and /users (GET bodies inspected).
The GET collection contains 10 users. The response is a JSON array; /users/1 is an object.
The observed data includes nested address, address.geo and company objects. No null values were observed in the standard sample; the model intentionally permits missing/null website only.

| Field | JSON type | Dart type | Nullable? |
|---|---|---|---|
| id | number (integer) | int | No |
| name | string | String | No |
| username | string | String | No |
| email | string | String | No |
| address | object | Address | No |
| phone | string | String | No |
| website | string | String? | Yes (model policy) |
| company | object | record + companyBs | No |

### Address
| Field | JSON type | Dart type | Nullable? |
|---|---|---|---|
| street | string | String | No |
| suite | string | String | No |
| city | string | String | No |
| zipcode | string | String | No |
| geo | object | Geo | No |

### Geo
| Field | JSON type | Dart type | Nullable? |
|---|---|---|---|
| lat | string | double | No |
| lng | string | double | No |

### Company
| Field | JSON type | Dart type | Nullable? |
|---|---|---|---|
| name | string | String | No |
| catchPhrase | string | String | No |
| bs | string | String (companyBs) | No |

The actual API also has company.bs. It is preserved separately so the required two-field record is retained and toJson does not drop the field.

| Request | Expected status/body | Actual status/body |
|---|---|---|
| GET /users | 200; array of 10 | Inspect curl output |
| GET /users/1 | 200; object | Inspect curl output |
| GET /users/999 | 404; {} | Inspect curl output |
| POST /users | 201; submitted fields and generated id (normally 11) | Inspect curl output |
| GET /users?id=3 | 200; array of 1 | Inspect curl output |

Run `bash inspect_api.sh` and record observed statuses, Content-Type and body in this table. The script saves the raw responses in api_observations.txt.

## Level 2 — JSON model
Geo parses coordinate strings to doubles. toJson converts them back to strings. User equality and hashCode use id. phoneDigits strips non-digits except +. Main prints a parsed sample before runApp.
Intentional bad-cast experiment: change the lat cast to `json['lat'] as double`, run and record the error, then restore. Change sample id to a string and restore after recording the error.

## Level 3 — Repository
Only ApiClient and UserRepository import package:http. ApiClient.live() constructs the transport, resolving the assignment's conflicting main.dart http.Client() and two-import requirements. The constructor still accepts an injected http.Client. HTTP status is checked before parsing. A timeout or client/socket failure maps to NoConnectionException.
Run the optional startup probe: `flutter run -d <device> --dart-define=API_PROBE=true`. Expected: ten names, not found, and created id 11. Record actual output after running. Temporarily bypass the 404 mapping (allow the response to reach the decoder) and observe BadResponseException, then restore.

## Level 4 — Provider
UsersModel owns loading, error and items; Consumer rebuilds the screen. The error switch is exhaustive. Removing the BadResponseException branch should cause a compile-time exhaustiveness error; restore after testing. Change the host in ApiClient.live() temporarily and verify Offline, then restore.

## Level 5 — Network experiments
| Test | Expected | Actual measured time |
|---|---|---|
| Airplane mode | Offline quickly | Not measured yet |
| Wi-Fi with no internet | Offline after about 10 s if request hangs | Not measured yet |

Use DevTools Network on a native Flutter target. Save screenshot_timeout.png and screenshot_200.png in the project root. Save the New user form twice rapidly and confirm only one POST per in-flight save. JSONPlaceholder simulates writes; newly created users are displayed locally and are not persisted by the remote server.

## Final verification
- dart format .: pending local run
- flutter analyze: pending local run
- flutter test: pending local run
- Native network screenshots and timings: pending
