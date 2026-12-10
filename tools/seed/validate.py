"""Validate the catalogue seed.

Usage (from the repo root):
    python3 -I tools/seed/validate.py [path/to/catalogue.json]

Checks assets/seed/catalogue.json against the format in Notion > Technical >
"Seed file format", that every image in assets/seed/images/ is referenced,
and that every key listed in tools/seed/shipped_keys.json is still in the
seed (keys are permanent once shipped). Exits 0 when valid, 1 with a list of
errors otherwise. Standard library only.
"""

import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
DEFAULT_JSON = ROOT / "assets" / "seed" / "catalogue.json"
SHIPPED = ROOT / "tools" / "seed" / "shipped_keys.json"
KEY_RE = re.compile(r"^[a-z][a-z0-9]*(_[a-z0-9]+)*$")
MEASURES = {"reps", "time"}
TOP_KEYS = {"version", "muscles", "equipment", "movements", "exercises"}
ENTRY_KEYS = {"key", "name"}
EXERCISE_KEYS = {
    "key",
    "name",
    "movement",
    "equipment",
    "aliases",
    "description",
    "measure",
    "primary_muscles",
    "secondary_muscles",
    "images",
}


def non_empty_str(value) -> bool:
    return isinstance(value, str) and value.strip() != ""


def validate_entries(data: dict, kind: str, err) -> set[str]:
    """Muscles, equipment, movements: [{key, name}], unique keys and names."""
    entries = data.get(kind)
    keys: set[str] = set()
    names: set[str] = set()
    if not isinstance(entries, list) or not entries:
        err(f"{kind} must be a non-empty list")
        return keys
    for i, m in enumerate(entries):
        where = f"{kind}[{i}]"
        if not isinstance(m, dict):
            err(f"{where}: must be an object")
            continue
        if set(m) != ENTRY_KEYS:
            err(f"{where}: keys must be {sorted(ENTRY_KEYS)}, got {sorted(m)}")
        key = m.get("key")
        if not isinstance(key, str) or not KEY_RE.match(key):
            err(f"{where}: invalid key {key!r} (snake_case expected)")
        elif key in keys:
            err(f"{where}: duplicate key {key!r}")
        else:
            keys.add(key)
        name = m.get("name")
        if not non_empty_str(name):
            err(f"{where} ({key}): empty name")
        elif name.strip().lower() in names:
            err(f"{where} ({key}): duplicate name {name!r}")
        else:
            names.add(name.strip().lower())
    return keys


