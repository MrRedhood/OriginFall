"""Package visually inspected exact source/runtime assets, after final import."""
import pathlib,json,gzip,csv,io,sys,shutil,re,collections,hashlib
from PIL import Image,ImageDraw
root=pathlib.Path('originfall-asset-production');pr=root/'publish048';out=root/'publish_flora015';raw=root/'flora015/result3';near=root/'flora015/final1';final=root/'flora015/final2'
names=[142,143,144,147,149,150,151,154,155,156];slug='fiber_woodland_flora_015';pack='Fiber_Woodland_Flora_015'
manifest=json.loads((final/'manifest_validated.json').read_text());old=json.loads((near/'manifest_validated.json').read_text());assert len(manifest['records'])==10
assert all(r['game_ready'][t]==o['game_ready'][t] for r,o in zip(manifest['records'],old['records']) for t in ['R0','R1','seedling','harvested','dead'])
for q in ['assets/blender/flora','assets/runtime/flora','assets/runtime/map_icons','assets/qa','assets/authoring/flora/batch015','docs/assets']:(out/q).mkdir(parents=True,exist_ok=True)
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
manifest['verification']['near_state_preservation']='All 50 nonfar mesh and UV records byte-identical by decoded attribute hashes across final exports and Godot checks; atlas far foliage calibration compared against actual prior R0.'
manifest['verification']['source_reopen']='80 meshes, 10 master, 10 non-exported R2 reference, three packed textures.'
manifest['verification']['visual_review']='Actual master, near, middle, far, fruitless, seedling, dead and projected 32px views reviewed.'
manifest['verification']['plant_identity']='Common-name botanical archetypes: ramie broad leaf, kenaf palmate flower, abaca slender pseudostems, birch pale bark, maple rounded crown, ash branching crown, elm vase, poplar column, Scots-like pine crown distinct from the earlier stone-pine visual, and conical spruce. Exact canonical resource IDs. Taxonomy/harvest calibration pending.'
manifest['verification']['glb_sha256']=hashlib.sha256((final/f'{pack}.glb').read_bytes()).hexdigest()
(out/'assets/qa'/f'{slug}_manifest.json').write_text(json.dumps(manifest,indent=2,ensure_ascii=False)+'\n')
shutil.copyfile(final/f'{pack}.blend',out/'assets/blender/flora'/f'{pack}.blend')
shutil.copyfile(final/f'{pack}.glb',out/'assets/runtime/flora'/f'{pack}.glb')
for f in (root/'flora015').glob('*.py'):
 if '_v' in f.stem and f.stem.split('_v')[-1].isdigit():continue
 shutil.copyfile(f,out/'assets/authoring/flora/batch015'/f.name)
shutil.copyfile(root/'flora013/check_flora.gd',out/'assets/authoring/flora/batch015/check_flora.gd')
rmap={r['id']:r for r in manifest['records']};bio=io.StringIO(newline='');w=csv.writer(bio);updated=0
note='Mature visual asset tested with R0/R1, actual masked far R2 and R3 icon plus seedling/fruitless/dead visuals. No ecology simulation or physical FPS test.'
aliases={'PLT-000145':'PLT-000026','PLT-000146':'PLT-000026','PLT-000148':'PLT-000028','PLT-000152':'PLT-000055','PLT-000153':'PLT-000027'}
with gzip.open(pr/'docs/assets/asset_checklist.csv.gz','rt',newline='') as f:
 rows=list(csv.reader(f))
existing={row[1]:row for row in rows[1:]}
w.writerow(rows[0]);alias_count=0
for row in rows[1:]:
 if row[1] in rmap:
  assert row[0]=='PENDING_REVIEW';a=rmap[row[1]];row=['✅',row[1],row[2],f'assets/runtime/flora/{pack}.glb',row[1]+' '+a['name'],row[1]+'_R0',note];updated+=1
 elif row[1] in aliases:
  assert row[0]=='PENDING_REVIEW';ref=existing[aliases[row[1]]];assert ref[0]=='✅'
  row=['SHARED_VISUAL',row[1],row[2],ref[3],ref[4],ref[5],'Shared mature tree visual with '+ref[1]+'; separate inventory/harvest resource, no new biological primary. Exact species and yields pending.'];alias_count+=1
 w.writerow(row)
