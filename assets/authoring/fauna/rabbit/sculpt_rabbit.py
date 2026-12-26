"""OriginFall FAU-000031: original adult European wild rabbit, compact crouched body / long ears / strong rear legs, realistic exterior and mobile LOD.
No gameplay or real-world animal harm instructions. Blender 4.3.2.
"""
import bpy,bmesh,math,sys,json
import numpy as np
from pathlib import Path
from mathutils import Vector
out=Path(sys.argv[sys.argv.index('--')+1]);out.mkdir(parents=True,exist_ok=True)
aid='FAU-000031';title='Rabbit';TAU=math.tau;scale=.23
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
scene=bpy.context.scene;scene.unit_settings.system='METRIC'
rng=np.random.default_rng(53026);N=1024;size=N//2
x,y=np.meshgrid(np.arange(size,dtype=np.float32)/size,np.arange(size,dtype=np.float32)/size)
rgb=np.ones((N,N,4),np.float32);norm=np.empty_like(rgb);norm[:]=(.5,.5,1,1)
# Natural gray-cream dense mountain cat coat atlas.
for idx,c in enumerate([(.63,.34,.105),(.21,.14,.09),(.035,.027,.022),(.80,.74,.59)]):
 yy,xx=divmod(idx,2);length=133 if idx==1 else 170
 hair=np.sin((x*length+.67*np.sin(y*TAU*7))*TAU)*(0.009 if idx!=1 else .025)+np.sin((x*length*1.41+.61*np.sin(y*TAU*11))*TAU)*.009
 broad=.015*np.sin(x*TAU*4+np.sin(y*TAU*5))+ .012*np.cos(y*TAU*8)
 data=np.clip(np.asarray(c)+hair[:,:,None]+broad[:,:,None]+rng.normal(0,.009,(size,size,1)),0,1)
 rgb[yy*size:(yy+1)*size,xx*size:(xx+1)*size,:3]=data
 dy,dx=np.gradient(hair);nn=np.stack([-dx*7,-dy*7,np.ones_like(dx)],axis=-1);nn/=np.linalg.norm(nn,axis=-1,keepdims=True);norm[yy*size:(yy+1)*size,xx*size:(xx+1)*size,:3]=nn*.5+.5
def img(name,ary,color='sRGB'):
 im=bpy.data.images.new(name,N,N,alpha=True);im.colorspace_settings.name=color;im.pixels.foreach_set(ary.reshape(-1));im.filepath_raw=str(out/(name+'.png'));im.file_format='PNG';im.save();im.pack();return im
albedo=img('rabbit_coat_atlas',rgb);normal=img('rabbit_coat_normal',norm,'Non-Color')
mat=bpy.data.materials.new('Rabbit natural coat mane muzzle atlas');mat.use_nodes=True;nodes=mat.node_tree.nodes;links=mat.node_tree.links;p=nodes.get('Principled BSDF');p.inputs['Roughness'].default_value=.87
tex=nodes.new('ShaderNodeTexImage');tex.image=albedo;links.new(tex.outputs['Color'],p.inputs['Base Color']);texn=nodes.new('ShaderNodeTexImage');texn.image=normal;nm=nodes.new('ShaderNodeNormalMap');nm.inputs['Strength'].default_value=.23;links.new(texn.outputs['Color'],nm.inputs['Color']);links.new(nm.outputs['Normal'],p.inputs['Normal'])
def act(o):
 bpy.ops.object.select_all(action='DESELECT');o.select_set(True);bpy.context.view_layer.objects.active=o
def ell(name,c,s,rot=(0,0,0),seg=48,rings=28):
 bpy.ops.mesh.primitive_uv_sphere_add(segments=seg,ring_count=rings,location=c);o=bpy.context.object;o.name=name;o.scale=s;o.rotation_euler=rot;bpy.ops.object.transform_apply(location=False,rotation=True,scale=True);return o
def tube(name,points,cross,sides=24,crease=0):
 P=[Vector(p) for p in points];verts=[];faces=[]
 for j,p in enumerate(P):
  axis=(P[min(j+1,len(P)-1)]-P[max(j-1,0)]).normalized();up=Vector((1,0,0));up=(up-axis*up.dot(axis)).normalized()
  if up.length<.01:up=Vector((0,1,0))
  v=axis.cross(up).normalized();rx,ry=cross[j]
  for k in range(sides):
   a=k*TAU/sides;wave=1+crease*math.sin(a*5+j*2.3)+(.021*math.sin(j*2.8+.35*math.sin(a*3)) if name=='trunk' else 0)
   verts.append(tuple(p+up*math.cos(a)*rx*wave+v*math.sin(a)*ry*wave))
 for j in range(len(P)-1):
  for i in range(sides):faces.append((j*sides+i,j*sides+(i+1)%sides,(j+1)*sides+(i+1)%sides,(j+1)*sides+i))
 faces.extend([tuple(reversed(range(sides))),tuple(range((len(P)-1)*sides,len(P)*sides))])
 me=bpy.data.meshes.new(name);me.from_pydata(verts,[],faces);me.update();o=bpy.data.objects.new(name,me);scene.collection.objects.link(o);return o
