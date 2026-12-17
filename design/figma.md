# Figma mirror: status

File: [My Bodybuilding Program](https://www.figma.com/design/ut2qBne1bdpEzGoDeNldNK/My-Bodybuilding-Program) (Starter plan). **Viewing only: app sessions read `design/`, never Figma.**

Last refresh: **2026-12-17** (Figma refresh session, app v1.0.6). The Figma file now shows the current app from real screenshots.

| Page | Link | Content |
|---|---|---|
| `Archive (legacy FR)` (0:1) | [open](https://www.figma.com/design/ut2qBne1bdpEzGoDeNldNK/My-Bodybuilding-Program?node-id=0-1) | Old design, untouched |
| `Foundations & Components` (1726:2) | [open](https://www.figma.com/design/ut2qBne1bdpEzGoDeNldNK/My-Bodybuilding-Program?node-id=1726-2) | Variables and text styles equal to `tokens.json`; components from the design session (unchanged); the 5 design-session sheets, now with their images |
| `Screens & Prototype` (1726:3) | [open](https://www.figma.com/design/ut2qBne1bdpEzGoDeNldNK/My-Bodybuilding-Program?node-id=1726-3) | 104 frames (52 states × light/dark) with the app screenshots, captions, prototype hotspots and 8 flow starting points |

## Foundations & Components (1726:2)

- Variable collections (Starter allows 1 mode per collection, so colours keep the `light/*` and `dark/*` groups): **Color** 70 variables (35 per theme, every value overwritten from `tokens.json`; `light/imageWell` and `dark/imageWell` deleted, as in v1.0.5; no node was bound to them), **Spacing** 8, **Radius** 6.
- Text styles `MBP/*` (15): size, line height, letter spacing and weight set from `tokens.json` `type.*` (Inter; `MBP/logo` Kameron Bold). The older `AppName`, `PageName`, `Default`, `Details` styles belong to the archive and were left alone.
- Components (`Components · Light` 1730:106, `Components · Dark (instances)` 1730:167): unchanged; no token change required it.
- Sheets 1730:221 (`foundations.png`), 1730:222–1730:225 (`components_1..4.png`): image fills attached (they were missing since the design session). They show the v1.0 design; the header 1730:220 says so.

## Screens & Prototype (1726:3)

Layout: a **light** block, then a **dark** block below it. Each block has one row per tab (Today & workout, Program, Progress, Profile & settings), frames 412 × 915 every 476 px, a caption above each frame. Frame name `<stem> / <theme>`; the fill is the PNG `design/screens/<stem>_<theme>.png` (uploaded with `upload_assets` straight onto the frame, scale mode Fill). Checked with `use_figma`: 104/104 frames have an image fill.

Prototype: 216 transparent hotspot rectangles (`hotspot → <stem>`, no fill) inside the frames, each *On click → Navigate*, dissolve 200 ms, ease out; light frames link to light frames, dark to dark. Flow starting points (light and dark each):

- **Today → Preview → Player → Summary → Today** starts on `today_normal` (1745:6 light, 1745:114 dark)
- **Progress → Exercise progress** starts on `progress_calendar` (1745:72 light, 1745:180 dark)
- **Profile → Settings → Load units** starts on `profile_default` (1745:87 light, 1745:195 dark)
- **Catalogue → Exercise detail → Personal records** starts on `catalogue_default` (1745:55 light, 1745:163 dark)

Main links: Today Start → Preview → Start workout → Player (Done → New best → Nice! → Resting → NEXT card → Up next sheet; pause → Paused → Resume; list icon → Workout list) → ⋮ → menu → Swap picker; Finish workout → Update the program? → Summary → Done → Today after the workout. Progress tabs + Exercises row → Exercise progress; History row → Workout detail. Profile gear → Settings → Load units / Muscles / Equipment / Movements; Load units edit → unit editor. Program Exercises card → Catalogue → bench press row → Exercise detail → PR card → Personal records → Add PR. Bottom nav hotspots on the tab screens; back arrows return. Every rectangle (x, y, w, h in the 412 × 915 frame) and destination is in [`figma_prototype.json`](figma_prototype.json), with the frame order and captions.

| Stem | Caption | Light | Dark |
|---|---|---|---|
| **Today & workout** | | | |
| `today_normal` | Today · normal | 1745:6 | 1745:114 |
| `today_pick-session` | Today · pick another session | 1745:8 | 1745:116 |
| `today_in-progress` | Today · workout in progress | 1745:10 | 1745:118 |
| `today_after-workout` | Today · after the workout | 1745:12 | 1745:120 |
| `today_empty` | Today · empty (first launch) | 1745:14 | 1745:122 |
| `preview_default` | Session preview | 1745:16 | 1745:124 |
| `player_reps` | Player · reps | 1745:18 | 1745:126 |
| `player_match-load` | Player · match load (Use 42.5 kg) | 1745:20 | 1745:128 |
| `player_match-load-inline` | Player · match load on the Target line | 1747:2 | 1747:4 |
| `player_new-best` | Player · new best | 1745:22 | 1745:130 |
| `player_resting` | Player · resting | 1745:24 | 1745:132 |
| `player_up-next` | Player · resting, Up next sheet | 1745:26 | 1745:134 |
| `player_timed-ready` | Player · timed, ready | 1745:28 | 1745:136 |
| `player_timed` | Player · timed, holding | 1745:30 | 1745:138 |
| `player_paused` | Player · paused | 1745:32 | 1745:140 |
| `workout-list_default` | Workout list | 1745:34 | 1745:142 |
| `workout-list_menu` | Workout list · exercise menu | 1745:36 | 1745:144 |
| `workout-list_swap` | Workout list · swap picker | 1745:38 | 1745:146 |
| `summary_update-prompt` | Summary · Update the program? | 1745:40 | 1745:148 |
| `summary_default` | Summary | 1745:42 | 1745:150 |
| **Program** | | | |
| `program_default` | Program | 1745:45 | 1745:153 |
| `program_empty` | Program · empty | 1745:47 | 1745:155 |
| `session-editor_default` | Session editor | 1745:49 | 1745:157 |
| `session-editor_empty` | Session editor · empty | 1745:51 | 1745:159 |
| `exercise-picker_default` | Exercise picker | 1745:53 | 1745:161 |
| `catalogue_default` | Catalogue · grouped by movement | 1745:55 | 1745:163 |
| `catalogue_filtered` | Catalogue · filters (Chest + Dumbbell) | 1745:57 | 1745:165 |
| `catalogue_no-match` | Catalogue · no match | 1745:59 | 1745:167 |
| `exercise-detail_default` | Exercise detail (start image) | 1745:61 | 1745:169 |
| `exercise-edit_default` | Exercise edit | 1745:63 | 1745:171 |
| `personal-records_default` | Personal records | 1745:65 | 1745:173 |
| `personal-records_add` | Personal records · Add PR | 1745:67 | 1745:175 |
| `personal-records_empty` | Personal records · empty | 1745:69 | 1745:177 |
| **Progress** | | | |
| `progress_calendar` | Progress · Calendar | 1745:72 | 1745:180 |
| `progress_exercises` | Progress · Exercises | 1745:74 | 1745:182 |
| `progress_history` | Progress · History | 1745:76 | 1745:184 |
| `progress_empty` | Progress · empty | 1745:78 | 1745:186 |
| `exercise-progress_default` | Exercise progress | 1745:80 | 1745:188 |
| `exercise-progress_two-units` | Exercise progress · two units | 1745:82 | 1745:190 |
| `workout-detail_default` | Workout detail | 1745:84 | 1745:192 |
| **Profile & settings** | | | |
| `profile_default` | Profile | 1745:87 | 1745:195 |
| `profile_latest-prs` | Profile · latest PRs | 1745:89 | 1745:197 |
| `profile_empty` | Profile · empty | 1745:91 | 1745:199 |
| `bodyweight_default` | Bodyweight | 1745:93 | 1745:201 |
| `bodyweight_empty` | Bodyweight · empty | 1745:95 | 1745:203 |
| `settings_default` | Settings | 1745:97 | 1745:205 |
| `settings_reminders` | Settings · Reminders on | 1745:99 | 1745:207 |
| `load-units_default` | Load units | 1745:101 | 1745:209 |
| `load-units_editor` | Load units · unit editor | 1745:103 | 1745:211 |
| `muscles_default` | Muscles | 1745:105 | 1745:213 |
| `equipment_default` | Equipment | 1745:107 | 1745:215 |
| `movements_default` | Movements | 1745:109 | 1745:217 |

## Figma calls used (2026-12-17)

- **Read calls: 3** (the session budget): 1 `get_metadata` (page list, confirmed the 3 pages and their ids), 2 `get_screenshot` (one per working page). The two screenshots are hosted on `www.figma.com`, which this cloud environment does not allow, so they could not be downloaded; the visual check was done with `use_figma` (`node.screenshot()` of a light and a dark frame) and the structural check with `use_figma` (fills, sizes, hotspots, flows).
- Write calls: 1 `create_session`, 9 `use_figma` (2 inventories, the Screens page rebuild, the Foundations update, 3 checks, 1 inline render, 1 insert of the match-load-inline frames after `main` changed the player), 3 `upload_assets` (60 + 47 images, then 8 re-renders after that change; all placed on their target nodes; one upload was retried once after a proxy reset).

## Next refresh

1. `flutter test tool/screenshots/current_test.dart`, check the PNGs in `build/screenshots/current/`, copy them to `design/screens/`.
2. Figma: call `upload_assets` with `nodeIds` = the frame ids above (same order as the PNG list) to replace the fills in place; hotspots and flows stay. New screens need new frames (copy the layout above) and hotspots.
3. Tokens: overwrite the variable values from `tokens.json` with one `use_figma` call on page 1726:2.
