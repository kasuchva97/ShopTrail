# Implementation notes

## Start with the durable write

A visit and its pending sync state are one SQLite row. Saving is one insert;
there is no gap between saving a visit and adding it to a separate queue. The
form closes only after that insert completes. Storage failures leave the form
intact. Upload failures never undo a saved visit.

## Keep the sync worker independent

`SyncEngine` receives a store, endpoint, connectivity predicate, and clock.
Tests use an actual temporary SQLite file and a controlled clock rather than
sleeping through backoff. `AppController` handles lifecycle, connectivity, and
UI notifications. No state-management dependency is needed for these two screens.

One worker drains the queue at a time. Pending rows from **all dates** are
eligible. A stable visit UUID is the idempotency key, and an acknowledgment must
match it. If a request succeeds but its acknowledgment is lost, retrying the
same ID is safe. A timeout cannot cancel a server-side write; idempotency is
therefore required even when the client serializes requests.

Retries wait 5, 10, 20, 40, 80, 160, then 300 seconds. The attempt count and next
deadline live in SQLite. A two-second foreground timer checks for due work.
Startup, app resume, connectivity changes, and saves also trigger checks.
Manual retry bypasses the deadline, but never bypasses known offline mode.

## Be explicit about the stub

`LocalStubEndpoint` writes a receipt to `stub_receipts` in the same on-device
database, with `visit_id` as its primary key. This makes the demonstration
deterministic and duplicate-safe without a second process or account. It is
**not a cloud backup** and does not verify Internet reachability. Real device
connectivity gates requests; the demo menu can additionally simulate offline
mode or a failing server. “Synced” means the local stub acknowledged the visit.

Replace `VisitEndpoint` with an authenticated HTTP adapter and enforce a unique
visit ID on the real backend. Preserve local persistence and the queue design.

## Deliberate scope

- Android and iOS project targets; no web or desktop support is claimed.
- Immutable visits, with no edit/delete conflict protocol.
- The list shows today in the device's local timezone. Older rows remain stored
  and are still synced; browsing history is a future feature.
- Foreground retry only. Mobile operating systems can suspend/kill apps, so no
  promise of continuous background execution is made.
- Device loss, uninstalling, or clearing application data can remove local data.
- Demo mode resets on restart; saved visits and retry deadlines do not.
- Photos remain outside the core implementation. A screen recording and an
  evaluation APK are available through the release links in the README.

## What I would change next

First replace the stub with a real idempotent API and add acknowledgment-loss
contract tests against that server. Then add OS-managed background work,
randomized retry jitter, authentication, and a visible history view. A real
deployment also needs its own signing and data-protection requirements.
