"""Species-specific white rhino final master finishing pass. Source anatomy,
25-bone repaired rig and all existing action tracks remain authoritative."""
import bpy,numpy as np,math,json
from pathlib import Path
root=Path(__file__).resolve().parent;o=bpy.data.objects['FAU-000019_FP_WEIGHTED_DRAFT'];r=bpy.data.objects['FAU-000019_RIG'];m=o.data
assert len(m.vertices)==109230 and len(r.data.bones)==25 and len(bpy.data.actions)==15 and len(r.animation_data.nla_tracks)==15
P=np.array([tuple(v.co) for v in m.vertices],np.float32);Q=P.copy();N=np.array([tuple(v.normal) for v in m.vertices],np.float32);x,y,z=P.T;V=len(P)
attr=m.color_attributes['RhinocerosCoat'];rgba=np.array([tuple(c.color) for c in attr.data],np.float32);assert len(rgba)==V
def smooth(t,a,b):
 t=np.clip((t-a)/(b-a),0,1);return t*t*(3-2*t)
# Preserve exact original 12 components; locate the source eye subcomponents.
adj=[[] for _ in P]
for e in m.edges:a,b=e.vertices;adj[a].append(b);adj[b].append(a)
seen=np.zeros(V,bool);components=[]
for i in range(V):
 if seen[i]:continue
 q=[i];seen[i]=True
 for a in q:
  for b in adj[a]:
   if not seen[b]:seen[b]=True;q.append(b)
 components.append(np.array(q,np.int32))
assert len(components)==12 and max(map(len,components))==104194
eye=np.zeros(V,bool);iris=np.zeros(V,bool)
for c in components:
 if len(c) in (830,478,362):
  eye[c]=True
  if len(c)==478:iris[c]=True
# Subtle cupped ear interiors, thickened feet and visible three keratin toe
# regions (existing three-lobed foot geometry, no new limb or joint).
earmask=smooth(abs(x),.16,.25)*smooth(z,1.44,1.62)*np.exp(-((y+1.38)/.18)**2)
inner=earmask*np.exp(-((abs(x)-.267)/.085)**2-((z-1.62)/.115)**2)*np.maximum(smooth(-N[:,1],.1,.75),.65*smooth(np.sign(x)*N[:,0],.1,.75))
Q-=N*(.012*inner)[:,None]
rgba[:,:3]*=(1-.30*inner[:,None]);rgba[:,0]+=inner*.008
nail=np.zeros(V,np.float32)
for cx,cy in ((.415,-1.0),(-.415,-1.0),(.445,1.0),(-.445,1.0)):
 dx=x-cx;dy=y-cy
 foot=(1-smooth(abs(dx),.13,.24))*(1-smooth(abs(dy),.20,.34))*(1-smooth(z,.19,.40))
 Q[:,0]+=dx*.08*foot;Q[:,1]+=dy*.055*foot
 face=smooth(-N[:,1],.06,.68)*smooth(z,.015,.036)*(1-smooth(z,.115,.17))*smooth(-dy,.075,.19)
 toes=np.maximum.reduce([np.exp(-((dx-a)/.042)**4) for a in (-.096,0,.096)])
 nail=np.maximum(nail,face*toes*foot)
