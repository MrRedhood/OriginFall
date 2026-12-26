"""Independent original adult FAU-000028 Alpine reindeer buck: original robust tawny mountain ungulate, long arcuate ridged horns, narrow muzzle and sharp cloven hooves."""
import bpy,bmesh,math,sys,json
import numpy as np
from pathlib import Path
from mathutils import Vector
out=Path(sys.argv[sys.argv.index('--')+1]);out.mkdir(parents=True,exist_ok=True)
aid='FAU-000028';title='Reindeer';TAU=math.tau;scale=.72
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
scene=bpy.context.scene;scene.unit_settings.system='METRIC'
rng=np.random.default_rng(53024);N=1024;size=N//2
x,y=np.meshgrid(np.arange(size,dtype=np.float32)/size,np.arange(size,dtype=np.float32)/size)
rgb=np.ones((N,N,4),np.float32);norm=np.empty_like(rgb);norm[:]=(.5,.5,1,1)
# Natural short tawny reindeer guard hair, leathery skin and iris reference atlases.
for idx,c in enumerate([(.087,.080,.065),(.035,.027,.022),(.006,.005,.004),(.27,.14,.047)]):
 yy,xx=divmod(idx,2);length=133 if idx==1 else 170
 hair=np.sin((x*length+.67*np.sin(y*TAU*7)+.48*np.sin(y*TAU*31+x*TAU*8))*TAU)*(0.005 if idx!=1 else .010)+np.sin((x*length*1.41+.61*np.sin(y*TAU*11))*TAU)*.004+rng.normal(0,.003,(size,size))
 broad=.015*np.sin(x*TAU*4+np.sin(y*TAU*5))+ .012*np.cos(y*TAU*8)
 data=np.clip(np.asarray(c)+hair[:,:,None]+broad[:,:,None]+rng.normal(0,.009,(size,size,1)),0,1)
 rgb[yy*size:(yy+1)*size,xx*size:(xx+1)*size,:3]=data
 dy,dx=np.gradient(hair);nn=np.stack([-dx*7,-dy*7,np.ones_like(dx)],axis=-1);nn/=np.linalg.norm(nn,axis=-1,keepdims=True);norm[yy*size:(yy+1)*size,xx*size:(xx+1)*size,:3]=nn*.5+.5
def img(name,ary,color='sRGB'):
 im=bpy.data.images.new(name,N,N,alpha=True);im.colorspace_settings.name=color;im.pixels.foreach_set(ary.reshape(-1));im.filepath_raw=str(out/(name+'.png'));im.file_format='PNG';im.save();im.pack();return im
albedo=img('reindeer_coat_atlas',rgb);normal=img('reindeer_coat_normal',norm,'Non-Color')
mat=bpy.data.materials.new('Reindeer natural coat atlas');mat.use_nodes=True;nodes=mat.node_tree.nodes;links=mat.node_tree.links;p=nodes.get('Principled BSDF');p.inputs['Roughness'].default_value=.87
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
# Adult Rangifer tarandus bull in winter coat; oval barrel, tall narrow neck, sloping head, short tail, broad arctic hooves.
q,r=refine([(0,1.04,1.32),(0,.83,1.40),(0,.47,1.46),(0,.10,1.49),(0,-.31,1.53),(0,-.66,1.56),(0,-.90,1.50),(0,-1.04,1.45)],[(.10,.15),(.28,.32),(.335,.36),(.365,.40),(.374,.41),(.33,.405),(.22,.29),(.11,.16)],14);flesh.append(tube('reindeer oval slender winter barrel',q,r,84,.004))
# Narrow raised withers and chest, cascading pale winter neck hair sculpted as anatomical volume
flesh.append(ell('reindeer raised withers',(0,-.48,1.78),(.235,.32,.16),(.11,0,0),seg=52,rings=36))
flesh.append(ell('reindeer front brisket tapered',(0,-.83,1.40),(.225,.255,.185),(.10,0,0),seg=52,rings=34))
q,r=refine([(0,-.72,1.58),(0,-.89,1.76),(0,-1.10,1.94),(0,-1.27,2.03)],[(.236,.27),(.204,.245),(.158,.182),(.126,.135)],12);flesh.append(tube('reindeer sloping elongated neck',q,r,64,.004))
# Continuous neck mane with small staggered hair tips, coarse skin envelope (not wool coat)
q,r=refine([(0,-.91,1.80),(0,-1.07,1.64),(0,-1.05,1.47),(0,-.96,1.36)],[(.16,.12),(.175,.119),(.133,.085),(.035,.026)],12);flesh.append(tube('reindeer thick sloped winter neck ruff',q,r,48,.012))
for j in range(7):
 xx=(j-3)*.036;q,r=refine([(xx,-1.07,1.55),(xx*1.06,-1.02,1.44),(xx*.94,-.97,1.36+abs(j-3)*.025)],[(.025,.031),(.023,.027),(.0025,.004)],6);flesh.append(tube('reindeer tapered neck guard hair locks',q,r,18,.01))
