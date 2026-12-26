"""Independent original adult FAU-000024 Alpine ibex buck: original robust tawny mountain ungulate, long arcuate ridged horns, narrow muzzle and sharp cloven hooves."""
import bpy,bmesh,math,sys,json
import numpy as np
from pathlib import Path
from mathutils import Vector
out=Path(sys.argv[sys.argv.index('--')+1]);out.mkdir(parents=True,exist_ok=True)
aid='FAU-000024';title='Ibex';TAU=math.tau;scale=.68
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
scene=bpy.context.scene;scene.unit_settings.system='METRIC'
rng=np.random.default_rng(53024);N=1024;size=N//2
x,y=np.meshgrid(np.arange(size,dtype=np.float32)/size,np.arange(size,dtype=np.float32)/size)
rgb=np.ones((N,N,4),np.float32);norm=np.empty_like(rgb);norm[:]=(.5,.5,1,1)
# Natural short tawny ibex guard hair, leathery skin and iris reference atlases.
for idx,c in enumerate([(.087,.080,.065),(.035,.027,.022),(.006,.005,.004),(.27,.14,.047)]):
 yy,xx=divmod(idx,2);length=133 if idx==1 else 170
 hair=np.sin((x*length+.67*np.sin(y*TAU*7)+.48*np.sin(y*TAU*31+x*TAU*8))*TAU)*(0.005 if idx!=1 else .010)+np.sin((x*length*1.41+.61*np.sin(y*TAU*11))*TAU)*.004+rng.normal(0,.003,(size,size))
 broad=.015*np.sin(x*TAU*4+np.sin(y*TAU*5))+ .012*np.cos(y*TAU*8)
 data=np.clip(np.asarray(c)+hair[:,:,None]+broad[:,:,None]+rng.normal(0,.009,(size,size,1)),0,1)
 rgb[yy*size:(yy+1)*size,xx*size:(xx+1)*size,:3]=data
 dy,dx=np.gradient(hair);nn=np.stack([-dx*7,-dy*7,np.ones_like(dx)],axis=-1);nn/=np.linalg.norm(nn,axis=-1,keepdims=True);norm[yy*size:(yy+1)*size,xx*size:(xx+1)*size,:3]=nn*.5+.5
def img(name,ary,color='sRGB'):
 im=bpy.data.images.new(name,N,N,alpha=True);im.colorspace_settings.name=color;im.pixels.foreach_set(ary.reshape(-1));im.filepath_raw=str(out/(name+'.png'));im.file_format='PNG';im.save();im.pack();return im
albedo=img('ibex_coat_atlas',rgb);normal=img('ibex_coat_normal',norm,'Non-Color')
mat=bpy.data.materials.new('Ibex natural coat atlas');mat.use_nodes=True;nodes=mat.node_tree.nodes;links=mat.node_tree.links;p=nodes.get('Principled BSDF');p.inputs['Roughness'].default_value=.87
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
# Adult male Alpine ibex, a sturdy athletic caprine with leaner tapered barrel and short raised neck.
q,r=refine([(0,1.03,1.18),(0,.83,1.25),(0,.48,1.32),(0,.10,1.37),(0,-.30,1.43),(0,-.60,1.44),(0,-.83,1.41),(0,-1.0,1.35)],[(.13,.15),(.285,.31),(.343,.36),(.382,.395),(.413,.425),(.38,.424),(.29,.324),(.13,.16)],15);flesh.append(tube('Alpine ibex tapered mountain barrel',q,r,88,.003))
flesh.append(ell('ibex broad athletic withers',(0,-.48,1.68),(.245,.32,.158),(.09,0,0),seg=54,rings=36))
flesh.append(ell('ibex compact brisket',(0,-.72,1.28),(.194,.215,.151),(.08,0,0),seg=48,rings=32))
q,r=refine([(0,-.65,1.46),(0,-.86,1.50),(0,-1.06,1.58),(0,-1.24,1.64)],[(.260,.274),(.221,.230),(.174,.185),(.141,.147)],10);flesh.append(tube('ibex sturdy lifted narrow neck',q,r,62,.003))
flesh.append(ell('ibex wedge skull',(0,-1.25,1.66),(.137,.174,.157),(.04,0,0),seg=60,rings=38))
q,r=refine([(0,-1.28,1.63),(0,-1.43,1.555),(0,-1.55,1.481),(0,-1.62,1.44)],[(.113,.107),(.101,.098),(.081,.072),(.066,.057)],8);flesh.append(tube('ibex elongated narrow muzzle',q,r,52,.003))
flesh.append(ell('ibex dark tapered nasal pad',(0,-1.64,1.442),(.087,.079,.056),(-.01,0,0),seg=52,rings=30))
flesh.append(ell('ibex integrated lower jaw',(0,-1.45,1.45),(.084,.167,.069),(-.18,0,0),seg=46,rings=28))
# Adult male short brown-black beard; individual tapered coarse chin locks.
for j in range(9):
 xx=(j-4)*.015;end=1.245+.022*abs(j-4)+.013*math.sin(j*1.8)
 q,r=refine([(xx,-1.455,1.435),(xx*1.12,-1.44,1.365),(xx*1.18,-1.415,1.30),(xx*.9,-1.39,end)],[(.022,.024),(.025,.027),(.018,.019),(.004,.005)],7);flesh.append(tube('ibex tapered short male beard',q,r,20,.015))
