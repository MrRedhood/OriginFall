"""Build one compact atlas of exact original stock icon cells for rev12.

Only explicitly reviewed PFD/PFS/FOD/APE assets get stock icon bindings.
Original map/stock images and QA metadata stay unchanged. Every derivative
pixel is an exact copied RGBA value; no rescaling, rendering or fake art.
"""
from __future__ import annotations
import argparse
import hashlib
import json
from pathlib import Path
from PIL import Image
from build_pfd_dish_icon_atlas import budget_bytes, MAX_ICON_PACKS

PROJECT=Path(__file__).resolve().parents[1]
REPO=PROJECT.parent
FOOD=PROJECT/"game/data/city_food_stock_rev12.json"
ORDINARY=PROJECT/"game/data/city_ordinary_stock.json"
BINDINGS=PROJECT/"game/data/resource_icon_bindings.json"
TARGET=Path("assets/icons/food/city_stock_rev12_001.png")
RECEIPT=Path("assets/qa/city_stock_rev12_001_icon_receipt.json")
CELL=128
COLS=8
FOD_PROPS={"FOD-000004","FOD-000005","FOD-000006","FOD-000007","FOD-000010","FOD-000012","FOD-000013","FOD-000015","FOD-000016"}

def sha(path:Path)->str:return hashlib.sha256(path.read_bytes()).hexdigest()

def source(path:str,cache:Path|None)->Path:
    return cache/Path(path).name if cache is not None else REPO/path

def original(aid:str)->tuple[str,str,str|None,str]:
    kind=aid.split("-")[0];ordinal=int(aid.split("-")[1])
    if kind=="PFD":
        start=(ordinal-1)//25*25+1;tag=f"priority_food_{start:03d}_{start+24:03d}"
        return f"assets/icons/food/{tag}.png",f"assets/qa/{tag}_rows.json",None,kind
    if kind=="PFS":
        # Actual selected five wheat stocks are within authored 061–080.
        assert 61<=ordinal<=80
        tag="priority_food_stocks_061_080"
        return f"assets/icons/food/{tag}.png",f"assets/qa/{tag}_rows.json",None,kind
    if kind=="FOD":
        if aid in FOD_PROPS:tag,qa="Food_Exterior_Props_001","food_exterior_props_001"
        elif aid=="FOD-000037":tag,qa="Food_Exterior_Processing_002","food_exterior_processing_002"
        elif aid=="FOD-000111":tag,qa="Food_Storage_Service_Objects_003","food_storage_service_objects_003"
        else:raise ValueError(f"Unknown approved cookware art: {aid}")
        return f"assets/runtime/map_icons/{tag}_map.png",f"assets/qa/{qa}_manifest.json",None,kind
    assert aid=="APE-000034"
    tag="advanced_civilian_stock_034_041"
    return f"assets/icons/advanced/{tag}_icons.png",f"assets/qa/{tag}_manifest.json",f"assets/icons/advanced/{tag}_icons.json",kind

