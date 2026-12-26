"""Stage local assets and visual QA. Parent merges exact latest registry; no remote writes."""
from pathlib import Path
from PIL import Image, ImageDraw
import hashlib,json,shutil,sys
root=Path(__file__).parent.resolve();p=Path(sys.argv[1]).resolve();out=root/'payload'
ids=[175,176,178,179,180,181,182,183,184,185,188,191];NAME='Crop_Oilseed_Orchard_Forage_002';slug='crop_oilseed_orchard_forage_002'
for q in ['assets/blender/crops','assets/runtime/crops','assets/runtime/map_icons','assets/qa','assets/authoring/crops/batch002']:
 (out/q).mkdir(parents=True,exist_ok=True)
manifest=json.loads((p/'manifest_validated.json').read_text());assert len(manifest['records'])==12
def card(im,file,rect):
 a=Image.open(file).convert('RGBA');a.thumbnail((rect[2],rect[3]),Image.Resampling.LANCZOS);x=rect[0]+(rect[2]-a.width)//2;y=rect[1]+(rect[3]-a.height)//2;im.paste(a,(x,y),a)
def sheet(name,labels,sz,columns):
 w,h=sz;rows=(12+columns-1)//columns
 im=Image.new('RGB',(w*columns,(h+22)*rows*len(labels)),(57,69,69));d=ImageDraw.Draw(im)
 for j,label in enumerate(labels):
  for i,n in enumerate(ids):
   aid=f'CRP-{n:06}';x=i%columns*w;y=(j*rows+i//columns)*(h+22);card(im,p/(f'{aid}_{label}.png' if label=='MASTER' else f'{aid}_{label}_exported.png'),(x,y,w,h));d.text((x+4,y+h+3),f'{aid} {label}',fill='white')
 im.save(out/'assets/qa'/name,quality=90)
sheet(slug+'_contact.jpg',['MASTER','R0'],(300,300),6);sheet(slug+'_lods.jpg',['R1','R2'],(180,180),12);sheet(slug+'_states.jpg',['seedling','vegetative','flowering','stressed','harvested','dead'],(180,180),12)
small=Image.new('RGB',(1080,112),(57,69,69));dd=ImageDraw.Draw(small)
for j,l in enumerate(['R0','R2']):
 for i,n in enumerate(ids):
  card(small,p/f'CRP-{n:06}_{l}_exported.png',(i*90+29,j*56,32,32));dd.text((i*90+13,j*56+33),f'{n:03} {l}',fill='white')
small.save(out/'assets/qa'/f'{slug}_projected_small.jpg',quality=95)
atlas=Image.new('RGBA',(768,256));rects={}
for i,n in enumerate(ids):
 aid=f'CRP-{n:06}';im=Image.open(p/f'{aid}_map.png').convert('RGBA');assert im.getchannel('A').getextrema()[0]==0 and im.getchannel('A').getextrema()[1]>0
 x,y=i%6*128,i//6*128;atlas.paste(im,(x,y));rects[aid]=[x,y,128,128]
atlas.save(out/'assets/runtime/map_icons'/f'{NAME}_map.png',optimize=True)
import csv
crosswalk=root.parent/'crop-audit/crop_visual_crosswalk.csv'
rows={r['crop_id']:r for r in csv.DictReader(crosswalk.open())}
for rec in manifest['records']:
 aid=rec['id'];row=rows[aid];assert row['visual_status']=='NEW_VISUAL_PENDING'
 rec['canonical_products_and_uses']=row['canonical_products_and_uses'];rec['canonical_previous_resource_ids']=row['canonical_previous_resource_ids'];rec['resource_reference']=None;rec['source_resource_status']='Pending canonical assignment; visual does not create resource IDs.'
 rec['map_icon_rect_px']=rects[aid];rec['visual_decision']=row['visual_decision']
manifest['verification']['editable_source']='120 meshes (12 masters, 108 runtime/state); two packed opaque/cutout atlases verified by actual reopen.'
manifest['verification']['visual_review']='Actual master and exported R0/R1/R2, seedling, vegetative, flowering, stressed, harvested, dead; 32px projected views reviewed.'
manifest['verification']['crop_identity']='Distinct round low pistachio orchard crown with nut sprays; taller vase-shaped almond with narrow leaves; sunflower disc/ray head; waxy ripening rapeseed; erect sesame capsule stalks; safflower urn and ochre blossoms; giant palmate castor leaves/spiny fruit; oil palm fronds and dense red-orange bunches distinct from coconut/date; upright narrow mustard siliques; small niger daisy heads; tall broad Napier forage leaves; dense narrow vetiver tussock and fine panicles. Provisional representative art, not exact cultivar taxonomies or yield statistics.'
for ext in ('glb','blend'):manifest['verification'][ext+'_sha256']=hashlib.sha256((p/f'{NAME}.{ext}').read_bytes()).hexdigest()
manifest['shared_visual_aliases']={}
(out/'assets/qa'/f'{slug}_manifest.json').write_text(json.dumps(manifest,indent=2,ensure_ascii=False)+'\n')
shutil.copyfile(p/f'{NAME}.blend',out/'assets/blender/crops'/f'{NAME}.blend');shutil.copyfile(p/f'{NAME}.glb',out/'assets/runtime/crops'/f'{NAME}.glb')
for f in ['build_crop.py','make_atlas.py','validate_crop.py','check_crop.gd','render_crop.py','package_crop.py','reproduce.sh']:
 shutil.copyfile(root/f,out/'assets/authoring/crops/batch002'/f)
lines=['','## Crop Batch 002: distinct orchard, industrial oilseed and forage morphology','','| Status | ID | Crop | R0 triangles | R1 | R2 | Visual distinctions |','|---|---|---|---:|---:|---:|---|']
for r in manifest['records']:
 g=r['game_ready'];lines.append(f"| ✅ | {r['id']} | {r['name']} | {g['R0']['triangles']} | {g['R1']['triangles']} | {g['R2']['triangles']} | {r['archetype']}; mature, seedling, vegetative, flowering, stressed, harvested, dead. |")
lines+=['', '171 crop profile records already reuse existing PLT assets; no duplicate plant meshes are counted. 12 newly verified CRP visuals in second batch, 22 new unique CRP primaries total across batches 001–002. 193/193 crop profile visual links are represented (171 shared +22 primary). Separate crop harvest/use records retained and resource IDs pending. Existing PLT aliases retain only already-existing visual states; flowering/vegetative/stressed coverage remains future work for shared forms.', '',f'[Editable Blender source](../../assets/blender/crops/{NAME}.blend) · [Runtime GLB](../../assets/runtime/crops/{NAME}.glb) · [Actual master and R0 sheet](../../assets/qa/{slug}_contact.jpg) · [R1/R2 actual GLB sheet](../../assets/qa/{slug}_lods.jpg) · [Growth state sheet](../../assets/qa/{slug}_states.jpg) · [32px projection](../../assets/qa/{slug}_projected_small.jpg) · [Map atlas](../../assets/runtime/map_icons/{NAME}_map.png) · [Validation manifest](../../assets/qa/{slug}_manifest.json).','']
(root/'crop_status_append.md').write_text('\n'.join(lines))
(root/'integration.md').write_text("12 new canonical CRP primaries, IDs 175,176,178,179,180,181,182,183,184,185,188,191. Root sole remote writer. Add 12 to verified unique assets, do not increase PLT-only plant count 271. All 193 canonical CRP profiles visually linked when Crop001/Crop002 confirmed: 171 shared +22 new. 108 GLB runtime/state meshes, 12 icons, opaque and masked atlas, no invented resource IDs. Merge payload + status append; update only these 12 NEW_VISUAL_PENDING to VERIFIED_PRIMARY and exact CRP primary IDs. Shared art retains only existing PLT states; additional visual state coverage remains future work. No gameplay/no measured physical FPS.\n")
print('Staged',len(list(out.rglob('*'))),'entries',manifest['verification']['glb_sha256'])
