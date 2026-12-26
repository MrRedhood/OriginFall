"""OriginFall FAU-000026: original adult male lynx, realistic exterior sculpt and mobile LOD.
No gameplay or real-world animal harm instructions. Blender 4.3.2.
"""
import bpy,bmesh,math,sys,json
import numpy as np
from pathlib import Path
from mathutils import Vector
out=Path(sys.argv[sys.argv.index('--')+1]);out.mkdir(parents=True,exist_ok=True)
aid='FAU-000026';title='Lynx';TAU=math.tau;scale=.55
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
albedo=img('lynx_coat_atlas',rgb);normal=img('lynx_coat_normal',norm,'Non-Color')
mat=bpy.data.materials.new('Lynx natural coat mane muzzle atlas');mat.use_nodes=True;nodes=mat.node_tree.nodes;links=mat.node_tree.links;p=nodes.get('Principled BSDF');p.inputs['Roughness'].default_value=.87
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
flesh=[];tufts=[]
# Adult Eurasian lynx: distinctly shorter body, high hindquarters, long powerful snow-walking legs.
torsoP=[(0,-.86,1.04),(0,-.66,1.075),(0,-.38,1.07),(0,-.04,1.045),(0,.26,1.075),(0,.53,1.115),(0,.74,1.10),(0,.91,1.06)]
torsoR=[(.104,.14),(.191,.258),(.223,.283),(.194,.235),(.192,.239),(.234,.267),(.207,.239),(.082,.125)]
pp,rr=refine(torsoP,torsoR,13);flesh.append(tube('lynx compact short high-rumped barrel',pp,rr,88,.004))
flesh.append(ell('lynx high short muscular neck',(0,-.76,1.175),(.167,.242,.204),(.19,0,0),seg=56,rings=34))
# Short face, broad angular cheek line, narrow shallow muzzle and strongly defined jaw.
headP=[(0,-.79,1.30),(0,-.88,1.34),(0,-.98,1.345),(0,-1.065,1.321),(0,-1.115,1.285),(0,-1.165,1.258),(0,-1.213,1.245)]
headR=[(.105,.125),(.162,.154),(.174,.146),(.144,.123),(.105,.090),(.090,.068),(.056,.047)]
q,r=refine(headP,headR,11);flesh.append(tube('lynx angular compact skull',q,r,62,.001))
flesh.append(ell('lynx integrated small lower jaw',(0,-1.106,1.191),(.085,.133,.048),(.08,0,0),seg=48,rings=30))
for sx in [-1,1]:
 flesh.append(ell('lynx long angular shoulder',(sx*.150,-.47,1.00),(.132,.222,.283),(.13,0,sx*.07),50,32))
 flesh.append(ell('lynx powerful raised haunch',(sx*.179,.55,1.045),(.141,.204,.251),(-.23,0,sx*.08),50,32))
 for typ,Y in [('front',-.46),('hind',.59)]:
  if typ=='front':
   pts=[(sx*.157,Y,1.12),(sx*.198,Y-.056,.81),(sx*.214,Y+.025,.55),(sx*.211,Y+.015,.28),(sx*.215,Y-.055,.116),(sx*.216,Y-.13,.055)];rs=[(.127,.155),(.091,.112),(.057,.072),(.044,.057),(.049,.063),(.094,.117)]
  else:
   pts=[(sx*.17,Y,1.14),(sx*.223,Y-.10,.85),(sx*.233,Y-.13,.55),(sx*.228,Y+.07,.385),(sx*.225,Y+.115,.18),(sx*.228,Y+.03,.065)];rs=[(.145,.17),(.128,.151),(.078,.095),(.048,.065),(.045,.057),(.092,.105)]
  q,r=refine(pts,rs,9);flesh.append(tube('lynx long powerful '+typ+' limb',q,r,44,.003))
  paw=(sx*.217 if typ=='front' else sx*.228,Y-.145 if typ=='front' else Y+.034,.064)
  flesh.append(ell(typ+' broad lynx snowshoe paw',paw,(.101,.129,.060),seg=42,rings=26))
  for k in range(4):flesh.append(ell('four broad lynx padded toes',(paw[0]+(k-1.5)*.040,paw[1]-.085,.048),(.031,.05,.036),seg=30,rings=18))
 # Defined, not inflated, cheek and brow. Long pointed cheek ruff ends below ear.
 flesh.append(ell('lynx restrained cheekbone',(sx*.132,-1.016,1.270),(.055,.078,.061),(.08,sx*.10,0),42,28))
 flesh.append(ell('lynx whisker pad',(sx*.047,-1.173,1.238),(.052,.056,.033),(0,sx*.12,0),36,22))
 # Continuous tapered cheek ruff mantle seated along jawline; fine jagged tips rather than thick dangling fingers.
 q,r=refine([(sx*.125,-1.020,1.284),(sx*.161,-.987,1.249),(sx*.190,-.949,1.207),(sx*.211,-.930,1.168)],[(.073,.060),(.063,.048),(.040,.032),(.009,.008)],9)
 flesh.append(tube('lynx cheek ruff tapered mantle',q,r,44,.008))
 for j in range(9):
  t=j/8;root=(sx*(.145+.039*t),-1.039+.17*t,1.245-.025*t)
  end=(sx*(.204+.018*math.sin(t*math.pi)+.007*math.sin(j*2.3)),root[1]+.025,1.174-.030*t+.018*math.sin(j*2.1))
  q,r=refine([root,(sx*(.173+.030*t),root[1]+.012,root[2]-.022),end],[(.017,.017),(.016,.015),(.003,.003)],6)
  flesh.append(tube('fine pointed lynx cheek guard lock',q,r,18,.010))
 # Tall triangular lynx ears narrowing to the tuft; real geometry embedded in head.
 q,r=refine([(sx*.130,-.881,1.427),(sx*.163,-.865,1.487),(sx*.192,-.856,1.545),(sx*.213,-.851,1.600),(sx*.221,-.848,1.636)],[(.073,.047),(.080,.043),(.060,.035),(.028,.022),(.006,.007)],9);flesh.append(tube('lynx tall pointed ear pinna',q,r,48,.002))
 # Black terminal tufts are real tapered hair geometry, independently ear-weighted. Main tuft visible in all tiers.
 q,r=refine([(sx*.219,-.848,1.624),(sx*.230,-.849,1.67),(sx*.242,-.854,1.711),(sx*.245,-.864,1.739)],[(.012,.011),(.009,.008),(.004,.0035),(.0011,.0011)],7);tufts.append((tube('lynx primary black ear tuft',q,r,24),2,'earL' if sx>0 else 'earR'))
 for j in range(6):
  off=(j-2.5)*.0045
  q,r=refine([(sx*.221+off,-.852+off*.45,1.630),(sx*.234+off*1.3,-.851-off*.2,1.675),(sx*.244+off*1.7,-.865+off,1.727+.009*math.sin(j*2.1))],[(.0035,.0034),(.0021,.0020),(.0006,.0006)],6)
  tufts.append((tube('lynx fine ear tuft hair',q,r,8),2,'earL' if sx>0 else 'earR'))
