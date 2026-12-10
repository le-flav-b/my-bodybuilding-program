"""Build the catalogue seed (assets/seed/) from the reviewed source
(catalogue-source/).

Usage (from the repo root):
    python3 -I tools/seed/build_seed.py [--version N]

What it does:
- gives every muscle, equipment, movement and exercise its seed key with the
  key rule (Notion > Technical > "Seed keys"); a key, once assigned, is
  remembered in tools/seed/key_map.json and never computed again, so renaming
  an exercise or changing its movement or equipment never changes its key;
- writes assets/seed/catalogue.json (format: Notion > Technical > "Seed file
  format") and copies the images to assets/seed/images/<key>_start.webp and
  <key>_end.webp (exact bytes, transparency kept);
- appends every new key to tools/seed/shipped_keys.json, the list of keys
  that must stay in every later seed (checked by validate.py and by
  test/core/db/seed_keys_test.dart).

Standard library only. Run validate.py afterwards.
"""

import argparse
import json
import re
import shutil
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
SOURCE = ROOT / "catalogue-source"
SEED_DIR = ROOT / "assets" / "seed"
KEY_MAP = ROOT / "tools" / "seed" / "key_map.json"
SHIPPED = ROOT / "tools" / "seed" / "shipped_keys.json"
KINDS = ("muscles", "equipment", "movements", "exercises")


# ------------------------------------------------------------------ key rule


def words(text: str) -> list[str]:
    """The words of a name: lowercase, text in parentheses dropped, "&" ->
    "and", apostrophes dropped. Hyphenated words stay whole ("chin_up")."""
    text = re.sub(r"\([^)]*\)", " ", text).lower()
    text = text.replace("&", " and ").replace("'", "").replace("’", "")
    result = []
    for raw in re.split(r"[\s/]+", text):
        word = "_".join(p for p in re.split(r"[^a-z0-9]+", raw) if p)
        if word:
            result.append(word)
    return result


def snake(name: str) -> str:
    """Muscle, equipment and movement keys: the name in snake_case."""
    return "_".join(words(name))


def singular(part: str) -> str:
    return part[:-1] if len(part) > 3 and part.endswith("s") else part


def exercise_key(name: str, movement: str, equipment_key: str,
                 equipment_name: str) -> str:
    """<movement>_<main equipment>[_<variation>].

    The variation is the words of the name not already said by the movement
    or the main equipment, in name order. A word is already said when every
    part of it is a word of the movement name or of the equipment key or
    name (singular = plural). A movement "A & B" groups two movements: A and
    B stay in the variation.
    """
    movement_parts = set()
    for w in words(movement):
        movement_parts.update(w.split("_"))
    if "&" in movement:
        alternatives = {p.strip().lower() for p in movement.split("&")}
        movement_parts -= {w for a in alternatives for w in snake(a).split("_")}
    said = {singular(p) for p in movement_parts}
    said |= {singular(p) for p in equipment_key.split("_")}
    said |= {singular(p) for w in words(equipment_name) for p in w.split("_")}
    variation = [
        w for w in words(name)
        if not all(singular(p) in said for p in w.split("_"))
    ]
    return "_".join([snake(movement), equipment_key, *variation])


# ---------------------------------------------------------------- build


def load_json(path: Path, default):
    if path.is_file():
        return json.loads(path.read_text(encoding="utf-8"))
    return default


def write_json(path: Path, data) -> None:
    path.write_text(
        json.dumps(data, indent=2, ensure_ascii=False) + "\n", encoding="utf-8"
    )


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--version", type=int, default=None)
    args = parser.parse_args()

    source = json.loads((SOURCE / "exercises.json").read_text(encoding="utf-8"))
    key_map = load_json(KEY_MAP, {kind: {} for kind in KINDS})
    previous = load_json(SEED_DIR / "catalogue.json", {"version": 0})
    version = args.version or max(previous.get("version", 0), 1)

    def key_for(kind: str, source_id: str, compute) -> str:
        known = key_map[kind].get(source_id)
        if known is None:
            known = compute()
            key_map[kind][source_id] = known
        return known

    muscles = [
        {"key": key_for("muscles", m["id"], lambda m=m: snake(m["name"])),
         "name": m["name"]}
        for m in source["muscles"]
    ]
    muscle_key = {m["id"]: key_map["muscles"][m["id"]] for m in source["muscles"]}

    equipment = [
        {"key": key_for("equipment", e["id"], lambda e=e: snake(e["name"])),
         "name": e["name"]}
        for e in source["equipment"]
    ]
    equipment_key = {
        e["id"]: key_map["equipment"][e["id"]] for e in source["equipment"]
    }
    equipment_name = {e["id"]: e["name"] for e in source["equipment"]}

    movement_names = sorted({e["movement"] for e in source["exercises"]},
                            key=str.lower)
    movements = [
        {"key": key_for("movements", name, lambda name=name: snake(name)),
         "name": name}
        for name in movement_names
    ]

    images_dir = SEED_DIR / "images"
    if images_dir.is_dir():
        shutil.rmtree(images_dir)
    images_dir.mkdir(parents=True)

    exercises = []
    for e in source["exercises"]:
        main_equipment = e["equipment"][0]
        key = key_for(
            "exercises",
            e["id"],
            lambda e=e, eq=main_equipment: exercise_key(
                e["name"], e["movement"], equipment_key[eq], equipment_name[eq]
            ),
        )
        images = None
        if e["images"]["start"]:
            images = {"start": f"{key}_start.webp", "end": None}
            shutil.copyfile(SOURCE / e["images"]["start"],
                            images_dir / images["start"])
            if e["images"]["end"]:
                images["end"] = f"{key}_end.webp"
                shutil.copyfile(SOURCE / e["images"]["end"],
                                images_dir / images["end"])
        exercises.append({
            "key": key,
            "name": e["name"],
            "movement": key_map["movements"][e["movement"]],
            "equipment": [equipment_key[q] for q in e["equipment"]],
            "aliases": e["aliases"],
            "description": e["description"],
            "measure": e["measure"],
            "primary_muscles": [muscle_key[m] for m in e["primary"]],
            "secondary_muscles": [muscle_key[m] for m in e["secondary"]],
            "images": images,
        })

    # The same key twice means the rule needs a decision: stop.
    seen: dict[str, str] = {}
    for e in exercises:
        if e["key"] in seen:
            print(f"ERROR: {e['name']!r} and {seen[e['key']]!r} both get "
                  f"key {e['key']!r}", file=sys.stderr)
            return 1
        seen[e["key"]] = e["name"]

    write_json(SEED_DIR / "catalogue.json", {
        "version": version,
        "muscles": muscles,
        "equipment": equipment,
        "movements": movements,
        "exercises": exercises,
    })
    write_json(KEY_MAP, key_map)

    shipped = load_json(SHIPPED, {kind: [] for kind in KINDS})
    for kind, items in (("muscles", muscles), ("equipment", equipment),
                        ("movements", movements), ("exercises", exercises)):
        shipped[kind] = sorted(set(shipped[kind]) | {i["key"] for i in items})
    write_json(SHIPPED, shipped)

    with_images = sum(1 for e in exercises if e["images"])
    files = sum(1 for _ in images_dir.iterdir())
    print(f"seed v{version}: {len(muscles)} muscles, {len(equipment)} "
          f"equipment, {len(movements)} movements, {len(exercises)} exercises "
          f"({with_images} with images, {files} image files)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
