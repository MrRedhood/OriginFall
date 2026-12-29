"""Fingerprint source identity, rest skeleton and authored native action data."""
import bpy,json,sys,hashlib
from pathlib import Path
rig=bpy.data.objects["FAU-000003_RIG"]
def vector(v):return [round(float(x),7) for x in v]
def matrix(m):return [vector(row) for row in m]
data={"bones":[{"name":b.name,"parent":b.parent.name if b.parent else None,"matrix":matrix(b.matrix_local),"head":vector(b.head_local),"tail":vector(b.tail_local),"use_deform":b.use_deform} for b in rig.data.bones],"actions":[]}
for a in sorted(bpy.data.actions,key=lambda a:a.name):
 curves=[]
 for c in sorted(a.fcurves,key=lambda c:(c.data_path,c.array_index)):
  pts=[{"co":vector(k.co),"left":vector(k.handle_left),"right":vector(k.handle_right),"interpolation":k.interpolation} for k in c.keyframe_points]
  curves.append({"path":c.data_path,"index":c.array_index,"extrapolation":c.extrapolation,"keys":pts})
 data["actions"].append({"name":a.name,"frames":vector(a.frame_range),"curves":curves})
assert len(data["bones"])==23 and len(data["actions"])==15 and all(a["curves"] for a in data["actions"])
fingerprint=hashlib.sha256(json.dumps(data,sort_keys=True,separators=(",",":")).encode()).hexdigest()
bone_signature=hashlib.sha256(json.dumps(data["bones"],sort_keys=True,separators=(",",":")).encode()).hexdigest()
action_signature=hashlib.sha256(json.dumps(data["actions"],sort_keys=True,separators=(",",":")).encode()).hexdigest()
path=Path(sys.argv[sys.argv.index('--')+1]);path.write_text(json.dumps({"rig_actions_sha256":fingerprint,"bone_signature":bone_signature,"action_signature":action_signature,"bones":23,"action_count":15,"curve_count":sum(len(a["curves"]) for a in data["actions"])},indent=2)+"\n");print("RIG_SIGNATURE",fingerprint)
