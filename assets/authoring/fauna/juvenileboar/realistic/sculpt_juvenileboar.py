"""Original juvenile PAN-000054 Eurasian wild boar: proportionate shorter snout, rounder young barrel, natural soft bristles and no adult tusks."""
import bpy,bmesh,math,sys,json
import numpy as np
from pathlib import Path
from mathutils import Vector
out=Path(sys.argv[sys.argv.index('--')+1]);out.mkdir(parents=True,exist_ok=True)
aid='PAN-000054';title='JuvenileBoar';TAU=math.tau;scale=0.28
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
scene=bpy.context.scene;scene.unit_settings.system='METRIC'
rng=np.random.default_rng(53024);N=1024;size=N//2
x,y=np.meshgrid(np.arange(size,dtype=np.float32)/size,np.arange(size,dtype=np.float32)/size)
rgb=np.ones((N,N,4),np.float32);norm=np.empty_like(rgb);norm[:]=(.5,.5,1,1)
# Naturally dark coarse wild boar bristles, leathery skin and iris atlas.
for idx,c in enumerate([(.087,.080,.065),(.035,.027,.022),(.006,.005,.004),(.27,.14,.047)]):
 yy,xx=divmod(idx,2);length=133 if idx==1 else 170
 hair=np.sin((x*length+.67*np.sin(y*TAU*7)+.48*np.sin(y*TAU*31+x*TAU*8))*TAU)*(0.005 if idx!=1 else .010)+np.sin((x*length*1.41+.61*np.sin(y*TAU*11))*TAU)*.004+rng.normal(0,.003,(size,size))
 broad=.015*np.sin(x*TAU*4+np.sin(y*TAU*5))+ .012*np.cos(y*TAU*8)
 data=np.clip(np.asarray(c)+hair[:,:,None]+broad[:,:,None]+rng.normal(0,.009,(size,size,1)),0,1)
 rgb[yy*size:(yy+1)*size,xx*size:(xx+1)*size,:3]=data
 dy,dx=np.gradient(hair);nn=np.stack([-dx*7,-dy*7,np.ones_like(dx)],axis=-1);nn/=np.linalg.norm(nn,axis=-1,keepdims=True);norm[yy*size:(yy+1)*size,xx*size:(xx+1)*size,:3]=nn*.5+.5
def img(name,ary,color='sRGB'):
 im=bpy.data.images.new(name,N,N,alpha=True);im.colorspace_settings.name=color;im.pixels.foreach_set(ary.reshape(-1));im.filepath_raw=str(out/(name+'.png'));im.file_format='PNG';im.save();im.pack();return im
albedo=img('juvenileboar_coat_atlas',rgb);normal=img('juvenileboar_coat_normal',norm,'Non-Color')
mat=bpy.data.materials.new('JuvenileBoar natural coat atlas');mat.use_nodes=True;nodes=mat.node_tree.nodes;links=mat.node_tree.links;p=nodes.get('Principled BSDF');p.inputs['Roughness'].default_value=.87
tex=nodes.new('ShaderNodeTexImage');tex.image=albedo;links.new(tex.outputs['Color'],p.inputs['Base Color']);texn=nodes.new('ShaderNodeTexImage');texn.image=normal;nm=nodes.new('ShaderNodeNormalMap');nm.inputs['Strength'].default_value=.24;links.new(texn.outputs['Color'],nm.inputs['Color']);links.new(nm.outputs['Normal'],p.inputs['Normal'])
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
flesh=[];horns=[]
# Adult male Eurasian wild boar: deep wedge-shaped chest and high bristled withers, tapered low rump, robust short limbs.
q,r=refine([(0,1.06,.85),(0,.87,.93),(0,.57,1.0),(0,.16,1.09),(0,-.28,1.15),(0,-.59,1.14),(0,-.87,1.04),(0,-1.05,.98)],[(.14,.16),(.32,.30),(.38,.36),(.42,.41),(.43,.45),(.42,.44),(.32,.33),(.15,.18)],16);flesh.append(tube('wild boar deep tapered muscular barrel',q,r,88,.003))
flesh.append(ell('juvenile boar soft shoulder transition',(0,-.43,1.44),(.29,.41,.10),(.10,0,0),seg=60,rings=38))
flesh.append(ell('wild boar thick lower chest',(0,-.68,.88),(.31,.32,.24),(.15,0,0),seg=56,rings=36))
# Head is a long wedge with a pronounced low tapered snout and heavy jowls (not spherical pig head).
q,r=refine([(0,-.73,1.14),(0,-.93,1.09),(0,-1.15,.99),(0,-1.38,.88),(0,-1.64,.76),(0,-1.78,.73)],[(.33,.34),(.30,.30),(.255,.25),(.188,.185),(.135,.126),(.115,.096)],14);flesh.append(tube('wild boar long wedge skull and snout',q,r,64,.003))
flesh.append(ell('wild boar compact cranial vault',(0,-1.05,1.12),(.255,.30,.255),(.08,0,0),seg=58,rings=36))
flesh.append(ell('wild boar attached lower jaw',(0,-1.37,.75),(.151,.30,.124),(-.14,0,0),seg=56,rings=34))
flesh.append(ell('wild boar leathery flat snout disc',(0,-1.80,.73),(.141,.069,.104),(0,0,0),seg=60,rings=38))
# Continuous low jagged bristle ridge on the neck/back, following actual taper.
# The broad anatomical crest supports near/far silhouette; individual fine coarse hairs are separate high-tier geometry.
q,r=refine([(0,-.88,1.42),(0,-.68,1.59),(0,-.43,1.68),(0,-.16,1.64),(0,.12,1.48),(0,.40,1.35),(0,.65,1.24)],[(.015,.009),(.025,.014),(.030,.016),(.025,.014),(.019,.012),(.014,.008),(.005,.005)],12);pass # juvenile dorsal profile must be continuous, no raised adult crest
def make_tusk(sx):
 # Actual upward/outward curved lower canines, seated in lower jaw, distinct moderate adult tusks.
 P=[(sx*.136,-1.51,.706),(sx*.190,-1.56,.707),(sx*.245,-1.58,.749),(sx*.271,-1.56,.815),(sx*.273,-1.53,.877),(sx*.260,-1.52,.917)]
 R=[(.049,.046),(.045,.045),(.036,.038),(.026,.029),(.015,.017),(.0025,.003)]
 q,r=refine(P,R,13);return tube('wild boar curved ivory lower tusk',q,r,38,.011)