def refine(P,R,steps=3):
 pp=[];rr=[]
 for j in range(len(P)-1):
  a,b=Vector(P[j]),Vector(P[j+1]);pre=Vector(P[max(0,j-1)]);post=Vector(P[min(len(P)-1,j+2)])
  for i in range(steps):
   t=i/steps;t2=t*t;t3=t2*t;p=.5*((2*a)+(-pre+b)*t+(2*pre-5*a+4*b-post)*t2+(-pre+3*a-3*b+post)*t3);pp.append(tuple(p));rr.append(tuple((1-t)*np.array(R[j])+t*np.array(R[j+1])))
 pp.append(P[-1]);rr.append(R[-1]);return pp,rr
def join(obs,name):
 bpy.ops.object.select_all(action='DESELECT')
 for o in obs:o.select_set(True)
 bpy.context.view_layer.objects.active=obs[0];bpy.ops.object.join();o=bpy.context.object;o.name=name;return o
flesh=[];ears=[]
# Adult European wild rabbit: compact rounded arched hindquarter, low hunched chest,
# strong bent rear legs with long planted feet, short front feet, modest rounded cottontail.
q,r=refine([(0,-.64,.53),(0,-.48,.58),(0,-.20,.60),(0,.09,.64),(0,.35,.65),(0,.58,.59),(0,.73,.53)],[(.09,.12),(.154,.185),(.225,.251),(.275,.304),(.298,.331),(.249,.272),(.10,.105)],16);flesh.append(tube('rabbit compact oval hunched body',q,r,88,.003))
flesh.append(ell('rabbit upper back and rounded rump',(0,.36,.70),(.276,.33,.283),(-.08,0,0),seg=60,rings=40))
flesh.append(ell('rabbit short chest and sloping neck',(0,-.55,.64),(.16,.228,.199),(.16,0,0),seg=56,rings=36))
# Longish triangular skull with small narrowing muzzle, pronounced round side eyes, compact natural jaw.
P=[(0,-.59,.75),(0,-.70,.85),(0,-.84,.87),(0,-.97,.82),(0,-1.07,.75),(0,-1.14,.724)]
R=[(.106,.125),(.145,.158),(.152,.155),(.132,.125),(.092,.083),(.057,.054)]
q,r=refine(P,R,12);flesh.append(tube('rabbit short tapered cranial wedge',q,r,64,.003))
flesh.append(ell('rabbit compact lower jaw',(0,-.97,.713),(.084,.136,.062),(-.12,0,0),seg=48,rings=30))
for sx in [-1,1]:
 # Rounded hind leg muscle attached continuously to rump, articulated bend around tucked hock.
 flesh.append(ell('rabbit muscular crouched hind haunch',(sx*.225,.34,.46),(.176,.257,.263),(-.22,0,sx*.10),seg=58,rings=38))
 P=[(sx*.206,.45,.66),(sx*.275,.29,.45),(sx*.282,.15,.27),(sx*.277,.30,.14),(sx*.265,.44,.082),(sx*.263,.31,.059)]
 R=[(.155,.174),(.135,.159),(.080,.093),(.064,.082),(.053,.064),(.074,.095)]
 q,r=refine(P,R,11);flesh.append(tube('rabbit folded strong hindlimb',q,r,48,.003))
 paw=(sx*.264,.26,.059);flesh.append(ell('rabbit elongated flat hind foot',paw,(.081,.198,.055),(.02,0,0),seg=50,rings=32))
 for j in range(4):flesh.append(ell('rabbit hind foot small padded toes',(paw[0]+(j-1.5)*.032,.09,.045),(.025,.051,.034),seg=28,rings=18))
 flesh.append(ell('rabbit modest front shoulder',(sx*.114,-.43,.49),(.099,.144,.176),(.13,0,sx*.07),seg=46,rings=30))
 P=[(sx*.116,-.44,.56),(sx*.146,-.43,.35),(sx*.151,-.47,.19),(sx*.151,-.51,.092),(sx*.151,-.58,.055)]
 R=[(.087,.104),(.066,.080),(.047,.056),(.044,.062),(.057,.086)]
 q,r=refine(P,R,9);flesh.append(tube('rabbit short slender forelimb',q,r,42,.003))
 paw=(sx*.151,-.58,.055);flesh.append(ell('rabbit small rounded front paw',paw,(.063,.105,.050),seg=42,rings=26))
 for j in range(4):flesh.append(ell('rabbit front foot small toes',(paw[0]+(j-1.5)*.023,paw[1]-.072,.042),(.019,.037,.028),seg=28,rings=18))
 flesh.append(ell('rabbit natural jaw cheek',(sx*.112,-.874,.793),(.055,.088,.077),(.05,sx*.11,0),seg=44,rings=28))
 flesh.append(ell('rabbit tapered paired whisker pad',(sx*.039,-1.099,.72),(.049,.062,.036),(0,sx*.08,0),seg=44,rings=26))
 # Separate ears seated in actual skull, each flexible rigged pinna; wild rabbit moderately long, not hare.
 # Curved cross-section and narrow rounded upper tip, broad basal pinna flattening front-back.
 q,r=refine([(sx*.073,-.722,.968),(sx*.106,-.696,1.065),(sx*.132,-.655,1.184),(sx*.151,-.620,1.315),(sx*.165,-.596,1.417),(sx*.170,-.590,1.454)],[(.051,.042),(.077,.045),(.091,.034),(.075,.026),(.040,.018),(.006,.007)],12)
 ear=tube('rabbit broad long flattened pinna',q,r,52,.003)
 # Slightly concave front face gives realistic auricle channel, not an inflated cylinder.
 for v in ear.data.vertices:
  x,y,z=v.co;cx=sx*(.073+.097*max(0,min(1,(z-.968)/.486)));cy=-.722+.132*max(0,min(1,(z-.968)/.486))
  if y<cy and z>1.045:
   ridge=max(0,1-(abs(x-cx)/.073)**2)*max(0,1-((z-1.24)/.24)**2)
   v.co.y+=.018*ridge
 ear.data.update();ears.append((ear,0,'earL' if sx>0 else 'earR'))
