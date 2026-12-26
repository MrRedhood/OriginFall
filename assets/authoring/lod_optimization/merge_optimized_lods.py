"""Asset-only integration of verified lower LOD candidates into their original GLB library.
Preserves existing IDs, source masters, source material atlas, and unchanged meshes.
"""
import bpy,sys,json,re
from pathlib import Path
args=sys.argv[sys.argv.index('--')+1:]
derived=Path(args[0]).resolve();manifest=Path(args[1]).resolve();out=Path(args[2]).resolve();out.mkdir(parents=True,exist_ok=True);pack=args[3]
r=json.loads(manifest.read_text());assert all(x['pass'] for x in r)
names=[x['optimized'] for x in r]
with bpy.data.libraries.load(str(derived),link=False) as (src,dst):
 assert all(n in set(src.meshes) for n in names)
 dst.meshes=names
for x,mesh in zip(r,dst.meshes):
 target=bpy.data.objects[x['source']];original_mat=target.data.materials[0]
 mesh.materials.clear();mesh.materials.append(original_mat)
 mesh.name=target.data.name+'_Optimized';target.data=mesh
 target['lod_optimization_source']=x['optimized'];target['lod_target_triangles']=x['target'];target['original_triangles']=x['source_triangles']
# Actual source masters remain present and unmodified. Reuse original atlas.
for o in bpy.context.selected_objects:o.select_set(False)
objs=[o for o in bpy.data.objects if o.type=='MESH' and re.fullmatch(r'BLD-\d{6}_(R0|R1|R2|frame|damaged|ruined)',o.name)]
assert len(objs) in (50,60),len(objs)
bpy.ops.wm.save_as_mainfile(filepath=str(out/(pack+'.blend')),compress=True)
for o in objs:o.hide_set(False);o.hide_render=False;o.select_set(True)
bpy.context.view_layer.objects.active=objs[0]
bpy.ops.export_scene.gltf(filepath=str(out/(pack+'.glb')),export_format='GLB',use_selection=True,export_apply=False,export_texcoords=True,export_normals=True,export_materials='EXPORT',export_yup=True,export_cameras=False)
print('MERGED',len(objs),len(r))