for sx in [-1,1]:
 # Tapered triangular ears rooted high behind the eye, dark leathery rim.
 q,r=refine([(sx*.165,-1.05,1.23),(sx*.242,-1.03,1.40),(sx*.294,-.99,1.54),(sx*.315,-.98,1.60)],[(.052,.061),(.080,.068),(.044,.035),(.006,.007)],9);flesh.append(tube('wild boar upright pointed ear',q,r,42,.005))
 flesh.append(ell('wild boar robust tapered cheek',(sx*.175,-1.15,.91),(.085,.184,.145),(.14,0,sx*.09),seg=54,rings=34))
 # No exposed tusk on this representative domestic/juvenile animal.
 # Small higher upper canine tucked near mouth, restrained shape.
 P=[(sx*.132,-1.48,.825),(sx*.175,-1.49,.806),(sx*.201,-1.50,.829)];q,r=refine(P,[(.032,.034),(.019,.022),(.003,.004)],8);pass
 # Deep strapping forelimb, compact blunt cloven hoof.
 flesh.append(ell('wild boar sloped muscular forequarter',(sx*.285,-.59,.98),(.16,.25,.30),(.08,0,sx*.07),seg=54,rings=36))
 pts=[(sx*.252,-.57,1.14),(sx*.336,-.56,.87),(sx*.341,-.59,.64),(sx*.345,-.63,.47),(sx*.346,-.61,.29),(sx*.347,-.62,.14),(sx*.347,-.65,.098)]
 rs=[(.175,.185),(.135,.15),(.095,.109),(.063,.078),(.044,.054),(.055,.065),(.071,.082)]
 q,r=refine(pts,rs,8);flesh.append(tube('wild boar stout foreleg',q,r,46,.003))
 flesh.append(ell('wild boar compact thigh',(sx*.247,.79,.88),(.16,.217,.252),(-.12,0,sx*.04),seg=52,rings=34))
 pts=[(sx*.208,.84,1.06),(sx*.287,.72,.82),(sx*.31,.59,.60),(sx*.328,.77,.44),(sx*.331,.88,.29),(sx*.332,.86,.14),(sx*.332,.83,.098)]
 rs=[(.143,.155),(.112,.124),(.074,.090),(.056,.068),(.043,.054),(.054,.064),(.070,.084)]
 q,r=refine(pts,rs,8);flesh.append(tube('wild boar sturdy bent hindleg',q,r,46,.004))
 for yy,cx in [(-.65,.347),(.83,.332)]:
  for j in [-1,1]:
   o=ell('wild boar flattened cloven hoof',(sx*cx+j*.042,yy,.057),(.035,.086,.053),(.05,0,j*.04),seg=42,rings=28)
   for v in o.data.vertices:
    for i,dim in enumerate((.035,.086,.053)):
     u=v.co[i]/dim;v.co[i]=dim*math.copysign(abs(u)**(.48 if i<2 else .57),u)
    v.co.z=max(v.co.z,-.045)
   o.data.update();flesh.append(o)
 for yy,cx in [(-.55,.347),(.93,.332)]:
  for j in [-1,1]:flesh.append(ell('wild boar smaller rear dewclaw',(sx*cx+j*.044,yy,.13),(.018,.028,.023),(.13,0,0),seg=28,rings=18))
