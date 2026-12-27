# Handoff: My Bodybuilding Program

This file passes context from one Claude session to the next. Each session reads it first and updates it before finishing.

## Project

An Android app (Flutter) to plan my training, guide me through each workout, and track my progress. A first attempt was dropped; we're starting over. `legacy/` is reference material only, not a spec.

## Session plan

1. **Specifications**: done.
2. **Design**: done (see "Design session outcome" below).
3. **Catalogue seed** (data task, separate): done (`assets/seed/`, `tools/seed/`).
4. **App**: milestones M0–M6 (v1.0) done, then the 1.0.x line (v1.0.1 fixes, v1.0.2 icon, v1.0.4 reminders, v1.0.5 catalogue review, v1.0.6 workout fixes, v1.0.7 portrait / duplicate session / exercise preview, v1.0.8 catalogue images, v1.0.9 free workout); the later items next, one branch + PR each, following `CLAUDE.md`, Notion and `design/` (never Figma). See "App session: current state / next step" at the end.

A "master" session coordinates the work and the move from one session to the next.

## Where things are

- **Notion (master spec):** https://app.notion.com/p/40481ac8bb2b80f0be49f0e0e814be30
  - **Features**: one toggle per feature (MVP / Later / Dropped)
  - **Screens & Navigation**: navigation diagram + one toggle per screen, with the mapping from the old Figma
  - **Data & Sync**: the four data layers, tables, seed rules, images, derived data, cloud sync (v2)
  - **Technical**: stack, architecture, seed file format, testing, decisions log
  - **Development** database: specs, design, data task, M0–M6, later items; sorted by version, so the first row not Done is the next step
- **Figma:** https://www.figma.com/design/ut2qBne1bdpEzGoDeNldNK/My-Bodybuilding-Program (file key `ut2qBne1bdpEzGoDeNldNK`)
- **`design/`** (after the design session): tokens, previews, screenshots and screen specs. This is what coding sessions read, not Figma.
- **`CLAUDE.md`**: rules for coding sessions. **`README.md`**: summary and links.

## Key decisions (details in Notion)

- **Basics:** English only, single user, Android/Flutter, offline-first. No account in v1. v1.x is a personal app (my usage first); cloud backup, languages and anything about deployment are v2, later or never (data stays sync-ready).
- **Catalogue:** a flat exercise catalogue (name, aliases, description, start + end images, reps-or-time measure, muscles, **equipment** and a **movement** used to group the list; since v1.0.5) with **no variants**. Equipment and movements are user-managed lists like muscles (Settings › Library). Seed keys are permanent (rule in Notion > Technical > Seed keys). I can add exercises in the app, with a photo. Exercises are editable; an exercise with history can only be archived. The muscle list ships pre-filled and is editable.
- **Personal exercise notes** (setup, e.g. "seat 4, pin 7") are kept separate from the catalogue.
- **Load units** are a user-managed list (kg built in, plus custom units such as "level" with a step and decimals). The unit is chosen per planned set and logged per set, never converted.
- **Program:** one program = an ordered loop of sessions with a "next session" pointer that follows what I actually did. Skip is possible, there are no rest days in the loop, and the program starts empty.
- **Sessions:** a flat list of exercises (no blocks), each with **per-set targets**: reps or time as a number or "max", optional load + unit. Rest time is set per exercise.
- **Workout:**
  - Guided player plus a list view, with jump, reorder, skip and swap.
  - Changes apply to this workout only; at the end the app asks "Update the program?".
  - The player shows last time's sets, my notes, the next exercise and session progress.
  - Timed sets have a 3-2-1 lead-in.
  - Rest timer with notifications that work when the phone is locked.
  - Crash-safe, with a resume prompt.
- **Progress:**
  - Per-exercise timeline chart, with each unit on its own scale/colour on the same chart.
  - Training **bests** per unit (computed): heaviest load, most reps, longest hold. Called "PRs" until v1.0.1.
  - **Personal records (PRs)**, since v1.0.1: attempts made on purpose, logged by hand in their own table (`personal_records`), never mixed with training sets.
  - Calendar, plus a weekly streak (≥ N workouts per week, default 3).
- **Navigation:** 4 tabs, Today · Program · Progress · Profile. Settings opens from Profile. The exercise catalogue lives inside Program.
- **Profile:** bodyweight log + chart, stats (totals, streaks, this month vs last) and the latest 5 PRs.
- **Later:** reminders (v1.0.4, done), catalogue review (v1.0.5, done), workout fixes (v1.0.6, done), portrait only + duplicate session + exercise preview in the editor (v1.0.7, done), catalogue images update (v1.0.8, done: seed v3), free workout (v1.0.9, done: replaces the empty workout), export / import backup (v1.1.0, next), progress photos (v1.2.0: pose tags, private, local), then supersets and media controls. **v2 = deployment** (cloud sync, languages, compliance, store; 2.x): later or never. **Versions follow semver** (Notion > Technical > Decisions > "Version numbers"): fix or small change = PATCH, new feature = MINOR, deployment = MAJOR; the Development database's Version column is text ("1.0.6").
- **Dropped:** music, random session, ~~manual max load~~ (back in v1.0.1 as personal records), fixed weekly split, progression suggestions, variants, ~~equipment, movement patterns~~ (back in v1.0.5 as tags and catalogue groups), favourites/hidden, warm-up and failure flags, blocks, phases, several programs.

## Brief for the DESIGN session

Goal: the design for this spec, approved by me screen by screen, saved in the repo (`design/`) and written to Figma once approved.

### Figma Starter plan: hard limits
- **3 pages per file.**
- **Very few Figma read calls per month** (about 6–20). `get_screenshot`, `get_design_context`, `get_metadata`, `search_design_system` and `whoami` all count, and the master session has already used about 3.
- **Write calls (`use_figma`) appear to be exempt.** Do all Figma work through `use_figma`: it runs plugin JavaScript, so it can also *return* information (node names, IDs, sizes) for checking. Load the `figma-use` skill first, as the Figma server requires.
- **Never call a Figma read tool.** If a Figma call fails with a rate-limit error, stop using Figma and tell me; don't retry in a loop.
- The Figma session ID is not saved between sessions; call `create_session` once at the start.

