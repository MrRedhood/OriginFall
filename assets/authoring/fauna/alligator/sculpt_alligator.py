"""OriginFall FAU-000036: original American alligator exterior, sleek streamlined body, webbed feet, tapering muscular tail and mobile LOD. Blender 4.3.2."""
import bpy,bmesh,math,sys,json
import numpy as np
from pathlib import Path
from mathutils import Vector
out=Path(sys.argv[sys.argv.index('--')+1]);out.mkdir(parents=True,exist_ok=True)
aid='FAU-000036';title='Alligator';TAU=math.tau;scale=.90
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
scene=bpy.context.scene;scene.unit_settings.system='METRIC'
rng=np.random.default_rng(55036);N=1024;size=N//2
x,y=np.meshgrid(np.arange(size,dtype=np.float32)/size,np.arange(size,dtype=np.float32)/size)
rgb=np.ones((N,N,4),np.float32);norm=np.empty_like(rgb);norm[:]=(.5,.5,1,1)
# Natural crocodilian hide atlas under procedural scale pigment.
for idx,c in enumerate([(.32,.34,.27),(.16,.18,.14),(.025,.029,.022),(.80,.78,.66)]):
 yy,xx=divmod(idx,2);length=133 if idx==1 else 170
 hair=np.sin((x*length+.67*np.sin(y*TAU*7))*TAU)*(0.009 if idx!=1 else .025)+np.sin((x*length*1.41+.61*np.sin(y*TAU*11))*TAU)*.009
 broad=.015*np.sin(x*TAU*4+np.sin(y*TAU*5))+ .012*np.cos(y*TAU*8)
 data=np.clip(np.asarray(c)+hair[:,:,None]+broad[:,:,None]+rng.normal(0,.009,(size,size,1)),0,1)
 rgb[yy*size:(yy+1)*size,xx*size:(xx+1)*size,:3]=data
 dy,dx=np.gradient(hair);nn=np.stack([-dx*7,-dy*7,np.ones_like(dx)],axis=-1);nn/=np.linalg.norm(nn,axis=-1,keepdims=True);norm[yy*size:(yy+1)*size,xx*size:(xx+1)*size,:3]=nn*.5+.5
def img(name,ary,color='sRGB'):
 im=bpy.data.images.new(name,N,N,alpha=True);im.colorspace_settings.name=color;im.pixels.foreach_set(ary.reshape(-1));im.filepath_raw=str(out/(name+'.png'));im.file_format='PNG';im.save();im.pack();return im