flesh.append(ell('reindeer narrow cranial vault',(0,-1.31,2.04),(.138,.202,.165),(.12,0,0),seg=58,rings=36))
q,r=refine([(0,-1.36,2.00),(0,-1.49,1.91),(0,-1.63,1.84),(0,-1.70,1.80)],[(.118,.108),(.102,.093),(.085,.074),(.079,.055)],10);flesh.append(tube('reindeer tapered long muzzle',q,r,54,.003))
flesh.append(ell('reindeer broad velvety nostril pad',(0,-1.71,1.81),(.089,.078,.057),(-.05,0,0),seg=48,rings=30))
flesh.append(ell('reindeer lower jaw',(0,-1.54,1.80),(.088,.160,.072),(-.14,0,0),seg=46,rings=30))
def make_horn(sx):
 s=sx;offset=.025 if s<0 else -.008
 # Rangifer antlers: elongated swept backwards primary beam, distal crown branches, asymmetry, forward low brow spade.
 P=[(s*.097,-1.30,2.15),(s*.17,-1.23,2.31),(s*.28,-1.07,2.47),(s*.39,-.87,2.59),(s*.48,-.67,2.71),(s*.54,-.51,2.90),(s*.57,-.43,3.04)]
 R=[(.068,.070),(.062,.064),(.056,.061),(.048,.053),(.037,.043),(.025,.029),(.003,.004)]
 q,r=refine(P,R,13);obs=[tube('reindeer sweeping slender main antler beam',q,r,46,.015)]
 # Long upright tines from beam; size, shape and inclination distinct. Avoid identical fork patterns.
 data=[
 ([(.14,-1.24,2.29),(.21,-1.52,2.43),(.26,-1.73,2.60)],[(.062,.063),(.042,.042),(.004,.004)]),
 ([(.26,-1.10,2.44),(.34,-1.37,2.58),(.39,-1.46,2.80)],[(.052,.051),(.034,.038),(.003,.004)]),
 ([(.37,-.91,2.57),(.42,-.98,2.78),(.44,-.94,2.97)],[(.046,.046),(.027,.029),(.003,.004)]),
 ([(.46,-.72,2.70),(.57,-.72,2.89),(.60,-.64,3.10)],[(.039,.041),(.025,.027),(.003,.003)]),
 ([(.49,-.63,2.76),(.42,-.46,2.89),(.42,-.36,3.03)],[(.035,.036),(.021,.023),(.003,.003)]),
 ([(.54,-.50,2.90),(.66,-.41,3.02),(.68,-.34,3.14)],[(.025,.028),(.019,.020),(.0025,.003)])]
 for i,(P,R) in enumerate(data):
  if sx<0 and i==5:continue
  P=[(s*x,y+offset*(j/2),z+(.026*math.sin(i*1.3) if sx<0 and j>0 else 0)) for j,(x,y,z) in enumerate(P)]
  q,r=refine(P,R,12);obs.append(tube('reindeer independent antler tine',q,r,38,.013))
 # One prominent forward flattened brow shovel, with broad base and three short prongs; counterpart slimmer.
 if sx>0:
  p=ell('reindeer palmated brow shovel',(s*.19,-1.60,2.47),(.094,.155,.054),(.51,-.09,0),seg=56,rings=36);obs.append(p)
  for px,py,pz in [(.13,-1.72,2.55),(.20,-1.76,2.57),(.27,-1.70,2.58)]:
   q,r=refine([(s*.19,-1.58,2.46),(s*px,py,pz),(s*px,py-.07,pz+.11)],[(.044,.045),(.026,.028),(.003,.004)],8);obs.append(tube('reindeer brow shovel pointed tips',q,r,28,.008))
 else:
  q,r=refine([(s*.19,-1.47,2.41),(s*.13,-1.62,2.50),(s*.14,-1.76,2.65)],[(.045,.046),(.024,.028),(.003,.004)],9);obs.append(tube('reindeer asymmetric slim brow fork',q,r,30,.006))
 o=join(obs,'reindeer organic branched antler');act(o);bpy.ops.object.transform_apply(location=True,rotation=True,scale=True);bpy.ops.object.mode_set(mode='EDIT');bpy.ops.mesh.select_all(action='SELECT');bpy.ops.mesh.normals_make_consistent(inside=False);bpy.ops.object.mode_set(mode='OBJECT');o.data.remesh_voxel_size=.0068;bpy.ops.object.voxel_remesh()
 m=o.modifiers.new('organic rounded antler transitions','SMOOTH');m.factor=.50;m.iterations=5;bpy.ops.object.modifier_apply(modifier=m.name)
 return o
