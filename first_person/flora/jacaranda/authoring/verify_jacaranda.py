"""Verify actual facility GLBs and compare binary geometry to Blender receipts."""
import json,math,struct,hashlib,io,sys
from pathlib import Path
import numpy as np
from PIL import Image
DT={5121:"u1",5123:"<u2",5125:"<u4",5126:"<f4"}
W={"SCALAR":1,"VEC2":2,"VEC3":3,"VEC4":4}
def matrix(n):
 if "matrix" in n:return np.array(n["matrix"],dtype=float).reshape(4,4).T
 q=n.get("rotation",[0,0,0,1]);x,y,z,w=q
 r=np.array([[1-2*(y*y+z*z),2*(x*y-z*w),2*(x*z+y*w)],[2*(x*y+z*w),1-2*(x*x+z*z),2*(y*z-x*w)],[2*(x*z-y*w),2*(y*z+x*w),1-2*(x*x+y*y)]])
 m=np.eye(4);m[:3,:3]=r@np.diag(n.get("scale",[1,1,1]));m[:3,3]=n.get("translation",[0,0,0]);return m
def read_static(p):
 b=p.read_bytes();magic,version,sz=struct.unpack_from("<4sII",b)
 assert (magic,version,sz)==(b"glTF",2,len(b))
 n,t=struct.unpack_from("<II",b,12);assert t==0x4e4f534a
 j=json.loads(b[20:20+n]);start=20+n;bs,bt=struct.unpack_from("<II",b,start);assert bt==0x004e4942;buf=memoryview(b)[start+8:start+8+bs]
 def acc(i):
  a=j["accessors"][i];v=j["bufferViews"][a["bufferView"]];dt=np.dtype(DT[a["componentType"]]);width=W[a["type"]]
  return np.ndarray((a["count"],width),dtype=dt,buffer=buf,offset=v.get("byteOffset",0)+a.get("byteOffset",0),strides=(v.get("byteStride",dt.itemsize*width),dt.itemsize))
 tri=deg=0;lo=np.array([np.inf]*3);hi=-lo;meshnodes=0;zones=set()
 def visit(i,parent):
  nonlocal tri,deg,lo,hi,meshnodes
  node=j["nodes"][i];m=parent@matrix(node);assert np.isfinite(m).all()
  if "mesh" in node:
   meshnodes+=1;zones.add(node.get("extras",{}).get("zone","unknown"))
   for pr in j["meshes"][node["mesh"]]["primitives"]:
    pos=acc(pr["attributes"]["POSITION"]);idx=acc(pr["indices"]).reshape(-1,3).astype(np.int64)
    assert np.isfinite(pos).all() and idx.min()>=0 and idx.max()<len(pos)
    out=pos@m[:3,:3].T+m[:3,3];lo=np.minimum(lo,out.min(0));hi=np.maximum(hi,out.max(0))
    d=np.cross(out[idx[:,1]]-out[idx[:,0]],out[idx[:,2]]-out[idx[:,0]])
    deg+=np.count_nonzero((d*d).sum(1)<1e-18);tri+=len(idx)
  for k in node.get("children",[]):visit(k,m)
 for i in j["scenes"][j.get("scene",0)]["nodes"]:visit(i,np.eye(4))
 tex=[];total_tex=0;alpha_ranges=[]
 for image in j.get("images",[]):
  v=j["bufferViews"][image["bufferView"]];off=v.get("byteOffset",0);length=v["byteLength"]
  pic=Image.open(io.BytesIO(buf[off:off+length]));tex.append(pic.size);total_tex+=length
  if "A" in pic.getbands():
   a=np.array(pic.getchannel("A"));rgb=np.asarray(pic.convert("RGB"),dtype=np.float32)/255;solid=rgb[a>153]
   purple=(solid[:,2]>solid[:,0]*1.035)&(solid[:,2]>solid[:,1]*1.075)
   alpha_ranges.append({"transparent":float((a<32).mean()),"opaque":float((a>128).mean()),"purple_fraction":float(purple.mean()),"median_rgb":np.median(solid,axis=0).tolist()})
 rec=json.loads(p.with_suffix(".json").read_text())
 normal_count=sum("normalTexture" in mat for mat in j.get("materials",[]))
 rough_count=sum("metallicRoughnessTexture" in mat.get("pbrMetallicRoughness",{}) for mat in j.get("materials",[]))
 maxpx=max(max(w,h) for w,h in tex)
 assert tri==rec["triangles"] and 0<tri<=rec["cap"],(p,tri,rec)
 assert deg==0,(p,deg)
 assert abs(lo[1])<.001,(p,lo)
 assert maxpx<=rec["texture_cap"],(p,maxpx)
 if rec["tier"]=="R2":
  mats=[m for m in j.get("materials",[]) if "Jacaranda far impostor" in m.get("name","")]
  assert len(mats)==3 and tri==6 and rec["impostor_views"]==3 and rec["far_only"] and len(alpha_ranges)==3
 else:
  assert normal_count and rough_count and rec["clusters"]>0
  mats=[m for m in j.get("materials",[]) if "Jacaranda panicle atlas" in m.get("name","")]
  assert len(mats)==1
 assert all(m.get("alphaMode")=="MASK" and m.get("doubleSided") and m.get("alphaCutoff")==.38 for m in mats)
 assert all(.1<x["transparent"]<.95 and .02<x["opaque"]<.9 and x["purple_fraction"]>.55 and x["median_rgb"][1]<.82 for x in alpha_ranges),alpha_ranges
 return {"id":p.stem,"triangles":tri,"degenerate_triangles":int(deg),"bounds_min":lo.round(5).tolist(),"bounds_max":hi.round(5).tolist(),"max_texture_px":maxpx,"bytes":len(b),"sha256":hashlib.sha256(b).hexdigest(),"normal_materials":normal_count,"rough_materials":rough_count,"alpha_ranges":alpha_ranges,"alpha_cutoff":.38,"clusters":rec["clusters"],"impostor_views":rec.get("impostor_views",0),"far_only":rec.get("far_only",False)}
if __name__=="__main__":
 root=Path(__file__).resolve().parent
 report=[read_static(p) for p in sorted((root/"candidates").glob("*.glb"))]
 expected=3
 assert len(report)==expected
 (root/"jacaranda_binary_qa.json").write_text(json.dumps(report,indent=2)+"\n")
 for r in report:print(json.dumps(r))
 print("JACARANDA_BINARY_QA",len(report),"failures=0")
