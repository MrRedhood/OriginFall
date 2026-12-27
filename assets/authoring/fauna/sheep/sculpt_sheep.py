"""Independent original adult PAN-000051 American mountain goat: original cream-white shaggy coat, short curved black horns, narrow muzzle and sharp cloven rock-gripping hooves."""
import bpy,bmesh,math,sys,json
import numpy as np
from pathlib import Path
from mathutils import Vector
out=Path(sys.argv[sys.argv.index('--')+1]);out.mkdir(parents=True,exist_ok=True)
aid='PAN-000051';title='Sheep';TAU=math.tau;scale=0.52
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
scene=bpy.context.scene;scene.unit_settings.system='METRIC'
rng=np.random.default_rng(53023);N=1024;size=N//2
x,y=np.meshgrid(np.arange(size,dtype=np.float32)/size,np.arange(size,dtype=np.float32)/size)
rgb=np.ones((N,N,4),np.float32);norm=np.empty_like(rgb);norm[:]=(.5,.5,1,1)
# Natural fine cream mountain goat guard hair, leathery skin and iris reference atlases.
for idx,c in enumerate([(.087,.080,.065),(.035,.027,.022),(.006,.005,.004),(.27,.14,.047)]):
 yy,xx=divmod(idx,2);length=133 if idx==1 else 170
 hair=np.sin((x*length+.67*np.sin(y*TAU*7)+.48*np.sin(y*TAU*31+x*TAU*8))*TAU)*(0.005 if idx!=1 else .010)+np.sin((x*length*1.41+.61*np.sin(y*TAU*11))*TAU)*.004+rng.normal(0,.003,(size,size))
 broad=.015*np.sin(x*TAU*4+np.sin(y*TAU*5))+ .012*np.cos(y*TAU*8)
 data=np.clip(np.asarray(c)+hair[:,:,None]+broad[:,:,None]+rng.normal(0,.009,(size,size,1)),0,1)
 rgb[yy*size:(yy+1)*size,xx*size:(xx+1)*size,:3]=data
 dy,dx=np.gradient(hair);nn=np.stack([-dx*7,-dy*7,np.ones_like(dx)],axis=-1);nn/=np.linalg.norm(nn,axis=-1,keepdims=True);norm[yy*size:(yy+1)*size,xx*size:(xx+1)*size,:3]=nn*.5+.5
def img(name,ary,color='sRGB'):
 im=bpy.data.images.new(name,N,N,alpha=True);im.colorspace_settings.name=color;im.pixels.foreach_set(ary.reshape(-1));im.filepath_raw=str(out/(name+'.png'));im.file_format='PNG';im.save();im.pack();return im
