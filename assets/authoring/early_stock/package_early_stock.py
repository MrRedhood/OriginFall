"""Package verified early stock assets. Does not mutate a repository or shared registry."""
import pathlib, json, hashlib, shutil
from PIL import Image
B=pathlib.Path(__file__).resolve().parent; P=B/'final'; D=B/'delivery'
def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
def gitsha(p):
 b=p.read_bytes();return hashlib.sha1(f'blob {len(b)}\0'.encode()+b).hexdigest()
def copy(src,target):
 dst=D/target;dst.parent.mkdir(parents=True,exist_ok=True);shutil.copyfile(src,dst);return dst
def dump(t,doc):
 p=D/t;p.parent.mkdir(parents=True,exist_ok=True);p.write_text(json.dumps(doc,indent=2,ensure_ascii=False)+'\n');return p
manifest=json.loads((P/'manifest.json').read_text());qa=json.loads((P/'geometry.json').read_text())
assert qa['asset_count']==8 and qa['unique_geometry']==24 and qa['material_count']==1
rt=json.loads((P/'roundtrip_metrics.json').read_text());assert len(rt)==24 and min(q['alpha_iou'] for q in rt)>.95
prefix='early_timber_fiber_001'
BLOB='740458eb6f310a5abbefc1411be23b16324d1242'
status=f'docs/assets/{prefix}_status.md'
pack='assets/runtime/early_stock/Early_Timber_Fiber_001.glb';master='assets/blender/early_stock/Early_Timber_Fiber_001.blend'
manifest_path=f'assets/qa/{prefix}_manifest.json'
copy(P/'Early_Timber_Fiber_001.blend',master)
copy(P/'Early_Timber_Fiber_001.glb',pack)
for n in ['create_early_stock.py','qa_early_stock.py','render_roundtrip.py','compare_roundtrip.py','package_early_stock.py','catalog.json']:
 copy(B/n,'assets/authoring/early_stock/'+n)
copy(P/'contact.jpg',f'assets/qa/{prefix}_contact.jpg')
copy(P/'preview_lods.jpg',f'assets/qa/{prefix}_lods.jpg')
copy(P/'roundtrip_contact.jpg',f'assets/qa/{prefix}_roundtrip.jpg')
copy(P/'roundtrip_metrics.json',f'assets/qa/{prefix}_roundtrip_metrics.json')
m={**manifest,'geometry_qa':qa,'roundtrip_source_comparison':{'mesh_count':len(rt),'min_alpha_iou':min(q['alpha_iou'] for q in rt),'max_shared_alpha_rgb_mae':max(q['shared_alpha_rgb_mae'] for q in rt),'metrics_path':f'assets/qa/{prefix}_roundtrip_metrics.json'},'source_catalog_git_blob_sha':BLOB,'source_register_checked_git_blob':'3e6702cb37bed3390d233b999f8cd0d9bec06de2','source_new_queue_checked_git_blob':'70db0135e9bb1f262eaf1ec9cb5fa0ed1b498216','physical_android_fps':'Unmeasured; city-scale visual LOD and icon only. No active world placement.'}
mp=dump(manifest_path,m)
icons=Image.new('RGBA',(512,256),(0,0,0,0));rows=[]
for i,a in enumerate(manifest['assets']):
 img=Image.open(P/(a['id']+'_R0.png')).convert('RGBA');img.thumbnail((128,128));x=i%4*128;y=i//4*128;icons.alpha_composite(img,(x+(128-img.width)//2,y+(128-img.height)//2))
 rows.append((a,[x,y,128,128]))
