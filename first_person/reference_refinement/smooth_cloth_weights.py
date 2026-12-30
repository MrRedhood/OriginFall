"""Regularize abrupt garment skin-weight gradients, preserving bone identity and motion curves."""
import bpy,numpy as np
from pathlib import Path
from mathutils.kdtree import KDTree
rig=next(o for o in bpy.context.scene.objects if o.type=="ARMATURE")
names=list(rig.data.bones.keys());lookup={n:i for i,n in enumerate(names)}
for o in bpy.context.scene.objects:
 if o.type!="MESH" or not any(s in o.name for s in ["_Wardrobe","_DrapedSkirt","_WaistSash","_Belt","_DrapedPallu"]):continue
 n=len(o.data.vertices);weights=np.zeros((n,len(names)),dtype=np.float64)
 for v in o.data.vertices:
  for g in v.groups:
   name=o.vertex_groups[g.group].name
   if name in lookup:weights[v.index,lookup[name]]=g.weight
  w=weights[v.index].sum()
  if w:weights[v.index]/=w
  else:raise ValueError("unweighted garment")
 edges=[tuple(e.vertices) for e in o.data.edges]
 # Weld only weight neighborhoods at duplicated near-coincident seam positions.
 tree=KDTree(n)
 for v in o.data.vertices:tree.insert(v.co,v.index)
 tree.balance()
 for v in o.data.vertices:
  for _,j,d in tree.find_range(v.co,.0012):
   if j>v.index:edges.append((v.index,j))
 e=np.array(edges,dtype=np.int32);a,b=e.T
 co=np.array([v.co[:] for v in o.data.vertices]);length=np.linalg.norm(co[a]-co[b],axis=1)
 # Enforce a bounded local weight gradient using concurrent neighbor corrections.
 limit=np.maximum(.025,np.minimum(.8,length*28))
 for _ in range(32):
  diff=weights[a]-weights[b];l1=np.abs(diff).sum(axis=1)
  excess=np.maximum(0,1-limit/np.maximum(l1,1e-10))
  correction=diff*(.42*excess[:,None]);acc=np.zeros_like(weights);cnt=np.zeros(n)
  np.add.at(acc,a,-correction);np.add.at(acc,b,correction)
  np.add.at(cnt,a,excess>0);np.add.at(cnt,b,excess>0)
  weights=np.maximum(0,weights+acc/np.maximum(1,cnt[:,None]));weights/=weights.sum(axis=1,keepdims=True)
 # Keep the four strongest influences and normalize.
 for v in o.data.vertices:
  order=np.argsort(-weights[v.index])[:4];row=np.zeros(len(names));row[order]=weights[v.index,order];row/=row.sum();weights[v.index]=row
 for g in list(o.vertex_groups):
  if g.name in lookup:o.vertex_groups.remove(g)
 groups={}
 for v in o.data.vertices:
  for i in np.flatnonzero(weights[v.index]>.00001):
   name=names[i]
   if name not in groups:groups[name]=o.vertex_groups.new(name=name)
   groups[name].add([v.index],float(weights[v.index,i]),"REPLACE")
 print("REGULARIZED",o.name,n,len(edges),flush=True)
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=bpy.data.filepath,compress=True)
