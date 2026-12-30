"""Verify an archived derivative cell remains byte-identical in active staging."""
from __future__ import annotations
import hashlib,json
from pathlib import Path
from PIL import Image

def verify_active_cell(repo:Path,bindings:dict,target:str,cell:dict)->None:
    name=Path(target).name;source=repo/target
    asset,resource=cell['asset_id'],cell['resource_id']; prior=cell['target_rect']
    if name in bindings['packs']:
        assert bindings['packs'][name]=={'repository_path':target,'sha256':hashlib.sha256(source.read_bytes()).hexdigest()}
        ref={'pack':name,'rect':prior}
    else:
        # Original source receipts and original derivative PNGs are immutable.
        # A compact receipt must explicitly preserve all original identities,
        # prior region and RGBA digest before a new active region is accepted.
        r=json.loads((repo/'assets/qa/city_stock_compact_icon_receipt.json').read_text())
        old=r['previous_packs'][name];assert old['repository_path']==target and old['sha256']==hashlib.sha256(source.read_bytes()).hexdigest()
        selected=[x for x in r['cells'] if x['asset_id']==asset];assert len(selected)==1
        row=selected[0];assert row['resource_id']==resource and row['previous_pack']==name and row['previous_rect']==prior and row['rgba_sha256']==cell['rgba_sha256']
        pack=row['pack'];registered=r['target_packs'][pack];p=repo/registered['repository_path']
        assert bindings['packs'][pack]=={k:registered[k] for k in ['repository_path','sha256']} and hashlib.sha256(p.read_bytes()).hexdigest()==registered['sha256']
        x,y,w,h=row['rect'];image=Image.open(p);assert image.mode=='RGBA' and w==h==128 and x>=0 and y>=0 and x+w<=image.width and y+h<=image.height
        assert hashlib.sha256(image.crop((x,y,x+w,y+h)).tobytes()).hexdigest()==cell['rgba_sha256']
        ref={'pack':pack,'rect':row['rect']}
    assert bindings['assets'][asset]==ref and bindings['resources'][resource]==dict(ref,asset_id=asset)
