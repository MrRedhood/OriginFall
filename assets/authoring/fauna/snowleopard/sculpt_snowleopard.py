"""OriginFall FAU-000025: original adult male snowleopard, realistic exterior sculpt and mobile LOD.
No gameplay or real-world animal harm instructions. Blender 4.3.2.
"""
import bpy,bmesh,math,sys,json
import numpy as np
from pathlib import Path
from mathutils import Vector
out=Path(sys.argv[sys.argv.index('--')+1]);out.mkdir(parents=True,exist_ok=True)
aid='FAU-000025';title='SnowLeopard';TAU=math.tau;scale=.68
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
scene=bpy.context.scene;scene.unit_settings.system='METRIC'
rng=np.random.default_rng(53025);N=1024;size=N//2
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
albedo=img('snowleopard_coat_atlas',rgb);normal=img('snowleopard_coat_normal',norm,'Non-Color')
mat=bpy.data.materials.new('SnowLeopard natural coat mane muzzle atlas');mat.use_nodes=True;nodes=mat.node_tree.nodes;links=mat.node_tree.links;p=nodes.get('Principled BSDF');p.inputs['Roughness'].default_value=.87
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
flesh=[]
# Original snow leopard: dense compact body, heavy shoulder, powerful hindquarter and broad paws.
torsoP=[(0,-1.01,.80),(0,-.80,.86),(0,-.49,.85),(0,-.16,.80),(0,.20,.79),(0,.51,.84),(0,.79,.84),(0,1.02,.80)]
torsoR=[(.15,.16),(.257,.308),(.282,.315),(.239,.27),(.222,.24),(.275,.296),(.249,.266),(.11,.15)]
pp,rr=refine(torsoP,torsoR,11);flesh.append(tube('snow leopard muscular thick furred body',pp,rr,90,.004))
flesh.append(ell('compact powerful snow leopard neck',(0,-.87,.955),(.222,.273,.222),(.13,0,0),seg=56,rings=36))
headP=[(0,-.925,1.075),(0,-1.005,1.105),(0,-1.095,1.125),(0,-1.17,1.104),(0,-1.235,1.070),(0,-1.295,1.040),(0,-1.344,1.025)]
headR=[(.145,.139),(.204,.151),(.214,.149),(.182,.131),(.144,.108),(.122,.088),(.085,.064)]
q,r=refine(headP,headR,10);flesh.append(tube('rounded snow leopard broad short skull',q,r,66,.001))
flesh.append(ell('integrated short snow leopard mandible',(0,-1.227,.969),(.134,.145,.063),(.06,0,0),seg=48,rings=32))
for x in [-1,1]:
 flesh.append(ell('snow leopard broad shoulders',(x*.184,-.61,.78),(.172,.251,.264),(.11,0,x*.06),50,32))
 flesh.append(ell('strong mountain hind haunch',(x*.213,.63,.78),(.167,.218,.241),(-.21,0,x*.08),50,32))
 for typ,Y in [('front',-.59),('hind',.67)]:
  if typ=='front':
   pts=[(x*.175,Y,.91),(x*.245,Y-.06,.665),(x*.250,Y+.025,.44),(x*.247,Y+.03,.22),(x*.248,Y-.06,.105),(x*.249,Y-.12,.055)];rs=[(.155,.18),(.116,.13),(.071,.085),(.062,.076),(.060,.075),(.105,.117)]
  else:
   pts=[(x*.19,Y,.89),(x*.259,Y-.09,.67),(x*.264,Y-.12,.46),(x*.255,Y+.065,.305),(x*.252,Y+.115,.17),(x*.253,Y+.035,.065)];rs=[(.178,.19),(.153,.171),(.094,.104),(.060,.076),(.057,.067),(.101,.114)]
  q,r=refine(pts,rs,8);flesh.append(tube('snow leopard '+typ+' strong alpine limb',q,r,46,.004))
  paw=(x*.250 if typ=='front' else x*.253,Y-.14 if typ=='front' else Y+.035,.062)
  flesh.append(ell(typ+' enormous snowshoe paw',paw,(.114,.137,.064),seg=42,rings=26))
  for k in range(4):flesh.append(ell('snow leopard padded toe',(paw[0]+(k-1.5)*.044,paw[1]-.087,.048),(.036,.055,.040),seg=30,rings=18))
 flesh.append(ell('snow leopard bony supraorbital brow',(x*.147,-1.188,1.176),(.042,.056,.014),(.02,x*.10,x*.27),40,24))
 flesh.append(ell('broad dense snow leopard cheek',(x*.147,-1.145,1.046),(.060,.083,.062),(.10,x*.12,0),44,30))
 flesh.append(ell('snow leopard broad whisker cushion',(x*.066,-1.300,1.014),(.063,.065,.040),(0,x*.16,0),38,24))
 flesh.append(ell('snow leopard low rounded ear',(x*.166,-1.024,1.246),(.067,.034,.067),(.06,x*.15,x*.21),44,30))
