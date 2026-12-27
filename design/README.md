# Design: My Bodybuilding Program

Approved design (design session, 2026-11-15; v1.0.1 changes: manual personal records, "Bests" naming, no empty-state art, new app icon; v1.0.4: Settings › Reminders, `repeat` icon on Program's empty state; v1.0.7: portrait only, Duplicate session, exercise preview sheet in the session editor and the picker; v1.0.9: Free workout, designed in the app). **This folder is what app sessions read.** Figma mirrors it for viewing only (refreshed for v1.0.6 on 2026-12-17 with the screenshots below; see [`figma.md`](figma.md)).

Since v1.0.1, "PR" means only a personal record logged by hand; the records computed from the training sets are called **Bests**. The HTML previews and the component sheets still show the v1.0 labels ("New record", "PR" chips); where they differ, this file and the app screenshots in `screens/` win.

| What | Where |
|---|---|
| Tokens (colours light/dark, type, spacing, radius, sizes) | [`tokens.json`](tokens.json) |
| HTML source of every sheet and screen, light + dark | [`preview/index.html`](preview/index.html) |
| Clickable prototype (all flows) | [`preview/prototype.html`](preview/prototype.html) |
| Screenshots of the **current app** (v1.0.9), `<screen>_<state>_<theme>.png`, listed in [§ 6](#6-screenshots-of-the-current-app) | [`screens/`](screens/) |
| Design-session sheets (v1.0 design, 2026-11-15): `foundations.png`, `components_1..4.png`; v2 cloud backup design: `settings_cloud-*` | [`screens/`](screens/) |
| What is in Figma and what is left there | [`figma.md`](figma.md) |

Behaviour is specified in Notion (Features, Screens & Navigation). This file covers **visuals and layout**: what each screen is made of, sizes, states and interactions. Where a screen detail added during the design changed the spec, Notion was updated first.

---

## 1. Foundations

### Theme
- Material 3, `useMaterial3: true`. Build both `ThemeData`s from `tokens.json`: `color.light` / `color.dark` map 1:1 to `ColorScheme` fields (`primary`, `onPrimary`, `primaryContainer`, `surfaceContainerLow`, …). The non-M3 roles (`brand`, `brandLight`, `trophy`, `trophyText`, `success`, `chart1..4`; `imageWell` was removed in v1.0.5) go in an `AppColors` `ThemeExtension`.
- Theme mode: System / Light / Dark (Settings).
- **Orientation**: portrait only (v1.0.7). Every screen, dialog and sheet is laid out for the 412 × 915 portrait frame; the app never rotates (Flutter `setPreferredOrientations` + the activity's `screenOrientation`).

### Colour decisions (WCAG AA)
| Pair | Ratio | Use |
|---|---|---|
| White on brand coral `#F55E42` | 3.1:1 ✗ | Never for text. Coral is **brand** only: logo, rest-timer ring, large graphics. |
| `#FCFCFC` on light `primary` `#C23E27` | 5.1:1 | Light theme buttons, active states |
| `#181B1E` on dark `primary` `#F68974` | 7.2:1 | Dark theme buttons (dark text on light coral) |
| Yellow `#FFC854` | 1.5:1 on light | Fill only (trophy, Best / PR chips) with dark text `#181B1E`. Text on light: `trophyText` `#8A5A00`. |
| Chart series `chart1..4` | ≥ 3:1 vs surface | One colour per load unit, in order of first use on the exercise |

Yellow is reserved for records (trophy, training-best chips/points, personal records) and the personal setup note strip (`secondaryContainer`). Selected states use `primaryContainer`.

### Type (Inter; Kameron Bold for the logo only)
`timer` 96/104 600 tabular · `displaySmall` 40/48 600 tabular · `headlineLarge` 32/40 700 · `headlineMedium` 28/36 700 · `headlineSmall` 24/32 600 · `titleLarge` 22/28 600 · `titleMedium` 16/24 600 · `titleSmall` 14/20 600 · `bodyLarge` 16/24 · `bodyMedium` 14/20 · `bodySmall` 12/16 · `labelLarge` 14/20 600 · `labelMedium` 12/16 600 · `labelSmall` 11/16 600 · `logo` Kameron 22/28.
Every number that changes live (timers, steppers, stats) uses tabular figures (`FontFeature.tabularFigures()`).

### Spacing, radius, sizes
- 4-pt grid: `xxs 2 · xs 4 · sm 8 · md 12 · lg 16 · xl 24 · xxl 32 · xxxl 48`. Screen padding 16.
- Radius: `xs 4` (text fields, snackbar) · `sm 8` (chips, thumbnails, menus) · `md 12` (exercise images, steppers) · `lg 16` (cards, rows, FAB) · `xl 28` (hero cards, dialogs, bottom sheets) · `full` (buttons).
- Touch targets ≥ 48. Buttons 48 high; **big** buttons 64 high / 18 sp for the one main action of a screen (Start, Done, Finish, Stop, Resume). App bar 64, nav bar 80.

### Icons
Material Symbols **Rounded** → Flutter `Icons.<name>_rounded` (no extra package). Filled variant for the active nav tab and for play/trophy/fire. Names used: `today`, `fitness_center`, `monitoring` (→ `Icons.insights_rounded` if missing), `person`, `play_arrow`, `pause`, `stop`, `check`, `close`, `add`, `remove`, `history`, `schedule`, `timer`, `skip_next`, `swap_horiz`, `view_list`, `drag_indicator`, `more_vert`, `edit`, `edit_note`, `push_pin`, `trophy` (→ `Icons.emoji_events_rounded`), `local_fire_department`, `flag`, `block`, `delete`, `inventory_2`, `restore`, `straighten`, `accessibility_new`, `settings`, `contrast`, `cloud_upload`, `sync`, `add_a_photo`, `photo_camera`, `image`, `exercise` (→ `Icons.fitness_center_rounded`), `done_all`, `menu_book`, `repeat` (the loop; was `replay` until v1.0.4, which read as "retry"), `replay` (undo a skip in the workout list), `visibility_off`, `lock`, `info`, and for the reminders (v1.0.4) `notifications`, `monitor_weight`, `event_repeat`; v1.0.5 adds `category` (Movements), `unfold_less` / `unfold_more` (player images), `star` (main equipment), `arrow_drop_down`; v1.0.6 adds `south` (match load) and `expand_less` (the rest view's NEXT card opens the Up next sheet); v1.0.7 adds `visibility` (the coral eye that opens the exercise preview sheet).
Fallbacks where the Symbols name has no `Icons` constant: `monitoring` → `insights`, `trophy` → `emoji_events`, `exercise` → `fitness_center`. If the coding session prefers exact glyphs, adding `material_symbols_icons` is a dependency decision (Notion > Technical).

### Images
- **Exercise illustrations (v1.0.5)** have transparent backgrounds and sit **directly on the surface or card** in light and dark themes (`BoxFit.contain`). The white image well (`imageWell` token) is gone. A user photo or the placeholder is clipped to a rounded tile (radius 12; 8 for small thumbnails).
- Each exercise has a **start** and an **end** image (end missing for static holds such as the plank). Thumbnails show the start image, still.
- **Alternating images** (detail, player): start and end alternate, each ~1 s, with a 300 ms crossfade; no labels. Tap pauses / resumes (a small `pause` glyph in a 24 circle, bottom right, while paused); a horizontal swipe shows the other image and pauses. With **reduce motion** (Android "Remove animations") both images sit side by side, still. One image only: shown still.
- No image → **placeholder by primary muscle**: region photo (`chest/triceps`, `back/biceps`, `legs`, `abs`; shoulders → chest) shown `cover`, 55 % opacity, desaturated, with the muscle name in a small white label at the bottom. Exported region images: `preview/assets/img/placeholder_*.png` (from `legacy/`).
- `trophy.png` for the "New best" overlay. Empty states have no illustration (v1.0.1): they use an icon in a 96 circle.
- **App icon** (v1.0.2, `tool/icon/fist_dumbbell_painter.dart`): a fist gripping a dumbbell, flat with no outlines, on brand coral. The hand is the first app's icon redrawn (thumb block with its tip over the index finger, finger tops stepping down to the little finger, knuckle line, curved thumb line, diagonal wrist, wrist crease), narrowed to 85 % and enlarged 8 %; off-white `#FCFCFC`. The dumbbell is brand yellow, two plates per side with the bar visible next to the hand. Parts are separated by thin transparent gaps (so the monochrome themed icon reads). In the 108 dp layer: 62 dp wide, 2 dp below centre (optical centring), inside the 66 dp safe zone. Same drawing on the Android 12+ and older splash. Launcher label "My Program".
- English asset names are in `preview/assets/img/`.

---

## 2. Components

See `screens/components_1..4.png` and `preview/components-*.html`.

| Component | Spec |
|---|---|
| **Bottom nav** | M3 `NavigationBar`, 80 high, `surfaceContainer`. 4 destinations: Today `today`, Program `fitness_center`, Progress `monitoring`, Profile `person`. Labels always shown; active = filled icon in a 64×32 `primaryContainer` pill. Hidden during the workout. |
| **Buttons** | Filled / tonal / outlined / text, 48 high, pill. Big = 64 high. Destructive = `error` text button. Icon button 48. Extended FAB 56, radius 16, `primaryContainer`. |
| **Session card** (Today) | `surfaceContainer`, radius 28, padding 20. Overline "Next session · n of N" (primary), name `headlineMedium`, meta row (exercises, ~duration, last done) with 18 px icons, up to 5 thumbnails 48×48 (radius 8) + "+n", big Start, row of 2 text buttons: Other session · Skip. |
| **Free workout button** (Today, v1.0.9, `today_normal_*`, `today_empty_*`) | Tonal (`primaryContainer`), 56 high, full radius, filled `bolt` icon + "Free workout". Full width, 12 under the session card; at its own width under "Create your first session" on the empty state. Hidden while a workout is in progress (the Resume banner replaces it). |
| **Session row** (Program, pick sheet) | ≥ 72 high, `surfaceContainerLow`, radius 16. Drag handle, number in a 32 circle, name + meta, `play_circle` icon button. Next session: `primaryContainer` + "Next" badge (primary pill, 20 high). |
| **Exercise row** | ≥ 80 high. Start image 64 (on the surface), name `titleMedium`, planned sets `bodyMedium` ("4 × 10 · 40 kg", pyramid "12, 10, 8 · 5–7 level", time "3 × 0:45", "3 × max"), last time `bodySmall` with `history` icon. Variants: catalogue (muscles instead of sets, chevron), workout-list status (leading 28 status circle: done `success` ✓ / now `primary` ▶ with tinted row / to do outline ring / skipped grey + strike-through). |
| **Set row** | Done: 24 circle `success` ✓, logged value, "last …" right; "Best" trophy chip if it beat a training best. Upcoming: grey number, target, last. **Current set card**: `surfaceContainer` radius 16, header (primary number, "Target …", "Last …"), two steppers, big **Done**. "Add set" text button below the list. **Match load** (v1.0.6, `player_match-load_*`): when the set before was done with another load than planned and this set still has that planned load (same unit, or bodyweight), a small pill "Use 42.5 kg" (28 high, `primaryContainer`, `south` arrow 16, `labelMedium`) sits at the end of the card's Target line when the line has room for it (`player_match-load-inline_*`), otherwise centred above the load box (`player_match-load_*`, e.g. when "Last …" fills the line); tap = this set's target takes that load (this workout only). Hidden once used or when I change this set's load. |
| **Stepper** | Label (Reps / Time / Load + unit chip), − and + round 48 buttons, value 32 sp tabular. Pre-filled with the target; a changed value turns `primary`. Reps ±1, time ±5 s, load ± unit step. No load = "Body", negative = "−10" (assisted). Tap the value (v1.0.6; long-press too) → keypad dialog (load dialog / reps / time). Same in the edit-set sheet. |
| **Unit chip + menu** | 24-high outlined chip "kg ▾" on the load stepper. Menu: units with their step, selected = `primaryContainer` + check, separator, "Manage units". Applies to the remaining sets of that exercise. |
| **Rest timer** | Ring 280, stroke 12, track `surfaceContainerHigh`, progress `brand`, round cap, drains clockwise from 12 o'clock. Centre: "REST" label, time `timer` 96 sp, "of 1:30". Controls: −15 and +15 round 64 buttons, tonal big Skip. Next-up card below (next set, or next exercise after the last set), with an `expand_less` chevron: tap → Up next sheet (v1.0.6). |
| **Up next sheet** (v1.0.6, `player_up-next_*`) | Modal bottom sheet with drag handle, at most 85 % of the height. Top: compact rest pill (`surfaceContainerHigh`, full radius: `timer` icon in `brand`, "REST", time `titleLarge` 700 tabular, Skip text button), counting down live. Scrolling body: name `headlineSmall` 700, muscles, alternating images 200 high (side by side with reduce motion; one image still), "FORM CUES" + description, setup note strip (editable; an empty save clears it back to "Add setup note"). About the exercise of the upcoming set (same or next exercise). Opens only from the rest view's NEXT card (never by itself); closes by itself when the rest ends or is skipped; swipe down to close. |
| **Exercise preview sheet** (v1.0.7, `session-editor_preview_*`, `exercise-picker_preview_*`) | The Up next sheet's body without the rest pill (`ExerciseSheetBody` in `up_next_sheet.dart`): name, muscles, alternating images 200 high, "FORM CUES", then the setup note strip (editable). No planned sets, also from the session editor (removed in 1.0.7+16: the card already shows them). Opened by the **preview eye**: `visibility` icon 20 in `brand` coral, 48 touch target, tooltip "Preview exercise". Swipe down or tap outside to close. |
| **Timed-set timer** | Same ring. Lead-in: `secondary` (yellow) ring, "GET READY", 3-2-1 with beeps. Hold: `primary` ring counts down, "target · last" under the time, big **Stop**; at 0 → beep, set logged automatically, rest starts. Max: no progress arc, counts up, shows best. |
| **Trophy chip** (`TrophyChip`, was PR chip) | 24 high pill, `trophy` fill, dark text, filled trophy icon: "Best" (training best, default), "Best PR" (personal records), "Heaviest · 42.5 kg", "Longest hold · 1:20". |
| **Multi-unit chart** (`fl_chart`) | In a `surfaceContainerLow` card. One point per workout (best load / best reps / best time). Each unit its own colour (`chart1..4`) and scale: first visible unit → left axis, second → right axis, others drawn without labels. Unit name above each axis in its colour. Lines only join points of the same unit. Best points: 6 px `trophy` dot with dark outline. Tap/drag: dashed vertical cursor + inverse-surface tooltip (date, best set, "Best"). Legend chips toggle units. Range segmented row 1M / 3M / 6M / 1Y / All. |
| **Calendar month** | Header month + chevrons (next disabled on current month). 7 columns Mon–Sun + a narrow week column. Trained day: 40 circle `primary`; 2 workouts: small dot; today: ring. Week column: `check_circle` brand = target reached, ring = missed, … = current week. Below: streak chip + "Best: n weeks". |
| **Streak chip / week strip** | Chip 32 high, `secondaryContainer`, brand fire icon, "2 weeks"; "No streak" grey. Week strip: 7 × 36 circles, trained `primary`, today ringed. |
| **Stat tile** | `surfaceContainerLow`, radius 16, label `bodySmall` + icon, value 28 sp tabular (units small, grey), optional delta line `success` ↑ / `error` ↓. |
| **Dialogs** | `surfaceContainerHigh`, radius 28, padding 24, title 24 sp. Multi-choice: stacked full-width buttons, safest main action first, destructive last (red text). Two-choice: right-aligned text + filled. Leave workout (summary tiles + Finish now / Keep going / Discard), Resume workout (Resume / Finish with what's logged / Discard), Update the program? (list of changes + No, keep it / Update), archive/delete confirmations. |
| **Snackbar** | Inverse surface, radius 4, action in `inversePrimary` (e.g. "Set 3 removed · Undo"). |
| **Trophy overlay** | Full-screen dark scrim, `trophy.png` 260 wide + confetti burst, "NEW BEST" (yellow; was "New record" before v1.0.1), value 40 sp, "Exercise · best type", "Previous best: …", yellow big "Nice!". Closes on tap or after 4 s; rest timer keeps running (strip at the bottom). |
| **Resume banner** | `primary` card radius 28: pulsing dot "In progress · 38:12", session name, "Exercise 3 / 6 · 14 sets logged", 56 round play button (inverted colours). |
| **Empty state** | Centered: icon in a 96 circle (`surfaceContainer`, 40 icon), title 20 sp (24 for the first-launch welcome), body 14 sp max 280 wide, optional CTA. No illustrations. |
| **PR card** (`PrSummaryCard`, v1.0.1) | `surfaceContainerLow`, radius 16. 40 trophy circle (`trophy` fill when there is a PR, grey otherwise), overline "PERSONAL RECORD", best PR `titleLarge` 700 tabular (or "No PR yet"), "date · History · n", tonal 48 + button (Add PR), chevron. Tap → Personal records. |
| **PR dialog** (v1.0.1) | Dialog "Add PR" / "Edit PR": date button (today by default, no future dates), then for a reps exercise Load (optional) + unit dropdown, then Reps (helper "A load, reps, or both."); for a time exercise Time ("Minutes:seconds, or seconds") then Load + unit. Note (optional). Errors under the field. Cancel / Save. |
| **Exercise picker** | Modal bottom sheet ~90 % height, radius 28 top, grab handle. Title "Add exercise" / "Swap exercise" + "New" text button, subtitle when swapping, 56-high pill search, scrollable muscle filter chips (multi-select; swap starts on the current exercise's primary muscle), catalogue rows (well 56), each ending with the preview eye (v1.0.7): it opens the exercise preview sheet **over the picker** (a second modal sheet; the picker keeps its search, filters and scroll below it). Tapping the row itself picks. |
| **Filter chips / search** | Chips 32 high radius 8, outlined; selected `primaryContainer` with check. "Archived" chip with `inventory_2`. |
| **Unit editor** | Dialog: Name (outlined field, helper "Shown after the value"), Step field, Decimals segmented 0/1/2, live preview "5 → 6 → 7 level". Edit adds "Archive" on the left. kg is locked. |
| **Settings tiles** | 56+ list tiles: leading icon, title/subtitle, trailing value + chevron, M3 switch, or inline − n + stepper. Section labels `titleSmall` in `primary`. |
| **Weekday picker** (v1.0.4) | One row of 7 round toggles Monday → Sunday, 40 circles in 48 touch targets, spread across the width (16 side padding), single letter `labelLarge` (M T W T F S S; screen readers say the full day). Selected: `primary` fill, `onPrimary` letter. Not selected: 1 px `outline` ring, `onSurfaceVariant` letter. The last selected day can't be turned off. |

---

## 3. Screens

Phone frame 412 × 915 dp. Status bar 24, gesture bar 24. Files: `screens/<screen>_<state>_<theme>.png`.

### Today (tab 1) · `preview/screens-today.html`
- **Layout**: app bar with the logo (Kameron, `brand`) → date overline + "Last workout yesterday" → **session card** → **Free workout button** (v1.0.9) → **week card** ("This week · 2 / 3" + streak chip + week strip) → **last workout card** (history icon, "Pull A · yesterday", "52 min · 18 sets · 1 best", chevron → Workout detail).
- **States**: `normal`; `after-workout` (next session advanced, week target reached); `in-progress` (Resume banner replaces the card and the Free workout button, then an "Up next in Push A" card with the current exercise and set; tap banner → Player); `empty` (first launch: `fitness_center` icon in a 96 circle, "Welcome!", "Your program is a loop of sessions. Create the first one and this screen will always tell you what's next." (no example), big "Create your first session" → Session editor, then the Free workout button); `pick-session` (bottom sheet "Start another session", note that the pointer follows what you do, session rows with last done; play → Session preview).
- Free workout (v1.0.9) → straight to the Player, on its empty state (no preview, no list view). Skip → pointer moves, snackbar with Undo.

### Session preview · `screens-workout.html`
Back, session name, edit (→ Session editor). Meta row. Info line "Changes here apply to this workout only." Exercise rows with drag handles (reorder; swipe/⋮: swap, remove, edit sets). "Add exercise". Sticky bottom bar with big **Start workout**.

### Workout player · `screens-workout.html`, `screens-workout-2.html`
- **Header** 56: close X (→ Leave dialog), session name + "elapsed · ~left" (tabular), **pause**, list view. Below: segmented progress bar, one 4-high segment per exercise (done `success`, current `primary`, skipped `outlineVariant`).
- **Rep-based** (`player_reps`): exercise block (v1.0.5: full-width 200-high alternating images with a `unfold_less` button top right; collapsed: alternating 96 thumbnail and an `unfold_more` button next to ⋮; the choice holds while the app runs; "EXERCISE 1 / 6" overline, name 24 sp, muscles, "Form cues" expand, ⋮ = swap / skip / change unit; no exercise note since v1.0.6) → personal setup note strip (`secondaryContainer`, pin icon, `edit` icon on the right; tap → "Setup note" dialog, saved at once to my exercise notes; empty: "Add setup note" text button with the pin, `player_timed-ready_*`) → set rows with the current set card → "Add set". Footer (`surfaceContainerLow`): "NEXT EXERCISE" + name/plan + thumbnail.
- **Resting** (`player_resting`): "Set 3 · 10 × 40 kg logged" row with Edit, rest timer, controls, next-up card (tap → **Up next sheet**, v1.0.6, see components), same footer. Replaces the set list while resting; returns to it on Skip / end.
- **Time-based** (`player_timed`): compact exercise header (alternating 72 thumbnail), set chips (done value / "Set 2" current / upcoming), timer ring (lead-in → hold), big Stop, helper line. Before Start, the current set card shows Time stepper + Log / Start (see components 2).
- **Best trophy** (`player_new-best`): overlay "New best" as in components.
- **Paused** (`player_paused`): blurred surface over the player, 96 circle pause icon, "PAUSED", frozen elapsed time 72 sp, explanation + what's next, big Resume, Finish / Discard text buttons.
- **Free workout** (v1.0.9): the same player, without a plan.
  - Header: "Free workout" + elapsed time only (no "~left").
  - **No exercise yet** (`player_free-empty`): icon empty state (`fitness_center`), "No exercises yet", "Add the exercises you want to do in this workout.", big **Add exercise** → exercise picker.
  - **Set to do** (`player_free`): an added exercise has one set, pre-filled from last time ("Target 10 × 40 kg"), or "No target" when it was never done. Under the sets, two text buttons: Add set (copies the previous set as done) · Add exercise.
  - **Resting** (`player_free-resting`): the rest always starts, also after the only set. Outlined Add set · Add exercise under the controls (under the next-up card when there is one).
  - **Nothing left to do** (`player_free-next`): stays on the exercise (no "All sets are logged" screen) with big **Add set**, outlined Add exercise, text Finish workout.
  - Footer "NEXT EXERCISE" only when another exercise is waiting.
- Keep screen on (setting) applies here. Ongoing notification mirrors the rest countdown / "Paused".

### Workout list view · `screens-workout-2.html`
Back (to player), "Push A · exercises", "18:22 · 2 / 6 done", pause. Exercise rows with status + drag handles; current row tinted with ⋮ menu (Go to exercise, Swap, Skip, Change unit, Remove in red). "Add exercise". Sticky big **Finish workout** (→ summary flow). **Swap** opens the picker ("Replacing Overhead press. Sets already logged stay on it.").

### Workout summary · `screens-workout-2.html`
1. If the plan changed: **Update the program?** dialog first (list of changes; skipped exercises are listed but stay in the program).
2. Summary: "WORKOUT COMPLETE" overline, session name, date and time range; 3 tiles (Duration, Sets, Exercises x / y); "New bests · n" with best items (trophy circle, exercise · best type, value + "was …"); Workout note field; info line "Next session: Legs"; sticky big **Done** → Today.
3. **Free workout** (v1.0.9, `summary_free`): never asks to update the program. Headline "Free workout". Above the note: "Workout name" field, pre-filled "Free workout · Chest, Triceps" (primary muscles of the exercises done; kept as the name in the history; empty → "Free workout"), and tonal full-width **Save as a new session** (`add`) → a session with that name at the end of the loop, snackbar "… added to the program"; the button then reads "Saved as a new session" (`check`, disabled).

### Program (tab 2) · `screens-program.html`
Title "Program". "Exercises" entry card (→ catalogue, count). "SESSIONS · LOOP OF 3" + "Drag to reorder". Session rows (tap body → editor, play → preview). Loop note "After Legs, back to Pull A". Extended FAB "Add session" → name dialog (label "Session name", no example hint). No sessions: icon empty state (`repeat`, the loop arrows, since v1.0.4; `screens/program_empty_*`) with "Create your first session".

### Session editor
Back, "Edit session", ⋮ menu (`session-editor_menu_*`): **Duplicate session** (v1.0.7) then **Delete session** (error colour). Duplicate creates "Push A (copy)" right after the original in the loop, replaces this editor with the copy's (Back → the screen below) and shows the snackbar "Session duplicated" (`session-editor_duplicated_*`). Name field. Exercise **cards** (drag handle, start image 48, name, one-line summary "4 × 10 · 40 kg · rest 2:00", preview eye (v1.0.7, → exercise preview sheet, no planned sets, `session-editor_preview_*`), expand chevron). Expanded card: set table (# · Reps/Time · Load · Unit · ✕), 40-high value boxes ("max" in primary, "Body" grey, "+5"/"−10"), "Add set" (copies last), rest chip "Rest 1:30", delete exercise. Tonal block "Add exercise" (→ picker).

### Exercises (catalogue)
Back, "Exercises". Search ("Search 427 exercises"; matches names, aliases and movement names), two chip rows: Archived toggle + muscles, then equipment (v1.0.5). Within a row chips are any-of; between rows they combine (muscle AND equipment). Results are **grouped by movement** (v1.0.5): `titleSmall` `onSurfaceVariant` header per movement, A–Z, "Other" (no movement) last. Catalogue rows → Exercise detail. The exercise picker uses the same list. Extended FAB "New exercise". No match → empty state with "Create '…'".

### Exercise detail / edit
- **Detail**: back + edit. Alternating images 240 high (screen padding on the sides, no tile). Name 26 sp, measure ("Reps"/"Time"), movement · equipment line (`bodyMedium` `onSurfaceVariant`, e.g. "Bench press · Barbell · Bench"), "Also called: …" aliases (`bodySmall`), muscle chips (primary in `primaryContainer`), description with bullet cues, "My notes / setup" card (editable in place), Progress link card (best + count + sparkline) → Exercise progress, **PR card** (always shown) → Personal records (`exercise-detail_default_*`).
- **Edit**: close + Save. "Photos": two 160-high tiles side by side, **Start** and **End (optional)** (empty: `surfaceContainer` with `add_a_photo`); tap → bottom sheet Camera / Gallery / Remove photo. Removing Start moves End to Start; an End photo picked with no Start becomes the Start. No start photo: "No photo: the muscle placeholder is shown". Name, description fields, Measure segmented (Reps / Time), **Movement** field (outlined, `arrow_drop_down`) → sheet: None, "New movement…" (name dialog), movements A–Z; **Equipment** chips ("the first one picked is the main one": picked chips first, in pick order, filled `primary`, the main one with a `star` icon; then the others outlined), muscle chips (tap 1 = primary filled, 2 = secondary tonal, 3 = off). Bottom: only the action that applies: Delete (never used) or Archive (has history) / Restore (archived).

### Progress (tab 3) · `screens-progress.html`
Title + M3 primary tabs **Calendar · Exercises · History**.
- **Calendar**: calendar month component, streak row, 2 tiles (workouts / time this month). Tap a trained day → Workout detail (or a short list if 2).
- **Exercises**: search, "Sorted by last done · n exercises", rows (well 52, name, "2 days ago · best 42.5 kg", 64×28 sparkline in `chart1`) → Exercise progress.
- **History**: month headers with totals, workout rows (date block 48×52, session name + best count badge, "52 min · 18 sets", chevron) → Workout detail.

### Exercise progress
Back, exercise name, ⓘ (→ Exercise detail). **PR card** first (v1.0.1). Then the overline "BESTS" and the best tiles (training bests), one per unit (left border in the unit's chart colour). Unit legend chips. Multi-unit chart + range. "All sets · n workouts" grouped by workout: date + session, set pills (unit dot, best pills yellow with trophy). No training yet: the PR card, then a small "Not done yet" note (64 circle `monitoring`) instead of the bests and chart (`exercise-progress_default_*`).

### Personal records (v1.0.1) · `screens/personal-records_*`
From Exercise detail, Exercise progress and Profile. App bar: back, "Personal records" with the exercise name below (`bodyMedium`, `onSurfaceVariant`), ⓘ (→ Exercise detail).
- **Default**: best card (`secondaryContainer`, radius 28, padding 20: "Best PR" trophy chip, value `displaySmall` 700 tabular, full date, note; if other series exist (other units, or no load) a divider, overline "IN OTHER UNITS" and one line each: value + date). Overline "HISTORY · n". PR rows newest first: value `titleMedium` tabular (+ "Best PR" chip on the current bests), "date · note" `bodyMedium`, ⋮ (Edit PR / Delete PR in red). Tap a row → Edit. Extended FAB "Add PR".
- **Empty**: icon empty state (trophy), "No PR yet", "A PR is an attempt you make on purpose, when you want. It stays apart from your training sets and their bests.", filled "Add PR".
- **Add / edit**: PR dialog (components). Delete asks "Delete this PR?" (destructive).

### Workout detail
Back, session name, ⋮ (delete workout). Meta (date/time, duration, sets). Workout note card (edit). Per exercise: thumbnail 40, name, ⋮ (see progress, remove; no exercise note since v1.0.6); set lines (number, value, PR chip, edit pencil → edit/delete set). Edits recompute PRs and charts.

### Profile (tab 4) · `screens-profile.html`
Title + gear (→ Settings). Bodyweight card (radius 28: "BODYWEIGHT · TODAY", value 32 sp, change vs last week, sparkline, filled + button → log entry; tap card → Bodyweight). Stat tiles (workouts, time, sets, streak · best, this month vs last for workouts and time). "Latest PRs" (v1.0.1): the 5 most recent personal records: 40 trophy circle (`trophy` fill), exercise name, date, value right → that exercise's Personal records (`profile_latest-prs_*`). None: "Your personal records appear here. Add one from an exercise."

### Bodyweight
Back, "Bodyweight". Value 40 sp + change over 30 days (neutral colour). Trend chart (single `primary` line, last point dot, range row). Entries: value, date (+ note), change from previous, ⋮ (edit / delete). Extended FAB "Log weight" (dialog: date/time, kg, note).

### Settings, Load units, Muscles, Equipment, Movements
- **Settings**: Appearance (Theme segmented System / Light / Dark) · Library (Load units with count + list, Muscles with count, Equipment (`fitness_center`) with count, Movements (`category`, "Group exercises in the catalogue") with count) · Workout (Default rest, Timer sound, Timer vibration, Keep screen on) · Streak (Weekly target − n +) · Reminders (v1.0.4, below) · About (Version).
- **Reminders** (v1.0.4, `screens/settings_reminders_*`): section label "Reminders" after Streak. Two switch tiles, both off by default:
  - **Training reminder** (`notifications`). Subtitle "Off", or when on the days and time: "Mon, Wed, Fri · 18:00" ("Every day · 18:00" with all 7). When on, below it: the weekday picker (default Mon, Wed, Fri) and a "Time" tile (`schedule`, trailing "18:00 ›") → Material time picker, 24-hour.
  - **Weigh-in reminder** (`monitor_weight`). Subtitle "Off", or "After 14 days · 08:00". When on, below it: "Remind me after" (`event_repeat`, subtitle "Days without a weigh-in", trailing "14 days ›") → number dialog "Days without a weigh-in" (− / +, 1–60, presets 7 / 14 / 30, Cancel / OK), and a "Time" tile (default 08:00) → time picker.
  - Turning a switch on asks for the notification permission first. **Refused**: the switch stays off and a dialog explains (no icon): title "Notifications are off", body "Reminders need notifications. Allow them for My Bodybuilding Program in Android settings (Apps › My Bodybuilding Program › Notifications), then turn the reminder on again.", filled "OK".
  - Notifications (own "Reminders" channel, app icon): training "Time for Push A" / "Your next session is ready. Tap to open Today." (empty program: "Time to train" / "Create your first session and start your program."); weigh-in "Time to weigh in" / "Your last weigh-in was 15 days ago." ("…was yesterday."; none yet: "Log your bodyweight to follow your trend."). Tap: training → Today; weigh-in → Profile with the log-weight dialog open.
- **Load units**: info line "Loads are never converted between units." Rows: kg (lock, "Built in · step 0.5 · 1 decimal"), custom units ("Step 1 · 0 decimals · used in 2 exercises", edit → unit editor). "Archived" section with Restore. FAB "Add unit".
- **Muscles**, **Equipment**, **Movements** (v1.0.5: one shared screen): rows with exercise count + edit (rename; the dialog offers Hide when used, Delete when not); "Hidden" section (visibility_off → show). FAB "Add muscle" / "Add equipment" / "Add movement". A hidden movement still groups its exercises.
- **Cloud backup (v1.1, not in v1)**: first Settings section. Signed out: card with `cloud_upload`, "Back up your training", explanation, outlined "Sign in with Google". Signed in: avatar, name, email, "Backed up 2 min ago" (`success`), Sync now (tonal) + Sign out (outlined).

---

## 4. Prototype flows

`preview/prototype.html` (open locally in a browser; light/dark toggle; "Show hotspots"). Hotspots come from `data-go` attributes in the screen HTML (`tools/build_proto.mjs` → `proto.js`).
1. **Main**: Today → Start → Session preview → Start workout → Player (Done) → Best trophy (Nice!) → Resting → list view → ⋮ Swap → picker → list → Finish workout → Update the program? → Summary → Done → Today with the next session advanced.
2. Pause: Player → pause → Paused → Resume.
3. Progress → Exercises → Exercise progress (and History → Workout detail).
4. Profile → Settings → Load units (and Muscles, Bodyweight).
5. Program → Exercises → Exercise detail → Edit / Progress.

Figma's **Screens & Prototype** page (since 2026-12-17) links the app screenshots of § 6 with transparent hotspots (*On click → Navigate*, dissolve 200 ms) and four flow starting points per theme: Today → Preview → Player → Summary → Today; Progress → Exercise progress; Profile → Settings → Load units; Catalogue → Exercise detail → Personal records. The hotspot rectangles are in [`figma_prototype.json`](figma_prototype.json) and the node ids in [`figma.md`](figma.md).

## 5. Maintaining the previews

```
node design/preview/tools/build_tokens.mjs                      # tokens.json → tokens.css + tokens.js
VW=3200 node design/preview/tools/shoot.mjs screens-today.html ../../build/preview-shots '[data-shot]' 2
node design/preview/tools/build_proto.mjs                       # hotspots → proto.js
```
`shoot.mjs` uses the preinstalled Playwright. Don't write its output to `screens/` any more: since v1.0.6 that folder holds the app screenshots (§ 6), apart from the design-session sheets. Shared styles: `preview/app.css`. The light/dark copies of each sheet come from one `<template>` (`review.js`).

## 6. Screenshots of the current app

Rendered from the real app (v1.0.9) by `flutter test tool/screenshots/current_test.dart` (412 × 915 dp at 2×, real fonts, demo data from `test/helpers/demo_data.dart` and `workout_data.dart`; alternating exercise images show their **start** image). The suite writes to `build/screenshots/current/`; copy the PNGs here to refresh. Each state exists as `<screen>_<state>_light.png` and `_dark.png`: **61 states, 122 files**. The same images, in the same order, are on Figma's Screens & Prototype page.

| Tab | File stem (`screens/<stem>_light.png` / `_dark.png`) | What it shows |
|---|---|---|
| Today & workout | `today_normal` | Today · normal |
|  | `today_pick-session` | Today · pick another session |
|  | `today_in-progress` | Today · workout in progress |
|  | `today_after-workout` | Today · after the workout |
|  | `today_empty` | Today · empty (first launch) |
|  | `preview_default` | Session preview |
|  | `player_reps` | Player · reps |
|  | `player_match-load` | Player · match load (Use 42.5 kg) |
|  | `player_match-load-inline` | Player · match load on the Target line |
|  | `player_new-best` | Player · new best |
|  | `player_resting` | Player · resting |
|  | `player_up-next` | Player · resting, Up next sheet |
|  | `player_timed-ready` | Player · timed, ready |
|  | `player_timed` | Player · timed, holding |
|  | `player_paused` | Player · paused |
|  | `player_free-empty` | Player · free workout, no exercise yet (v1.0.9) |
|  | `player_free` | Player · free workout, set to do (v1.0.9) |
|  | `player_free-resting` | Player · free workout, resting (v1.0.9) |
|  | `player_free-next` | Player · free workout, nothing left to do (v1.0.9) |
|  | `workout-list_default` | Workout list |
|  | `workout-list_menu` | Workout list · exercise menu |
|  | `workout-list_swap` | Workout list · swap picker |
|  | `summary_update-prompt` | Summary · Update the program? |
|  | `summary_default` | Summary |
|  | `summary_free` | Summary · free workout (v1.0.9) |
| Program | `program_default` | Program |
|  | `program_empty` | Program · empty |
|  | `session-editor_default` | Session editor |
|  | `session-editor_preview` | Session editor · exercise preview sheet (v1.0.7) |
|  | `session-editor_menu` | Session editor · ⋮ menu: Duplicate / Delete session (v1.0.7) |
|  | `session-editor_duplicated` | Session editor · the copy, "Session duplicated" (v1.0.7) |
|  | `session-editor_empty` | Session editor · empty |
|  | `exercise-picker_default` | Exercise picker |
|  | `exercise-picker_preview` | Exercise picker · preview sheet over the picker (v1.0.7) |
|  | `catalogue_default` | Catalogue · grouped by movement |
|  | `catalogue_filtered` | Catalogue · filters (Chest + Dumbbell) |
|  | `catalogue_no-match` | Catalogue · no match |
|  | `exercise-detail_default` | Exercise detail (start image) |
|  | `exercise-edit_default` | Exercise edit |
|  | `personal-records_default` | Personal records |
|  | `personal-records_add` | Personal records · Add PR |
|  | `personal-records_empty` | Personal records · empty |
| Progress | `progress_calendar` | Progress · Calendar |
|  | `progress_exercises` | Progress · Exercises |
|  | `progress_history` | Progress · History |
|  | `progress_empty` | Progress · empty |
|  | `exercise-progress_default` | Exercise progress |
|  | `exercise-progress_two-units` | Exercise progress · two units |
|  | `workout-detail_default` | Workout detail |
| Profile & settings | `profile_default` | Profile |
|  | `profile_latest-prs` | Profile · latest PRs |
|  | `profile_empty` | Profile · empty |
|  | `bodyweight_default` | Bodyweight |
|  | `bodyweight_empty` | Bodyweight · empty |
|  | `settings_default` | Settings |
|  | `settings_reminders` | Settings · Reminders on |
|  | `load-units_default` | Load units |
|  | `load-units_editor` | Load units · unit editor |
|  | `muscles_default` | Muscles |
|  | `equipment_default` | Equipment |
|  | `movements_default` | Movements |

Not rendered from the app: `foundations.png`, `components_1..4.png` (design-session sheets, v1.0 labels) and `settings_cloud-signed-in/out_*` (cloud backup, v2 design, not in the app).