# Source muzzle displayed bead-like nostrils and eyes. Tuck the actual
# existing dark inserts toward the skin and sculpt surrounding eyelid and
# nostril creases, preserve every anatomical component and original groups.
main=max(components,key=len);mainmask=np.zeros(V,bool);mainmask[main]=True
frontlip=smooth(-y,2.15,2.34)*(1-smooth(z,.89,1.00))
target_y=-2.337+.015*(abs(x)/.29)**2
Q[:,1]+=frontlip*.42*(target_y-y)
for side in(-1,1):
 eye_center=np.array([side*.253,-1.515,1.179],np.float32)
 direction=np.array([side*.82,-.57,0],np.float32);direction/=np.linalg.norm(direction)
 tangent=np.array([side*.57,.82,0],np.float32);tangent/=np.linalg.norm(tangent)
 dd=P-eye_center;uu=dd@tangent;vv=dd[:,2];depth=dd@direction
 ring=np.exp(-((np.sqrt((uu/.031)**2+(vv/.022)**2)-1)/.32)**2)*np.exp(-((depth+.003)/.025)**2)
 brow=np.exp(-(uu/.029)**2-((vv-.024)/.016)**2-(depth/.032)**2)
 Q[main]+=N[main]*(.0058*ring[main]+.0052*brow[main])[:,None]
 for comp in components:
  if len(comp) in (830,478,362) and P[comp,0].mean()*side>0:
   Q[comp]-=direction*.0042
 # Recess the source separate dark nostril insert and add skin rim at
 # the anterior muzzle: original aperture remains, no extra sphere.
 nostril=next(c for c in components if len(c)==784 and P[c,0].mean()*side>0)
 center=P[nostril].mean(0);out=np.array([side*.37,-.88,.29],np.float32);out/=np.linalg.norm(out)
 diff=P[nostril]-center;dep=diff@out
 Q[nostril]-=out*(.45*dep+.0025)[:,None];Q[nostril]+=.12*(diff-dep[:,None]*out)
 diff=P-center;dep2=diff@out;tan=np.array([side*.92,.39,0],np.float32);tan/=np.linalg.norm(tan);u=diff@tan;v=diff[:,2]
 nr=np.sqrt((u/.027)**2+(v/.029)**2)
 rim=np.exp(-((nr-1.0)/.38)**2)*np.exp(-(dep2/.027)**2)
 hollow=np.exp(-(nr/.72)**2)*np.exp(-(dep2/.025)**2)
 Q[main]+=N[main]*(.0031*rim[main]-.0043*hollow[main])[:,None]
# Preserve anatomical muted color; localized keratin toe regions and warmer ear.
rgba[:,:3]=rgba[:,:3]*(1-.48*nail[:,None])+nail[:,None]*np.array([.015,.012,.010],np.float32)
# Real source horns are part of the main skin, but their color boundary
# permits a separate rough-keratin surface with dedicated UVs.
hornmask=(y<-1.5)&(abs(x)<.18)&(z>1.08)&(rgba[:,0]>.073)&(rgba[:,0]/np.maximum(rgba[:,2],1e-6)>1.36)
# Irregular continuous hide pigment, faint spatial dust on the back and folds.
pigment=.035*np.sin(x*32+y*13+z*17+2.3*np.sin(y*9-z*15))+.021*np.cos(x*69-z*32+y*21)
dust=.028*smooth(z,1.55,2.1)*(.5+.5*np.sin(y*8+x*12))
skinmask=(~eye)&(~hornmask)
rgba[skinmask,:3]*=(1+pigment[skinmask]+dust[skinmask])[:,None]
# Bake the original RGB-multiply atlas factor into per-vertex color so
# the glTF exporter uses actual COLOR_0 with no unsupported legacy mix.
src=bpy.data.images['rhinoceros_coat_atlas'];w,h=src.size
arr=np.empty(w*h*4,np.float32);src.pixels.foreach_get(arr);arr=arr.reshape(h,w,4)
uv=m.uv_layers.active;U=np.array([tuple(l.uv) for l in uv.data],np.float32);vi=np.array([l.vertex_index for l in m.loops],np.int32)
u=(U[:,0]%1)*(w-1);v=(U[:,1]%1)*(h-1);iu=np.floor(u).astype(int);iv=np.floor(v).astype(int);du=u-iu;dv=v-iv
pix=(arr[iv,iu,:3]*(1-du)[:,None]*(1-dv)[:,None]+arr[iv,np.minimum(iu+1,w-1),:3]*du[:,None]*(1-dv)[:,None]+arr[np.minimum(iv+1,h-1),iu,:3]*(1-du)[:,None]*dv[:,None]+arr[np.minimum(iv+1,h-1),np.minimum(iu+1,w-1),:3]*du[:,None]*dv[:,None])
# Original atlas is an 8-bit sRGB input. Preserve approximate source
# shader multiplier after converting its encoded channels to linear.
linear=np.where(pix<=.04045,pix/12.92,((pix+.055)/1.055)**2.4)
count=np.maximum(np.bincount(vi,minlength=V),1)
weight=np.stack([np.bincount(vi,weights=linear[:,k],minlength=V)/count for k in range(3)],axis=1)
rgba[:,:3]*=(.30+.70*weight)
# Natural horn keratin is longitudinally grained, with a gradual darker
# root and slightly paler worn tip. Keep the original muted warm grey
# median rather than a mottled stone-like appearance.
front=((y<-1.77)|(z>1.64))
cy=np.where(front,-2.08+.48*(z-1.18),-1.675+.28*(z-1.27))
angle=np.arctan2(y-cy,x);height=np.clip((z-np.where(front,1.12,1.23))/np.where(front,.68,.43),0,1)
grain=(.027*np.sin(angle*36+height*5)+.018*np.sin(angle*61-height*3))
target=(.86+.21*height+grain)[:,None]*np.array([.108,.087,.066],np.float32)
mix=(.38+.19*smooth(height,.10,.45))*hornmask
rgba[:,:3]=rgba[:,:3]*(1-mix[:,None])+target*mix[:,None]
rgba[iris,:3]*=np.array([1.13,1.02,.93])
rgba[:,:3]=np.clip(rgba[:,:3],0,1)
m.vertices.foreach_set('co',Q.ravel());attr.data.foreach_set('color',rgba.ravel());m.update()
# Preserve the original normal atlas and make natural fine hide relief only
# in its original lower-left skin tile; all other atlas UVs stay unchanged.
normal=bpy.data.images['rhinoceros_coat_normal'];na=np.empty(w*h*4,np.float32);normal.pixels.foreach_get(na);na=na.reshape(h,w,4)
S=512;yy,xx=np.mgrid[0:S,0:S].astype(np.float32);rng=np.random.default_rng(190012)
def cell(scale):
 a=xx/S*scale;b=yy/S*scale;ix=np.floor(a).astype(int);iy=np.floor(b).astype(int)
 j=rng.uniform(.15,.85,(scale,scale,2));d0=np.full_like(a,100);d1=np.full_like(a,100)
 for dx in(-1,0,1):
  for dy in(-1,0,1):
   jx=ix+dx;jy=iy+dy;off=j[jy%scale,jx%scale];d=(a-jx-off[:,:,0])**2+(b-jy-off[:,:,1])**2
   d1=np.minimum(d1,np.maximum(d0,d));d0=np.minimum(d0,d)
 return np.exp(-((np.sqrt(d1)-np.sqrt(d0))/.091)**2)