### Workflow
1. **Preview first, outside Figma.** Build the design as HTML/CSS in `design/preview/`, sized like a phone (412×915 dp, Material 3). Render screenshots with the preinstalled Playwright (deviceScaleFactor 2) and send them to me with `SendUserFile`. Iterate until I say a screen is approved. Go in this order, getting my approval at each step:
   1. **Foundations**: colours, type, spacing, radius, light + dark
   2. **Components**
   3. **Screens**: one feature at a time
2. **Save the approved design in the repo** (this is what the app sessions read; they never read Figma):
   - `design/tokens.json`: colours (light/dark), type scale, spacing, radius. Named so the Flutter theme maps it 1:1.
   - `design/preview/`: the HTML source, with an `index.html` linking every screen and clickable prototype links for the flows in step 7 below.
   - `design/screens/*.png`: final screenshots, light and dark, named `<screen>_<state>_<theme>.png`.
   - `design/README.md`: for each screen, the components used, layout and sizes, states, and interactions; for each component, its variants.
3. **Only then, write to Figma** with `use_figma`, in large batches. Use 3 pages:
   1. `Archive (legacy FR)`: rename "Page 1"; don't modify the old design.
   2. `Foundations & Components`: Figma variables from `tokens.json` (colour modes light/dark, spacing, radius) and the components.
   3. `Screens & Prototype`: every approved screen, light and dark, with prototype links for the flows in step 7 below.

   If Figma becomes unusable, the repo's `design/` folder is enough to continue. Just tell me.

### Content (unchanged from the spec)
1. **Foundations** (Material 3, light + dark):
   - Colours from `legacy/some_previous_app_assets/values/colors.xml`: coral `#F55E42` (primary), light coral `#F68974`, yellow `#FFC854` (accent, PR/trophy), dark grey `#181B1E`, grey `#2D3135`, off-white `#EEEEEE`, white `#FCFCFC`. Check contrast (WCAG AA), especially white text on coral.
   - Fonts: Kameron Bold for the logo only, Inter for everything else (both in `legacy/some_fonts/`).
2. **Components:**
   - bottom nav (4 tabs), session card, exercise row (image, name, planned sets)
   - set row: target, last time, steppers, unit selector, done
   - rest timer: circular countdown, ±15 s, skip; timed-set timer with 3-2-1
   - multi-unit chart (one colour/scale per unit), PR trophy overlay, calendar month, streak chip
   - stat tiles, empty states, dialogs, bottom-sheet exercise picker, filter chips, unit editor
3. **Screens:** every screen listed in Notion > Screens & Navigation (toggles describe content and states), in light and dark, all text in English. Include the states:
   - Today: normal / in progress / empty program
   - Player: rep-based / time-based / resting
   - Settings (no cloud section in v1; design the signed out / signed in states as a later extra)
4. **Images:**
   - Exercise illustrations in `legacy/some_images/` show the visual style to keep for catalogue images.
   - Exercises without an image get a placeholder by primary muscle; the old `abdominals`, `back_biceps`, `legs` and `pectorals_triceps` images can inspire it.
   - Reuse `trophy.png` for PRs and the old pillow art for empty/rest states (the pillow was removed in v1.0.1: empty states use icons).
5. **UX priorities:** one-handed use, touch targets ≥ 48 dp, one tap to log a set that matches the target, readable at arm's length, timer visible from a distance.
6. The old Figma design (Archive page) is not to be read through the API, since that costs read calls. If you need to know what it looked like, ask me for screenshots.
7. **Prototype flows:**
   - Main flow: Today → Preview → Player (log sets, rest, swap) → Summary (update-program prompt) → Today with the next session advanced.
   - Also Progress → Exercise progress, and Profile → Settings → Load units.
8. If design work reveals a gap in the spec, **update Notion first** and note it here. Set the "Design" row in the Notion Development database to In progress, then Done.

## Contents of `legacy/`

| Path | What it is |
|---|---|
| `exercises.xlsx` | Old exercise list (French): the exercises I did at the time. Input for the catalogue data task, not a spec |
| `program_draft_french.xlsx` | Old Push / Pull / Legs draft (French). Reference only; the program starts empty |
| `some_images/` | Exercise illustrations + UI icons (`_active` / `_dark_mode` variants), French file names |
| `some_fonts/` | Cantarell Bold, Inter Medium, Kameron Bold, Source Sans Pro Regular (only Kameron + Inter kept) |
| `some_previous_app_assets/` | Old Android app leftovers: `drawable*/` and `values/` (colours, themes, strings) |

## Design session outcome (2026-11-15)

**Where it is:** `design/README.md` (foundations, every component and screen spec), `design/tokens.json`, `design/screens/*.png` (32 screens × light/dark + 5 sheets), `design/preview/` (HTML source, `index.html`, clickable `prototype.html`). App sessions read only this folder.