# Distinctive short bobtail black terminal patch; never mistaken for long leopard tail.
pts=[(0,.87,1.06),(0,1.004,1.024),(.015,1.12,.985),(.024,1.18,.960)]
rs=[(.062,.059),(.058,.055),(.044,.044),(.019,.020)]
q,r=refine(pts,rs,10);flesh.append(tube('lynx short black-tipped bobtail',q,r,46,.005));flesh.append(ell('lynx rounded short tail end',(.025,1.178,.96),(.019,.027,.021),seg=34,rings=22))
body=join(flesh,aid+'_body_sculpt');act(body);bpy.ops.object.transform_apply(location=True,rotation=True,scale=True);body.data.remesh_voxel_size=.0075;bpy.ops.object.voxel_remesh();mod=body.modifiers.new('Natural sculpt polish','SMOOTH');mod.factor=.48;mod.iterations=6;bpy.ops.object.modifier_apply(modifier=mod.name)
# Lynxs have a broad neck and cheek ruff, but no mane or tail tuft.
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
env=np.clip((z-.12)/.18,0,1)*np.clip((y+1.13)/.25,0,1)
w=.0048*noisefield(Q,(.018,.018,.062),5302601)+.0018*noisefield(P,(.012,.012,.035),5302602)
P+=Nrm*(w*env)[:,None];P[:,2]=np.maximum(.012,P[:,2]);body.data.vertices.foreach_set('co',P.reshape(-1));body.data.update()
parts=[(body,0,'body')]+tufts
for sx in [-1,1]:
 v=Vector((sx*.130,-1.069,1.375));normal=Vector((sx*.64,-.768,.020)).normalized()
 hit,loc,n,face=body.ray_cast(v+normal*.29,-normal,distance=.58);assert hit,sx
 rot=Vector((0,1,0)).rotation_difference(normal).to_euler()
 parts.append((ell('lynx dark almond eye rim',loc+normal*.0008,(.032,.005,.022),rot,36,22),2,'head'))
 parts.append((ell('lynx muted gray-green iris',loc+normal*.005,(.014,.003,.017),rot,30,18),3,'head'))
 parts.append((ell('dark round-oval feline pupil',loc+normal*.007,(.0065,.002,.012),rot,26,16),2,'head'))
 for j in range(6):
  p0=Vector((sx*(.045+.007*(j%3)),-1.185,1.247-j*.008));n=Vector((sx*.54,-.84,.025)).normalized()
  hit,loc,no,f=body.ray_cast(p0+n*.19,-n,distance=.38)
  if hit:
   p=loc+no*.0013;u=Vector((sx*(.084+.011*(j%3)),-.026,.020-j*.009))
   q,r=refine([tuple(p),tuple(p+u*.5+Vector((0,0,.010))),tuple(p+u)],[(.00125,.00125),(.00068,.00068),(.00022,.00022)],4)
   parts.append((tube('whisker filament',q,r,6),3,'whisker'))
 v=Vector((sx*.031,-1.244,1.252));nr=Vector((sx*.35,-.94,.02)).normalized()
 hit,loc,no,f=body.ray_cast(v+nr*.19,-nr,distance=.38)
 if hit:parts.append((ell('lynx dark nostril',loc+nr*.001,(.014,.004,.008),Vector((0,1,0)).rotation_difference(nr).to_euler(),30,18),2,'head'))
