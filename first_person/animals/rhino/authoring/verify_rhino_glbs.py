"""Verify actual binary geometry, joint weights, PBR textures and action channels."""
from pathlib import Path
import struct,json,hashlib,io,sys,numpy as np
from PIL import Image
DT={5120:"i1",5121:"u1",5122:"<i2",5123:"<u2",5125:"<u4",5126:"<f4"}
WIDTH={"SCALAR":1,"VEC2":2,"VEC3":3,"VEC4":4,"MAT4":16}
CLIPS={"alert","death","drink","dust_scrape","graze_walk","hurt","idle","listen","rest","rise","rub_ground","run","startle_charge","trot","walk"}
def inspect(p):
 data=p.read_bytes();magic,v,size=struct.unpack_from("<4sII",data)
 assert (magic,v,size)==(b"glTF",2,len(data))
 n,t=struct.unpack_from("<II",data,12);assert t==0x4e4f534a
 j=json.loads(data[20:20+n]);n2,t2=struct.unpack_from("<II",data,20+n);assert t2==0x004e4942;buf=memoryview(data)[28+n:28+n+n2]
 def acc(i):
  a=j["accessors"][i];v=j["bufferViews"][a["bufferView"]];dt=np.dtype(DT[a["componentType"]]);w=WIDTH[a["type"]]
  x=np.ndarray((a["count"],w),dtype=dt,buffer=buf,offset=v.get("byteOffset",0)+a.get("byteOffset",0),strides=(v.get("byteStride",dt.itemsize*w),dt.itemsize))
  if a.get("normalized"):
   x=x.astype(float)/np.iinfo(dt).max
  return x
 assert len(j["skins"])==1 and len(j["skins"][0]["joints"])==25
 ibm=acc(j["skins"][0]["inverseBindMatrices"]);assert ibm.shape==(25,16) and np.isfinite(ibm).all()
 assert len(j["meshes"])==1 and sum("mesh" in n for n in j["nodes"])==1
 assert {a["name"] for a in j["animations"]}==CLIPS and len(j["animations"])==15
 tri_positions=[];hide_colors=[];horn_colors=[];eye_colors=[];tris=deg=vertices=0;lo=np.full(3,np.inf);hi=-lo.copy();maximum_weight_error=0
 for m in j["meshes"]:
  for pr in m["primitives"]:
   a=pr["attributes"];assert all(k in a for k in ("POSITION","NORMAL","TEXCOORD_0","COLOR_0","JOINTS_0","WEIGHTS_0"))
   assert "COLOR_1" not in a,"unexpected second vertex colour layer"
   material=j["materials"][pr["material"]]
   assert "baseColorTexture" not in material.get("pbrMetallicRoughness",{}),"unsupported mix/incorrect texture would recolor original vertex palette"
   pos=acc(a["POSITION"]);norm=acc(a["NORMAL"]);uv=acc(a["TEXCOORD_0"]);col=acc(a["COLOR_0"]);joints=acc(a["JOINTS_0"]);weights=acc(a["WEIGHTS_0"])
   for arr in (pos,norm,uv,col,weights):assert np.isfinite(arr).all()
   if "natural grey hide" in material["name"]:hide_colors.append(col[:,:3])
   if "keratin horns" in material["name"]:horn_colors.append(col[:,:3])
   if "natural eye cornea" in material["name"]:eye_colors.append(col[:,:3])
   assert len(pos)==len(joints)==len(weights) and joints.min()>=0 and joints.max()<25
   assert weights.min()>=-1e-7 and weights.max()<=1.00001
   e=float(np.max(np.abs(weights.sum(1)-1)));maximum_weight_error=max(maximum_weight_error,e);assert e<.002
   assert np.all(np.count_nonzero(weights>0,axis=1)<=4)
   idx=acc(pr["indices"]).reshape(-1,3).astype(np.int64);assert idx.min()>=0 and idx.max()<len(pos)
   tri_positions.append(pos[idx])
   cross=np.cross(pos[idx[:,1]].astype(np.float64)-pos[idx[:,0]],pos[idx[:,2]].astype(np.float64)-pos[idx[:,0]])
   deg+=int(np.count_nonzero((cross*cross).sum(1)<1e-18));tris+=len(idx);vertices+=len(pos);lo=np.minimum(lo,pos.min(0));hi=np.maximum(hi,pos.max(0))
 # Weld only equivalent exported positions across UV/material seams and
 # count actual separate anatomical components, not mesh-node labels.
 tri3=np.concatenate(tri_positions,axis=0)
 coords,inv=np.unique(np.rint(tri3.reshape(-1,3)*1e5).astype(np.int64),axis=0,return_inverse=True)
 parent=np.arange(len(coords))
 def find(x):
  while parent[x]!=x:parent[x]=parent[parent[x]];x=parent[x]
  return x
 for a,b,c in inv.reshape(-1,3):
  for x,y in ((a,b),(a,c)):
   x=find(x);y=find(y)
   if x!=y:parent[y]=x
 components=len({find(x) for x in range(len(coords))})
 assert components==12,(p.name,components)
 assert hide_colors and horn_colors and eye_colors
 hc=np.median(np.concatenate(hide_colors),axis=0);kc=np.median(np.concatenate(horn_colors),axis=0);ec=np.median(np.concatenate(eye_colors),axis=0)
 assert np.all((hc>.025)&(hc<.12)) and hc[0]>hc[2],(p,hc)
 assert kc[0]>hc[0] and kc[0]>kc[2] and ec[0]<.04,(p,kc,hc,ec)
 rec=json.loads(p.with_suffix(".json").read_text())
 assert 0<tris<=rec["cap"] and tris==rec["triangles"] and deg==0,(p,tris,deg,rec)
 # Asset-local mesh coordinates are Y-up and retain original standing rest stance.
 assert abs(lo[1])<.04,(p,lo)
 tex=[];tex_bytes=0
 for im in j.get("images",[]):
  view=j["bufferViews"][im["bufferView"]];off=view.get("byteOffset",0);b=buf[off:off+view["byteLength"]]
  pic=Image.open(io.BytesIO(b));tex.append(pic.size);tex_bytes+=len(b)
 assert tex and max(max(s) for s in tex)<=rec["texture_cap"]
 assert sum("normalTexture" in m for m in j["materials"])>=2 and any("metallicRoughnessTexture" in m.get("pbrMetallicRoughness",{}) for m in j["materials"])
 assert all(0<=m.get("pbrMetallicRoughness",{}).get("roughnessFactor",1)<=1 for m in j["materials"])
 durations={}
 for anim in j["animations"]:
  assert len(anim["channels"])>=25
  max_t=0;has_motion=False
  for sa in anim["samplers"]:
   times=acc(sa["input"]).reshape(-1);out=acc(sa["output"])
   assert np.isfinite(times).all() and np.isfinite(out).all() and np.all(np.diff(times)>0)
   max_t=max(max_t,float(times[-1]-times[0]));has_motion |= len(out)>1 and float(np.max(np.abs(out-out[0])))>1e-5
  assert max_t>.05 and has_motion,(anim["name"],max_t,has_motion)
  durations[anim["name"]]=round(max_t,4)
 return {"id":p.stem,"triangles":tris,"vertices":vertices,"degenerate_triangles":deg,"anatomical_components":components,"joint_count":25,"max_weight_sum_error":maximum_weight_error,"poses":durations,"hide_median_linear_rgb":hc.tolist(),"horn_median_linear_rgb":kc.tolist(),"eye_median_linear_rgb":ec.tolist(),"bounds":[lo.round(5).tolist(),hi.round(5).tolist()],"max_texture_px":max(max(s) for s in tex),"texture_bytes":tex_bytes,"bytes":len(data),"sha256":hashlib.sha256(data).hexdigest()}
if __name__=="__main__":
 r=Path(__file__).resolve().parent/"candidates";reports=[inspect(p) for p in sorted(r.glob("*_FP_R?.glb"))];assert len(reports)==3
 (r/"rhino_binary_qa.json").write_text(json.dumps(reports,indent=2)+"\n")
 for q in reports:print(q["id"],q["triangles"],q["max_weight_sum_error"],q["bytes"])
 print("RHINO_FP_BINARY_QA",len(reports),"failures=0")