albedo=img('alligator_coat_atlas',rgb);normal=img('alligator_coat_normal',norm,'Non-Color')
mat=bpy.data.materials.new('Alligator natural coat mane muzzle atlas');mat.use_nodes=True;nodes=mat.node_tree.nodes;links=mat.node_tree.links;p=nodes.get('Principled BSDF');p.inputs['Roughness'].default_value=.87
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
# Adult American alligator representative: low elongated flattened armored scales, narrow U-shaped upper jaw,
# raised orbital ridges and nostrils, splayed short clawed limbs, long powerful laterally compressed tail.
P=[(0,-1.02,.37),(0,-.76,.42),(0,-.45,.42),(0,-.11,.41),(0,.22,.415),(0,.54,.40),(0,.83,.37),(0,1.02,.35)]
R=[(.11,.12),(.225,.175),(.355,.235),(.380,.245),(.365,.230),(.320,.205),(.200,.135),(.102,.097)]
q,r=refine(P,R,16);flesh.append(tube('alligator low elongated armored torso',q,r,96,.003))
flesh.append(ell('alligator broad low neck',(0,-.83,.41),(.225,.29,.17),(.02,0,0),seg=60,rings=36))
# V-shaped upper jaw: sculpted skeletal longitudinal ridges, broad skull and tapering snout.
P=[(0,-.96,.44),(0,-1.12,.48),(0,-1.29,.49),(0,-1.47,.46),(0,-1.66,.418),(0,-1.86,.393),(0,-2.08,.387),(0,-2.21,.384)]
R=[(.183,.146),(.254,.154),(.269,.146),(.247,.106),(.227,.077),(.214,.062),(.192,.049),(.071,.038)]
q,r=refine(P,R,14);flesh.append(tube('alligator broad rounded U upper snout',q,r,80,.003))
# A separate anatomically articulated lower jaw with pale ventral hide.
Pj=[(0,-1.13,.344),(0,-1.30,.342),(0,-1.49,.321),(0,-1.67,.315),(0,-1.86,.312),(0,-2.08,.312),(0,-2.21,.327)]
Rj=[(.182,.078),(.247,.070),(.224,.054),(.203,.041),(.192,.038),(.173,.033),(.061,.025)]
q,r=refine(Pj,Rj,12);jaw=tube('alligator separate tapered articulated lower jaw',q,r,68,.002);extras.append((jaw,0,'jaw'))
for sx in [-1,1]:
 # Robust brow projecting over the side-facing amber eye.
 flesh.append(ell('alligator raised orbital bony ridge',(sx*.218,-1.25,.579),(.093,.135,.074),(.025,sx*.12,0),seg=64,rings=36))
 flesh.append(ell('alligator elongated snout ridge',(sx*.165,-1.73,.462),(.047,.414,.043),(-.075,0,-sx*.10),seg=60,rings=34))
 flesh.append(ell('alligator nostril ridge',(sx*.105,-2.105,.421),(.048,.077,.036),(.02,0,0),seg=48,rings=30))
 # Elbow-out sprawled limb with broader proximal skin, five curved front and four web-linked rear toes.
 for typ,base,pts,rad in [
  ('front',-0.55,[(sx*.212,-.55,.39),(sx*.365,-.43,.245),(sx*.405,-.52,.153),(sx*.438,-.62,.067),(sx*.465,-.69,.047)],[(.111,.128),(.087,.099),(.060,.067),(.051,.052),(.056,.073)]),
  ('hind',.57,[(sx*.212,.57,.37),(sx*.374,.47,.21),(sx*.398,.63,.13),(sx*.443,.56,.067),(sx*.466,.48,.046)],[(.125,.135),(.095,.105),(.066,.075),(.050,.055),(.064,.078)])]:
  q,r=refine(pts,rad,12);flesh.append(tube('alligator splayed '+typ+' skin limb',q,r,52,.003))
  x,y,z=pts[-1];flesh.append(ell('alligator flattened '+typ+' palm',(x,y,z),(.086,.101,.043),seg=48,rings=28))
  count=5 if typ=='front' else 4
  for j in range(count):
   off=(j-(count-1)/2)*.036;Ptoe=[(x+off*.75,y-.044,.045),(x+off*1.15,y-.106+.009*abs(off)/.036,.029),(x+off*1.33,y-.149+.015*abs(off)/.036,.023)]
   Rtoe=[(.023,.026),(.019,.017),(.010,.010)];q,r=refine(Ptoe,Rtoe,6);flesh.append(tube('alligator articulated '+typ+' toe',q,r,24,.001))
 # Slightly protruding paired cheek/ear cover under brow.
 flesh.append(ell('alligator cheek muscle',(sx*.206,-1.16,.421),(.061,.126,.075),seg=46,rings=28))
