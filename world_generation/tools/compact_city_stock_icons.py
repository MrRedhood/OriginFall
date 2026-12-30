"""Losslessly consolidate five previously verified city icon packs into three.

All old derived PNGs and their original-source QA receipts remain untouched;
only the active export/catalog bindings move to the new exact regions.
"""
from __future__ import annotations
import argparse,hashlib,json,subprocess
from pathlib import Path
from PIL import Image
from build_pfd_dish_icon_atlas import MAX_ICON_PACKS,budget_bytes
PROJECT=Path(__file__).resolve().parents[1];REPO=PROJECT.parent
BINDINGS=PROJECT/'game/data/resource_icon_bindings.json'
CORE=PROJECT/'game/data/v1_core_manifest.json'
ARCHIVE=REPO/'assets_archive/v1_archive_index.json'
RECEIPT=REPO/'assets/qa/city_stock_compact_icon_receipt.json'
OLD=('city_prepared_dishes_001','city_prepared_dishes_002','city_apparel_stock_001','city_stock_rev12_001','city_household_stock_001')
CELL=128;COLS=8;PAGE=64

def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
def dump(path,obj,sort=False):
 path.write_text(json.dumps(obj,ensure_ascii=False,separators=(',',':'),sort_keys=sort)+'\n')
def target(i):return f'assets/icons/stock/city_stock_compact_{i+1:03d}.png'
def expected():
 source={};tiles={};out=[]
 for key in OLD:
  receipt=REPO/'assets/qa'/f'{key}_icon_receipt.json';d=json.loads(receipt.read_text())
  p=REPO/d['target'];img=Image.open(p)
  assert img.mode=='RGBA' and list(img.size)==d['dimensions'] and sha(p)==d['sha256'] and p.stat().st_size==d['bytes']
  source[p.name]={'repository_path':d['target'],'sha256':d['sha256'],'bytes':d['bytes'],'receipt_path':str(receipt.relative_to(REPO)),'receipt_sha256':sha(receipt)}
  for c in d['cells']:
   x,y,w,h=c['target_rect'];assert w==h==CELL and x>=0 and y>=0 and x+w<=img.width and y+h<=img.height
   tile=img.crop((x,y,x+w,y+h));assert hashlib.sha256(tile.tobytes()).hexdigest()==c['rgba_sha256'] and tile.getchannel('A').getbbox()
   a=c['asset_id'];assert a not in tiles
   tiles[a]=(dict(asset_id=a,resource_id=c['resource_id'],previous_pack=p.name,previous_rect=c['target_rect'],rgba_sha256=c['rgba_sha256']),tile)
 assert len(tiles)==141 and len({v[0]['resource_id'] for v in tiles.values()})==141
 cells=list(sorted(tiles.items())); pages={}
 for offset in range(0,len(cells),PAGE):
  group=cells[offset:offset+PAGE];atlas=Image.new('RGBA',(1024,128*((len(group)+COLS-1)//COLS)));rel=target(offset//PAGE);pages[rel]=atlas
  for i,(_, (row,tile)) in enumerate(group):
   x,y=i%COLS*CELL,i//COLS*CELL;atlas.paste(tile,(x,y))
   out.append(dict(row,pack=Path(rel).name,rect=[x,y,CELL,CELL]))
 return source,pages,out

def receipt(source,pages,cells):
 return {'schema':1,'policy':'exact_previous_city_derivative_cells_repacked_no_resampling','previous_packs':source,'target_packs':{Path(rel).name:{'repository_path':rel,'sha256':sha(REPO/rel),'bytes':(REPO/rel).stat().st_size,'dimensions':list(img.size)} for rel,img in pages.items()},'cells':cells}

def check():
 source,pages,cells=expected();r=receipt(source,pages,cells)
 assert json.loads(RECEIPT.read_text())==r
 for rel,img in pages.items():
  actual=Image.open(REPO/rel);assert actual.mode=='RGBA' and actual.size==img.size and actual.tobytes()==img.tobytes()
 b=json.loads(BINDINGS.read_text());assert set(source).isdisjoint(b['packs'])
 for pack,p in r['target_packs'].items():assert b['packs'][pack]=={k:p[k] for k in ('repository_path','sha256')}
 for c in cells:
  ref={'pack':c['pack'],'rect':c['rect']};assert b['assets'][c['asset_id']]==ref and b['resources'][c['resource_id']]==dict(ref,asset_id=c['asset_id'])
 core=json.loads(CORE.read_text());arch=json.loads(ARCHIVE.read_text());core_by_path={x['repository_path']:x for x in core['resource_icons']};arch_by_path={x['original_path']:x for x in arch['files']}
 for old in source.values():
  rel=old['repository_path'];assert rel not in core_by_path and not arch_by_path[rel]['active_export_dependency'] and (REPO/rel).exists()
 for p in r['target_packs'].values():
  rel=p['repository_path'];assert core_by_path[rel]['sha256']==p['sha256'] and core_by_path[rel]['bytes']==p['bytes'] and arch_by_path[rel]['active_export_dependency']
 assert len(b['packs'])<=MAX_ICON_PACKS
 print(f'CITY_STOCK_ICON_COMPACTION_QA {len(cells)} exact cells, {len(source)} -> {len(pages)} packs, {sum(x["bytes"] for x in source.values())} -> {sum(x["bytes"] for x in r["target_packs"].values())} bytes, {len(b["packs"])} active packs, {budget_bytes(b)} active bytes')

def build():
 source,pages,cells=expected()
 for rel,img in pages.items():
  p=REPO/rel;p.parent.mkdir(parents=True,exist_ok=True);img.save(p,format='PNG',compress_level=9,optimize=False)
 r=receipt(source,pages,cells)
 b=json.loads(BINDINGS.read_text());old_assets=b['assets'].copy();old_resources=b['resources'].copy();old_packs=b['packs'].copy()
 for old,p in source.items():assert old_packs[old]=={k:p[k] for k in ('repository_path','sha256')}
 for c in cells:
  old={'pack':c['previous_pack'],'rect':c['previous_rect']};a,v=c['asset_id'],c['resource_id']
  assert b['assets'][a]==old and b['resources'][v]==dict(old,asset_id=a)
  ref={'pack':c['pack'],'rect':c['rect']};b['assets'][a]=ref;b['resources'][v]=dict(ref,asset_id=a)
 assert all(v==b['assets'][k] for k,v in old_assets.items() if v['pack'] not in source)
 assert all(v==b['resources'][k] for k,v in old_resources.items() if v['pack'] not in source)
 assert all(x['pack'] not in source for group in ('assets','resources') for x in b[group].values())
 for old in source:del b['packs'][old]
 for pack,p in r['target_packs'].items():assert pack not in b['packs'];b['packs'][pack]={k:p[k] for k in ('repository_path','sha256')}
 assert len(b['packs'])==len(old_packs)-2 and len(b['assets'])==len(old_assets) and len(b['resources'])==len(old_resources)
 budget_bytes(b);dump(BINDINGS,b)
 core=json.loads(CORE.read_text());old_paths={p['repository_path'] for p in source.values()}
 core['resource_icons']=[x for x in core['resource_icons'] if x['repository_path'] not in old_paths]
 for pack,p in r['target_packs'].items():core['resource_icons'].append(dict(repository_path=p['repository_path'],target='game/resource_icons/'+pack,runtime_path='res://game/resource_icons/'+pack,sha256=p['sha256'],bytes=p['bytes']))
 core['resource_icons'].sort(key=lambda x:x['target']);core['counts']['resource_icon_packs']=len(core['resource_icons']);core['counts']['resource_icon_bytes']=sum(x['bytes'] for x in core['resource_icons']);dump(CORE,core,True)
 archive=json.loads(ARCHIVE.read_text());prior={x['original_path']:x for x in archive['files']}
 for rel in old_paths:assert prior[rel]['active_export_dependency'];prior[rel]['active_export_dependency']=False
 for p in r['target_packs'].values():
  rel=p['repository_path'];assert rel not in prior
  archive['files'].append(dict(active_export_dependency=True,archive_relative_path='payload/'+rel,git_blob_sha1=subprocess.check_output(['git','hash-object',str(REPO/rel)],text=True).strip(),original_path=rel,selected_pack=False))
 archive['files'].sort(key=lambda x:x['original_path']);archive['counts']['tracked_asset_files']=len(archive['files']);archive['counts']['active_export_dependency_files']=sum(x['active_export_dependency'] for x in archive['files']);dump(ARCHIVE,archive,True)
 RECEIPT.write_text(json.dumps(r,ensure_ascii=False,indent=2)+'\n');check()

if __name__=='__main__':
 cli=argparse.ArgumentParser();cli.add_argument('--check',action='store_true');args=cli.parse_args()
 (check if args.check else build)()
