import json,hashlib,pathlib
from PIL import Image,ImageDraw
B=pathlib.Path(__file__).parent.resolve();p=B/'corrected'
manifest=json.load(open(p/'manifest.json'));qa=json.load(open(p/'geometry.json'));files={}
def attach(repo,local):
 local=pathlib.Path(local).resolve();assert local.is_file()
 assert local.stat().st_size<11_500_000,local
 files[repo]=str(local)
def sha(p):return hashlib.sha256(pathlib.Path(p).read_bytes()).hexdigest()
w=h=190;sheet=Image.new('RGB',(w*6,(h+28)*8),(27,33,36));draw=ImageDraw.Draw(sheet);render_checks=[]
for i,a in enumerate(manifest['assets']):
 masks=[]
 for j,tier in enumerate(['R0','R1','R2']):
  im=Image.open(p/(a['id']+'_'+tier+'_lod.png')).convert('RGBA');alpha=im.getchannel('A')
  assert alpha.getextrema()[0]==0 and alpha.getextrema()[1]>0
  masks.append(set(k for k,x in enumerate(alpha.getdata()) if x>127))
  im.thumbnail((w,h));xx=(i%2)*3*w+j*w;yy=(i//2)*(h+28);sheet.paste(im,(xx,yy),im)
  draw.text((xx+6,yy+h),f'{a["id"]} {tier}',fill=(226,232,231))
  draw.text((xx+6,yy+h+13),a['name'][:25] if j==0 else f'{a["tiers"][tier]["MAIN"]["triangles"]} tri',fill=(182,192,192))
 ious=[len(masks[j]&masks[0])/len(masks[j]|masks[0]) for j in [1,2]]
 assert min(ious)>.74,(a['id'],ious)
 render_checks.append({'id':a['id'],'R1_mask_iou_vs_R0':ious[0],'R2_mask_iou_vs_R0':ious[1],'all_3_reopened_renders_nonempty':True})
sheet.save(p/'lod_contact.jpg',quality=86,optimize=True)
(p/'lod_render_checks.json').write_text(json.dumps({'actual_renders':45,'checks':render_checks,'min_R1_iou':min(x['R1_mask_iou_vs_R0'] for x in render_checks),'min_R2_iou':min(x['R2_mask_iou_vs_R0'] for x in render_checks)},indent=2)+'\n')
atlas=Image.new('RGBA',(640,384));positions={}
for i,a in enumerate(manifest['assets']):
 x=(i%5)*128;y=(i//5)*128;icon=Image.open(p/(a['id']+'_icon.png')).convert('RGBA');assert icon.size==(128,128)
 atlas.paste(icon,(x,y));positions[a['id']]={'x':x,'y':y,'w':128,'h':128}
atlas_name='civilian_utility_appliances_001_icons.png';atlas.save(p/atlas_name,optimize=True)
(p/'icons.json').write_text(json.dumps({'atlas_px':[640,384],'assets':positions},indent=2)+'\n')
atlas_repo=f'assets/icons/advanced/{atlas_name}';prefix='civilian_utility_appliances_001';status=f'docs/assets/{prefix}_status.md'
profiles={};rows=[]
for a in manifest['assets']:
 id=a['id'];group=id.split('-')[0];category='Household infrastructure exterior' if group=='HUT' else 'Food preparation equipment'
 profiles[id]={'name':a['name'],'category':category,'description':a['design_description'],'use':a['use'],'find':'Civilian retail/delivery stock or an appropriate facility service location when an actual placement/provider exists. Current 3D visual is not proof of accessible gameplay stock.',
  'acquire':'Research, production, facility placement, stock ownership and utility prerequisites require implementation and validation. No exact currently implemented item-resource or appliance recipe link is asserted.',
  'status':'Verified closed exterior visual; no actual appliance function, engineering, safety, water/energy, or gameplay behavior tested; no physical-phone FPS claim.',
  'era':'Modern / advanced civilian visual concept','source':status,'design_source':a['source'],'source_reference_id':id,'source_name':a['name'],'source_git_blob_sha':a['source_git_blob_sha'],'source_era_line':a['source_era_line']}
 rows.append({**a,'repo_source':'assets/blender/advanced/Civilian_Utility_Appliances_001.blend','runtime_glb':'assets/runtime/advanced/Civilian_Utility_Appliances_001.glb','tier_node_names':{t:id+'_'+t+'_MAIN' for t in ['R0','R1','R2']},'icon_atlas':atlas_repo,'icon_rect':[positions[id][q] for q in ['x','y','w','h']]})
(p/'profile_additions.json').write_text(json.dumps({'schema':1,'records':profiles},ensure_ascii=False,indent=2)+'\n')
(p/'icon_additions.json').write_text(json.dumps({'schema':1,'packs':{atlas_name:{'repository_path':atlas_repo,'sha256':sha(p/atlas_name)}},'assets':{id:{'pack':atlas_name,'rect':[xy[k] for k in ['x','y','w','h']],'asset_id':id} for id,xy in positions.items()},'resources':{}},indent=2)+'\n')
attach('assets/blender/advanced/Civilian_Utility_Appliances_001.blend',p/'Civilian_Utility_Appliances_001.blend')
attach('assets/runtime/advanced/Civilian_Utility_Appliances_001.glb',p/'Civilian_Utility_Appliances_001.glb')
for fn in ['manifest.json','geometry.json','contact.jpg','lod_contact.jpg','lod_render_checks.json','profile_additions.json','icon_additions.json']:
 attach(f'assets/qa/{prefix}_{fn}',p/fn)
attach(atlas_repo,p/atlas_name);attach(f'assets/icons/advanced/{prefix}_icons.json',p/'icons.json')
for fn in ['catalog.json','make_catalog.py','create_props.py','render_lods.py','qa_props.py','stage_props.py','advanced_mesh.py']:
 attach(f'assets/authoring/civilian_utility_appliances/{fn}',B/fn)
r0=[a['tiers']['R0']['MAIN']['triangles'] for a in rows];r1=[a['tiers']['R1']['MAIN']['triangles'] for a in rows];r2=[a['tiers']['R2']['MAIN']['triangles'] for a in rows]
doc=['# Civilian utility appliance stock — 15 verified original exteriors','',
 'All are previously uncreated exact HUT/FOD catalog identities (ten household and five food). Existing primary register was 4,011 before this isolated art batch. Standalone closed exterior stock/display/delivery props, no interiors of buildings, no working appliances, energy/water/sanitation/food behavior, stock recipes or physical-phone performance claims. Source docs are exact Git blobs; no new canon or IDs invented. HUT-000138 induction hob and FOD-000123 commercial dishwasher deliberately left uncounted as near-equivalent designs.','',
 f'**QA:** 60 source meshes reopened in Blender; 45 distinct runtime GLB LOD nodes, exact Godot import and vertex-color arrays; zero degenerate triangles; R0 {min(r0)}–{max(r0)}, R1 {min(r1)}–{max(r1)}, R2 {min(r2)}–{max(r2)} triangles. One shared vertex-color material, zero GLB textures; {qa["bytes"]:,} bytes GLB, SHA-256 {qa["sha256"]}. 45 actual reopened Blender LOD renders; one compact icon atlas tested via actual Godot view below.','',
 f'[Source .blend](../../assets/blender/advanced/Civilian_Utility_Appliances_001.blend) · [Runtime .glb](../../assets/runtime/advanced/Civilian_Utility_Appliances_001.glb) · [Actual R0 contact](../../assets/qa/{prefix}_contact.jpg) · [Actual R0/R1/R2 contact](../../assets/qa/{prefix}_lod_contact.jpg) · [Mesh QA](../../assets/qa/{prefix}_geometry.json) · [Icon atlas](../../{atlas_repo})',
 '', '| Status | Stable ID | Exterior | Original source | R0/R1/R2 triangles |','|---|---|---|---|---|']
for a in rows:doc.append(f'| ✅ | {a["id"]} | {a["name"]} | [{a["source_heading"].replace("### ","")[:100]}](../../{a["source"]}) | '+ '/'.join(str(a['tiers'][t]['MAIN']['triangles']) for t in ['R0','R1','R2'])+' |')
(p/'status.md').write_text('\n'.join(doc)+'\n');attach(status,p/'status.md')
result={'batch':prefix,'category':'Civilian closed utility appliance stock','assets':rows,'files':files,'proof':{x:sha(y) for x,y in files.items()},'profile_additions':str(p/'profile_additions.json'),'icon_additions':str(p/'icon_additions.json'),'status_doc':status,'qa':{'primaries':15,'runtime_meshes':45,'source_objects':60,'actual_lod_renders':45,'min_R1_iou':min(x['R1_mask_iou_vs_R0'] for x in render_checks),'min_R2_iou':min(x['R2_mask_iou_vs_R0'] for x in render_checks),'triangle_range_R0':[min(r0),max(r0)],'triangle_range_R1':[min(r1),max(r1)],'triangle_range_R2':[min(r2),max(r2)],'materials':1,'textures':0,'runtime_glb_bytes':qa['bytes'],'checks':'Actual Blender reopen and 45 LOD renders; GLB zero degenerate, unique geometry and actual Godot exact mesh/color import. Closed art-only exteriors.'}}
(p/'STAGING.json').write_text(json.dumps(result,ensure_ascii=False,indent=2)+'\n');print(result['qa'])
