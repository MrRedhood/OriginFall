"""Generate exact copied authored HUT and WEA inventory icons; originals untouched."""
from __future__ import annotations
import argparse,hashlib,json
from pathlib import Path
from PIL import Image
from city_icon_receipt_binding import verify_active_cell
from build_pfd_dish_icon_atlas import budget_bytes,MAX_ICON_PACKS

PROJECT=Path(__file__).resolve().parents[1];REPO=PROJECT.parent
SPEC=PROJECT/'game/data/city_household_stock.json'
BINDINGS=PROJECT/'game/data/resource_icon_bindings.json'
TARGET=Path('assets/icons/wearables/city_household_stock_001.png')
RECEIPT=Path('assets/qa/city_household_stock_001_icon_receipt.json')
CELL=128;COLS=8
SOURCES={
 'HUT-000018':('Household_Exterior_Hygiene_001','household_exterior_hygiene_001'),
 'HUT-000019':('Household_Exterior_Hygiene_001','household_exterior_hygiene_001'),
 'HUT-000029':('Household_Exterior_Hygiene_001','household_exterior_hygiene_001'),
 'HUT-000037':('Household_Water_Utility_002','household_water_utility_002'),
 'WEA-000005':'priority_footwear_001_010',
 'WEA-000046':'priority_apparel_041_050',
 'WEA-000069':'priority_apparel_061_070',
 'WEA-000072':'priority_components_071_080',
 'WEA-000080':'priority_components_071_080',
 'WEA-000112':'legacy_priority_wearables_108_117',
 'WEA-000156':'legacy_priority_wearables_148_157',
}

def sha(p): return hashlib.sha256(p.read_bytes()).hexdigest()

def find(path,caches):
 for cache in caches:
  local=cache/Path(path).name
  if local.is_file():return local
 return REPO/path

def expected(spec,caches):
 mapping=json.loads(spec.read_text()); assert len(mapping['visuals'])==11 and set(mapping['visuals'].values())==set(SOURCES)
 items=sorted(mapping['visuals'].items(),key=lambda x:x[1]); atlas=Image.new('RGBA',(COLS*CELL,((len(items)+COLS-1)//COLS)*CELL))
 sources={};cells=[];data={}
 for i,(rid,aid) in enumerate(items):
  tag=SOURCES[aid]
  if isinstance(tag,tuple):
   png=f'assets/runtime/map_icons/{tag[0]}_map.png';qa=f'assets/qa/{tag[1]}_manifest.json';layout=None
  else:
   png=f'assets/icons/wearables/{tag}_icons.png';qa=f'assets/qa/{tag}_manifest.json';layout=f'assets/icons/wearables/{tag}_icons.json'
  if png not in data:
   p,q=find(png,caches),find(qa,caches)
   img=Image.open(p);raw=json.loads(q.read_text())
   assert img.mode=='RGBA' and max(img.size)<=1024
   if layout is None:
    rows=raw['records'];rect={r['id']:r['icon_rect_px'] for r in rows}
   else:
    rows=raw['assets'];lp=find(layout,caches);bounds=json.loads(lp.read_text())
    assert img.size==tuple(bounds['atlas_px'])
    rect={r:[v[k] for k in ('x','y','w','h')] for r,v in bounds['assets'].items()}
   table={r['id']:r for r in rows};assert len(table)==len(rows) and set(rect)<=set(table)
   data[png]=(img.copy(),table,rect)
   sources[png]={'sha256':sha(p),'qa_path':qa,'qa_sha256':sha(q),'dimensions':list(img.size)}
   if layout:sources[png].update(layout_path=layout,layout_sha256=sha(lp))
  img,rows,rect=data[png];row=rows[aid]
  assert row['name']==mapping['resources'][rid]['name'],(aid,row['name'])
  x,y,w,h=rect[aid];assert w==h==CELL and x>=0 and y>=0 and x+w<=img.width and y+h<=img.height
  tile=img.crop((x,y,x+w,y+h));assert tile.getchannel('A').getbbox() is not None
  dest=(i%COLS*CELL,i//COLS*CELL);atlas.paste(tile,dest)
  cells.append({'asset_id':aid,'resource_id':rid,'authored_asset_name':row['name'],'source_png':png,'source_rect':[x,y,w,h],'rgba_sha256':hashlib.sha256(tile.tobytes()).hexdigest(),'target_rect':[*dest,CELL,CELL]})
 return atlas,cells,sources

def receipt(atlas,cells,sources):
 path=REPO/TARGET
 return {'schema':1,'policy':'exact_authored_city_household_stock_icon_cells','target':str(TARGET),'sha256':sha(path),'bytes':path.stat().st_size,'dimensions':list(atlas.size),'sources':sources,'cells':cells}

def check(spec,caches):
 atlas,cells,sources=expected(spec,caches)
 actual=Image.open(REPO/TARGET);assert actual.mode=='RGBA' and actual.size==atlas.size and actual.tobytes()==atlas.tobytes()
 assert json.loads((REPO/RECEIPT).read_text())==receipt(atlas,cells,sources)
 b=json.loads(BINDINGS.read_text())
 for cell in cells:verify_active_cell(REPO,b,str(TARGET),cell)
 assert len(b['packs'])<=MAX_ICON_PACKS
 print(f'CITY_HOUSEHOLD_STOCK_ICONS_QA {len(cells)} copied exact source cells; {len(sources)} immutable originals; {actual.width}x{actual.height}; {(REPO/TARGET).stat().st_size} bytes; {len(b["packs"])} packs; {budget_bytes(b)} source bytes')

def build(spec,caches):
 if (REPO/'assets/qa/city_stock_compact_icon_receipt.json').exists():
  raise RuntimeError("Archived derivative; use --check for source and active compact mapping verification")
 atlas,cells,sources=expected(spec,caches)
 path=REPO/TARGET;path.parent.mkdir(parents=True,exist_ok=True);atlas.save(path,format='PNG',compress_level=9,optimize=False)
 q=REPO/RECEIPT;q.parent.mkdir(parents=True,exist_ok=True);q.write_text(json.dumps(receipt(atlas,cells,sources),ensure_ascii=False,indent=2)+'\n')
 b=json.loads(BINDINGS.read_text());old={k:v.copy() for k,v in b.items() if k in ['packs','assets','resources']}
 info={'repository_path':str(TARGET),'sha256':sha(path)}
 assert TARGET.name not in b['packs'] or b['packs'][TARGET.name]==info
 b['packs'][TARGET.name]=info
 for cell in cells:
  a,r=cell['asset_id'],cell['resource_id'];ref={'pack':TARGET.name,'rect':cell['target_rect']}
  assert a not in b['assets'] or b['assets'][a]==ref
  assert r not in b['resources'] or b['resources'][r]==dict(ref,asset_id=a)
  b['assets'][a]=ref;b['resources'][r]=dict(ref,asset_id=a)
 assert all(b[k][key]==value for k,old_group in old.items() for key,value in old_group.items())
 assert len(b['packs'])<=MAX_ICON_PACKS;budget_bytes(b)
 BINDINGS.write_text(json.dumps(b,ensure_ascii=False,separators=(',',':'))+'\n')
 check(spec,caches)

if __name__=='__main__':
 cli=argparse.ArgumentParser();cli.add_argument('--check',action='store_true');cli.add_argument('--spec',type=Path,default=SPEC);cli.add_argument('--cache',type=Path,action='append',default=[])
 args=cli.parse_args();(check if args.check else build)(args.spec,args.cache)
