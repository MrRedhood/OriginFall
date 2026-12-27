import json,pathlib,hashlib
p=pathlib.Path(__file__).parent
actual=json.loads((p/'godot_opt_verify.log').read_text().splitlines()[-1]);expected={};hashes=set();rows_all=[];files=[]
def add(local,remote):files.append({'local':str(local.relative_to(p.parent)),'repo_path':remote,'sha256':hashlib.sha256(local.read_bytes()).hexdigest(),'bytes':local.stat().st_size})
for d in sorted(p.glob('optimized_*')):
 q=json.loads((d/'geometry.json').read_text())['meshes'];rows=json.loads((d/'rows.json').read_text())
 for x in q:
  assert x['node'] not in expected and x['geometry_sha256'] not in hashes and x['degenerate']==0
  expected[x['node']]=x['triangles'];hashes.add(x['geometry_sha256'])
 for i,r in enumerate(rows):
  r['icon_atlas_rect']=[i%5*128,i//5*128,128,128]
  r['triangles']={x['node'].split('_')[-1]:x['triangles'] for x in q if x['node'].startswith(r['id']+'_')}
  assert r['triangles']['R1']<=500 and r['triangles']['R2']<=220
  r['asset_pack']=d.name.replace('optimized_','Priority_Foods_')
 (d/'rows_verified.json').write_text(json.dumps(rows,indent=2))
 rows_all+=rows;range_=d.name.replace('optimized_','')
 for f in d.glob('*.blend'):add(f,'assets/blender/food/'+f.name)
 for f in d.glob('*.glb'):add(f,'assets/runtime/food/'+f.name)
 for source,dest in [('contact.jpg',f'assets/qa/priority_food_{range_}_contact.jpg'),('geometry.json',f'assets/qa/priority_food_{range_}_geometry.json'),('rows_verified.json',f'assets/qa/priority_food_{range_}_rows.json'),('icon_atlas.png',f'assets/icons/food/priority_food_{range_}.png')]:add(d/source,dest)
 print(d.name,len(rows),len(q))
assert actual==expected and len(rows_all)==296 and len(hashes)==888,(len(actual),len(expected),len(hashes),len(rows_all));reopen=json.loads((p/'blender_reopen.json').read_text());assert sum(reopen.values())==296*4
for f in ['create_food.py','run_food_optimized.py','qa_food.py','food_rows.json','reopen.py','package_manifest.py']:add(p/f,'assets/authoring/priority_food/'+f)
add(p/'godotopt/verify.gd','assets/qa/priority_food_import.gd')
add(p/'blender_reopen.json','assets/qa/priority_food_blender_reopen.json')
(p/'godot_verified.json').write_text(json.dumps(actual,indent=2));add(p/'godot_verified.json','assets/qa/priority_food_godot_verified.json')
alias=[{'queue_row':66,'name':'Pakhala bhata','primary_id':'PFD-000060','reason':'Same fermented rice serving; recipes remain separate.'},{'queue_row':203,'name':'Cottage pie','primary_id':'PFD-000202','reason':'Same mashed potato crust serving; beef/lamb recipe difference invisible.'},{'queue_row':212,'name':'British chicken tikka masala','primary_id':'PFD-000004','reason':'Same visible chicken in orange/red sauce; separate recipe.'},{'queue_row':257,'name':'Enchiladas rojas','primary_id':'PFD-000256','reason':'Same rolled tortilla geometry, sauce color variant; separate recipe.'}]
for a in alias:a['source_row']=json.loads((p/'food_rows.json').read_text())[a['queue_row']-1]['source']
manifest={'primary_count':len(rows_all),'unique_runtime_meshes':len(hashes),'exact_godot':len(actual),'zero_degenerate':True,'rows':rows_all,'aliases':alias,'files':files,'source_mesh_count':sum(reopen.values()),'triangle_max':{tier:max(r['triangles'][tier] for r in rows_all) for tier in ['R0','R1','R2']}}
(p/'publish_manifest.json').write_text(json.dumps(manifest,indent=2))
print('ALL EXACT',len(rows_all),len(hashes),'files',len(files),'bytes',sum(x['bytes'] for x in files),manifest['triangle_max'])