albedo=img('sheep_coat_atlas',rgb);normal=img('sheep_coat_normal',norm,'Non-Color')
mat=bpy.data.materials.new('Sheep natural coat atlas');mat.use_nodes=True;nodes=mat.node_tree.nodes;links=mat.node_tree.links;p=nodes.get('Principled BSDF');p.inputs['Roughness'].default_value=.87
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
flesh=[]
# Adult Oreamnos americanus: short deep compact barrel, massive forequarter/withers, narrow rounded croup.
q,r=refine([(0,1.05,1.18),(0,.87,1.24),(0,.52,1.29),(0,.10,1.35),(0,-.29,1.43),(0,-.61,1.48),(0,-.83,1.42),(0,-1.0,1.34)],[(.20,.19),(.44,.42),(.52,.47),(.55,.52),(.55,.52),(.49,.44),(.39,.38),(.19,.21)],13)
torso=tube('goat compact high shoulder ribcage',q,r,90,.004)
flesh.append(torso)
flesh.append(ell('mountain goat high muscular withers',(0,-.48,1.72),(.28,.30,.13),(.07,0,0),seg=56,rings=36))
flesh.append(ell('goat robust front brisket',(0,-.71,1.28),(.231,.235,.181),(.06,0,0),seg=48,rings=32))
# Relatively short powerful raised neck with tapered head rather than cattle-wide skull.
q,r=refine([(0,-.65,1.47),(0,-.86,1.48),(0,-1.06,1.54),(0,-1.24,1.60)],[(.33,.32),(.29,.29),(.21,.21),(.15,.16)],10);flesh.append(tube('mountain goat elevated muscular neck',q,r,64,.005))
flesh.append(ell('small wedge-like mountain goat skull',(0,-1.25,1.62),(.144,.172,.161),(.06,0,0),seg=64,rings=40))
q,r=refine([(0,-1.28,1.60),(0,-1.41,1.51),(0,-1.52,1.44),(0,-1.60,1.405)],[(.118,.115),(.103,.098),(.088,.075),(.069,.060)],8);flesh.append(tube('narrow tapered goat muzzle',q,r,52,.002))
flesh.append(ell('small broad slate goat nasal pad',(0,-1.625,1.407),(.110,.075,.068),(-.02,0,0),seg=56,rings=34))
flesh.append(ell('integrated mountain goat mandible',(0,-1.43,1.420),(.092,.153,.079),(-.22,0,0),seg=46,rings=30))
# Long white beard below chin tapering to separated straight pointed hair ends.
for j in range(13):
 xx=(j-6)*.015;end=1.020+.028*abs(j-6)+.019*math.sin(j*2.2)
 q,r=refine([(xx,-1.430,1.408),(xx*1.14,-1.405,1.31),(xx*1.16,-1.375,1.20),(xx*.90,-1.352,end)],[(.025,.030),(.031,.030),(.022,.019),(.005,.006)],7);flesh.append(tube('straight pointed mountain goat beard lock',q,r,22,.018))