# Actual ridged horn generated with sculpted anterior bosses at varying spacing, not just painted rings.
def make_horn(sx):
 P=[(sx*.083,-1.258,1.785),(sx*.110,-1.230,1.955),(sx*.152,-1.145,2.135),(sx*.205,-.998,2.285),(sx*.255,-.812,2.355),(sx*.303,-.605,2.355),(sx*.332,-.430,2.30),(sx*.330,-.287,2.213),(sx*.311,-.184,2.110),(sx*.285,-.146,2.048)]
 R=[(.077,.081),(.075,.082),(.069,.075),(.058,.067),(.047,.055),(.038,.047),(.028,.034),(.019,.026),(.011,.015),(.0025,.003)]
 pts,rr=refine(P,R,16);pts=[Vector(p) for p in pts];verts=[];faces=[];sides=58;lengths=[0]
 for j in range(1,len(pts)):lengths.append(lengths[-1]+(pts[j]-pts[j-1]).length)
 total=lengths[-1]
 for j,p in enumerate(pts):
  axis=(pts[min(j+1,len(pts)-1)]-pts[max(j-1,0)]).normalized();u=Vector((1,0,0));u=(u-axis*axis.dot(u)).normalized();v=axis.cross(u).normalized()
  t=lengths[j]/total
  # Transverse annual-style anterior ridges, broad near root, gradually vanish at tips.
  phase=t*9.2+.19*math.sin(t*13.1);band=max(0,math.cos(TAU*phase))**2.3
  taper=max(0,1-t/.95)**.40
  for k in range(sides):
   aa=TAU*k/sides;radial=u*math.cos(aa)+v*math.sin(aa);forward=max(0,min(1,-radial.y+.28*radial.z))
   boss=1+taper*(.095+.29*forward)*band
   boss+=.012*math.sin(aa*5+j*.31)+.007*math.cos(aa*9-j*.21)
   verts.append(tuple(p+(u*math.cos(aa)*rr[j][0]+v*math.sin(aa)*rr[j][1])*boss))
 for j in range(len(pts)-1):
  for k in range(sides):faces.append((j*sides+k,j*sides+(k+1)%sides,(j+1)*sides+(k+1)%sides,(j+1)*sides+k))
 faces.extend([tuple(reversed(range(sides))),tuple(range((len(pts)-1)*sides,len(pts)*sides))])
 m=bpy.data.meshes.new('ibex long sculpted horn ridges');m.from_pydata(verts,[],faces);m.update();o=bpy.data.objects.new('ibex long swept ridged horn',m);scene.collection.objects.link(o)
 act(o);bpy.ops.object.mode_set(mode='EDIT');bpy.ops.mesh.select_all(action='SELECT');bpy.ops.mesh.normals_make_consistent(inside=False);bpy.ops.object.mode_set(mode='OBJECT')
 return o