**Decisions made while designing** (all written into Notion first):
- **Colours:** white on coral `#F55E42` fails WCAG AA, so coral is the *brand* colour only. Light-theme `primary` is `#C23E27` with white text, dark-theme `primary` is `#F68974` with dark text. Yellow is a fill only (records); the PR text colour on light is `#8A5A00`.
- **Icons:** Material Symbols Rounded → Flutter `Icons.*_rounded` (fallbacks listed in the README; no new dependency).
- **Images:** catalogue illustrations always sit on a white rounded "image well" (also in dark mode). The no-image placeholder is the old muscle-region photo for the primary muscle.
- **Pause (added at the user's request, it was missing from the spec):** pause button in the player header. It freezes the workout clock and any timer; paused time is excluded from the duration; the notification shows "Paused"; the 12 h auto-finish counts from the last action. Written in Notion > Features > Workout and Screens > Workout player. **Coding sessions: include it in M3.**
- **Timed sets:** at 0 the set is logged automatically; "Log" records a time without the timer.
- **Multi-unit chart:** legend chips show/hide units; the first two visible units own the left and right axes, others are drawn without labels; lines only join points of the same unit.
- **Smaller additions:** trophy overlay auto-closes after 4 s; the swap picker opens on the current exercise's primary muscle; Today has "Up next" (in progress) and "last workout" cards plus a pick-session sheet; the update prompt lists changes and keeps skipped exercises in the program; the summary shows the next session; Progress is 3 tabs (Calendar · Exercises · History) with search, PR badges and sparklines; the session editor expands exercise cards in place; muscle chips cycle primary → secondary → off; units/muscles show usage counts; weekly target is a − / + stepper.

**Figma (Starter plan):** the MCP call limit was reached during the write, and `use_figma` counts against it too, not only read tools. Done: 3 pages, variables (`light/*` + `dark/*` groups because Starter allows only 1 mode), text styles, core components, 64 screen frames with prototype links and flows. **Not done:** the screen/sheet images are uploaded but not attached to their frames. `design/figma.md` lists node IDs and image hashes for a 2-call fix when quota returns. Not blocking: nobody reads Figma for the app.

**Figma refresh (2026-12-17):** the Figma file now mirrors the current app (v1.0.6) from real screenshots: `Screens & Prototype` has 104 frames (52 states × light/dark, image fills checked) with 216 hotspots and 8 flow starts; `Foundations & Components` has the variables and text styles of `tokens.json` (imageWell removed) and the 5 design-session sheets now show their images. Details, node ids and the calls used: `design/figma.md`; hotspots: `design/figma_prototype.json`. Still viewing only.

**Environment:** this session moved to the `my-bodybuilding-program` cloud environment and `mcp.figma.com` was added to its allowed hosts (needed for Figma image upload).

## Status

- [x] Repo started, legacy assets imported (master session)
- [x] Specifications: Notion spec (4 pages + Development database), `README.md`, `CLAUDE.md` (specs session, 2026-11-15)
- [x] Design: approved screen by screen, saved in `design/`; Figma partly mirrored (design session, 2026-11-15)
- [x] Catalogue seed (data task)
  - Seed in `assets/seed/` (`catalogue.json` v1: 13 muscles, 82 exercises, 44 WebP images); validator and how-to in `tools/seed/`.
- [ ] App (M0–M6 → v1.0)
  - [x] M0 Setup (v0.1.0)
  - [x] M1 Data layer (v0.2.0)
  - [x] M2 Catalogue & program (v0.3.0)
  - [x] M3 Workout (v0.4.0)
  - [x] M4 Progress (v0.5.0)
  - [x] M5 Profile (v0.6.0)
  - [x] M6 Release (v1.0.0)
- [x] v1.0.1 fixes (launcher label, icon, empty states, personal records, Bests)
- [x] v1.0.2 icon (the first icon's hand, chosen from proposals)
- [x] v1.0.4 Reminders (training + weigh-in) and the Program empty-state icon (`repeat`)
- [x] Catalogue review (v1.0.5): seed v2, equipment + movements, two images per exercise
- [x] v1.0.6 workout fixes (tap to type, match load, setup note in the player, Up next sheet)
- [x] Figma refresh (v1.0.6): `design/screens/` = real app screenshots, Figma mirror updated
- [x] v1.0.7: portrait only, duplicate session, exercise preview in the editor
- [x] v1.0.8 catalogue images update (seed v3: the images reviewed since v1.0.5)
- [x] v1.0.9 Free workout (replaces the empty workout)
- [ ] Export / import backup (v1.1.0) ← *next*
- [ ] Later items (v1.2.0 Progress photos, then supersets, media controls)
- [ ] v2 Deployment (later or never: cloud sync, languages, compliance, store)

## App session: current state / next step

*Updated at the end of every milestone. A fresh session resumes from `main` plus this section.*

**Done so far:** M0–M6 (v1.0.0), the v1.0.1 fixes, the v1.0.2 icon, the v1.0.4 reminders, the v1.0.5 catalogue import, the v1.0.6 workout fixes, v1.0.7 (portrait, duplicate session, exercise preview), v1.0.8 (catalogue images, seed v3) and v1.0.9 (free workout) are released.
- M0: 4-tab shell, theme from `design/tokens.json`, CI.
- M1: Drift database, repositories, seed import, all domain rules with unit tests.
- M2: catalogue (search, muscle filter, archived), exercise detail (my notes edited in place) and create/edit (photo from camera or gallery, muscles primary/secondary, Delete / Archive / Restore), exercise picker sheet (`showExercisePicker(replacing: …, initialMuscleIds: …)`), Program tab (loop, next session, drag to reorder, add session, play → preview), session editor, Settings (Appearance + Library), Load units, Muscles.
- M3: Today (normal / in progress / empty / pick-session sheet / skip with Undo), session preview (draft edits for this workout only), player (`workout_player_screen.dart` + `player_parts.dart`, `player_rest_view.dart`, `player_timed_view.dart`, `player_overlays.dart`: header with elapsed + time left, segment bar, exercise block with form cues / note / ⋮ swap-skip-change unit, setup note strip, set rows + current set card, rest view, timed sets with 3-2-1 lead-in, paused overlay, trophy overlay, all-done state, next-exercise footer), list view (`workout_list_screen.dart`), summary (`workout_summary_screen.dart`, "Update the program?" first), resume prompt once at launch (`AppShell`), notifications + beeps/vibration + keep screen on, release workflow with certificate check and GitHub release.

- M4: Progress tab (`progress_screen.dart`: Calendar with week marks, streak and month tiles; Exercises done with search, best and sparkline; History grouped by month with totals and PR badges), Exercise progress (`exercise_progress_screen.dart`: record tiles per unit, legend chips, `MultiUnitChart` on fl_chart with each series normalised by `ChartScale`, range 1M–All, all sets grouped by workout), Workout detail (`workout_detail_screen.dart`: note, edit/delete set, exercise note/remove, delete workout), links from Today's last-workout card and the exercise detail (`ExerciseProgressCard`). Pure rules added: `CalendarRule`, `ChartScale`. Shared widgets in `progress_widgets.dart` (`StatTile`, `statValue`, `Sparkline`, `RecordCountBadge`, `headlineRecord`, `longDuration`) and `streak_chip.dart`.

- M5: Profile tab (`profile/presentation/profile_screen.dart`: bodyweight card with sparkline and +, stat tiles, this month vs last, latest 5 records), Bodyweight (`bodyweight_screen.dart`: value, change over 30 days, trend chart, entries with edit/delete, Log weight; `body_weight_dialog.dart`, `logWeightFlow`), Settings complete (Workout: default rest, sound, vibration, keep screen on; Streak: weekly target 1–7; About: `AppInfo.version`, kept equal to the pubspec version by `test/app/app_info_test.dart`). `ChartRangeRow` moved to `progress_widgets.dart`.

- M6: adaptive launcher icon (brand coral background, white dumbbell; monochrome layer for themed icons; legacy PNGs) and Android 12+ splash (surface colour + icon on a coral circle; `values-v31`, `values-night-v31`, `launch_background.xml` before 12), all rendered by `flutter test tool/icon` (re-run it after changing the icon). README: release and install sections. Version `1.0.0+7`.

- v1.0.1 fixes (after v1.0.0 was installed on the phone):
  - Launcher label "My Program" (activity `android:label`; the application label and every other place keep "My Bodybuilding Program").
  - New icon: a fist (off-white) gripping a dumbbell (brand yellow) on coral, flat, parts separated by transparent gaps (`tool/icon/fist_dumbbell_painter.dart`; `flutter test tool/icon` also writes `build/icon_preview.png`). Same drawing on both splashes.
  - Empty states: no illustration any more (`EmptyState` takes an icon only; `sleep.png` deleted). Today's welcome has no "Push → Pull → Legs" example; the new-session name field has no hint.
  - **Personal records (PRs)**: table `personal_records` (personal layer, synced columns), **schema v2** (migration adds the table + index only). `PersonalRecord` / `PersonalRecordDraft` (`errorFor(measure)`, `normalizedFor`) and `PrRule` (`bests`, `currentBest`, `latest`, `compare`) in `progress/domain/personal_record.dart`; `PersonalRecordsRepository` (validates against the exercise's measure). UI: `PersonalRecordsScreen` (`/exercises/:id/records`), `PrSummaryCard` (Exercise detail + top of Exercise progress, which now also shows when the exercise has no training), `showPrDialog` + `addPrFlow` / `editPrFlow` / `deletePrFlow` / `prValueText` (`pr_flows.dart`), Profile "Latest PRs". An exercise with PRs counts as having history; a unit used by a PR counts as in use.
  - The computed records are **Bests** everywhere in the UI ("New best" overlay, "New bests" in the summary, "Bests" tiles, "Best" chips). Code renames: `Records` → `Bests`, `PersonalRecord` (computed) → `TrainingBest`, `RecordEvent` → `BestEvent`, `PrChip` → `TrophyChip`, `RecordCountBadge` → `BestCountBadge`, `headlineRecord` → `headlineBest`; `records.dart` → `bests.dart`.
  - `design/README.md` updated; new renders in `design/screens/v101_*` (from `tool/screenshots/v101_test.dart`). Version `1.0.1+8`.
- v1.0.2 icon: the owner reviewed proposals (A–R, rendered outside the repo) and chose the first app's hand, redrawn flat and white, slimmer (85 %) and 8 % bigger, gripping a yellow two-plate dumbbell with a visible bar; then lowered 2 dp and enlarged to 62 dp in the 108 dp layer (optical centring, still inside the 66 dp safe zone). `tool/icon/fist_dumbbell_painter.dart` holds the geometry, measured in the first icon's 512 px units; `flutter test tool/icon` re-renders every layer and `build/icon_preview.png`. Version `1.0.2+9`. The owner decides the icon from preview images: always send one before changing it.
- v1.0.4 reminders (moved before cloud sync; Notion Development version 1.04; there is no 1.0.3):
  - **Settings › Reminders** (`settings/presentation/reminders_section.dart`, after Streak): Training reminder (weekday picker, default Mon/Wed/Fri, last day can't be turned off; time, default 18:00) and Weigh-in reminder ("Remind me after" N days, 1–60, default 14; time, default 08:00). Both off by default. Turning one on goes through `SettingsController.setReminder`, which asks the permission first; refused → stays off + "Notifications are off" dialog. `ValueChevron` moved to its own file.
  - **Storage**: settings rows `reminder.training.enabled/days/time`, `reminder.weigh_in.enabled/after_days/time` (times in minutes after midnight), parsed into `ReminderSettings` (`AppSettings.reminders`). No schema change.
  - **Rule** (pure, `settings/domain/reminders.dart`): `ReminderPlanner.plan(settings, facts, now, location)` → one-shot `ReminderOccurrence`s up to 56 days ahead, local wall-clock times via the `timezone` package (DST-safe). Training skips today if a completed workout ended today (local day) or one is in progress. Weigh-in fires each day once the last entry is ≥ N calendar days old (or none), with the day count. Ids = kind base (1e8 / 2e8) + yyyymmdd, so a re-plan only touches what changed.
  - **Runtime** (`settings/presentation/reminder_runtime.dart`, started from `App.build` next to `WorkoutRuntime`): `reminderFactsProvider` watches only the data of enabled reminders (program next session, active workout, workout summaries, bodyweights); the plan is re-applied on any change, on app resume (time zone re-read) and at launch (first apply reschedules everything: a force-stop drops alarms while the plugin still lists them). Taps: payload `training@…` → `router.go(Routes.today)`, `weighIn@…` → Profile + `weighInRequestProvider` (Profile opens `logWeightFlow`); also from a cold start (`takeLaunchPayload`).
  - **Platform** (`core/notifications/`): `NotificationCenter` = the one plugin instance, initialised once (shared with `LocalWorkoutNotifier`, single tap stream). `ReminderScheduler` interface + `LocalReminderScheduler` (diff against `pendingNotificationRequests`, exact alarms when allowed, channel `reminders`, scheduled in UTC because the instant is computed in Dart). Device time-zone id from MainActivity's `com.leflavb.mybodybuildingprogram/time` channel. Manifest: `RECEIVE_BOOT_COMPLETED` + the plugin's `ScheduledNotificationBootReceiver` (boot, package replaced). Tests use `FakeReminderScheduler` (`test/helpers/fakes.dart`, wired in `TestApp` as `app.reminders`; `tap(payload)`, `launchPayload`, `grantPermission`).
  - Why one-shots: the plugin's repeating schedules (`matchDateTimeComponents`) always fire the next match from now (can't skip a day) and can't change text. Trade-off: reminders stop if the app isn't opened for 8 weeks.
  - Program empty state icon `replay` → `repeat` (the loop note under the session list still uses `replay`; only the empty state was in scope).
  - Tests: `test/domain/reminders_test.dart` (24), `test/widgets/v104_reminders_test.dart` (9); renders `tool/screenshots/v104_test.dart` → `design/screens/v104_*`. Version `1.0.4+10`.

- v1.0.5 catalogue import (from the reviewed `catalogue-source/`):
  - **Seed v2** (`assets/seed/catalogue.json`): 14 muscles, 37 equipment, 54 movements, 427 exercises; 414 have a start image and 402 an end image (816 `.webp` files, transparent backgrounds, `assets/seed/images/<key>_start.webp` / `_end.webp`). Built by `python3 -I tools/seed/build_seed.py --version 2`, checked by `python3 -I tools/seed/validate.py` (see `tools/seed/README.md`). Every key was reassigned from scratch (no compatibility with v1 keys; the owner reinstalls).
  - **Key rule** (Notion > Technical > Seed keys): muscles, equipment and movements = their name in snake_case; exercise = `movement_mainEquipment_variation` (variation = the name's other words, snake_case, dropping words already said by the movement or equipment). Keys are frozen in `tools/seed/key_map.json` (source id → key) and registered in `tools/seed/shipped_keys.json`; `test/core/db/seed_keys_test.dart` fails if a shipped key ever disappears. **Never rename or remove a shipped key**: retire an exercise by leaving it in the seed.
  - **Schema v3** (`from2To3`): tables `equipment` (like muscles: name, hidden, seed_key, user_modified, position), `movements` (name, hidden, seed_key, user_modified), `exercise_equipment` (link, position = pick order, first = main); `exercises` gains `image_end`, `movement_id`, `aliases` (JSON list). Known-keys prefixes `m:` muscles, `q:` equipment, `v:` movements, `e:` exercises. `ExerciseLinks` (`core/db/daos/exercise_links.dart`) writes muscle and equipment links for the repository and the importer.
  - **UI**: catalogue and picker grouped by movement (`groupByMovement`: A–Z, "Other" last), equipment chip row (any-of within a row, AND between rows), search on names, aliases and movement names (`filterExercises`). `AlternatingExerciseImages` (`app/widgets/`): 1 s per image, 300 ms crossfade, tap pauses (pause glyph), swipe switches + pauses, reduce motion → side by side, one image → still; used in Exercise detail (240) and the player (full-width 200 block, collapsible to a 96 thumbnail via `playerImagesExpandedProvider`; timed view 72). `ImageWell` and the `imageWell` token are gone: seed images sit on the surface; photos/placeholders are clipped tiles. Exercise detail shows "movement · equipment" and "Also called". Exercise edit: Start / End photo tiles (sheet Camera / Gallery / Remove; removing Start moves End up), Movement field (sheet with None / New movement… / list), Equipment chips in pick order (star = main). Settings › Library: Muscles, Equipment, Movements share `TagListScreen(kind:)` (`/settings/muscles`, `/settings/equipment`, `/settings/movements`).
  - Tests: `test/widgets/v105_catalogue_test.dart`, `test/domain/catalogue_browse_test.dart`, `test/core/db/seed_keys_test.dart`, migration v2 → v3, seed import of the shipped seed. Widget tests use the v2 keys (`DemoData`), and `test/helpers/reveal.dart` scrolls lazily built rows into view (the longer Settings and edit screens). Version `1.0.5+11`.

- v1.0.6 workout fixes (from using the app; Notion Development "v1.0.6 workout fixes"; Export / import is v1.1.0):
  - **Tap to type**: `ValueStepper.onEdit` (was `onLongPress`) runs on tap and long-press; the player's reps/time/load and the edit-set sheet's reps/time/load all open their keypad dialog (`showGoalDialog` / `showLoadDialog`).
  - **Match load**: pure rule `MatchLoad.suggestion` (`workout/domain/match_load.dart`): first set still to do S, set before it P done with load L in unit u, S's target load equal to P's original target load and ≠ L (both bodyweight, or both a load in u) → offer L on S. `MatchLoadMemory` (keepAlive notifier in `workout_providers.dart`) remembers, while the app runs, the original target load of sets changed by the shortcut (so a straight-set series follows one tap per set) and the sets whose load I changed myself (`decline`, no offer). UI: `MatchLoadButton` (small 28-high "Use 42.5 kg" pill, `primaryContainer`) centred above the load box of `CurrentSetCard`; `WorkoutController.applyMatchLoad` → `WorkoutRepository.setTarget` (this workout only). `CurrentSetCard.didUpdateWidget` now follows a target load change when the load wasn't touched.
  - **Notes**: per-exercise workout notes are gone from the UI (player "Note" button and line, workout detail ⋮ item and line); `WorkoutRepository.setExerciseNotes` / controller method removed; the `workout_exercises.notes` column stays (no migration, old values kept, never shown). Workout note unchanged (summary, detail). `SetupNoteStrip` is tappable (edit icon) → `editSetupNoteFlow` ("Setup note" dialog → `CatalogueController.saveNote`, same data as Exercise detail); empty → "Add setup note" text button; the dialog (`showTextPrompt(allowEmpty: true)`) accepts an empty text, which clears the note.
  - **Up next**: `up_next_sheet.dart` (`showUpNextSheet`, `UpNextSheet`): modal bottom sheet with a compact rest pill (live countdown + Skip), images alternating (reduce motion → side by side, from `AlternatingExerciseImages`), name, muscles, form cues, setup note strip. It listens to `activeWorkoutProvider` and closes itself when the rest ends (pops if on top, `removeRoute` if a dialog is above it). Opened only by tapping the rest view's NEXT card (`_NextUpCard`, chevron `expand_less`), for the exercise of the upcoming set (same or next exercise). Never automatic.
  - Follow-ups after the owner's first use (same release v1.0.6, builds `+13` and `+14`): the match-load pill sits at the end of the Target line when it fits (measured with `TextPainter` at the current text size), otherwise above the load box; offer also from bodyweight, no auto-open, no "Up next" button, no "UP NEXT" title or planned sets in the sheet, empty setup note allowed.
  - Tests: `test/domain/v106_workout_rules_test.dart`, `test/widgets/v106_workout_fixes_test.dart`, repository `setTarget`; renders `tool/screenshots/v106_test.dart` → `design/screens/v106_*`. Version `1.0.6+14` (builds 12–14 were all released as v1.0.6, the release's APK replaced each time).
  - Gotcha: in `tool/screenshots`, settle after every `tester.runAsync` database write before the next one (otherwise the run hangs), and `reveal` a button before tapping it (an off-screen tap lands on whatever is there, e.g. the next-exercise footer).

- v1.0.7 (Notion Development "v1.0.7: portrait only, duplicate session, exercise preview in the editor"):
  - **Portrait only**: `App.orientations` (`[portraitUp]`) set by `SystemChrome.setPreferredOrientations` in `main.dart` before `runApp`, plus `android:screenOrientation="portrait"` on MainActivity. `test/app/portrait_test.dart` checks both.
  - **Duplicate session**: `ProgramRepository.duplicateSession(id, name:)` (one transaction: new session at the original's position + 1, later ones shifted by `_writeOrder`, live session exercises and planned sets copied with new ids through `insertSynced`; pointer untouched). `ProgramController.duplicateSession(id, name)` names it `Strings.sessionCopyName` ("<name> (copy)"). Session editor ⋮: "Duplicate session" above "Delete session"; it saves a pending rename first, then `context.pushReplacement(Routes.session(copy))` + snackbar "Session duplicated".
  - **Exercise preview sheet**: `up_next_sheet.dart` now has `ExerciseSheetBody` (name, muscles, alternating images, form cues, `SetupNoteStrip`) used by `UpNextSheet` (workout, unchanged: compact rest pill, closes when the rest ends) and `ExercisePreviewSheet` / `showExercisePreviewSheet(context, exerciseId)`. `ExercisePreviewButton` = the coral eye (`visibility`, 20, `brand`, tooltip "Preview exercise"). Session editor cards: eye before the chevron. Picker: `CatalogueList.onExercisePreview` → `CatalogueRow.onPreview` (eye at the end of each row, add and swap pickers); the sheet is a second modal sheet over the picker, which stays mounted (search, filters, scroll kept). Checked in widget tests and renders: no gesture or layout problem.
  - Tests: `test/data/program_repository_test.dart` (duplicateSession ×3), `test/widgets/v107_session_editor_test.dart` (4), `test/app/portrait_test.dart` (2). Renders: `current_test.dart` adds `session-editor_preview`, `session-editor_menu`, `session-editor_duplicated`, `exercise-picker_preview` (56 states; copied to `design/screens/`; Figma not refreshed). Version `1.0.7+15`.
  - Follow-up after the owner's first use (same release v1.0.7, build `+16`, APK replaced): the planned-sets section ("PLANNED SETS", one row per set, "Rest … between sets") is removed from the sheet opened from the session editor, as the card already shows the sets; the `plan:` parameter and its strings are gone.

- v1.0.8 catalogue images update (Notion Development "v1.0.8: catalogue images update"; the empty-workout fix moved to v1.0.9):
  - **Seed v3** (`python3 -I tools/seed/build_seed.py --version 3`, from the 2026-12-27 export of `catalogue-source/`): images only. 98 exercises got new images: 85 new pictures under the same file names (157 files replaced) and the 13 that had none got a start and an end image (26 files added); no file removed. All 427 exercises now have a start image, 415 an end image (842 files). `catalogue.json` differs from v2 only by `version` and those 13 `images` entries; `key_map.json` and `shipped_keys.json` unchanged; `validate.py` passes. The image source metadata (`imageSources`, `imageStatus`) stays in `catalogue-source/` and is not part of the seed.
  - **Import**: no code change. Rows store only the file name (`seed:<key>_start.webp`), so the 85 replaced pictures show wherever the bundled picture is used (an edited exercise that still uses it too); the 13 new references are written only to exercises never edited (`user_modified` false); my photos (`user:`) are never touched. Rule written in Notion > Data & Sync > Images and Technical > Seed file format / Decisions.
  - Tests: `test/core/db/seed_images_update_test.dart` (seed v2 kept as it shipped in `test/fixtures/seed_v2_catalogue.json`; v3 differs only by images; v2 database + 3 edited exercises + a note + a session → only the 11 unedited imageless rows change, only their images; a second import changes nothing). Shipped-seed counts in `seed_importer_test.dart` are 427 / 415. When a later seed ships, update the v3-specific numbers in that test (13 changed entries, 11 updated rows). Version `1.0.8+17`.

- v1.0.9 Free workout (Notion Features > Free workout; Development "v1.0.9: Free workout (replaces Empty workout)"):
  - A free workout is a workout with `sessionId == null` (`Workout.isFree`), so no schema change; old rows named "Empty workout" keep their name. Pure rules in `workout/domain/free_workout.dart` (`FreeWorkout`: `firstSet`, `nextSet`, `workedMuscleIds`, `sessionPlan`).
  - **Today**: `_FreeWorkoutButton` under the session card and on the empty state (not while a workout runs) → `startFreeWorkout` → the player. The "Empty" link is gone.
  - **Adding**: `WorkoutController.addExercise` picks one set from last time + the default rest (free) or the 3 default sets (session, unchanged), and moves the player to it when nothing else was left (in a resting free workout: when the rest ends). Never done = `SetTarget()` without a goal (`SetTarget.hasGoal`, shown as "No target").
  - **Player**: the rest always starts in a free workout (`WorkoutRepository.logSet`); `FreeWorkoutActions` gives Add set / Add exercise (and Finish workout when nothing is left) instead of `AddSetButton` and the "All sets are logged" screen; header without "~left".
  - **Summary**: name field (suggested name stored on Done, typed text also while typing; empty → "Free workout"), "Save as a new session" (`saveAsSession` → `ProgramRepository.createSession(name, plan:)`, end of the loop, pointer untouched).
  - **Bug fixed on the way** (present since M3): finishing from the list view opened the summary on the paused, stale `workoutDetailProvider` value from when the list covered the player, so changes made in the list could be missed by "Update the program?". The summary now waits for the completed workout. Riverpod pauses the providers of covered screens: never take a decision from the first `.value` of a provider a covered screen also watches.
  - Tests: `test/domain/free_workout_test.dart`, `test/widgets/v109_free_workout_test.dart`, plus cases in the repository and `PlanFormat` tests. Screenshots refreshed (61 states). Version `1.0.9+18`.

**Next step:** **v1.1.0 Export / import (backup)** (Notion > Development and Features > Export / import): with cloud sync in v2, this is the only protection of the owner's data. After it: v1.2.0 Progress photos, then supersets, media controls (each a MINOR). Fixes and small changes are PATCH releases. Catalogue content changes go through `tools/seed/` with a new seed version (keys stay; new keys get appended to the registry). Cloud sync moved to v2 (later or never); the data layer stays sync-ready (`SyncedTable` columns, `dirty` flag, `SyncMerge`) and `design/screens/settings_cloud-*` keeps its design.

**UI building blocks (M2):** `lib/app/widgets/`: `ExerciseImageView` / `ExerciseThumb` (seed image, user photo or muscle placeholder; `ImageWell` removed in v1.0.5), `AlternatingExerciseImages` (v1.0.5), `Overline`, `InfoLine`, `PillBadge`, `TabTitle`, `SearchField`, `AppFilterChip`, `BigButton`, `EmptyState`, dialogs (`showConfirmDialog`, `showTextPrompt`, `showAppSnackBar`), value dialogs (`showGoalDialog` for reps/seconds/rest with optional "max", `showLoadDialog`). Tonal buttons use `AppTheme.tonal(colors)` (the M3 `FilledButton.tonal` would be yellow here). App bars: back-arrow screens use the theme's title spacing (title at 56 dp); tab screens set `titleSpacing: AppSpacing.lg`. Strings are all in `lib/app/strings.dart`.

**Gotchas met in M2:**
- Database watchers (`SyncedWrites.watching`) listen to drift's table-update notifications. Don't go back to a shared `customSelect(...).watch()`: drift caches watched queries by SQL, so watchers shared one stream (fixed in M2; regression test in `test/data/program_repository_test.dart`).
- Widget tests: call `app.settle(tester)` after anything that writes; `tester.pump()` after `enterText` before tapping a button that depends on the text; use `ensureVisible` (not `scrollUntilVisible`) to reach widgets already built off-screen; scope `find.byType(Scrollable)` to the current screen (tabs behind it have scrollables too).
- Screenshots (`tool/screenshots/`) turn on real shadows (`debugDisableShadows = false`); the default test mode draws a black outline instead. `test/helpers/demo_data.dart` builds the design's sample program (Pull A → Push A (next) → Legs, a "level" unit).
- Avoid `cond ? a = x : b = y..remove(z)`: the cascade applies to the whole conditional (this was the muscle-filter bug).

**Where the data layer is (M1):**
- `lib/core/db/`: `tables/` (4 layers; every synced table mixes in `SyncedTable`: id, created_at, updated_at, deleted_at, dirty), `daos/` (`SyncedWrites` stamps the sync columns: always write through `insertSynced` / `patch` / `softDelete`), `app_database.dart` (schema v1; creates the built-in `kg` unit and the single program with fixed ids), `seed/seed_importer.dart`, `database_provider.dart`.
- `lib/features/*/domain/`: pure Dart entities (freezed) and rules: `Rotation`, `EstimatedDuration`, `PlanFormat`, `PlanDiff` ("Update the program?"), `WorkoutClock` (pause, 12 h auto-finish, rest), `SwapRule`, `Records`, `ChartSeriesBuilder`, `LastTime`, `StreakRule`, `StatsRule`, `BodyWeightTrend`, `planSeedMerge`; `lib/core/sync/sync_merge.dart` (`SyncMerge`, for v1.1).
- `lib/features/*/data/`: `CatalogueRepository` (exercises, muscles, personal notes), `UnitsRepository`, `SettingsRepository`, `BodyWeightRepository`, `ProgramRepository`, `WorkoutRepository` (start/log/rest/pause/swap/finish/discard/auto-finish/apply changes), `HistoryRepository` (logged sets and workout summaries: the input of every derived figure).
- `lib/app/bootstrap.dart`: before the first screen, imports the seed (first launch or new seed version), closes a workout idle for more than 12 h, loads the settings.
- Derived data (PRs, charts, streak, stats, last time) is never stored: controllers compute it from `HistoryRepository` with the domain rules.

**Changing the database:** edit the tables, bump `schemaVersion`, run `dart run drift_dev make-migrations` (dumps `drift_schemas/`, regenerates `lib/core/db/app_database.steps.dart` used by `stepByStep` in `app_database.dart`, and creates `test/core/db/migrations/app_database/`, which we delete), add the `fromNToN+1` step, then `dart run drift_dev schema generate --data-classes --companions drift_schemas/app_database test/core/db/migrations/generated/` followed by `dart format`. `test/core/db/migration_test.dart` migrates every dumped version and checks v1 data survives (extend it with each new version). `test/core/db/app_database_test.dart` fails when the tables and the dump disagree. Write the data-model change in Notion > Data & Sync first.

**Tests:** `test/domain` (pure rules), `test/core/db` (schema, built-ins, seed import with the real seed), `test/data` (repositories on an in-memory database, including the full flow start → log → finish → history/PRs/pointer), `test/app` (widget tests). Helpers: `test/helpers/test_env.dart` (`TestEnv`: in-memory database + every repository + a fake clock) and `test/helpers/test_app.dart` (`TestApp`: the whole app on an in-memory database; call `app.settle(tester)` after anything that writes to the database).

**Gotchas met in M3:**
- Widget tests: a database write run with `tester.runAsync` while queries started by the widgets are still pending deadlocks (drift's lock is held by a query waiting on the fake-async zone). Always `app.settle(tester)` between two `runAsync` database calls; `test/widgets/m3_workout_test.dart` has a `db()` helper that does both.
- `WorkoutRuntime` is started from `App.build` (not the bootstrap) so its rest timer lives in the app's zone; in tests it then fires with `tester.pump(duration)`.
- Never read `ref` lazily in `dispose()` (`late final x = ref.read(...)` evaluated in dispose throws): read it in `initState`.
- A widget that repaints on a periodic timer must only `setState` when what it shows changes, or `pumpAndSettle` never returns (timed set view).
- The test font (Ahem) is wider than Inter: rows of buttons need `Wrap`/`Expanded` or they overflow in widget tests.
- `DateFormat` must be used without an explicit locale (see `core/utils/date_text.dart`).
- Helpers: `test/helpers/workout_data.dart` (`WorkoutData`: past history, `richHistory(weeks:)` with rising loads and leg curl switching kg → level, Push A in progress at various points) on top of `DemoData`.

**Gotchas met in M4:**
- A `PopupMenuItem.onTap` that opens a dialog: the menu then pops the top route, i.e. the dialog. Use the button's `onSelected` instead.
- Don't shadow the screen's `context` in `itemBuilder: (context) => …` when an item's action needs the screen.
- In widget tests the body comes before the AppBar in the element tree: scope `find.byIcon(...)` to `find.byType(AppBar)` for app-bar actions.
- After `git checkout -B <branch> origin/main` the upstream is `main`: push with `git push -u origin <branch>` (a bare `git push` is refused).

**How the app session works (owner's instructions):**
- One PR per milestone from the session's branch, CI green, squash-merge, then bring the branch back in line with `main`. Notion Development row: In progress → Done. Report in chat + push notification after each milestone.
- Decisions go to Notion > Technical > Decisions first, then the code.
- After M3 and every later milestone is merged: run the "Release APK" workflow on main, check it succeeded, and put the release link in the report (the owner installs from the release page on the phone). Artifact downloads are blocked in the cloud environment, so never try to download the APK, and never build a release APK locally.

**Toolchain facts (Flutter 3.50 / Dart 3.14):**
- Material lives in the `material_ui` package: import `package:material_ui/material_ui.dart`, never `package:flutter/material.dart` (deprecated). Icons are `Symbols.*_rounded` from `material_symbols_icons` (`fill: 1` for the filled variant).
- Dart 3.14 constructor style is enforced by the lints: `const new({...})` and `factory name(...)` inside the class. `dart fix --apply` rewrites the old style.
- Generated code (`*.g.dart`, `*.freezed.dart`) is git-ignored: run `dart run build_runner build --delete-conflicting-outputs` after cloning or changing annotated files.
- Android: `compileSdk 37` (androidx.core needs it), target = Flutter default (36), `minSdk 26`, core library desugaring on (needed by `flutter_local_notifications`). Application id `com.leflavb.mybodybuildingprogram`: never change it.
- In the Claude cloud environment, Gradle needs two init scripts in `~/.gradle/init.d/`: the environment's own `maven-mirror.gradle`, plus `tools/env/gradle-plugin-mirror.gradle` from this repo (copy it there). Without the second one the Flutter Gradle plugin fails to resolve Kotlin artifacts. The Android platform/build-tools/NDK/CMake are downloaded by the first Gradle build.

**Design checks:** `flutter test tool/screenshots` renders real screens (412 × 915 dp @2x, real fonts) to `build/screenshots/`. `tool/screenshots/harness.dart` has the helpers (`capture` also brings alternating exercise images back to their start image); add one `*_test.dart` per milestone. **`tool/screenshots/current_test.dart` renders every current screen and state** (61 × light/dark) to `build/screenshots/current/`: after a UI change, update it, run it, check the PNGs and copy them to `design/screens/` (list in `design/README.md` § 6). `design/screens/` holds these app screenshots (plus the design-session sheets and the v2 cloud designs); the older `v101_*`, `v104_*`, `v106_*` renders and the HTML-preview screenshots were replaced on 2026-12-17. To refresh Figma, follow `design/figma.md` › Next refresh.

**Release signing:**
- The release keystore (`mbp-release.jks`, alias `mbp-release`) was generated in the M0 session and **given to the owner**; it is not in the repo and never will be. SHA-256 of the certificate: `34:A1:93:EC:C4:C9:C9:55:4C:71:8C:EE:44:67:DB:92:B3:0B:D3:39:C5:49:A8:61:0A:AF:7A:07:59:20:64:D7`. **Never generate a new key**: an APK signed with another key cannot update the installed app.
- Releases are built only by `.github/workflows/release.yml` ("Release APK"), from the repository secrets `RELEASE_KEYSTORE_BASE64`, `RELEASE_KEYSTORE_PASSWORD`, `RELEASE_KEY_ALIAS`, `RELEASE_KEY_PASSWORD` (set and working). The workflow builds the APK, runs `apksigner verify --print-certs` and **fails unless the certificate SHA-256 equals the one above** (`EXPECTED_CERT_SHA256` in the workflow), then publishes the GitHub release `v<pubspec version>` with `my-bodybuilding-program-<version>.apk` attached.
- Flow after each milestone: merge the PR → run "Release APK" with `workflow_dispatch` on `main` (a manual run on another branch builds and checks but publishes nothing; pushing a `v*` tag also publishes) → check the run succeeded → give the owner `https://github.com/le-flav-b/my-bodybuilding-program/releases/tag/v<version>`. Re-running for an existing version replaces the APK of that release.
- Local signing (`android/key.properties`, git-ignored) is not used from the cloud environment.