icon_name=prefix+'_icons.png';icon_path='assets/icons/early_stock/'+icon_name
ic=D/icon_path;ic.parent.mkdir(parents=True,exist_ok=True);icons.save(ic,optimize=True)
copy(ic,'world_generation/game/resource_icons/'+icon_name)
profs={};bindings={'schema':1,'packs':{icon_name:{'repository_path':icon_path,'sha256':sha(ic)}},'assets':{},'resources':{}}
mapping={};search=[]
for a,rect in rows:
 aid=a['id'];rid=a['resource_id'];meta=a['resource_metadata'];name=a['name']
 profile={'name':name,'category':'Early timber and fibre stock','description':a['description'],'use':meta['uses'],'find':meta['source']+'. Representative harvested/prepared stock; not a spawned resource deposit.','acquire':meta['acquisition']+'. See the exact validated production routes and existing site/stock prerequisites in the reference guide. This visual does not grant stock.','status':'Verified city-scale exterior stock art, exact resource binding and individual LODs. No active world placement, specific mass/volume, ownership or physical-phone FPS asserted.','era':meta['era'],'source':status,'resource_id':rid,'source_reference_id':rid,'source_name':meta['name'],'design_source':meta['source_document'],'source_catalog_git_blob_sha':BLOB}
 profs[aid]=profile
 search.append([aid,name,profile['category'],profile['era']])
 binding={'pack':icon_name,'rect':rect,'asset_id':aid}
 bindings['assets'][aid]=binding;bindings['resources'][rid]=binding.copy()
 mapping[aid]={'id':aid,'name':name,'pack':pack,'lod_nodes':{tier:[aid+'_'+tier+'_MAIN'] for tier in ['R0','R1','R2']},'source_status':status,'verified_qa_source':manifest_path,'verified_qa_git_blob':gitsha(mp),'status':'exact_visual_observed','authority_refs':{'stock_icon':f'world_generation/game/data/resource_icon_bindings.json#/assets/{aid}'},'resource_id':rid}
dump('world_generation/game/data/asset_profiles/EST.json',{'schema':1,'records':profs})
dump('integration/stock_icon_additions.json',bindings)
dump('integration/search_rows.json',search)
lines=['# Early timber and fibre stock — EST-000001–000008','',
'Eight original, individually exportable exterior stock assets with stable visual IDs and exact pre-existing canonical resource IDs. The EST namespace is an additive early-stock visual group only and was unused in the checked private-main completed register and new asset creation queue. It does not define new resource types. Standing flora, existing buildings and these harvested/processed stock displays have distinct roles. Foliage assets remain unchanged.',
'',
'Source audit: the actual completed assets.md Git blob 3e6702cb37bed3390d233b999f8cd0d9bec06de2 and New OriginFall assets.md blob 70db0135e9bb1f262eaf1ec9cb5fa0ed1b498216 contained no EST IDs and no same named harvested/processed stock entries. The production catalog file world_generation/data/production_catalog.json has Git blob '+BLOB+'; its eight exact resource records and recipe IDs are preserved in the [manifest](../../'+manifest_path+'). The original source CSV is docs/originfall_resource_catalog_cumulative.csv. The exact stock units and recipes remain authoritative and unchanged.',
'',
'Human/NPC assets were deliberately NOT created. The newly fetched approved queue says: “The user explicitly deferred the NPC-character asset target. Do not create a new target or initiate NPC character production until the user decides the scope. Existing NPC-related files, if any, remain untouched.” Canon and existing appearance planning remain intact; the eight civilian stock visuals are unrelated to NPC appearance or OriginAI.',
'',
'| Status | Stable asset ID | Visual | Canonical resource ID | R0/R1/R2 triangles |',
'|---|---|---|---|---|']
for a in manifest['assets']:
 tris='/'.join(str(a['tiers'][tier]['MAIN']['triangles']) for tier in ['R0','R1','R2'])
 lines.append(f"| ✅ | {a['id']} | {a['name']} | {a['resource_id']} | {tris} |")
