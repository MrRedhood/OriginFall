"""Independent original adult FAU-000027 Alpine moose buck: original robust tawny mountain ungulate, long arcuate ridged horns, narrow muzzle and sharp cloven hooves."""
import bpy,bmesh,math,sys,json
import numpy as np
from pathlib import Path
from mathutils import Vector
out=Path(sys.argv[sys.argv.index('--')+1]);out.mkdir(parents=True,exist_ok=True)
aid='FAU-000027';title='Moose';TAU=math.tau;scale=.94
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
scene=bpy.context.scene;scene.unit_settings.system='METRIC'
rng=np.random.default_rng(53024);N=1024;size=N//2
x,y=np.meshgrid(np.arange(size,dtype=np.float32)/size,np.arange(size,dtype=np.float32)/size)
rgb=np.ones((N,N,4),np.float32);norm=np.empty_like(rgb);norm[:]=(.5,.5,1,1)
# Natural short tawny moose guard hair, leathery skin and iris reference atlases.
for idx,c in enumerate([(.087,.080,.065),(.035,.027,.022),(.006,.005,.004),(.27,.14,.047)]):
 yy,xx=divmod(idx,2);length=133 if idx==1 else 170
 hair=np.sin((x*length+.67*np.sin(y*TAU*7)+.48*np.sin(y*TAU*31+x*TAU*8))*TAU)*(0.005 if idx!=1 else .010)+np.sin((x*length*1.41+.61*np.sin(y*TAU*11))*TAU)*.004+rng.normal(0,.003,(size,size))
 broad=.015*np.sin(x*TAU*4+np.sin(y*TAU*5))+ .012*np.cos(y*TAU*8)
 data=np.clip(np.asarray(c)+hair[:,:,None]+broad[:,:,None]+rng.normal(0,.009,(size,size,1)),0,1)
 rgb[yy*size:(yy+1)*size,xx*size:(xx+1)*size,:3]=data
 dy,dx=np.gradient(hair);nn=np.stack([-dx*7,-dy*7,np.ones_like(dx)],axis=-1);nn/=np.linalg.norm(nn,axis=-1,keepdims=True);norm[yy*size:(yy+1)*size,xx*size:(xx+1)*size,:3]=nn*.5+.5
def img(name,ary,color='sRGB'):
 im=bpy.data.images.new(name,N,N,alpha=True);im.colorspace_settings.name=color;im.pixels.foreach_set(ary.reshape(-1));im.filepath_raw=str(out/(name+'.png'));im.file_format='PNG';im.save();im.pack();return im
