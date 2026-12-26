"""Stage local payload for parent review; never writes remote."""
from pathlib import Path
from PIL import Image,ImageDraw
import json,hashlib,shutil,sys,csv
root=Path(__file__).parent.resolve();p=Path(sys.argv[1]).resolve();out=root/'payload';ids=[125,132,136,147];NAME='Food_Public_Service_004';slug='food_public_service_004'
for q in ('assets/blender/food','assets/runtime/food','assets/runtime/map_icons','assets/qa','assets/authoring/food/batch004'):(out/q).mkdir(parents=True,exist_ok=True)
m=json.loads((p/'manifest_validated.json').read_text());assert len(m['records'])==4
def card(canvas,file,x,y,w,h):
 im=Image.open(file).convert('RGBA');im.thumbnail((w,h),Image.Resampling.LANCZOS);canvas.paste(im,(x+(w-im.width)//2,y+(h-im.height)//2),im)
def sheet(name,labels,w,columns):
 rows=(len(ids)+columns-1)//columns;im=Image.new('RGB',(columns*w,(w+24)*rows*len(labels)),(57,69,69));d=ImageDraw.Draw(im)
 for j,l in enumerate(labels):
  for i,n in enumerate(ids):
   aid=f'FOD-{n:06}';x=i%columns*w;y=(j*rows+i//columns)*(w+24)
   f=p/(aid+'_'+l+('.png' if l=='MASTER' else '_exported.png'));card(im,f,x,y,w,w);d.text((x+4,y+w+3),f'{aid} {l}',fill='white')
 im.save(out/'assets/qa'/name,quality=92)
sheet(slug+'_contact.jpg',['MASTER','R0'],290,4);sheet(slug+'_lods.jpg',['R0','R1'],175,4);sheet(slug+'_reverse.jpg',['R0_reverse'],240,4)
small=Image.new('RGB',(360,112),(57,69,69));d=ImageDraw.Draw(small)
for j,l in enumerate(('R0','R1')):
 for i,n in enumerate(ids):
  card(small,p/f'FOD-{n:06}_{l}_exported.png',i*90+29,j*56,32,32);d.text((i*90+13,j*56+33),f'{n:03} {l}',fill='white')
small.save(out/'assets/qa'/f'{slug}_projected_small.jpg',quality=94)
atlas=Image.new('RGBA',(512,128));rects={}
for i,n in enumerate(ids):
 aid=f'FOD-{n:06}';im=Image.open(p/f'{aid}_icon.png').convert('RGBA');assert im.getchannel('A').getextrema()[0]==0 and im.getchannel('A').getextrema()[1]>0
 x,y=i*128,0;atlas.paste(im,(x,y));rects[aid]=[x,y,128,128]
atlas.save(out/'assets/runtime/map_icons'/f'{NAME}_map.png',optimize=True)
audit={r['profile_id']:r for r in csv.DictReader((root/'food_profile_visual_audit_004.csv').open())}
for r in m['records']:
 a=audit[r['id']];assert a['status']=='NEW_VISUAL_PENDING';r['canonical_function']=a['canonical_function'];r['canonical_asset_spec']=a['canonical_asset_spec'];r['resource_reference']=None;r['resource_note']='No new resource ID, recipe inventory or gameplay; canonical function only.';r['icon_rect_px']=rects[r['id']]
m['verification']['editable_source']='12 Blender meshes: 4 detailed masters, 8 runtime LODs, packed original 512×512 atlas verified by reopen.'
m['verification']['visual_review']='Actual masters, Blender roundtrip R0/R1, reverse-side R0 and 32px projected views visually reviewed; transparent map/inventory atlas 4 icons. R2 culled per FOD spec.'
for ext in ('glb','blend'):m['verification'][ext+'_sha256']=hashlib.sha256((p/f'{NAME}.{ext}').read_bytes()).hexdigest()
m['shared_visual_aliases']={k:a['existing_visual_id'] for k,a in audit.items() if a['status']=='SHARED_VISUAL'}
m['composite_existing_visuals']={k:a['existing_visual_id'] for k,a in audit.items() if a['status']=='EXISTING_HOST_OR_COMPOSITE'}
(out/'assets/qa'/f'{slug}_manifest.json').write_text(json.dumps(m,indent=2,ensure_ascii=False)+'\n')
for ext,folder in [('blend','assets/blender/food'),('glb','assets/runtime/food')]:shutil.copyfile(p/f'{NAME}.{ext}',out/folder/f'{NAME}.{ext}')
for f in ['build_food.py','make_atlas.py','validate_food.py','check_food.gd','render_food.py','package_food.py','reproduce.sh','food_profile_visual_audit_004.csv','README.md','audit_food.py']:shutil.copyfile(root/f,out/'assets/authoring/food/batch004'/f)
lines=['','## Food Batch 004: remaining public/service exterior objects','','| Status | ID | Object | R0 triangles | R1 | R2 | Visible distinction |','|---|---|---|---:|---:|---|---|']
for r in m['records']:
 g=r['game_ready'];lines.append(f"| ✅ | {r['id']} | {r['name']} | {g['R0']['triangles']} | {g['R1']['triangles']} | Culled | {r['description']} |")
lines+=['','Final 36 source profiles FOD115–150 reviewed: 4 new genuine outdoor/portable primaries, 5 existing composition candidates, 20 internal UI-only functions, 7 unresolved exterior hosts. FOD132 portable lever press distinct from previous screw press; pending industrial BLD4766–4770 family not completed by this prop. FOD136 first public drinking fountain visual reusable for compatible later MOB candidates (MOB1491–1500, 5181–5190), no regional/capacity counts yet. Solar thermal collector and closed cabinet visual only. Overall 150 source profiles audited across four packs: 34 original primaries, 26 shared art, 23 existing host/composition candidates, 48 indoor/UI-only, 19 unresolved hosts. Review completeness is not implementation or all host visual coverage.','',f'[Editable Blender source](../../assets/blender/food/{NAME}.blend) · [Runtime GLB](../../assets/runtime/food/{NAME}.glb) · [Actual master and R0 sheet](../../assets/qa/{slug}_contact.jpg) · [R0/R1 actual GLB sheet](../../assets/qa/{slug}_lods.jpg) · [Actual reverse side](../../assets/qa/{slug}_reverse.jpg) · [32px projection](../../assets/qa/{slug}_projected_small.jpg) · [Inventory/map atlas](../../assets/runtime/map_icons/{NAME}_map.png) · [Validation manifest](../../assets/qa/{slug}_manifest.json).','','Eight actual runtime meshes, four unique R0 geometry, zero degenerates; one packed 512×512 original opaque atlas (1 MiB nominal decoded RGBA, not measured device RAM). Canonical L2 no geometry. No gameplay or measured physical Android FPS.','']
(root/'food_status_append.md').write_text('\n'.join(lines))
(root/'integration.md').write_text("Food004: 4 new local-verified primary FOD IDs 125,132,136,147; 8 R0/R1 meshes, 4 icons; R2 no mesh. Adjacent audit CSV final 36 profiles: 4 new, 5 host/composite, 20 internal UI-only, 7 unresolved host. Complete consolidated FOD audit available in food_profile_visual_crosswalk_all.csv, and verified-overlay for all 34 originals. All 150 exact profiles reviewed, 34 genuine original primary art, 26 shared, 23 host/composite, 48 indoor/UI-only, 19 unresolved hosts; do not treat review as full visual or functional coverage. Parent sole remote writer, confirm main before counting 4 new. No game or resource IDs, measured physical FPS or actual thermal/potable process.\n")
print('FOOD_STAGED',len(list(out.rglob('*'))),m['verification']['glb_sha256'],m['verification']['blend_sha256'])
