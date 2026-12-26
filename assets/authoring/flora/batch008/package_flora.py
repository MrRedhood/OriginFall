"""Package visually inspected exact source/runtime assets, after final import."""
import pathlib,json,gzip,csv,io,sys,shutil,re,collections,hashlib
from PIL import Image,ImageDraw
root=pathlib.Path('originfall-asset-production');pr=root/'publish037';out=root/'publish_flora008';raw=root/'flora008/result2';near=root/'flora008/final2';final=root/'flora008/final3'
names=range(72,82);slug='cereal_field_flora_008';pack='Cereal_Field_Flora_008'
manifest=json.loads((final/'manifest_validated.json').read_text());old=json.loads((near/'manifest_validated.json').read_text());assert len(manifest['records'])==10
assert all(r['game_ready'][t]==o['game_ready'][t] for r,o in zip(manifest['records'],old['records']) for t in ['R0','R1','seedling','harvested','dead'])
for q in ['assets/blender/flora','assets/runtime/flora','assets/runtime/map_icons','assets/qa','assets/authoring/flora/batch008','docs/assets']:(out/q).mkdir(parents=True,exist_ok=True)
def card(im,file,rect):
 a=Image.open(file).convert('RGBA');a.thumbnail((rect[2],rect[3]),Image.Resampling.LANCZOS);x=rect[0]+(rect[2]-a.width)//2;y=rect[1]+(rect[3]-a.height)//2;im.paste(a,(x,y),a)
