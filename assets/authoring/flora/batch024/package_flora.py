"""Stage local assets and visual QA. Parent merges exact latest registry; no remote writes."""
from pathlib import Path
from PIL import Image, ImageDraw
import hashlib,json,shutil,sys
root=Path(__file__).parent.resolve();p=Path(sys.argv[1]).resolve();out=root/'payload'
ids=[251,252,253,254,256,257,258,259,260,262];NAME='Energy_Aquatic_Flora_024';slug='energy_aquatic_flora_024'
for q in ['assets/blender/flora','assets/runtime/flora','assets/runtime/map_icons','assets/qa','assets/authoring/flora/batch024']:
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
allresources={251:['hay'],252:['biomass','habitat'],253:['biomass'],254:['oilseed (toxic; non-food)'],256:['carbon storage','fish nursery'],257:['algal biomass','marine habitat'],258:['managed culture biomass'],259:['aquatic habitat'],260:['fiber','invasive biomass'],262:['corms','leaves when prepared']}
for r in manifest['records']:
 n=int(r['id'].split('-')[1]);r['resource_references']=[];r['resource_names_pending']=allresources[n];r['resource_id_status']='Pending per canonical source; no ID invented. Habitat or carbon-storage services are not fabricated inventory items.'
 r['placement']='species-compatible cultivated plot/grassland' if n in (251,252,253,254) else 'sunlit marine substrate with suitable salinity and water depth; no water surface mesh' if n in (256,257) else 'managed aquatic culture surface layer, not terrestrial spawn; ecological model pending' if n==258 else 'appropriate aquatic freshwater water column or floating surface; no water-body mesh' if n in (259,260) else 'suitable wetland cultivation site; underground corm not included'
 if n==254:r['safety_note']='Toxic non-food oilseed from canonical catalog; visual only, no processing/consumption instruction.'
 if n==257:r['taxon_note']='Distinct giant Macrocystis-like forest-growth archetype with long stipes and paired buoyancy bulbs; prior PLT178 generic kelp has broad ribbons without this architecture. Exact taxon uncalibrated.'
 if n==258:r['taxon_note']='Cyanobacteria, not a plant. Only real-scale visible culture concentration film, no individual giant filaments, roots, flowers, tank or terrestrial placement. Source seedling label means young culture; harvested means depleted film, dead means stressed/dry residue.'
manifest['map_atlas']={'file':NAME+'_map.png','width':640,'height':256,'rects_pixels':rects,'source':'Actual R0 export round-trip renders; transparent background'}
manifest['verification']['source_reopen']='70 meshes (10 master, 60 runtime/state), two packed textures; verified by reopen check.'
manifest['verification']['visual_review']='Actual master and exported near/middle/far, juvenile, postharvest, dead and projected 32px views reviewed.'
manifest['verification']['plant_identity']='Ryegrass slender alternate flattened spikelets; switchgrass airy branched seed panicle; Miscanthus tall arching leaves and light feathery plume; Jatropha woody palmate shrub/capsules (non-food toxic oilseed); eelgrass submerged narrow ribbon blades; giant kelp tall branching stipes with buoyancy bulbs and lateral blades; Spirulina real-scale managed culture film, not plant/giant microbes; hornwort underwater forked whorls; floating water hyacinth swollen petioles and purple flower racemes; taro thick petioles and large peltate heart-shaped leaves. Representative common-name archetypes only, no calibrated taxa or simulation.'
for ext in ('glb','blend'):manifest['verification'][ext+'_sha256']=hashlib.sha256((p/f'{NAME}.{ext}').read_bytes()).hexdigest()
manifest['shared_visual_aliases']={
 'PLT-000255':{'alias_of':'PLT-000185','reason':'Duckweed is the same floating biomass patch visual as duckweed biomass.','resource_references':['duckweed_biomass'],'resource_names_pending':['aquatic biomass','animal feed where safe']},
 'PLT-000261':{'alias_of':'PLT-000183','reason':'Water chestnut wetland crop with edible corms shares existing water chestnut corm plant visual; Eleocharis-like common-name representative.','resource_references':['water_chestnut_corms'],'resource_names_pending':[]}
}
(out/'assets/qa'/f'{slug}_manifest.json').write_text(json.dumps(manifest,indent=2,ensure_ascii=False)+'\n')
shutil.copyfile(p/f'{NAME}.blend',out/'assets/blender/flora'/f'{NAME}.blend');shutil.copyfile(p/f'{NAME}.glb',out/'assets/runtime/flora'/f'{NAME}.glb')
for f in ['build_flora.py','make_atlas.py','validate_flora.py','check_flora.gd','render_exported_flora.py','package_flora.py','reproduce.sh']:
 shutil.copyfile(root/f,out/'assets/authoring/flora/batch024'/f)
