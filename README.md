# Customer Directory

**Complete project:** Download [Customer_Directory_Flutter.zip](Customer_Directory_Flutter.zip), extract it, and run the commands below from the extracted customer_directory folder. The archive includes Android, iOS and web platform scaffolds. The lib and test folders in this repository are available for direct code review. Static analysis and all seven tests passed, and the Flutter web build was verified. Native Android/iOS builds were not run.

A Flutter take-home app for browsing and searching a customer directory using the public DummyJSON Users API. No credentials or API keys are required.

## Run locally

Install Flutter (tested tooling: Flutter 3.35.7 / Dart 3.9). From the project root:

```sh
flutter pub get
flutter run -d chrome
```

For Android, start an emulator or connect a device, then run `flutter devices` and `flutter run -d <device-id>`. An internet connection is needed to fetch customers and profile photos.

```sh
flutter analyze
flutter test
```

## Implementation

- **List:** Shows a photo, full name, email and company. Scroll near the bottom to load 20 more. Pull down to refresh, or use the toolbar refresh button on desktop.
- **Search:** Waits 350 ms after typing, uses the search endpoint, and resets to the first page. Clearing restores the unfiltered list. Search follows DummyJSON's matching behavior.
- **Details:** Fetches a record by ID and shows phone, address, company and job title. Failed requests can be retried; unavailable fields and images have fallbacks.
- **States:** Initial loading, refreshing, loading more, no results and errors have separate UI states. A failed next page preserves previously loaded results and retries the same offset.
- **Layout:** Uses system light/dark mode and caps the content width on wide screens.

## Why ChangeNotifier?

There are two independent screens, each with a single controller and a small amount of state. Flutter's built-in `ChangeNotifier` and `ListenableBuilder` make ownership and disposal explicit without adding a state-management package. The UI has no HTTP or JSON code. Both controllers depend on a `CustomerRepository` interface, so tests supply a fake instead of hitting the network.

A request generation counter prevents older responses from overwriting a newer search or refresh. A separate pagination guard prevents two scroll events from requesting the same offset at the same time. The offset uses the number of records returned by the server, not the number of rows after deduplication.

## Tests

Unit tests check page offsets, overlapping requests, stale responses and pagination retry. Widget tests cover initial error and recovery, navigation to details, the search debounce, and empty results.

## Assumptions and improvements

- Results are ordered and matched by DummyJSON. Changing or clearing the search resets pagination; refreshing keeps the active query.
- The app does not persist customer data. It can keep the currently displayed list during a failed refresh, but a cold start offline requires reconnecting and retrying.
- Requests time out after 12 seconds. Stale responses are ignored rather than cancelled. With more time, add transport-level cancellation, persistent offline caching with expiry, and device-level integration tests for spotty connectivity.
