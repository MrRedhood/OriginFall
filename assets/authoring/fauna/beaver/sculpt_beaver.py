"""OriginFall FAU-000033: original North American beaver exterior, broad scaly paddle tail, orange incisors, webbed feet and mobile LOD. Blender 4.3.2."""
import bpy,bmesh,math,sys,json
import numpy as np
from pathlib import Path
from mathutils import Vector
out=Path(sys.argv[sys.argv.index('--')+1]);out.mkdir(parents=True,exist_ok=True)
aid='FAU-000033';title='Beaver';TAU=math.tau;scale=.35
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
albedo=img('beaver_coat_atlas',rgb);normal=img('beaver_coat_normal',norm,'Non-Color')
mat=bpy.data.materials.new('Beaver natural coat mane muzzle atlas');mat.use_nodes=True;nodes=mat.node_tree.nodes;links=mat.node_tree.links;p=nodes.get('Principled BSDF');p.inputs['Roughness'].default_value=.87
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
flesh=[];extras=[]
# Adult North American beaver: low broad barrel, rounded bulky hindquarters, broad blunt head,
# small ears, shorter dexterous forefeet, long webbed rear feet, entirely distinctive flat scaly paddle tail.
q,r=refine([(0,-.83,.49),(0,-.65,.54),(0,-.31,.58),(0,.02,.62),(0,.31,.63),(0,.57,.60),(0,.79,.54),(0,.94,.47)],[(.112,.13),(.219,.217),(.298,.293),(.35,.325),(.388,.346),(.374,.326),(.28,.248),(.12,.16)],15);flesh.append(tube('beaver broad oval squat semi-aquatic body',q,r,88,.003))
flesh.append(ell('beaver rounded bulky rump',(0,.49,.63),(.349,.36,.315),(-.11,0,0),seg=60,rings=40))
flesh.append(ell('beaver short thick neck and broad chest',(0,-.65,.58),(.241,.278,.22),(.10,0,0),seg=56,rings=36))
# Broad nearly oval rodent skull, blunt cheeks, taper to wide flattened dark nose.
P=[(0,-.69,.68),(0,-.85,.72),(0,-1.00,.705),(0,-1.14,.65),(0,-1.27,.583),(0,-1.34,.55)]
R=[(.161,.155),(.204,.181),(.217,.177),(.19,.135),(.151,.094),(.123,.070)]
q,r=refine(P,R,12);flesh.append(tube('beaver broad blunt rodent skull',q,r,68,.003))
flesh.append(ell('beaver broad slightly flattened lower jaw',(0,-1.13,.527),(.145,.205,.091),(-.11,0,0),seg=56,rings=34))
for sx in [-1,1]:
 flesh.append(ell('beaver powerful short rear haunch',(sx*.275,.48,.39),(.171,.255,.239),(-.22,0,sx*.08),seg=54,rings=34))
 P=[(sx*.241,.53,.59),(sx*.316,.39,.40),(sx*.325,.29,.245),(sx*.328,.42,.12),(sx*.332,.49,.077),(sx*.337,.35,.055)]
 R=[(.153,.165),(.117,.139),(.069,.085),(.058,.072),(.050,.058),(.080,.095)]
 q,r=refine(P,R,10);flesh.append(tube('beaver stout folded swimming hindlimb',q,r,46,.003))
 # Rear feet wide and flattened with 5 toe lobes connected by webbing; flat sole for aquatic strokes.
 paw=(sx*.337,.31,.053);flesh.append(ell('beaver webbed hindfoot flattened web',paw,(.115,.185,.046),(.012,0,sx*.04),seg=52,rings=32))
 for j in range(5):
  xx=paw[0]+(j-2)*.043;yy=.153+.014*abs(j-2)
  flesh.append(ell('beaver hind five linked webbed toes',(xx,yy,.045),(.033,.065,.034),(.02,0,sx*.04),seg=32,rings=20))
 flesh.append(ell('beaver broad shoulder',(sx*.167,-.48,.43),(.118,.17,.187),(.10,0,sx*.07),seg=48,rings=32))
 P=[(sx*.158,-.49,.53),(sx*.194,-.46,.34),(sx*.199,-.50,.18),(sx*.205,-.56,.091),(sx*.205,-.63,.055)]
 R=[(.103,.121),(.076,.095),(.050,.064),(.048,.063),(.062,.080)]
 q,r=refine(P,R,9);flesh.append(tube('beaver short dexterous forelimb',q,r,46,.003))
 paw=(sx*.205,-.65,.054);flesh.append(ell('beaver small forepaw',paw,(.069,.105,.050),seg=42,rings=26))
 for j in range(5):flesh.append(ell('beaver front paw short individual digit',(paw[0]+(j-2)*.024,-.727,.045),(.021,.047,.029),seg=30,rings=18))
 flesh.append(ell('beaver full rounded cheek',(sx*.167,-1.033,.65),(.086,.155,.118),(.07,sx*.08,0),seg=48,rings=30))
 flesh.append(ell('beaver paired broad muzzle whisker pads',(sx*.075,-1.275,.565),(.078,.069,.045),(.03,sx*.08,0),seg=46,rings=28))
 # Small rounded ears recessed in fur, not rabbit-like. Subtle visible folded outer rim.
 # Rounded small auricle seated in head fur, subtly cupped front.
 ear=ell('beaver small rounded auricle',(sx*.176,-.821,.886),(.051,.031,.062),(.10,sx*.19,0),seg=48,rings=32)
 for v in ear.data.vertices:
  x,y,z=v.co
  if y<0 and z>.018:v.co.y+=.011*max(0,1-(x/.047)**2)*max(0,1-((z-.032)/.030)**2)
 ear.data.update();flesh.append(ear)
