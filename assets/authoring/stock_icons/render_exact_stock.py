"""Render actual audited existing GLB named R0 nodes to transparent images."""
import bpy,pathlib,json,sys,hashlib
from mathutils import Vector
args=sys.argv[sys.argv.index('--')+1:]
if len(args)==2:
 # Reproduce from a complete repository checkout and the published exact
 # source-evidence manifest. No guessed pack lookup or local source search.
 repo=pathlib.Path(args[0]).resolve();B=pathlib.Path(args[1]).resolve();B.mkdir(parents=True,exist_ok=True)
 src=json.loads((repo/'assets/qa/existing_stock_icon_expansion_manifest.json').read_text())
 A={'rows':[],'packs':src['packs']}
 for r in src['rows']:
  row={k:v for k,v in r.items() if k not in ['render','icon_pixel_sha256','opaque_pixels','binding']}
  row['local_path']=str(repo/row['source_pack']);A['rows'].append(row)
 (B/'audit.json').write_text(json.dumps(A,indent=2)+'\n')
elif len(args)==1:
 B=pathlib.Path(args[0]);A=json.loads((B/'audit.json').read_text())
else:
 raise ValueError('Use -- repo_root output_dir (or an audited output directory)')
P=B/'renders';P.mkdir(exist_ok=True)
records=[]
for pack in A['packs']:
 rows=[x for x in A['rows'] if x['source_pack']==pack]
 if not rows:continue
 bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
 b=pathlib.Path(rows[0]['local_path']).read_bytes();assert hashlib.sha1(f'blob {len(b)}\0'.encode()+b).hexdigest()==rows[0]['source_pack_git_blob_sha']
 bpy.ops.import_scene.gltf(filepath=rows[0]['local_path'])
 mesh_by_name={x.name:x for x in bpy.data.objects if x.type=='MESH'}
 assert all(x['mesh'] in mesh_by_name for x in rows)
 scene=bpy.context.scene;scene.render.engine='BLENDER_WORKBENCH'
 sh=scene.display.shading;sh.light='STUDIO';sh.color_type='VERTEX';sh.show_shadows=True;sh.show_cavity=True;sh.cavity_type='BOTH';sh.show_object_outline=False
 scene.render.resolution_x=256;scene.render.resolution_y=256;scene.render.resolution_percentage=100;scene.render.film_transparent=True
 scene.view_settings.view_transform='Standard'
 bpy.ops.object.camera_add();cam=bpy.context.object;cam.data.type='ORTHO';scene.camera=cam
 for row in rows:
  ob=mesh_by_name[row['mesh']];assert ob.data.color_attributes
  # Import may produce one scene root; only the actual R0 mesh node is visible.
  for x in mesh_by_name.values():x.hide_render=x!=ob
  pts=[ob.matrix_world@v.co for v in ob.data.vertices]
  lo=Vector([min(v[k] for v in pts) for k in range(3)]);hi=Vector([max(v[k] for v in pts) for k in range(3)])
  focus=(lo+hi)/2;ext=max(hi-lo);assert ext>0
  cam.location=focus+Vector((.92,-1.1,1.08))*ext*2.5
  cam.rotation_euler=(focus-cam.location).to_track_quat('-Z','Y').to_euler()
  cam.data.ortho_scale=ext*1.55;cam.data.clip_start=max(.00005,ext*.0001);cam.data.clip_end=max(10,ext*20)
  file=P/(row['asset_id']+'.png');scene.render.filepath=str(file);bpy.ops.render.render(write_still=True)
  ob.data.calc_loop_triangles()
  records.append({'asset_id':row['asset_id'],'mesh':ob.name,'triangles':len(ob.data.loop_triangles),'vertices':len(ob.data.vertices),'bounds_m':list(hi-lo),'png_sha256':hashlib.sha256(file.read_bytes()).hexdigest()})
  print('RENDERED_EXACT',row['asset_id'],row['resource_id'],ob.name,len(ob.data.loop_triangles),flush=True)
 # Remove imported datablocks not referenced by the next pack (bounded host renderer memory).
 for block in list(bpy.data.meshes):
  if block.users==0:bpy.data.meshes.remove(block)
assert len(records)==len(A['rows'])
(B/'render_evidence.json').write_text(json.dumps(records,indent=2)+'\n')
print('EXACT_STOCK_RENDER_OK',len(records))
