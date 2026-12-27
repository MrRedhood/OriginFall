import bpy,sys,json,math
from pathlib import Path
args=sys.argv[sys.argv.index('--')+1:]
m=json.loads(Path(args[0]).read_text())['motions'];out=Path(args[1])
rigs={x['canonical_species_id']:x for x in bpy.data.objects if x.type=='ARMATURE'}
assert len(rigs)==len(m) and set(rigs)==set(m)
count=0;keys=0;rows=[]
for aid,acts in m.items():
 rig=rigs[aid]
 assert len(rig.animation_data.nla_tracks)==len(acts)
 for act,spec in acts.items():
  action=bpy.data.actions[aid+'_life_'+act];tracks={f.data_path+':'+str(f.array_index):f for f in action.fcurves}
  assert len(tracks)==len(spec['rotations'])*4
  for bone,qs in spec['rotations'].items():
   assert bone in rig.data.bones
   for i,sec in enumerate(spec['times']):
    vals=[float(tracks[f'pose.bones["{bone}"].rotation_quaternion:{j}'].evaluate(1+sec*24)) for j in range(4)]
    q=qs[i];expected=[q[3],q[0],q[1],q[2]]
    assert max(abs(a-b) for a,b in zip(vals,expected))<.0001,(aid,act,bone,vals,expected)
    keys+=4
  count+=1
 rows.append({'species_id':aid,'bones':len(rig.data.bones),'overlay_actions':len(acts)})
assert count==sum(len(v) for v in m.values())
result={'source_reopened_blender':bpy.app.version_string,'rigs':len(rigs),'actions':count,'verified_keyframe_components':keys,'species':rows}
out.write_text(json.dumps(result,indent=2));print('EDITABLE_MOTION_REOPEN_OK',len(rigs),count,keys)