# Short soft tail, pale underside, distinct from hare longer black top.
q,r=refine([(0,.70,.56),(0,.80,.578),(0,.91,.592),(0,.965,.581)],[(.089,.088),(.093,.094),(.065,.064),(.018,.019)],10);flesh.append(tube('rabbit short rounded cottontail',q,r,42,.005))
flesh.append(ell('rabbit small soft tail tip',(0,.929,.587),(.063,.071,.058),(.06,0,0),seg=44,rings=28))
body=join(flesh,aid+'_body_sculpt');act(body);bpy.ops.object.transform_apply(location=True,rotation=True,scale=True);body.data.remesh_voxel_size=.0065;bpy.ops.object.voxel_remesh();mod=body.modifiers.new('Natural sculpt polish','SMOOTH');mod.factor=.48;mod.iterations=6;bpy.ops.object.modifier_apply(modifier=mod.name)
# Rabbit coat follows body, rounded haunch and muzzle; no thick wool clumps.
# The continuous original anatomy above includes the muscular shoulder and enlarged cheeks.
# Fine stochastic directional dense winter guard hair relief; no wool balls or repeated corrugation.
count=len(body.data.vertices);co=np.empty(count*3,np.float32);norms=np.empty_like(co);body.data.vertices.foreach_get('co',co);body.data.vertices.foreach_get('normal',norms);P=co.reshape(-1,3);Nrm=norms.reshape(-1,3);x,y,z=P.T
def noisefield(P,sc,salt):
 Q=P/np.asarray(sc);G=np.floor(Q).astype(np.int64);f=Q-G;f=f*f*(3-2*f);o=np.zeros(len(P))
 for i in (0,1):
  for j in (0,1):
   for k in (0,1):
    H=G+[i,j,k];h=(H[:,0]*73856093)^(H[:,1]*19349663)^(H[:,2]*83492791)^salt;h=(h^(h>>13))*1274126177;h=h^(h>>16)
    weight=(f[:,0] if i else 1-f[:,0])*(f[:,1] if j else 1-f[:,1])*(f[:,2] if k else 1-f[:,2]);o+=weight*((h&0xffffffff)/4294967296.)
 return o-.5
