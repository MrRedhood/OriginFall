"""Original adult FAU-000030 red deer stag: elegant russet body, elevated dark rut neck, broad ears and seasonal round branched antlers."""
import bpy,bmesh,math,sys,json
import numpy as np
from pathlib import Path
from mathutils import Vector
out=Path(sys.argv[sys.argv.index('--')+1]);out.mkdir(parents=True,exist_ok=True)
aid='FAU-000030';title='Deer';TAU=math.tau;scale=.70
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
scene=bpy.context.scene;scene.unit_settings.system='METRIC'
rng=np.random.default_rng(53024);N=1024;size=N//2
x,y=np.meshgrid(np.arange(size,dtype=np.float32)/size,np.arange(size,dtype=np.float32)/size)
rgb=np.ones((N,N,4),np.float32);norm=np.empty_like(rgb);norm[:]=(.5,.5,1,1)
# Natural short tawny deer guard hair, leathery skin and iris reference atlases.
for idx,c in enumerate([(.087,.080,.065),(.035,.027,.022),(.006,.005,.004),(.27,.14,.047)]):
 yy,xx=divmod(idx,2);length=133 if idx==1 else 170
 hair=np.sin((x*length+.67*np.sin(y*TAU*7)+.48*np.sin(y*TAU*31+x*TAU*8))*TAU)*(0.005 if idx!=1 else .010)+np.sin((x*length*1.41+.61*np.sin(y*TAU*11))*TAU)*.004+rng.normal(0,.003,(size,size))
 broad=.015*np.sin(x*TAU*4+np.sin(y*TAU*5))+ .012*np.cos(y*TAU*8)
 data=np.clip(np.asarray(c)+hair[:,:,None]+broad[:,:,None]+rng.normal(0,.009,(size,size,1)),0,1)
 rgb[yy*size:(yy+1)*size,xx*size:(xx+1)*size,:3]=data
 dy,dx=np.gradient(hair);nn=np.stack([-dx*7,-dy*7,np.ones_like(dx)],axis=-1);nn/=np.linalg.norm(nn,axis=-1,keepdims=True);norm[yy*size:(yy+1)*size,xx*size:(xx+1)*size,:3]=nn*.5+.5
def img(name,ary,color='sRGB'):
 im=bpy.data.images.new(name,N,N,alpha=True);im.colorspace_settings.name=color;im.pixels.foreach_set(ary.reshape(-1));im.filepath_raw=str(out/(name+'.png'));im.file_format='PNG';im.save();im.pack();return im