albedo=img('moose_coat_atlas',rgb);normal=img('moose_coat_normal',norm,'Non-Color')
mat=bpy.data.materials.new('Moose natural coat atlas');mat.use_nodes=True;nodes=mat.node_tree.nodes;links=mat.node_tree.links;p=nodes.get('Principled BSDF');p.inputs['Roughness'].default_value=.87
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
# Mature bull moose: heavy shoulders/hump, narrow hindquarters, tremendously long legs, pendulous muzzle and palmate antlers.
q,r=refine([(0,1.19,1.61),(0,.94,1.68),(0,.54,1.75),(0,.12,1.83),(0,-.36,1.91),(0,-.69,1.91),(0,-1.03,1.81),(0,-1.23,1.70)],[(.12,.16),(.30,.34),(.38,.46),(.435,.49),(.49,.52),(.47,.50),(.33,.39),(.14,.21)],15);flesh.append(tube('bull moose long barrel with lifted shoulders',q,r,88,.003))
flesh.append(ell('prominent sloped moose shoulder hump',(0,-.64,2.18),(.35,.53,.31),(.20,0,0),seg=60,rings=40))
flesh.append(ell('massive deep brisket',(0,-.93,1.61),(.26,.34,.28),(.12,0,0),seg=58,rings=38))
q,r=refine([(0,-.81,1.86),(0,-1.12,1.96),(0,-1.39,2.05),(0,-1.63,2.10)],[(.35,.36),(.29,.31),(.23,.25),(.19,.21)],12);flesh.append(tube('thick short downsloped cervid neck',q,r,72,.003))
flesh.append(ell('moose elongated large skull',(0,-1.67,2.09),(.195,.30,.23),(.16,0,0),seg=68,rings=42))
q,r=refine([(0,-1.71,2.05),(0,-1.89,1.99),(0,-2.10,1.89),(0,-2.23,1.85)],[(.166,.17),(.163,.158),(.174,.154),(.146,.132)],10);flesh.append(tube('long heavy convex moose nose',q,r,64,.003))
flesh.append(ell('bulbous overhanging nasal pad',(0,-2.22,1.88),(.183,.192,.163),(-.09,0,0),seg=64,rings=42))
flesh.append(ell('large tucked lower muzzle',(0,-2.01,1.76),(.135,.26,.112),(-.14,0,0),seg=56,rings=36))
flesh.append(ell('broad lower throat',(0,-1.64,1.78),(.176,.26,.17),(.18,0,0),seg=48,rings=30))
# Characteristic throat bell/dewlap, taper from a wide attached seam, pendulous elongated hide and hair.
q,r=refine([(0,-1.56,1.83),(0,-1.56,1.66),(0,-1.53,1.52),(0,-1.49,1.37)],[(.107,.132),(.105,.115),(.071,.075),(.012,.019)],12);flesh.append(tube('moose pendulous throat bell',q,r,42,.014))
def make_horn(sx):
 # Branching bone antler grows outward, palm faces upper/front, with asymmetric broad web and pointed distinct tines.
 Y=lambda a:a;s=1 if sx>0 else -1;skew=.025 if sx>0 else -.02
 base=[(s*.16,-1.64,2.25),(s*.30,-1.59,2.34),(s*.47,-1.48,2.44),(s*.63,-1.39,2.50),(s*.78,-1.32,2.54)]
 q,r=refine(base,[(.105,.105),(.096,.10),(.089,.087),(.082,.078),(.065,.062)],10);obs=[tube('moose antler burr and pedicle',q,r,46,.021)]
 # Broad single convex palmate bone web, shallow lenticular cross-section and curved superficial ridges.
 # Real union of an irregular lenticular paddle and individual branching tines; no concave triangle fan.
 palm=ell('broad moose antler palm',(s*1.08,-1.28+skew,2.70),(.49,.095,.255),(0,-s*.19,0),seg=100,rings=62)
 for v in palm.data.vertices:
  X,Y,Z=v.co;u=s*X/.49
  v.co.z=Z*(.86+.15*u)+.010*math.cos(X*21)+.008*math.sin(Z*26)
  v.co.y=Y+.046*(1-u*u)+.010*math.sin(X*24+Z*11)
  v.co.x=X+.012*math.sin(Z*17)
 palm.data.update();obs.append(palm)
 # Six/two irregular curved, rounded tines blend directly into the broad bone base.
 data=[
 ([(.70,-1.37,2.71),(.74,-1.46,2.89),(.73,-1.43,3.04)],[(.093,.094),(.054,.055),(.004,.004)]),
 ([(.87,-1.33,2.81),(.91,-1.42,3.02),(.88,-1.38,3.17)],[(.100,.089),(.046,.057),(.004,.004)]),
 ([(1.03,-1.29,2.85),(1.10,-1.37,3.04),(1.10,-1.33,3.22)],[(.105,.090),(.053,.061),(.004,.004)]),
 ([(1.19,-1.27,2.84),(1.33,-1.32,3.01),(1.36,-1.26,3.19)],[(.103,.086),(.051,.059),(.004,.004)]),
 ([(1.34,-1.23,2.78),(1.48,-1.25,2.90),(1.56,-1.20,3.07)],[(.096,.080),(.046,.053),(.004,.004)]),
 ([(1.42,-1.22,2.67),(1.58,-1.20,2.74),(1.68,-1.14,2.86)],[(.087,.074),(.043,.049),(.004,.004)])]
 for i,(P,R) in enumerate(data):
  # Smooth profiles: tines gently bend at ends; left/right minor natural asymmetry.
  P=[(s*x,y+skew,z+(.02*math.sin(i*1.7) if sx<0 and j>0 else 0)) for j,(x,y,z) in enumerate(P)]
  q,r=refine(P,R,12);obs.append(tube('moose rounded pointed palmate tine',q,r,42,.006))
 # Lower brow tines fork forward from antler beam, separate narrow points rather than horn coils.
 for P,R in [([(s*.43,-1.49,2.42),(s*.56,-1.73,2.51),(s*.65,-1.92,2.72)],[(.069,.066),(.045,.047),(.003,.004)]), ([(s*.55,-1.44,2.47),(s*.75,-1.62,2.54),(s*.88,-1.80,2.68)],[(.058,.055),(.035,.036),(.003,.004)])]:
  q,r=refine(P,R,10);obs.append(tube('moose pointed brow tine',q,r,32,.007))
 o=join(obs,'moose independently sculpted palmate antler');act(o);bpy.ops.object.transform_apply(location=True,rotation=True,scale=True);bpy.ops.object.mode_set(mode='EDIT');bpy.ops.mesh.select_all(action='SELECT');bpy.ops.mesh.normals_make_consistent(inside=False);bpy.ops.object.mode_set(mode='OBJECT');o.data.remesh_voxel_size=.009;bpy.ops.object.voxel_remesh()
 m=o.modifiers.new('rounded palmate edges','SMOOTH');m.factor=.36;m.iterations=3;bpy.ops.object.modifier_apply(modifier=m.name)
 return o
