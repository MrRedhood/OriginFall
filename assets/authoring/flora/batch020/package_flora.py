"""Stage local assets and visual QA. Parent merges exact latest registry; no remote writes."""
from pathlib import Path
from PIL import Image, ImageDraw
import hashlib,json,shutil,sys
root=Path(__file__).parent.resolve();p=Path(sys.argv[1]).resolve();out=root/'payload'
ids=[203,206,208,209,211,212,217,214,215,216];NAME='Tropical_Arid_Shrub_Flora_020';slug='tropical_arid_shrub_flora_020'
for q in ['assets/blender/flora','assets/runtime/flora','assets/runtime/map_icons','assets/qa','assets/authoring/flora/batch020']:
 (out/q).mkdir(parents=True,exist_ok=True)
manifest=json.loads((p/'manifest_validated.json').read_text());assert len(manifest['records'])==10
def card(im,file,rect):
 a=Image.open(file).convert('RGBA');a.thumbnail((rect[2],rect[3]),Image.Resampling.LANCZOS);x=rect[0]+(rect[2]-a.width)//2;y=rect[1]+(rect[3]-a.height)//2;im.paste(a,(x,y),a)
def sheet(name,labels,sz,columns):
 w,h=sz;rows=(10+columns-1)//columns
 im=Image.new('RGB',(w*columns,(h+22)*rows*len(labels)),(57,69,69));d=ImageDraw.Draw(im)
 for j,label in enumerate(labels):
  for i,n in enumerate(ids):
   aid=f'PLT-{n:06}';x=i%columns*w;y=(j*rows+i//columns)*(h+22);card(im,p/(f'{aid}_{label}.png' if label=='MASTER' else f'{aid}_{label}_exported.png'),(x,y,w,h));d.text((x+4,y+h+3),f'{aid} {label}',fill='white')
 im.save(out/'assets/qa'/name,quality=90)
sheet(slug+'_contact.jpg',['MASTER','R0'],(300,300),5);sheet(slug+'_lods.jpg',['R1','R2'],(180,180),10);sheet(slug+'_states.jpg',['seedling','harvested','dead'],(180,180),10)
small=Image.new('RGB',(900,112),(57,69,69));dd=ImageDraw.Draw(small)
for j,l in enumerate(['R0','R2']):
 for i,n in enumerate(ids):
  card(small,p/f'PLT-{n:06}_{l}_exported.png',(i*90+29,j*56,32,32));dd.text((i*90+13,j*56+33),f'{n:03} {l}',fill='white')
small.save(out/'assets/qa'/f'{slug}_projected_small.jpg',quality=95)
atlas=Image.new('RGBA',(640,256));rects={}
for i,n in enumerate(ids):
 aid=f'PLT-{n:06}';im=Image.open(p/f'{aid}_map.png').convert('RGBA');assert im.getchannel('A').getextrema()[0]==0 and im.getchannel('A').getextrema()[1]>0
 x,y=i%5*128,i//5*128;atlas.paste(im,(x,y));rects[aid]=[x,y,128,128]
atlas.save(out/'assets/runtime/map_icons'/f'{NAME}_map.png',optimize=True)
allresources={203:['edible leaves','seed oil'],206:['fruit','oil'],208:['fruit','latex'],209:['fruit'],211:['fruit','wildlife shelter'],212:['fiber','sap'],217:['nectar','habitat'],214:['seeds','habitat cover'],215:['browse','aromatic leaves'],216:['nectar','habitat']}
for r in manifest['records']:
 n=int(r['id'].split('-')[1]);r['resource_references']=[];r['resource_names_pending']=allresources[n];r['resource_id_status']='Pending per canonical source; no ID invented. Ecosystem services are not inventory items.'
 r['placement']='species-compatible warm tropical/subtropical site with adequate soil and water' if n in (203,206,208) else 'species-compatible xeric or seasonally dry habitat; dragon fruit is a climbing cactus requiring support or suitable habitat, not a desert-blanket spawn' if n in (209,211,212,214) else 'species-compatible steppe shrubland or acidic heath; exact climate and substrate pending calibration'
manifest['map_atlas']={'file':NAME+'_map.png','width':640,'height':256,'rects_pixels':rects,'source':'Actual R0 export round-trip renders; transparent background'}
manifest['verification']['source_reopen']='70 meshes (10 master, 60 runtime/state), two packed textures; verified by reopen check.'
manifest['verification']['visual_review']='Actual master and exported near/middle/far, juvenile, postharvest, dead and projected 32px views reviewed.'
manifest['verification']['plant_identity']='Moringa delicate compound leaflets and slender pods; avocado darker broad leathery canopy with green pear-form fruit; papaya scarred unbranched stem, lobed palm-like crown and trunk fruit; dragon fruit pendant triangular ribbed cactus stems and magenta fruit; saguaro tall ribbed column and elbow arms; agave blue-gray thick lance rosette; gorse thorny evergreen sprouts and yellow legume flowers; creosote paired waxy leaflets and yellow flowers; sagebrush silvery lobed sprigs; heather low pink-purple bell flower stems. Representative common-name archetypes, not calibrated taxa or simulation.'
for ext in ('glb','blend'):manifest['verification'][ext+'_sha256']=hashlib.sha256((p/f'{NAME}.{ext}').read_bytes()).hexdigest()
manifest['shared_visual_aliases']={
 'PLT-000204':{'alias_of':'PLT-000021','reason':'Breadfruit tree and breadfruit harvested fruit refer to the same living plant visual.','resource_references':['breadfruit'],'resource_names_pending':['timber']},
 'PLT-000205':{'alias_of':'PLT-000022','reason':'Jackfruit tree and jackfruit harvested fruit share existing plant visual.','resource_references':['jackfruit'],'resource_names_pending':['wood']},
 'PLT-000207':{'alias_of':'PLT-000023','reason':'Guava tree and guava harvested fruit share existing plant visual.','resource_references':['guava'],'resource_names_pending':['leaves']},
 'PLT-000210':{'alias_of':'PLT-000025','reason':'Prickly pear cactus and fruit harvest share existing cactus visual.','resource_references':['prickly_pear_fruit'],'resource_names_pending':['pads']},
 'PLT-000213':{'alias_of':'PLT-000065','reason':'Aloe vera and aloe leaf harvest refer to existing fleshy aloe rosette visual.','resource_references':['aloe_leaf'],'resource_names_pending':['leaf gel']}
}
(out/'assets/qa'/f'{slug}_manifest.json').write_text(json.dumps(manifest,indent=2,ensure_ascii=False)+'\n')
shutil.copyfile(p/f'{NAME}.blend',out/'assets/blender/flora'/f'{NAME}.blend');shutil.copyfile(p/f'{NAME}.glb',out/'assets/runtime/flora'/f'{NAME}.glb')
for f in ['build_flora.py','make_atlas.py','validate_flora.py','check_flora.gd','render_exported_flora.py','package_flora.py','reproduce.sh']:
 shutil.copyfile(root/f,out/'assets/authoring/flora/batch020'/f)
lines=['','## Batch 019: tropical trees, arid succulents and shrubs','', '| Status | ID | Plant | R0 triangles | R1 | R2 | Visual distinctions |','|---|---|---|---:|---:|---:|---|']
for r in manifest['records']:
 g=r['game_ready'];lines.append(f"| ✅ | {r['id']} | {r['name']} | {g['R0']['triangles']} | {g['R1']['triangles']} | {g['R2']['triangles']} | {r['archetype']}; mature, juvenile, postharvest, dead. |")
lines+=['','Shared visuals (not new primaries): PLT204 Breadfruit tree → PLT021, PLT205 Jackfruit tree → PLT022, PLT207 Guava tree → PLT023, PLT210 Prickly pear cactus → PLT025; PLT213 Aloe vera → PLT065. Existing harvest IDs remain separate; new output IDs remain pending.','',f'[Editable Blender source](../../assets/blender/flora/{NAME}.blend) · [Runtime GLB](../../assets/runtime/flora/{NAME}.glb) · [Actual master and R0 sheet](../../assets/qa/{slug}_contact.jpg) · [R1/R2 actual GLB sheet](../../assets/qa/{slug}_lods.jpg) · [Growth state sheet](../../assets/qa/{slug}_states.jpg) · [32px projection](../../assets/qa/{slug}_projected_small.jpg) · [Map atlas](../../assets/runtime/map_icons/{NAME}_map.png) · [Validation manifest](../../assets/qa/{slug}_manifest.json).','','Original tropical woody plants, papaya, climbing and columnar cacti, thick succulent rosettes, dryland shrubs and heath plants with distinct exterior forms. Actual Godot 60 meshes, ten unique primary geometries, zero degenerates, editable 70 source meshes, two packed textures. Far geometry reduced with species-specific masked world-space tree/shrub foliage, closed cactus and succulent geometry (not camera-facing billboards), no ecology simulation or measured physical Android FPS.','']
(root/'flora_status_append.md').write_text('\n'.join(lines))
(root/'integration.md').write_text("""# Merge instructions (parent sole remote writer)
10 new primary assets PLT-000203,206,208,209,211,212,214,215,216,217. Five aliases (not new primaries) PLT204→021 breadfruit, PLT205→022 jackfruit, PLT207→023 guava, PLT210→025 prickly pear, PLT213→065 aloe. Merge payload under assets/. Refresh main before applying. Increase verified flora 190→200, named runtime/state 1140→1200, icons 190→200, combined total by ten; profile coverage through PLT217, seventeen cumulative shared aliases. Use flora_status_append.md exact rows. Checklist new status ✅, visual path assets/runtime/flora/Tropical_Arid_Shrub_Flora_020.glb, node PLT-######_R0. Alias status SHARED_VISUAL and existing visual identifiers/paths for PLT021/022/023/025/065. Canonical existing harvest IDs breadfruit, jackfruit, guava, prickly_pear_fruit, aloe_leaf; additional resource IDs pending. Do not invent any IDs. Add links to all asset and authoring paths. Common-name taxa uncalibrated, no gameplay, no physical FPS. Parent sole remote writer; no registry overwrite here.
""")
print('Staged',len(list(out.rglob('*'))),'entries',manifest['verification']['glb_sha256'])
