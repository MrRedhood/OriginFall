"""Verify adult source rigs, motion, exposed mesh, and original identity."""
import bpy,sys,json,math,hashlib
from pathlib import Path
from mathutils import Vector
args=sys.argv[sys.argv.index("--")+1:]
original=Path(args[0]);output=Path(args[1]);id=Path(bpy.data.filepath).stem
def sig(r):
 return [[b.name,b.parent.name if b.parent else None,[round(float(x),7) for row in b.matrix_local for x in row],round(b.length,7)] for b in r.data.bones]
rig=next(o for o in bpy.context.scene.objects if o.type=="ARMATURE")
body=next(o for o in bpy.context.scene.objects if o.name.endswith("_Skin"))
def motion(r):
 out={}
 for a in bpy.data.actions:
  if a.name not in {id+"_"+n for n in ["Idle","Walk","Run","Wave"]}:continue
  out[a.name]=[[f.data_path,f.array_index,[[round(float(x),6) for x in p.co] for p in f.keyframe_points]] for f in a.fcurves]
 return out
new_sig=sig(rig);new_motion=motion(rig);assert len(new_sig)==53 and len(new_motion)==4
assert body["story_id"]==id and body["story_age"] in (18,24,28)
assert set(k.name for k in body.data.shape_keys.key_blocks)=={"Basis","Smile","Anger","Sadness","Blink","MouthOpen"}
meshes=[o for o in bpy.context.scene.objects if o.type=="MESH"]
assert all(any(m.type=="ARMATURE" and m.object==rig for m in o.modifiers) for o in meshes)
assert all(math.isfinite(x) for o in meshes for v in o.data.vertices for x in v.co)
assert len([o for o in meshes if "DrapedSkirt" in o.name])==(0 if id=="OFST-OM-A" else 1)
assert all(im.packed_file or im.name=="Render Result" for im in bpy.data.images if im.users and im.source=="FILE")
# Measure actual deformed bounds and edge length change for every sampled action.
# This is a numerical diagnostic; not a claim of garment collision/cloth simulation.
scene=bpy.context.scene
for tr in rig.animation_data.nla_tracks:tr.mute=True
for obj in meshes:
 for m in obj.modifiers:
  if m.type=="SUBSURF":m.show_viewport=False
rig.data.pose_position="REST";bpy.context.view_layer.update()
dg=bpy.context.evaluated_depsgraph_get()
baselines={}
for o in meshes:
 e=o.evaluated_get(dg);m=e.data;edges=[tuple(x.vertices) for x in m.edges];lens=[(m.vertices[a].co-m.vertices[b].co).length for a,b in edges];baselines[o.name]=(edges,lens)
rig.data.pose_position="POSE"
samples=[];worst=0
for name in ["Idle","Walk","Run","Wave"]:
 act=bpy.data.actions[id+"_"+name];rig.animation_data.action=act
 for t in [0,.25,.5,.75,1]:
  frame=round(act.frame_range[0]+t*(act.frame_range[1]-act.frame_range[0]));scene.frame_set(frame);bpy.context.view_layer.update();dg=bpy.context.evaluated_depsgraph_get()
  ratio=0;bad=0;checked=0;worst_object="";large_ratio=0;large_bad=0;large_checked=0
  for o in meshes:
   m=o.evaluated_get(dg).data;edges,lens=baselines[o.name]
   for (a,b),l in zip(edges,lens):
    if l<.0002:continue
    q=(m.vertices[a].co-m.vertices[b].co).length/l
    assert math.isfinite(q)
    if q>ratio:ratio=q;worst_object=o.name
    bad+=q>2;checked+=1
    if l>.001:large_ratio=max(large_ratio,q);large_bad+=q>2;large_checked+=1
  samples.append({"clip":name,"frame":frame,"max_edge_stretch":ratio,"edges_over_2x":bad,"edges_checked":checked,"worst_object":worst_object,"edges_above_1mm":large_checked,"above_1mm_edges_over_2x":large_bad,"above_1mm_max_stretch":large_ratio});worst=max(worst,ratio)
# Reopen the exact original published master, compare actual rig matrices & motion keys.
bpy.ops.wm.open_mainfile(filepath=str(original))
oldrig=next(o for o in bpy.context.scene.objects if o.type=="ARMATURE")
old_sig=sig(oldrig)
assert len(old_sig)==len(new_sig) and all(n[:2]==o[:2] for n,o in zip(new_sig,old_sig))
max_matrix_delta=max(abs(a-b) for n,o in zip(new_sig,old_sig) for a,b in zip(n[2],o[2]));max_length_delta=max(abs(n[3]-o[3]) for n,o in zip(new_sig,old_sig))
print("RIG_DELTA",id,max_matrix_delta,max_length_delta,flush=True)
assert max_matrix_delta<1e-5 and max_length_delta<1e-5,"rig rest transforms changed"
old_motion=motion(oldrig)
assert set(new_motion)==set(old_motion)
max_curve_delta=0
for name in new_motion:
 assert len(new_motion[name])==len(old_motion[name])
 for n,o in zip(new_motion[name],old_motion[name]):
  assert n[:2]==o[:2] and len(n[2])==len(o[2])
  max_curve_delta=max(max_curve_delta,max(abs(a-b) for x,y in zip(n[2],o[2]) for a,b in zip(x,y)))
print("CURVE_DELTA",max_curve_delta,flush=True)
assert max_curve_delta<1e-5
result={"id":id,"bones":len(new_sig),"same_original_rest_bones":True,"same_original_body_action_curves_within_1e5":True,"max_bone_matrix_delta":max_matrix_delta,"max_bone_length_delta":max_length_delta,"max_motion_curve_delta":max_curve_delta,"motion_samples":samples,"max_sampled_edge_stretch":worst,"mesh_objects":len(meshes)}
output.write_text(json.dumps(result,indent=2)+"\n")
print("MASTER_REFERENCE_QA",id,len(samples),worst,flush=True)