for sx in [-1,1]:
 flesh.append(ell('compact goat cheek',(sx*.102,-1.30,1.512),(.076,.110,.105),(.08,0,sx*.09),seg=44,rings=28))
 flesh.append(ell('mountain goat orbital rim',(sx*.130,-1.255,1.65),(.037,.057,.038),(0,sx*.18,0),seg=36,rings=22))
 # Upright small triangular ears, narrow ends.
 q,r=refine([(sx*.115,-1.155,1.63),(sx*.21,-1.12,1.64),(sx*.31,-1.09,1.62),(sx*.38,-1.06,1.57)],[(.040,.035),(.069,.037),(.064,.031),(.007,.008)],7);flesh.append(tube('short sharply pointed mountain goat ear',q,r,36,.002))
 # Both sexes have short straight black horns, gently sweep rearward and inward toward fine tips.
 flesh.append(ell('seated black mountain goat horn root',(sx*.085,-1.265,1.745),(.055,.060,.078),(.08,0,sx*.07),seg=44,rings=28))
 pts=[(sx*.083,-1.265,1.750),(sx*.098,-1.242,1.85),(sx*.110,-1.205,1.95),(sx*.116,-1.166,2.045),(sx*.116,-1.115,2.125),(sx*.108,-1.070,2.172)]
 rs=[(.044,.047),(.039,.040),(.031,.034),(.023,.024),(.014,.015),(.0025,.0030)]
 q,r=refine(pts,rs,9);flesh.append(tube('slender black backward swept goat horn',q,r,44,.018))
 # Compact muscular forelegs, strong knee and sharp cloven hoof edges with broad pads.
 flesh.append(ell('mountain goat shoulder muscle',(sx*.26,-.59,1.31),(.171,.217,.28),(.07,0,sx*.07),seg=48,rings=32))
 pts=[(sx*.24,-.60,1.43),(sx*.31,-.57,1.14),(sx*.32,-.61,.88),(sx*.321,-.65,.67),(sx*.325,-.63,.46),(sx*.326,-.65,.25),(sx*.327,-.66,.14),(sx*.327,-.70,.095)]
 rs=[(.163,.178),(.142,.150),(.090,.104),(.062,.075),(.046,.057),(.038,.046),(.050,.068),(.064,.079)]
 q,r=refine(pts,rs,7);flesh.append(tube('goat muscular tapered forelimb',q,r,44,.003))
 flesh.append(ell('goat rounded hindquarter',(sx*.225,.80,1.23),(.153,.20,.235),(-.13,0,sx*.06),seg=48,rings=30))
 pts=[(sx*.21,.86,1.37),(sx*.29,.73,1.07),(sx*.31,.62,.85),(sx*.324,.81,.67),(sx*.328,.92,.52),(sx*.328,.93,.28),(sx*.328,.91,.14),(sx*.328,.87,.095)]
 rs=[(.142,.161),(.128,.143),(.092,.102),(.061,.075),(.047,.059),(.039,.048),(.052,.068),(.064,.079)]
 q,r=refine(pts,rs,7);flesh.append(tube('goat powerful curved hindlimb',q,r,44,.003))
 for yy,cx in [(-.71,.327),(.87,.328)]:
  for j in [-1,1]:
   o=ell('sharp split rock gripping hoof',(sx*cx+j*.044,yy,.064),(.032,.089,.058),(.06,0,0),seg=42,rings=28)
   for v in o.data.vertices:
    for i,dim in enumerate((.032,.089,.058)):
     q=v.co[i]/dim;v.co[i]=dim*math.copysign(abs(q)**(.60 if i<2 else .78),q)
   o.data.update();flesh.append(o)
 # Real short shaggy tapered shoulder/chest guard hairs, subtle irregular tufts, no fleece balls.
 for j in range(12):
  yy=-.81+j*.058;rootx=sx*(.255+.09*math.sin(j*.28));rootz=1.40+.04*math.sin(j*.61)
  endz=1.05+.075*math.sin(j*2.0+sx*.7)
  q,r=refine([(rootx,yy,rootz),(rootx*1.12,yy+.02,rootz-.13),(rootx*1.10,yy+.045,endz+.06),(rootx*.98,yy+.07,endz)],[(.032,.032),(.034,.032),(.020,.016),(.005,.005)],6);flesh.append(tube('mountain goat chest shag taper',q,r,18,.018))
# Stubby raised narrow triangular tail, not long bovine tail.
q,r=refine([(0,1.00,1.28),(0,1.085,1.25),(0,1.15,1.16),(0,1.176,1.09)],[(.061,.066),(.052,.058),(.038,.043),(.006,.009)],8);flesh.append(tube('short upturned mountain goat tail',q,r,40,.028))
filtered=[]
for ob in flesh:
 if any(word in ob.name.lower() for word in ['horn root','goat horn','backward swept','beard lock','chest shag']):bpy.data.objects.remove(ob,do_unlink=True)
 else:filtered.append(ob)
