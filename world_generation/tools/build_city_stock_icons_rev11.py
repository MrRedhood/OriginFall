"""Two compact exact-pixel atlases for the second dish and first apparel cohorts.

Original authored images and their per-ID QA mappings remain immutable.
Preserve all existing icon packs, including the first dish atlas. Only the
59 new exact stock IDs and corresponding authored asset IDs receive bindings.
"""
from __future__ import annotations

import argparse
import hashlib
import json
from pathlib import Path
from PIL import Image
from build_pfd_dish_icon_atlas import budget_bytes, MAX_ICON_PACKS

PROJECT = Path(__file__).resolve().parents[1]
REPO = PROJECT.parent
BINDINGS = PROJECT / "game/data/resource_icon_bindings.json"
CELL, COLS = 128, 8
CASES = [
    ("PFD", "city_prepared_dishes_rev11.json", "assets/icons/food/city_prepared_dishes_002.png", "assets/qa/city_prepared_dishes_002_icon_receipt.json", 29),
    ("WEA", "city_apparel_stock.json", "assets/icons/wearables/city_apparel_stock_001.png", "assets/qa/city_apparel_stock_001_icon_receipt.json", 30),
]


def sha(path: Path) -> str:
    return hashlib.sha256(path.read_bytes()).hexdigest()


def source(path: str, cache: Path | None) -> Path:
    return cache / Path(path).name if cache is not None else REPO / path


def wea_tag(ordinal: int) -> str:
    if 1 <= ordinal <= 40:
        start = (ordinal - 1) // 10 * 10 + 1
        return f"priority_footwear_{start:03d}_{start+9:03d}"
    if 41 <= ordinal <= 70:
        start = (ordinal - 1) // 10 * 10 + 1
        return f"priority_apparel_{start:03d}_{start+9:03d}"
    if 71 <= ordinal <= 90:
        start = (ordinal - 1) // 10 * 10 + 1
        return f"priority_components_{start:03d}_{start+9:03d}"
    if 108 <= ordinal <= 160:
        start = 108 + (ordinal - 108) // 10 * 10
        return f"legacy_priority_wearables_{start:03d}_{min(160,start+9):03d}"
    raise ValueError(f"Unapproved authored WEA family: {ordinal}")