lines=['','## Batch 024: energy crops and aquatic organisms','', '| Status | ID | Plant | R0 triangles | R1 | R2 | Visual distinctions |','|---|---|---|---:|---:|---:|---|']
for r in manifest['records']:
 g=r['game_ready'];lines.append(f"| ✅ | {r['id']} | {r['name']} | {g['R0']['triangles']} | {g['R1']['triangles']} | {g['R2']['triangles']} | {r['archetype']}; mature, juvenile, postharvest, dead. |")
lines+=['','Shared aliases (not new primaries): PLT255 Duckweed → PLT185 Duckweed biomass; PLT261 Water chestnut → PLT183 Water chestnut corms. Existing harvest IDs remain, new products pending. Giant kelp distinctly modeled as tall buoyancy-bulb-bearing forest stipes vs prior broad ribbon kelp. Cyanobacteria culture surface film only; no giant microbes.','',f'[Editable Blender source](../../assets/blender/flora/{NAME}.blend) · [Runtime GLB](../../assets/runtime/flora/{NAME}.glb) · [Actual master and R0 sheet](../../assets/qa/{slug}_contact.jpg) · [R1/R2 actual GLB sheet](../../assets/qa/{slug}_lods.jpg) · [Growth state sheet](../../assets/qa/{slug}_states.jpg) · [32px projection](../../assets/qa/{slug}_projected_small.jpg) · [Map atlas](../../assets/runtime/map_icons/{NAME}_map.png) · [Validation manifest](../../assets/qa/{slug}_manifest.json).','','Original grass panicles, toxic non-food Jatropha shrub, submerged eelgrass/giant kelp/hornwort, managed cyanobacteria surface concentration film, floating hyacinth and taro. Actual Godot 60 meshes, ten unique primary geometries, zero degenerates, editable 70 source meshes, two packed textures. Far geometry reduced with opaque grass/water-plant blades and seed/stipe anatomy, masked Miscanthus plumes and managed Spirulina film only (not camera-facing billboards), no ecology simulation or measured physical Android FPS.','']
(root/'flora_status_append.md').write_text('\n'.join(lines))
(root/'integration.md').write_text("""# Merge instructions (parent sole remote writer)
10 new primary assets PLT-000251,252,253,254,256,257,258,259,260,262. Two aliases PLT255→185 Duckweed and PLT261→183 Water chestnut. Merge payload under assets/. Refresh main before applying. Increase verified flora 230→240, named runtime/state 1380→1440, icons 230→240, combined total by ten; profile coverage through PLT262, twenty-two cumulative shared aliases. Checklist new status ✅, visual path assets/runtime/flora/Energy_Aquatic_Flora_024.glb, node PLT-######_R0. Alias status SHARED_VISUAL existing PLT185 and PLT183 paths/nodes. Existing canonical resource IDs duckweed_biomass and water_chestnut_corms; all new product IDs pending source. Keep Jatropha toxic non-food, no invented carbon/habitat inventory. Giant kelp distinct tall Macrocystis-like stipes/buoyancy bulbs, not previous generic broad ribbon kelp. Cyanobacteria culture real-scale surfaced biomass only, no individual giant microbe, no culture tank. Add links to assets and authoring, no game or measured physical FPS, parent sole remote writer, no registry overwrite here.
""")
print('Staged',len(list(out.rglob('*'))),'entries',manifest['verification']['glb_sha256'])
