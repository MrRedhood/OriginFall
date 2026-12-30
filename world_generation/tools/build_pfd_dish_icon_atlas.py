"""Pack verified existing authored PFD icon cells for exact playable dishes.

No art is created, recolored, scaled or synthesized. Every output RGBA pixel
is copied from the original 128x128 QA-authored icon region. Originals remain
untouched. The small derivative avoids increasing Android icon pack count by
ten; its source and per-cell provenance are explicit and independently checked.
"""
from __future__ import annotations

import argparse
import hashlib
import json
from pathlib import Path
from PIL import Image

PROJECT = Path(__file__).resolve().parents[1]
REPO = PROJECT.parent
SPEC = PROJECT / "game/data/city_prepared_dishes.json"
BINDINGS = PROJECT / "game/data/resource_icon_bindings.json"
TARGET = Path("assets/icons/food/city_prepared_dishes_001.png")
RECEIPT = Path("assets/qa/city_prepared_dishes_001_icon_receipt.json")
CELL = 128
COLS = 7
MAX_ICON_PACKS = 32
MAX_ICON_BYTES = 8 * 1024 ** 2


def sha(path: Path) -> str:
    return hashlib.sha256(path.read_bytes()).hexdigest()


def original(path: Path, cache: Path | None) -> Path:
    return cache / path.name if cache is not None else REPO / path


