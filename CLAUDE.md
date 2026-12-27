# CLAUDE.md: rules for every session

## Sources of truth

| What | Where |
|---|---|
| Spec (master) | Notion, [My Bodybuilding Program](https://app.notion.com/p/40481ac8bb2b80f0be49f0e0e814be30): **Features**, **Screens & Navigation**, **Data & Sync**, **Technical**, and the **Development** database (milestones + status) |
| Design | **`design/`** in this repo: `tokens.json`, `README.md` (screen specs), `screens/*.png`, `preview/` (HTML). [Figma](https://www.figma.com/design/ut2qBne1bdpEzGoDeNldNK/My-Bodybuilding-Program) mirrors it for viewing only; **coding sessions never call Figma tools** (Starter plan read limits) |
| Technical rules | this file |
| Status / handoff | `legacy/HANDOFF.md`: read first, update last |

**Notion first.** Any change to behaviour, scope, screens, data model or a decision is written in Notion *before* the code. Never let Notion and the code disagree silently; if they conflict, stop and ask. When you start or finish a milestone, update its row in the Notion **Development** database (Status).

The spec describes the *system*. Catalogue content (exercises, muscles, images) is data produced by a separate task in the seed format defined in Notion > Technical. Don't invent or hard-code catalogue content in the app.

## Product constraints (non-negotiable)

- Android only, single user. **English** for code, comments, commits and asset names. The UI is English; other languages are v2 (Notion > Features > Languages), but keep every UI string in the central strings file anyway.
- **Offline-first**: every feature works with no network and no account. The UI reads and writes only the local database.
- **Personal app**: v1.x is for the owner only and their usage has priority. Everything about deployment (cloud backup and accounts, languages, compliance, store) is **v2**: later or never. No account in v1, but all synced-table conventions apply from day one so sync needs no migration.
- **Nothing hard-coded that the user manages**: exercises, muscles, equipment, movements and load units are database rows. Only `kg` is a built-in unit.
- Load units are never converted.

## Stack

| Concern | Choice |
|---|---|
| Framework | Flutter stable, Dart 3 |
| Android | minSdk 26, target latest; sideloaded APK |
| State / DI | Riverpod with code generation (`riverpod_annotation`, `riverpod_generator`) |
| Navigation | `go_router`: StatefulShellRoute for the 4 tabs (Today, Program, Progress, Profile) + full-screen workout routes |
| Local DB | Drift (SQLite) with versioned migrations and schema dumps |
| Models | `freezed` + `json_serializable` |
| Cloud (v2) | Firebase Auth (Google), Cloud Firestore (row mirror), Cloud Storage (user images) |
| Background (v2) | `workmanager` (periodic sync) |
| Notifications | `flutter_local_notifications` (rest timer: ongoing countdown + alert at the end; reminders: one-shot alarms in their own channel) |
| Charts | `fl_chart` |
| Images | `image_picker` + compression (max 1080 px, JPEG) |
| Other | `wakelock_plus`, `uuid` (v7), `intl` |
| Lints | `very_good_analysis`; zero warnings |

Adding a dependency beyond this list: justify it in the PR description and add it to Notion > Technical.

## Architecture

```
lib/
  main.dart
  app/          # app widget, router, theme (from `design/tokens.json`), strings
  core/         # db (tables, DAOs, migrations, seed import), sync, notifications, images, utils
  features/
    today/ workout/ program/ catalogue/ progress/ profile/ settings/
      data/          # repositories (wrap DAOs)
      domain/        # pure Dart: entities + rules
      presentation/  # screens, widgets, controllers/providers
assets/
  seed/         # seed JSON + images (delivered by the data task)
  fonts/        # Kameron Bold (logo), Inter (UI)
```

- UI → controllers → repositories → Drift. **The UI never imports Firebase or Drift.**
- **Domain rules are pure Dart** (no Flutter imports): rotation pointer, PRs, chart series (multi-unit), last-time lookup, streak, stats, estimated duration, sync merge, seed merge.
- **Four data layers** (see Notion > Data & Sync): catalogue / personal / plan / history. A workout **copies** its plan when it starts and never reads the plan again.
- PRs, charts, stats and streak are **computed** from `workout_sets` (a cache is allowed, never the source of truth).
- Every synced table has `id` (UUID v7), `created_at`, `updated_at` (UTC), `deleted_at` (soft delete); writes go through repositories that set them.
- Each logged set is persisted immediately (crash safety); a workout must survive app kill and reboot.
- Seed import: insert new `seed_key`s; update existing seeded rows only if `user_modified` is false; never re-create rows the user deleted.
- Sync (v2): push dirty rows, pull `updated_at > last_pulled_at`, last write wins per row; Firestore offline cache disabled; paths `users/{uid}/{table}/{id}` and `users/{uid}/images/{id}`.
- Strings are centralised (one place), so they can be translated later.

## Conventions

- `dart format`, `flutter analyze` clean.
- Files `snake_case.dart`; one public widget per file; `const` where possible.
- Tables plural snake_case; Dart classes singular PascalCase.
- Store times in UTC, display local. Durations in seconds (int). Loads as decimal + unit id.
- No `print` (use a logger). No secrets in the repo (`google-services.json`, keystores are git-ignored).
- Conventional Commits (`feat:`, `fix:`, `test:`, `docs:`, `chore:`, `refactor:`).
- One branch + one PR per milestone; CI green before merge.

## Testing

- Unit tests for every domain rule (listed above), including multi-unit charts/PRs and seed merge.
- Drift tests on an in-memory DB: repositories, migrations, seed import (first launch + update without overwriting edits).
- Widget tests: Today (normal / in progress / empty program), workout player (log set, rest timer, timed set, swap, finish/leave), session editor.
- Integration test: start next session → log all sets → finish → history, PRs and next session updated.
- Tests never hit the network (Firebase, once added, is mocked with `fake_cloud_firestore` / `firebase_auth_mocks`).
- CI (GitHub Actions): `flutter analyze` + `flutter test --coverage`; aim for ≥ 80 % on `domain/` and `core/`.

## Milestones

Details and status are in the Notion **Development** database. Version numbers follow **semantic versioning** (Notion > Technical > Decisions > "Version numbers"): a fix or small change bumps PATCH, a new feature bumps MINOR, deployment bumps MAJOR. The Development database's Version column is text ("1.0.6"). The pubspec build number (`+N`) always increases, also when a release is rebuilt.

| Version | Milestone | Done when |
|---|---|---|
| 0.1 | M0 Setup | App launches with 4 empty tabs in light/dark; CI runs on PRs |
| 0.2 | M1 Data layer | All tables + migrations, repositories, seed import, domain rules unit-tested |
| 0.3 | M2 Catalogue & program | Catalogue (with own exercises + photos), personal exercise notes, units & muscles settings, program/session editor |
| 0.4 | M3 Workout | Today, preview, player, list view, logging, swap, rest timer + notifications, resume, summary, update-program prompt |
| 0.5 | M4 Progress | History + edit, multi-unit charts, PRs + trophy, calendar + streak |
| 0.6 | M5 Profile | Bodyweight, stats summary, complete Settings |
| 1.0 | M6 Release | Icon, splash, polish, signed APK in a GitHub release, README build section |
| 1.0.x | Fixes and small changes | 1.0.1 fixes, 1.0.2 icon, 1.0.4 Reminders (training + weigh-in, Settings › Reminders); the line stays open |
| 1.0.5 | Catalogue review | Every pre-filled exercise reviewed with the owner; seed version 2 (permanent keys, equipment, movements, start/end images) imported |
| 1.0.6 | Workout fixes | Tap a value to type it, "Use 42.5 kg" match load, setup note editable in the player (per-exercise workout notes removed from the UI), "Up next" sheet during rest |
| 1.0.7 | Editor and orientation | Portrait only, Duplicate session, exercise preview sheet (eye) in the session editor and the exercise picker |
| 1.0.8 | Catalogue images update | Seed version 3: the images reviewed since v1.0.5 (98 exercises, all 427 now have images), same keys; unedited exercises take them, my edits are kept |
| 1.0.9 | Free workout | Replaces "Empty workout": button on Today, straight to the player, one set per exercise from last time, name + "Save as a new session" on the summary |
| 1.1.0 | Export / import | Backup of all data and own images to one file I keep (Notion > Features > Export / import) |
| 1.2.0 | Progress photos | Local progress photos (pose tags, private, linked bodyweight) |
| 1.x | Later | Supersets, media controls (each a MINOR); fixes and small changes as PATCH releases |
| 2.x | Deployment (later or never) | Cloud sync (2.1), languages (2.2), compliance, store |

## Session workflow

1. Read `legacy/HANDOFF.md`, this file, and the relevant Notion pages (plus `design/` for UI work).
2. Work on the assigned branch only; keep the PR to one milestone.
3. Run `flutter analyze` and `flutter test` before pushing.
4. Update Notion (spec changes + Development status), then `legacy/HANDOFF.md`, before finishing.

## Waiting for the owner

The owner follows sessions from their phone and is **not** told when a session is waiting. So:

- **Whenever you are about to wait for the owner** (a question, a choice, a file or secret to provide, an approval card such as an environment or network change, or the end of the task), send a push notification with `PushNotification` first, saying in one line what you need. Then wait.
- If your next action is likely to show the owner an approval prompt (e.g. the first Notion call of the session), send the notification *before* calling it.
- Never switch to other work while silently waiting: notify, then wait.
- Notion (search, read, create, update, comments; **no** delete or move) and GitHub tools are pre-allowed in `.claude/settings.json`, so they shouldn't prompt. If one still does, say so in your report. Don't widen that list yourself: the owner approves any change to it.
