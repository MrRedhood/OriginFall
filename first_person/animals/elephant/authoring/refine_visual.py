"""Improve the exact original elephant master, retaining original rig/action data and UV atlas.
No external geometry, no generated substitute identity."""
import bpy,numpy as np,json,math
from pathlib import Path
from mathutils import Vector
root=Path(__file__).resolve().parent;o=bpy.data.objects['FAU-000001_FP_WEIGHTED_DRAFT'];rig=bpy.data.objects['FAU-000001_RIG'];m=o.data
assert len(bpy.data.actions)==15 and len(rig.data.bones)==21
N=len(m.vertices);P=np.array([tuple(v.co) for v in m.vertices],np.float32);norm=np.array([tuple(v.normal) for v in m.vertices],np.float32);Q=P.copy()
E=np.array([tuple(e.vertices) for e in m.edges],np.int32);graph=[[] for _ in P]
for a,b in E:graph[a].append(b);graph[b].append(a)
seen=np.zeros(N,bool);components=[]
for i in range(N):
 if seen[i]:continue
 q=[i];seen[i]=True
 for a in q:
  for b in graph[a]:
   if not seen[b]:seen[b]=True;q.append(b)
 components.append(np.array(q,np.int32))
assert len(components)==22
rng=np.random.default_rng(529843)
def smooth(t,a,b):
 u=np.clip((t-a)/(b-a),0,1);return u*u*(3-2*u)
for idx in components:
 p=P[idx];n=norm[idx];c=p.mean(0);x,y,z=p.T
 if len(idx)==102386:
  # Subtle dry hide relief in world metres, anatomy-local trunk rings and
  # knee/elbow compression folds, no exaggerated uniform grooves.
  fade=smooth(z,.025,.12)
  detail=np.sin(87*x+31*y+14*z+.7*np.sin(46*z))*np.sin(71*z+29*y+1.1*np.sin(25*x))
  detail+=.34*np.sin(143*y-61*x+23*z)*np.sin(137*z+11*x)
  trunk=smooth(-y,2.35,2.60)*(1-smooth(z,2.62,2.91))
  ring=np.sin(99*z+31*y+2.8*np.sin(13*y)+1.0*np.sin(23*x))
  knee=np.exp(-((z-1.04)/.34)**2)*(1-smooth(np.abs(x),.9,1.01))*smooth(np.abs(x),.15,.55)
  fold=np.sin(71*z+9*y+2.5*np.sin(12*x))
  displacement=fade*(.0023*detail+.0035*trunk*ring+.0036*knee*fold)
  Q[idx]+=n*displacement[:,None]
  # Mild muscular shoulder and hindquarter relief, preserve silhouette.
  shoulder=np.exp(-((y+.88)/.62)**2-((z-2.16)/.50)**2)*smooth(np.abs(x),.50,.90)
  hip=np.exp(-((y-1.36)/.60)**2-((z-2.25)/.54)**2)*smooth(np.abs(x),.5,.93)
  Q[idx,0]+=np.sign(x)*(.027*shoulder+.020*hip)
  Q[idx,2]-=.037*np.exp(-((y-.26)/.76)**2)*smooth(z,2.90,3.40)
  # Sculpt a soft upper/lower eyelid roll into surrounding skin instead of
  # conspicuously projecting spherical bead eyes. Retain small real eyes.
  for side in (-1,1):
   cx=.555*side;dx=(x-cx)*side;dy=y+2.43;dz=z-2.865
   r=np.sqrt((dy/.089)**2+(dz/.042)**2)
   eyelid=np.exp(-((r-1.02)/.34)**2)*np.exp(-(dx/.075)**2)
   Q[idx]+=n*(.0095*eyelid)[:,None]
 elif len(idx)==3002:
  # African elephant membrane has curved outward ears and softer uneven
  # margins; preserve original broad proportions and ear bone anchorage.
  ax=np.abs(x);side=1 if c[0]>0 else -1
  anchor=smooth(ax,.48,.78)
  # Original membrane radial creases are too regular; relax y along surface
  # graph (including near fold centers) without collapsing the closed shell.
  local={int(v):i for i,v in enumerate(idx)};edges=np.array([(local[int(a)],local[int(b)]) for a,b in E if int(a) in local and int(b) in local],np.int32)
  a,b=edges.T;degree=np.maximum(np.bincount(a,minlength=len(idx))+np.bincount(b,minlength=len(idx)),1)
  yy=y.copy()
  for k in range(44):
   avg=(np.bincount(a,weights=yy[b],minlength=len(idx))+np.bincount(b,weights=yy[a],minlength=len(idx)))/degree
   yy=.66*yy+.34*avg
  Q[idx,1]=y+(yy-y)*.85*anchor
  phase=np.arctan2((z-2.58)/.92,(ax-1.06)/.73);radius=np.sqrt(((z-2.58)/.92)**2+((ax-1.06)/.73)**2)
  rim=smooth(radius,.65,.98)*anchor
  Q[idx,0]+=side*rim*(.021*np.sin(5*phase+.41*side)+.009*np.cos(9*phase))
  Q[idx,2]+=rim*(.023*np.sin(4*phase+.9)+.006*np.sin(11*phase+.3*side))
  Q[idx,1]+=anchor*.008*np.sin(z*31+ax*9+.5*side)*np.sin(ax*25-z*7)
 elif len(idx)==362 and c[1]<0:
  # Slightly smaller, oval eyes tucked closer to the actual head.
  Q[idx]=c+(p-c)*np.array([.77,.88,.67],np.float32)
  Q[idx,0]-=np.sign(c[0])*.006
 elif len(idx)==362 and c[1]>0:
  # A slimmer taper at tail end, leaving original terminal-bone binding.
  taper=.78+.18*smooth(z,1.08,1.36)
  Q[idx,0]=c[0]+(x-c[0])*taper;Q[idx,1]=c[1]+(y-c[1])*taper
  Q[idx,2]=c[2]+(z-c[2])*1.07
 elif len(idx)==200:
  # Retain paired tip apertures, reduce protruding bead height, tuck slightly.
  Q[idx]=c+(p-c)*np.array([.91,.74,.73],np.float32)
  Q[idx,1]+=.006