flesh=filtered
body=join(flesh,aid+'_body_sculpt');act(body);bpy.ops.object.transform_apply(location=True,rotation=True,scale=True);body.data.remesh_voxel_size=.010;bpy.ops.object.voxel_remesh();mod=body.modifiers.new('Smooth mountain goat anatomy','SMOOTH');mod.factor=.55;mod.iterations=7;bpy.ops.object.modifier_apply(modifier=mod.name)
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
w=.018*field(P,(.043,.043,.043),50231)+.009*field(P,(.021,.020,.022),50232);env*=np.clip((z-.65)/.27,0,1)*np.clip((y+1.02)/.23,0,1)
P+=Nrm*(w*env)[:,None];P[:,2]=np.maximum(.012,P[:,2]);body.data.vertices.foreach_set('co',P.reshape(-1))
body.data.update()
parts=[(body,0,'body')]
for sx in [-1,1]:
 # Dark almond lid with rich amber iris and horizontal pupil, all attached at actual source surface.
 v=Vector((sx*.139,-1.274,1.638));normal=Vector((sx*.94,-.32,.045)).normalized()
 hit,loc,n,face=body.ray_cast(v+normal*.24,-normal,distance=.48);assert hit,sx
 rot=Vector((0,1,0)).rotation_difference(normal).to_euler()
 parts.append((ell('goat dark almond eyelid',loc+normal*.001,(.030,.004,.018),rot,36,22),2,'head'))
 parts.append((ell('goat amber iris',loc+normal*.004,(.016,.003,.013),rot,32,20),3,'head'))
 parts.append((ell('horizontal dark goat pupil',loc+normal*.006,(.011,.002,.005),rot,28,18),2,'head'))
 v=Vector((sx*.055,-1.685,1.419));nr=Vector((sx*.50,-.865,.02)).normalized();hit,loc,no,f=body.ray_cast(v+nr*.18,-nr,distance=.36);assert hit
 parts.append((ell('small dark goat nostril',loc+nr*.0008,(.016,.004,.009),Vector((0,1,0)).rotation_difference(nr).to_euler(),30,18),2,'head'))
def uv_atlas(o,tile):
 act(o);bpy.ops.object.mode_set(mode='EDIT');bpy.ops.mesh.select_all(action='SELECT');bpy.ops.uv.smart_project(angle_limit=math.radians(66),island_margin=.012);bpy.ops.object.mode_set(mode='OBJECT')
 col,row=tile%2,tile//2
 for loop in o.data.uv_layers.active.data:loop.uv.x=(col+.015+loop.uv.x*.97)/2;loop.uv.y=(row+.015+loop.uv.y*.97)/2
 o.data.materials.clear();o.data.materials.append(mat)
 for f in o.data.polygons:f.use_smooth=True
col=bpy.data.collections.new(aid+' original sculpt');scene.collection.children.link(col)
for lod,ratio in [('MASTER',1),('HQ',.030),('R0',.0058),('R1',.00150)]:
 obs=[]
 for original,tile,region in parts:
  if lod=='R1' and region not in ('body','skirt'):continue # tiny face overlays are baked into distant mesh; avoid detached subpixel geometry
  claw=original.name.startswith('sheep claw')
  if claw and lod in ('R0','R1'):continue
  o=original.copy();o.data=original.data.copy();scene.collection.objects.link(o);act(o)
  if lod!='MASTER':
   mod=o.modifiers.new('Silhouette preserving LOD','DECIMATE');mod.ratio=.15 if claw else .15 if original.name.startswith('sheep inner ear') and lod=='HQ' else .05 if original.name.startswith('sheep inner ear') and lod=='R0' else .018 if original.name.startswith('sheep inner ear') else max(.0008,ratio if region=='body' else ratio*.90 if region=='skirt' else min(.85,ratio*4));bpy.ops.object.modifier_apply(modifier=mod.name)
  uv_atlas(o,tile);g=o.vertex_groups.new(name='_region_'+region);g.add(list(range(len(o.data.vertices))),1,'REPLACE');obs.append(o)
 mesh=join(obs,aid+'_'+lod);act(mesh);bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
 for v in mesh.data.vertices:v.co*=scale
 mesh.data.validate(verbose=False,clean_customdata=False);mesh.data.update()
 for c in list(mesh.users_collection):c.objects.unlink(mesh)
 col.objects.link(mesh);mesh.hide_set(lod!='MASTER');mesh.hide_render=lod!='MASTER';mesh.data.calc_loop_triangles();print('LOD',lod,len(mesh.data.loop_triangles),len(mesh.data.vertices),flush=True)
for original,_,_ in parts:bpy.data.objects.remove(original,do_unlink=True)
bpy.ops.wm.save_as_mainfile(filepath=str(out/'Sheep_working.blend'),compress=True)
print('SCULPT_SOURCE_READY',aid,flush=True)