# Fine uneven pores/graining, not regular elephant-like scale patterns.
g=cell(73)*.22+cell(131)*.13+.07*np.sin(xx*.47+yy*.22+2.1*np.sin(yy*.09))
height=-g;dy,dx=np.gradient(height);old=na[:S,:S,:3]*2-1;old[:,:,0]+=-dx*.76;old[:,:,1]+=-dy*.76
old/=np.maximum(np.linalg.norm(old,axis=2,keepdims=True),1e-6);na[:S,:S,:3]=old*.5+.5
normal.pixels.foreach_set(na.ravel());normal.update();normal.pack()
# Roughness map is shared for skin/hoof coloration at mobile-friendly sizes.
rough=bpy.data.images.new('Rhino fine skin satin roughness',width=1024,height=1024,alpha=False);rough.colorspace_settings.name='Non-Color'
ra=np.full((1024,1024,4),.82,np.float32);ra[:,:,3]=1
val=np.clip(.83+.05*g+.018*np.sin(xx*.05+yy*.08),.72,.93)
ra[:S,:S,:3]=val[:,:,None];rough.pixels.foreach_set(ra.ravel());rough.update();rough.pack()
# Standalone fine longitudinal horn normal with wrapped angular UV projection.
H=512;hy,hx=np.mgrid[0:H,0:H].astype(np.float32);theta=hx/H*math.tau;lon=hy/H
keratin=.13*np.sin(theta*45+.27*np.sin(lon*math.tau*3))+.037*np.sin(theta*91+lon*math.tau)+.026*np.cos(lon*math.tau*8+theta*2)
ky,kx=np.gradient(keratin);kn=np.stack([-kx*1.15,-ky*.80,np.ones_like(kx)],axis=-1);kn/=np.linalg.norm(kn,axis=2,keepdims=True)
k4=np.ones((H,H,4),np.float32);k4[:,:,:3]=kn*.5+.5
hornnormal=bpy.data.images.new('Rhino horn keratin normal',width=H,height=H,alpha=False);hornnormal.colorspace_settings.name='Non-Color';hornnormal.pixels.foreach_set(k4.ravel());hornnormal.update();hornnormal.pack()
def material(name,roughness,normal_image=None,rough_image=None,normal_strength=.6):
 mat=bpy.data.materials.new(name);mat.use_nodes=True;nt=mat.node_tree;bs=nt.nodes.get('Principled BSDF');bs.inputs['Roughness'].default_value=roughness
 col=nt.nodes.new('ShaderNodeVertexColor');col.layer_name='RhinocerosCoat';nt.links.new(col.outputs['Color'],bs.inputs['Base Color'])
 if normal_image:
  node=nt.nodes.new('ShaderNodeTexImage');node.image=normal_image;node.extension='REPEAT';normalnode=nt.nodes.new('ShaderNodeNormalMap');normalnode.inputs['Strength'].default_value=normal_strength;nt.links.new(node.outputs['Color'],normalnode.inputs['Color']);nt.links.new(normalnode.outputs['Normal'],bs.inputs['Normal'])
 if rough_image:
  node=nt.nodes.new('ShaderNodeTexImage');node.image=rough_image;node.extension='REPEAT';nt.links.new(node.outputs['Color'],bs.inputs['Roughness'])
 return mat