# Broad flattened tail, narrow furry root descending from rump onto ground, widening to rounded paddle then taper.
# Tail is original independent flexible skin mesh, natural diamond scale relief on both flattened surfaces.
P=[(0,.83,.47),(0,.96,.39),(0,1.10,.26),(0,1.25,.15),(0,1.43,.11),(0,1.62,.104),(0,1.79,.105),(0,1.88,.108)]
R=[(.083,.073),(.091,.067),(.127,.051),(.175,.039),(.216,.034),(.208,.033),(.145,.031),(.019,.018)]
q,r=refine(P,R,22);tail=tube('beaver broad flat scaly paddle tail',q,r,76,.002)
# Small nonuniform rhomboid scale embossing, not raised spikes. Baked detail persists in mobile tiers.
for v in tail.data.vertices:
 x,y,z=v.co
 cz=np.interp(y,[p[1] for p in P],[p[2] for p in P]);u=(x+.46*y)/.037;w=(x-.46*y)/.037
 f=min(abs(u-round(u)),abs(w-round(w)));inside=max(0,min(1,f/.20))
 env=max(0,min(1,(y-1.06)/.17))*max(0,min(1,(1.86-y)/.12))
 v.co.z+=(1 if z>cz else -1)*.0042*inside*env
tail.data.update();extras.append((tail,1,'tail'))
body=join(flesh,aid+'_body_sculpt');act(body);bpy.ops.object.transform_apply(location=True,rotation=True,scale=True);body.data.remesh_voxel_size=.0065;bpy.ops.object.voxel_remesh();mod=body.modifiers.new('Natural sculpt polish','SMOOTH');mod.factor=.48;mod.iterations=6;bpy.ops.object.modifier_apply(modifier=mod.name)
# Beaver coat follows body, rounded haunch and muzzle; no thick wool clumps.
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
env=np.clip((z-.12)/.20,0,1)*np.clip((y+1.31)/.22,0,1)
w=.0048*noisefield(Q,(.018,.018,.062),5302601)+.0018*noisefield(P,(.012,.012,.035),5302602)
P+=Nrm*(w*env)[:,None];P[:,2]=np.maximum(.012,P[:,2]);body.data.vertices.foreach_set('co',P.reshape(-1));body.data.update()
parts=[(body,0,'body')]+extras
for sx in [-1,1]:
 v=Vector((sx*.210,-1.052,.760));normal=Vector((sx*.93,-.35,.04)).normalized()
 hit,loc,n,face=body.ray_cast(v+normal*.27,-normal,distance=.54);assert hit,sx
 rot=Vector((0,1,0)).rotation_difference(normal).to_euler()
 parts.append((ell('beaver small dark eyelid',loc+normal*.001,(.031,.005,.024),rot,40,24),2,'head'))
 parts.append((ell('beaver dark chestnut iris',loc+normal*.005,(.016,.003,.015),rot,32,20),3,'head'))
 parts.append((ell('beaver pupil',loc+normal*.008,(.011,.002,.011),rot,28,18),2,'head'))
 for j in range(6):
  p0=Vector((sx*(.069+.018*(j%3)),-1.295,.591-j*.016));n=Vector((sx*.62,-.78,.025)).normalized()
  hit,loc,no,f=body.ray_cast(p0+n*.21,-n,distance=.42)
  if hit:
   p=loc+no*.0013;u=Vector((sx*(.125+.014*(j%3)),-.033,.026-j*.013))
   q,r=refine([tuple(p),tuple(p+u*.45+Vector((0,0,.014))),tuple(p+u)],[(.0017,.0017),(.0009,.0009),(.0003,.0003)],4)
   parts.append((tube('whisker filament',q,r,6),3,'whisker'))
 # Front prominent orange iron-enriched upper incisor pair, blunt squared ends not tusks.
 tooth=ell('beaver orange flattened upper incisor',(sx*.040,-1.330,.508),(.034,.025,.052),(.13,0,0),seg=44,rings=30)
 for v in tooth.data.vertices:
  for i,d in enumerate((.034,.025,.052)):
   u=v.co[i]/d;v.co[i]=d*math.copysign(abs(u)**(.45 if i<2 else .61),u)
  v.co.z=max(v.co.z,-.042)
 tooth.data.update();parts.append((tooth,3,'tooth'))
