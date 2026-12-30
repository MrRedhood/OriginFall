"""Exact reviewed orchard-food, textile-prop, and shared bran appearance cells."""
from __future__ import annotations
import argparse,hashlib,json,subprocess
from pathlib import Path
from PIL import Image
from build_pfd_dish_icon_atlas import budget_bytes,MAX_ICON_PACKS
PROJECT=Path(__file__).resolve().parents[1];REPO=PROJECT.parent
TEXTILE=PROJECT/'game/data/city_textile_prop_stock.json'
ORCHARD=PROJECT/'game/data/city_orchard_processing.json'
BINDINGS=PROJECT/'game/data/resource_icon_bindings.json'
TARGET=Path('assets/icons/stock/city_orchard_textile_stock_001.png')
RECEIPT=Path('assets/qa/city_orchard_textile_stock_001_icon_receipt.json')
BRAN=['bread_wheat_bran','durum_wheat_bran','einkorn_wheat_bran','emmer_wheat_bran','spelt_wheat_bran']
CELL=128;COLS=8

def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
def dump(p,obj,sort=False):p.write_text(json.dumps(obj,ensure_ascii=False,separators=(',',':'),sort_keys=sort)+'\n')
def locate(rel,caches):
 for cache in caches:
  p=cache/Path(rel).name
  if p.exists():return p
 return REPO/rel
