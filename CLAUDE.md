# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project

Flutter app, package name `vivapro`, app-facing name **"Reach"**, tagline "Stay close to who matters" (formerly "Loop"; see `MaterialApp.title` and the root widget `ReachApp` in [lib/core/app.dart](lib/core/app.dart)). It helps users maintain relationships with favorited contacts via reminders, relationship-health scoring, and insights.

## Commands

```bash
flutter pub get                        # install dependencies
flutter run                            # run on a connected device/simulator
flutter analyze                        # static analysis (flutter_lints, see analysis_options.yaml)
flutter test                                            # run all tests
flutter test test/relationship_state_engine_test.dart   # run a single test file
TZ=Europe/London flutter test                           # also exercises the daylight-saving test case
```

Tests never open an Isar instance: `RelationshipStateEngine.clock` is a `@visibleForTesting` hook for pinning "now" — set it in `setUp` and restore `DateTime.now` in `tearDown`.

Isar models (`@collection` classes with a `part '*.g.dart'`) need code generation after changes:

```bash
dart run build_runner build --delete-conflicting-outputs
```

The build ends in `[SEVERE] Failed` even when it worked: the old `isar_generator` can't parse dot shorthands (e.g. `.center`) in some widget files. That's harmless as long as no *model* file is listed; check the `.g.dart` diff. Don't use dot shorthands in model files.

Models requiring generation: `FavoriteContact`, `ScheduleCall`, `ActivityLog`, `UserProfile`, `CalendarEvent` (see registration in [lib/main.dart](lib/main.dart)).

## Architecture

### Storage: local-first with Isar

The **local Isar database is the single source of truth** — there is no Firebase/Firestore backend despite mentions in older docs (see Documentation caveats below). Isar is opened once in `main()` and injected via Riverpod's `isarProvider` override; each feature's `data/` layer exposes its own cache service (e.g. `favorite_cache_service.dart`, `schedule_cache_service.dart`, `event_cache_service.dart`) that wraps Isar queries for its collection.

Cloud backup (Google Drive, via `google_sign_in`/`googleapis`) is a strictly one-way, opt-in mirror of local data — never a live sync source. Design rules for this are documented in [DRIVE.md](DRIVE.md) and [BACKUP.md](BACKUP.md) (near-duplicate specs): local → Drive only, no cloud listeners, restore is a manual/explicit full replace, derived data (insights, relationship state, UI state) is never backed up and is always recomputed after restore. Implementation lives in `lib/core/services/google_drive_service.dart` and `lib/features/backup/` (`BackupBloc`, `BackupService`, `BackupWorker`) — treat the two markdown specs as the intended design, not a guarantee of current completeness; verify against the code before relying on specific behavior.

### State management: Riverpod + Bloc, split by role

- **Riverpod** (`Provider`, `StreamProvider`) for services, repositories, and data streams — e.g. `contactsRepository`, `scheduleCallManagerProvider`, `isarProvider`.
- **Bloc/Cubit** (`flutter_bloc`) for feature-level UI state/business logic — `ActivityBloc`, `ChatBloc`, `MessageBloc`, `ScheduleCallBloc`, `CalendarEventBloc`, `BackupBloc`. All are wired up via `MultiBlocProvider` in [lib/core/app.dart](lib/core/app.dart).
- A couple of legacy `ChangeNotifierProvider`/`provider` usages remain (e.g. `AddFavoritesProvider`, wrapped around the app in `app.dart`) for narrower, older state. Don't add new ones — the project rules say to avoid legacy providers.

### Feature-first layout

The intended shape of each `lib/features/<feature>/` is roughly:
- `data/` — Isar collection models (`*.dart` + generated `*.g.dart`) and cache services that talk directly to Isar.
- `dom/` (or `domain/`) — an abstract "manager"/use-case interface plus a concrete implementation that combines the cache service with side effects (e.g. `ScheduleCallManager` wraps `ScheduleCacheService` + `NotificationService`). Repository/manager methods return `Either<Failure, T>` (via `dartz`) (`lib/core/failures/failure.dart`) rather than throwing. This is the target for new repository code, but not yet universal: it's used in `activity`, `schedule_call`, `events`, `messaging` and `BackupWorker`; `contacts` does not use it.
- `presentation/` — `bloc/` (events/state/bloc), `pages/`, `widgets/`, sometimes `providers/`.

