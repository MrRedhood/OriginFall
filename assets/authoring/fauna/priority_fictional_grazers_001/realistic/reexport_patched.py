import bpy,sys
from pathlib import Path
root=Path(sys.argv[sys.argv.index('--')+1]);scene=bpy.context.scene
rigs=[o for o in bpy.data.objects if o.type=='ARMATURE']
for r in rigs:
 for tr in r.animation_data.nla_tracks:tr.mute=False
def export(tiers,file):
 bpy.ops.object.select_all(action='DESELECT')
 for o in bpy.data.objects:
  if o.type=='MESH' and o.name.rsplit('_',1)[-1] in tiers:o.hide_set(False);o.select_set(True)
 for r in rigs:r.hide_set(False);r.select_set(True)
 bpy.ops.export_scene.gltf(filepath=str(root/file),export_format='GLB',use_selection=True,export_extras=True,export_animations=True,export_animation_mode='NLA_TRACKS',export_vertex_color='ACTIVE')
export({'R0','R1','R2'},'Priority_Fictional_Grazers_001.glb');export({'HQ'},'Priority_Fictional_Grazers_001_HQ.glb')