# Tail starts embedded in pelvic trunk, transitions to tall muscular vertical cross section then long flattened taper.
Pt=[(0,.84,.36),(0,1.07,.35),(0,1.34,.33),(0,1.66,.30),(0,2.00,.27),(0,2.34,.23),(0,2.68,.19),(0,3.00,.15),(0,3.29,.115)]
Rt=[(.164,.125),(.153,.156),(.124,.165),(.092,.152),(.066,.128),(.046,.104),(.030,.074),(.017,.043),(.004,.008)]
q,r=refine(Pt,Rt,18);tail=tube('alligator long vertically compressed muscular tail',q,r,92,.003)
# Raised paired tail keels converge distally. Relief is geometric, not purely a flat painted stripe.
import math
for v in tail.data.vertices:
 x,y,z=v.co;cz=np.interp(y,[p[1] for p in Pt],[p[2] for p in Pt]);width=np.interp(y,[p[1] for p in Pt],[r[0] for r in Rt]);top=np.clip((z-cz)/.09,0,1)
 xwant=width*.43*max(0,1-(y-1.0)/1.8)
 peak=math.exp(-((abs(x)-xwant)/max(.013,width*.28))**2)
 zig=.24+.76*max(0,math.sin((y-1.00)*math.tau/.17))**1.5
 v.co.z+=.055*top*peak*zig*max(0,min(1,(y-.91)/.22))*max(0,min(1,(3.27-y)/.4))
tail.data.update();extras.append((tail,0,'tail'))
body=join(flesh,aid+'_body_sculpt');act(body);bpy.ops.object.transform_apply(location=True,rotation=True,scale=True);body.data.remesh_voxel_size=.0055;bpy.ops.object.voxel_remesh();mod=body.modifiers.new('Natural sculpt polish','SMOOTH');mod.factor=.48;mod.iterations=6;bpy.ops.object.modifier_apply(modifier=mod.name)
# Dermal armor formed by individually raised osteoderm tiles on broad dorsal back; irregular
# polygon mesh-sculpt relief across body and neck, plus narrower facial mosaics.
count=len(body.data.vertices);co=np.empty(count*3,np.float32);norms=np.empty_like(co);body.data.vertices.foreach_get('co',co);body.data.vertices.foreach_get('normal',norms);P=co.reshape(-1,3);Nrm=norms.reshape(-1,3);x,y,z=P.T
def noise(P,scale,salt):
 Q=P/np.asarray(scale);G=np.floor(Q).astype(np.int64);f=Q-G;f=f*f*(3-2*f);o=np.zeros(len(P))
 for i in (0,1):
  for j in (0,1):
   for k in (0,1):
    H=G+[i,j,k];h=(H[:,0]*73856093)^(H[:,1]*19349663)^(H[:,2]*83492791)^salt;h=(h^(h>>13))*1274126177;h=h^(h>>16)
    o+=(f[:,0] if i else 1-f[:,0])*(f[:,1] if j else 1-f[:,1])*(f[:,2] if k else 1-f[:,2])*((h&0xffffffff)/4294967296.)
 return o-.5