def expected(orchard,textile,caches):
 specs=[json.loads(p.read_text()) for p in [orchard,textile]]
 items={}
 for s in specs:
  for rid,aid in s['visuals'].items():
   assert aid not in items
   items[aid]=([rid],s['resources'][rid]['name'])
 assert len(items)==10 and set(items)=={f'PMC-{n:06d}' for n in [187,188,193,194,195,198]}|{f'PFD-{n:06d}' for n in [141,180,181,243]}
 items['PFS-000064']=(BRAN,'Wheat bran')
 atlas=Image.new('RGBA',(1024,256));sources={};loaded={};cells=[]
 for i,(aid,(resources,name)) in enumerate(sorted(items.items())):
  kind=aid[:3];ordinal=int(aid[4:]);layout=None
  if kind=='PMC':
   tag='priority_machinery_legacy_textile';png=f'assets/icons/machinery/{tag}.png';qa=f'assets/qa/{tag}_manifest.json';layout=f'assets/qa/{tag}_icons.json'
  elif kind=='PFD':
   start=(ordinal-1)//25*25+1;tag=f'priority_food_{start:03d}_{start+24:03d}';png=f'assets/icons/food/{tag}.png';qa=f'assets/qa/{tag}_rows.json'
  else:
   assert aid=='PFS-000064';tag='priority_food_stocks_061_080';png=f'assets/icons/food/{tag}.png';qa=f'assets/qa/{tag}_rows.json'
  if png not in loaded:
   p,q=locate(png,caches),locate(qa,caches)
   img=Image.open(p);raw=json.loads(q.read_text());assert img.mode=='RGBA' and max(img.size)<=1024
   if layout:
    l=locate(layout,caches);data=json.loads(l.read_text());assert img.size==(data['width'],data['height'])
    rows=raw['assets'];coords={r['id']:r['rect_px'] for r in data['entries']}
   else:rows=raw;coords={r['id']:r['icon_atlas_rect'] for r in rows}
   table={r['id']:r for r in rows};assert len(table)==len(rows) and set(coords)<=set(table)
   loaded[png]=img.copy(),table,coords
   sources[png]={'sha256':sha(p),'qa_path':qa,'qa_sha256':sha(q),'dimensions':list(img.size)}
   if layout:sources[png].update(layout_path=layout,layout_sha256=sha(l))
  img,rows,coords=loaded[png];row=rows[aid];original_name=row['source_name'] if kind=='PFS' else row['name'];assert original_name==name,(aid,original_name,name)
  x,y,w,h=coords[aid];assert w==h==CELL and x>=0 and y>=0 and x+w<=img.width and y+h<=img.height
  tile=img.crop((x,y,x+w,y+h));assert tile.getchannel('A').getbbox()
  dest=[(i%COLS)*CELL,(i//COLS)*CELL,CELL,CELL];atlas.paste(tile,dest[:2])
  cells.append(dict(asset_id=aid,resource_ids=resources,authored_asset_name=row['name'],canonical_source_name=original_name,source_png=png,source_rect=[x,y,w,h],rgba_sha256=hashlib.sha256(tile.tobytes()).hexdigest(),target_rect=dest))
 return atlas,cells,sources

def receipt(atlas,cells,sources,bindings):
 old=bindings['assets']['PFS-000025'];ref=bindings['resources']['cocoa_bean']
 assert ref==dict(old,asset_id='PFS-000025')
 # The separate cacao stock shares only the exact existing cocoa bean appearance.
 p=REPO/TARGET
 return {'schema':1,'policy':'exact_orchard_textile_and_wheat_bran_visual_alias_cells','target':str(TARGET),'sha256':sha(p),'bytes':p.stat().st_size,'dimensions':list(atlas.size),'sources':sources,'cells':cells,'reused_cocoa_cell':{'asset_id':'PFS-000025','resource_ids':['cocoa_bean','cacao_bean'],'pack':old['pack'],'rect':old['rect'],'pack_source':bindings['packs'][old['pack']]}}

def check(orchard,textile,caches):
 atlas,cells,sources=expected(orchard,textile,caches);actual=Image.open(REPO/TARGET)
 assert actual.mode=='RGBA' and actual.size==atlas.size and actual.tobytes()==atlas.tobytes()
 b=json.loads(BINDINGS.read_text());assert json.loads((REPO/RECEIPT).read_text())==receipt(atlas,cells,sources,b)
 assert b['packs'][TARGET.name]=={'repository_path':str(TARGET),'sha256':sha(REPO/TARGET)}
 for cell in cells:
  ref={'pack':TARGET.name,'rect':cell['target_rect']};a=cell['asset_id'];assert b['assets'][a]==ref
  for rid in cell['resource_ids']:assert b['resources'][rid]==dict(ref,asset_id=a)
 assert b['resources']['cacao_bean']==b['resources']['cocoa_bean']
 assert len(b['packs'])<=MAX_ICON_PACKS
 print(f'CITY_ORCHARD_TEXTILE_ICONS_QA {len(cells)} copied exact cells (15 separate stock IDs), one reused cocoa cell; {len(sources)} immutable originals; {actual.width}x{actual.height}; {(REPO/TARGET).stat().st_size} bytes; {len(b["packs"])} packs; {budget_bytes(b)} active bytes')

def build(orchard,textile,caches):
 atlas,cells,sources=expected(orchard,textile,caches);p=REPO/TARGET;p.parent.mkdir(parents=True,exist_ok=True);atlas.save(p,format='PNG',compress_level=9,optimize=False)
 b=json.loads(BINDINGS.read_text());old={k:v.copy() for k,v in b.items() if k in ['packs','assets','resources']}
 info={'repository_path':str(TARGET),'sha256':sha(p)};assert TARGET.name not in b['packs'] or b['packs'][TARGET.name]==info;b['packs'][TARGET.name]=info
 for cell in cells:
  a=cell['asset_id'];ref={'pack':TARGET.name,'rect':cell['target_rect']};assert a not in b['assets'] or b['assets'][a]==ref;b['assets'][a]=ref
  for rid in cell['resource_ids']:
   assert rid not in b['resources'] or b['resources'][rid]==dict(ref,asset_id=a)
   b['resources'][rid]=dict(ref,asset_id=a)
 assert 'cacao_bean' not in b['resources'] or b['resources']['cacao_bean']==b['resources']['cocoa_bean']
 b['resources']['cacao_bean']=b['resources']['cocoa_bean'].copy()
 assert all(b[k][key]==value for k,group in old.items() for key,value in group.items())
 assert len(b['packs'])<=MAX_ICON_PACKS;budget_bytes(b);dump(BINDINGS,b)
 q=REPO/RECEIPT;q.parent.mkdir(parents=True,exist_ok=True);q.write_text(json.dumps(receipt(atlas,cells,sources,b),ensure_ascii=False,indent=2)+'\n')
 check(orchard,textile,caches)

if __name__=='__main__':
 cli=argparse.ArgumentParser();cli.add_argument('--check',action='store_true');cli.add_argument('--orchard-spec',type=Path,default=ORCHARD);cli.add_argument('--textile-spec',type=Path,default=TEXTILE);cli.add_argument('--cache',type=Path,action='append',default=[])
 args=cli.parse_args();(check if args.check else build)(args.orchard_spec,args.textile_spec,args.cache)
