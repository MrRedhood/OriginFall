"""Author bounded facial performance clips on the actual candidate shape keys."""
import bpy
from mathutils import Vector
from mathutils.kdtree import KDTree
from pathlib import Path
body=next(o for o in bpy.context.scene.objects if o.type=="MESH" and o.name.endswith("_Skin"))
key=body.data.shape_keys
basis=key.key_blocks["Basis"]
tree=KDTree(len(basis.data))
for i,v in enumerate(basis.data):tree.insert(v.co,i)
tree.balance()
labels=["Smile","Anger","Sadness","Blink","MouthOpen"]
facial=[body]
# Carry actual skin-space displacement into the adjacent eyebrows and eyelashes.
# Only add morphs which measurably move that surface.
for o in bpy.context.scene.objects:
 if o.type!="MESH" or not any(o.name.endswith(x) for x in ("_Eyebrows","_Eyelashes")):continue
 if o.data.shape_keys:o.shape_key_clear()
 base=o.shape_key_add(name="Basis")
 nearest=[]
 for v in base.data:
  q=tree.find_n(v.co,4)
  weights=[1/max(1e-5,x[2])**2 for x in q];t=sum(weights)
  nearest.append([(x[1],w/t) for x,w in zip(q,weights)])
 for label in labels:
  source=key.key_blocks[label]
  ds=[]
  for q in nearest:
   d=sum(((source.data[i].co-basis.data[i].co)*w for i,w in q),Vector((0,0,0)))
   ds.append(d)
  if max((d.length for d in ds),default=0)<.00005:continue
  sh=o.shape_key_add(name=label)
  for i,d in enumerate(ds):sh.data[i].co=base.data[i].co+d
  sh.value=0
 if len(o.data.shape_keys.key_blocks)>1:facial.append(o)
 else:o.shape_key_clear()
clips={
 "Smile":("Smile",[(1,0),(10,.85),(37,.90),(50,0)]),
 "Anger":("Anger",[(1,0),(12,.84),(38,.72),(53,0)]),
 "Sadness":("Sadness",[(1,0),(20,.70),(55,.75),(72,0)]),
 "Blink":("Blink",[(1,0),(5,1),(10,0)]),
 "Speak":("MouthOpen",[(1,0),(5,.40),(8,.12),(12,.73),(16,.23),(21,.6),(25,0),(28,.48),(32,0)])
}
for o in facial:
 k=o.data.shape_keys;k.animation_data_clear();ad=k.animation_data_create()
 for name,(shape,frames) in clips.items():
  if shape not in k.key_blocks:continue
  a=bpy.data.actions.new(o.name+"_"+name);ad.action=a
  for frame,v in frames:
   k.key_blocks[shape].value=v;k.key_blocks[shape].keyframe_insert("value",frame=frame,group=shape)
  a.use_fake_user=True;ad.action=None
  tr=ad.nla_tracks.new();tr.name=name;tr.strips.new(name,int(a.frame_range[0]),a);tr.mute=True
  k.key_blocks[shape].value=0
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=bpy.data.filepath,compress=True)
print("FACIAL_CLIPS",Path(bpy.data.filepath).stem,len(clips),len(facial),flush=True)
