import bpy,sys
from pathlib import Path
root=Path(sys.argv[sys.argv.index('--')+1]);scene=bpy.context.scene
# Blender truncated previous long material names, forcing needless duplicate
# mobile material records. Keep one transparent mobile material and one HQ
# material. Identical source texture links and alpha preserved.
seen={}
for o in bpy.data.objects:
 if o.type=='MESH' and o.name.startswith('FAU-000055_'):
  assert len(o.data.materials)==2
  tier='hq' if o.name.endswith(('_MASTER','_HQ')) else 'mobile'
  if tier not in seen:seen[tier]=o.data.materials[1];seen[tier].name='Wildlife translucent wing '+tier
  o.data.materials[1]=seen[tier]
for m in list(bpy.data.materials):
 if not m.users:bpy.data.materials.remove(m)
bpy.ops.wm.save_as_mainfile(filepath=str(root/'Wildlife_Terrestrial_037_001.blend'),compress=True)
rigs={o.name.split('_')[0]:o for o in bpy.data.objects if o.type=='ARMATURE'}
def export(tiers,file):
 bpy.ops.object.select_all(action='DESELECT')
 for o in bpy.data.objects:
  if o.type=='MESH' and o.name.rsplit('_',1)[-1] in tiers:o.hide_set(False);o.select_set(True)
 for r in rigs.values():r.hide_set(False);r.select_set(True)
 bpy.ops.export_scene.gltf(filepath=str(root/file),export_format='GLB',use_selection=True,export_extras=True,export_animations=True,export_animation_mode='NLA_TRACKS',export_vertex_color='NONE')
export({'R0','R1','R2'},'Wildlife_Terrestrial_037_001.glb');export({'HQ'},'Wildlife_Terrestrial_037_001_HQ.glb')