def sheet(path,labels,sz,columns,which):
 w,h=sz
 rows=(10+columns-1)//columns
 im=Image.new('RGB',(w*columns,(h+22)*rows*len(labels)),(57,69,69));d=ImageDraw.Draw(im)
 for j,label in enumerate(labels):
  for i,n in enumerate(names):
   aid=f'PLT-{n:06}';x=(i%columns)*w;y=(j*rows+i//columns)*(h+22);card(im,which(aid,label),(x,y,w,h))
   d.text((x+4,y+h+3),f'{aid} {label}',fill='white')
 im.save(out/'assets/qa'/path,quality=90)
def actual(aid,label):return (final if label=='R2' else near)/f'{aid}_{label}_exported.png'
sheet(slug+'_contact.jpg',['MASTER','R0'],(300,300),5,lambda a,l:(raw/f'{a}_{l}.png') if l=='MASTER' else actual(a,l))
sheet(slug+'_lods.jpg',['R1','R2'],(180,180),10,actual)
sheet(slug+'_states.jpg',['seedling','harvested','dead'],(180,180),10,actual)

small=Image.new('RGB',(900,112),(57,69,69));dd=ImageDraw.Draw(small)
for j,l in enumerate(['R0','R2']):
 for i,n in enumerate(names):
  card(small,actual(f'PLT-{n:06}',l),(i*90+29,j*56,32,32));dd.text((i*90+13,j*56+33),f'{n:03} {l}',fill='white')
small.save(out/'assets/qa'/f'{slug}_projected_small.jpg',quality=95)
atlas=Image.new('RGBA',(640,256));rects={}
for i,n in enumerate(names):
 aid=f'PLT-{n:06}';im=Image.open(near/f'{aid}_map.png').convert('RGBA');assert im.getchannel('A').getextrema()[0]==0 and im.getchannel('A').getextrema()[1]>0
 x,y=i%5*128,i//5*128;atlas.paste(im,(x,y));rects[aid]=[x,y,128,128]
atlas.save(out/'assets/runtime/map_icons'/f'{pack}_map.png',optimize=True)
manifest['map_atlas']={'file':pack+'_map.png','width':640,'height':256,'rects_pixels':rects,'source':'Actual R0 export round-trip render with transparent background'}
manifest['verification']['near_state_preservation']='All 50 nonfar mesh, UV and Godot material counts exactly identical to tested first export; opaque and leaf atlases byte-identical after far calibration.'
manifest['verification']['source_reopen']='80 meshes, 10 master, 10 non-exported R2 reference, three packed textures.'
manifest['verification']['visual_review']='Actual master, near, middle, far, fruitless, seedling, dead and projected 32px views reviewed.'
manifest['verification']['plant_identity']='Common-name botanical archetypes: barley, rye, oats, rice, millet, sorghum, maize, quinoa, buckwheat and teff. Distinct seedheads, loose and drooping panicles, broad leaves, corn cobs and flowers; no claim of exact cultivar taxonomy or simulated harvesting.'
manifest['verification']['glb_sha256']=hashlib.sha256((final/f'{pack}.glb').read_bytes()).hexdigest()
(out/'assets/qa'/f'{slug}_manifest.json').write_text(json.dumps(manifest,indent=2,ensure_ascii=False)+'\n')
shutil.copyfile(final/f'{pack}.blend',out/'assets/blender/flora'/f'{pack}.blend')
shutil.copyfile(final/f'{pack}.glb',out/'assets/runtime/flora'/f'{pack}.glb')
for f in (root/'flora008').glob('*.py'):
 if f.name.endswith('_v1.py'):continue
 shutil.copyfile(f,out/'assets/authoring/flora/batch008'/f.name)
shutil.copyfile(root/'flora008/check_flora.gd',out/'assets/authoring/flora/batch008/check_flora.gd')
rmap={r['id']:r for r in manifest['records']};bio=io.StringIO(newline='');w=csv.writer(bio);updated=0
note='Mature visual asset tested with R0/R1, actual masked far R2 and R3 icon plus seedling/fruitless/dead visuals. No ecology simulation or physical FPS test.'
with gzip.open(pr/'docs/assets/asset_checklist.csv.gz','rt',newline='') as f:
 reader=csv.reader(f);w.writerow(next(reader))
 for row in reader:
  if row[1] in rmap:
   assert row[0]=='PENDING_REVIEW';a=rmap[row[1]];row=['✅',row[1],row[2],f'assets/runtime/flora/{pack}.glb',row[1]+' '+a['name'],row[1]+'_R0',note];updated+=1
  w.writerow(row)
assert updated==10
(out/'docs/assets/asset_checklist.csv.gz').write_bytes(gzip.compress(bio.getvalue().encode(),9,mtime=0))
status=(pr/'docs/assets/asset_status.md').read_text();assert 'Combined primary asset count: 443.' in status
status=status.replace('Combined primary asset count: 443.','Combined primary asset count: 453.').replace('Verified flora primary models: 70.** 420 named runtime botanical meshes and 70 map icons','Verified flora primary models: 80.** 480 named runtime botanical meshes and 80 map icons')
(out/'docs/assets/asset_status.md').write_text(status)
status=(root/'publish_flora007/docs/assets/flora_status.md').read_text()
print('FLORA HEAD', status.splitlines()[:6])
status=status.replace('Verified flora primaries: 70.', 'Verified flora primaries: 80.').replace('PLT-000001–000071 (one shared visual alias, 70 unique primaries)','PLT-000001–000081 (one shared visual alias, 80 unique primaries)')


lines=['','## Batch 008: Cereal and field crop species','', '| Status | ID | Plant | R0 triangles | R1 | R2 | Visual distinctions |','|---|---|---|---:|---:|---:|---|']
for r in manifest['records']:
 g=r['game_ready'];lines.append(f"| ✅ | {r['id']} | {r['name']} | {g['R0']['triangles']} | {g['R1']['triangles']} | {g['R2']['triangles']} | {r['archetype']}; mature, seedling, fruitless, dead. |")
lines+=['',f'[Editable Blender source](../../assets/blender/flora/{pack}.blend) · [Runtime GLB](../../assets/runtime/flora/{pack}.glb) · [Actual master and R0 sheet](../../assets/qa/{slug}_contact.jpg) · [R1/R2 actual GLB sheet](../../assets/qa/{slug}_lods.jpg) · [State visuals](../../assets/qa/{slug}_states.jpg) · [32px projection](../../assets/qa/{slug}_projected_small.jpg) · [Map atlas](../../assets/runtime/map_icons/{pack}_map.png) · [Validation manifest](../../assets/qa/{slug}_manifest.json).','','Original botanical field crop forms: elongated barley and rye heads, branched oat and teff panicles, drooping rice, compact millet head, dense red-brown sorghum cluster, maize cob and tassel, quinoa and white buckwheat flowers. R0 284–744, R1 64–228, far six triangles. Actual Godot 60 meshes, unique primary geometry, zero degens, editable 80 source meshes and three packed textures. Near and state geometry unchanged after actual far calibration. No ecological behavior, safety claim or measured physical Android FPS.','']
(out/'docs/assets/flora_status.md').write_text(status+'\n'.join(lines))
guide=(pr/'INSTRUCTIONS.md').read_text();guide += f'\n- Flora batch 008 PLT-000072–000081: [editable Blender](assets/blender/flora/{pack}.blend), [GLB](assets/runtime/flora/{pack}.glb), [actual master and R0](assets/qa/{slug}_contact.jpg), [R1/R2](assets/qa/{slug}_lods.jpg), [growth states](assets/qa/{slug}_states.jpg), [32px projection](assets/qa/{slug}_projected_small.jpg), [map atlas](assets/runtime/map_icons/{pack}_map.png), [manifest](assets/qa/{slug}_manifest.json); independent authoring, packaging, import and QA scripts under assets/authoring/flora/batch008. Original cereal/field crop forms and biologically meaningful grains, seed-bearing stems and leaf architecture; resource-linked visual archetypes only. Resolve taxonomy, harvesting and ecology during authorized implementation. R2 only tiny projected size.\n'
(out/'INSTRUCTIONS.md').write_text(guide)
print('Ready candidate 453',manifest['verification']['glb_sha256'])
