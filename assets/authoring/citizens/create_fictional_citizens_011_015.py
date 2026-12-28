"""Original authored procedural strategy-scale character models. Run with Blender 4.3.2:
blender -b -t 2 --python create_fictional_citizens_011_015.py -- /absolute/output/root
"""
import bpy, math, json, sys, hashlib, random
from pathlib import Path
from mathutils import Vector
from math import sin,cos,pi
ROOT=Path(sys.argv[sys.argv.index("--")+1])
SPEC={
11:('Frostbound',1.08,1.22,(.46,.34,.27),(.21,.29,.34),(.29,.23,.16),(.83,.79,.66)),
12:('Aerie',1.02,.91,(.55,.43,.34),(.26,.35,.31),(.35,.28,.17),(.77,.68,.47)),
13:('Noctari',.98,.94,(.35,.28,.35),(.19,.21,.29),(.16,.18,.25),(.48,.46,.36)),
14:('Verdant Mycari',1.00,1.04,(.38,.43,.30),(.30,.27,.19),(.38,.28,.19),(.61,.43,.27)),
15:('Astral Nomads',1.06,.96,(.48,.34,.26),(.27,.35,.39),(.21,.25,.28),(.67,.61,.45)),
}
def shade(c,fac=1): return tuple(max(.015,min(.95,v*fac)) for v in c)+(1.,)
def sha(p): return hashlib.sha256(p.read_bytes()).hexdigest()
def splitvec(x): return Vector(x)
class M:
 def __init__(self):self.v=[];self.f=[];self.colors=[];self.groups=[]
 def vert(self,p,c,g):self.v.append(tuple(p));self.colors.append(c);self.groups.append(g);return len(self.v)-1
 def face(self,*i):self.f.append(tuple(i))
 def ell(self,at,rad,col,bone,n=10,m=6,axis=None,facet=0):
  a=Vector(at); ax=Vector(axis or (0,0,1)).normalized();u=Vector((1,0,0));u=(u-ax*u.dot(ax)).normalized()
  if u.length<.1:u=Vector((0,1,0));u=(u-ax*u.dot(ax)).normalized()
  v=ax.cross(u)
  bot=self.vert(a-ax*rad[2],col,bone); rows=[]
  for j in range(1,m):
   t=-pi/2+pi*j/m;row=[]
   for i in range(n):
    h=2*pi*i/n; color=tuple(max(.01,min(.99,c*(1+facet*cos(h*2)+.035*sin(t)))) for c in col[:3])+(1,)
    row.append(self.vert(a+u*(rad[0]*cos(t)*cos(h))+v*(rad[1]*cos(t)*sin(h))+ax*(rad[2]*sin(t)),color,bone))
   rows.append(row)
  top=self.vert(a+ax*rad[2],col,bone)
  for k in range(n):self.face(bot,rows[0][(k+1)%n],rows[0][k]);self.face(top,rows[-1][k],rows[-1][(k+1)%n])
  for j in range(len(rows)-1):
   for k in range(n):self.face(rows[j][k],rows[j][(k+1)%n],rows[j+1][(k+1)%n],rows[j+1][k])
 def tube(self,points,rads,col,bone,n=8,alt=0):
  axis=(Vector(points[-1])-Vector(points[0])).normalized();u=Vector((1,0,0));u=(u-axis*u.dot(axis)).normalized()
  if u.length<.1:u=Vector((0,1,0));u=(u-axis*u.dot(axis)).normalized()
  v=axis.cross(u);rows=[]
  for j,(p,rad) in enumerate(zip(points,rads)):
   p=Vector(p);r=rad if isinstance(rad,tuple) else (rad,rad)
   rows.append([self.vert(p+u*r[0]*cos(2*pi*i/n)+v*r[1]*sin(2*pi*i/n),tuple(max(.01,min(.99,c*(1+alt*(1 if i%2 else -1)))) for c in col[:3])+(1,),bone) for i in range(n)])
  self.face(*reversed(rows[0]));self.face(*rows[-1])
  for j in range(len(rows)-1):
   for k in range(n):self.face(rows[j][k],rows[j][(k+1)%n],rows[j+1][(k+1)%n],rows[j+1][k])
 def blade(self,start,end,width,col,bone,arch=.025):
  p=Vector(start);q=Vector(end);d=q-p;u=Vector((0,1,0));u=(u-d.normalized()*u.dot(d.normalized())).normalized()
  if u.length<.1:u=Vector((1,0,0))
  v=d.normalized().cross(u);pts=[p,p+d*.35+v*width,p+d*.72+v*width*.65,q,p+d*.72-v*width*.65,p+d*.35-v*width,p+d*.5+u*arch,p+d*.5-u*arch*.4]
  ids=[self.vert(x,col if j not in (6,7) else tuple(min(.99,z*1.14) for z in col[:3])+(1,),bone) for j,x in enumerate(pts)]
  for j in range(6): self.face(ids[j],ids[(j+1)%6],ids[6]);self.face(ids[(j+1)%6],ids[j],ids[7])
 def mesh(self,name,mat):
  me=bpy.data.meshes.new(name);me.from_pydata(self.v,[],self.f);me.validate(verbose=False);me.update();me.materials.append(mat)
  colors=me.color_attributes.new(name='Appearance',type='BYTE_COLOR',domain='POINT')
  for i,c in enumerate(self.colors):colors.data[i].color=c
  me.color_attributes.active_color=colors
  for p in me.polygons:p.use_smooth=True
  ob=bpy.data.objects.new(name,me);bpy.context.collection.objects.link(ob)
  return ob
