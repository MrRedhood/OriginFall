"""Continuous anatomically constrained rhino weighting, preserving source rig/actions."""
import bpy,numpy as np,json
from pathlib import Path
root=Path(__file__).resolve().parent;o=bpy.data.objects['FAU-000019_FP_WEIGHTED_DRAFT'];rig=bpy.data.objects['FAU-000019_RIG'];m=o.data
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
idx=max(components,key=len);assert len(idx)==104194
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
# Piecewise analytic continuous torso/leg weights avoid original abrupt
# chest-to-upper-leg discontinuity detected in adjacent skin vertices.
a=np.zeros((N,G),np.float32);pel=smooth(y,.46,.93);chest=1-smooth(y,-.15,.36)
a[:,column('pelvis')]=pel;a[:,column('chest')]=chest;a[:,column('spine')]=1-pel-chest
for prefix,center in [('front',-.94),('hind',1.04)]:
 for side,sign in [('L',1),('R',-1)]:
  sidew=smooth(sign*x,.035,.24)
  f=(1-smooth(np.abs(y-center),.27,.66))*sidew*(1-smooth(z,.60,1.52))
  knee=1-smooth(z,.36,.86);paw=1-smooth(z,.09,.26)
  a*=1-f[:,None]
  a[:,column(prefix+side+'Upper')]+=f*(1-knee)
  a[:,column(prefix+side+'Lower')]+=f*knee*(1-paw)
  a[:,column(prefix+side+'Paw')]+=f*knee*paw
# Soft distance-weighted neck chain, external horn/muzzle stay head-bound.
neck=smooth(-y,.75,1.45)*np.maximum(smooth(z,.78,1.22),smooth(-y,1.13,1.46))
a*=1-neck[:,None];a+=neck[:,None]*chain_weights(['neckA','neckB','neckC','head'],P)
# Source original facial weights already attach horn and muzzle rigidly
# to head, and ear bases to head/ear bones. Keep these proven anatomical
# relationships but remove any distant leg influence leaking into neck.
# Smooth the source head weights on actual connected skin before blending.
head_bones=['chest','neckA','neckB','neckC','head','earL','earR']
A=np.zeros_like(W)
for name in head_bones:A[:,column(name)]=W[:,column(name)]
tot=A.sum(1,keepdims=True);A=np.where(tot>1e-8,A/np.maximum(tot,1e-8),a)
ea,eb=E.T;degree=np.maximum(np.bincount(ea,minlength=N)+np.bincount(eb,minlength=N),1)
for i in range(12):
 avg=np.empty_like(A)
 for j in range(G):avg[:,j]=(np.bincount(ea,weights=A[eb,j],minlength=N)+np.bincount(eb,weights=A[ea,j],minlength=N))/degree
 A=.58*A+.42*avg
blend=smooth(-y,.85,1.43)*np.maximum(smooth(z,.83,1.20),smooth(-y,1.12,1.45))
a=a*(1-blend[:,None])+A*blend[:,None]
tail=smooth(y,1.33,1.53)*(1-smooth(np.abs(x),.075,.22))*(1-smooth(z,1.11,1.40))
a*=1-tail[:,None];a+=tail[:,None]*chain_weights(['tailA','tailB','tailC'],P)
W[:]=a
# The separate facial eyes, irises, pupils, nostrils and mouth pieces are all
# anchored to the head; the small neck seam receives the same continuous skin.
for c in components:
 if len(c) not in (104194,8):
  W[c]=0;W[c,column('head')]=1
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
rig.animation_data.action=None;bpy.ops.wm.save_as_mainfile(filepath=str(root/'working/FAU-000019_WEIGHT_REFINED.blend'))
print('REFINED',N,'vertices')
