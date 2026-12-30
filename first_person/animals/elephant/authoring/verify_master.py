"""Check actual edited master against exact original repaired armature and actions."""
import bpy,numpy as np,json,hashlib,sys
from pathlib import Path
root=Path(__file__).resolve().parent
scene=bpy.context.scene;body=bpy.data.objects['FAU-000001_FP_MASTER'];rig=bpy.data.objects['FAU-000001_RIG']
assert len(rig.data.bones)==21 and len(bpy.data.actions)==15 and len(rig.animation_data.nla_tracks)==15
def action_sig(a):
 return [(fc.data_path,fc.array_index,[(tuple(k.co),tuple(k.handle_left),tuple(k.handle_right),k.interpolation) for k in fc.keyframe_points]) for fc in a.fcurves]
def bone_sig(r):return [(b.name,b.parent.name if b.parent else '',tuple(tuple(float(v) for v in row) for row in b.matrix_local)) for b in r.data.bones]
actions={a.name:action_sig(a) for a in bpy.data.actions};rigsig=bone_sig(rig);tracks=[(t.name,t.strips[0].action.name,tuple(t.strips[0].action.frame_range),t.mute) for t in rig.animation_data.nla_tracks]
original=root/'source_original/African_Elephant_SKIN_REPAIRED.blend'
assert hashlib.sha256(original.read_bytes()).hexdigest()=='6b288efba3e261e2a984ce94a438694e49de213660f9be2cf01d23da0cd91313'
# Import only the source armature and actions in a separate data library and
# compare every curve and bone transform (no evaluation of competing rigs).
with bpy.data.libraries.load(str(original),link=True) as (fr,to):to.objects=['FAU-000001_RIG'];to.actions=list(fr.actions)
source=to.objects[0];assert rigsig==bone_sig(source)
assert set(actions)=={a.name for a in to.actions}
for a in to.actions:assert actions[a.name]==action_sig(a),a.name
assert tracks==[(t.name,t.strips[0].action.name,tuple(t.strips[0].action.frame_range),t.mute) for t in source.animation_data.nla_tracks]
n=len(body.data.vertices);sumw=np.zeros(n);counts=np.zeros(n,int)
for v in body.data.vertices:
 for g in v.groups:sumw[v.index]+=g.weight;counts[v.index]+=int(g.weight>0)
assert np.max(abs(sumw-1))<.002 and counts.max()<=4 and counts.min()>=1
body.data.calc_loop_triangles();assert len(body.data.loop_triangles)==226848
for t in rig.animation_data.nla_tracks:t.mute=True
def eval_pos():
 ev=body.evaluated_get(bpy.context.evaluated_depsgraph_get());mesh=ev.to_mesh();p=np.empty(n*3,np.float32);mesh.vertices.foreach_get('co',p);ev.to_mesh_clear();return p.reshape(-1,3)
rig.data.pose_position='REST';bpy.context.view_layer.update();P=eval_pos();E=np.array([tuple(e.vertices) for e in body.data.edges]);l=np.linalg.norm(P[E[:,0]]-P[E[:,1]],axis=1);mask=l>.001;E=E[mask];l=l[mask];rows=[]
rig.data.pose_position='POSE'
for name in ('walk','fast_walk','flee','feed','drink','defensive_swing','death','idle'):
 a=bpy.data.actions[name+'_FAU-000001_RIG'];rig.animation_data.action=a
 if getattr(a,'slots',None) and len(a.slots)==1:rig.animation_data.action_slot=a.slots[0]
 start,end=a.frame_range
 for frac in (.24,.52,.82):
  f=start+(end-start)*frac;scene.frame_set(int(f),subframe=f-int(f));bpy.context.view_layer.update();Q=eval_pos()
  rr=np.linalg.norm(Q[E[:,0]]-Q[E[:,1]],axis=1)/l
  assert np.isfinite(Q).all()
  row=dict(clip=name,frame=f,max=float(rr.max()),p999=float(np.quantile(rr,.999)),fraction_over_2=float(np.mean(rr>2)),ground=float(Q[:,2].min()))
  assert row['max']<2.7 and row['p999']<1.7 and row['fraction_over_2']<.001,(name,row)
  rows.append(row)
count=sum(len(a) for a in actions.values())
r=dict(vertices=n,triangles=len(body.data.loop_triangles),source_bone_transforms_equal=True,source_action_curves_equal=True,source_nla_tracks_equal=True,action_curves=count,clips=15,bones=21,weight_error=float(np.max(abs(sumw-1))),max_influences=int(counts.max()),sampled_frames=len(rows),max_stretch=max(r['max'] for r in rows),max_fraction_over_2=max(r['fraction_over_2'] for r in rows),records=rows)
(root/'working/elephant_master_qa.json').write_text(json.dumps(r,indent=2)+'\n');print('ELEPHANT_MASTER_QA',r['sampled_frames'],'poses',r['action_curves'],'unchanged curves max stretch',r['max_stretch'])