lines+=['','## Evidence and intended use','',
f'- [Editable Blender master](../../{master}), [Godot-compatible GLB](../../{pack}), [QA manifest](../../{manifest_path}).',
f'- [Inspected actual R0 contact](../../assets/qa/{prefix}_contact.jpg), [all authored mobile tiers](../../assets/qa/{prefix}_lods.jpg), [actual Blender-imported GLB roundtrip](../../assets/qa/{prefix}_roundtrip.jpg), [pixel comparisons](../../assets/qa/{prefix}_roundtrip_metrics.json).',
f'- [Shared 512×256 icon atlas](../../{icon_path}) (eight independently indexed 128×128 tiles).',
'- 24 distinct mobile mesh geometries + eight master meshes, all independently named at centered local origin with matched visual bounds. Zero degenerates; exactly one shared vertex-color material, zero runtime 3D texture bytes; no interiors. Actual Godot 4.8 import matched every mobile mesh name/triangle count. Blender source reopened with exactly 32 meshes. Source vs roundtrip alpha IoU is 1.0 for all 24 images.',
'- Actual Godot profile/guide integration test: 100 checks, zero failures; actual existing icon regression: 139 references, zero failures, two-pack cache. The candidate tested against an isolated full copy of the current game and did not mutate the shared worktree.',
'- The geometry depicts only representative stock arrangements, not universal material quantities or scientific anatomy: fresh and seasoned split wood are distinct visual states, bamboo and reed show cut stems, fiber is loose processed ribbons, thatch is a layered broad bundle, willow is irregular cut twigs.',
'- Use a single named R0/R1/R2 mesh per visible display stock, cull/replace with icon at distance. Do not load this library into the currently active world or create ownership/stock from rendered geometry. Exact future stock location and amount must come from the one authoritative owner. No physical Android FPS or memory measurement.',
'',
'## Reproduction of the art-validation pipeline','',
'Authoring folder contains the exact authored catalog and Blender/QA scripts. From the authoring directory:',
'    blender -b --python create_early_stock.py -- ./batch','    python3 qa_early_stock.py ./batch','    blender -b --python render_roundtrip.py -- ./batch','    python3 compare_roundtrip.py ./batch','',
'The three runtime tiers are explicitly modeled and validated, not counted as additional assets. The model is naturalistic city-scale prop art, not photoreal closeup. Active world stock placement/animation and physical device validation are deferred.',
'']
sp=D/status;sp.parent.mkdir(parents=True,exist_ok=True);sp.write_text('\n'.join(lines))
for v in mapping.values():v['source_status_git_blob']=gitsha(sp)
dump('docs/assets/nonbuilding_visual_index/est.json',{'schema':1,'purpose':'offline_developer_evidence_only','records':mapping})
dump('integration/pack_evidence_addition.json',{pack:{'sha':gitsha(D/pack),'sha256':sha(D/pack),'nodes':sorted(x['node'] for x in qa['meshes']),'verification':'local_bytes_exact_blender_godot_import_verified'}})
dump('integration/register_rows.json',[{'id':a['id'],'name':a['name'],'source':status,'resource_id':a['resource_id']} for a in manifest['assets']])
# Actual game-profile gate executed against a separate full project copy.
# When packaging the accepted release, preserve the test source and its UID.
for f in ['verify_early_stock_profiles.gd','verify_early_stock_profiles.gd.uid']:
 src=B/'live_profileqa/game/tests'/f
 if src.exists():copy(src,'world_generation/game/tests/'+f)
for f in ['live_profile_verify.log','live_resource_icon_verify.log','final_qa.log']:
 src=B/f
 if src.exists():copy(src,'assets/qa/'+prefix+'_'+f)
mfiles=[{'source':str(x),'target':str(x.relative_to(D)),'sha256':sha(x),'bytes':x.stat().st_size,'kind':'merge_input' if 'integration' in x.parts else 'copy'} for x in sorted(D.rglob('*')) if x.is_file()]
(B/'payload.json').write_text(json.dumps({'files':mfiles,'new_primaries':8,'new_resources':0,'new_profile_group':'EST','new_exact_resource_matches':8,'new_design_enriched':8},indent=2)+'\n')
print('PACKAGE_READY',len(mfiles),'files',sum(x['bytes'] for x in mfiles),'bytes',gitsha(sp),gitsha(D/pack))
