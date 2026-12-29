"""Check source master anatomy/skin and actual weighted fur following the original rig."""
import bpy,numpy as np,json
from pathlib import Path
scene=bpy.context.scene;body=bpy.data.objects["PAN-000027_FP_BODY_MASTER"];fur=bpy.data.objects["PAN-000027_FP_MASTER_FUR"];rig=bpy.data.objects["PAN-000027_RIG"]
assert len(rig.data.bones)==25 and len(bpy.data.actions)==15 and fur["master_only"]
def weights(o):
 n=len(o.data.vertices);s=np.zeros(n,np.float32);counts=np.zeros(n,np.int32)
 for v in o.data.vertices:
  for g in v.groups:s[v.index]+=g.weight;counts[v.index]+=g.weight>0
 err=float(np.max(np.abs(s-1)));assert np.all(counts<=4) and np.all(counts>=1) and err<.002,(o.name,err,counts.min(),counts.max())
 return {"vertices":n,"max_weight_error":err,"max_influences":int(counts.max())}
a=weights(body);b=weights(fur)
for t in rig.animation_data.nla_tracks:t.mute=True
def points(o):
 ev=o.evaluated_get(bpy.context.evaluated_depsgraph_get());me=ev.to_mesh()
 arr=np.empty(len(me.vertices)*3,np.float32);me.vertices.foreach_get("co",arr);arr=arr.reshape(-1,3)
 mat=np.asarray(ev.matrix_world,np.float64);p=arr@mat[:3,:3].T+mat[:3,3];ev.to_mesh_clear();assert np.isfinite(p).all();return p
rig.data.pose_position="REST";bpy.context.view_layer.update();br=points(body);fr=points(fur)
rig.data.pose_position="POSE"
records=[]
for name in ["idle","walk","drink","run","defense_display","rest","rise","death"]:
 action=bpy.data.actions[name];rig.animation_data.action=action
 if getattr(action,"slots",None) and len(action.slots)==1:rig.animation_data.action_slot=action.slots[0]
 start,end=action.frame_range
 for frac in (.24,.52,.82):
  f=float(start+(end-start)*frac);scene.frame_set(int(f),subframe=f-int(f));bpy.context.view_layer.update()
  bp=points(body);fp=points(fur)
  # Fur is linked to the original rig, not a static unanimated scene garnish.
  extend=max(float(np.max(bp.min(0)-fp.min(0))),float(np.max(fp.max(0)-bp.max(0))),0)
  bm=float(np.max(np.linalg.norm(bp-br,axis=1)));fm=float(np.max(np.linalg.norm(fp-fr,axis=1)))
  assert extend<.14 and bm>.001 and fm>.001,(name,frac,extend,bm,fm)
  records.append({"clip":name,"frame":round(f,3),"body_motion_max_m":bm,"fur_motion_max_m":fm,"fur_envelope_extension_m":extend})
out=Path(bpy.data.filepath).parent/"buffalo_master_qa.json";out.write_text(json.dumps({"body_skin":a,"fur_skin":b,"sampled_frames":len(records),"fur_max_envelope_extension_m":max(x["fur_envelope_extension_m"] for x in records),"records":records},indent=2)+"\n");print("BUFFALO_MASTER_QA",len(records),"animated poses; body/fibre weights valid")
