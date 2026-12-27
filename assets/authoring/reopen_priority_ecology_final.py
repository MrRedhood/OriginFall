import bpy,json,sys
from pathlib import Path
p=Path(sys.argv[sys.argv.index('--')+1]); meshes=[o for o in bpy.data.objects if o.type=='MESH'];arms=[o for o in bpy.data.objects if o.type=='ARMATURE'];acts=list(bpy.data.actions);img=[i for i in bpy.data.images if i.packed_file]
assert len(meshes)==8 and len(arms)==2 and len(img)==1 and len(acts) in (2,6)
for o in meshes:
 if o.name.endswith('_R0'):
  assert all(abs(sum(g.weight for g in v.groups)-1)<.001 for v in o.data.vertices)
d=dict(meshes={o.name:len(o.data.polygons) for o in meshes},armatures=len(arms),actions=len(acts),packed_images=len(img));p.write_text(json.dumps(d,indent=2));print('SOURCE REOPEN OK',d)
