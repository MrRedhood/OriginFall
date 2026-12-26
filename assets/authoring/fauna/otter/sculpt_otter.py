"""OriginFall FAU-000034: original Eurasian river otter exterior, sleek streamlined body, webbed feet, tapering muscular tail and mobile LOD. Blender 4.3.2."""
import bpy,bmesh,math,sys,json
import numpy as np
from pathlib import Path
from mathutils import Vector
out=Path(sys.argv[sys.argv.index('--')+1]);out.mkdir(parents=True,exist_ok=True)
aid='FAU-000034';title='Otter';TAU=math.tau;scale=.35
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
scene=bpy.context.scene;scene.unit_settings.system='METRIC'
rng=np.random.default_rng(54026);N=1024;size=N//2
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
albedo=img('otter_coat_atlas',rgb);normal=img('otter_coat_normal',norm,'Non-Color')
mat=bpy.data.materials.new('Otter natural coat mane muzzle atlas');mat.use_nodes=True;nodes=mat.node_tree.nodes;links=mat.node_tree.links;p=nodes.get('Principled BSDF');p.inputs['Roughness'].default_value=.87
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
# Eurasian river otter adult representative, elongated sleek muscular torso, low head, long tapered tail,
# broad flattened neck, small ears, mobile whisker cheeks, short webbed five-digit feet.
P=[(0,-.94,.40),(0,-.73,.48),(0,-.41,.51),(0,-.05,.51),(0,.30,.49),(0,.59,.48),(0,.82,.43),(0,.98,.39)]
R=[(.10,.12),(.19,.19),(.235,.232),(.253,.241),(.256,.229),(.241,.213),(.170,.161),(.076,.083)]
q,r=refine(P,R,14);flesh.append(tube('otter elongated streamlined torso',q,r,80,.003))
flesh.append(ell('otter long muscular shoulder neck',(0,-.75,.45),(.192,.335,.176),(.10,0,0),seg=56,rings=36))
P=[(0,-.91,.52),(0,-1.07,.55),(0,-1.23,.535),(0,-1.37,.49),(0,-1.49,.435),(0,-1.55,.432)]
R=[(.135,.122),(.193,.153),(.197,.140),(.166,.109),(.124,.076),(.085,.051)]
q,r=refine(P,R,12);flesh.append(tube('otter flattened broad skull and tapering muzzle',q,r,68,.002))
flesh.append(ell('otter broad lower jaw',(0,-1.34,.397),(.115,.173,.059),(-.035,0,0),seg=48,rings=30))
for sx in [-1,1]:
 flesh.append(ell('otter muscular haunch',(sx*.175,.63,.30),(.126,.222,.157),(-.19,0,sx*.06),seg=48,rings=30))
 P=[(sx*.165,.61,.43),(sx*.225,.53,.27),(sx*.240,.42,.16),(sx*.244,.56,.075),(sx*.247,.51,.059)]
 R=[(.106,.120),(.078,.093),(.042,.058),(.039,.050),(.057,.070)]
 q,r=refine(P,R,9);flesh.append(tube('otter folded hind leg',q,r,38,.003))
 paw=(sx*.249,.43,.052);flesh.append(ell('otter wide webbed hind foot',paw,(.084,.139,.043),seg=44,rings=28))
 for j in range(5):flesh.append(ell('otter webbed hind digit',(paw[0]+(j-2)*.030,.328+.011*abs(j-2),.040),(.024,.052,.027),seg=30,rings=18))
 flesh.append(ell('otter compact shoulder',(sx*.143,-.59,.34),(.096,.143,.129),(.11,0,0),seg=44,rings=28))
 P=[(sx*.138,-.61,.44),(sx*.173,-.55,.27),(sx*.18,-.59,.145),(sx*.183,-.66,.071),(sx*.187,-.72,.050)]
 R=[(.085,.102),(.057,.081),(.041,.050),(.037,.047),(.052,.060)]
 q,r=refine(P,R,8);flesh.append(tube('otter short webbed foreleg',q,r,38,.002))
 paw=(sx*.187,-.73,.047);flesh.append(ell('otter webbed forepaw',paw,(.065,.09,.041),seg=40,rings=26))
 for j in range(5):flesh.append(ell('otter webbed foredigit',(paw[0]+(j-2)*.023,-.794+.007*abs(j-2),.037),(.019,.039,.025),seg=30,rings=18))
 flesh.append(ell('otter full pale muzzle cheek',(sx*.134,-1.32,.454),(.069,.13,.077),(.05,sx*.08,0),seg=44,rings=28))
 flesh.append(ell('otter mobile whisker pad',(sx*.064,-1.49,.442),(.065,.058,.037),(.05,sx*.08,0),seg=42,rings=26))
 ear=ell('otter small round recessed ear',(sx*.152,-1.037,.665),(.047,.026,.052),(.08,sx*.28,0),seg=44,rings=28)
 for v in ear.data.vertices:
  x,y,z=v.co
  if y<0 and z>.006:v.co.y+=.012*max(0,1-(x/.040)**2)*max(0,1-((z-.019)/.032)**2)
 ear.data.update();flesh.append(ear)
