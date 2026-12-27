"""Final strict Android far-tier triangle cap and actual far-tier preview.
All near/HQ mesh geometry and animation remains unchanged."""
import bpy,sys,json
from pathlib import Path
from mathutils import Vector
root=Path(sys.argv[sys.argv.index('--')+1]);scene=bpy.context.scene;rigs={o.name.split('_')[0]:o for o in bpy.data.objects if o.type=='ARMATURE'}
for o in bpy.data.objects:
 if o.type=='MESH' and o.name.endswith('_R2') and len(o.data.polygons)>184:
  bpy.ops.object.select_all(action='DESELECT');o.hide_set(False);o.select_set(True);bpy.context.view_layer.objects.active=o
  m=o.modifiers.new('Strict small screen far budget','DECIMATE');m.ratio=182/len(o.data.polygons);bpy.ops.object.modifier_apply(modifier=m.name);o.data.validate(verbose=False,clean_customdata=False);o.data.update()
  print('FAR_LOD_CAPPED',o.name,len(o.data.polygons),flush=True)
m=json.load(open(root/'manifest.json'))
for r in m['assets']:
 aid=r['id'];o=bpy.data.objects[aid+'_R2'];o.data.calc_loop_triangles();r['triangles']['R2']=len(o.data.loop_triangles)
(root/'manifest.json').write_text(json.dumps(m,indent=2))
for o in bpy.data.objects:
 if o.type=='MESH':o.hide_set(not o.name.endswith('_R0'));o.hide_render=not o.name.endswith('_R0')
bpy.ops.wm.save_as_mainfile(filepath=bpy.data.filepath,compress=True)
def export(tiers,file):
 bpy.ops.object.select_all(action='DESELECT')
 for o in bpy.data.objects:
  if o.type=='MESH' and o.name.rsplit('_',1)[-1] in tiers:o.hide_set(False);o.select_set(True)
 for r in rigs.values():
  r.hide_set(False);r.select_set(True)
  for tr in r.animation_data.nla_tracks:tr.mute=False
 bpy.ops.export_scene.gltf(filepath=str(root/file),export_format='GLB',use_selection=True,export_extras=True,export_vertex_color='ACTIVE',export_animation_mode='NLA_TRACKS',export_animations=True)
export(('R0','R1','R2'),'Priority_Fictional_Grazers_001.glb');export(('HQ',),'Priority_Fictional_Grazers_001_HQ.glb')