albedo=img('deer_coat_atlas',rgb);normal=img('deer_coat_normal',norm,'Non-Color')
mat=bpy.data.materials.new('Deer natural coat atlas');mat.use_nodes=True;nodes=mat.node_tree.nodes;links=mat.node_tree.links;p=nodes.get('Principled BSDF');p.inputs['Roughness'].default_value=.87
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
# Adult red deer stag representative of canonical general Deer: athletic slender torso, broad muscular chest,
# lifted long rut neck, narrow facial wedge, broad ears, modest rump and delicate long legs.
q,r=refine([(0,1.03,1.38),(0,.84,1.44),(0,.51,1.45),(0,.14,1.49),(0,-.25,1.54),(0,-.56,1.58),(0,-.86,1.55),(0,-1.01,1.47)],[(.10,.13),(.269,.30),(.31,.34),(.34,.37),(.37,.395),(.355,.42),(.245,.32),(.11,.17)],15);flesh.append(tube('red deer athletic tapered barrel',q,r,84,.003))
flesh.append(ell('red deer lifted withers',(0,-.53,1.83),(.228,.35,.17),(.07,0,0),seg=56,rings=36))
flesh.append(ell('red deer tapered brisket',(0,-.78,1.43),(.196,.23,.17),(.12,0,0),seg=48,rings=32))
q,r=refine([(0,-.69,1.63),(0,-.89,1.83),(0,-1.02,2.06),(0,-1.14,2.21)],[(.245,.28),(.232,.24),(.167,.178),(.121,.136)],12);flesh.append(tube('red deer muscular rut neck',q,r,64,.004))
# Slight long guard-hair throat volume merged continuously with neck. No spherical collar or white winter ruff.
q,r=refine([(0,-.87,1.89),(0,-1.00,1.77),(0,-.92,1.56),(0,-.85,1.40)],[(.162,.11),(.154,.11),(.123,.081),(.032,.019)],10);flesh.append(tube('red deer darker tapered throat mane',q,r,42,.008))
flesh.append(ell('red deer compact high skull',(0,-1.17,2.23),(.13,.184,.154),(.10,0,0),seg=58,rings=36))
q,r=refine([(0,-1.24,2.19),(0,-1.35,2.10),(0,-1.47,2.03),(0,-1.55,1.99)],[(.105,.102),(.094,.084),(.073,.062),(.060,.050)],9);flesh.append(tube('red deer elegant tapering muzzle',q,r,52,.003))
flesh.append(ell('red deer dark oval nasal pad',(0,-1.56,1.996),(.078,.064,.054),(.02,0,0),seg=48,rings=28))
flesh.append(ell('red deer neatly integrated lower jaw',(0,-1.37,1.99),(.077,.149,.064),(-.13,0,0),seg=46,rings=28))
def make_horn(sx):
 s=sx;asym=.022 if s<0 else -.011
 # Red deer antlers are round bony beams, up-and-out then rearward, multiple brow/bez/trez tines
 # and upstanding distal crown. No reindeer palm or moose web.
 P=[(s*.091,-1.18,2.35),(s*.20,-1.14,2.48),(s*.36,-1.05,2.60),(s*.52,-.91,2.73),(s*.65,-.75,2.89),(s*.72,-.59,3.06),(s*.74,-.52,3.28)]
 R=[(.060,.064),(.056,.059),(.050,.053),(.043,.047),(.033,.039),(.024,.027),(.003,.004)]
 q,r=refine(P,R,14);obs=[tube('red deer rounded swept antler beam',q,r,46,.016)]
 data=[
 ([(.19,-1.14,2.48),(.29,-1.43,2.50),(.33,-1.67,2.66)],[(.056,.053),(.031,.035),(.003,.004)]),
 ([(.34,-1.06,2.59),(.39,-1.28,2.72),(.47,-1.44,2.91)],[(.047,.050),(.029,.032),(.003,.004)]),
 ([(.50,-.93,2.72),(.56,-1.10,2.89),(.62,-1.10,3.08)],[(.040,.043),(.023,.027),(.003,.004)]),
 # Four divergent crown points from the upper beam, characteristic crowned stag antlers.
 ([(.65,-.75,2.89),(.78,-.82,3.04),(.90,-.77,3.22)],[(.037,.040),(.023,.026),(.003,.003)]),
 ([(.71,-.61,3.04),(.62,-.59,3.18),(.58,-.47,3.32)],[(.028,.031),(.017,.020),(.0025,.003)]),
 ([(.72,-.59,3.06),(.83,-.52,3.18),(.91,-.42,3.31)],[(.028,.029),(.016,.019),(.0025,.003)])]

 for i,(P,R) in enumerate(data):
  if sx<0 and i==5: P=[(.72,-.59,3.06),(.82,-.50,3.15),(.87,-.43,3.25)]
  P=[(s*x,y+asym*(j/2),z+(.026*math.sin(i*2.0) if sx<0 and j>0 else 0)) for j,(x,y,z) in enumerate(P)]
  q,r=refine(P,R,12);obs.append(tube('red deer individual curved antler tine',q,r,36,.012))
 o=join(obs,'red deer bony forked crown antler');act(o);bpy.ops.object.transform_apply(location=True,rotation=True,scale=True);bpy.ops.object.mode_set(mode='EDIT');bpy.ops.mesh.select_all(action='SELECT');bpy.ops.mesh.normals_make_consistent(inside=False);bpy.ops.object.mode_set(mode='OBJECT');o.data.remesh_voxel_size=.0068;bpy.ops.object.voxel_remesh();m=o.modifiers.new('rounded natural antler transitions','SMOOTH');m.factor=.52;m.iterations=5;bpy.ops.object.modifier_apply(modifier=m.name);return o