In practice the layout varies by feature: `contacts`, `messaging`, `in_app_notifications` and `profile` have a top-level `repositories/` folder; `profile` uses `logic/` instead of `dom/`; `backup` keeps `bloc/` at the feature root; `activity` splits `domain/repositories/` (interfaces) from `data/repositories/` (implementations). Match the existing structure of the feature you're editing rather than reorganizing it.

Top-level, non-feature screens (splash, onboarding, home, statistics, bottom navigation, contact picker) live in `lib/pages/`; shared widgets in `lib/widgets/` and `lib/components/`.

`FavoriteContact` hand-writes `copyWith`, `toMap`/`fromMap` and `toJson`/`fromJson` alongside its Isar fields — when adding a field, update all of them (and regenerate), or it will silently drop out of copies and backups.

Features: `contacts` (favorites — the core entity), `schedule_call`, `events` (device calendar integration), `activity` (activity log/history), `in_app_notifications`, `messaging` (in-app chat — placeholder repositories with no backend, and no screen navigates to it; don't link to it as is), `call_reminder`, `backup`, `profile`.

### The relationship engine (core domain logic)

Pipeline: **Isar (`FavoriteContact`) → `RelationshipStateEngine` → `InsightGenerator` → Riverpod stream providers → UI**.

- [lib/core/services/relationship_state_engine.dart](lib/core/services/relationship_state_engine.dart) — pure, static logic computing `RelationshipState` (`onTrack`, `approachingOverdue`, `overdue`, `neverContacted`) via two different models:
  - **Rolling window** (`daily`, `yearly`): days since `lastInteractionAt` vs. a target day count; `approachingOverdue` at ≥80%, `overdue` at ≥100%.
  - **Calendar-anchored** (`weekly`, `monthly`, `custom`): compares against the contact's chosen `checkupWeekdays` / `checkupMonthDays` (falling back to a single day derived from `createdAt` if none saved). A missed checkup is `overdue` only within a grace window (2 days weekly, 5 days monthly), then rolls over to the next occurrence instead of staying overdue forever; `approachingOverdue` means the next occurrence is ≤1 day away.

  It also generates human-readable insight strings and sorts contacts by call priority. Older docs (PRIORITY_SYSTEM.md, RELATIONSHIP_LOGIC_FLOW.md) describe only the rolling-window model.
- [lib/core/services/insight_generator.dart](lib/core/services/insight_generator.dart) — watches the favorites stream, re-runs the engine on every change, filters out `onTrack` contacts, sorts by urgency, and caps output at the top 3 (`insightsStreamProvider`).
- [lib/core/services/interaction_tracker.dart](lib/core/services/interaction_tracker.dart) — the single place that records a call: updates `lastInteractionAt` on the `FavoriteContact` in Isar. Any "Call" action (favorite tile, contact details, notification tap) should go through `recordOutgoingCall`, so the reactive Isar-backed streams update the UI everywhere at once and the user is asked how the call went on return. The contact date is set when the call is placed; answering "No answer" (`saveCallOutcome`) puts the previous one back, read from the favorite snapshot stored on the `ActivityLog`. `ActivityLog.isUnanswered` calls must not count towards health or stats.
- Priority is two-layered: `FavoriteContact.priority` (`CallPriority`, user-assigned) vs. the engine's computed `RelationshipState`. State always sorts first; user priority breaks ties in `sortByCallPriority` and insights, and pins high-priority contacts to the top of the favorites list (`visibleFavorites`). See [PRIORITY_SYSTEM.md](PRIORITY_SYSTEM.md) and [RELATIONSHIP_LOGIC_FLOW.md](RELATIONSHIP_LOGIC_FLOW.md) for full detail on health-score math and UI color thresholds.

### Launch: splash, onboarding and app icon

`MaterialApp.home` is always `SplashScreen(child: ...)`, where the child follows `onboardingProvider` (null while loading, then `StartPage` or `NavigationPage`). Finishing onboarding changes that state, which swaps the screen underneath; don't navigate to home yourself. `StartPage` opens looking identical to the splash's last frame (both use `ReachWordmark`), and the native launch screens (iOS storyboard, Android `launch_background.xml` and `values-v31`) use the same violet, so change these together. Notification permission is requested from `ReachApp.initState` once onboarding is complete, not in `bootstrap()`.

The logo is drawn in code: the icon's r by `ReachMarkPainter` ([lib/widgets/reach_mark.dart](lib/widgets/reach_mark.dart)), the animated name by `ReachWordmark` ([lib/widgets/reach_wordmark.dart](lib/widgets/reach_wordmark.dart)); both share `ReachLetterR`. After changing it, regenerate the icons:

```bash
flutter test tool/generate_app_icon.dart
dart run flutter_launcher_icons
```

### Notifications & scheduling

`NotificationService` (awesome_notifications-backed) is initialized in [lib/core/bootstrap.dart](lib/core/bootstrap.dart) before `runApp`. Its `onActionReceived` stream is single-subscription (it buffers taps that arrive before anyone listens, e.g. on cold start) and its only listener is `NotificationHandler` — don't add a second one. `NotificationHandler` and `foregroundScheduleMonitorProvider` are started post-frame in `ReachApp.initState` to route notification taps (call now / remind later) and watch for due schedules while the app is foregrounded. Scheduling a call flows through `ScheduleCallManager` (`dom/`), which persists via `ScheduleCacheService` and books the reminder via `NotificationService` in the same call — keep those two in sync when editing either.

`CheckupReminderService` ([lib/core/services/checkup_reminder_service.dart](lib/core/services/checkup_reminder_service.dart), started in `ReachApp.initState`) watches favorites and books one repeating 9:00 notification per check-up weekday / month day (grouping every contact due that day) for weekly/monthly/custom contacts. It rebooks only when a schedule-relevant field changes, so recording a call doesn't touch notifications. Grouping by day caps these at 38 — keep it that way: iOS allows only 64 pending local notifications in total.

`ImportantDatesService` ([lib/core/services/important_dates_service.dart](lib/core/services/important_dates_service.dart)) books the nearest 10 birthday/date reminders (`FavoriteContact.importantDates`) and re-books on favorites changes and app resume. It also imports dates from the phone's contacts for favorites where `importantDates` is null; an empty list means the user removed them, so keep the two distinct. The in-app calendar shows the same dates through `datesOn`; they are computed, never stored as `CalendarEvent`s.

`LifecycleManager` (wraps the app in `app.dart`) reacts to app lifecycle: on pause it dispatches `AutoBackupEvent` to `BackupBloc` (a no-op unless backup is enabled, this phone has been backed up or restored by hand before, and a Google account signs in silently, so a new phone can't overwrite the old one's backup; manual "Backup Now" uses `InitiateBackupEvent` and may show the sign-in sheet); on resume it checks `PendingCallService` for a call placed in the last 2 hours and opens `CallOutcomeSheet` ("We talked" with a note / "No answer" with a retry reminder / "I didn't call"). Because that runs outside any screen's widget tree, it reaches the navigator through the global `navigatorKey` in `lib/core/services/navigator_service.dart` (also passed to `MaterialApp`) — use the same key for any UI shown from services.

## Documentation caveats

- [ARCHITECTURE.md](ARCHITECTURE.md) describes an earlier Firebase/Firestore + `AuthChecker`/sign-in design. **The current codebase has no Firebase dependency and no auth flow** — it's fully local (Isar), no account required. Treat that file's data-flow descriptions (insights, interaction tracking, notification handling) as still broadly accurate, but its persistence/auth claims as stale. `firebase.json` and `firestore.rules` at the repo root are leftovers from that design; nothing in `lib/` uses them.
- `README.md` is the default Flutter template and has no project-specific information.
- Test coverage is limited to the relationship engine, check-up reminder grouping, favorite tags/filtering, contact search, call outcomes and notes, important dates, and widget tests for the splash, onboarding and those sheets; there are no integration tests.
- [DRIVE.md](DRIVE.md) and [BACKUP.md](BACKUP.md) are prescriptive design specs (near-duplicates) for the backup feature, not confirmed-implemented documentation. The backup currently covers only favorites and scheduled calls (not activity logs, calendar events or the profile) — cross-check against `lib/features/backup/` and `lib/core/services/google_drive_service.dart` before assuming a described behavior exists.
- `.agent/rules/code-style.md` contains standing project conventions. Follow these when writing or editing code here:
  - Feature-first; no business logic in widgets; repositories return `Either<Failure, T>`.
  - Prefer Riverpod, Bloc for larger logic; avoid legacy providers; no `setState` for non-trivial logic.
  - Material 3 via `Theme.of(context)` only — no hardcoded colors; support both light and dark themes.
  - Buttons, choice chips and section headers in sheets and forms come from `lib/widgets/app_controls.dart`, and field styling from `appInputDecoration` (`custom_text_field.dart`); don't use bare Material ones, whose defaults are black outlines.
  - Keep widgets small (max ~50-line `build` methods); prefer composition; avoid unnecessary abstractions.
  - Don't add packages without explanation, don't change public APIs unless asked, don't generate mock data unless asked.
