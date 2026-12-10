# Catalogue source (v2)

Exercise catalogue as reviewed on the owner's review page, exported for the seed-import session.

- **Source:** the "Exercise catalogue" review page, https://claude.ai/artifact/VLpaxKYmkyaKarquKXz8nR (private to the owner), version `1796879002-5962`.
- **Exported:** 2026-12-10. The catalogue's own `updated` field reads 2026-12-08.
- **Content:** 427 exercises, plus the `muscles`, `equipment` and `rules` lists, unchanged from the page.
- **Images:** 816 WebP files, 600 px, transparent background except the 5 photos. They are the exact bytes published on the page, checked by sha256. Static holds have a start image only.

| imageStatus | Exercises | Meaning |
|---|---|---|
| `library` | 409 | 3D illustration from the exercise library (male model, except 11 with no male version) |
| `photo` | 5 | real photo from free-exercise-db (Unlicense), background kept |
| `missing` | 13 | no correct image found: `images.start` and `images.end` are `null` |

## Layout

- `exercises.json`: the page's data, with two changes:
  - `images.start` / `images.end` are relative paths (`images/<id>_start.webp`, `images/<id>_end.webp`) or `null`.
  - `otherImages` and `inApp` were dropped.
  - Every other field is kept as on the page: `movement`, `merged`, `static`, `imageStatus`, `imageSources` (the source page of each image), `aliases`, `description` and the rest.
- `images/`: one file per referenced image. Every path in `exercises.json` exists and every file is referenced.

This folder is source data for the import. It is not read by the app as is: converting it to the seed format in `assets/seed/` is the import session's job.