# Rectangular ridge scutes, six longitudinal dorsal rows and ordered transverse scale rows.
u=(x+.012*np.sin(y*13))/.101;v=(y+.018*np.sin(x*15))/.148
du=np.abs(u-np.round(u));dv=np.abs(v-np.round(v))
plate=np.clip((.48-np.maximum(du,dv))/.16,0,1)
keel=np.exp(-(du/.145)**2)*np.clip((.45-dv)/.20,0,1)
dorsal=np.clip((z-.45)/.12,0,1)*np.clip((x+.325)/.06,0,1)*np.clip((.325-x)/.06,0,1)*np.clip((y+.91)/.19,0,1)*np.clip((.98-y)/.20,0,1)
face=np.clip((-y-1.04)/.25,0,1);n1=noise(P,(.031,.039,.028),5502601);n2=noise(P,(.015,.015,.014),5502602)
P+=Nrm*(dorsal*(.024*plate+.022*keel)+.006*n1+.003*n2)[:,None]
P[:,2]=np.maximum(.011,P[:,2]);body.data.vertices.foreach_set('co',P.reshape(-1));body.data.update()
parts=[(body,0,'body')]+extras
for sx in [-1,1]:
 v=Vector((sx*.274,-1.285,.570));normal=Vector((sx*.85,-.10,.35)).normalized()
 hit,loc,n,face=body.ray_cast(v+normal*.26,-normal,distance=.52);assert hit,sx
 rot=Vector((0,1,0)).rotation_difference(normal).to_euler()
 parts.append((ell('alligator dark orbital rim',loc+normal*.001,(.050,.008,.036),rot,40,26),2,'head'))
 parts.append((ell('alligator golden amber iris',loc+normal*.008,(.035,.006,.029),rot,38,24),3,'eye'))
 # Slit pupil upright atop golden iris; eye exterior only.
 parts.append((ell('alligator vertical pupil',loc+normal*.014,(.007,.004,.026),rot,30,22),2,'head'))
 parts.append((ell('alligator dark nostril',(sx*.094,-2.145,.449),(.028,.031,.006),seg=36,rings=22),2,'head'))
 # Visible short tapered interlocking teeth along jaw margins. The original sculpt has individual
 # enamel pieces; lower teeth follow jaw, upper teeth skull, at runtime select representative teeth.
 for j in range(13):
  yy=-1.40-j*.060;xx=np.interp(yy,[-2.20,-1.86,-1.50,-1.30],[.078,.200,.227,.246])
  zz=np.interp(yy,[-2.20,-1.86,-1.50,-1.30],[.356,.358,.380,.400])
  depth=.022+.014*(1 if j in (3,8) else .35)
  q,r=refine([(sx*xx,yy,zz+.009),(sx*(xx+.006),yy,zz-.012),(sx*(xx+.004),yy+.004,zz-depth)],[(.012,.012),(.009,.009),(.0015,.0015)],4)
  parts.append((tube('upper tooth '+str(j),q,r,12),3,'tooth_upper'))
  q,r=refine([(sx*(xx+.007),yy+.024,zz-.050),(sx*(xx+.013),yy+.023,zz-.026),(sx*(xx+.009),yy+.027,zz-.004)],[(.011,.011),(.008,.008),(.0015,.0015)],4)
  parts.append((tube('lower tooth '+str(j),q,r,12),3,'tooth_lower'))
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
  filament=False
  if region.startswith('tooth_') and (lod=='R1' or lod=='R0' and int(original.name.split()[-1].split('.')[0])%3!=0):continue
  if (filament and lod in ('R0','R1')) or (lod=='R1' and region not in ('body','tail','jaw')):continue
  o=original.copy();o.data=original.data.copy();scene.collection.objects.link(o);act(o)
  if lod!='MASTER' and not filament:
   mod=o.modifiers.new('Silhouette preserving LOD','DECIMATE');mod.ratio=max(.0008,ratio if region=='body' else ratio*3.0 if region in ('tail','jaw') else max(.2,ratio*5) if region.startswith('tooth_') else min(.85,ratio*5));bpy.ops.object.modifier_apply(modifier=mod.name)
  uv_atlas(o,tile);g=o.vertex_groups.new(name='_region_'+region);g.add(list(range(len(o.data.vertices))),1,'REPLACE');obs.append(o)
 mesh=join(obs,aid+'_'+lod);act(mesh);bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
 for v in mesh.data.vertices:v.co*=scale
 mesh.data.validate(verbose=False,clean_customdata=False);mesh.data.update()
 for c in list(mesh.users_collection):c.objects.unlink(mesh)
 col.objects.link(mesh);all_lods.append(mesh);mesh.hide_set(lod!='MASTER');mesh.hide_render=lod!='MASTER';mesh.data.calc_loop_triangles();print('LOD',lod,len(mesh.data.loop_triangles),len(mesh.data.vertices),flush=True)
for original,_,_ in parts:bpy.data.objects.remove(original,do_unlink=True)
bpy.ops.wm.save_as_mainfile(filepath=str(out/(title+'_working.blend')),compress=True)
print('SCULPT_SOURCE_READY',aid,flush=True)