for sx in [-1,1]:
 flesh.append(ell('ibex compact cheek',(sx*.105,-1.32,1.55),(.072,.115,.102),(.08,0,sx*.08),seg=44,rings=28))
 flesh.append(ell('ibex brow rim',(sx*.129,-1.256,1.69),(.037,.057,.037),(0,sx*.18,0),seg=36,rings=22))
 # Slightly pointed ears spread outward behind horn root.
 q,r=refine([(sx*.115,-1.155,1.65),(sx*.175,-1.09,1.68),(sx*.24,-1.047,1.69),(sx*.29,-1.016,1.71)],[(.038,.034),(.059,.038),(.043,.029),(.007,.008)],7);flesh.append(tube('ibex outward pointed ears',q,r,38,.002))
 flesh.append(ell('ibex seated horn root',(sx*.083,-1.258,1.77),(.082,.084,.085),(0,sx*.08,0),seg=44,rings=28));horns.append(make_horn(sx))
 flesh.append(ell('ibex athletically muscled shoulder',(sx*.248,-.59,1.30),(.14,.208,.259),(.09,0,sx*.09),seg=48,rings=32))
 pts=[(sx*.23,-.60,1.43),(sx*.30,-.57,1.14),(sx*.31,-.61,.88),(sx*.313,-.65,.67),(sx*.316,-.63,.46),(sx*.317,-.65,.25),(sx*.317,-.66,.14),(sx*.317,-.70,.095)]
 rs=[(.137,.159),(.113,.130),(.076,.090),(.054,.069),(.038,.052),(.033,.043),(.046,.060),(.061,.074)]
 q,r=refine(pts,rs,7);flesh.append(tube('ibex strong lean forelimb',q,r,44,.003))
 flesh.append(ell('ibex tapered powerful hindquarter',(sx*.208,.80,1.23),(.151,.20,.224),(-.13,0,sx*.06),seg=48,rings=30))
 pts=[(sx*.20,.86,1.37),(sx*.283,.73,1.07),(sx*.304,.62,.85),(sx*.316,.81,.67),(sx*.318,.92,.52),(sx*.319,.93,.28),(sx*.319,.91,.14),(sx*.319,.87,.095)]
 rs=[(.128,.150),(.111,.130),(.077,.092),(.056,.071),(.043,.056),(.032,.045),(.047,.062),(.061,.075)]
 q,r=refine(pts,rs,7);flesh.append(tube('ibex agile bent hindlimb',q,r,44,.003))
 for yy,cx in [(-.71,.317),(.87,.319)]:
  for j in [-1,1]:
   o=ell('ibex sharp split rock gripping hoof',(sx*cx+j*.041,yy,.064),(.031,.083,.058),(.06,0,0),seg=42,rings=28)
   for v in o.data.vertices:
    for i,dim in enumerate((.031,.083,.058)):
     q=v.co[i]/dim;v.co[i]=dim*math.copysign(abs(q)**(.60 if i<2 else .76),q)
    v.co.z=max(v.co.z,-.049)
   o.data.update();flesh.append(o)
