import pathlib,json,hashlib
p=pathlib.Path(__file__).parent
actual=json.loads((p/'godot_verify.log').read_text().splitlines()[-1]);expected={};hashes=set();rows_all=[];files=[];packs=[]
def add(local,remote):files.append({'local':str(local.relative_to(p.parent)),'repo_path':remote,'sha256':hashlib.sha256(local.read_bytes()).hexdigest(),'bytes':local.stat().st_size})
for d in sorted(p.glob('pack_*')):
 q=json.loads((d/'geometry.json').read_text())['meshes'];rows=json.loads((d/'rows.json').read_text());rng=d.name.replace('pack_','');packs.append((rng,len(rows)))
 for x in q:
  assert x['node'] not in expected and x['geometry_sha256'] not in hashes and x['degenerate']==0
  expected[x['node']]=x['triangles'];hashes.add(x['geometry_sha256'])
 for i,r in enumerate(rows):
  r['icon_atlas_rect']=[i%5*128,i//5*128,128,128]
  r['triangles']={x['node'].split('_')[-1]:x['triangles'] for x in q if x['node'].startswith(r['id']+'_')}
  assert r['triangles']['R0']<=1200 and r['triangles']['R1']<=500 and r['triangles']['R2']<=220
  r['asset_pack']=f'Priority_Ingredient_Stocks_{rng}'
 (d/'rows_verified.json').write_text(json.dumps(rows,indent=2));rows_all+=rows
 for f in d.glob('*.blend'):add(f,'assets/blender/food_stocks/'+f.name)
 for f in d.glob('*.glb'):add(f,'assets/runtime/food_stocks/'+f.name)
 for source,dest in [('contact.jpg',f'assets/qa/priority_food_stocks_{rng}_contact.jpg'),('geometry.json',f'assets/qa/priority_food_stocks_{rng}_geometry.json'),('rows_verified.json',f'assets/qa/priority_food_stocks_{rng}_rows.json'),('icon_atlas.png',f'assets/icons/food/priority_food_stocks_{rng}.png')]:add(d/source,dest)
 print(d.name,len(rows),len(q))
reopen=json.loads((p/'blender_reopen.json').read_text());assert sum(x['source_mesh_count'] for x in reopen.values())==412
assert actual==expected and len(rows_all)==103 and len(hashes)==309
for f in ['stock_mesh.py','stock_shapes.py','run_stock.py','qa_stock.py','approved_rows.json','reopen_repair.py','package_manifest.py']:add(p/f,'assets/authoring/priority_food_stocks/'+f)
add(p/'godotqa/verify.gd','assets/qa/priority_food_stocks_import.gd')
add(p/'blender_reopen.json','assets/qa/priority_food_stocks_blender_reopen.json')
(p/'godot_verified.json').write_text(json.dumps(actual,indent=2));add(p/'godot_verified.json','assets/qa/priority_food_stocks_godot_verified.json')
s="""# Prioritized edible resource stocks — legacy catalog reconciliation

**103 new original detached edible-stock primary visual models**, sourced from exact approved pending rows in `New OriginFall assets.md` on main commit `a802f379b3818b6bdc517e4f842d06aa0a711fbb` and mapped to the original resource numbers in `docs/originfall_resources.csv`, `docs/resource_catalog.md` and `docs/resource.md`.

These are harvested produce, grains/ingredients, preserved edible products and non-graphic commercial seafood/meat stocks. Not duplicate living plants/wildlife, seeds, preparation equipment or finished dish servings. They are representative inventory and closeup visual art, not photo scans, cooking procedures, nutritional claims, simulation, health/food safety or gameplay integration. Use one selected LOD per primary; ordinary economy should use index quantities or icon atlases instead of one mesh per stock item.

- Actual Blender 4.3.2 reopening and mesh validation: 412 editable source/master/runtime meshes; all exported mesh validity warnings cleared by cleaning invalid intermediate decimation records before final re-export.
- Actual Godot 4.8 Compatibility headless import: 309 independently named runtime meshes with exact triangle counts and nonempty baked vertex-color arrays.
- All 309 geometry fingerprints distinct; zero degenerate triangles. Max R0 1,192, R1 492, R2 214 triangles; one shared opaque natural color palette material per pack, no scene texture allocations (icon atlases separate).
- All five actual R0 contact sheets visually checked, with fixes to root/leaf shapes, cut fillets, mushroom caps, shellfish profiles and meaningful geometry LOD separation; no physical Android FPS claim.

## Packs

| Pack | Primary count | Source | Runtime | Visual QA | Per-ID atlas/LOD rows | Geometry QA | Icon atlas |
|---|---:|---|---|---|---|---|---|
"""
for rng,n in packs:s+=f"| {rng} | {n} | [Blender](../../assets/blender/food_stocks/Priority_Ingredient_Stocks_{rng}.blend) | [GLB](../../assets/runtime/food_stocks/Priority_Ingredient_Stocks_{rng}.glb) | [Contact](../../assets/qa/priority_food_stocks_{rng}_contact.jpg) | [Rows](../../assets/qa/priority_food_stocks_{rng}_rows.json) | [Geometry](../../assets/qa/priority_food_stocks_{rng}_geometry.json) | [Icons](../../assets/icons/food/priority_food_stocks_{rng}.png) |\n"
s+="\n[Godot exact tri report](../../assets/qa/priority_food_stocks_godot_verified.json) · [Blender reopen report](../../assets/qa/priority_food_stocks_blender_reopen.json) · [Authoring](../../assets/authoring/priority_food_stocks)\n\n## Created primary registry\n\n| Status | Primary ID | Asset | Resource catalog ID | Exact old source name | R0 | R1 | R2 |\n|---|---|---|---:|---|---:|---:|---:|\n"
for r in rows_all:s+=f"| ✅ | {r['id']} | {r['name']} | {r['old_id']} | {r['source_name']} | {r['triangles']['R0']} | {r['triangles']['R1']} | {r['triangles']['R2']} |\n"
(p/'priority_food_stocks_status.md').write_text(s);add(p/'priority_food_stocks_status.md','docs/assets/priority_food_stocks_status.md')
manifest={'primary_count':len(rows_all),'unique_runtime_meshes':len(hashes),'exact_godot':len(actual),'zero_degenerate':True,'rows':rows_all,'aliases':[],'files':files,'source_mesh_count':412,'triangle_max':{tier:max(r['triangles'][tier] for r in rows_all) for tier in ['R0','R1','R2']}}
(p/'publish_manifest.json').write_text(json.dumps(manifest,indent=2))
print('ALL EXACT',len(rows_all),len(hashes),'files',len(files),'bytes',sum(x['bytes'] for x in files),manifest['triangle_max'])