def expected(case: tuple, cache: Path | None) -> tuple[Image.Image, list[dict], dict]:
    kind, spec_file, _, _, count = case
    spec = json.loads((PROJECT / "game/data" / spec_file).read_text())
    items = sorted(spec["visuals"].items(), key=lambda x: x[1])
    assert len(items) == count and len(set(spec["visuals"].values())) == count
    atlas = Image.new("RGBA", (COLS * CELL, (count + COLS - 1) // COLS * CELL))
    assert max(atlas.size) <= 1024
    cells, sources, loaded = [], {}, {}
    for index, (rid, aid) in enumerate(items):
        ordinal = int(aid.split("-")[1]);assert aid.startswith(kind+"-")
        if kind == "PFD":
            start = (ordinal - 1) // 25 * 25 + 1;tag = f"priority_food_{start:03d}_{start+24:03d}"
            png = f"assets/icons/food/{tag}.png";qa = f"assets/qa/{tag}_rows.json"
            if tag not in loaded:
                path = source(png,cache);qap = source(qa,cache)
                image = Image.open(path);assert image.size == (640,640) and image.mode == "RGBA"
                rows = json.loads(qap.read_text())
                names = {row["id"]:row["name"] for row in rows}
                coords = {row["id"]:row["icon_atlas_rect"] for row in rows}
                assert len(names) == len(rows)
                loaded[tag] = image.copy(), names, coords
                sources[png] = {"sha256":sha(path),"qa_path":qa,"qa_sha256":sha(qap),"dimensions":list(image.size)}
        else:
            tag = wea_tag(ordinal)
            png = f"assets/icons/wearables/{tag}_icons.png";coord = f"assets/icons/wearables/{tag}_icons.json";qa = f"assets/qa/{tag}_manifest.json"
            if tag not in loaded:
                path,qap,cp = source(png,cache),source(qa,cache),source(coord,cache)
                image = Image.open(path);layout = json.loads(cp.read_text());rows=json.loads(qap.read_text())["assets"]
                assert image.mode=="RGBA" and image.size==tuple(layout["atlas_px"]) and max(image.size)<=1024
                names={row["id"]:row["name"] for row in rows}
                coords={key:[row[sub] for sub in ["x","y","w","h"]] for key,row in layout["assets"].items()}
                assert len(names)==len(rows) and set(coords)<=set(names)
                loaded[tag]=image.copy(),names,coords
                sources[png]={"sha256":sha(path),"qa_path":qa,"qa_sha256":sha(qap),"icon_layout_path":coord,"icon_layout_sha256":sha(cp),"dimensions":list(image.size)}
        image,names,coords=loaded[tag]
        assert names[aid]==spec["resources"][rid]["name"]
        x,y,w,h=coords[aid];assert w==h==CELL and x>=0 and y>=0 and x+w<=image.width and y+h<=image.height
        tile=image.crop((x,y,x+w,y+h));assert tile.getchannel("A").getbbox() is not None
        ox,oy=index%COLS*CELL,index//COLS*CELL
        atlas.paste(tile,(ox,oy))
        cells.append({"asset_id":aid,"resource_id":rid,"name":names[aid],"source_png":png,"source_rect":[x,y,w,h],"target_rect":[ox,oy,CELL,CELL],"rgba_sha256":hashlib.sha256(tile.tobytes()).hexdigest()})
    return atlas,cells,sources


def receipt_for(case: tuple, atlas: Image.Image, cells: list[dict], sources: dict) -> dict:
    kind,_,target,_,_=case;path=REPO/target
    return {"schema":1,"policy":"exact_authored_city_stock_icon_cells_rev11","cohort":kind,
            "target":target,"sha256":sha(path),"bytes":path.stat().st_size,"dimensions":list(atlas.size),
            "sources":sources,"cells":cells}


def check(caches: dict) -> None:
    bindings=json.loads(BINDINGS.read_text())
    assert len(bindings["packs"])<=MAX_ICON_PACKS
    for case in CASES:
        kind,_,target,receipt,count=case
        atlas,cells,sources=expected(case,caches[kind]);actual=Image.open(REPO/target)
        assert actual.mode=="RGBA" and actual.size==atlas.size and actual.tobytes()==atlas.tobytes()
        assert json.loads((REPO/receipt).read_text())==receipt_for(case,atlas,cells,sources)
        pack=Path(target).name
        assert bindings["packs"][pack]=={"repository_path":target,"sha256":sha(REPO/target)}
        for cell in cells:
            ref={"pack":pack,"rect":cell["target_rect"]}
            assert bindings["assets"][cell["asset_id"]]==ref
            assert bindings["resources"][cell["resource_id"]]==dict(ref,asset_id=cell["asset_id"])
        print(f"{kind}_REV11_ICON_QA {count} exact cells; {len(sources)} immutable originals; {atlas.width}x{atlas.height}; {(REPO/target).stat().st_size} bytes")
    print(f"CITY_STOCK_REV11_ICON_BUDGET {len(bindings['packs'])} packs; {budget_bytes(bindings)} source bytes")


def build(caches: dict) -> None:
    bindings=json.loads(BINDINGS.read_text())
    prior={group:{k:v for k,v in bindings[group].items()} for group in ["packs","assets","resources"]}
    for case in CASES:
        kind,_,target,receipt,_=case
        atlas,cells,sources=expected(case,caches[kind]);path=REPO/target
        path.parent.mkdir(parents=True,exist_ok=True);atlas.save(path,format="PNG",compress_level=9,optimize=False)
        out=REPO/receipt;out.parent.mkdir(parents=True,exist_ok=True);out.write_text(json.dumps(receipt_for(case,atlas,cells,sources),ensure_ascii=False,indent=2)+"\n")
        pack=path.name;pack_info={"repository_path":target,"sha256":sha(path)}
        assert pack not in bindings["packs"] or bindings["packs"][pack]==pack_info
        bindings["packs"][pack]=pack_info
        for cell in cells:
            a,r=cell["asset_id"],cell["resource_id"];ref={"pack":pack,"rect":cell["target_rect"]}
            assert a not in bindings["assets"] or bindings["assets"][a]==ref
            assert r not in bindings["resources"] or bindings["resources"][r]==dict(ref,asset_id=a)
            bindings["assets"][a]=ref;bindings["resources"][r]=dict(ref,asset_id=a)
    assert all(bindings[group][k]==v for group in prior for k,v in prior[group].items())
    assert len(bindings["packs"])<=MAX_ICON_PACKS
    budget_bytes(bindings)
    BINDINGS.write_text(json.dumps(bindings,ensure_ascii=False,separators=(",",":"))+"\n")
    check(caches)


if __name__=="__main__":
    cli=argparse.ArgumentParser()
    cli.add_argument("--check",action="store_true")
    cli.add_argument("--pfd-cache",type=Path)
    cli.add_argument("--wea-cache",type=Path)
    args=cli.parse_args();caches={"PFD":args.pfd_cache,"WEA":args.wea_cache}
    (check if args.check else build)(caches)