def material():
 mat=bpy.data.materials.new('CitizenSharedVertexPalette');mat.use_nodes=True
 nodes=mat.node_tree.nodes; bs=nodes.get('Principled BSDF');bs.inputs['Roughness'].default_value=.78
 vc=nodes.new('ShaderNodeVertexColor');vc.layer_name='Appearance';mat.node_tree.links.new(vc.outputs['Color'],bs.inputs['Base Color'])
 return mat
def body(sp,stage,sex,var,lod,mat,id):
 name,ratio,frame,skin0,cloth0,boot0,accent0=SPEC[sp];child=stage=='child';female=sex=='female'
 # Child size changes head/body ratios and limb lengths; no adult sex markers on children.
 h=(1.73 if child else 1.73)*ratio*(.96 if female and not child else 1)*(1.04 if var==2 else .98)
 if child:h*=.65*(.975 if female else 1.025) # independent child appearance height sample, not sex-specific biology
 f=frame*(1.03 if var==2 else .94)*(1 if child else (.91 if female else 1.04))
 z=lambda x:x*h
 w=lambda x:x*h*f
 rng=random.Random(sp*1000+(100 if child else 0)+(10 if female else 0)+var)
 skin=shade(skin0,.83 if var==1 else 1.13);cloth=shade(cloth0,.86 if var==1 else 1.17);boot=shade(boot0);accent=shade(accent0,.94 if var==1 else .81)
 light=shade(skin0,1.18);dark=shade(skin0,.58);hair=shade((.14,.105,.095) if var==1 else (.34,.24,.15))
 n=10 if lod==0 else 5;m=5 if lod==0 else 3;ln=8 if lod==0 else 5
 headz=.88 if child else .905; headrx=.088 if child else .075; headrz=.111 if child else .092
 shoulder=.735 if child else .77; hip=.435 if child else .48; knee=.23 if child else .26; elbow=.56 if child else .575
 arm_x=.19 if child else .21; shoulder_x=.128 if child else .145; hand_x=.245 if child else .252
 feet=.052 if sp==12 else (.082 if sp==11 else .057); torsoW=.12 if child else (.128 if female else .14)
 if sp==15: torsoW*=1.04
 bones={}
 def b(name,a,b,parent=None):bones[name]=(a,b,parent)
 b('root',(0,0,0),(0,0,z(.1)));b('pelvis',(0,0,z(hip)),(0,0,z(hip+.08)),'root');b('spine',(0,0,z(hip+.08)),(0,0,z(.65)),'pelvis');b('chest',(0,0,z(.65)),(0,0,z(shoulder)),'spine');b('neck',(0,0,z(shoulder)),(0,0,z(headz-headrz*.75)),'chest');b('head',(0,0,z(headz-headrz*.75)),(0,0,z(headz+headrz)),'neck')
 M0=M()
 # Clothing volumes, actual tapered ring contour with waist and shoulders, neutral torso.
 M0.tube([(0,0,z(hip+.053)),(0,0,z(hip+.10)),(0,0,z(.65)),(0,0,z(shoulder)),(0,0,z(shoulder+.025))],[(w(torsoW*.88),z(.074)),(w(torsoW*.85),z(.075)),(w(torsoW*.90),z(.089)),(w(torsoW),z(.08)),(w(.065),z(.052))],cloth,'spine',n,.055)
 # explicit belt and tunic skirt (fully covering body)
 M0.tube([(0,0,z(hip+.03)),(0,0,z(hip+.065))],[(w(torsoW*.91),z(.086))]*2,boot,'pelvis',ln)
 M0.tube([(0,0,z(hip-.075)),(0,0,z(hip-.034)),(0,0,z(hip+.035))],[(w(torsoW*1.03),z(.082)),(w(torsoW*.99),z(.084)),(w(torsoW*.89),z(.080))],shade(cloth0,.77 if var==1 else 1.04),'pelvis',n,.06)
 M0.ell((0,0,z(shoulder+.045)),(z(.043),z(.043),z(.06)),skin,'neck',ln,m)
 # head face front = -Y
 M0.ell((0,0,z(headz)),(w(headrx),z(.069 if child else .065),z(headrz)),skin,'head',n,m+1)
 M0.ell((0,-z(.041),z(headz-.043)),(w(headrx*.71),z(.038),z(.046)),skin,'head',ln,m)
 # nose, brow and eye sockets; lower detail omit fine bits
 M0.ell((0,-z(.068),z(headz-.005)),(z(.013 if var==1 else .010),z(.018),z(.023)),light,'head',6,3)
 ey=.017 if sp==13 else .010;eyeX=.032 if sp==13 else .028
 for side in [-1,1]:
  x=side*w(eyeX)
  M0.ell((x,-z(.060),z(headz+.022)),(z(ey*1.15),z(.0125),z(ey)),dark,'head',6,3)
  M0.ell((x,-z(.071),z(headz+.022)),(z(ey*.72),z(.006),z(ey*.72)),shade((.17,.13,.09) if sp!=13 else (.44,.40,.18)),'head',6,3)
  if lod==0:
   M0.ell((x,-z(.077),z(headz+.022)),(z(.0035),z(.002),z(.004)),shade((.05,.035,.025)),'head',5,3)
  M0.ell((side*w(headrx*.96),0,z(headz-.006)),(z(.02),z(.016),z(.032)),skin,'head',6,3)
 if lod==0:
  M0.tube([(-z(.017),-z(.071),z(headz-.047)),(z(.017),-z(.071),z(headz-.047))],[z(.004)]*2,dark,'head',5)
 # hair/cap: distinct silhouettes (close crop vs swept variants; entirely original)
 if sp not in (12,15):
  M0.ell((0,z(.016),z(headz+.045)),(w(headrx*1.01),z(.068),z(headrz*.65)),hair,'head',n,m)
  if var==2:M0.ell((w(.025),z(.02),z(headz+.10)),(w(.054),z(.048),z(.025)),hair,'head',ln,3)
 # limbs with shaped tapered clothing; shoulders and shoes readable
 for side,suf in [(-1,'L'),(1,'R')]:
  sx=side*w(shoulder_x);ex=side*w(arm_x);hx=side*w(hand_x)
  pelvisx=side*w(.062);kneex=side*w(.068);anklex=side*w(.071)
  sh=(sx,0,z(shoulder-.024));el=(ex,0,z(elbow));wr=(hx,0,z(elbow-.14))
  b('upper_arm.'+suf,sh,el,'chest');b('forearm.'+suf,el,wr,'upper_arm.'+suf);b('hand.'+suf,wr,(hx,0,z(elbow-.185)),'forearm.'+suf)
  hp=(pelvisx,0,z(hip));kn=(kneex,0,z(knee));an=(anklex,0,z(.075))
  b('thigh.'+suf,hp,kn,'pelvis');b('shin.'+suf,kn,an,'thigh.'+suf);b('foot.'+suf,an,(anklex,-z(.065),z(.035)),'shin.'+suf)
  armr=w(.041 if sp!=11 else .052);legr=w(.053 if sp!=11 else .065)
  M0.tube([tuple(Vector(sh)+Vector(((-side)*w(.014),0,z(.013)))),tuple((Vector(sh)+Vector(el))*.5),el],[armr*1.12,armr,armr*.78],cloth,'upper_arm.'+suf,ln)
  M0.tube([el,tuple((Vector(el)+Vector(wr))*.5),wr],[armr*.8,armr*.84,armr*.58],cloth,'forearm.'+suf,ln)
  M0.ell((hx,0,z(elbow-.166)),(z(.026),z(.018),z(.042)),skin if sp!=15 else boot,'hand.'+suf,ln,m)
  M0.tube([hp,tuple((Vector(hp)+Vector(kn))*.5),kn],[legr,legr*.95,legr*.76],shade(cloth0,.52 if var==1 else .70),'thigh.'+suf,ln)
  M0.tube([kn,tuple((Vector(kn)+Vector(an))*.5),an],[legr*.82,legr*.8,legr*.61],shade(cloth0,.53 if var==1 else .73),'shin.'+suf,ln)
  M0.tube([(anklex,-z(.021),z(.005)),(anklex,-z(.028),z(.023)),(anklex,-z(.005),z(.079))],[(w(feet),z(.086 if sp==11 else .067)),(w(feet*.98),z(.08 if sp==11 else .064)),(w(feet*.64),z(.043))],shade(boot0,.62),'foot.'+suf,ln,.06)
  if sp==11:
   M0.tube([(anklex,0,z(.075)),(anklex,0,z(.112))],[(w(.065),z(.05))]*2,accent,'shin.'+suf,ln,.1)
  if sp==12:
   # feathered forelimb with primary feathers attached to forearm rig; small child plumes
   count=(5 if lod==0 else 3);length=(.16 if child else .25)*(1 if var==1 else 1.14)
   for j in range(count):
    p=Vector(el).lerp(Vector(wr),(j+.15)/count);q=p+Vector((side*z(length*(1-j*.055)),z(.04),-z(.08+j*.012)))
    M0.blade(p,q,z(.021),shade(accent0,.63+j*.08),'forearm.'+suf)
   if lod==0:
    for j in range(3):
     p=Vector(sh).lerp(Vector(el),(j+.2)/3);q=p+Vector((side*z(.12 if child else .17),z(.015),-z(.05)))
     M0.blade(p,q,z(.027),cloth,'upper_arm.'+suf)
  if sp==13 and lod==0:
   # irregular cheek pattern read as pigmentation (not biological inference).
   for j in range(2):
    M0.ell((side*w(.049),-z(.057-j*.005),z(headz-.018-j*.014)),(z(.007),z(.004),z(.009)),accent,'head',5,3)
  if sp==14:
   # asymmetrical benign fungal-inspired mantle, not reproductive structures
   ct=2 if lod==0 else 1
   for j in range(ct):
    cx=side*w(.09+j*.036);cy=z(.015+j*.018);cz=z(shoulder+.012+j*.02)
    col=shade(accent0,.8+j*.16 if (side==1)^(var==2) else 1.03-j*.12)
    M0.ell((cx,cy,cz),(w(.045+j*.006),z(.038),z(.018)),col,'chest',6,3)
    if lod==0:M0.tube([(cx,cy,cz-z(.028)),(cx,cy,cz)],[z(.008),z(.012)],boot,'chest',5)
  if sp==15:
   # layered practical suit pads (one exterior material palette)
   M0.ell((sx,0,z(shoulder-.028)),(w(.06),z(.059),z(.046)),accent,'upper_arm.'+suf,ln,3)
   M0.ell((kneex,-z(.035),z(knee)),(w(.04),z(.025),z(.04)),accent,'shin.'+suf,ln,3)
 # species-specific main silhouette
 if sp==11:
  M0.tube([(0,0,z(shoulder-.06)),(0,0,z(shoulder+.04)),(0,0,z(shoulder+.056))],[(w(.152),z(.10)),(w(.113),z(.073)),(w(.07),z(.06))],accent,'chest',n,.13)
  # turnback hood across back, face remains exposed
  M0.ell((0,z(.034),z(headz+.03)),(w(.101),z(.07),z(.115)),cloth,'head',ln,m)
  if var==2:M0.ell((0,z(.086),z(.60)),(w(.13),z(.035),z(.13)),shade(cloth0,.70),'spine',ln,3)
 if sp==12:
  for j in range(3 if lod==0 else 2):
   p=(w((j-1)*.028),z(.02),z(headz+.07));q=(w((j-1)*.038),z(.055+j*.014),z(headz+.14-(j%2)*.025))
   M0.blade(p,q,z(.022),accent if var==1 else cloth,'head')
 if sp==13:
  # shielding hood edges beside eyes, broad patterned skull; variant drooping vs close rim
  M0.ell((0,z(.03),z(headz+.02)),(w(.09),z(.07),z(.108)),cloth,'head',ln,m)
  M0.tube([(0,0,z(shoulder-.07)),(0,0,z(shoulder+.03))],[(w(.14),z(.085)),(w(.062),z(.05))],boot,'chest',ln)
  if var==2:M0.ell((0,z(.065),z(.59)),(w(.128),z(.036),z(.14)),cloth,'spine',ln,3)
 if sp==14:
  # foliage/fungus-inspired asymmetric crown; decorative symbiosis
  for j in range(3 if lod==0 else 2):
   cx=w((j-1)*.045);cz=z(headz+.08+(j%2)*.025)
   M0.ell((cx,z(.016),cz),(w(.041),z(.038),z(.021)),shade(accent0,.80+j*.12),'head',6,3)
  if var==2:M0.ell((0,z(.055),z(.61)),(w(.055),z(.04),z(.11)),boot,'spine',ln,3)
 if sp==15:
  M0.ell((0,z(.034),z(headz+.018)),(w(.096),z(.083),z(.108)),boot,'head',ln,m)
  M0.tube([(0,0,z(shoulder+.008)),(0,0,z(shoulder+.04))],[(w(.084),z(.067))]*2,accent,'neck',n)
  M0.ell((0,z(.086),z(.661)),(w(.075 if var==1 else .095),z(.047),z(.105)),boot,'chest',ln,3)
  if lod==0:M0.ell((0,-z(.087),z(.675)),(w(.037),z(.012),z(.036)),accent,'chest',ln,3)
 # Output. Rig transforms local origin; feet ground; no hidden unclothed meshes.
 ob=M0.mesh(id+'__R'+str(lod)+'__mesh',mat)
 ob['asset_id']=id;ob['lod']=lod;ob['species_id']=f'SPC-{sp:06d}';ob['life_stage']=stage;ob['sex']=sex;ob['variant']=var
 ob.data.calc_loop_triangles();tri=len(ob.data.loop_triangles)
 if lod==0:
  ar=bpy.data.armatures.new(id+'__skeleton');rig=bpy.data.objects.new(id,ar);bpy.context.collection.objects.link(rig)
  bpy.ops.object.select_all(action='DESELECT');rig.select_set(True);bpy.context.view_layer.objects.active=rig
  bpy.ops.object.mode_set(mode='EDIT')
  for key,(a,c,p) in bones.items():
   bn=ar.edit_bones.new(key);bn.head=a;bn.tail=c
   if p:bn.parent=ar.edit_bones[p]
  bpy.ops.object.mode_set(mode='OBJECT')
  for bn in bones:ob.vertex_groups.new(name=bn)
  for i,g in enumerate(M0.groups):ob.vertex_groups[g].add([i],1,'REPLACE')
  ob.parent=rig;mod=ob.modifiers.new('Skin','ARMATURE');mod.object=rig;rig['asset_id']=id;rig['lod']=0
  # short looping idle and walk, separate NLA tracks. Each clip genuinely changes joints.
  rig.animation_data_create()
  for actionname,walk in [('idle',False),('walk',True)]:
   action=bpy.data.actions.new(id+'__'+actionname);rig.animation_data.action=action
   for fno in [1,7,13,19,25]:
    phase=(fno-1)*2*pi/24;sw=sin(phase)
    for k,pb in rig.pose.bones.items():
     pb.rotation_mode='XYZ';r=(0,0,0)
     if walk:
      side=1 if k.endswith('.L') else -1
      if k.startswith('thigh'):r=(side*.36*sw,0,0)
      elif k.startswith('shin'):r=(max(0,-side*sw)*.35,0,0)
      elif k.startswith('upper_arm'):r=(-side*.25*sw,0,0)
      elif k.startswith('forearm'):r=(side*.08*sw,0,0)
      elif k=='spine':r=(.025*cos(phase*2),0,.035*sw)
     elif k=='chest':r=(.022*sin(phase),0,0)
     elif k=='head':r=(.015*cos(phase),.04*sin(phase),0)
     pb.rotation_euler=r;pb.keyframe_insert(data_path='rotation_euler',frame=fno,group=k)
   rig.animation_data.action=None;track=rig.animation_data.nla_tracks.new();track.name=id+'__'+actionname;track.strips.new(actionname,1,action);track.mute=False
  bpy.context.scene.frame_set(1)
  return rig,ob,tri
 else:
  ob.name=id+'__R1';return ob,ob,tri
