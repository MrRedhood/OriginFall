"""Stage local assets and visual QA. Parent merges exact latest registry; no remote writes."""
from pathlib import Path
from PIL import Image, ImageDraw
import hashlib,json,shutil,sys
root=Path(__file__).parent.resolve();p=Path(sys.argv[1]).resolve();out=root/'payload'
ids=[181,182,183,185,186,187,188,189,190,192];NAME='Aquatic_Woodland_Flora_018';slug='aquatic_woodland_flora_018'
for q in ['assets/blender/flora','assets/runtime/flora','assets/runtime/map_icons','assets/qa','assets/authoring/flora/batch018']:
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
allresources={181:['sea_lettuce'],182:['sargassum'],183:['water_chestnut_corms'],185:['duckweed_biomass'],186:['azolla_biomass'],187:['marsh_mallow_roots'],188:['marsh_marigold_seeds'],189:['pickerelweed_seeds'],190:[],192:[]}
for r in manifest['records']:
 n=int(r['id'].split('-')[1]);r['resource_references']=allresources[n];r['placement']='marine substrate or floating algae habitat as taxon requires' if n in (181,182) else 'freshwater surface biomass patch, not giant individual; no water mesh integrated' if n in (185,186) else 'appropriate woodland site' if n in (190,192) else 'suitable wetland substrate; no universal placement'
 if n==190:r['resource_names_pending']=['gum arabic','timber','browse']
 if n==192:r['resource_names_pending']=['timber','aromatic foliage']
 if n in (190,192):r['resource_id_status']='Pending per source; no ID invented.'
 if n==183:r['taxon_note']='Eleocharis-like corm crop visual, not Trapa floating water caltrop; exact taxon pending.'
manifest['map_atlas']={'file':NAME+'_map.png','width':640,'height':256,'rects_pixels':rects,'source':'Actual R0 export round-trip renders; transparent background'}
manifest['verification']['source_reopen']='70 meshes (10 master, 60 runtime/state), two packed textures; verified by reopen check.'
manifest['verification']['visual_review']='Actual master and exported near/middle/far, juvenile, postharvest, dead and projected 32px views reviewed.'
manifest['verification']['plant_identity']='Sea lettuce broad green ruffled lamina, Sargassum branching golden-brown blades with air bladders, water chestnut cylindrical culms, duckweed small elliptic fronds, Azolla tiny lobed fern mats at submeter patch scale, tall marsh mallow with pale pink blooms, low rounded marsh marigold with yellow flowers, pickerelweed sagittate leaves and blue-violet raceme, umbrella Acacia and pale high-trunk Eucalyptus. Representative common-name shapes, not exact botanical taxa or simulation.'
for ext in ('glb','blend'):manifest['verification'][ext+'_sha256']=hashlib.sha256((p/f'{NAME}.{ext}').read_bytes()).hexdigest()
manifest['shared_visual_aliases']={'PLT-000184':{'alias_of':'PLT-000048','reason':'Watercress harvest leaves share existing watercress living plant visual; no additional primary count.','resource_references':['watercress_leaves']},'PLT-000191':{'alias_of':'PLT-000017','reason':'Baobab tree shares existing baobab fruit tree visual; no additional primary count.','resource_references':[],'resource_names_pending':['fruit','leaves','bark fiber'],'resource_id_status':'Pending source registry mapping; no fabricated IDs.'}}
(out/'assets/qa'/f'{slug}_manifest.json').write_text(json.dumps(manifest,indent=2,ensure_ascii=False)+'\n')
shutil.copyfile(p/f'{NAME}.blend',out/'assets/blender/flora'/f'{NAME}.blend');shutil.copyfile(p/f'{NAME}.glb',out/'assets/runtime/flora'/f'{NAME}.glb')
for f in ['build_flora.py','make_atlas.py','validate_flora.py','check_flora.gd','render_exported_flora.py','package_flora.py','reproduce.sh']:
 shutil.copyfile(root/f,out/'assets/authoring/flora/batch018'/f)
lines=['','## Batch 018: aquatic biomass, wetland herbs and woodland trees','', '| Status | ID | Plant | R0 triangles | R1 | R2 | Visual distinctions |','|---|---|---|---:|---:|---:|---|']
for r in manifest['records']:
 g=r['game_ready'];lines.append(f"| ✅ | {r['id']} | {r['name']} | {g['R0']['triangles']} | {g['R1']['triangles']} | {g['R2']['triangles']} | {r['archetype']}; mature, juvenile, postharvest, dead. |")
lines+=['','Shared visuals (not new primary assets): PLT-000184 Watercress leaves → PLT-000048 Watercress; PLT-000191 Baobab tree → PLT-000017 Baobab fruit. Existing harvest IDs stay separate; new baobab/acacia/eucalyptus resource IDs remain pending.','',f'[Editable Blender source](../../assets/blender/flora/{NAME}.blend) · [Runtime GLB](../../assets/runtime/flora/{NAME}.glb) · [Actual master and R0 sheet](../../assets/qa/{slug}_contact.jpg) · [R1/R2 actual GLB sheet](../../assets/qa/{slug}_lods.jpg) · [Growth state sheet](../../assets/qa/{slug}_states.jpg) · [32px projection](../../assets/qa/{slug}_projected_small.jpg) · [Map atlas](../../assets/runtime/map_icons/{NAME}_map.png) · [Validation manifest](../../assets/qa/{slug}_manifest.json).','','Original sea lettuce and Sargassum macroalgae, water chestnut culms, submeter duckweed and Azolla patches, three distinct flowering wetland herbs, umbrella Acacia and pale-trunk Eucalyptus. Actual Godot 60 meshes, unique primary geometry, zero degenerates, editable 70 source meshes, two packed textures. Far geometry with masked tree foliage and flat Azolla micro-frond patches (not camera-facing billboards), no ecology simulation or measured physical Android FPS.','']
(root/'flora_status_append.md').write_text('\n'.join(lines))
(root/'integration.md').write_text('''# Merge instructions (parent sole remote writer)
10 new verified primary assets PLT-000181,182,183,185,186,187,188,189,190,192. PLT-000184 shared alias to PLT-000048, PLT-000191 shared alias to PLT-000017; no new primaries for aliases. Merge payload files under assets/. Refresh latest current main before applying. Increase verified flora 170→180, flora runtime 1020→1080, icons 170→180, combined total by ten. Source profiles coverage 000001–000192, twelve shared aliases (previous ten + watercress/baobab). Use flora_status_append.md for exact per-ID rows. Checklist new rows status ✅, path assets/runtime/flora/Aquatic_Woodland_Flora_018.glb, name and named node PLT-######_R0. Alias status SHARED_VISUAL and copy existing PLT-000048 and PLT-000017 visual identifiers; separate inventory resources. New Acacia/Eucalyptus/Baobab resource-ID mappings remain pending in source and must not be invented. Add instruction links for all asset and authoring paths, common-name taxa uncalibrated, submeter aquatic patch placement deferred, R2 low geometry and masked foliage, no measured FPS. Actual checked outputs; no registry files overwritten here.
''')
print('Staged',len(list(out.rglob('*'))),'entries',manifest['verification']['glb_sha256'])
