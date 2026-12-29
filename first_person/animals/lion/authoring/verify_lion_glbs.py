"""Verify actual binary geometry, joint weights, PBR textures and action channels."""
from pathlib import Path
import struct,json,hashlib,io,sys,numpy as np
from PIL import Image
DT={5120:"i1",5121:"u1",5122:"<i2",5123:"<u2",5125:"<u4",5126:"<f4"}
WIDTH={"SCALAR":1,"VEC2":2,"VEC3":3,"VEC4":4,"MAT4":16}
CLIPS={"alert","social_rub","death","drink","groom","hurt","idle","pounce","roar_pose","rest","rise","run","stalk","trot","walk"}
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
 assert 1<=len(j["skins"])<=2 and all(len(s["joints"])==23 for s in j["skins"])
 ibm=acc(j["skins"][0]["inverseBindMatrices"]);assert ibm.shape==(23,16) and np.isfinite(ibm).all()
 expected_meshes=1 if "R2" in p.stem else 2
 assert len(j["meshes"])==expected_meshes and sum("mesh" in n for n in j["nodes"])==expected_meshes
 assert {a["name"] for a in j["animations"]}==CLIPS and len(j["animations"])==15
 coat_colors=[];mane_colors=[];tris=deg=vertices=0;lo=np.full(3,np.inf);hi=-lo.copy();maximum_weight_error=0
 for m in j["meshes"]:
  for pr in m["primitives"]:
   a=pr["attributes"];assert all(k in a for k in ("POSITION","NORMAL","COLOR_0","JOINTS_0","WEIGHTS_0"))
   assert "COLOR_1" not in a
   material=j["materials"][pr["material"]]
   if "fibre" not in j["materials"][pr["material"]].get("name","").lower():assert "TEXCOORD_0" in a
   pos=acc(a["POSITION"]);norm=acc(a["NORMAL"]);uv=acc(a["TEXCOORD_0"]) if "TEXCOORD_0" in a else np.zeros((len(pos),2));col=acc(a["COLOR_0"]);joints=acc(a["JOINTS_0"]);weights=acc(a["WEIGHTS_0"])
   for arr in (pos,norm,uv,col,weights):assert np.isfinite(arr).all()
   if material["name"]=="Lion natural tawny coat":coat_colors.append(col[:,:3])
   if material["name"]=="Lion mane directional fibre surface":mane_colors.append(col[:,:3])
   assert len(pos)==len(joints)==len(weights) and joints.min()>=0 and joints.max()<23
   assert weights.min()>=-1e-7 and weights.max()<=1.00001
   e=float(np.max(np.abs(weights.sum(1)-1)));maximum_weight_error=max(maximum_weight_error,e);assert e<.002
   assert np.all(np.count_nonzero(weights>0,axis=1)<=4)
   idx=acc(pr["indices"]).reshape(-1,3).astype(np.int64);assert idx.min()>=0 and idx.max()<len(pos)
   cross=np.cross(pos[idx[:,1]].astype(np.float64)-pos[idx[:,0]],pos[idx[:,2]].astype(np.float64)-pos[idx[:,0]])
   deg+=int(np.count_nonzero((cross*cross).sum(1)<1e-18));tris+=len(idx);vertices+=len(pos);lo=np.minimum(lo,pos.min(0));hi=np.maximum(hi,pos.max(0))
 assert coat_colors and mane_colors
 coat=np.concatenate(coat_colors,axis=0);mane=np.concatenate(mane_colors,axis=0);median=np.median(coat,axis=0);mane_median=np.median(mane,axis=0);rr,gg,bb=coat.T
 orange=float(np.mean((rr>.14)&(rr>gg*1.35)&(gg>bb*1.20)));white=float(np.mean((gg>.20)&(bb>.10)&(rr-gg<.26)))
 mr,mg,mb=mane.T;dark=float(np.mean((mr<.18)&(mg<.11)&(mb<.065)))
 assert np.all(median>np.array([.13,.055,.016])) and np.all(median<np.array([.34,.19,.10])) and orange>.48,(p.name,median,orange)
 assert np.all(mane_median>np.array([.03,.014,.006])) and np.all(mane_median<np.array([.16,.095,.06])) and dark>.72 and median[0]>mane_median[0]*1.35,(p.name,median,mane_median,dark)
 rec=json.loads(p.with_suffix(".json").read_text())
 assert 0<tris<=rec["cap"] and tris==rec["triangles"] and deg==0,(p,tris,deg,rec)
 # Asset-local mesh coordinates are Y-up and retain original standing rest stance.
 assert abs(lo[1])<.06,(p,lo)
 tex=[];tex_bytes=0
 for im in j.get("images",[]):
  view=j["bufferViews"][im["bufferView"]];off=view.get("byteOffset",0);b=buf[off:off+view["byteLength"]]
  pic=Image.open(io.BytesIO(b));tex.append(pic.size);tex_bytes+=len(b)
 assert tex and max(max(s) for s in tex)<=rec["texture_cap"]
 assert any("normalTexture" in m for m in j["materials"])
 # Exact authored coat colour is carried by COLOR_0, never multiplied a second time.
 assert all("baseColorTexture" not in m.get("pbrMetallicRoughness",{}) for m in j["materials"]),(p,"unexpected duplicate coat texture")
 assert any("metallicRoughnessTexture" in m.get("pbrMetallicRoughness",{}) for m in j["materials"])
 durations={}
 for anim in j["animations"]:
  assert len(anim["channels"])>=23
  max_t=0;has_motion=False
  for sa in anim["samplers"]:
   times=acc(sa["input"]).reshape(-1);out=acc(sa["output"])
   assert np.isfinite(times).all() and np.isfinite(out).all() and np.all(np.diff(times)>0)
   max_t=max(max_t,float(times[-1]-times[0]));has_motion |= len(out)>1 and float(np.max(np.abs(out-out[0])))>1e-5
  assert max_t>.05 and has_motion,(anim["name"],max_t,has_motion)
  durations[anim["name"]]=round(max_t,4)
 return {"id":p.stem,"triangles":tris,"vertices":vertices,"degenerate_triangles":deg,"joint_count":23,"max_weight_sum_error":maximum_weight_error,"poses":durations,"lion_body_palette":{"median_linear_rgb":median.tolist(),"mane_median_linear_rgb":mane_median.tolist(),"tawny_fraction":orange,"cream_fraction":white,"dark_mane_fraction":dark},"bounds":[lo.round(5).tolist(),hi.round(5).tolist()],"max_texture_px":max(max(s) for s in tex),"texture_bytes":tex_bytes,"bytes":len(data),"sha256":hashlib.sha256(data).hexdigest()}
if __name__=="__main__":
 r=Path(__file__).resolve().parent/"candidates";reports=[inspect(p) for p in sorted(r.glob("*_FP_R?.glb"))];assert len(reports)==3
 (r/"lion_binary_qa.json").write_text(json.dumps(reports,indent=2)+"\n")
 for q in reports:print(q["id"],q["triangles"],q["max_weight_sum_error"],q["bytes"])
 print("LION_FP_BINARY_QA",len(reports),"failures=0")