def expected(caches:dict,food:Path=FOOD,ordinary:Path=ORDINARY)->tuple[Image.Image,list,dict,list]:
    f,o=json.loads(food.read_text()),json.loads(ordinary.read_text())
    assert len(f["visuals"])==32 and len(o["visuals"])==12
    assert len(f["resources"])==33 and "rice_flour" not in f["visuals"] # intermediate is not falsely pictured
    specs={**f["resources"],**o["resources"]}
    items=sorted({**f["visuals"],**o["visuals"]}.items(),key=lambda x:x[1])
    assert len(items)==len({aid for _,aid in items})==44
    new_count=sum(not aid.startswith("APE-") for _,aid in items)
    atlas=Image.new("RGBA",(COLS*CELL,(new_count+COLS-1)//COLS*CELL))
    assert max(atlas.size)<=1024
    cells=[];sources={};loaded={};reused=[]
    for index,(rid,aid) in enumerate(items):
        png,qa,layout,kind=original(aid)
        cache=caches.get(kind if kind in ["PFD","PFS"] else "ordinary")
        if png not in loaded:
            p,q=source(png,cache),source(qa,cache)
            image=Image.open(p);data=json.loads(q.read_text())
            assert image.mode=="RGBA" and max(image.size)<=1024
            if kind in ["PFD","PFS"]:
                rows=data;coords={r["id"]:r["icon_atlas_rect"] for r in rows}
            elif kind=="FOD":
                rows=data["records"];coords={r["id"]:r["icon_rect_px"] for r in rows}
            else:
                assert layout is not None
                rows=data["assets"];layout_path=source(layout,cache);raw=json.loads(layout_path.read_text())
                assert image.size==tuple(raw["atlas_px"])
                coords={key:[row[sub] for sub in ["x","y","w","h"]] for key,row in raw["assets"].items()}
            table={r["id"]:r for r in rows}
            assert len(table)==len(rows) and set(coords)<=set(table)
            loaded[png]=image.copy(),table,coords
            sources[png]={"sha256":sha(p),"qa_path":qa,"qa_sha256":sha(q),"dimensions":list(image.size)}
            if layout is not None:sources[png].update({"layout_path":layout,"layout_sha256":sha(source(layout,cache))})
        image,table,coords=loaded[png];row=table[aid]
        canonical_name=row["source_name"] if kind=="PFS" else row["name"]
        assert canonical_name==specs[rid]["name"],(aid,canonical_name,specs[rid]["name"])
        if kind=="FOD":assert row.get("resource_reference") is None
        x,y,w,h=coords[aid];assert w==h==CELL and x>=0 and y>=0 and x+w<=image.width and y+h<=image.height
        tile=image.crop((x,y,x+w,y+h));assert tile.getchannel("A").getbbox() is not None
        entry={"asset_id":aid,"resource_id":rid,"authored_asset_name":row["name"],"canonical_stock_name":canonical_name,"source_png":png,"source_rect":[x,y,w,h],"rgba_sha256":hashlib.sha256(tile.tobytes()).hexdigest()}
        if kind=="APE":
            # This exact authored pallet icon is already staged and bound
            # to the asset. Link the new stock identity to that same cell;
            # do not replace the existing asset binding or duplicate pixels.
            entry["existing_pack"]=Path(png).name
            reused.append(entry);continue
        position=len(cells);ox,oy=position%COLS*CELL,position//COLS*CELL
        atlas.paste(tile,(ox,oy))
        entry["target_rect"]=[ox,oy,CELL,CELL];cells.append(entry)
    return atlas,cells,sources,reused

def receipt(atlas,cells,sources,reused)->dict:
    path=REPO/TARGET
    return {"schema":1,"policy":"exact_authored_city_stock_icon_cells_rev12","target":str(TARGET),"sha256":sha(path),"bytes":path.stat().st_size,"dimensions":list(atlas.size),"sources":sources,"cells":cells,"reused_existing_cells":reused}

def check(caches:dict,food:Path,ordinary:Path)->None:
    atlas,cells,sources,reused=expected(caches,food,ordinary)
    actual=Image.open(REPO/TARGET)
    assert actual.mode=="RGBA" and actual.size==atlas.size and actual.tobytes()==atlas.tobytes()
    assert json.loads((REPO/RECEIPT).read_text())==receipt(atlas,cells,sources,reused)
    bindings=json.loads(BINDINGS.read_text())
    assert bindings["packs"][TARGET.name]=={"repository_path":str(TARGET),"sha256":sha(REPO/TARGET)}
    for cell in cells:
        expected_row={"pack":TARGET.name,"rect":cell["target_rect"]}
        assert bindings["assets"][cell["asset_id"]]==expected_row and bindings["resources"][cell["resource_id"]]==dict(expected_row,asset_id=cell["asset_id"])
    for cell in reused:
        pack=cell["existing_pack"];a,r=cell["asset_id"],cell["resource_id"]
        assert bindings["packs"][pack]=={"repository_path":cell["source_png"],"sha256":sources[cell["source_png"]]["sha256"]}
        assert bindings["assets"][a]["pack"]==pack and bindings["assets"][a]["rect"]==cell["source_rect"]
        assert bindings["resources"][r]==dict(bindings["assets"][a],asset_id=a)
    assert all(key not in bindings["resources"] for key in json.loads(food.read_text()).get("unpictured",[]))
    assert len(bindings["packs"])<=MAX_ICON_PACKS
    print(f"CITY_STOCK_REV12_ICONS_QA {len(cells)} exact copied cells + {len(reused)} existing reused; {len(sources)} immutable originals; {actual.width}x{actual.height}; {(REPO/TARGET).stat().st_size} bytes; {len(bindings['packs'])} packs; {budget_bytes(bindings)} source bytes")

def build(caches:dict,food:Path,ordinary:Path)->None:
    atlas,cells,sources,reused=expected(caches,food,ordinary)
    path=REPO/TARGET;path.parent.mkdir(parents=True,exist_ok=True);atlas.save(path,format="PNG",compress_level=9,optimize=False)
    q=REPO/RECEIPT;q.parent.mkdir(parents=True,exist_ok=True);q.write_text(json.dumps(receipt(atlas,cells,sources,reused),ensure_ascii=False,indent=2)+"\n")
    bindings=json.loads(BINDINGS.read_text())
    old={k:v.copy() for k,v in bindings.items() if k in ["packs","assets","resources"]}
    packinfo={"repository_path":str(TARGET),"sha256":sha(path)}
    assert TARGET.name not in bindings["packs"] or bindings["packs"][TARGET.name]==packinfo
    bindings["packs"][TARGET.name]=packinfo
    for cell in cells:
        a,r=cell["asset_id"],cell["resource_id"];ref={"pack":TARGET.name,"rect":cell["target_rect"]}
        assert a not in bindings["assets"] or bindings["assets"][a]==ref
        assert r not in bindings["resources"] or bindings["resources"][r]==dict(ref,asset_id=a)
        bindings["assets"][a]=ref;bindings["resources"][r]=dict(ref,asset_id=a)
    for cell in reused:
        pack=cell["existing_pack"];a,r=cell["asset_id"],cell["resource_id"]
        assert bindings["packs"][pack]=={"repository_path":cell["source_png"],"sha256":sources[cell["source_png"]]["sha256"]}
        assert bindings["assets"][a]["pack"]==pack and bindings["assets"][a]["rect"]==cell["source_rect"]
        ref=dict(bindings["assets"][a],asset_id=a)
        assert r not in bindings["resources"] or bindings["resources"][r]==ref
        bindings["resources"][r]=ref
    assert all(bindings[k][id]==v for k,group in old.items() for id,v in group.items())
    assert len(bindings["packs"])<=MAX_ICON_PACKS
    budget_bytes(bindings);BINDINGS.write_text(json.dumps(bindings,ensure_ascii=False,separators=(",",":"))+"\n")
    check(caches,food,ordinary)

if __name__=="__main__":
    cli=argparse.ArgumentParser()
    cli.add_argument("--check",action="store_true")
    cli.add_argument("--pfd-cache",type=Path);cli.add_argument("--pfs-cache",type=Path);cli.add_argument("--ordinary-cache",type=Path)
    cli.add_argument("--food-spec",type=Path,default=FOOD);cli.add_argument("--ordinary-spec",type=Path,default=ORDINARY)
    args=cli.parse_args()
    caches={"PFD":args.pfd_cache,"PFS":args.pfs_cache,"ordinary":args.ordinary_cache}
    (check if args.check else build)(caches,args.food_spec,args.ordinary_spec)