def reset():
 bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
 for data in list(bpy.data.meshes):
  if not data.users:bpy.data.meshes.remove(data)
 for data in list(bpy.data.armatures):
  if not data.users:bpy.data.armatures.remove(data)
 for data in list(bpy.data.materials):
  if not data.users:bpy.data.materials.remove(data)
 for data in list(bpy.data.actions):
  if not data.users:bpy.data.actions.remove(data)
def main():
 rows=[]
 for sp in SPEC:
  reset();mat=material();objects=[];roots=[];sp_rows=[]
  for stage in ('adult','child'):
   for sex in ('male','female'):
    for var in (1,2):
     id=f'CIT-SPC-{sp:06d}-{stage}-{sex}-{var:02d}';r0,m0,t0=body(sp,stage,sex,var,0,mat,id)
     r1,m1,t1=body(sp,stage,sex,var,1,mat,id)
     # mechanically simplified R1 static mesh; capped 500 tri by decimator if needed
     if t1>500:
      bpy.ops.object.select_all(action='DESELECT');r1.select_set(True);bpy.context.view_layer.objects.active=r1
      mod=r1.modifiers.new('R1 budget','DECIMATE');mod.ratio=475/t1;bpy.ops.object.modifier_apply(modifier=mod.name);r1.data.validate(verbose=False);r1.data.calc_loop_triangles();t1=len(r1.data.loop_triangles)
     if t0>1500:
      bpy.ops.object.select_all(action='DESELECT');m0.select_set(True);bpy.context.view_layer.objects.active=m0
      mod=m0.modifiers.new('R0 budget','DECIMATE');mod.ratio=1440/t0;bpy.ops.object.modifier_move_up(modifier=mod.name);bpy.ops.object.modifier_apply(modifier=mod.name);m0.data.validate(verbose=False);m0.data.calc_loop_triangles();t0=len(m0.data.loop_triangles)
     assert t0<=1500,(id,t0);assert t1<=500,(id,t1)
     h=max(v.co.z for v in m0.data.vertices);geometry=hashlib.sha256(str([(round(v.co.x,5),round(v.co.y,5),round(v.co.z,5)) for v in m0.data.vertices]).encode()).hexdigest()
     row={'id':id,'species_id':f'SPC-{sp:06d}','species':SPEC[sp][0],'stage':stage,'sex':sex,'variant':var,'r0_node':r0.name,'r1_node':r1.name,'r0_mesh':m0.name,'r0_triangles':t0,'r1_triangles':t1,'materials':1,'bones':len(r0.data.bones),'animations':['idle','walk'],'clip_names':[id+'__idle',id+'__walk'],'material_names':['CitizenSharedVertexPalette'],'variation_tags':['close-wrapped' if var==1 else 'layered-outwear', ('insulated-cowl' if sp==11 else 'feather-crest' if sp==12 else 'light-shield' if sp==13 else 'symbiotic-mantle' if sp==14 else 'travel-padded')],'height_m':round(h,3),'geometry_sha256':geometry}
     sp_rows.append(row);objects.extend([r0,m0,r1]);roots.append((r0,r1))
  path=ROOT/'assets/runtime/citizens'/f'SPC-{sp:06d}_citizens.glb'
  bpy.ops.object.select_all(action='DESELECT')
  for o in objects:o.select_set(True)
  bpy.ops.export_scene.gltf(filepath=str(path),export_format='GLB',use_selection=True,export_animation_mode='NLA_TRACKS',export_animations=True,export_extras=True,export_materials='EXPORT',export_yup=True)
  # source arranged in readable grid, exact runtime model geometry and animated armatures, LOD1 hidden in source view
  for i,(r0,r1) in enumerate(roots):
   r0.location=((i%4-1.5)*1.12,0,-(i//4)*2.1);r1.location=r0.location;r1.hide_set(True);r1.hide_render=True
  for o in bpy.context.scene.objects:
   if o.type=='MESH':o.select_set(False)
  bpy.context.scene.frame_set(1)
  blend=ROOT/'assets/blender/citizens'/f'SPC-{sp:06d}_citizens.blend';bpy.context.preferences.filepaths.save_version=0;bpy.ops.wm.save_as_mainfile(filepath=str(blend),compress=True)
  for row in sp_rows:row.update({'runtime_path':str(path.relative_to(ROOT)),'source_path':str(blend.relative_to(ROOT)),'runtime_sha256':sha(path),'source_sha256':sha(blend)})
  rows.extend(sp_rows)
  print('CITIZEN_PACK',sp,len(sp_rows),min(r['r0_triangles'] for r in sp_rows),max(r['r0_triangles'] for r in sp_rows),path.stat().st_size,flush=True)
 manifest=ROOT/'docs/assets/citizen_fictional_011_015_manifest.json';manifest.write_text(json.dumps({'schema':1,'asset_category':'character_visual_archetypes','stage_scope':['adult','child'],'species_ids':[f'SPC-{s:06d}' for s in SPEC],'models':rows},indent=2)+'\n')
 print('CITIZEN_GENERATOR_OK',len(rows),len({r['geometry_sha256'] for r in rows}))
if __name__=='__main__':main()