for sx in [-1,1]:
 flesh.append(ell('red deer subtle cheek',(sx*.101,-1.27,2.10),(.056,.109,.092),(.13,0,sx*.03),seg=46,rings=28))
 # Distinct broad rounded pointed ears extend outwards from skull, not vertical knobs.
 q,r=refine([(sx*.104,-1.08,2.20),(sx*.188,-.98,2.23),(sx*.275,-.91,2.27),(sx*.336,-.87,2.30)],[(.038,.041),(.076,.052),(.055,.036),(.008,.009)],9);flesh.append(tube('red deer broad oval tapered ear',q,r,44,.003))
 flesh.append(ell('red deer seated antler burr',(sx*.091,-1.18,2.35),(.066,.072,.071),(0,sx*.08,0),seg=44,rings=28));horns.append(make_horn(sx))
 flesh.append(ell('red deer lean scapula',(sx*.22,-.55,1.43),(.12,.20,.253),(.09,0,sx*.07),seg=48,rings=32))
 pts=[(sx*.205,-.59,1.60),(sx*.276,-.59,1.31),(sx*.284,-.61,1.04),(sx*.289,-.64,.77),(sx*.292,-.60,.53),(sx*.294,-.63,.30),(sx*.296,-.65,.14),(sx*.296,-.68,.091)]
 rs=[(.124,.145),(.096,.115),(.063,.081),(.042,.055),(.031,.043),(.026,.038),(.043,.054),(.055,.073)]
 q,r=refine(pts,rs,8);flesh.append(tube('red deer slender straight foreleg',q,r,44,.003))
 flesh.append(ell('red deer powerful narrow haunch',(sx*.199,.79,1.40),(.136,.20,.253),(-.12,0,sx*.05),seg=50,rings=32))
 pts=[(sx*.181,.84,1.53),(sx*.249,.74,1.22),(sx*.273,.58,1.00),(sx*.29,.79,.75),(sx*.296,.91,.54),(sx*.298,.91,.31),(sx*.298,.89,.14),(sx*.298,.84,.091)]
 rs=[(.125,.145),(.105,.121),(.068,.089),(.045,.063),(.034,.049),(.026,.039),(.043,.055),(.055,.072)]
 q,r=refine(pts,rs,8);flesh.append(tube('red deer agile hocked hindleg',q,r,44,.003))
 for yy,cx in [(-.68,.296),(.84,.298)]:
  for j in [-1,1]:
   o=ell('red deer compact pointed cloven hoof',(sx*cx+j*.035,yy,.057),(.030,.081,.052),(.05,0,j*.04),seg=42,rings=28)
   for v in o.data.vertices:
    for i,dim in enumerate((.030,.081,.052)):
     u=v.co[i]/dim;v.co[i]=dim*math.copysign(abs(u)**(.48 if i<2 else .63),u)
    v.co.z=max(v.co.z,-.043)
   o.data.update();flesh.append(o)
