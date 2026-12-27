"""Ensure actual authored Euler keyframes are evaluated on every new skeletal
joint (not Blender's default quaternion pose mode). Old and new animation
tracks/names unchanged, before final Godot actual surface-motion verification."""
import bpy,sys
from pathlib import Path
root=Path(sys.argv[sys.argv.index('--')+1])
rigs=[o for o in bpy.data.objects if o.type=='ARMATURE']
for rig in rigs:
 for bone in rig.pose.bones:bone.rotation_mode='XYZ';bone.rotation_euler=(0,0,0)
 for tr in rig.animation_data.nla_tracks:tr.mute=True
 rig.animation_data.action=None
bpy.context.scene.frame_set(1);bpy.ops.wm.save_as_mainfile(filepath=bpy.data.filepath,compress=True)
def export(tiers,file):
 bpy.ops.object.select_all(action='DESELECT')
 for o in bpy.data.objects:
  if o.type=='MESH' and o.name.rsplit('_',1)[-1] in tiers:o.hide_set(False);o.select_set(True)
 for r in rigs:
  r.hide_set(False);r.select_set(True)
  for tr in r.animation_data.nla_tracks:tr.mute=False
 bpy.ops.export_scene.gltf(filepath=str(root/file),export_format='GLB',use_selection=True,export_extras=True,export_vertex_color='ACTIVE',export_animation_mode='NLA_TRACKS',export_animations=True)
export(('R0','R1','R2'),'Priority_Wetland_001.glb');export(('HQ',),'Priority_Wetland_001_HQ.glb')
print('NATIVE_EULER_MODES_FIXED_ACTUAL_EXPORT')
