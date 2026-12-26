"""Package visually inspected exact source/runtime assets, after final import."""
import pathlib,json,gzip,csv,io,sys,shutil,re,collections,hashlib
from PIL import Image,ImageDraw
root=pathlib.Path('originfall-asset-production');pr=root/'publish045';out=root/'publish_flora013';raw=root/'flora013/result4';near=root/'flora013/final1';final=root/'flora013/final3'
names=range(122,132);slug='mediterranean_tropical_flora_013';pack='Mediterranean_Tropical_Flora_013'
manifest=json.loads((final/'manifest_validated.json').read_text());old=json.loads((near/'manifest_validated.json').read_text());assert len(manifest['records'])==10
assert all(r['game_ready'][t]==o['game_ready'][t] for r,o in zip(manifest['records'],old['records']) for t in ['R0','R1','seedling','harvested','dead'])
for q in ['assets/blender/flora','assets/runtime/flora','assets/runtime/map_icons','assets/qa','assets/authoring/flora/batch013','docs/assets']:(out/q).mkdir(parents=True,exist_ok=True)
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
manifest['verification']['plant_identity']='Common-name botanical archetypes: olive, date palm, banana, orange, lemon, lime, grapevine, pomegranate, orchard mango and pineapple. Cultivated mango differs from wild mango by source resource and trained canopy/fruiting visual. No exact cultivar or harvest simulation claim.'
manifest['verification']['glb_sha256']=hashlib.sha256((final/f'{pack}.glb').read_bytes()).hexdigest()
(out/'assets/qa'/f'{slug}_manifest.json').write_text(json.dumps(manifest,indent=2,ensure_ascii=False)+'\n')
shutil.copyfile(final/f'{pack}.blend',out/'assets/blender/flora'/f'{pack}.blend')
shutil.copyfile(final/f'{pack}.glb',out/'assets/runtime/flora'/f'{pack}.glb')
for f in (root/'flora013').glob('*.py'):
 if '_v' in f.stem and f.stem.split('_v')[-1].isdigit():continue
 shutil.copyfile(f,out/'assets/authoring/flora/batch013'/f.name)
shutil.copyfile(root/'flora013/check_flora.gd',out/'assets/authoring/flora/batch013/check_flora.gd')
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
status=(pr/'docs/assets/asset_status.md').read_text();assert 'Combined primary asset count: 577.' in status
status=status.replace('Combined primary asset count: 577.','Combined primary asset count: 587.').replace('Verified flora primary models: 120.** 720 named runtime botanical meshes and 120 map icons','Verified flora primary models: 130.** 780 named runtime botanical meshes and 130 map icons')
(out/'docs/assets/asset_status.md').write_text(status)
status=(root/'publish_flora012/docs/assets/flora_status.md').read_text()
print('FLORA HEAD', status.splitlines()[:6])
status=status.replace('Verified flora primaries: 120.', 'Verified flora primaries: 130.').replace('PLT-000001–000121 (one shared visual alias, 120 unique primaries)','PLT-000001–000131 (one shared visual alias, 130 unique primaries)')


lines=['','## Batch 013: Mediterranean and tropical crops','', '| Status | ID | Plant | R0 triangles | R1 | R2 | Visual distinctions |','|---|---|---|---:|---:|---:|---|']
for r in manifest['records']:
 g=r['game_ready'];lines.append(f"| ✅ | {r['id']} | {r['name']} | {g['R0']['triangles']} | {g['R1']['triangles']} | {g['R2']['triangles']} | {r['archetype']}; mature, seedling, fruitless, dead. |")
lines+=['',f'[Editable Blender source](../../assets/blender/flora/{pack}.blend) · [Runtime GLB](../../assets/runtime/flora/{pack}.glb) · [Actual master and R0 sheet](../../assets/qa/{slug}_contact.jpg) · [R1/R2 actual GLB sheet](../../assets/qa/{slug}_lods.jpg) · [State visuals](../../assets/qa/{slug}_states.jpg) · [32px projection](../../assets/qa/{slug}_projected_small.jpg) · [Map atlas](../../assets/runtime/map_icons/{pack}_map.png) · [Validation manifest](../../assets/qa/{slug}_manifest.json).','','Original crop forms: gnarled silver-leaved olive, tall pinnate date palm, broad banana with curved fruit clusters, distinct orange, lemon and compact lime, supported grapevine, lower multi-stem pomegranate, cultivated mango, fruiting pineapple rosette. R0 424–816, R1 148–274, six-triangle far. Horizontal far canopy plane adjusted to actual crown rather than trunk center; no measured device transition/FPS. Actual Godot 60 meshes, unique primary geometry, zero degens, editable 80 source meshes and three packed textures. Near and state geometry unchanged after actual far calibration. No ecological behavior, safety claim or measured physical Android FPS.','']
(out/'docs/assets/flora_status.md').write_text(status+'\n'.join(lines))
guide=(pr/'INSTRUCTIONS.md').read_text();guide += f'\n- Flora batch 013 PLT-000122–000131: [editable Blender](assets/blender/flora/{pack}.blend), [GLB](assets/runtime/flora/{pack}.glb), [actual master and R0](assets/qa/{slug}_contact.jpg), [R1/R2](assets/qa/{slug}_lods.jpg), [growth states](assets/qa/{slug}_states.jpg), [32px projection](assets/qa/{slug}_projected_small.jpg), [map atlas](assets/runtime/map_icons/{pack}_map.png), [manifest](assets/qa/{slug}_manifest.json); independent authoring, packaging, import and QA scripts under assets/authoring/flora/batch013. Original Mediterranean and tropical crops with species-specific foliage, tree/plant shapes and resource IDs. Cultivated mango references mango rather than earlier wild_mango. Use far only at tiny projected size, with canopy-height horizontal plane; fruitless and postharvest states are visual, not simulated. Resource-linked visual archetypes only. Resolve taxonomy, harvesting and ecology during authorized implementation. R2 only tiny projected size.\n'
(out/'INSTRUCTIONS.md').write_text(guide)
print('Ready candidate 587',manifest['verification']['glb_sha256'])
