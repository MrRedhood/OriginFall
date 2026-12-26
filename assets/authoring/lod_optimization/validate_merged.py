import json,sys,pathlib
p=pathlib.Path(sys.argv[1]);opt=pathlib.Path(sys.argv[2]);old=json.loads((p/'manifest.json').read_text());new=json.loads((p/'manifest_validated.json').read_text());optimized={x['source']:x for x in json.loads((opt/'validated_manifest.json').read_text())}
assert all(x['pass'] for x in optimized.values());seen=set();preserved=0
for a,b in zip(old['records'],new['records']):
 assert a['id']==b['id']
 for tier in a['game_ready']:
  x=a['game_ready'][tier];y=b['game_ready'][tier];name=a['id']+'_'+tier
  if name in optimized:
   q=optimized[name];assert y['triangles']==q['glb_triangles'] and y['mesh_sha256']==q['mesh_sha256'] and y['triangles']<=q['target'];seen.add(name)
   a['game_ready'][tier]=y;a['lods'][tier]['triangles']=q['triangles'];a['lods'][tier]['runtime_triangles']=q['glb_triangles'];a['lods'][tier]['optimization_from']=q['source_triangles']
  else:
   assert x==y,(name,'unchanged mesh mismatch');preserved+=1
assert seen==set(optimized)
old['asset_validation']['distance_lod_optimization']={'optimized_meshes':len(seen),'untouched_meshes_verified_exact':preserved,'actual_godot_import':'exact triangle matching for all meshes','original_source_master_preserved':True,'visual_proof':'Before vs actual round-trip GLB, 2 orthographic views per changed mesh. Per-mesh details in distance_lod_validation.','android_fps':'not measured'}
old['distance_lod_validation']=list(optimized.values())
(p/'final_manifest.json').write_text(json.dumps(old,indent=2)+'\n')
print('MERGE_VERIFIED',len(seen),preserved)