assert updated==10 and alias_count==5
(out/'docs/assets/asset_checklist.csv.gz').write_bytes(gzip.compress(bio.getvalue().encode(),9,mtime=0))
status=(pr/'docs/assets/asset_status.md').read_text();assert 'Combined primary asset count: 628.' in status
status=status.replace('Combined primary asset count: 628.','Combined primary asset count: 638.').replace('Verified flora primary models: 140.** 840 named runtime botanical meshes and 140 map icons','Verified flora primary models: 150.** 900 named runtime botanical meshes and 150 map icons')
(out/'docs/assets/asset_status.md').write_text(status)
status=(root/'publish_flora014/docs/assets/flora_status.md').read_text()
print('FLORA HEAD', status.splitlines()[:6])
status=status.replace('Verified flora primaries: 140.', 'Verified flora primaries: 150.').replace('PLT-000001–000141 (one shared visual alias, 140 unique primaries)','PLT-000001–000156 (six shared visual aliases, 150 unique primaries)')


lines=['','## Batch 015: fiber crops and woodland timber species','', '| Status | ID | Plant | R0 triangles | R1 | R2 | Visual distinctions |','|---|---|---|---:|---:|---:|---|']
for r in manifest['records']:
 g=r['game_ready'];lines.append(f"| ✅ | {r['id']} | {r['name']} | {g['R0']['triangles']} | {g['R1']['triangles']} | {g['R2']['triangles']} | {r['archetype']}; mature, seedling, fruitless, dead. |")
lines+=['','Shared visuals (not new primary assets): PLT-000145 Oak and PLT-000146 Acorn cup → PLT-000026 Acorn; PLT-000148 Beech → PLT-000028 Beechnut; PLT-000152 Willow → PLT-000055 Willow bark; PLT-000153 Hazel → PLT-000027 Hazelnut. Existing harvest IDs remain separate.','',f'[Editable Blender source](../../assets/blender/flora/{pack}.blend) · [Runtime GLB](../../assets/runtime/flora/{pack}.glb) · [Actual master and R0 sheet](../../assets/qa/{slug}_contact.jpg) · [R1/R2 actual GLB sheet](../../assets/qa/{slug}_lods.jpg) · [State visuals](../../assets/qa/{slug}_states.jpg) · [32px projection](../../assets/qa/{slug}_projected_small.jpg) · [Map atlas](../../assets/runtime/map_icons/{pack}_map.png) · [Validation manifest](../../assets/qa/{slug}_manifest.json).','','Original fiber crop and woodland timber tree forms. R0 340–886, R1 62–292, six-triangle masked far. Actual Godot 60 meshes, unique primary geometry, zero degens, editable 80 source meshes and three packed textures. No ecological behavior or measured physical Android FPS.','']
(out/'docs/assets/flora_status.md').write_text(status+'\n'.join(lines))
guide=(pr/'INSTRUCTIONS.md').read_text();guide += f'\n- Flora batch 015 PLT-000142–000156 (ten unique, five aliases): [editable Blender](assets/blender/flora/{pack}.blend), [GLB](assets/runtime/flora/{pack}.glb), [actual master and R0](assets/qa/{slug}_contact.jpg), [R1/R2](assets/qa/{slug}_lods.jpg), [growth states](assets/qa/{slug}_states.jpg), [32px projection](assets/qa/{slug}_projected_small.jpg), [map atlas](assets/runtime/map_icons/{pack}_map.png), [manifest](assets/qa/{slug}_manifest.json); independent authoring, packaging, import and QA scripts under assets/authoring/flora/batch015. Original fiber crop and woodland tree silhouettes, bark, foliage and canonical resource IDs. Oak/acorn cup, beech, willow and hazel profiles share already verified trees, not new primaries. Pine timber uses a Scots-like tall crown distinct from stone pine; representative species identity subject to taxonomy calibration. Use far only at tiny projected size, with canopy-height horizontal plane; fruitless and postharvest states are visual, not simulated. Resource-linked visual archetypes only. Resolve taxonomy, harvesting and ecology during authorized implementation. R2 only tiny projected size.\n'
(out/'INSTRUCTIONS.md').write_text(guide)
print('Ready candidate 638',manifest['verification']['glb_sha256'])