# Original mesh connectivity and UV identities remain unchanged.
m.vertices.foreach_set('co',Q.ravel());m.update()
# New multi-scale cellular hide grooves painted into original lower-left skin
# tile with original palette, preserve ivory/eye/nail base colors. A 1k atlas
# and 1k normal are sufficient for close view, scaled by export tier.
base=bpy.data.images['elephant_skin_atlas'];normal=bpy.data.images['elephant_normal_atlas'];w,h=base.size;assert (w,h)==(1024,1024)
rgb=np.empty(w*h*4,np.float32);base.pixels.foreach_get(rgb);rgb=rgb.reshape(h,w,4)
nm=np.empty(w*h*4,np.float32);normal.pixels.foreach_get(nm);nm=nm.reshape(h,w,4)
S=512;v,u=np.mgrid[0:S,0:S].astype(np.float32)
def cell_groove(scale):
 # Periodic jittered Voronoi cell edge, no straight regular grid.
 a=u/S*scale;b=v/S*scale;ix=np.floor(a).astype(int);iy=np.floor(b).astype(int)
 jitter=rng.uniform(.16,.84,(scale,scale,2));closest=np.full_like(a,100);second=np.full_like(a,100)
 for dx in (-1,0,1):
  for dy in (-1,0,1):
   jx=ix+dx;jy=iy+dy;offset=jitter[jy%scale,jx%scale];d=(a-jx-offset[:,:,0])**2+(b-jy-offset[:,:,1])**2
   second=np.minimum(second,np.maximum(closest,d));closest=np.minimum(closest,d)
 gap=np.sqrt(second)-np.sqrt(closest)
 return np.exp(-(gap/.12)**2)
