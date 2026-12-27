"""Verify reopened editable source has all meshes, packed textures, and armature."""
import bpy, json, sys
from pathlib import Path
meshes=[o for o in bpy.data.objects if o.type=='MESH'];arms=[o for o in bpy.data.objects if o.type=='ARMATURE'];act=list(bpy.data.actions)
img=[i for i in bpy.data.images if i.packed_file]
assert len(meshes)==4 and len(arms)==1 and len(act)==15 and len(img)==8
for o in meshes:
 o.data.calc_loop_triangles()
 for v in o.data.vertices:
  assert len(v.groups)<=4 and abs(sum(g.weight for g in v.groups)-1)<.001
data=dict(meshes={o.name:len(o.data.loop_triangles) for o in meshes},armatures=len(arms),bones=len(arms[0].data.bones),actions=len(act),packed_images=len(img))
p=Path(sys.argv[sys.argv.index('--')+1]);p.write_text(json.dumps(data,indent=2));print("MOUNTAINGOAT_SOURCE_REOPEN_OK",data)