# Thin straight tail with small brush and slight droop, not domestic curled pig tail.
q,r=refine([(0,1.03,.99),(0,1.16,.96),(0,1.25,.87),(0,1.30,.74),(0,1.32,.66)],[(.057,.059),(.041,.045),(.029,.032),(.026,.027),(.010,.012)],10);flesh.append(tube('wild boar slender hanging tail',q,r,34,.009))
body=join(flesh,aid+'_body_sculpt');act(body);bpy.ops.object.transform_apply(location=True,rotation=True,scale=True);body.data.remesh_voxel_size=.0085;bpy.ops.object.voxel_remesh();mod=body.modifiers.new('Smooth juvenileboar anatomy','SMOOTH');mod.factor=.53;mod.iterations=6;bpy.ops.object.modifier_apply(modifier=mod.name)
# Fine irregular geometric guard-hair surface: vector-aligned short strands carved into white-coat body only.
count=len(body.data.vertices);co=np.empty(count*3,np.float32);norms=np.empty_like(co)
body.data.vertices.foreach_get('co',co);body.data.vertices.foreach_get('normal',norms);P=co.reshape(-1,3);Nrm=norms.reshape(-1,3);x,y,z=P.T;ax=np.abs(x)
env=np.clip((z-.28)/.23,0,1)*np.clip((1.31-y)/.17,0,1)*np.clip((y+1.65)/.23,0,1)*(ax>.10)*(z>.23)
def field(P,sc,salt):
 Q=P/np.asarray(sc);G=np.floor(Q).astype(np.int64);f=Q-G;f=f*f*(3-2*f);o=np.zeros(len(P))
 for i in (0,1):
  for j in (0,1):
   for k in (0,1):
    H=G+[i,j,k];h=(H[:,0]*73856093)^(H[:,1]*19349663)^(H[:,2]*83492791)^salt;h=(h^(h>>13))*1274126177;h=h^(h>>16)
    weight=(f[:,0] if i else 1-f[:,0])*(f[:,1] if j else 1-f[:,1])*(f[:,2] if k else 1-f[:,2]);o+=weight*((h&0xffffffff)/4294967296.)
 return o-.5
# Fine natural strands flow vertically/rearward, with no repeated deterministic sine bands.
Q=P@np.array([[.973,.052,.226],[-.081,.990,.112],[-.217,-.126,.968]])
w=.0012*field(Q,(.024,.019,.080),50241)+.0007*field(P,(.015,.014,.042),50242)
P+=Nrm*(w*env)[:,None];P[:,2]=np.maximum(.012,P[:,2]);body.data.vertices.foreach_set('co',P.reshape(-1))
body.data.update()
parts=[(body,0,'body')]+[(o,1,'horn') for o in horns]
# Actual fine stiff hairs emerge just below the true dorsal surface; no chunky columns or fur balls.
br=[]
for i in range(0): # eliminate detached near surfaces; real hair normal detail below
 y=-.82+1.45*(i/114);x=.075*math.sin(i*2.399)+.021*math.sin(i*1.8)
 hit,loc,n,face=body.ray_cast(Vector((x,y,2.1)),Vector((0,0,-1)),distance=1.5)
 if not hit:continue
 length=.042+.049*math.exp(-((y+.41)/.55)**2)+.012*math.sin(i*2.1)
 base=loc-Vector((0,0,.004));mid=loc+Vector((.007*math.sin(i*1.4),.020,length*.49));tip=loc+Vector((.011*math.sin(i*.82),.043,length))
 q,r=refine([tuple(base),tuple(mid),tuple(tip)],[(.0041,.0041),(.0027,.0027),(.0008,.0008)],2)
 br.append(tube('wild boar fine coarse bristle strand',q,r,5,.003))
