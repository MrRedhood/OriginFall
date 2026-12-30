"""Continuous anatomically constrained elephant weighting, preserving source rig/actions."""
import bpy,numpy as np,json
from pathlib import Path
root=Path(__file__).resolve().parent;o=bpy.data.objects['FAU-000001_FP_WEIGHTED_DRAFT'];rig=bpy.data.objects['FAU-000001_RIG'];m=o.data
N=len(m.vertices);P=np.empty(N*3,np.float32);m.vertices.foreach_get('co',P);P=P.reshape(-1,3);x,y,z=P.T;names={g.name:g.index for g in o.vertex_groups};G=len(names)
W=np.zeros((N,G),np.float32)
for v in m.vertices:
 for g in v.groups:W[v.index,g.group]=g.weight
E=np.empty(len(m.edges)*2,np.int32);m.edges.foreach_get('vertices',E);E=E.reshape(-1,2)
graph=[[] for _ in P]
for a,b in E:graph[a].append(b);graph[b].append(a)
seen=np.zeros(N,bool);components=[]
for i in range(N):
 if seen[i]:continue
 q=[i];seen[i]=True
 for a in q:
  for b in graph[a]:
   if not seen[b]:seen[b]=True;q.append(b)
 components.append(np.array(q,np.int32))
idx=max(components,key=len);assert len(idx)==102386
def smooth(t,a,b):
 u=np.clip((t-a)/(b-a),0,1);return u*u*(3-2*u)
def column(n):return names[n]
# Trunk and tail use continuous arc-length blending along actual original joint chains.
def chain_weights(bones,pts):
 joints=np.array([tuple(rig.data.bones[n].head_local) for n in bones]+[tuple(rig.data.bones[bones[-1]].tail_local)])
 dv=np.diff(joints,axis=0);length=np.linalg.norm(dv,axis=1);offset=np.r_[0,np.cumsum(length)]
 a=pts[:,None,:]-joints[:-1][None,:,:];t=np.clip(np.sum(a*dv,axis=2)/length**2,0,1);d=np.sum((a-t[:,:,None]*dv)**2,axis=2);kernel=np.exp(-(d-d.min(1,keepdims=True))/(.14**2));kernel/=kernel.sum(1,keepdims=True);s=np.sum(kernel*(offset[:-1]+t*length),axis=1)
 centers=(offset[:-1]+offset[1:])/2
 b=np.zeros((len(pts),G),np.float32)
 for k in range(len(bones)-1):
  u=smooth(s,centers[k],centers[k+1])
  mask=(s>=centers[k])&(s<centers[k+1]);b[mask,column(bones[k])]=1-u[mask];b[mask,column(bones[k+1])]=u[mask]
 b[s<centers[0],column(bones[0])]=1;b[s>=centers[-1],column(bones[-1])]=1
 return b
a=np.zeros((N,G),np.float32);pel=smooth(y,.20,1.18);head=1-smooth(y,-1.92,-.92)
a[:,column('pelvis')]=pel;a[:,column('head')]=head;a[:,column('spine')]=1-pel-head
# Each side and pair gets a symmetric smooth root envelope, no distant/opposite
# limb weights in the belly or a discontinuous top-four truncation.
for prefix,center in [('front',-.98),('hind',1.40)]:
 for side,sign in [('L',1),('R',-1)]:
  s=smooth(sign*x,.06,.36);f=(1-smooth(np.abs(y-center),.42,.88))*s*(1-smooth(z,1.12,2.13))
  knee=1-smooth(z,.73,1.42)
  a*=1-f[:,None];a[:,column(prefix+side+'Upper')]+=f*(1-knee);a[:,column(prefix+side+'Lower')]+=f*knee
# Apply trunk only in anterior region, preserving head anchorage.
trunk=smooth(-y,2.35,2.64)*(1-smooth(z,2.65,3.00))*(1-smooth(np.abs(x),.25,.52))
a*=1-trunk[:,None];a+=trunk[:,None]*chain_weights(['trunk0','trunk1','trunk2','trunk3','trunk4'],P)
tail=smooth(y,2.02,2.31)*(1-smooth(np.abs(x),.19,.42))*(1-smooth(z,2.30,2.69))
a*=1-tail[:,None];a+=tail[:,None]*chain_weights(['tail0','tail1'],P)
W[idx]=a[idx]
# Ear root is head-bound on main skin, separate membrane smoothly follows ear.
W/=np.maximum(W.sum(1,keepdims=True),1e-9)
i4=np.argsort(W,axis=1)[:,-4:];w4=np.take_along_axis(W,i4,axis=1);w4/=w4.sum(1,keepdims=True);q4=np.rint(w4*1000).astype(np.int32);q4[np.arange(N),np.argmax(w4,axis=1)]+=1000-q4.sum(1)
assert (q4>=0).all() and (q4.sum(1)==1000).all()
gn=list(names)
for g in list(o.vertex_groups):o.vertex_groups.remove(g)
for n in gn:o.vertex_groups.new(name=n)
for j in range(G):
 rows,slots=np.where(i4==j);vals=q4[rows,slots]
 for w in np.unique(vals):
  if w:o.vertex_groups[j].add(rows[vals==w].tolist(),float(w)/1000,'REPLACE')
rig.data.pose_position='REST';
for action in bpy.data.actions:action.use_fake_user=True
rig.animation_data_clear();bpy.ops.wm.save_as_mainfile(filepath=str(root/'working/FAU-000001_WEIGHT_REFINED.blend'))
print('REFINED',N,'vertices')
