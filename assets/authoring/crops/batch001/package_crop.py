"""Stage local assets and visual QA. Parent merges exact latest registry; no remote writes."""
from pathlib import Path
from PIL import Image, ImageDraw
import hashlib,json,shutil,sys
root=Path(__file__).parent.resolve();p=Path(sys.argv[1]).resolve();out=root/'payload'
ids=[149,150,151,152,153,154,156,164,169,173];NAME='Crop_Field_Orchard_001';slug='crop_field_orchard_001'
for q in ['assets/blender/crops','assets/runtime/crops','assets/runtime/map_icons','assets/qa','assets/authoring/crops/batch001']:
 (out/q).mkdir(parents=True,exist_ok=True)
manifest=json.loads((p/'manifest_validated.json').read_text());assert len(manifest['records'])==10
def card(im,file,rect):
 a=Image.open(file).convert('RGBA');a.thumbnail((rect[2],rect[3]),Image.Resampling.LANCZOS);x=rect[0]+(rect[2]-a.width)//2;y=rect[1]+(rect[3]-a.height)//2;im.paste(a,(x,y),a)
def sheet(name,labels,sz,columns):
 w,h=sz;rows=(10+columns-1)//columns
 im=Image.new('RGB',(w*columns,(h+22)*rows*len(labels)),(57,69,69));d=ImageDraw.Draw(im)
 for j,label in enumerate(labels):
  for i,n in enumerate(ids):
   aid=f'CRP-{n:06}';x=i%columns*w;y=(j*rows+i//columns)*(h+22);card(im,p/(f'{aid}_{label}.png' if label=='MASTER' else f'{aid}_{label}_exported.png'),(x,y,w,h));d.text((x+4,y+h+3),f'{aid} {label}',fill='white')
 im.save(out/'assets/qa'/name,quality=90)
sheet(slug+'_contact.jpg',['MASTER','R0'],(300,300),5);sheet(slug+'_lods.jpg',['R1','R2'],(180,180),10);sheet(slug+'_states.jpg',['seedling','vegetative','flowering','stressed','harvested','dead'],(180,180),10)
small=Image.new('RGB',(900,112),(57,69,69));dd=ImageDraw.Draw(small)
for j,l in enumerate(['R0','R2']):
 for i,n in enumerate(ids):
  card(small,p/f'CRP-{n:06}_{l}_exported.png',(i*90+29,j*56,32,32));dd.text((i*90+13,j*56+33),f'{n:03} {l}',fill='white')
small.save(out/'assets/qa'/f'{slug}_projected_small.jpg',quality=95)
atlas=Image.new('RGBA',(640,256));rects={}
for i,n in enumerate(ids):
 aid=f'CRP-{n:06}';im=Image.open(p/f'{aid}_map.png').convert('RGBA');assert im.getchannel('A').getextrema()[0]==0 and im.getchannel('A').getextrema()[1]>0
 x,y=i%5*128,i//5*128;atlas.paste(im,(x,y));rects[aid]=[x,y,128,128]
atlas.save(out/'assets/runtime/map_icons'/f'{NAME}_map.png',optimize=True)
import csv
crosswalk=root.parent/'crop-audit/crop_visual_crosswalk.csv'
rows={r['crop_id']:r for r in csv.DictReader(crosswalk.open())}
for rec in manifest['records']:
 aid=rec['id'];row=rows[aid];assert row['visual_status']=='NEW_VISUAL_PENDING'
 rec['canonical_products_and_uses']=row['canonical_products_and_uses'];rec['canonical_previous_resource_ids']=row['canonical_previous_resource_ids'];rec['resource_reference']=None;rec['source_resource_status']='Pending canonical assignment; visual does not create resource IDs.'
 rec['map_icon_rect_px']=rects[aid];rec['visual_decision']=row['visual_decision']
manifest['verification']['editable_source']='100 meshes (10 masters, 90 runtime/state); one packed opaque atlas verified by actual reopen.'
manifest['verification']['visual_review']='Actual master and exported R0/R1/R2, seedling, vegetative, flowering, stressed, harvested, dead; 32px projected views reviewed.'
manifest['verification']['crop_identity']='Distinct elongated spelt ear; cylindrical pearl millet; digitated finger millet; dark short black gram pods; palmate lupin with violet racemes; long adzuki pods; four-winged bean pod; dark elongated zucchini; cultivated strawberry dense crown and larger fruit; woody climbing kiwi vine with brown oval fruit. Representative common-name forms, not calibrated yield or species statistics. Pearl millet row has erroneous woody-tree text; art follows cereal identity without editing source.'
for ext in ('glb','blend'):manifest['verification'][ext+'_sha256']=hashlib.sha256((p/f'{NAME}.{ext}').read_bytes()).hexdigest()
manifest['shared_visual_aliases']={}
(out/'assets/qa'/f'{slug}_manifest.json').write_text(json.dumps(manifest,indent=2,ensure_ascii=False)+'\n')
shutil.copyfile(p/f'{NAME}.blend',out/'assets/blender/crops'/f'{NAME}.blend');shutil.copyfile(p/f'{NAME}.glb',out/'assets/runtime/crops'/f'{NAME}.glb')
for f in ['build_crop.py','make_atlas.py','validate_crop.py','check_crop.gd','render_crop.py','package_crop.py','reproduce.sh']:
 shutil.copyfile(root/f,out/'assets/authoring/crops/batch001'/f)
lines=['','## Crop Batch 001: newly required distinct field and orchard morphology','','| Status | ID | Crop | R0 triangles | R1 | R2 | Visual distinctions |','|---|---|---|---:|---:|---:|---|']
for r in manifest['records']:
 g=r['game_ready'];lines.append(f"| ✅ | {r['id']} | {r['name']} | {g['R0']['triangles']} | {g['R1']['triangles']} | {g['R2']['triangles']} | {r['archetype']}; mature, seedling, vegetative, flowering, stressed, harvested, dead. |")
lines+=['', '171 crop profile records already reuse existing PLT assets; no duplicate plant meshes are counted. 10 newly verified CRP visuals in first batch. Separate crop harvest/use records retained and resource IDs pending. Existing PLT aliases retain only already-existing visual states; flowering/vegetative/stressed coverage remains future work for shared forms.', '',f'[Editable Blender source](../../assets/blender/crops/{NAME}.blend) · [Runtime GLB](../../assets/runtime/crops/{NAME}.glb) · [Actual master and R0 sheet](../../assets/qa/{slug}_contact.jpg) · [R1/R2 actual GLB sheet](../../assets/qa/{slug}_lods.jpg) · [Growth state sheet](../../assets/qa/{slug}_states.jpg) · [32px projection](../../assets/qa/{slug}_projected_small.jpg) · [Map atlas](../../assets/runtime/map_icons/{NAME}_map.png) · [Validation manifest](../../assets/qa/{slug}_manifest.json).','']
(root/'crop_status_append.md').write_text('\n'.join(lines))
(root/'integration.md').write_text("10 new canonical CRP primaries, IDs 149,150,151,152,153,154,156,164,169,173. Root sole remote writer. Add 10 to total verified unique assets, not to PLT-only plant count 271. Current crop coverage 171 shared +10 primaries, remaining 12 new CRP pending. 90 GLB runtime and state meshes, 10 icons, one opaque texture, no invented resource IDs. Merge payload plus crop_status_append.md, external crop-audit crosswalk and audit script. For these specific 10 change NEW_VISUAL_PENDING to VERIFIED_PRIMARY and add CRP primary ID (do not assign new PLT). Existing PLT shared aliases unchanged. No gameplay implementation or measured physical FPS.\n")
print('Staged',len(list(out.rglob('*'))),'entries',manifest['verification']['glb_sha256'])