m.materials.clear()
m.materials.append(material('White rhino natural grey hide',.83,normal,rough,.65))
m.materials.append(material('White rhino keratin horns',.66,hornnormal,None,.50))
m.materials.append(material('White rhino natural eye cornea',.27))
# Separate horn's material and UV only on horn-colored faces. Treat the
# world geometry as two curved cones with smoothly wrapped angular U.
horn_vertices=0;horn_faces=0;eye_faces=0
for poly in m.polygons:
 idx=np.array(poly.vertices)
 if eye[idx].all():poly.material_index=2;eye_faces+=1;continue
 if not hornmask[idx].all():poly.material_index=0;continue
 poly.material_index=1;horn_faces+=1
 pt=Q[idx];front=(pt[:,1].mean()<-1.77 or pt[:,2].mean()>1.64)
 cy=-2.08+.48*(pt[:,2]-1.18) if front else -1.675+.28*(pt[:,2]-1.27)
 ang=(np.arctan2(pt[:,1]-cy,pt[:,0])+math.pi)/math.tau
 if ang.max()-ang.min()>.5:ang=np.where(ang<.5,ang+1,ang)
 ht=np.clip((pt[:,2]-(1.12 if front else 1.23))/(.68 if front else .43),0,1)
 for li,a,b in zip(poly.loop_indices,ang,ht):uv.data[li].uv=(float(a),float(b))
assert horn_faces>100 and eye_faces>100
o.name='FAU-000019_FP_MASTER';m.name='FAU-000019_FP_MASTER_mesh'
r.data.pose_position='REST';m.calc_loop_triangles()
for a in bpy.data.actions:a.use_fake_user=True
bpy.ops.file.pack_all()
receipt=dict(vertices=V,triangles=len(m.loop_triangles),bones=len(r.data.bones),clips=len(bpy.data.actions),components=len(components),horn_faces=horn_faces,eye_faces=eye_faces,material_count=len(m.materials),max_additional_offset_m=float(np.linalg.norm(Q-P,axis=1).max()),nail_vertex_count=int((nail>.3).sum()),skin_atlas_px=1024,horn_normal_px=512,body_median_linear_rgb=np.median(rgba[skinmask & (z>1.2) & (y>-.65) & (y<.5),:3],0).tolist())
(root/'working/rhino_visual_receipt.json').write_text(json.dumps(receipt,indent=2)+'\n')
bpy.ops.wm.save_as_mainfile(filepath=str(root/'working/FAU-000019_FP_MASTER.blend'));print('RHINO_MASTER_FINISH',receipt,flush=True)