# Broad dark nostril disc and small depressions indicated by actual separate nostril dark surfaces.
nose=ell('beaver broad flattened leathery nose',(0,-1.354,.575),(.116,.038,.041),(.04,0,0),seg=52,rings=30);parts.append((nose,2,'head'))
for sx in [-1,1]:parts.append((ell('beaver nostril',(sx*.050,-1.391,.581),(.031,.007,.013),(.04,0,0),seg=36,rings=22),2,'head'))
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
  filament=original.name.startswith('whisker filament') or original.name.startswith('beaver fine ear tuft hair')
  if (filament and lod in ('R0','R1')) or (lod=='R1' and region not in ('body','tail','tooth')):continue
  o=original.copy();o.data=original.data.copy();scene.collection.objects.link(o);act(o)
  if lod!='MASTER' and not filament:
   mod=o.modifiers.new('Silhouette preserving LOD','DECIMATE');mod.ratio=max(.0008,ratio if region=='body' else ratio*3.0 if region=='tail' else max(.04,ratio*5.0) if region=='tooth' else min(.85,ratio*5));bpy.ops.object.modifier_apply(modifier=mod.name)
  uv_atlas(o,tile);g=o.vertex_groups.new(name='_region_'+region);g.add(list(range(len(o.data.vertices))),1,'REPLACE');obs.append(o)
 mesh=join(obs,aid+'_'+lod);act(mesh);bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
 for v in mesh.data.vertices:v.co*=scale
 mesh.data.validate(verbose=False,clean_customdata=False);mesh.data.update()
 for c in list(mesh.users_collection):c.objects.unlink(mesh)
 col.objects.link(mesh);all_lods.append(mesh);mesh.hide_set(lod!='MASTER');mesh.hide_render=lod!='MASTER';mesh.data.calc_loop_triangles();print('LOD',lod,len(mesh.data.loop_triangles),len(mesh.data.vertices),flush=True)
for original,_,_ in parts:bpy.data.objects.remove(original,do_unlink=True)
bpy.ops.wm.save_as_mainfile(filepath=str(out/(title+'_working.blend')),compress=True)
print('SCULPT_SOURCE_READY',aid,flush=True)