if br:parts.append((join(br,'wild boar sculpted fine dorsal guard hairs'),0,'bristle'))
for sx in [-1,1]:
 # Dark almond lid with rich amber iris and horizontal pupil, all attached at actual source surface.
 v=Vector((sx*.230,-1.19,1.12));normal=Vector((sx*.94,-.31,.035)).normalized()
 hit,loc,n,face=body.ray_cast(v+normal*.27,-normal,distance=.54);assert hit,sx
 rot=Vector((0,1,0)).rotation_difference(normal).to_euler()
 parts.append((ell('wild boar dark narrow lid',loc+normal*.001,(.046,.005,.030),rot,36,22),2,'head'))
 parts.append((ell('wild boar chestnut brown iris',loc+normal*.005,(.025,.003,.020),rot,32,20),3,'head'))
 parts.append((ell('wild boar dark pupil',loc+normal*.008,(.015,.002,.011),rot,28,18),2,'head'))
 v=Vector((sx*.061,-1.858,.75));nr=Vector((sx*.22,-.97,.025)).normalized();hit,loc,no,f=body.ray_cast(v+nr*.17,-nr,distance=.34);assert hit
 parts.append((ell('wild boar prominent dark nostril',loc+nr*.001,(.034,.004,.019),Vector((0,1,0)).rotation_difference(nr).to_euler(),34,20),2,'head'))
# Same anatomical correction on master, all overlays, and every runtime LOD.
def smoothstep(a,b,x):
 t=max(0,min(1,(x-a)/(b-a)));return t*t*(3-2*t)
for o,_,_ in parts:
 m=o.matrix_world.copy();inv=m.inverted()
 for v in o.data.vertices:
  q=m@v.co;x,y,z=q
  # Compact juvenile snout with a rounded cheek, retain nostril and ear alignment.
  muzzle=smoothstep(-1.13,-1.82,y)
  q.y=y+.14*muzzle
  q.x=x*(1+.10*smoothstep(-.90,-1.25,y)*smoothstep(-1.76,-1.43,y))
  # Slightly fuller young belly and hindquarter, no change at planted hooves.
  torso=smoothstep(.42,.86,z)*smoothstep(-1.06,-.75,y)*smoothstep(1.13,.78,y)
  q.x*=1+.045*torso
  v.co=inv@q
 o.data.update()

def uv_atlas(o,tile):
 act(o);bpy.ops.object.mode_set(mode='EDIT');bpy.ops.mesh.select_all(action='SELECT');bpy.ops.uv.smart_project(angle_limit=math.radians(66),island_margin=.012);bpy.ops.object.mode_set(mode='OBJECT')
 col,row=tile%2,tile//2
 for loop in o.data.uv_layers.active.data:loop.uv.x=(col+.015+loop.uv.x*.97)/2;loop.uv.y=(row+.015+loop.uv.y*.97)/2
 o.data.materials.clear();o.data.materials.append(mat)
 for f in o.data.polygons:f.use_smooth=True
col=bpy.data.collections.new(aid+' original sculpt');scene.collection.children.link(col)
for lod,ratio in [('MASTER',1),('HQ',.0204),('R0',.00365),('R1',.00125)]:
 obs=[]
 for original,tile,region in parts:
  if (lod=='R1' and region not in ('body','horn')) or (lod=='R0' and region=='bristle'):continue # tiny face overlays are baked into distant mesh; avoid detached subpixel geometry
  claw=original.name.startswith('juvenileboar claw')
  if claw and lod in ('R0','R1'):continue
  o=original.copy();o.data=original.data.copy();scene.collection.objects.link(o);act(o)
  if lod!='MASTER':
   mod=o.modifiers.new('Silhouette preserving LOD','DECIMATE');mod.ratio=.34 if region=='bristle' else .15 if claw else .15 if original.name.startswith('juvenileboar inner ear') and lod=='HQ' else .05 if original.name.startswith('juvenileboar inner ear') and lod=='R0' else .018 if original.name.startswith('juvenileboar inner ear') else max(.0008,ratio if region=='body' else ratio*2.8 if region=='horn' else min(.85,ratio*4));bpy.ops.object.modifier_apply(modifier=mod.name)
  uv_atlas(o,tile);g=o.vertex_groups.new(name='_region_'+region);g.add(list(range(len(o.data.vertices))),1,'REPLACE');obs.append(o)
 mesh=join(obs,aid+'_'+lod);act(mesh);bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
 for v in mesh.data.vertices:v.co*=scale
 mesh.data.validate(verbose=False,clean_customdata=False);mesh.data.update()
 for c in list(mesh.users_collection):c.objects.unlink(mesh)
 col.objects.link(mesh);mesh.hide_set(lod!='MASTER');mesh.hide_render=lod!='MASTER';mesh.data.calc_loop_triangles();print('LOD',lod,len(mesh.data.loop_triangles),len(mesh.data.vertices),flush=True)
for original,_,_ in parts:bpy.data.objects.remove(original,do_unlink=True)
bpy.ops.wm.save_as_mainfile(filepath=str(out/'JuvenileBoar_working.blend'),compress=True)
print('SCULPT_SOURCE_READY',aid,flush=True)

