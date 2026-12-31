#!/usr/bin/env python3
"""Exact additive game-stock recipe from pinned 842-recipe predecessor."""
import argparse
import hashlib
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
PREVIOUS = ROOT / "tests/fixtures/production_catalog_842.json"
BASE_SHA = "a7932d9cd5bb77c3917d7569d28b43bbaecb914e76e4cb09fe4adadf418ed13d"
NEW_ID = "village_kiln_roof_tile"


def build() -> dict:
    raw = PREVIOUS.read_bytes()
    if hashlib.sha256(raw).hexdigest() != BASE_SHA:
        raise ValueError("Wrong 842-recipe historical catalog")
    catalog = json.loads(raw)
    recipes = {r["id"]: r for r in catalog["recipes"]}
    if len(recipes) != 842 or NEW_ID in recipes:
        raise ValueError("Wrong historical recipe membership")
    historical = recipes["roof_tile"]
    brick = recipes["brick_from_clay"]
    if historical["workstation"] != "BLD-000282" or brick["workstation"] != "BLD-000040":
        raise ValueError("Wrong historical stations")
    fields = ("inputs", "loss_units", "era", "tech", "min_hours", "labor_hours", "max_workers")
    if any(historical[k] != brick[k] for k in fields):
        raise ValueError("No exact historical kiln process equivalence")
    if historical["outputs"] != {"roof_tile": 8}:
        raise ValueError("Wrong canonical output")
    added = dict(historical, id=NEW_ID, name="Fire roof tiles at village pottery kiln", workstation=brick["workstation"])
    catalog["recipes"].append(added)
    catalog["dependency_report"]["recipe_count"] = len(catalog["recipes"])
    return catalog


def encoded(value: dict) -> bytes:
    return (json.dumps(value, ensure_ascii=False, indent=2) + "\n").encode()


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--check", action="store_true")
    a = ap.parse_args()
    c = build()
    archived = ROOT / "tests/fixtures/production_catalog_843.json"
    if archived.is_file():
        if archived.read_bytes() != encoded(c):
            raise ValueError("Wrong archived 843 catalog")
        print("Exact 843 roof-tile predecessor reproduced; active successor untouched")
        return
    for path, value in (
        (ROOT / "data/production_catalog.json", c),
        (ROOT / "data/production_dependency_report.json", c["dependency_report"]),
    ):
        expected = encoded(value)
        if a.check:
            if path.read_bytes() != expected:
                raise ValueError(f"Unexpected additive catalog bytes: {path}")
        else:
            path.write_bytes(expected)
    print("VILLAGE_KILN_ROOF_CATALOG 843 exact recipes; one additive alternate station; unchanged materials, resources, technology, workstations and historical recipe")


if __name__ == "__main__":
    main()
