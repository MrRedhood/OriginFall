"""Validate actual binary glTF artist candidates, not source spreadsheet estimates."""
from pathlib import Path
import struct,json,io,math,hashlib,sys
import numpy as np
from PIL import Image
CAPS={"R0":(60000,2048),"R1":(18000,1024),"R2":(4500,512)}
DT={5120:"i1",5121:"u1",5122:"<i2",5123:"<u2",5125:"<u4",5126:"<f4"}
WIDTH={"SCALAR":1,"VEC2":2,"VEC3":3,"VEC4":4,"MAT4":16}
def examine(p):
 b=p.read_bytes();magic,ver,length=struct.unpack_from("<4sII",b)
 assert magic==b"glTF" and ver==2 and length==len(b),p
 n,kind=struct.unpack_from("<II",b,12);assert kind==0x4e4f534a
 j=json.loads(b[20:20+n]); start=20+n;sz,kind=struct.unpack_from("<II",b,start);assert kind==0x004e4942
 data=memoryview(b)[start+8:start+8+sz];tier=p.stem.split("_")[-1]
 max_tri,max_tex=CAPS[tier]
 def read(i):
  a=j["accessors"][i]
  dtype=np.dtype(DT[a["componentType"]]);width=WIDTH[a["type"]]
  def raw(view,offset,count,columns,dt):
   v=j["bufferViews"][view];stride=v.get("byteStride",dt.itemsize*columns)
   return np.ndarray(shape=(count,columns),dtype=dt,buffer=data,offset=v.get("byteOffset",0)+offset,strides=(stride,dt.itemsize)).copy()
  arr=raw(a["bufferView"],a.get("byteOffset",0),a["count"],width,dtype) if "bufferView" in a else np.zeros((a["count"],width),dtype=dtype)
  if "sparse" in a:
   sp=a["sparse"];idx=sp["indices"];val=sp["values"];ix=raw(idx["bufferView"],idx.get("byteOffset",0),sp["count"],1,np.dtype(DT[idx["componentType"]])).reshape(-1)
   arr[ix]=raw(val["bufferView"],val.get("byteOffset",0),sp["count"],width,dtype)
  if a.get("normalized") and dtype.kind in "iu":arr=arr.astype(float)/np.iinfo(dtype).max
  return arr.copy()
 triangles=vertices=deg=badweights=badjoints=0;morphs=set();max_joint=max(len(s["joints"]) for s in j["skins"])
 for mesh in j["meshes"]:
  morphs.update(mesh.get("extras",{}).get("targetNames",[]))
  for pr in mesh["primitives"]:
   at=pr["attributes"];assert "POSITION" in at and "JOINTS_0" in at and "WEIGHTS_0" in at,(p,at)
   pos=read(at["POSITION"]);w=read(at["WEIGHTS_0"]); joints=read(at["JOINTS_0"])
   assert np.isfinite(pos).all() and np.isfinite(w).all(),p
   assert len(pos)==len(w)==len(joints)
   badweights+=np.count_nonzero(np.abs(w.sum(axis=1)-1)>1e-3)
   badjoints+=np.count_nonzero((joints<0)|(joints>=max_joint))
   ids=read(pr["indices"]).reshape(-1,3).astype(np.int64);assert ids.max()<len(pos) and ids.min()>=0
   d=np.cross(pos[ids[:,1]]-pos[ids[:,0]],pos[ids[:,2]]-pos[ids[:,0]])
   deg+=np.count_nonzero((d*d).sum(axis=1)<1e-18)
   triangles+=len(ids);vertices+=len(pos)
   for target in pr.get("targets",[]):
    assert np.any(np.abs(read(target["POSITION"]))>1e-7),("empty morph",p)
 textures=[]
 for img in j.get("images",[]):
  v=j["bufferViews"][img["bufferView"]]
  raw=data[v.get("byteOffset",0):v.get("byteOffset",0)+v["byteLength"]]
  image=Image.open(io.BytesIO(raw));textures.append((image.width,image.height,len(raw)))
 names=set()
 for a in j.get("animations",[]):
  names.add(a["name"])
  moving=0
  for ch in a["channels"]:
   sam=a["samplers"][ch["sampler"]];v=read(sam["output"]);times=read(sam["input"]).flatten()
   assert len(times)>0 and np.isfinite(v).all() and np.isfinite(times).all() and np.all(np.diff(times)>0),p
   if len(v)>1 and np.max(np.abs(v-v[0]))>1e-5:moving+=1
  assert moving>0,("static animation",a["name"],p)
 failures=[]
 if triangles>max_tri:failures.append("triangle cap")
 if max(max(w,h) for w,h,_ in textures)>max_tex:failures.append("texture cap")
 if badweights:failures.append("weight sums")
 if badjoints:failures.append("joint index")
 if deg:failures.append("degenerate triangles")
 expected_names={"Idle","Walk","Run","Wave"}|({"Smile","Anger","Sadness","Blink","Speak"} if tier=="R0" else set())
 if names!=expected_names:failures.append("animation names")
 if tier=="R0" and morphs!={"Smile","Anger","Sadness","Blink","MouthOpen"}:failures.append("morphs")
 if tier!="R0" and morphs:failures.append("unexpected low tier morphs")
 return {"file":p.name,"sha256":hashlib.sha256(b).hexdigest(),"bytes":len(b),"triangles":int(triangles),"vertices":int(vertices),"skin_joints":max_joint,"skin_weight_failures":int(badweights),"joint_failures":int(badjoints),"degenerate_triangles":int(deg),"animation_names":sorted(names),"morph_names":sorted(morphs),"images":len(textures),"max_texture_px":max(max(w,h) for w,h,_ in textures),"embedded_texture_bytes":sum(x[2] for x in textures),"failures":failures}
def main():
 paths=[]
 for a in sys.argv[1:] or ["runtime"]:
  p=Path(a);paths.extend(sorted(p.glob("*.glb")) if p.is_dir() else [p])
 results=[examine(p) for p in paths]
 for r in results:print(json.dumps(r))
 Path("runtime_binary_qa.json").write_text(json.dumps(results,indent=2)+"\n")
 errors=sum(len(r["failures"]) for r in results)
 print(f"STORY_BINARY_QA files={len(results)} failures={errors}")
 sys.exit(bool(errors))
if __name__=="__main__":main()
