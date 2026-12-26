from pathlib import Path
import json,gzip,csv,io,shutil,re
from PIL import Image,ImageDraw
p=Path('batch051/result3');base=Path('publish680');o=Path('publish051');pack='Seed_Selection_Houses_051';slug='seed_selection_houses_051'
for f in ('assets/blender/buildings','assets/runtime/buildings','assets/runtime/map_icons','assets/qa','assets/authoring','docs/assets'):(o/f).mkdir(parents=True,exist_ok=True)
m=json.loads((p/'manifest_validated.json').read_text());records=m['records'];ids=[int(x['id'][4:]) for x in records];assert ids==list(range(501,511))
for r in records:
 g=r['game_ready'];assert g['R0']['triangles']<=2500 and g['R1']['triangles']<=800 and g['R2']['triangles']<=250
def sheet(path,prefixes,w,h,cols):
 rows=(len(ids)+cols-1)//cols;out=Image.new('RGB',(w*cols,(h+22)*rows*len(prefixes)),(39,46,47));d=ImageDraw.Draw(out)
 for j,(label,call) in enumerate(prefixes):
  for i,n in enumerate(ids):
   im=Image.open(p/call(n)).convert('RGB').resize((w,h));x=i%cols*w;y=(j*rows+i//cols)*(h+22);out.paste(im,(x,y));d.text((x+5,y+h+3),f'{n} {label}',fill='white')
 out.save(o/'assets/qa'/path,quality=88)
sheet(slug+'_contact.jpg',[('MASTER',lambda n:f'preview_{n:02}.png'),('R0',lambda n:f'R0_{n:02}.png')],320,320,5)
sheet(slug+'_states.jpg',[(t,lambda n,t=t:f'state_{n:02}_{t}.png') for t in ('frame','damaged','ruined')],180,180,10)
sheet(slug+'_lods.jpg',[(t,lambda n,t=t:f'state_{n:02}_{t}.png') for t in ('R1','R2')],180,180,10)
atlas=Image.new('RGBA',(640,256));rects={}
for i,n in enumerate(ids):
 im=Image.open(p/f'map_{n:02}.png');assert im.mode=='RGBA' and im.getchannel('A').getextrema()[0]==0 and im.getchannel('A').getextrema()[1]>0
 x,y=i%5*128,i//5*128;atlas.paste(im,(x,y));rects[f'BLD-{n:06}']=[x,y,128,128]
atlas.save(o/'assets/runtime/map_icons'/f'{pack}_map.png',optimize=True)
m['map_atlas']={'file':pack+'_map.png','width':640,'height':256,'rects_pixels':rects,'source':'actual rendered R0 transparent exterior'}
m['asset_validation']['state_visual_review']='Actual intact, condition and distance LOD renders reviewed.'
m['asset_validation']['reopen']=(Path('batch051/reopen3.log').read_text().splitlines()[0])
(o/'assets/qa'/f'{slug}_manifest.json').write_text(json.dumps(m,indent=2))
for suf,loc in [('blend','assets/blender/buildings'),('glb','assets/runtime/buildings')]:shutil.copyfile(p/f'{pack}.{suf}',o/loc/f'{pack}.{suf}')
for src,dst in [('build_seed_selection.py',slug+'.py'),('render_states.py','render_'+slug+'_states.py'),('render_lod.py','render_'+slug+'_lods.py'),('package.py','package_'+slug+'.py')]:shutil.copyfile(Path('batch051')/src,o/'assets/authoring'/dst)
rmap={r['id']:r for r in records};buf=io.StringIO(newline='');writer=csv.writer(buf);updated=0
note='Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending.'
with gzip.open(base/'docs/assets/asset_checklist.csv.gz','rt',newline='') as f:
 reader=csv.reader(f);writer.writerow(next(reader))
 for row in reader:
  if row[1] in rmap:
   assert row[0]=='PENDING_REVIEW';r=rmap[row[1]];row=['✅',row[1],row[2],f'assets/runtime/buildings/{pack}.glb',r['source_collection'],row[1]+'_R0',note];updated+=1
  writer.writerow(row)
assert updated==10
(o/'docs/assets/asset_checklist.csv.gz').write_bytes(gzip.compress(buf.getvalue().encode(),9,mtime=0))
status=(base/'docs/assets/asset_status.md').read_text();assert 'Verified primary exterior models: 500.' in status and 'Combined primary asset count: 680.' in status
status=status.replace('Verified primary exterior models: 500.** 3000 named runtime meshes, plus 500 transparent map icons (all 500','Verified primary exterior models: 510.** 3060 named runtime meshes, plus 510 transparent map icons (all 510').replace('Combined primary asset count: 680.','Combined primary asset count: 690.').replace('Next BLD-000501 onward','Next BLD-000511 onward')
section=['','## ✅ Created primary exterior shells (Batch 051: Crop seed selection houses)','','| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |','|---|---|---|---:|---:|---:|---|']
for r in records:
 g=r['game_ready'];section.append(f"| ✅ | {r['id']} | {r['name']} | {g['R0']['triangles']} | {g['R1']['triangles']} | {g['R2']['triangles']} | {note} |")
section+=['',f'[Blender source](../../assets/blender/buildings/{pack}.blend) · [Runtime GLB](../../assets/runtime/buildings/{pack}.glb) · [Actual intact sheet](../../assets/qa/{slug}_contact.jpg) · [Condition sheet](../../assets/qa/{slug}_states.jpg) · [Distance LOD sheet](../../assets/qa/{slug}_lods.jpg) · [R3 map atlas](../../assets/runtime/map_icons/{pack}_map.png) · [QA manifest](../../assets/qa/{slug}_manifest.json). 10 unique primary assets, 60 geometry fingerprints and actual Godot imports. No crop stock, breeding or game simulation, no physical device FPS claim.','']
assert '## Verification and next step' in status;status=status.replace('## Verification and next step','\n'.join(section)+'\n## Verification and next step');(o/'docs/assets/asset_status.md').write_text(status)
guide=(base/'INSTRUCTIONS.md').read_text()+f'\n- Batch 051 BLD-000501–000510 crop seed selection houses: [Blender](assets/blender/buildings/{pack}.blend), [GLB](assets/runtime/buildings/{pack}.glb), [intact](assets/qa/{slug}_contact.jpg), [conditions](assets/qa/{slug}_states.jpg), [distance LOD](assets/qa/{slug}_lods.jpg), [R3 atlas](assets/runtime/map_icons/{pack}_map.png), [QA](assets/qa/{slug}_manifest.json), authoring [geometry](assets/authoring/{slug}.py), [state](assets/authoring/render_{slug}_states.py), [LOD](assets/authoring/render_{slug}_lods.py), [packaging](assets/authoring/package_{slug}.py). Exterior visual proxies only, distinguish source-specific material/operational recipes during authorized game implementation. Named meshes, not entire library; no FPS claim.\n'
(o/'INSTRUCTIONS.md').write_text(guide)
print('Prepared actual 510 buildings, 690 primary total')