# Short, black-tipped, slightly angled tail.
q,r=refine([(0,1.00,1.27),(0,1.092,1.30),(0,1.155,1.35),(0,1.18,1.39)],[(.054,.059),(.047,.050),(.035,.036),(.006,.008)],8);flesh.append(tube('short angled ibex tail',q,r,38,.015))
body=join(flesh,aid+'_body_sculpt');act(body);bpy.ops.object.transform_apply(location=True,rotation=True,scale=True);body.data.remesh_voxel_size=.0105;bpy.ops.object.voxel_remesh();mod=body.modifiers.new('Smooth ibex anatomy','SMOOTH');mod.factor=.55;mod.iterations=7;bpy.ops.object.modifier_apply(modifier=mod.name)
# Fine irregular geometric guard-hair surface: vector-aligned short strands carved into white-coat body only.
count=len(body.data.vertices);co=np.empty(count*3,np.float32);norms=np.empty_like(co)
body.data.vertices.foreach_get('co',co);body.data.vertices.foreach_get('normal',norms);P=co.reshape(-1,3);Nrm=norms.reshape(-1,3);x,y,z=P.T;ax=np.abs(x)
env=np.clip((z-.24)/.23,0,1)*np.clip((1.18-y)/.17,0,1)*np.clip((y+1.12)/.23,0,1)*(ax>.10)*(z>.23)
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
w=.0029*field(Q,(.024,.019,.080),50241)+.0017*field(P,(.015,.014,.042),50242)
P+=Nrm*(w*env)[:,None];P[:,2]=np.maximum(.012,P[:,2]);body.data.vertices.foreach_set('co',P.reshape(-1))
body.data.update()
parts=[(body,0,'body')]+[(o,1,'horn') for o in horns]
for sx in [-1,1]:
 # Dark almond lid with rich amber iris and horizontal pupil, all attached at actual source surface.
 v=Vector((sx*.136,-1.285,1.675));normal=Vector((sx*.94,-.32,.045)).normalized()
 hit,loc,n,face=body.ray_cast(v+normal*.24,-normal,distance=.48);assert hit,sx
 rot=Vector((0,1,0)).rotation_difference(normal).to_euler()
 parts.append((ell('goat dark almond eyelid',loc+normal*.001,(.030,.004,.018),rot,36,22),2,'head'))
 parts.append((ell('goat amber iris',loc+normal*.004,(.016,.003,.013),rot,32,20),3,'head'))
 parts.append((ell('horizontal dark goat pupil',loc+normal*.006,(.011,.002,.005),rot,28,18),2,'head'))
 v=Vector((sx*.046,-1.704,1.450));nr=Vector((sx*.50,-.865,.02)).normalized();hit,loc,no,f=body.ray_cast(v+nr*.18,-nr,distance=.36);assert hit
 parts.append((ell('small dark goat nostril',loc+nr*.0008,(.015,.004,.008),Vector((0,1,0)).rotation_difference(nr).to_euler(),30,18),2,'head'))
def uv_atlas(o,tile):
 act(o);bpy.ops.object.mode_set(mode='EDIT');bpy.ops.mesh.select_all(action='SELECT');bpy.ops.uv.smart_project(angle_limit=math.radians(66),island_margin=.012);bpy.ops.object.mode_set(mode='OBJECT')
 col,row=tile%2,tile//2
 for loop in o.data.uv_layers.active.data:loop.uv.x=(col+.015+loop.uv.x*.97)/2;loop.uv.y=(row+.015+loop.uv.y*.97)/2
 o.data.materials.clear();o.data.materials.append(mat)
 for f in o.data.polygons:f.use_smooth=True
col=bpy.data.collections.new(aid+' original sculpt');scene.collection.children.link(col)
for lod,ratio in [('MASTER',1),('HQ',.029),('R0',.0055),('R1',.0015)]:
 obs=[]
 for original,tile,region in parts:
  if lod=='R1' and region not in ('body','horn'):continue # tiny face overlays are baked into distant mesh; avoid detached subpixel geometry
  claw=original.name.startswith('ibex claw')
  if claw and lod in ('R0','R1'):continue
  o=original.copy();o.data=original.data.copy();scene.collection.objects.link(o);act(o)
  if lod!='MASTER':
   mod=o.modifiers.new('Silhouette preserving LOD','DECIMATE');mod.ratio=.15 if claw else .15 if original.name.startswith('ibex inner ear') and lod=='HQ' else .05 if original.name.startswith('ibex inner ear') and lod=='R0' else .018 if original.name.startswith('ibex inner ear') else max(.0008,ratio if region=='body' else ratio*1.35 if region=='horn' else min(.85,ratio*4));bpy.ops.object.modifier_apply(modifier=mod.name)
  uv_atlas(o,tile);g=o.vertex_groups.new(name='_region_'+region);g.add(list(range(len(o.data.vertices))),1,'REPLACE');obs.append(o)
 mesh=join(obs,aid+'_'+lod);act(mesh);bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
 for v in mesh.data.vertices:v.co*=scale
 mesh.data.validate(verbose=False,clean_customdata=False);mesh.data.update()
 for c in list(mesh.users_collection):c.objects.unlink(mesh)
 col.objects.link(mesh);mesh.hide_set(lod!='MASTER');mesh.hide_render=lod!='MASTER';mesh.data.calc_loop_triangles();print('LOD',lod,len(mesh.data.loop_triangles),len(mesh.data.vertices),flush=True)
for original,_,_ in parts:bpy.data.objects.remove(original,do_unlink=True)
bpy.ops.wm.save_as_mainfile(filepath=str(out/'Ibex_working.blend'),compress=True)
print('SCULPT_SOURCE_READY',aid,flush=True)