for sx in [-1,1]:
 flesh.append(ell('moose broad cheek',(sx*.15,-1.73,1.94),(.078,.164,.122),(.17,0,sx*.05),seg=52,rings=32))
 # Long pointed broad ears, visibly lateral/outward below antlers.
 q,r=refine([(sx*.16,-1.49,2.12),(sx*.28,-1.35,2.18),(sx*.41,-1.23,2.26),(sx*.48,-1.17,2.31)],[(.052,.055),(.091,.062),(.064,.041),(.008,.008)],9);flesh.append(tube('moose tapered tall ear',q,r,46,.005))
 flesh.append(ell('moose seated antler burr',(sx*.16,-1.64,2.25),(.105,.11,.10),(0,sx*.08,0),seg=48,rings=34));horns.append(make_horn(sx))
 flesh.append(ell('moose deep muscular shoulder',(sx*.32,-.66,1.63),(.153,.30,.355),(.08,0,sx*.08),seg=58,rings=36))
 pts=[(sx*.26,-.70,1.88),(sx*.355,-.70,1.52),(sx*.37,-.74,1.18),(sx*.372,-.76,.88),(sx*.374,-.71,.63),(sx*.376,-.73,.38),(sx*.377,-.75,.17),(sx*.377,-.80,.111)]
 rs=[(.183,.21),(.149,.18),(.089,.106),(.057,.077),(.044,.055),(.036,.046),(.055,.074),(.079,.097)]
 q,r=refine(pts,rs,9);flesh.append(tube('long powerful moose foreleg',q,r,48,.004))
 flesh.append(ell('moose compact hindquarter',(sx*.26,.92,1.58),(.16,.26,.30),(-.13,0,sx*.04),seg=56,rings=34))
 pts=[(sx*.23,.92,1.80),(sx*.30,.81,1.47),(sx*.33,.62,1.17),(sx*.35,.79,.90),(sx*.355,1.00,.66),(sx*.358,1.00,.39),(sx*.358,.97,.17),(sx*.358,.91,.111)]
 rs=[(.171,.195),(.153,.17),(.093,.112),(.061,.08),(.046,.058),(.037,.047),(.055,.074),(.08,.096)]
 q,r=refine(pts,rs,9);flesh.append(tube('long bent moose hindlimb',q,r,48,.004))
 for yy,cx in [(-.80,.377),(.91,.358)]:
  for j in [-1,1]:
   o=ell('moose broad split wetland hoof',(sx*cx+j*.050,yy,.060),(.040,.112,.060),(.04,0,0),seg=44,rings=30)
   for v in o.data.vertices:
    for i,dim in enumerate((.04,.112,.060)):
     u=v.co[i]/dim;v.co[i]=dim*math.copysign(abs(u)**(.40 if i<2 else .48),u)
    v.co.z=max(v.co.z,-.047)
   o.data.update();flesh.append(o)