def expected_cells(cache: Path | None) -> tuple[Image.Image, list[dict], dict]:
    spec = json.loads(SPEC.read_text())
    items = sorted(spec["visuals"].items(), key=lambda pair: pair[1])
    assert 1 <= len(items) <= COLS * 8
    atlas = Image.new("RGBA", (COLS * CELL, ((len(items) + COLS - 1) // COLS) * CELL))
    assert max(atlas.size) <= 1024
    pngs, rows_by_tag, sources = {}, {}, {}
    cells = []
    for index, (resource_id, asset_id) in enumerate(items):
        ordinal = int(asset_id.split("-")[1])
        start = (ordinal - 1) // 25 * 25 + 1
        tag = f"priority_food_{start:03d}_{start+24:03d}"
        png_path = Path("assets/icons/food") / (tag + ".png")
        qa_path = Path("assets/qa") / (tag + "_rows.json")
        png_file, qa_file = original(png_path, cache), original(qa_path, cache)
        if tag not in pngs:
            src = Image.open(png_file)
            assert src.mode == "RGBA" and src.size == (640, 640)
            pngs[tag] = src.copy()
            source_rows = json.loads(qa_file.read_text())
            rows_by_tag[tag] = {row["id"]: row for row in source_rows}
            assert len(rows_by_tag[tag]) == len(source_rows)
            sources[str(png_path)] = {
                "sha256": sha(png_file), "qa_path": str(qa_path), "qa_sha256": sha(qa_file),
                "dimensions": list(src.size)
            }
        src = pngs[tag]
        row = rows_by_tag[tag][asset_id]
        assert row["name"] == spec["resources"][resource_id]["name"]
        x, y, w, h = row["icon_atlas_rect"]
        assert w == h == CELL and x >= 0 and y >= 0 and x + w <= src.width and y + h <= src.height
        tile = src.crop((x, y, x + w, y + h))
        assert tile.getchannel("A").getbbox() is not None
        ox, oy = index % COLS * CELL, index // COLS * CELL
        atlas.paste(tile, (ox, oy))  # exact RGBA copy, including zero-alpha RGB
        cells.append({
            "asset_id": asset_id, "resource_id": resource_id, "name": row["name"],
            "source_png": str(png_path), "source_rect": [x,y,w,h],
            "target_rect": [ox,oy,CELL,CELL], "rgba_sha256": hashlib.sha256(tile.tobytes()).hexdigest()
        })
    return atlas, cells, sources


def budget_bytes(bindings: dict) -> int:
    # Complete checkouts measure original source files directly. Sparse
    # checkouts may use the already pinned V1 manifest's *same exact hash*
    # and previously measured byte count for preserved unstaged icons.
    core = json.loads((PROJECT / "game/data/v1_core_manifest.json").read_text())
    indexed = {row["repository_path"]: row for row in core["resource_icons"]}
    total = 0
    for row in bindings["packs"].values():
        path = REPO / row["repository_path"]
        if path.is_file():
            assert sha(path) == row["sha256"]
            total += path.stat().st_size
        else:
            prior = indexed.get(row["repository_path"], {})
            assert prior.get("sha256") == row["sha256"] and int(prior.get("bytes",0)) > 0
            total += int(prior["bytes"])
    assert total <= MAX_ICON_BYTES, total
    return total


def check(cache: Path | None) -> None:
    expected, cells, sources = expected_cells(cache)
    target = REPO / TARGET
    actual = Image.open(target)
    assert actual.mode == "RGBA" and actual.size == expected.size and actual.tobytes() == expected.tobytes()
    receipt = json.loads((REPO / RECEIPT).read_text())
    assert receipt == {
        "schema": 1, "policy": "exact_authored_pfd_icon_cells_v1", "target": str(TARGET),
        "sha256": sha(target), "bytes": target.stat().st_size,
        "dimensions": list(actual.size), "sources": sources, "cells": cells
    }
    bindings = json.loads(BINDINGS.read_text())
    assert bindings["packs"][TARGET.name] == {"repository_path": str(TARGET), "sha256": sha(target)}
    assert len(bindings["packs"]) <= MAX_ICON_PACKS
    total_bytes = budget_bytes(bindings)
    for cell in cells:
        expected_binding = {"pack": TARGET.name, "rect": cell["target_rect"]}
        assert bindings["assets"][cell["asset_id"]] == expected_binding
        assert bindings["resources"][cell["resource_id"]] == dict(expected_binding, asset_id=cell["asset_id"])
    print(f"PFD_ICON_ATLAS_QA {len(cells)} exact cells; {len(sources)} preserved originals; "
          f"{actual.width}x{actual.height}; {target.stat().st_size} bytes; {len(bindings['packs'])} icon packs; {total_bytes} source bytes")


def build(cache: Path | None) -> None:
    atlas, cells, sources = expected_cells(cache)
    target = REPO / TARGET
    target.parent.mkdir(parents=True, exist_ok=True)
    atlas.save(target, format="PNG", compress_level=9, optimize=False)
    receipt = {
        "schema": 1, "policy": "exact_authored_pfd_icon_cells_v1", "target": str(TARGET),
        "sha256": sha(target), "bytes": target.stat().st_size,
        "dimensions": list(atlas.size), "sources": sources, "cells": cells
    }
    receipt_file = REPO / RECEIPT
    receipt_file.parent.mkdir(parents=True, exist_ok=True)
    receipt_file.write_text(json.dumps(receipt, ensure_ascii=False, indent=2) + "\n")
    bindings = json.loads(BINDINGS.read_text())
    # Only the reviewed exact dish bindings may change. Other resource icon,
    # pack and material-specific mappings are never rewritten. If a prior
    # direct PFD source-pack draft exists, remove only those now-empty packs.
    draft_packs = set()
    for cell in cells:
        for group, key in [("assets", cell["asset_id"]), ("resources", cell["resource_id"])]:
            prior = bindings[group].get(key)
            if prior and prior.get("pack") != TARGET.name:
                assert prior.get("pack", "").startswith("priority_food_")
                draft_packs.add(prior["pack"])
        binding = {"pack": TARGET.name, "rect": cell["target_rect"]}
        bindings["assets"][cell["asset_id"]] = binding
        bindings["resources"][cell["resource_id"]] = dict(binding, asset_id=cell["asset_id"])
    used = {row["pack"] for group in ["assets", "resources"] for row in bindings[group].values()}
    for pack in draft_packs - used:
        bindings["packs"].pop(pack)
    bindings["packs"][TARGET.name] = {"repository_path": str(TARGET), "sha256": sha(target)}
    assert len(bindings["packs"]) <= MAX_ICON_PACKS
    BINDINGS.write_text(json.dumps(bindings, ensure_ascii=False, separators=(",",":"))+"\n")
    check(cache)


if __name__ == "__main__":
    cli = argparse.ArgumentParser()
    cli.add_argument("--check", action="store_true")
    cli.add_argument("--source-cache", type=Path, help="optional exact original PNG/QA cache for sparse development checkout")
    args = cli.parse_args()
    (check if args.check else build)(args.source_cache)