def validate(path: Path, shipped_path: Path = SHIPPED) -> list[str]:
    errors: list[str] = []
    err = errors.append

    try:
        data = json.loads(path.read_text(encoding="utf-8"))
    except (OSError, json.JSONDecodeError) as e:
        return [f"cannot read {path}: {e}"]

    if not isinstance(data, dict):
        return ["top level must be an object"]
    if set(data) != TOP_KEYS:
        err(f"top-level keys must be {sorted(TOP_KEYS)}, got {sorted(data)}")
    version = data.get("version")
    if not isinstance(version, int) or isinstance(version, bool) or version < 1:
        err("version must be a positive integer")

    muscle_keys = validate_entries(data, "muscles", err)
    equipment_keys = validate_entries(data, "equipment", err)
    movement_keys = validate_entries(data, "movements", err)

    exercises = data.get("exercises")
    if not isinstance(exercises, list) or not exercises:
        err("exercises must be a non-empty list")
        exercises = []
    images_dir = path.parent / "images"
    exercise_keys: set[str] = set()
    names: set[str] = set()
    used_images: set[str] = set()
    for i, e in enumerate(exercises):
        if not isinstance(e, dict):
            err(f"exercises[{i}]: must be an object")
            continue
        key = e.get("key")
        where = f"exercises[{i}] ({key})"
        if set(e) != EXERCISE_KEYS:
            err(f"{where}: keys must be {sorted(EXERCISE_KEYS)}, got {sorted(e)}")
        if not isinstance(key, str) or not KEY_RE.match(key):
            err(f"{where}: invalid key (snake_case expected)")
        elif key in exercise_keys:
            err(f"{where}: duplicate exercise key")
        else:
            exercise_keys.add(key)

        name = e.get("name")
        if not non_empty_str(name):
            err(f"{where}: empty name")
        elif name.strip().lower() in names:
            err(f"{where}: duplicate name {name!r}")
        else:
            names.add(name.strip().lower())
        if not non_empty_str(e.get("description")):
            err(f"{where}: empty description")
        if e.get("measure") not in MEASURES:
            err(f"{where}: measure must be one of {sorted(MEASURES)}")
        if e.get("movement") not in movement_keys:
            err(f"{where}: unknown movement {e.get('movement')!r}")

        equipment = e.get("equipment")
        if not isinstance(equipment, list) or not equipment:
            err(f"{where}: equipment must be a non-empty list")
        else:
            if len(set(equipment)) != len(equipment):
                err(f"{where}: duplicate entries in equipment")
            for q in equipment:
                if q not in equipment_keys:
                    err(f"{where}: unknown equipment {q!r}")

        aliases = e.get("aliases")
        if not isinstance(aliases, list) or not all(
            non_empty_str(a) for a in aliases
        ):
            err(f"{where}: aliases must be a list of non-empty strings")

        primary = e.get("primary_muscles")
        secondary = e.get("secondary_muscles")
        for field, value, required in (
            ("primary_muscles", primary, True),
            ("secondary_muscles", secondary, False),
        ):
            if not isinstance(value, list) or (required and not value):
                err(f"{where}: {field} must be a {'non-empty ' if required else ''}list")
                continue
            if len(set(value)) != len(value):
                err(f"{where}: duplicate entries in {field}")
            for mk in value:
                if mk not in muscle_keys:
                    err(f"{where}: {field} references unknown muscle {mk!r}")
        if isinstance(primary, list) and isinstance(secondary, list):
            both = set(primary) & set(secondary)
            if both:
                err(f"{where}: muscles both primary and secondary: {sorted(both)}")

        images = e.get("images")
        if images is None:
            continue
        if not isinstance(images, dict) or set(images) != {"start", "end"}:
            err(f"{where}: images must be null or {{start, end}}")
            continue
        for slot in ("start", "end"):
            file = images[slot]
            if file is None:
                if slot == "start":
                    err(f"{where}: images.start is required when images is set")
                continue
            if file != f"{key}_{slot}.webp":
                err(f"{where}: images.{slot} must be '{key}_{slot}.webp', got {file!r}")
            elif not (images_dir / file).is_file():
                err(f"{where}: image file missing: {images_dir / file}")
            else:
                used_images.add(file)

    if images_dir.is_dir():
        for f in sorted(images_dir.iterdir()):
            if f.name.startswith("."):
                continue
            if f.name not in used_images:
                err(f"unused image file: {f}")

    # Keys are permanent: every shipped key must still be here, and every key
    # here must be registered as shipped (build_seed.py appends them).
    if shipped_path.is_file():
        shipped = json.loads(shipped_path.read_text(encoding="utf-8"))
        present = {
            "muscles": muscle_keys,
            "equipment": equipment_keys,
            "movements": movement_keys,
            "exercises": exercise_keys,
        }
        for kind, keys in present.items():
            listed = set(shipped.get(kind, []))
            for k in sorted(listed - keys):
                err(f"shipped {kind} key {k!r} is missing from the seed")
            for k in sorted(keys - listed):
                err(f"{kind} key {k!r} is not in {shipped_path.name}")
    else:
        err(f"missing {shipped_path}")

    return errors


def main() -> int:
    path = Path(sys.argv[1]) if len(sys.argv) > 1 else DEFAULT_JSON
    errors = validate(path)
    if errors:
        for e in errors:
            print(f"ERROR: {e}", file=sys.stderr)
        print(f"{len(errors)} error(s) in {path}", file=sys.stderr)
        return 1
    data = json.loads(path.read_text(encoding="utf-8"))
    with_image = sum(1 for e in data["exercises"] if e["images"])
    with_end = sum(
        1 for e in data["exercises"] if e["images"] and e["images"]["end"]
    )
    print(
        f"OK: {path.name} v{data['version']}: {len(data['muscles'])} muscles, "
        f"{len(data['equipment'])} equipment, {len(data['movements'])} "
        f"movements, {len(data['exercises'])} exercises ({with_image} with "
        f"images, {with_end} with an end image)"
    )
    return 0


if __name__ == "__main__":
    sys.exit(main())
