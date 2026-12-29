"""Independent Blender import: evaluate all preserved action clips on actual runtime skins."""
import bpy,sys,json,numpy as np
from pathlib import Path
p=Path(sys.argv[sys.argv.index("--")+1]).resolve()
bpy.ops.object.select_all(action="SELECT");bpy.ops.object.delete(use_global=False)
for a in list(bpy.data.actions):bpy.data.actions.remove(a)
bpy.ops.import_scene.gltf(filepath=str(p))
rig=next(o for o in bpy.context.scene.objects if o.type=="ARMATURE")
body=next(o for o in bpy.context.scene.objects if o.type=="MESH" and "_FP_R" in o.name and "BRISTLES" not in o.name)
groom=next((o for o in bpy.context.scene.objects if o.type=="MESH" and "BRISTLES" in o.name),None)
assert (groom is not None)==("R2" not in p.stem)
assert len(rig.data.bones)==25
tracks={t.name:t.strips[0].action for t in rig.animation_data.nla_tracks}
assert len(tracks)==15
for t in rig.animation_data.nla_tracks:t.mute=True
scene=bpy.context.scene
def eval_world(obj):
 de=bpy.context.evaluated_depsgraph_get();ev=obj.evaluated_get(de);me=ev.to_mesh()
 arr=np.empty(len(me.vertices)*3,np.float32);me.vertices.foreach_get("co",arr)
 arr=arr.reshape(-1,3);mat=np.asarray(ev.matrix_world,np.float64);result=arr@mat[:3,:3].T+mat[:3,3]
 ev.to_mesh_clear();return result
rig.data.pose_position="REST";bpy.context.view_layer.update();rest=eval_world(body);groom_rest=eval_world(groom) if groom else None
E=np.empty(len(body.data.edges)*2,np.int32);body.data.edges.foreach_get("vertices",E);E=E.reshape(-1,2)
lengths=np.linalg.norm(rest[E[:,0]]-rest[E[:,1]],axis=1);mask=lengths>.012
E=E[mask];lengths=lengths[mask];assert len(E)>0
orig_span=rest.max(0)-rest.min(0);orig_diag=np.linalg.norm(orig_span)
rig.data.pose_position="POSE";results=[]
for name,action in sorted(tracks.items()):
 rig.animation_data.action=action
 # Blender 4.3 slotted actions retain one compatible object slot.
 if getattr(action,"slots",None) and len(action.slots)==1:
  rig.animation_data.action_slot=action.slots[0]
 start,end=map(float,action.frame_range)
 for frac in (.0,.22,.47,.72,1.0):
  f=start+(end-start)*frac;scene.frame_set(int(f),subframe=f-int(f));bpy.context.view_layer.update();P=eval_world(body)
  assert P.shape==rest.shape and np.isfinite(P).all()
  ratios=np.linalg.norm(P[E[:,0]]-P[E[:,1]],axis=1)/lengths
  span=P.max(0)-P.min(0);q=float(np.quantile(ratios,.999));maxr=float(ratios.max());frac2=float(np.mean(ratios>2))
  rec={"clip":name,"frame":round(f,3),"max_stretch":maxr,"p999_stretch":q,"fraction_over_2":frac2,"ground_min_m":float(P[:,2].min()),"diagonal_ratio":float(np.linalg.norm(span)/orig_diag)}
  if groom:
   gp=eval_world(groom);assert gp.shape==groom_rest.shape and np.isfinite(gp).all()
   ext=max(float(np.max(P.min(0)-gp.min(0))),float(np.max(gp.max(0)-P.max(0))),0.0)
   mm=float(np.max(np.linalg.norm(gp-groom_rest,axis=1)))
   rec["bristles_envelope_extension_m"]=ext;rec["bristles_motion_max_m"]=mm
   assert ext<.30,(p.name,rec)
  results.append(rec)
  assert rec["diagonal_ratio"]<1.8 and maxr<4.0 and q<2.5 and frac2<.005 and -.04<rec["ground_min_m"]<(.35 if name in ("charge","forage_step") else .07),(p.name,rec)
if groom:assert max(x["bristles_motion_max_m"] for x in results)>.05
path=p.with_name(p.stem+"_pose_qa.json");path.write_text(json.dumps({"id":p.stem,"tested_frames":len(results),"edges_per_frame":len(E),"max_stretch":max(x["max_stretch"] for x in results),"max_p999":max(x["p999_stretch"] for x in results),"max_fraction_over_2":max(x["fraction_over_2"] for x in results),"min_ground_m":min(x["ground_min_m"] for x in results),"max_ground_m":max(x["ground_min_m"] for x in results),"records":results},indent=2)+"\n")
print("BOAR_POSE_QA",p.stem,len(results),"frames",len(E),"edges",max(x["max_stretch"] for x in results),"max ratio",max(x["fraction_over_2"] for x in results),"fraction >2",flush=True)
