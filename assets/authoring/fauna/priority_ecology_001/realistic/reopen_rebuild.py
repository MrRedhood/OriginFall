import bpy,json,sys,math
from pathlib import Path
out=Path(sys.argv[sys.argv.index('--')+1])
arms={o.name.split('_')[0]:o for o in bpy.data.objects if o.type=='ARMATURE'}
meshes={o.name:o for o in bpy.data.objects if o.type=='MESH'}
assert len(meshes)==len(arms)*5
details={}
for a,rig in arms.items():
 row={}
 for t in ('MASTER','HQ','R0','R1','R2'):
  o=meshes[a+'_'+t];o.data.calc_loop_triangles();row[t]=len(o.data.loop_triangles)
  if t in ('HQ','R0'):
   assert all(len(v.groups)<=4 and abs(sum(g.weight for g in v.groups)-1)<.001 for v in o.data.vertices)
 assert len(rig.animation_data.nla_tracks)>=1
 details[a]={'triangles':row,'bones':len(rig.data.bones),'native_nla_tracks':[x.name for x in rig.animation_data.nla_tracks]}
imgs=[i for i in bpy.data.images if i.packed_file];assert len(imgs)>=4
data={'blender':bpy.app.version_string,'id_count':len(arms),'meshes':len(meshes),'packed_images':len(imgs),'detail':details}
out.write_text(json.dumps(data,indent=2));print('WILDLIFE_REBUILD_SOURCE_REOPEN_OK',len(arms),len(meshes),len(imgs))
