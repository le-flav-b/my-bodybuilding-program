# Catalogue seed

The pre-filled exercise catalogue the app imports on first launch and after updates.

| File | What |
|---|---|
| `assets/seed/catalogue.json` | Muscles, equipment, movements and exercises; format in Notion > Technical > "Seed file format" |
| `assets/seed/images/<key>_start.webp`, `<key>_end.webp` | Start and end images of seeded exercises (600 px, transparent background except 5 photos) |
| `tools/seed/build_seed.py` | Builds the two above from the reviewed source in `catalogue-source/` |
| `tools/seed/key_map.json` | Source id → seed key, for every key ever assigned (keys are computed once, then frozen) |
| `tools/seed/shipped_keys.json` | Every key that has shipped, per kind; append-only |
| `tools/seed/validate.py` | Checks the JSON, the images and the shipped keys; exits non-zero on error |

Import rules (seed_key, `user_modified`, deleted rows never re-created) are in Notion > Data & Sync > "Pre-filled catalogue (seed)".

## Seed version 3 (v1.0.8)

Built from the second export of the catalogue review (`catalogue-source/`, exported 2026-12-27): the images reviewed since v1.0.5, nothing else. **98 exercises** got new images: 85 got new pictures under the same file names (157 files replaced) and the 13 that had none got a start and an end image (26 files added); no file was removed. Now **427 exercises, 842 images**: every exercise has a start image, 415 also an end image (the 12 static holds have a start image only). Keys, names, descriptions, muscles, equipment, movements and aliases are the same as in version 2; `key_map.json` and `shipped_keys.json` did not change.

On the phone, an exercise row stores only the file name (`seed:<key>_start.webp`), so the 85 replaced pictures show wherever the bundled picture is used, and the 13 new image references are written to the exercises I never edited. Exercises I edited and my own photos are left as they are (Notion > Data & Sync > Images). `test/core/db/seed_images_update_test.dart` imports seed v3 over a seed v2 database (`test/fixtures/seed_v2_catalogue.json`) to check it.

## Seed version 2 (v1.0.5)

Built from the catalogue review (`catalogue-source/`, exported 2026-12-10): **427 exercises, 54 movements, 37 equipment, 14 muscles, 816 images** (414 exercises with a start image, 402 of them with an end image; 12 static holds have a start image only; 13 have no image yet). Seed version 1 (82 exercises) is retired and its keys are not kept: the app had never been used and is reinstalled clean.

## Keys

Full rule: Notion > Technical > "Seed keys". In short:

- **Muscles, equipment, movements**: the English name in snake_case (lowercase, text in parentheses dropped, `&` → `and`, apostrophes dropped, other non-alphanumeric runs → `_`). `Plyo box / step` → `plyo_box_step`.
- **Exercises**: `<movement>_<main equipment>_<variation>`. The main equipment is the first of the exercise's list. The variation is the words of the name not already said by the movement or the main equipment, in name order (hyphenated words stay whole, singular = plural), left out for the plain version. A movement "A & B" keeps A and B in the variation.
  - Incline dumbbell bench press → `bench_press_dumbbell_incline`
  - Dumbbell fly (Chest fly) → `chest_fly_dumbbell`
  - Chin-up (Pull-up, pull-up bar) → `pull_up_pull_up_bar_chin_up`
  - Kettlebell snatch (Clean & snatch) → `clean_and_snatch_kettlebell_snatch`
- **Frozen**: `build_seed.py` computes a key only for a source id not yet in `key_map.json`. Renaming an exercise or changing its movement or equipment never changes its key.
- **Permanent**: every shipped key is in `shipped_keys.json`. `validate.py` and `test/core/db/seed_keys_test.dart` fail if a listed key is missing from the seed, or if the seed has a key that is not listed.

## Build

```bash
python3 -I tools/seed/build_seed.py --version 3
```

```bash
python3 -I tools/seed/validate.py
```

The build stops if two exercises would get the same key (make the names distinct first). Images are copied byte for byte. It needs only the standard library.

## Change the catalogue later

1. Update `catalogue-source/` (or edit `catalogue.json` directly for a small fix). Never remove or rename a shipped key; to retire an exercise from the catalogue, the decision has to be made in Notion first.
2. A new exercise gets its key from the rule (the build does it). A new muscle, equipment or movement too.
3. Changing the content of an already-shipped exercise is allowed: the app updates it only if the user never edited it (name, description, measure, muscles, movement, equipment, aliases, images).
   A new picture under the same file name (`<key>_start.webp`) shows wherever the bundled picture is used, edited exercise or not, since rows store only the file name; the user's own photos are never touched.
4. Bump the version (`--version N`), run the build and `validate.py`, then commit `catalogue.json`, the images, `key_map.json` and `shipped_keys.json` together.