g1=cell_groove(64);g2=cell_groove(109);g3=cell_groove(157)
mottle=.040*np.sin(u*.038+1.9*np.sin(v*.021))+.025*np.sin(v*.071+u*.021)+.017*np.cos(u*.191-v*.137)
height=-(g1*.37+g2*.15+g3*.05)+.08*np.sin(u*.19+v*.041)
color=1.025-.085*g1-.025*g2-.009*g3+mottle
rgb[:S,:S,:3]=np.clip(rgb[:S,:S,:3]*color[:,:,None],0,1)
# Ivory subtle longitudinal grain, no new yellow hue; avoid heavy staining.
grain=1+.028*np.sin(v*.059+u*.008)+.012*np.sin(u*.47+v*.013)
rgb[:S,S:,:3]=np.clip(rgb[:S,S:,:3]*grain[:,:,None],0,1)
# Real small brown eyes: a radial iris with a round dark pupil, not flat
# black beads. The same original upper-left tile now uses continuous
# planar UVs on the exposed eye surface, with a low-roughness eye material.
uu=(u-S/2)/(S*.40);vv=(v-S/2)/(S*.40)
rr=np.sqrt(uu**2+vv**2);phi=np.arctan2(vv,uu);rays=.5*np.sin(phi*73+rr*13)+.35*np.sin(phi*41-rr*9)
iris=(1-smooth(rr,.49,.65))*smooth(rr,.20,.27)
pupil=1-smooth(rr,.19,.24)
eyec=np.zeros((S,S,3),np.float32)+np.array([.075,.049,.038])
eyec+=iris[:,:,None]*np.array([.095,.052,.022])*(1+.28*rays[:,:,None]);eyec*=1-pupil[:,:,None]*.88
rgb[S:,:S,:3]=eyec;nm[S:,:S,:3]=[.5,.5,1.0]
mat=m.materials[0].copy();mat.name='Elephant natural eye cornea';m.materials.append(mat);eyei=len(m.materials)-1
eye_vertices={}
for idx in components:
 if len(idx)!=362 or P[idx].mean(0)[1]>=0:continue
 pos=Q[idx];cc=pos.mean(0);sign=np.sign(cc[0]);du=(pos-cc)@np.array([.60*sign,.80,0])
 dv=pos[:,2]-cc[2]
 uv=np.stack([np.clip(.25+du/.063*.20,.017,.483),np.clip(.75+dv/.028*.20,.517,.983)],axis=1)
 eye_vertices.update({int(i):v for i,v in zip(idx,uv)})
uvlayer=m.uv_layers.active.data
for poly in m.polygons:
 if all(int(i) in eye_vertices for i in poly.vertices):
  poly.material_index=eyei
  for li,vi in zip(poly.loop_indices,poly.vertices):uvlayer[li].uv=eye_vertices[int(vi)]
# Preserve source normal contribution and add relief gradient in tangent UV.
dy,dx=np.gradient(height);old=nm[:S,:S,:3]*2-1
old[:,:,0]+=-dx*1.1;old[:,:,1]+=-dy*1.1
old/=np.maximum(np.linalg.norm(old,axis=-1,keepdims=True),1e-6);nm[:S,:S,:3]=old*.5+.5
base.pixels.foreach_set(rgb.ravel());normal.pixels.foreach_set(nm.ravel())
base.update();normal.update();base.pack();normal.pack()
# Preserve glTF-friendly image nodes and rough skin, no costly runtime material graphs.
for mat in m.materials:
 bs=next(node for node in mat.node_tree.nodes if node.type=='BSDF_PRINCIPLED')
 bs.inputs['Roughness'].default_value=.28 if mat.name=='Elephant natural eye cornea' else .84
 for node in mat.node_tree.nodes:
  if node.type=='NORMAL_MAP':node.inputs['Strength'].default_value=0.0 if mat.name=='Elephant natural eye cornea' else .82
o.name='FAU-000001_FP_MASTER';m.name='FAU-000001_FP_MASTER_skin'
rig.data.pose_position='REST';assert all(action.use_fake_user for action in bpy.data.actions)
# Restore exact original NLA names/order, frame ranges and muted master tracks.
rig.animation_data_create()
for name in ('death','calf_guard','courtship','social_touch','standing_rest','hurt','defensive_swing','threat','flee','alert','drink','feed','fast_walk','walk','idle'):
 action=bpy.data.actions[name+'_FAU-000001_RIG'];tr=rig.animation_data.nla_tracks.new();tr.name=name
 strip=tr.strips.new(action.name,int(action.frame_range[0]),action);tr.mute=True
assert len(rig.animation_data.nla_tracks)==15
m.calc_loop_triangles();tri=len(m.loop_triangles)
result=dict(vertices=N,triangles=tri,components=len(components),max_displacement_m=float(np.linalg.norm(Q-P,axis=1).max()),bones=len(rig.data.bones),actions=len(bpy.data.actions),atlas_px=1024)
(root/'working/visual_refinement.json').write_text(json.dumps(result,indent=2)+'\n')
bpy.ops.wm.save_as_mainfile(filepath=str(root/'working/FAU-000001_FP_MASTER.blend'));print('VISUAL_REFINED',result,flush=True)