for sx in [-1,1]:
 flesh.append(ell('reindeer subtle cheek and jaw',(sx*.107,-1.38,1.92),(.067,.125,.104),(.15,0,sx*.05),seg=48,rings=30))
 q,r=refine([(sx*.106,-1.19,2.02),(sx*.17,-1.08,2.05),(sx*.235,-.995,2.09),(sx*.29,-.96,2.11)],[(.037,.040),(.064,.047),(.041,.029),(.007,.008)],8);flesh.append(tube('reindeer short pointed ears',q,r,40,.003))
 flesh.append(ell('reindeer seated dark antler pedicle',(sx*.097,-1.30,2.15),(.072,.078,.078),(0,sx*.08,0),seg=44,rings=28));horns.append(make_horn(sx))
 flesh.append(ell('reindeer lean shoulder',(sx*.236,-.59,1.42),(.125,.22,.263),(.10,0,sx*.075),seg=48,rings=32))
 pts=[(sx*.215,-.64,1.61),(sx*.291,-.63,1.30),(sx*.299,-.65,1.04),(sx*.305,-.68,.76),(sx*.307,-.64,.53),(sx*.308,-.66,.31),(sx*.312,-.67,.15),(sx*.312,-.72,.102)]
 rs=[(.139,.157),(.108,.126),(.071,.085),(.052,.065),(.039,.048),(.031,.043),(.048,.065),(.068,.088)]
 q,r=refine(pts,rs,8);flesh.append(tube('reindeer long slim forelimb',q,r,46,.003))
 flesh.append(ell('reindeer high narrow hindquarter',(sx*.203,.80,1.38),(.144,.225,.26),(-.13,0,sx*.05),seg=52,rings=34))
 pts=[(sx*.19,.85,1.53),(sx*.268,.73,1.20),(sx*.294,.57,.98),(sx*.311,.78,.74),(sx*.315,.91,.54),(sx*.318,.91,.31),(sx*.319,.89,.15),(sx*.319,.85,.102)]
 rs=[(.133,.155),(.112,.126),(.074,.091),(.052,.067),(.041,.056),(.033,.045),(.049,.065),(.068,.090)]
 q,r=refine(pts,rs,8);flesh.append(tube('reindeer springy bent hindlimb',q,r,46,.003))
 # Wide splayed split hooves, rounded forward toe and broad flat supporting sole (important on snow).
 for yy,cx in [(-.74,.312),(.84,.319)]:
  for j in [-1,1]:
   o=ell('reindeer broad splayed arctic cloven hoof',(sx*cx+j*.044,yy,.063),(.038,.103,.059),(.03,0,j*.07),seg=44,rings=28)
   for v in o.data.vertices:
    for i,dim in enumerate((.038,.103,.059)):
     u=v.co[i]/dim;v.co[i]=dim*math.copysign(abs(u)**(.45 if i<2 else .55),u)
    v.co.z=max(v.co.z,-.049)
   o.data.update();flesh.append(o)
 # Rear dewclaws provide secondary snow support; attached above pastern.
 for yy,cx in [(-.63,.312),(.94,.319)]:
  for j in [-1,1]:flesh.append(ell('reindeer small rear dewclaw',(sx*cx+j*.049,yy,.13),(.020,.033,.028),(.13,0,0),seg=28,rings=18))
