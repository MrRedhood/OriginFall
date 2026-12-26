"""OriginFall FAU-000032: original adult European brown hare, elongated athletic body / taller ears with dark tips / long rear limbs, realistic exterior and mobile LOD.
No gameplay or real-world animal harm instructions. Blender 4.3.2.
"""
import bpy,bmesh,math,sys,json
import numpy as np
from pathlib import Path
from mathutils import Vector
out=Path(sys.argv[sys.argv.index('--')+1]);out.mkdir(parents=True,exist_ok=True)
aid='FAU-000032';title='Hare';TAU=math.tau;scale=.29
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
albedo=img('hare_coat_atlas',rgb);normal=img('hare_coat_normal',norm,'Non-Color')
mat=bpy.data.materials.new('Hare natural coat mane muzzle atlas');mat.use_nodes=True;nodes=mat.node_tree.nodes;links=mat.node_tree.links;p=nodes.get('Principled BSDF');p.inputs['Roughness'].default_value=.87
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
# Adult European brown hare: long lean arched body, larger high rump, athletic folded hindlimbs,
# longer lower front legs, enormous rear feet, elongated narrow head, very tall black-tipped ears.
q,r=refine([(0,-.77,.66),(0,-.59,.68),(0,-.33,.69),(0,-.04,.71),(0,.25,.78),(0,.56,.79),(0,.76,.71),(0,.90,.63)],[(.077,.11),(.132,.166),(.177,.205),(.205,.234),(.243,.282),(.268,.311),(.206,.242),(.07,.10)],16);flesh.append(tube('hare elongated lean arched barrel',q,r,86,.003))
flesh.append(ell('hare narrow high arched lumbar rump',(0,.49,.84),(.244,.35,.275),(-.10,0,0),seg=60,rings=40))
flesh.append(ell('hare defined lightly muscled chest and lifted neck',(0,-.66,.79),(.132,.238,.204),(.20,0,0),seg=56,rings=36))
# Elongated angular hare face, smaller cheek, broad dark eye and sharply tapered muzzle.
P=[(0,-.70,.91),(0,-.82,1.01),(0,-.96,1.035),(0,-1.09,.984),(0,-1.22,.903),(0,-1.30,.859)]
R=[(.088,.109),(.13,.143),(.137,.141),(.103,.108),(.065,.067),(.047,.043)]
q,r=refine(P,R,12);flesh.append(tube('hare elongated narrow facial wedge',q,r,62,.003))
flesh.append(ell('hare slim lower jaw',(0,-1.12,.864),(.065,.141,.049),(-.13,0,0),seg=48,rings=30))
for sx in [-1,1]:
 flesh.append(ell('hare strong high hamstring and haunch',(sx*.203,.48,.58),(.158,.282,.306),(-.30,0,sx*.07),seg=58,rings=38))
 P=[(sx*.187,.59,.86),(sx*.253,.39,.58),(sx*.267,.23,.37),(sx*.263,.40,.20),(sx*.252,.58,.101),(sx*.25,.40,.064)]
 R=[(.142,.164),(.114,.146),(.069,.086),(.052,.069),(.044,.057),(.062,.084)]
 q,r=refine(P,R,11);flesh.append(tube('hare long folded rear limb',q,r,48,.003))
 paw=(sx*.251,.35,.059);flesh.append(ell('hare elongated narrow padded hind foot',paw,(.070,.236,.054),(.015,0,0),seg=50,rings=30))
 for j in range(4):flesh.append(ell('hare long hind foot toes',(paw[0]+(j-1.5)*.028,.135,.043),(.022,.055,.032),seg=28,rings=18))
 flesh.append(ell('hare lean front scapula',(sx*.101,-.54,.60),(.081,.142,.201),(.14,0,sx*.065),seg=46,rings=30))
 P=[(sx*.103,-.54,.70),(sx*.126,-.54,.50),(sx*.135,-.53,.29),(sx*.138,-.59,.101),(sx*.138,-.66,.055)]
 R=[(.073,.09),(.053,.064),(.038,.049),(.040,.051),(.050,.075)]
 q,r=refine(P,R,11);flesh.append(tube('hare long slender forelimb',q,r,42,.003))
 paw=(sx*.139,-.66,.055);flesh.append(ell('hare slim front paw',paw,(.057,.103,.049),seg=42,rings=26))
 for j in range(4):flesh.append(ell('hare front foot toes',(paw[0]+(j-1.5)*.022,paw[1]-.071,.041),(.019,.035,.028),seg=28,rings=18))
 flesh.append(ell('hare restrained cheek',(sx*.103,-.99,.932),(.047,.083,.067),(.05,sx*.08,0),seg=44,rings=28))
 flesh.append(ell('hare paired narrow whisker pads',(sx*.034,-1.269,.857),(.043,.058,.031),(0,sx*.08,0),seg=42,rings=26))
 # Characteristically longer more erect ears: narrow tapered pinnae, tips sweep outward, full black apical patch.
 q,r=refine([(sx*.069,-.835,1.106),(sx*.102,-.797,1.241),(sx*.139,-.746,1.398),(sx*.167,-.704,1.542),(sx*.19,-.68,1.681),(sx*.196,-.674,1.722)],[(.053,.043),(.066,.044),(.074,.034),(.059,.026),(.031,.015),(.0045,.006)],13)
 ear=tube('hare elongated narrow pointed pinna',q,r,52,.002)
 for v in ear.data.vertices:
  x,y,z=v.co;t=max(0,min(1,(z-1.148)/.574));cx=sx*(.073+.123*t);cy=-.824+.15*t
  if y<cy and z>1.21:
   ridge=max(0,1-(abs(x-cx)/.062)**2)*max(0,1-((z-1.43)/.27)**2)
   v.co.y+=.021*ridge
 ear.data.update();ears.append((ear,0,'earL' if sx>0 else 'earR'))
