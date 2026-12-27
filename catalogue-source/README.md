# Catalogue source (v2)

Exercise catalogue as reviewed on the owner's review page, exported for the seed-import session.

- **Source:** the "Exercise catalogue" review page, https://claude.ai/artifact/VLpaxKYmkyaKarquKXz8nR (private to the owner), version `1798347041-3bf8`.
- **Exported:** 2026-12-27. The catalogue's own `updated` field reads 2026-12-08.
- **Changes:** 98 exercises with new images since the 2026-12-10 export. Their image files were replaced (191 files, 26 of them new: the 13 exercises that had no image now have a start and an end image; no file was removed), and their `imageSources` and `imageStatus` follow the page. Every other field is unchanged.
- **Content:** 427 exercises, plus the `muscles`, `equipment` and `rules` lists, unchanged from the page.
- **Images:** 842 WebP files, 600 px, transparent background. They are the exact bytes published on the page, checked by sha256. Static holds (12) have a start image only.

| imageStatus | Exercises | Meaning |
|---|---|---|
| `library` | 427 | 3D illustration in the exercise-library style: from the exercise libraries, or generated with Gemini in that style for 15 exercises (their `imageSources` point to gemini.google.com) |

The `photo` (5) and `missing` (13) statuses of the 2026-12-10 export no longer occur: those exercises now have library-style images.

## Layout

- `exercises.json`: the page's data, with two changes:
  - `images.start` / `images.end` are relative paths (`images/<id>_start.webp`, `images/<id>_end.webp`) or `null`.
  - `otherImages` and `inApp` were dropped.
  - Every other field is kept as on the page: `movement`, `merged`, `static`, `imageStatus`, `imageSources` (the source page of each image), `aliases`, `description` and the rest.
- `images/`: one file per referenced image. Every path in `exercises.json` exists and every file is referenced.

This folder is source data for the import. It is not read by the app as is: converting it to the seed format in `assets/seed/` is the import session's job.