q,r=refine([(0,1.04,1.43),(0,1.13,1.42),(0,1.17,1.38),(0,1.20,1.35)],[(.061,.066),(.050,.052),(.031,.036),(.006,.007)],8);flesh.append(tube('reindeer short packed tail',q,r,38,.009))
body=join(flesh,aid+'_body_sculpt');act(body);bpy.ops.object.transform_apply(location=True,rotation=True,scale=True);body.data.remesh_voxel_size=.0105;bpy.ops.object.voxel_remesh();mod=body.modifiers.new('Smooth reindeer anatomy','SMOOTH');mod.factor=.60;mod.iterations=10;bpy.ops.object.modifier_apply(modifier=mod.name)
# Fine irregular geometric guard-hair surface: vector-aligned short strands carved into white-coat body only.
count=len(body.data.vertices);co=np.empty(count*3,np.float32);norms=np.empty_like(co)
body.data.vertices.foreach_get('co',co);body.data.vertices.foreach_get('normal',norms);P=co.reshape(-1,3);Nrm=norms.reshape(-1,3);x,y,z=P.T;ax=np.abs(x)
env=np.clip((z-.28)/.23,0,1)*np.clip((1.18-y)/.17,0,1)*np.clip((y+1.50)/.23,0,1)*(ax>.10)*(z>.23)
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
 v=Vector((sx*.137,-1.39,2.045));normal=Vector((sx*.94,-.31,.045)).normalized()
 hit,loc,n,face=body.ray_cast(v+normal*.25,-normal,distance=.5);assert hit,sx
 rot=Vector((0,1,0)).rotation_difference(normal).to_euler()
 parts.append((ell('reindeer dark almond lid',loc+normal*.001,(.033,.005,.021),rot,36,22),2,'head'))
 parts.append((ell('reindeer chestnut iris',loc+normal*.005,(.019,.003,.015),rot,32,20),3,'head'))
 parts.append((ell('reindeer dark pupil',loc+normal*.008,(.012,.002,.006),rot,28,18),2,'head'))
 v=Vector((sx*.044,-1.77,1.81));nr=Vector((sx*.50,-.85,.03)).normalized();hit,loc,no,f=body.ray_cast(v+nr*.19,-nr,distance=.38);assert hit
 parts.append((ell('dark reindeer nostril',loc+nr*.001,(.018,.004,.009),Vector((0,1,0)).rotation_difference(nr).to_euler(),30,18),2,'head'))
def uv_atlas(o,tile):
 act(o);bpy.ops.object.mode_set(mode='EDIT');bpy.ops.mesh.select_all(action='SELECT');bpy.ops.uv.smart_project(angle_limit=math.radians(66),island_margin=.012);bpy.ops.object.mode_set(mode='OBJECT')
 col,row=tile%2,tile//2
 for loop in o.data.uv_layers.active.data:loop.uv.x=(col+.015+loop.uv.x*.97)/2;loop.uv.y=(row+.015+loop.uv.y*.97)/2
 o.data.materials.clear();o.data.materials.append(mat)
 for f in o.data.polygons:f.use_smooth=True
col=bpy.data.collections.new(aid+' original sculpt');scene.collection.children.link(col)
for lod,ratio in [('MASTER',1),('HQ',.022),('R0',.0040),('R1',.0011)]:
 obs=[]
 for original,tile,region in parts:
  if lod=='R1' and region not in ('body','horn'):continue # tiny face overlays are baked into distant mesh; avoid detached subpixel geometry
  claw=original.name.startswith('reindeer claw')
  if claw and lod in ('R0','R1'):continue
  o=original.copy();o.data=original.data.copy();scene.collection.objects.link(o);act(o)
  if lod!='MASTER':
   mod=o.modifiers.new('Silhouette preserving LOD','DECIMATE');mod.ratio=.15 if claw else .15 if original.name.startswith('reindeer inner ear') and lod=='HQ' else .05 if original.name.startswith('reindeer inner ear') and lod=='R0' else .018 if original.name.startswith('reindeer inner ear') else max(.0008,ratio if region=='body' else ratio*3.0 if region=='horn' else min(.85,ratio*4));bpy.ops.object.modifier_apply(modifier=mod.name)
  uv_atlas(o,tile);g=o.vertex_groups.new(name='_region_'+region);g.add(list(range(len(o.data.vertices))),1,'REPLACE');obs.append(o)
 mesh=join(obs,aid+'_'+lod);act(mesh);bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
 for v in mesh.data.vertices:v.co*=scale
 mesh.data.validate(verbose=False,clean_customdata=False);mesh.data.update()
 for c in list(mesh.users_collection):c.objects.unlink(mesh)
 col.objects.link(mesh);mesh.hide_set(lod!='MASTER');mesh.hide_render=lod!='MASTER';mesh.data.calc_loop_triangles();print('LOD',lod,len(mesh.data.loop_triangles),len(mesh.data.vertices),flush=True)
for original,_,_ in parts:bpy.data.objects.remove(original,do_unlink=True)
bpy.ops.wm.save_as_mainfile(filepath=str(out/'Reindeer_working.blend'),compress=True)
print('SCULPT_SOURCE_READY',aid,flush=True)