nose=ell('lynx charcoal-gray nose pad',(0,-1.221,1.253),(.049,.021,.028),(.02,0,0),48,30)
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
for lod,ratio in [('MASTER',1),('HQ',.023),('R0',.0045),('R1',.00125)]:
 obs=[]
 for original,tile,region in parts:
  filament=original.name.startswith('whisker filament') or original.name.startswith('lynx fine ear tuft hair')
  if (filament and lod in ('R0','R1')) or (lod=='R1' and region not in ('body','earL','earR')):continue
  o=original.copy();o.data=original.data.copy();scene.collection.objects.link(o);act(o)
  if lod!='MASTER' and not filament:
   mod=o.modifiers.new('Silhouette preserving LOD','DECIMATE');mod.ratio=max(.0008,ratio if region=='body' else ratio*2.8 if region.startswith('ear') else min(.85,ratio*5));bpy.ops.object.modifier_apply(modifier=mod.name)
  uv_atlas(o,tile);g=o.vertex_groups.new(name='_region_'+region);g.add(list(range(len(o.data.vertices))),1,'REPLACE');obs.append(o)
 mesh=join(obs,aid+'_'+lod);act(mesh);bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
 for v in mesh.data.vertices:v.co*=scale
 mesh.data.validate(verbose=False,clean_customdata=False);mesh.data.update()
 for c in list(mesh.users_collection):c.objects.unlink(mesh)
 col.objects.link(mesh);all_lods.append(mesh);mesh.hide_set(lod!='MASTER');mesh.hide_render=lod!='MASTER';mesh.data.calc_loop_triangles();print('LOD',lod,len(mesh.data.loop_triangles),len(mesh.data.vertices),flush=True)
for original,_,_ in parts:bpy.data.objects.remove(original,do_unlink=True)
bpy.ops.wm.save_as_mainfile(filepath=str(out/(title+'_working.blend')),compress=True)
print('SCULPT_SOURCE_READY',aid,flush=True)

