# ShopTrail

A small offline-first Flutter app for field agents visiting shops. Log the shop,
outcome, and an optional note; see today's visits and each visit's sync status.
Every visit is saved to SQLite before the form reports success.

<img src="docs/screenshots/offline.png" alt="ShopTrail with a saved visit pending sync in airplane mode" width="300">

## Run

### Try the Android build or watch the demo

- [Download the Android evaluation APK](https://github.com/kasuchva97/ShopTrail/releases/download/v0.1.0/shoptrail-v0.1.0-debug.apk)
- [Watch/download the screen recording (MP4, 2:32)](https://github.com/kasuchva97/ShopTrail/releases/download/v0.1.0/shoptrail-demo.mp4)
- [Release details and assets](https://github.com/kasuchva97/ShopTrail/releases/tag/v0.1.0)

The recording shows a visit saved offline, the app closed and reopened with the
visit and note retained, and a switch to Normal followed by successful sync.
At about **1:18** the visit is pending; at **1:48** it remains available after
reopening; at **2:22** it is synced. The original recording is silent and unedited.

The APK is a debug-signed evaluation build, not a store release. Android may ask
you to allow installation from the app used to download it. Sync uses the local
demo endpoint; no cloud account or server is required.

### Run from source

Prerequisites: Flutter **3.41.9** / Dart **3.11.5** (the tested versions), the
Android SDK and a running Android emulator or USB-connected Android phone.
For iOS, use macOS with Xcode and a simulator. No store account or server is needed.

From the repository directory:

```sh
flutter run
```

Flutter resolves dependencies automatically. Select the Android/iOS device if
prompted. With multiple devices, use `flutter devices` and `flutter run -d <id>`.
The app targets Android and iOS; a browser is not a supported run target.

## Try the offline flow

1. Open the sliders icon at the top right and choose **Simulate offline**.
2. Tap **Log a visit**, enter a shop, select an outcome, and save.
3. The visit appears as **Pending sync** immediately.
4. To check persistence, enable actual airplane mode, close/force-stop the app,
   and reopen it. The visit is still there. Demo settings alone reset on restart.
5. Disable airplane mode and choose **Normal** in demo controls. Pending visits
   sync automatically when due; **Retry now** bypasses the retry wait.
6. Choose **Simulate server failure**, save another visit, and watch the failure
   count and retry deadline. Return to **Normal** to let the upload succeed.

Pull down on the list to retry manually. A pending count across **all days** is
shown, even though the journal displays only today's visits.

## Where does the data go?

```text
Visit form → SQLite visit / durable pending row → Sync worker → Local stub receipt
                                                        ↓ acknowledgment
                                                 Mark visit synced
```

The fake endpoint is `LocalStubEndpoint`. It stores receipts in a separate table
on the same phone. **Nothing is uploaded to a cloud service.** “Synced” means the
stub acknowledged that visit. The UI labels this as a local demo endpoint.

The sync worker runs while the app is in the foreground, checks again on startup
and resume, and retries failures with persisted exponential backoff (5 seconds
up to 5 minutes). Real connectivity changes trigger attempts; having Wi-Fi alone
is not proof that a real server is reachable. Requests time out after 10 seconds.

Each visit has a stable UUID. The stub deduplicates by that ID, so retrying after
a lost acknowledgment cannot create duplicate receipts. An upload is marked
synced only when the returned ID matches the saved visit.

## Check the work

```sh
flutter analyze
flutter test --reporter expanded
flutter build apk --debug
```

The 13 automated tests cover SQLite persistence after reopening, persisted
retry deadlines, offline/reconnect behavior, increasing backoff, manual retry,
concurrent sync calls, older pending visits, mismatched acknowledgments,
timeouts, duplicate-safe receipts, form validation, local-save failure, and
loading saved visits without waiting for a stalled connectivity probe.

GitHub Actions runs formatting, analysis, tests, and an Android debug build on
both branches and on pull requests into `main`. It uploads the debug APK as a
workflow artifact. The debug APK is for evaluation, not store distribution.

Validated locally: static analysis passed, all 13 tests passed, and the Android
debug APK built and installed on an API 36 emulator. An offline visit retained
its shop, outcome, note, and pending state after force-stop and an APK update
without clearing application data.
After simulated server failures and a later restart, the same visit synced
successfully with zero pending uploads and exactly one stub receipt. The queue
also recovered the visit after the device's calendar date changed.

## Code map

| Location | Responsibility |
| --- | --- |
| `lib/data/` | Visit model, SQLite schema, daily queries, durable queue |
| `lib/sync/` | Endpoint boundary, local stub, retry and acknowledgment logic |
| `lib/app_controller.dart` | App lifecycle, connectivity, sync triggers |
| `lib/screens/` | Today's visits and visit form |
| `test/` | Storage/sync tests and form widget tests |
| `docs/DECISIONS.md` | Design decisions, limitations, and next steps |

## Branch workflow

- `main`: the working, tested baseline.
- `surya_kanteti`: the starting point for experiments and new features.

Start future changes on `surya_kanteti`. Run the checks above, open a pull request
into `main`, review it, and merge after checks succeed. The two branches start
from the same working implementation.

```sh
git switch surya_kanteti
# Make a change, then run the checks above.
git add <changed-files>
git commit -m "Describe the feature"
git push origin surya_kanteti
gh pr create --base main --head surya_kanteti
```

## What I would change next

**Replace the stub with a real authenticated, idempotent backend.** Then add
OS-managed background syncing and randomized retry jitter. The current app
resumes pending work when reopened; it does not promise uploads while closed.

Photos are intentionally omitted from the core scope. The screen recording is linked above.
Local data survives app restarts, but not uninstalling, clearing app data, or
losing the phone. iOS requires separate validation on macOS.