q,r=refine([(0,1.19,1.62),(0,1.275,1.59),(0,1.32,1.55),(0,1.35,1.53)],[(.068,.071),(.057,.060),(.033,.037),(.006,.007)],8);flesh.append(tube('moose short flattened tail',q,r,36,.006))
body=join(flesh,aid+'_body_sculpt');act(body);bpy.ops.object.transform_apply(location=True,rotation=True,scale=True);body.data.remesh_voxel_size=.0105;bpy.ops.object.voxel_remesh();mod=body.modifiers.new('Smooth moose anatomy','SMOOTH');mod.factor=.60;mod.iterations=10;bpy.ops.object.modifier_apply(modifier=mod.name)
# Fine irregular geometric guard-hair surface: vector-aligned short strands carved into white-coat body only.
count=len(body.data.vertices);co=np.empty(count*3,np.float32);norms=np.empty_like(co)
body.data.vertices.foreach_get('co',co);body.data.vertices.foreach_get('normal',norms);P=co.reshape(-1,3);Nrm=norms.reshape(-1,3);x,y,z=P.T;ax=np.abs(x)
env=np.clip((z-.28)/.23,0,1)*np.clip((1.34-y)/.17,0,1)*np.clip((y+1.80)/.23,0,1)*(ax>.10)*(z>.23)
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
 v=Vector((sx*.195,-1.79,2.12));normal=Vector((sx*.94,-.30,.045)).normalized()
 hit,loc,n,face=body.ray_cast(v+normal*.32,-normal,distance=.64);assert hit,sx
 rot=Vector((0,1,0)).rotation_difference(normal).to_euler()
 parts.append((ell('moose dark almond eyelid',loc+normal*.001,(.039,.006,.024),rot,36,22),2,'head'))
 parts.append((ell('moose dark brown iris',loc+normal*.006,(.023,.004,.018),rot,32,20),3,'head'))
 parts.append((ell('moose dark pupil',loc+normal*.009,(.014,.002,.007),rot,28,18),2,'head'))
 v=Vector((sx*.096,-2.34,1.89));nr=Vector((sx*.58,-.81,.02)).normalized();hit,loc,no,f=body.ray_cast(v+nr*.24,-nr,distance=.48);assert hit
 parts.append((ell('large dark moose nostril',loc+nr*.001,(.032,.005,.017),Vector((0,1,0)).rotation_difference(nr).to_euler(),32,20),2,'head'))
def uv_atlas(o,tile):
 act(o);bpy.ops.object.mode_set(mode='EDIT');bpy.ops.mesh.select_all(action='SELECT');bpy.ops.uv.smart_project(angle_limit=math.radians(66),island_margin=.012);bpy.ops.object.mode_set(mode='OBJECT')
 col,row=tile%2,tile//2
 for loop in o.data.uv_layers.active.data:loop.uv.x=(col+.015+loop.uv.x*.97)/2;loop.uv.y=(row+.015+loop.uv.y*.97)/2
 o.data.materials.clear();o.data.materials.append(mat)
 for f in o.data.polygons:f.use_smooth=True
col=bpy.data.collections.new(aid+' original sculpt');scene.collection.children.link(col)
for lod,ratio in [('MASTER',1),('HQ',.020),('R0',.0038),('R1',.0010)]:
 obs=[]
 for original,tile,region in parts:
  if lod=='R1' and region not in ('body','horn'):continue # tiny face overlays are baked into distant mesh; avoid detached subpixel geometry
  claw=original.name.startswith('moose claw')
  if claw and lod in ('R0','R1'):continue
  o=original.copy();o.data=original.data.copy();scene.collection.objects.link(o);act(o)
  if lod!='MASTER':
   mod=o.modifiers.new('Silhouette preserving LOD','DECIMATE');mod.ratio=.15 if claw else .15 if original.name.startswith('moose inner ear') and lod=='HQ' else .05 if original.name.startswith('moose inner ear') and lod=='R0' else .018 if original.name.startswith('moose inner ear') else max(.0008,ratio if region=='body' else ratio*2.5 if region=='horn' else min(.85,ratio*4));bpy.ops.object.modifier_apply(modifier=mod.name)
  uv_atlas(o,tile);g=o.vertex_groups.new(name='_region_'+region);g.add(list(range(len(o.data.vertices))),1,'REPLACE');obs.append(o)
 mesh=join(obs,aid+'_'+lod);act(mesh);bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
 for v in mesh.data.vertices:v.co*=scale
 mesh.data.validate(verbose=False,clean_customdata=False);mesh.data.update()
 for c in list(mesh.users_collection):c.objects.unlink(mesh)
 col.objects.link(mesh);mesh.hide_set(lod!='MASTER');mesh.hide_render=lod!='MASTER';mesh.data.calc_loop_triangles();print('LOD',lod,len(mesh.data.loop_triangles),len(mesh.data.vertices),flush=True)
for original,_,_ in parts:bpy.data.objects.remove(original,do_unlink=True)
bpy.ops.wm.save_as_mainfile(filepath=str(out/'Moose_working.blend'),compress=True)
print('SCULPT_SOURCE_READY',aid,flush=True)
