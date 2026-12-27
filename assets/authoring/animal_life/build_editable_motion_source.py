"""Reconstruct exact mobile bind skeletons and create editable Blender actions
for the Godot motion library. Rigs only: mesh/texture artwork remains in the
original asset Blender projects. All NLA tracks are muted until selected.
"""
import bpy,sys,json,struct,math
from pathlib import Path
from mathutils import Matrix,Quaternion,Vector
args=sys.argv[sys.argv.index('--')+1:]
audit=json.loads(Path(args[0]).read_text())
motions=json.loads(Path(args[1]).read_text())['motions']
asset=Path(args[2]);output=Path(args[3])
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
scene=bpy.context.scene;scene.render.fps=24;scene.frame_start=1
C=Matrix.Rotation(math.pi/2,4,'X')
packs={}
def local(n):
 if 'matrix' in n:
  m=n['matrix'];return Matrix(tuple(tuple(m[j*4+i] for j in range(4)) for i in range(4)))
 q=n.get('rotation',[0,0,0,1])
 return Matrix.Translation(Vector(n.get('translation',[0,0,0])))@Quaternion((q[3],q[0],q[1],q[2])).to_matrix().to_4x4()@Matrix.Diagonal((*n.get('scale',[1,1,1]),1))
for aid,e in sorted(audit.items()):
 f=asset/Path(e['path']).name
 if f not in packs:
  b=f.read_bytes();n=struct.unpack_from('<I',b,12)[0];g=json.loads(b[20:20+n]);parent={c:i for i,node in enumerate(g['nodes']) for c in node.get('children',[])};W={}
  def world(i):
   if i not in W:W[i]=world(parent[i])@local(g['nodes'][i]) if i in parent else local(g['nodes'][i])
   return W[i]
  for i in range(len(g['nodes'])):world(i)
  packs[f]=(g,parent,W)
 g,parent,W=packs[f];mesh=next(x for x in g['nodes'] if x.get('name')==e['mesh']);joints=g['skins'][mesh['skin']]['joints'];J=set(joints)
 # Joint rest matrices are canonical glTF bind transforms, converted to Blender Z-up.
 mats={i:C@W[i] for i in joints}
 def normmat(m):
  t=m.translation;q=m.to_quaternion();return Matrix.Translation(t)@q.to_matrix().to_4x4()
 am=bpy.data.armatures.new(aid+'_motion_armature');rig=bpy.data.objects.new(aid+'_motion_rig',am);scene.collection.objects.link(rig)
 bpy.context.view_layer.objects.active=rig;rig.select_set(True);bpy.ops.object.mode_set(mode='EDIT')
 # Derive representative display length from nearest actual joint, avoid zero bones.
 span=max((max(m.translation[i] for m in mats.values())-min(m.translation[i] for m in mats.values())) for i in range(3));span=max(span,.005)
 mapb={}
 for i in joints:
  b=am.edit_bones.new(g['nodes'][i]['name']);m=normmat(mats[i])
  child=[j for j in joints if parent.get(j)==i and (mats[j].translation-m.translation).length>span*.01]
  length=min((mats[j].translation-m.translation).length for j in child) if child else span*.12
  b.head=m.translation;b.tail=m.translation+m.to_quaternion()@Vector((0,max(length,span*.015),0))
  b.matrix=m;b.length=max(length,span*.015);mapb[i]=b
 for i in joints:
  p=parent.get(i)
  while p is not None and p not in J:p=parent.get(p)
  if p is not None:mapb[i].parent=mapb[p];mapb[i].use_connect=False
 bpy.ops.object.mode_set(mode='OBJECT');rig.animation_data_create();rig['canonical_species_id']=aid;rig['original_runtime_asset']=e['repository_path']
 for act,spec in sorted(motions[aid].items()):
  action=bpy.data.actions.new(aid+'_life_'+act);action.use_fake_user=True
  rig.animation_data.action=action
  for p in rig.pose.bones:p.rotation_mode='QUATERNION';p.rotation_quaternion=(1,0,0,0)
  for bone,track in spec['rotations'].items():
   p=rig.pose.bones[bone]
   for sec,q in zip(spec['times'],track):
    p.rotation_quaternion=(q[3],q[0],q[1],q[2]);p.keyframe_insert(data_path='rotation_quaternion',frame=1+sec*scene.render.fps,group=bone)
  for fc in action.fcurves:
   for k in fc.keyframe_points:k.interpolation='LINEAR'
  track=rig.animation_data.nla_tracks.new();track.name=action.name
  track.strips.new(action.name,1,action);track.mute=True
  rig.animation_data.action=None
 rig.select_set(False);rig.hide_set(True)
 for p in rig.pose.bones:p.rotation_quaternion=(1,0,0,0)
scene.frame_set(1)
scene['purpose']='Editable animation-only source. Unhide one named rig and unmute one NLA strip; original detailed meshes remain in their original .blend files.'
scene['source_motion_schema']=1
assert len([x for x in bpy.data.objects if x.type=='ARMATURE'])==len(audit)
assert len(bpy.data.actions)==sum(len(x) for x in motions.values())
bpy.ops.wm.save_as_mainfile(filepath=str(output.resolve()),compress=True)
print('EDITABLE_MOTION_SOURCE_OK',len(audit),len(bpy.data.actions))
