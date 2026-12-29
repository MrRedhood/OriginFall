#!/usr/bin/env python3
"""Compact, lossless V1 menu cards cropped only from existing authored renders.

The old sheets and Blender/GLB assets stay unchanged. The path is procedural,
so its established symbol remains the only non-rendered menu card.
"""
import argparse
import hashlib
import io
import json
import re
from pathlib import Path

from PIL import Image

CELL = 128
GRID = 8
CAP = GRID * GRID
SYMBOL_ID = "BLD-920001"
ROAD_ID = "BLD-000038"
MAX_PAGES = 4
ID_PATTERN = re.compile(r"^(BLD|PBL)-[0-9]{6}$")


def sha(data: bytes) -> str:
    return hashlib.sha256(data).hexdigest()


def canonical_ids(project: Path) -> list[str]:
    source = (project / "game/ui/colony_art.gd").read_text(encoding="utf-8")
    match = re.search(r"^const IDS=(\[[^\n]*\])$", source, re.MULTILINE)
    if not match:
        raise ValueError("Cannot locate authored base card index")
    values = json.loads(match.group(1))
    if len(set(values)) != len(values):
        raise ValueError("Duplicate IDs in authored base card index")
    return values


def generate(project: Path) -> tuple[dict, dict[Path, bytes]]:
    roster_path = project / "game/data/v1_core_manifest.json"
    roster = json.loads(roster_path.read_text(encoding="utf-8"))
    if roster.get("schema") != 1 or not isinstance(roster.get("buildings"), list):
        raise ValueError("Unknown V1 roster")
    active = [r["id"] for r in roster["buildings"] if r.get("state") == "active"]
    if len(active) != len(set(active)) or not active or len(active) > MAX_PAGES * CAP:
        raise ValueError("Invalid active V1 building membership")
    if any(not isinstance(i, str) or not ID_PATTERN.fullmatch(i) for i in active):
        raise ValueError("Invalid canonical building ID")
    active.sort()

    base_index = {id: i for i, id in enumerate(canonical_ids(project))}
    old_index = json.loads((project / "game/data/exterior_previews.json").read_text(encoding="utf-8"))
    exterior_index = {r[0]: i for i, r in enumerate(old_index)}
    if len(exterior_index) != len(old_index) or exterior_index.get(ROAD_ID) != 0:
        raise ValueError("Duplicate/stale source exterior index")

    images: dict[str, Image.Image] = {}
    source_hashes: dict[str, str] = {}
    cards: dict[str, dict] = {}
    output: dict[Path, bytes] = {}
    pages: list[dict] = []
    page = Image.new("RGBA", (GRID * CELL, GRID * CELL))

    def load_source(name: str, size: tuple[int, int]) -> Image.Image:
        if name not in images:
            blob = (project / name).read_bytes()
            image = Image.open(io.BytesIO(blob)).convert("RGBA")
            if image.size != size:
                raise ValueError(f"Source render dimensions changed: {name}")
            images[name] = image
            source_hashes[name] = sha(blob)
        return images[name]

    def save_page(index: int, atlas: Image.Image) -> None:
        relative = Path(f"game/ui/v1_build_cards_{index:02d}.webp")
        memory = io.BytesIO()
        atlas.save(memory, format="WEBP", lossless=True, method=6, exact=True)
        payload = memory.getvalue()
        if len(payload) > 2 * 1024 * 1024:
            raise ValueError("Compact card page exceeded 2 MiB")
        decoded = Image.open(io.BytesIO(payload)).convert("RGBA")
        if decoded.tobytes() != atlas.tobytes():
            # Pillow/libwebp may normalize RGB beneath fully transparent pixels.
            # Visible channels and alpha must still be bit-exact.
            if decoded.getchannel("A").tobytes() != atlas.getchannel("A").tobytes():
                raise ValueError("Card page alpha changed")
            if Image.composite(decoded, Image.new("RGBA", decoded.size), decoded.getchannel("A")).tobytes() != Image.composite(atlas, Image.new("RGBA", atlas.size), atlas.getchannel("A")).tobytes():
                raise ValueError("Card page visible pixels changed")
        output[relative] = payload
        pages.append({"path": relative.as_posix(), "sha256": sha(payload), "bytes": len(payload), "size": [GRID * CELL, GRID * CELL]})

    index = 0
    hashes = set()
    for id in active:
        if id == SYMBOL_ID:
            cards[id] = {"kind": "procedural_symbol"}
            continue
        if id in base_index and id != ROAD_ID:
            c = base_index[id]
            source = "game/ui/buildings.webp"
            x, y, w, h = c % 10 * 160, c // 10 * 120, 160, 120
            crop = load_source(source, (1600, 1440)).crop((x, y, x+w, y+h))
            # Preserve aspect ratio; transparent pad. Do not regenerate any art.
            crop.thumbnail((CELL, CELL), Image.Resampling.LANCZOS)
        elif id in exterior_index:
            c = exterior_index[id]
            source = f"game/ui/exteriors_{c//CAP:02d}.webp"
            x, y, w, h = c % GRID * CELL, c % CAP // GRID * CELL, CELL, CELL
            crop = load_source(source, (GRID*CELL, GRID*CELL)).crop((x, y, x+w, y+h))
        else:
            raise ValueError(f"Active visual {id} has no verified existing render")
        if crop.getchannel("A").getbbox() is None:
            raise ValueError(f"Empty authored card {id}")
        tile = Image.new("RGBA", (CELL, CELL))
        tile.paste(crop, ((CELL-crop.width)//2, (CELL-crop.height)//2))
        card_hash = sha(tile.tobytes())
        if card_hash in hashes:
            raise ValueError(f"Duplicate rendered card pixels: {id}")
        hashes.add(card_hash)
        cell = index % CAP
        if index and cell == 0:
            save_page(index // CAP - 1, page)
            page = Image.new("RGBA", (GRID * CELL, GRID * CELL))
        page.paste(tile, (cell % GRID * CELL, cell // GRID * CELL))
        cards[id] = {"kind": "procedural_reference_render" if id == ROAD_ID else "authored_render", "page": index // CAP, "cell": cell,
                     "source_sheet": source, "source_region": [x,y,w,h], "source_pixel_sha256": card_hash}
        index += 1
    if index:
        save_page((index-1)//CAP, page)

    report = {"schema": 1, "roster_sha256": sha(roster_path.read_bytes()),
              "cell_size": CELL, "cards": cards, "pages": pages,
              "source_sha256": source_hashes, "rendered_count": index,
              "authored_building_render_count": index - int(ROAD_ID in active),
              "procedural_reference_render_count": int(ROAD_ID in active),
              "procedural_symbol_count": len(active)-index,
              "runtime_atlas_bytes": sum(p["bytes"] for p in pages)}
    output[Path("game/data/v1_build_card_index.json")] = (json.dumps(report, indent=2, sort_keys=True, ensure_ascii=False) + "\n").encode("utf-8")
    return report, output


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--project", type=Path, default=Path(__file__).resolve().parents[1])
    parser.add_argument("--verify-only", action="store_true")
    args = parser.parse_args()
    report, output = generate(args.project)
    for relative, data in output.items():
        path = args.project / relative
        if args.verify_only:
            if not path.is_file() or path.read_bytes() != data:
                raise ValueError(f"Stale/missing generated compact card artifact: {relative}")
        else:
            path.write_bytes(data)
    print("V1_BUILD_CARD_ART", json.dumps({k: report[k] for k in ("rendered_count","authored_building_render_count","procedural_reference_render_count","procedural_symbol_count","runtime_atlas_bytes")}))


if __name__ == "__main__":
    main()