# Exceptionally thick almost body-length tail with slow droop and subtly upturned rounded end.
pts=[(0,.97,.81),(0,1.16,.76),(.018,1.38,.66),(.050,1.61,.53),(.095,1.86,.43),(.159,2.10,.40),(.229,2.34,.44),(.300,2.55,.51),(.342,2.68,.58)]
rs=[(.111,.111),(.110,.108),(.107,.106),(.102,.104),(.098,.100),(.095,.096),(.097,.097),(.091,.090),(.062,.064)]
q,r=refine(pts,rs,12);flesh.append(tube('snow leopard extremely thick long balancing tail',q,r,62,.007))
flesh.append(ell('snow leopard rounded tail tip',(.344,2.68,.58),(.065,.071,.067),(.12,0,-.10),seg=42,rings=28))
body=join(flesh,aid+'_body_sculpt');act(body);bpy.ops.object.transform_apply(location=True,rotation=True,scale=True);body.data.remesh_voxel_size=.0085;bpy.ops.object.voxel_remesh();mod=body.modifiers.new('Natural sculpt polish','SMOOTH');mod.factor=.48;mod.iterations=6;bpy.ops.object.modifier_apply(modifier=mod.name)
# SnowLeopards have a broad neck and cheek ruff, but no mane or tail tuft.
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
env=np.clip((z-.10)/.15,0,1)*np.clip((y+1.25)/.25,0,1)
w=.0042*noisefield(Q,(.018,.018,.062),5302501)+.0018*noisefield(P,(.012,.012,.035),5302502)
P+=Nrm*(w*env)[:,None];P[:,2]=np.maximum(.012,P[:,2]);body.data.vertices.foreach_set('co',P.reshape(-1));body.data.update()
parts=[(body,0,'body')]
for sx in [-1,1]:
 v=Vector((sx*.153,-1.202,1.154));normal=Vector((sx*.69,-.723,.022)).normalized()
 hit,loc,n,face=body.ray_cast(v+normal*.29,-normal,distance=.58);assert hit,sx
 rot=Vector((0,1,0)).rotation_difference(normal).to_euler()
 parts.append((ell('snow leopard dark almond eye rim',loc+normal*.0008,(.042,.006,.023),rot,36,22),2,'head'))
 parts.append((ell('snow leopard muted gray-green iris',loc+normal*.005,(.018,.003,.018),rot,30,18),3,'head'))
 parts.append((ell('dark round-oval feline pupil',loc+normal*.007,(.008,.002,.013),rot,26,16),2,'head'))
 for j in range(6):
  p0=Vector((sx*(.056+.008*(j%3)),-1.320,1.026-j*.010));n=Vector((sx*.54,-.84,.025)).normalized()
  hit,loc,no,f=body.ray_cast(p0+n*.19,-n,distance=.38)
  if hit:
   p=loc+no*.0013;u=Vector((sx*(.096+.012*(j%3)),-.026,.020-j*.009))
   q,r=refine([tuple(p),tuple(p+u*.5+Vector((0,0,.010))),tuple(p+u)],[(.00125,.00125),(.00068,.00068),(.00022,.00022)],4)
   parts.append((tube('whisker filament',q,r,6),3,'whisker'))
 v=Vector((sx*.041,-1.400,1.032));nr=Vector((sx*.35,-.94,.02)).normalized()
 hit,loc,no,f=body.ray_cast(v+nr*.19,-nr,distance=.38)
 if hit:parts.append((ell('snow leopard dark nostril',loc+nr*.001,(.014,.004,.008),Vector((0,1,0)).rotation_difference(nr).to_euler(),30,18),2,'head'))
nose=ell('snow leopard charcoal-gray nose pad',(0,-1.353,1.038),(.066,.025,.033),(.02,0,0),48,30)
for v in nose.data.vertices:
 u=max(0,min(1,(v.co.z+.033)/.066));v.co.x*=.62+.38*u
nose.data.update();parts.append((nose,2,'head'))
# Dark lip crease and whisker dots painted continuously on actual face.
def uv_atlas(o,tile):
 act(o);bpy.ops.object.mode_set(mode='EDIT');bpy.ops.mesh.select_all(action='SELECT');bpy.ops.uv.smart_project(angle_limit=math.radians(66),island_margin=.012);bpy.ops.object.mode_set(mode='OBJECT')
 col,row=tile%2,tile//2
 for loop in o.data.uv_layers.active.data:loop.uv.x=(col+.015+loop.uv.x*.97)/2;loop.uv.y=(row+.015+loop.uv.y*.97)/2
 o.data.materials.clear();o.data.materials.append(mat)
 for f in o.data.polygons:f.use_smooth=True
col=bpy.data.collections.new(aid+' original sculpt');scene.collection.children.link(col);all_lods=[]
for lod,ratio in [('MASTER',1),('HQ',.023),('R0',.0047),('R1',.00130)]:
 obs=[]
 for original,tile,region in parts:
  filament=original.name.startswith('whisker filament')
  if (filament and lod in ('R0','R1')) or (lod=='R1' and region!='body'):continue
  o=original.copy();o.data=original.data.copy();scene.collection.objects.link(o);act(o)
  if lod!='MASTER' and not filament:
   mod=o.modifiers.new('Silhouette preserving LOD','DECIMATE');mod.ratio=max(.0008,ratio if region=='body' else min(.85,ratio*5));bpy.ops.object.modifier_apply(modifier=mod.name)
  uv_atlas(o,tile);g=o.vertex_groups.new(name='_region_'+region);g.add(list(range(len(o.data.vertices))),1,'REPLACE');obs.append(o)
 mesh=join(obs,aid+'_'+lod);act(mesh);bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
 for v in mesh.data.vertices:v.co*=scale
 mesh.data.validate(verbose=False,clean_customdata=False);mesh.data.update()
 for c in list(mesh.users_collection):c.objects.unlink(mesh)
 col.objects.link(mesh);all_lods.append(mesh);mesh.hide_set(lod!='MASTER');mesh.hide_render=lod!='MASTER';mesh.data.calc_loop_triangles();print('LOD',lod,len(mesh.data.loop_triangles),len(mesh.data.vertices),flush=True)
for original,_,_ in parts:bpy.data.objects.remove(original,do_unlink=True)
bpy.ops.wm.save_as_mainfile(filepath=str(out/(title+'_working.blend')),compress=True)
print('SCULPT_SOURCE_READY',aid,flush=True)