# Hare tail narrow raised black dorsal surface, pale underside, longer than rabbit cottontail.
q,r=refine([(0,.84,.67),(0,.96,.706),(0,1.08,.755),(0,1.14,.78)],[(.077,.080),(.083,.074),(.056,.058),(.011,.016)],12);flesh.append(tube('hare raised elongated narrow tail',q,r,42,.005))
body=join(flesh,aid+'_body_sculpt');act(body);bpy.ops.object.transform_apply(location=True,rotation=True,scale=True);body.data.remesh_voxel_size=.0065;bpy.ops.object.voxel_remesh();mod=body.modifiers.new('Natural sculpt polish','SMOOTH');mod.factor=.48;mod.iterations=6;bpy.ops.object.modifier_apply(modifier=mod.name)
# Hare coat follows body, rounded haunch and muzzle; no thick wool clumps.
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
env=np.clip((z-.11)/.20,0,1)*np.clip((y+1.28)/.25,0,1)
w=.0048*noisefield(Q,(.018,.018,.062),5302601)+.0018*noisefield(P,(.012,.012,.035),5302602)
P+=Nrm*(w*env)[:,None];P[:,2]=np.maximum(.012,P[:,2]);body.data.vertices.foreach_set('co',P.reshape(-1));body.data.update()
parts=[(body,0,'body')]+ears
for sx in [-1,1]:
 v=Vector((sx*.132,-1.029,1.044));normal=Vector((sx*.90,-.435,.035)).normalized()
 hit,loc,n,face=body.ray_cast(v+normal*.24,-normal,distance=.48);assert hit,sx
 rot=Vector((0,1,0)).rotation_difference(normal).to_euler()
 parts.append((ell('hare dark almond lid',loc+normal*.001,(.049,.006,.035),rot,44,28),2,'head'))
 parts.append((ell('hare warm amber brown iris',loc+normal*.006,(.029,.004,.025),rot,36,22),3,'head'))
 parts.append((ell('hare dark broad pupil',loc+normal*.009,(.021,.003,.020),rot,32,20),2,'head'))
 for j in range(6):
  p0=Vector((sx*(.029+.007*(j%3)),-1.274,.869-j*.010));n=Vector((sx*.56,-.825,.025)).normalized()
  hit,loc,no,f=body.ray_cast(p0+n*.19,-n,distance=.38)
  if hit:
   p=loc+no*.0013;u=Vector((sx*(.093+.013*(j%3)),-.022,.022-j*.011))
   q,r=refine([tuple(p),tuple(p+u*.5+Vector((0,0,.011))),tuple(p+u)],[(.0014,.0014),(.0008,.0008),(.0003,.0003)],4)
   parts.append((tube('whisker filament',q,r,6),3,'whisker'))
nose=ell('hare small dark gray nose',(0,-1.307,.869),(.036,.019,.025),(.02,0,0),46,28)
for v in nose.data.vertices:
 u=max(0,min(1,(v.co.z+.025)/.05));v.co.x*=.65+.35*u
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
  filament=original.name.startswith('whisker filament') or original.name.startswith('hare fine ear tuft hair')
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

