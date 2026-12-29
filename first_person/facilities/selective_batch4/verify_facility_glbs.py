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
 tex=[];total_tex=0
 for image in j.get("images",[]):
  v=j["bufferViews"][image["bufferView"]];off=v.get("byteOffset",0);length=v["byteLength"]
  pic=Image.open(io.BytesIO(buf[off:off+length]));tex.append(pic.size);total_tex+=length
 assert tri>0 and tri<=120000 and deg==0
 assert max(max(w,h) for w,h in tex)<=512
 meta=p.parent/("hospital_pilot_metadata.json" if "000039" in p.name else "facility_metadata.json")
 receipts=p.parent/("hospital_runtime_receipt.json" if "000039" in p.name else "facility_runtime_receipt.json")
 meta=json.loads(meta.read_text());rec=json.loads(receipts.read_text())
 assert tri==rec["triangles"],(p,tri,rec["triangles"])
 assert meshnodes==rec["static_zone_material_batches"]
 assert len(zones)>2 and "unknown" not in zones
 pbr=json.loads((p.parent/"facility_pbr_receipt.json").read_text())
 assert pbr["license"]=="CC0-1.0" and pbr["provider"]=="Poly Haven"
 normal_count=sum("normalTexture" in mat for mat in j.get("materials",[]))
 rough_count=sum("metallicRoughnessTexture" in mat.get("pbrMetallicRoughness",{}) for mat in j.get("materials",[]))
 assert len(pbr["materials"])>0 and normal_count>=len(pbr["materials"]) and rough_count>=len(pbr["materials"]),(p,normal_count,rough_count,pbr)
 return {"id":p.stem,"bytes":len(b),"sha256":hashlib.sha256(b).hexdigest(),"triangles":int(tri),"degenerate_triangles":int(deg),"mesh_batches":meshnodes,"zones":sorted(zones),"actual_bounds_y_up_m":{"min":lo.round(4).tolist(),"max":hi.round(4).tolist(),"width_depth_height":[round(float(hi[0]-lo[0]),4),round(float(hi[2]-lo[2]),4),round(float(hi[1]-lo[1]),4)]},"original_nominal_width_depth_m":meta["existing_nominal_footprint_m"],"textures":len(tex),"texture_max_px":max(max(w,h) for w,h in tex),"embedded_texture_bytes":total_tex,"rooms":len(meta["rooms"]),"collision_boxes":len(meta["collision_aabbs"]),"accessible_floors":meta["accessible_floors"],"licensed_pbr_materials":len(pbr["materials"]),"actual_normal_mapped_materials":normal_count,"actual_roughness_mapped_materials":rough_count}
def main():
 root=Path(__file__).resolve().parent
 paths=[Path(p) for p in sys.argv[1:]] if len(sys.argv)>1 else sorted(root.glob("*_pilot/*.glb"))
 report=[read_static(p) for p in paths]
 for r in report:print(json.dumps(r))
 (root/"facility_binary_qa.json").write_text(json.dumps(report,indent=2)+"\n")
 print("FACILITY_BINARY_QA",len(report),"failures=0")
if __name__=="__main__":main()