# Long muscular tapering furred tail, round elliptical cross-section and gently curled terminal taper.
P=[(0,.81,.42),(0,.99,.39),(0,1.22,.33),(0,1.48,.25),(0,1.77,.17),(0,2.06,.118),(0,2.30,.108),(0,2.43,.13)]
R=[(.134,.122),(.120,.111),(.100,.092),(.080,.077),(.059,.057),(.036,.037),(.021,.023),(.006,.007)]
q,r=refine(P,R,17);tail=tube('otter long flexible tapered muscular furred tail',q,r,64,.002);extras.append((tail,0,'tail'))
body=join(flesh,aid+'_body_sculpt');act(body);bpy.ops.object.transform_apply(location=True,rotation=True,scale=True);body.data.remesh_voxel_size=.0057;bpy.ops.object.voxel_remesh();mod=body.modifiers.new('Natural sculpt polish','SMOOTH');mod.factor=.48;mod.iterations=6;bpy.ops.object.modifier_apply(modifier=mod.name)
# Otter coat follows body, rounded haunch and muzzle; no thick wool clumps.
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
w=.0029*noisefield(Q,(.018,.018,.062),5402601)+.0012*noisefield(P,(.012,.012,.035),5402602)
P+=Nrm*(w*env)[:,None];P[:,2]=np.maximum(.012,P[:,2]);body.data.vertices.foreach_set('co',P.reshape(-1));body.data.update()
parts=[(body,0,'body')]+extras
for sx in [-1,1]:
 v=Vector((sx*.183,-1.262,.577));normal=Vector((sx*.88,-.44,.11)).normalized()
 hit,loc,n,face=body.ray_cast(v+normal*.25,-normal,distance=.50);assert hit,sx
 rot=Vector((0,1,0)).rotation_difference(normal).to_euler()
 parts.append((ell('otter dark eyelid',loc+normal*.001,(.034,.005,.027),rot,40,25),2,'head'))
 parts.append((ell('otter brown iris',loc+normal*.005,(.020,.004,.019),rot,32,20),3,'head'))
 parts.append((ell('otter black pupil',loc+normal*.009,(.012,.003,.012),rot,28,18),2,'head'))
 for j in range(10):
  p0=Vector((sx*(.050+.016*(j%4)),-1.505,.468-j*.008));n=Vector((sx*.61,-.78,.025)).normalized()
  hit,loc,no,f=body.ray_cast(p0+n*.19,-n,distance=.38)
  if hit:
   p=loc+no*.0012;u=Vector((sx*(.152+.011*(j%4)),-.041,.037-j*.009))
   q,r=refine([tuple(p),tuple(p+u*.45+Vector((0,0,.013))),tuple(p+u)],[(.0016,.0016),(.0008,.0008),(.0003,.0003)],4)
   parts.append((tube('whisker filament',q,r,6),3,'whisker'))
nose=ell('otter broad triangular leathery nasal pad',(0,-1.558,.467),(.089,.033,.036),(.06,0,0),seg=48,rings=30)
for v in nose.data.vertices:v.co.x*=.83+.20*max(0,v.co.z/.036)
nose.data.update();parts.append((nose,2,'head'))
for sx in [-1,1]:parts.append((ell('otter nostril',(sx*.039,-1.587,.471),(.024,.006,.011),(.03,0,0),seg=30,rings=18),2,'head'))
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
  filament=original.name.startswith('whisker filament') or original.name.startswith('otter fine ear tuft hair')
  if (filament and lod in ('R0','R1')) or (lod=='R1' and region not in ('body','tail')):continue
  o=original.copy();o.data=original.data.copy();scene.collection.objects.link(o);act(o)
  if lod!='MASTER' and not filament:
   mod=o.modifiers.new('Silhouette preserving LOD','DECIMATE');mod.ratio=max(.0008,ratio if region=='body' else ratio*3.0 if region=='tail' else min(.85,ratio*5));bpy.ops.object.modifier_apply(modifier=mod.name)
  uv_atlas(o,tile);g=o.vertex_groups.new(name='_region_'+region);g.add(list(range(len(o.data.vertices))),1,'REPLACE');obs.append(o)
 mesh=join(obs,aid+'_'+lod);act(mesh);bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
 for v in mesh.data.vertices:v.co*=scale
 mesh.data.validate(verbose=False,clean_customdata=False);mesh.data.update()
 for c in list(mesh.users_collection):c.objects.unlink(mesh)
 col.objects.link(mesh);all_lods.append(mesh);mesh.hide_set(lod!='MASTER');mesh.hide_render=lod!='MASTER';mesh.data.calc_loop_triangles();print('LOD',lod,len(mesh.data.loop_triangles),len(mesh.data.vertices),flush=True)
for original,_,_ in parts:bpy.data.objects.remove(original,do_unlink=True)
bpy.ops.wm.save_as_mainfile(filepath=str(out/(title+'_working.blend')),compress=True)
print('SCULPT_SOURCE_READY',aid,flush=True)

