import bpy,sys
from pathlib import Path
root=Path(sys.argv[sys.argv.index('--')+1]);title=sys.argv[sys.argv.index('--')+2]
rig=next(o for o in bpy.data.objects if o.type=='ARMATURE')
aid=rig.name.split('_')[0]
for t in rig.animation_data.nla_tracks:t.mute=False
def export(tiers,name):
 bpy.ops.object.select_all(action='DESELECT')
 for o in bpy.data.objects:
  if o.type=='MESH' and o.name.startswith(aid+'_'):
   select=o.name.rsplit('_',1)[1] in tiers;o.hide_set(not select);o.hide_render=not select;o.select_set(select)
 rig.hide_set(False);rig.select_set(True);bpy.context.view_layer.objects.active=rig
 bpy.ops.export_scene.gltf(filepath=str(root/name),export_format='GLB',use_selection=True,export_yup=True,export_texcoords=True,export_normals=True,export_materials='EXPORT',export_animations=True,export_animation_mode='NLA_TRACKS',export_skins=True,export_cameras=False)
export(['R0','R1'],title+'_mobile.glb');export(['HQ'],title+'_HQ.glb')