Q=P@np.array([[.97,.05,.23],[-.08,.99,.11],[-.22,-.13,.97]])
env=np.clip((z-.10)/.18,0,1)*np.clip((y+1.13)/.25,0,1)
w=.0048*noisefield(Q,(.018,.018,.062),5302601)+.0018*noisefield(P,(.012,.012,.035),5302602)
P+=Nrm*(w*env)[:,None];P[:,2]=np.maximum(.012,P[:,2]);body.data.vertices.foreach_set('co',P.reshape(-1));body.data.update()
parts=[(body,0,'body')]+ears
for sx in [-1,1]:
 v=Vector((sx*.146,-.887,.880));normal=Vector((sx*.91,-.40,.03)).normalized()
 hit,loc,n,face=body.ray_cast(v+normal*.24,-normal,distance=.48);assert hit,sx
 rot=Vector((0,1,0)).rotation_difference(normal).to_euler()
 parts.append((ell('rabbit large dark almond eye rim',loc+normal*.001,(.048,.007,.034),rot,44,28),2,'head'))
 parts.append((ell('rabbit warm brown iris',loc+normal*.006,(.030,.005,.026),rot,36,22),3,'head'))
 parts.append((ell('rabbit dark round pupil',loc+normal*.010,(.020,.003,.020),rot,32,20),2,'head'))
 for j in range(6):
  p0=Vector((sx*(.035+.008*(j%3)),-1.111,.739-j*.011));n=Vector((sx*.58,-.81,.025)).normalized()
  hit,loc,no,f=body.ray_cast(p0+n*.19,-n,distance=.38)
  if hit:
   p=loc+no*.0013;u=Vector((sx*(.095+.013*(j%3)),-.02,.025-j*.012))
   q,r=refine([tuple(p),tuple(p+u*.5+Vector((0,0,.012))),tuple(p+u)],[(.0015,.0015),(.0008,.0008),(.0003,.0003)],4)
   parts.append((tube('whisker filament',q,r,6),3,'whisker'))
nose=ell('rabbit small charcoal pink-gray nose pad',(0,-1.147,.738),(.042,.020,.028),(.02,0,0),46,28)
for v in nose.data.vertices:
 u=max(0,min(1,(v.co.z+.028)/.056));v.co.x*=.62+.38*u
nose.data.update();parts.append((nose,2,'head'))
# Dark lip crease and whisker dots painted continuously on actual face.
def uv_atlas(o,tile):
 act(o);bpy.ops.object.mode_set(mode='EDIT');bpy.ops.mesh.select_all(action='SELECT');bpy.ops.uv.smart_project(angle_limit=math.radians(66),island_margin=.012);bpy.ops.object.mode_set(mode='OBJECT')
 col,row=tile%2,tile//2
 for loop in o.data.uv_layers.active.data:loop.uv.x=(col+.015+loop.uv.x*.97)/2;loop.uv.y=(row+.015+loop.uv.y*.97)/2
 o.data.materials.clear();o.data.materials.append(mat)
 for f in o.data.polygons:f.use_smooth=True
col=bpy.data.collections.new(aid+' original sculpt');scene.collection.children.link(col);all_lods=[]
for lod,ratio in [('MASTER',1),('HQ',.022),('R0',.0045),('R1',.00125)]:
 obs=[]
 for original,tile,region in parts:
  filament=original.name.startswith('whisker filament') or original.name.startswith('rabbit fine ear tuft hair')
  if (filament and lod in ('R0','R1')) or (lod=='R1' and region not in ('body','earL','earR')):continue
  o=original.copy();o.data=original.data.copy();scene.collection.objects.link(o);act(o)
  if lod!='MASTER' and not filament:
   mod=o.modifiers.new('Silhouette preserving LOD','DECIMATE');mod.ratio=max(.0008,ratio if region=='body' else max(.045,ratio*5.0) if region.startswith('ear') else min(.85,ratio*5));bpy.ops.object.modifier_apply(modifier=mod.name)
  uv_atlas(o,tile);g=o.vertex_groups.new(name='_region_'+region);g.add(list(range(len(o.data.vertices))),1,'REPLACE');obs.append(o)
 mesh=join(obs,aid+'_'+lod);act(mesh);bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
 for v in mesh.data.vertices:v.co*=scale
 mesh.data.validate(verbose=False,clean_customdata=False);mesh.data.update()
 for c in list(mesh.users_collection):c.objects.unlink(mesh)
 col.objects.link(mesh);all_lods.append(mesh);mesh.hide_set(lod!='MASTER');mesh.hide_render=lod!='MASTER';mesh.data.calc_loop_triangles();print('LOD',lod,len(mesh.data.loop_triangles),len(mesh.data.vertices),flush=True)
for original,_,_ in parts:bpy.data.objects.remove(original,do_unlink=True)
bpy.ops.wm.save_as_mainfile(filepath=str(out/(title+'_working.blend')),compress=True)
print('SCULPT_SOURCE_READY',aid,flush=True)

