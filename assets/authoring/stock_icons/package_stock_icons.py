"""Pack exact rendered stock meshes into four alpha-safe compact atlases."""
import json,pathlib,hashlib,collections,sys
from PIL import Image,ImageDraw
B=pathlib.Path(sys.argv[1]).resolve() if len(sys.argv)>1 else pathlib.Path(__file__).resolve().parent
A=json.loads((B/'audit.json').read_text());E={r['asset_id']:r for r in json.loads((B/'render_evidence.json').read_text())}
OUT=B/'delivery';OUT.mkdir(exist_ok=True)
def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
def dump(path,obj):
 f=OUT/path;f.parent.mkdir(exist_ok=True,parents=True);f.write_text(json.dumps(obj,indent=2,ensure_ascii=False)+'\n');return f
def write_png(path,img):
 f=OUT/path;f.parent.mkdir(exist_ok=True,parents=True);img.save(f,optimize=True);return f
def write_jpg(path,img):
 f=OUT/path;f.parent.mkdir(exist_ok=True,parents=True);img.save(f,quality=85,optimize=True);return f
def copy(path,src):
 f=OUT/path;f.parent.mkdir(exist_ok=True,parents=True);f.write_bytes(src.read_bytes());return f
groups=collections.defaultdict(list)
for r in A['rows']:groups[r['atlas_group']].append(r)
icons={'schema':1,'packs':{},'assets':{},'resources':{}}
proof=[];hashes=set()
for g,rows in sorted(groups.items()):
 rows.sort(key=lambda x:x['resource_id'])
 cols=8;nr=(len(rows)+cols-1)//cols
 atlas=Image.new('RGBA',(cols*128,nr*128),(0,0,0,0))
 contact=Image.new('RGB',(cols*144,nr*160),(40,49,47));draw=ImageDraw.Draw(contact)
 for i,r in enumerate(rows):
  aid=r['asset_id'];rid=r['resource_id'];e=E[aid];assert e['mesh']==r['mesh'] and e['triangles']>0
  imfile=B/'renders'/(aid+'.png');assert sha(imfile)==e['png_sha256']
  im=Image.open(imfile).convert('RGBA')
  al=im.getchannel('A');bbox=al.point(lambda x:255 if x>10 else 0).getbbox();assert bbox and al.getextrema()[0]==0
  crop=im.crop(bbox);crop.thumbnail((112,112),Image.Resampling.LANCZOS)
  # Genuine rendered icon, no silhouette drawing or generated stand-in.
  # Keep an 8 px alpha guard and centre based on visible object bounds.
  tile=Image.new('RGBA',(128,128),(0,0,0,0));tile.alpha_composite(crop,((128-crop.width)//2,(128-crop.height)//2))
  pix=hashlib.sha256(tile.tobytes()).hexdigest()
  assert pix not in hashes,(aid,'duplicate icon pixels');hashes.add(pix)
  alpha=tile.getchannel('A');opaque=sum(n for v,n in enumerate(alpha.histogram()) if v>128);assert opaque>200,(aid,opaque)
  x=i%cols*128;y=i//cols*128;atlas.alpha_composite(tile,(x,y))
  cx=i%cols*144;cy=i//cols*160;contact.paste(tile,(cx+8,cy),tile)
  draw.text((cx+3,cy+128),aid,fill=(245,247,234))
  draw.text((cx+3,cy+143),r['canonical_name'][:23],fill=(210,220,208))
  nm='existing_stock_'+g+'_icons.png'
  binding={'pack':nm,'rect':[x,y,128,128],'asset_id':aid}
  assert aid not in icons['assets'] and rid not in icons['resources']
  icons['assets'][aid]=binding;icons['resources'][rid]=binding.copy()
  proof.append({**{k:v for k,v in r.items() if k!='local_path'},'render':e,'icon_pixel_sha256':pix,'opaque_pixels':opaque,'binding':binding})
 nm='existing_stock_'+g+'_icons.png';repo='assets/icons/stock/'+nm
 f=write_png(repo,atlas);copy('world_generation/game/resource_icons/'+nm,f)
 icons['packs'][nm]={'repository_path':repo,'sha256':sha(f)}
 write_jpg('assets/qa/existing_stock_'+g+'_contact.jpg',contact)
 print(g,len(rows),atlas.size,f.stat().st_size)
assert len(icons['assets'])==len(icons['resources'])==172 and len(icons['packs'])==4
dump('integration/stock_icon_additions.json',icons)
manifest={'schema':1,'source':'Exact current PRS/PFS resource_id profile mappings and independently Git-verified existing nonbuilding visual index pack map. No primary assets, resource types, stock grants, or behavior changes.','packs':{p:{k:v for k,v in row.items() if k not in ['local_path','nodes']} for p,row in A['packs'].items()},'rows':proof,'new_atlases':4,'new_resources':172,'new_asset_icons':172,'new_primary_assets':0,'alpha_margin_px':8,'tile_px':128,'budget_note':'Compressed PNG byte budget and existing two-atlas LRU; physical Android memory/FPS unmeasured.'}
dump('assets/qa/existing_stock_icon_expansion_manifest.json',manifest)
print('PACKAGED',len(proof),'distinct actual stock images')
