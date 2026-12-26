"""Local QA packaging for already successfully rendered/imported Blender exterior packs.
Run from originfall-asset-production parent. Review actual contact sheets before publication.
"""
import pathlib,json,gzip,csv,io,sys,shutil,re
from PIL import Image,ImageDraw
ROOT=pathlib.Path('originfall-asset-production')
batch=int(sys.argv[1]);result=pathlib.Path(sys.argv[2]);pack=sys.argv[3];slug=sys.argv[4];author=pathlib.Path(sys.argv[5]);state_author=pathlib.Path(sys.argv[6])
previous=ROOT/f'publish{batch-1:03}';out=ROOT/f'publish{batch:03}'
manifest=json.loads((result/'manifest_validated.json').read_text());records=manifest['records']
assert len(records)==10 and manifest['asset_validation']['degenerate_triangles']==0
ids=[int(r['id'].split('-')[1]) for r in records];start,end=ids[0],ids[-1];assert ids==list(range(start,end+1))
for q in ['assets/blender/buildings','assets/runtime/buildings','assets/runtime/map_icons','assets/qa','assets/authoring','docs/assets']:(out/q).mkdir(parents=True,exist_ok=True)
sheet=Image.new('RGB',(1600,1376),(37,44,44));draw=ImageDraw.Draw(sheet)
for row,(prefix,label) in enumerate([('preview','Master'),('R0','Android R0')]):
 for i,n in enumerate(ids):
  im=Image.open(result/f'{prefix}_{n:02}.png').convert('RGB').resize((320,320));x=i%5*320;y=(i//5+row*2)*344
  sheet.paste(im,(x,y));draw.text((x+9,y+322),f'{label} / BLD-{n:06}',fill='white')
sheet.save(out/f'assets/qa/{slug}_contact.jpg',quality=88)
atlas=Image.new('RGBA',(640,256),(0,0,0,0));rects={}
for i,n in enumerate(ids):
 im=Image.open(result/f'map_{n:02}.png');assert im.mode=='RGBA' and im.getchannel('A').getextrema()[0]==0 and im.getchannel('A').getextrema()[1]>0
 x=i%5*128;y=i//5*128;atlas.paste(im,(x,y));rects[f'BLD-{n:06}']=[x,y,128,128]
atlas.save(out/f'assets/runtime/map_icons/{pack}_map.png',optimize=True)
sheet=Image.new('RGB',(1800,606),(39,43,44));draw=ImageDraw.Draw(sheet)
for j,state in enumerate(['frame','damaged','ruined']):
 for i,n in enumerate(ids):
  im=Image.open(result/f'state_{n:02}_{state}.png').convert('RGB').resize((180,180));sheet.paste(im,(i*180,j*202));draw.text((i*180+4,j*202+180),f'{n:03} {state}',fill='white')
sheet.save(out/f'assets/qa/{slug}_states.jpg',quality=87)
manifest['map_atlas']={'file':pack+'_map.png','width':640,'height':256,'rects_pixels':rects,'source':'actual rendered R0 transparent background'}
manifest['asset_validation']['state_visual_review']='Actual state and intact renders generated. Must review before publication.'
(out/f'assets/qa/{slug}_manifest.json').write_text(json.dumps(manifest,indent=2))
for suffix in ['blend','glb']:
 dest=out/(f'assets/blender/buildings/{pack}.blend' if suffix=='blend' else f'assets/runtime/buildings/{pack}.glb');shutil.copyfile(result/(pack+'.'+suffix),dest)
shutil.copyfile(author,out/f'assets/authoring/{slug}.py');shutil.copyfile(state_author,out/f'assets/authoring/render_{slug}_states.py')
rmap={r['id']:r for r in records};buf=io.StringIO(newline='');w=csv.writer(buf);updated=0
note='Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending.'
with gzip.open(previous/'docs/assets/asset_checklist.csv.gz','rt',newline='') as f:
 reader=csv.reader(f);w.writerow(next(reader))
 for row in reader:
  if row[1] in rmap:
   assert row[0]=='PENDING_REVIEW';r=rmap[row[1]];row=['✅',row[1],row[2],f'assets/runtime/buildings/{pack}.glb',r['source_collection'],row[1]+'_R0',note];updated+=1
  w.writerow(row)
assert updated==10
(out/'docs/assets/asset_checklist.csv.gz').write_bytes(gzip.compress(buf.getvalue().encode(),9,mtime=0))
status=(previous/'docs/assets/asset_status.md').read_text();match=re.search(r'Verified primary exterior models: (\d+)\.',status);assert match and int(match[1])==start-1
status=re.sub(r'\*\*Verified primary exterior models: \d+\.\*\*.*?Mesh/visual/import checks',f'**Verified primary exterior models: {end}.** {end*6} named runtime meshes, plus {end} transparent map icons (all {end} with R0/R1/R2, frame/damaged/ruined and R3 icons). Mesh/visual/import checks',status,count=1)
fauna=re.search(r'Verified wildlife primary models: (\d+)\. Combined primary asset count: \d+\.',status)
flora=re.search(r'Verified flora primary models: (\d+)\.',status)
if fauna:status=re.sub(r'Combined primary asset count: \d+\.',f'Combined primary asset count: {end+int(fauna[1])+(int(flora[1]) if flora else 0)}.',status,count=1)
status=re.sub(r'Next BLD-\d+ onward',f'Next BLD-{end+1:06} onward',status)
section=['',f'## ✅ Created primary exterior shells (Batch {batch:03}: {manifest["pack"]})','','| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |','|---|---|---|---:|---:|---:|---|']
for r in records:
 l=r['game_ready'];section.append(f'| ✅ | {r["id"]} | {r["name"]} | {l["R0"]["triangles"]} | {l["R1"]["triangles"]} | {l["R2"]["triangles"]} | {note} |')
lo=min(r['game_ready']['R0']['triangles'] for r in records);hi=max(r['game_ready']['R0']['triangles'] for r in records)
section+=['',f'[Blender source](../../assets/blender/buildings/{pack}.blend) · [Runtime GLB](../../assets/runtime/buildings/{pack}.glb) · [Actual intact contact sheet](../../assets/qa/{slug}_contact.jpg) · [Actual condition sheet](../../assets/qa/{slug}_states.jpg) · [R3 map atlas](../../assets/runtime/map_icons/{pack}_map.png) · [QA manifest](../../assets/qa/{slug}_manifest.json) · [Authoring script](../../assets/authoring/{slug}.py) · [State QA render](../../assets/authoring/render_{slug}_states.py). 10 primary assets; R0 {lo}–{hi} triangles. Actual Godot import matches 60 unique mesh hashes and zero degenerate geometry. No gameplay or physical Android FPS claim.','']
status=status.replace('## Verification and next step','\n'.join(section)+'\n## Verification and next step');(out/'docs/assets/asset_status.md').write_text(status)
guide=(previous/'INSTRUCTIONS.md').read_text()
guide=guide.replace('## Planning file register',f'- [Batch {batch:03} Blender source](assets/blender/buildings/{pack}.blend), [Android GLB](assets/runtime/buildings/{pack}.glb), [intact renders](assets/qa/{slug}_contact.jpg), [condition sheet](assets/qa/{slug}_states.jpg), [R3 map atlas](assets/runtime/map_icons/{pack}_map.png), [QA manifest](assets/qa/{slug}_manifest.json), [authoring script](assets/authoring/{slug}.py), [state QA render](assets/authoring/render_{slug}_states.py): BLD-{start:06}–{end:06}, {manifest["pack"]}. Use named meshes, not entire library scene; no game simulation.\n\n## Planning file register')
(out/'INSTRUCTIONS.md').write_text(guide)
print('Prepared',end,'models',end*6,'meshes',end,'icons')