# Short narrow rump tail, hangs close to cream rump patch.
q,r=refine([(0,1.03,1.45),(0,1.10,1.40),(0,1.13,1.33),(0,1.14,1.27)],[(.051,.057),(.043,.045),(.028,.032),(.006,.007)],9);flesh.append(tube('red deer short tapered tail',q,r,36,.006))
body=join(flesh,aid+'_body_sculpt');act(body);bpy.ops.object.transform_apply(location=True,rotation=True,scale=True);body.data.remesh_voxel_size=.0105;bpy.ops.object.voxel_remesh();mod=body.modifiers.new('Smooth deer anatomy','SMOOTH');mod.factor=.60;mod.iterations=10;bpy.ops.object.modifier_apply(modifier=mod.name)
# Fine irregular geometric guard-hair surface: vector-aligned short strands carved into white-coat body only.
count=len(body.data.vertices);co=np.empty(count*3,np.float32);norms=np.empty_like(co)
body.data.vertices.foreach_get('co',co);body.data.vertices.foreach_get('normal',norms);P=co.reshape(-1,3);Nrm=norms.reshape(-1,3);x,y,z=P.T;ax=np.abs(x)
env=np.clip((z-.28)/.23,0,1)*np.clip((1.14-y)/.17,0,1)*np.clip((y+1.46)/.23,0,1)*(ax>.10)*(z>.23)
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
 v=Vector((sx*.129,-1.26,2.235));normal=Vector((sx*.92,-.37,.04)).normalized()
 hit,loc,n,face=body.ray_cast(v+normal*.24,-normal,distance=.48);assert hit,sx
 rot=Vector((0,1,0)).rotation_difference(normal).to_euler()
 parts.append((ell('red deer dark almond eye rim',loc+normal*.001,(.038,.005,.024),rot,36,22),2,'head'))
 parts.append((ell('red deer dark brown iris',loc+normal*.005,(.022,.003,.018),rot,32,20),3,'head'))
 parts.append((ell('red deer horizontal pupil',loc+normal*.008,(.014,.002,.007),rot,28,18),2,'head'))
 v=Vector((sx*.038,-1.617,1.997));nr=Vector((sx*.50,-.85,.03)).normalized();hit,loc,no,f=body.ray_cast(v+nr*.19,-nr,distance=.38);assert hit
 parts.append((ell('red deer slender nostril',loc+nr*.001,(.016,.004,.009),Vector((0,1,0)).rotation_difference(nr).to_euler(),30,18),2,'head'))
def uv_atlas(o,tile):
 act(o);bpy.ops.object.mode_set(mode='EDIT');bpy.ops.mesh.select_all(action='SELECT');bpy.ops.uv.smart_project(angle_limit=math.radians(66),island_margin=.012);bpy.ops.object.mode_set(mode='OBJECT')
 col,row=tile%2,tile//2
 for loop in o.data.uv_layers.active.data:loop.uv.x=(col+.015+loop.uv.x*.97)/2;loop.uv.y=(row+.015+loop.uv.y*.97)/2
 o.data.materials.clear();o.data.materials.append(mat)
 for f in o.data.polygons:f.use_smooth=True
col=bpy.data.collections.new(aid+' original sculpt');scene.collection.children.link(col)
for lod,ratio in [('MASTER',1),('HQ',.023),('R0',.0043),('R1',.0012)]:
 obs=[]
 for original,tile,region in parts:
  if lod=='R1' and region not in ('body','horn'):continue # tiny face overlays are baked into distant mesh; avoid detached subpixel geometry
  claw=original.name.startswith('deer claw')
  if claw and lod in ('R0','R1'):continue
  o=original.copy();o.data=original.data.copy();scene.collection.objects.link(o);act(o)
  if lod!='MASTER':
   mod=o.modifiers.new('Silhouette preserving LOD','DECIMATE');mod.ratio=.15 if claw else .15 if original.name.startswith('deer inner ear') and lod=='HQ' else .05 if original.name.startswith('deer inner ear') and lod=='R0' else .018 if original.name.startswith('deer inner ear') else max(.0008,ratio if region=='body' else ratio*2.75 if region=='horn' else min(.85,ratio*4));bpy.ops.object.modifier_apply(modifier=mod.name)
  uv_atlas(o,tile);g=o.vertex_groups.new(name='_region_'+region);g.add(list(range(len(o.data.vertices))),1,'REPLACE');obs.append(o)
 mesh=join(obs,aid+'_'+lod);act(mesh);bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
 for v in mesh.data.vertices:v.co*=scale
 mesh.data.validate(verbose=False,clean_customdata=False);mesh.data.update()
 for c in list(mesh.users_collection):c.objects.unlink(mesh)
 col.objects.link(mesh);mesh.hide_set(lod!='MASTER');mesh.hide_render=lod!='MASTER';mesh.data.calc_loop_triangles();print('LOD',lod,len(mesh.data.loop_triangles),len(mesh.data.vertices),flush=True)
for original,_,_ in parts:bpy.data.objects.remove(original,do_unlink=True)
bpy.ops.wm.save_as_mainfile(filepath=str(out/'Deer_working.blend'),compress=True)
print('SCULPT_SOURCE_READY',aid,flush=True)
