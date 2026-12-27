"""OriginFall real adult marine anatomy improvement.
Original private authored rig bases and ID names are preserved; all new exterior
geometry/texture authored here. Mobile and optional HQ remain separate files.
"""
import bpy,bmesh,math,sys,json,hashlib
from pathlib import Path
from mathutils import Vector
import numpy as np
from math import sin,cos,pi,sqrt
ROOT=Path(__file__).resolve().parent
SRC=Path(sys.argv[sys.argv.index('--')+1]).resolve()
bpy.ops.wm.open_mainfile(filepath=str(SRC))
scene=bpy.context.scene;scene.unit_settings.system='METRIC'
# x anterior, y transverse, z dorsal; dimensions in adult body length units.
# Body profiles are explicit per species, (axial x, center z, vertical semi-axis, lateral semi-axis).
SPECS=[
("FAU-000037","Komodo dragon","komodo",1.55,[(-.42,.17,.033,.039),(-.31,.208,.097,.099),(-.14,.232,.140,.151),(.04,.238,.140,.168),(.22,.213,.104,.121),(.40,.192,.079,.084),(.53,.181,.059,.068),(.66,.168,.037,.052),(.70,.166,.008,.021)],(.19,.20,.13),(.39,.35,.23),.68),
("FAU-000038","Python","python",1.10,[],(.36,.26,.12),(.14,.095,.042),.61),
("FAU-000039","Cobra","cobra",.78,[],(.24,.20,.10),(.47,.38,.20),.59),
("FAU-000041","Tortoise","tortoise",.48,[(-.37,.153,.016,.027),(-.28,.185,.109,.137),(-.135,.222,.178,.225),(.04,.235,.185,.239),(.18,.205,.133,.189),(.29,.171,.062,.101),(.35,.155,.009,.025)],(.23,.19,.095),(.50,.38,.19),.76),
("FAU-000042","Frog","frog",.12,[(-.30,.174,.018,.032),(-.23,.213,.112,.131),(-.10,.225,.178,.209),(.07,.222,.166,.215),(.19,.216,.133,.194),(.30,.195,.076,.128),(.35,.187,.019,.079),(.37,.185,.008,.040)],(.17,.30,.085),(.44,.48,.20),.59),
("FAU-000043","Salamander","salamander",.20,[(-.39,.131,.019,.019),(-.29,.151,.048,.056),(-.10,.167,.080,.085),(.08,.173,.091,.101),(.24,.164,.070,.086),(.35,.153,.042,.061),(.40,.149,.010,.023)],(.065,.070,.044),(.69,.38,.045),.65),
("FAU-000044","Hedgehog","hedgehog",.25,[(-.36,.16,.022,.025),(-.28,.225,.131,.14),(-.12,.244,.196,.209),(.05,.240,.178,.188),(.19,.185,.099,.115),(.31,.153,.054,.062),(.40,.132,.022,.029),(.42,.130,.006,.011)],(.23,.16,.085),(.48,.37,.24),.83),
("FAU-000045","Porcupine","porcupine",.66,[(-.44,.19,.026,.032),(-.34,.247,.144,.158),(-.18,.278,.210,.231),(.03,.277,.201,.215),(.20,.226,.133,.139),(.31,.182,.080,.094),(.44,.164,.033,.039),(.47,.160,.006,.014)],(.145,.122,.09),(.47,.41,.31),.83),
("FAU-000046","Mole","mole",.16,[(-.32,.140,.012,.017),(-.24,.171,.079,.087),(-.10,.179,.118,.121),(.08,.177,.104,.118),(.23,.149,.062,.080),(.36,.133,.036,.041),(.43,.128,.009,.013)],(.085,.081,.074),(.25,.20,.16),.87),
("FAU-000047","Squirrel","squirrel",.28,[(-.31,.223,.025,.031),(-.22,.247,.113,.126),(-.03,.263,.143,.151),(.13,.259,.124,.110),(.22,.312,.099,.091),(.29,.341,.106,.106),(.40,.319,.060,.069),(.465,.296,.020,.026),(.48,.293,.006,.011)],(.38,.17,.058),(.72,.50,.31),.85),
("FAU-000048","Rat","rat",.25,[(-.36,.165,.02,.025),(-.25,.201,.111,.136),(-.10,.206,.137,.151),(.09,.190,.112,.124),(.24,.172,.085,.094),(.36,.145,.051,.059),(.45,.130,.019,.028),(.47,.127,.006,.013)],(.23,.20,.15),(.48,.40,.30),.83),
("FAU-000050","Bat","bat",.26,[(-.22,.14,.013,.018),(-.14,.163,.062,.073),(.01,.173,.094,.104),(.16,.195,.071,.078),(.24,.201,.063,.063),(.30,.194,.029,.035),(.32,.190,.007,.013)],(.15,.108,.066),(.31,.22,.14),.69),
("FAU-000052","Ant","ant",.009,[],(.10,.047,.022),(.27,.123,.050),.53),
("FAU-000053","Termite","termite",.0065,[],(.52,.42,.25),(.69,.57,.36),.64),
("FAU-000055","Dragonfly","dragonfly",.075,[],(.09,.22,.15),(.32,.46,.26),.49),
("FAU-000056","Earthworm","worm",.14,[],(.35,.16,.13),(.59,.31,.23),.66),
]
# Keep exact historical armature object and bind matrices; no new skeleton ID.
rigs={x.name.split('_')[0]:x for x in bpy.data.objects if x.type=='ARMATURE'}
assert set(rigs)=={s[0] for s in SPECS}
bind_before={a:{b.name:[list(x) for x in b.matrix_local] for b in rig.data.bones} for a,rig in rigs.items()}
existing_actions={a:[tr.name for tr in rig.animation_data.nla_tracks] for a,rig in rigs.items()}
for o in list(bpy.data.objects):
 if o.type=='MESH' and o.name.split('_')[0] in rigs:bpy.data.objects.remove(o,do_unlink=True)
for o in list(bpy.data.objects):
 if o.type in ('LIGHT','CAMERA'):bpy.data.objects.remove(o,do_unlink=True)
# Remove orphan previous mesh and material data to keep source compact.
for collection in (bpy.data.meshes,bpy.data.materials,bpy.data.images):
 for obj in list(collection):
  if obj.users==0:collection.remove(obj)
# 4x3 tiles in one shared material atlas. R0/R1/R2 use 1024x1024 texture,
# HQ/master use 2048x2048 (optional). Fine skin relief, pigment boundaries.
TILES=4
def clamp(x):return np.clip(x,0,1)
def smooth(a,b,x):
 t=clamp((x-a)/(b-a));return t*t*(3-2*t)
def mix(a,b,t):
 a=np.asarray(a,dtype=np.float32);b=np.asarray(b,dtype=np.float32);t=np.asarray(t,dtype=np.float32)
 return a*(1-t[...,None])+b*t[...,None]
def atlas_arrays(n):
 tile=n//4;rgb=np.ones((n,n,4),np.float32);norm=np.zeros_like(rgb);norm[:]=(.5,.5,1,1)
 U,V=np.meshgrid(np.linspace(0,1,tile,dtype=np.float32),np.linspace(0,1,tile,dtype=np.float32))
 for j,(aid,name,kind,S,P,dark,light,rough) in enumerate(SPECS):
  u=clamp(U/.76);x=u*1.06-.52;th=V*2*pi;dorsal=np.sin(th)
  col=mix(dark,light,smooth(-.12,-.78,dorsal))
  grain=.010*np.sin(U*2*pi*103+1.2*np.sin(V*2*pi*67))+.007*np.cos(U*2*pi*91-V*2*pi*78)
  rept=kind in ('komodo','python','cobra','tortoise')
  fur=kind in ('hedgehog','porcupine','mole','squirrel','rat','bat')
  if rept:
   X=u*(38 if kind!='tortoise' else 17);Y=V*(43 if kind!='tortoise' else 18)
   xx=(X+.5*(np.floor(Y)%2))%1-.5;yy=Y%1-.5
   edge=np.maximum(np.abs(xx),np.maximum(np.abs(yy)*.90,np.abs(xx*.56+yy*.60)))
   scale=smooth(.33,.49,edge);grain-=.016*scale
   if kind=='python':
    # Irregular brown blotches on ochre python body.
    blot=np.sin(u*2*pi*9+2*sin(1)) # add warped oval field below
    pattern=np.cos(u*2*pi*11+2*np.sin(V*2*pi*4))*np.cos(V*2*pi*5+1.5*np.sin(u*2*pi*7))
    col=mix(col,(.11,.075,.036),smooth(.05,.22,pattern)*.87)
    col=mix(col,(.46,.32,.14),smooth(.39,.72,pattern)*.30)
   if kind=='cobra':
    # Subtle dorsal scales; lighter hood mark region is added geometrically/texture.
    col=mix(col,(.31,.28,.17),.10+.12*np.sin(u*40+2*np.sin(V*18))**2)
   if kind=='tortoise':
    sx=u*7.;sy=V*7;dx=(sx+.5*(np.floor(sy)%2))%1-.5;dy=sy%1-.5
    e=np.maximum(abs(dx),np.maximum(abs(dy)*.86,abs(dx*.56+dy*.58)))
    seam=smooth(.30,.49,e)*smooth(-.15,.50,dorsal)
    col=mix(col,(.067,.051,.027),seam*.72);grain-=.024*seam
  if fur:
   # Fine directional natural guardhair, not woolly volume.
   hair=.009*np.sin(U*2*pi*116+np.sin(V*2*pi*8)*.6)+.006*np.sin(U*2*pi*89+V*2*pi*13)
   grain+=hair
   mott=.5+.5*np.sin(u*2*pi*12+2*np.sin(V*2*pi*8))*np.cos(V*2*pi*16)
   col=mix(col,light,mott*.12)
   if kind=='mole':col=mix(col,(.075,.069,.064),.50)
  if kind=='frog':
   dots=(np.cos(u*2*pi*15+3*np.sin(V*2*pi*5))*np.cos(V*2*pi*16)>.45)
   col=mix(col,(.09,.16,.050),dots*.44*smooth(-.18,.65,dorsal))
  if kind=='salamander':
   spots=np.cos(u*2*pi*13+3*np.sin(V*2*pi*5))*np.cos(V*2*pi*8)
   col=mix(dark,light,smooth(.26,.45,spots)*smooth(-.38,.33,dorsal))
  if kind=='worm':
   ring=np.exp(-((np.sin(u*2*pi*47))/.16)**2);grain-=.021*ring
   col=mix(col,(.63,.30,.23),smooth(.52,.56,u)*smooth(.64,.60,u))
  if kind in ('ant','termite','dragonfly'):
   col=mix(col,light,.14+.16*np.sin(u*2*pi*8)**2)
   if kind=='dragonfly':col=mix(col,(.032,.14,.092),.36*np.sin(u*2*pi*12)**2)
  col=np.clip(col+grain[...,None],.003,.95)
  # Accent area for claws, quills, bare ears/tails, wing membranes.
  fin=(U>=.78)&(U<.91);accent=mix(np.asarray(light)*.85,np.asarray(dark)*.80,smooth(.35,.70,V))
  if kind in ('hedgehog','porcupine'):
   accent=mix((.61,.53,.36),(.11,.09,.063),smooth(.15,.55,(U-.78)/.13))
  if kind in ('rat','mole'):accent=mix((.42,.27,.19),(.22,.14,.11),smooth(.2,.75,V))
  if kind=='bat':accent=mix((.22,.145,.093),(.085,.057,.037),smooth(.15,.73,V))
  if kind=='dragonfly':accent=mix((.61,.66,.60),(.27,.36,.30),.30)
  col=np.where(fin[...,None],accent,col)
  col=np.where((U>=.92)[...,None],np.asarray((.014,.011,.008)),col)
  col=np.where(((U>=.95)&(V>.5))[...,None],np.asarray((.15,.10,.042)),col)
  gy,gx=np.gradient(grain);nv=np.stack((-gx*2.8,-gy*2.8,np.ones_like(gx)),axis=-1);nv/=np.linalg.norm(nv,axis=-1,keepdims=True)
  row,co=divmod(j,4);rgb[row*tile:(row+1)*tile,co*tile:(co+1)*tile,:3]=col;norm[row*tile:(row+1)*tile,co*tile:(co+1)*tile,:3]=nv*.5+.5
 return rgb,norm
def image(name,data,color):
 n=data.shape[0];im=bpy.data.images.new(name,width=n,height=n,alpha=True);im.colorspace_settings.name=color
 im.pixels.foreach_set(data.reshape(-1));im.pack();return im
def material(name,n):
 rgb,norm=atlas_arrays(n);color=image(name+'_albedo',rgb,'sRGB');normal=image(name+'_normal',norm,'Non-Color')
 m=bpy.data.materials.new(name);m.use_nodes=True;nd=m.node_tree.nodes;lk=m.node_tree.links;bs=nd.get('Principled BSDF')
 bs.inputs['Roughness'].default_value=.49;bs.inputs['Specular IOR Level'].default_value=.36
 t=nd.new('ShaderNodeTexImage');t.image=color;lk.new(t.outputs['Color'],bs.inputs['Base Color'])
 t=nd.new('ShaderNodeTexImage');t.image=normal;nm=nd.new('ShaderNodeNormalMap');nm.inputs['Strength'].default_value=.22;lk.new(t.outputs['Color'],nm.inputs['Color']);lk.new(nm.outputs['Normal'],bs.inputs['Normal'])
 return m
MOBILE=material('Terrestrial adult natural skin — mobile atlas',1024)
HQMAT=material('Terrestrial adult natural skin — optional HQ atlas',2048)
def flerp(x,a,b):return a+(b-a)*x
def sm(x):x=max(0,min(1,float(x)));return x*x*(3-2*x)
def cinterp(values,x):
 # Uniform monotone X sample, cubic interpolation in y/z radius profiles; clamp
 # to neighboring extrema to avoid inverted cross sections.
 xs=[p[0] for p in values]
 j=max(0,min(len(values)-2,int(np.searchsorted(xs,x,side='right')-1)))
 t=(x-xs[j])/(xs[j+1]-xs[j]);a=values[max(0,j-1)];b=values[j];c=values[j+1];d=values[min(len(values)-1,j+2)]
 o=[]
 for k in range(1,4):
  y=.5*((2*b[k])+(-a[k]+c[k])*t+(2*a[k]-5*b[k]+4*c[k]-d[k])*t*t+(-a[k]+3*b[k]-3*c[k]+d[k])*t*t*t)
  o.append(max(min(b[k],c[k]),min(max(b[k],c[k]),y)))
 return o
def body_surface(P,x,theta,pad=0):
 z,r,w=cinterp(P,max(P[0][0],min(P[-1][0],x)))
 return Vector((x,(w+pad)*cos(theta),z+(r+pad)*sin(theta)))
def tileuv(j,u,v):
 row,col=divmod(j,4);margin=.006
 return ((col+margin+u*(1-2*margin))/4,(row+margin+v*(1-2*margin))/4)
def body_uv(p):
 theta=math.atan2(p[2]-.18,p[1])%(2*pi)
 return ((p[0]+.52)/1.06*.76,theta/(2*pi))
class Builder:
 def __init__(self,index,S,level,P,kind):
  self.i=index;self.S=S;self.level=level;self.P=P;self.kind=kind;self.verts=[];self.faces=[];self.uv=[];self.weights=[]
 def point(self,p,weight):
  self.verts.append(tuple(Vector(p)*self.S));self.weights.append(weight);return len(self.verts)-1
 def tri(self,a,b,c,uv):
  self.faces.append((a,b,c));self.uv.append([tileuv(self.i,*x) for x in uv])
 def body_weights(self,p):
  x,y,z=p
  tail=sm((-.20-x)/.22);head=sm((x-.19)/.23)
  return {'body':1-tail-head,'tail':tail,'head':head}
 def weight_fin(self,p,side,root):
  # Blend pectoral/elevated fin geometry at insertion rather than rigidly
  # tearing the root from the torso. Root side axis normalized.
  amount=sm((abs(p[1])-root)/.15)
  if self.kind=='bat':
   elbow=sm((abs(p[1])-.17)/.20);wrist=sm((abs(p[1])-.35)/.23)
   return {'body':1-amount,'wing_'+side:amount*(1-elbow),'wing_elbow_'+side:amount*elbow*(1-wrist),'wing_wrist_'+side:amount*elbow*wrist}
  return {'body':1-amount,'wing_'+side:amount}
 def body(self):
  P=self.P;n=[10,14,24,42,72][self.level];rings=[12,24,45,78,145][self.level]
  x0,x1=P[0][0],P[-1][0];ids=[]
  for j in range(rings+1):
   t=j/rings;x=flerp(t,x0,x1);z,r,w=cinterp(P,x)
   one=[]
   for k in range(n):
    angle=2*pi*k/n;p=Vector((x,w*cos(angle),z+r*sin(angle)))
    # subtle longitudinal surface tension; no faceted primitive waves
    one.append(self.point(p,self.body_weights(p)))
   ids.append(one)
  def uv(x,k):return ((x+.52)/1.06*.76,k/n)
  for j in range(rings):
   x=flerp(j/rings,x0,x1);xx=flerp((j+1)/rings,x0,x1)
   for k in range(n):
    nk=(k+1)%n;a=ids[j][k];b=ids[j][nk];c=ids[j+1][nk];d=ids[j+1][k]
    self.tri(a,b,c,[uv(x,k),uv(x,k+1),uv(xx,k+1)])
    self.tri(a,c,d,[uv(x,k),uv(xx,k+1),uv(xx,k)])
  for j,x,flip in [(0,x0,True),(rings,x1,False)]:
   z,r,w=cinterp(P,x);mid=self.point((x,0,z),self.body_weights((x,0,z)))
   for k in range(n):
    a,b=ids[j][k],ids[j][(k+1)%n]
    self.tri(mid,b,a,[uv(x,k+.5),uv(x,k+1),uv(x,k)]) if flip else self.tri(mid,a,b,[uv(x,k+.5),uv(x,k),uv(x,k+1)])
 def blade(self,outline,role='body',thickness=.016,root=.07,shape_center=None):
  # Sculpted closed foil with tapered edge and radius, smooth Catmull planform.
  pp=[Vector(v) for v in outline];n0=len(pp);sub=[1,1,2,4,8][self.level];per=[]
  for j in range(n0):
   a,b=pp[j],pp[(j+1)%n0];pre=pp[(j-1)%n0];post=pp[(j+2)%n0]
   for k in range(sub):
    t=k/sub;per.append(.5*((2*a)+(-pre+b)*t+(2*pre-5*a+4*b-post)*t*t+(-pre+3*a-3*b+post)*t*t*t))
  # robust normal of true fin surface.
  normal=Vector((0,0,0))
  center=Vector(shape_center) if shape_center is not None else sum(pp,Vector())/len(pp)
  for j in range(len(per)):normal+=(per[j]-center).cross(per[(j+1)%len(per)]-center)
  normal.normalize();n=len(per)
  if normal.length<.5:raise ValueError('degenerate fin outline')
  def w(p):
   if role.startswith('wing_'):return self.weight_fin(p,role[-1],root)
   if role.startswith('hindwing_'):return {role:1.}
   if role=='tail':return {'tail':1.}
   if role=='head':return {'head':.85,'body':.15}
   return self.body_weights(p)
  def uv(p,sign):
   up=normal.z*sign
   # Fin pigment follows actual dorsal/ventral orientation, not outline winding.
   # Orca's flippers and most cetacean upper fins are dark on both exposed faces.
   if abs(normal.z)<.34:return (.785+.12*sm((p[0]+.70)/1.25),.78)
   if self.kind in ('orca','dolphin','blue','sperm'):return (.785+.12*sm((p[0]+.70)/1.25),.77 if up>0 else .61)
   return (.785+.12*sm((p[0]+.70)/1.25),.78 if up>0 else .27)
  rim=[self.point(p,w(p)) for p in per]
  rings=[1,1,2,4,7][self.level]
  for sign in (1,-1):
   prev=rim
   for j in range(rings):
    t=(rings-j)/(rings+1)
    cur=[]
    for p in per:
     pt=center+(p-center)*t+normal*sign*thickness*(1-t*t)**.80
     cur.append(self.point(pt,w(pt)))
    for k in range(n):
     k1=(k+1)%n;self.tri(prev[k],prev[k1],cur[k1],[uv(self.vnorm(prev[k]),sign),uv(self.vnorm(prev[k1]),sign),uv(self.vnorm(cur[k1]),sign)])
     self.tri(prev[k],cur[k1],cur[k],[uv(self.vnorm(prev[k]),sign),uv(self.vnorm(cur[k1]),sign),uv(self.vnorm(cur[k]),sign)])
    prev=cur
   p=center+normal*sign*thickness;mid=self.point(p,w(p))
   for k in range(n):self.tri(prev[k],prev[(k+1)%n],mid,[uv(self.vnorm(prev[k]),sign),uv(self.vnorm(prev[(k+1)%n]),sign),uv(p,sign)])
 def vnorm(self,i):return Vector(self.verts[i])/self.S
 def ell(self,c,r,role='head',swatch='dark',rot=None,sides=None,rings=None):
  c=Vector(c);n=sides or [6,8,12,20,36][self.level];m=rings or [4,5,7,12,24][self.level]
  def wp(p):return self.body_weights(p) if role=='body' else {role:1.}
  def uv(i,j):
   return (.95,.25) if swatch=='dark' else (.97,.75) if swatch=='iris' else body_uv(self.vnorm(i))
  T=Vector((0,0,1)).rotation_difference(Vector(rot).normalized()) if rot else None
  # axes r are in local frame; if rot, local z points along outer normal.
  def pos(p):p=Vector(p);return c+(T@p if T else p)
  top=self.point(pos((0,0,r[2])),wp(c));ids=[]
  for j in range(1,m):
   t=pi*j/m;ids.append([self.point(pos((r[0]*sin(t)*cos(2*pi*i/n),r[1]*sin(t)*sin(2*pi*i/n),r[2]*cos(t))),wp(c)) for i in range(n)])
  bot=self.point(pos((0,0,-r[2])),wp(c))
  for k in range(n):
   k1=(k+1)%n;face=(top,ids[0][k],ids[0][k1]);self.tri(*face,[uv(x,0) for x in face])
   for j in range(len(ids)-1):
    a,b,c1,d=ids[j][k],ids[j][k1],ids[j+1][k1],ids[j+1][k]
    self.tri(a,b,c1,[uv(x,j) for x in (a,b,c1)]);self.tri(a,c1,d,[uv(x,j) for x in (a,c1,d)])
   face=(bot,ids[-1][k1],ids[-1][k]);self.tri(*face,[uv(x,0) for x in face])
 def curve_skin(self,coords,width=.003,role='head'):
  # Actual thin closed ribbon on the surface (mouth & gill groove).
  ps=[Vector(p) for p in coords]
  if len(ps)<2:return
  l=[];r=[]
  for j,p in enumerate(ps):
   tangent=(ps[min(j+1,len(ps)-1)]-ps[max(0,j-1)]).normalized()
   normal=Vector((0,p[1],p[2]-.18)).normalized();v=tangent.cross(normal).normalized()
   rad=width*(.50 if j in (0,len(ps)-1) else 1)
   ww=self.body_weights(p) if role=='body' else {role:1}
   l.append(self.point(p+v*rad,ww));r.append(self.point(p-v*rad,ww))
  uv=[(.95,.25)]*3
  for j in range(len(ps)-1):
   self.tri(l[j],r[j],r[j+1],uv);self.tri(l[j],r[j+1],l[j+1],uv)
 def ray_disc(self,manta):
  # Continuous upper-and-lower ray disc with integrated pectoral wings,
  # not separate central ellipsoid and triangular wing pieces.
  if manta:
   outline=[(.40,0,.16),(.39,.15,.16),(.28,.33,.15),(.04,.60,.13),(-.17,.83,.095),(-.38,.47,.10),(-.42,.23,.13),(-.38,0,.15),(-.42,-.23,.13),(-.38,-.47,.10),(-.17,-.83,.095),(.04,-.60,.13),(.28,-.33,.15),(.39,-.15,.16)]
  else:
   outline=[(.43,0,.13),(.36,.20,.13),(.20,.39,.12),(-.04,.50,.10),(-.29,.41,.105),(-.42,.19,.12),(-.43,0,.13),(-.42,-.19,.12),(-.29,-.41,.105),(-.04,-.50,.10),(.20,-.39,.12),(.36,-.20,.13)]
  pp=[Vector(p) for p in outline];center=Vector((-.005,0,.15));n0=len(pp);sub=[1,2,3,6,10][self.level];per=[]
  for j in range(n0):
   a,b=pp[j],pp[(j+1)%n0];pre=pp[(j-1)%n0];post=pp[(j+2)%n0]
   for k in range(sub):
    t=k/sub;per.append(.5*((2*a)+(-pre+b)*t+(2*pre-5*a+4*b-post)*t*t+(-pre+3*a-3*b+post)*t*t*t))
  n=len(per)
  def w(p):
   side='L' if p[1]>0 else 'R';a=sm((abs(p[1])-.16)/(.38 if manta else .27));return {'body':1-a,'wing_'+side:a}
  def UV(p,sign):return ((p[0]+.52)/1.06*.76,.25 if sign>0 else .75)
  rim=[self.point(p,w(p)) for p in per];rings=[2,3,5,10,18][self.level]
  for sign in (1,-1):
   prev=rim
   for j in range(rings):
    t=(rings-j)/(rings+1);cur=[]
    for p in per:
     pos=center+(p-center)*t
     thick=(.095 if manta else .105)*(1-t*t)**1.55
     if sign<0:thick*=.58
     pos.z+=sign*thick
     cur.append(self.point(pos,w(pos)))
    for k in range(n):
     k1=(k+1)%n
     for f in [(prev[k],prev[k1],cur[k1]),(prev[k],cur[k1],cur[k])]:self.tri(*f,[UV(self.vnorm(x),sign) for x in f])
    prev=cur
   pos=center+Vector((0,0,sign*(.095 if sign>0 else .055)));mid=self.point(pos,w(pos))
   for k in range(n):
    f=(prev[k],prev[(k+1)%n],mid);self.tri(*f,[UV(self.vnorm(x),sign) for x in f])
 def slender(self,points,radii,role='tail',sides=None):
  n=sides or [6,8,12,20,36][self.level];pts=[Vector(p) for p in points]
  rs=[];uvs=[]
  for j,P in enumerate(pts):
   d=(pts[min(j+1,len(pts)-1)]-pts[max(j-1,0)]).normalized();a=d.cross(Vector((0,1,0))).normalized()
   if a.length<.1:a=d.cross(Vector((0,0,1))).normalized()
   b=d.cross(a).normalized();one=[]
   for k in range(n):
    angle=2*pi*k/n;p=P+a*radii[j]*cos(angle)+b*radii[j]*sin(angle)
    one.append(self.point(p,{role:1}))
   rs.append(one)
  for j in range(len(pts)-1):
   for k in range(n):
    k1=(k+1)%n
    for f in [(rs[j][k],rs[j][k1],rs[j+1][k1]),(rs[j][k],rs[j+1][k1],rs[j+1][k])]:self.tri(*f,[(.82,.72)]*3)
  for j in (0,len(pts)-1):
   mid=self.point(pts[j],{role:1})
   for k in range(n):self.tri(mid,rs[j][k],rs[j][(k+1)%n],[(.82,.72)]*3)
 def finish(self,name,tier,rig,mat):
  # Filter true zero-area geometry (not relaxed for small/large animal scales).
  faces=[];uvs=[]
  for f,uv in zip(self.faces,self.uv):
   a,b,c=[Vector(self.verts[i]) for i in f]
   if (b-a).cross(c-a).length_squared>1e-20:faces.append(f);uvs.append(uv)
  me=bpy.data.meshes.new(name+'_mesh');me.from_pydata(self.verts,[],faces);me.update()
  # UVs before normal recomputation preserve corner mapping under face flips.
  uv=me.uv_layers.new(name='MarineSkinUV')
  for poly,arr in zip(me.polygons,uvs):
   poly.use_smooth=True
   for l,p in zip(poly.loop_indices,arr):uv.data[l].uv=p
  bm=bmesh.new();bm.from_mesh(me);bmesh.ops.recalc_face_normals(bm,faces=bm.faces);bm.to_mesh(me);bm.free();me.update()
  ob=bpy.data.objects.new(name,me);scene.collection.objects.link(ob);ob.data.materials.append(mat)
  ob['primary_id']=name.rsplit('_',1)[0];ob['lod']=tier;ob['anatomical_revision']='Marine adult exterior v2'
  if tier in ('R0','HQ'):
   groups={b.name:ob.vertex_groups.new(name=b.name) for b in rig.data.bones}
   assert len(self.weights)==len(me.vertices)
   for j,w in enumerate(self.weights):
    w={k:max(0,float(v)) for k,v in w.items() if k in groups and v>1e-6};total=sum(w.values());assert total>0
    for k,v in w.items():groups[k].add([j],v/total,'REPLACE')
   mod=ob.modifiers.new('Preserved canonical skeleton','ARMATURE');mod.object=rig
   ob.parent=rig
  return ob
# Accurate independent leg chains and axial segments, preserving all prior joint
# objects/rest matrices. New native gait clips are explicitly mapped later.
ANATOMY={};NEW_ACTIONS={}
def paths_for(kind):
 result={}
 if kind in ('python','cobra','worm'):
  if kind=='python':
   # Open natural S-shaped resting snake: continuous trunk, tapered tail, raised head.
   pts=[(-.72,-.12,.06),(-.58,-.17,.066),(-.41,-.11,.075),(-.27,.08,.085),(-.08,.17,.092),(.10,.10,.101),(.23,-.055,.112),(.37,-.14,.119),(.51,-.10,.126),(.64,.015,.139),(.73,.105,.155)]
   rr=[.008,.019,.037,.055,.071,.079,.083,.082,.071,.053,.038]
  elif kind=='cobra':
   # Broad low S coil and upright spread cervical hood; not a detached flap.
   pts=[(-.57,-.16,.065),(-.43,-.23,.074),(-.26,-.12,.080),(-.12,.08,.09),(.09,.18,.095),(.27,.10,.12),(.31,-.04,.20),(.29,-.07,.33),(.27,-.045,.49),(.26,-.018,.62),(.30,0,.71),(.34,.015,.748)]
   rr=[.011,.022,.040,.058,.067,.072,.065,.064,.060,.050,.043,.029]
  else:
   pts=[(-.50,-.055,.049),(-.38,-.082,.058),(-.26,-.025,.061),(-.13,.05,.064),(.00,.077,.062),(.15,.045,.061),(.28,-.011,.059),(.40,-.061,.057),(.51,-.043,.050)]
   rr=[.010,.019,.024,.030,.033,.036,.031,.023,.010]
  return {'axial':pts,'radii':rr}
 if kind in ('ant','termite','dragonfly'):
  for s,side in ((-1,'L'),(1,'R')):
   for j,x in enumerate((.13,.04,-.058)):
    y=s*.053
    if kind=='dragonfly':
     points=[(x,y,.15),(x-.017,s*.12,.10),(x+.045,s*.16,.030),(x+.066,s*.176,.017)]
     radii=[.010,.008,.0045,.0028]
    else:
     points=[(x,y,.136),(x-.022,s*.130,.096),(x-.072,s*.204,.035),(x-.037,s*.228,.010)]
     radii=[.014,.010,.006,.003]
    result['leg_%d_%s'%(j,side)]={'points':points,'radii':radii,'side':side,'index':j}
  return {'legs':result}
 if kind=='bat':
  return {'bat':True}
 params={
 'komodo':([.18,-.23],.10,.19,.27,.065,.033),
 'tortoise':([.16,-.23],.12,.175,.27,.075,.045),
 'frog':([.15,-.17],.13,.19,.30,.058,.028),
 'salamander':([.16,-.22],.08,.13,.245,.030,.013),
 'hedgehog':([.15,-.21],.12,.14,.17,.036,.022),
 'porcupine':([.16,-.25],.13,.19,.195,.047,.030),
 'mole':([.12,-.21],.075,.145,.17,.040,.026),
 'squirrel':([.12,-.22],.10,.19,.15,.038,.023),
 'rat':([.14,-.22],.095,.16,.145,.034,.020)
 }
 if kind not in params:return {}
 xs,y,z,fy,r0,r1=params[kind]
 for s,side in ((-1,'L'),(1,'R')):
  for j,x in enumerate(xs):
   label='front' if j==0 else 'hind'
   hip=(x,s*y,z)
   if kind=='frog' and j==1:
    knee=(x-.13,s*(y+.10),.13);ank=(x-.22,s*fy,.028);toe=(x+.02,s*(fy-.012),.021)
    rr=[.095,.066,.031,.020]
   elif kind=='squirrel' and j==1:
    knee=(x+.08,s*(y+.018),.116);ank=(x-.052,s*fy,.035);toe=(x+.09,s*fy,.025)
    rr=[.071,.052,.026,.018]
   elif kind=='komodo':
    knee=(x-.065 if j==0 else x+.035,s*(fy-.035),.105);ank=(x+.027,s*fy,.036);toe=(x+.12,s*(fy+.025),.021)
    rr=[r0,r0*.68,r1,r1*.75]
   elif kind in ('tortoise','salamander'):
    knee=(x-.048,s*(fy-.027),.084);ank=(x+.015,s*fy,.027);toe=(x+.094,s*(fy+.012),.019)
    rr=[r0,r0*.73,r1,r1*.75]
   else:
    knee=(x-.035 if j==0 else x+.040,s*(y+.022),.081);ank=(x+.015,s*fy,.032);toe=(x+.083,s*(fy+.008),.021)
    rr=[r0,r0*.75,r1,r1*.72]
   result[label+'_'+side]={'points':[hip,knee,ank,toe],'radii':rr,'side':side,'index':j}
 return {'legs':result}
def prepare_rig(spec):
 aid,name,kind,S,*_=spec;r=rigs[aid];data=paths_for(kind);ANATOMY[aid]=data
 bpy.ops.object.select_all(action='DESELECT');r.hide_set(False);r.select_set(True);bpy.context.view_layer.objects.active=r;bpy.ops.object.mode_set(mode='EDIT');am=r.data
 def bone(n,h,t,parent):
  b=am.edit_bones.new(n);b.head=Vector(h)*S;b.tail=Vector(t)*S;b.parent=am.edit_bones[parent];b.use_connect=False;return b
 for name,row in data.get('legs',{}).items():
  P=row['points'];prefix='limb_'+name;parent='wing_'+row['side']
  bone(prefix+'_upper',P[0],P[1],parent);bone(prefix+'_lower',P[1],P[2],prefix+'_upper');bone(prefix+'_foot',P[2],P[3],prefix+'_lower')
 if 'axial'in data:
  P=data['axial']
  for j in range(len(P)-1):bone('axial_%02d'%j,P[j],P[j+1],'body' if j==0 else 'axial_%02d'%(j-1))
 if kind=='bat':
  for s,side in ((-1,'L'),(1,'R')):
   bone('wing_elbow_'+side,(.13,s*.21,.21),(.01,s*.36,.19),'wing_'+side)
   bone('wing_wrist_'+side,(.01,s*.36,.19),(-.13,s*.59,.16),'wing_elbow_'+side)
 if kind=='dragonfly':
  for s,side in ((-1,'L'),(1,'R')):
   bone('hindwing_'+side,(-.045,s*.037,.179),(-.10,s*.27,.184),'body')
 bpy.ops.object.mode_set(mode='OBJECT');r.select_set(False)
def sweep(B,pts,radii,role='body',weight_function=None,slot='skin',sides=None,steps=None):
 n=sides or [6,8,12,20,36][B.level];V=[Vector(p) for p in pts];sub=steps or [1,1,3,5,9][B.level];PP=[];RR=[];param=[]
 for j in range(len(V)-1):
  a,b=V[j],V[j+1];pre=V[max(0,j-1)];post=V[min(len(V)-1,j+2)]
  for k in range(sub):
   t=k/sub;PP.append(.5*((2*a)+(-pre+b)*t+(2*pre-5*a+4*b-post)*t*t+(-pre+3*a-3*b+post)*t*t*t))
   r0=radii[j] if isinstance(radii[j],tuple) else (radii[j],radii[j]);r1=radii[j+1] if isinstance(radii[j+1],tuple) else (radii[j+1],radii[j+1]);RR.append(tuple(flerp(t,a,b) for a,b in zip(r0,r1)));param.append(j+t)
 PP.append(V[-1]);r=radii[-1];RR.append(r if isinstance(r,tuple) else (r,r));param.append(len(V)-1);rows=[]
 def uv(t,k):
  if slot=='dark':return (.95,.25)
  if slot=='accent':return (.785+.12*t,.30 if B.kind in ('rat','mole') else .70)
  return (.08+.62*t,k/n)
 for j,(p,(r,w)) in enumerate(zip(PP,RR)):
  tangent=(PP[min(j+1,len(PP)-1)]-PP[max(j-1,0)]).normalized();a=tangent.cross(Vector((0,1,0))).normalized()
  if a.length<.08:a=tangent.cross(Vector((0,0,1))).normalized()
  b=tangent.cross(a).normalized();row=[]
  for k in range(n):
   th=2*pi*k/n;pos=p+a*r*cos(th)+b*w*sin(th)
   weights=weight_function(param[j],pos) if weight_function else B.body_weights(pos) if role=='profile' else {role:1}
   row.append(B.point(pos,weights))
  rows.append(row)
 for j in range(len(rows)-1):
  t=j/(len(rows)-1);tt=(j+1)/(len(rows)-1)
  for k in range(n):
   k1=(k+1)%n;a,b,c,d=rows[j][k],rows[j][k1],rows[j+1][k1],rows[j+1][k]
   B.tri(a,b,c,[uv(t,k),uv(t,k+1),uv(tt,k+1)]);B.tri(a,c,d,[uv(t,k),uv(tt,k+1),uv(tt,k)])
 for j in (0,len(rows)-1):
  p=PP[j];weight=weight_function(param[j],p) if weight_function else B.body_weights(p) if role=='profile' else {role:1};m=B.point(p,weight)
  for k in range(n):B.tri(m,rows[j][k],rows[j][(k+1)%n],[uv(j/(len(rows)-1),k+.5),uv(j/(len(rows)-1),k),uv(j/(len(rows)-1),k+1)])
def leg_skin(B,name,row):
 P=row['points'];R=row['radii'];prefix='limb_'+name;side=row['side'];sg=1 if side=='L' else -1;kind=B.kind
 def weights(t,p):
  # Smooth skin at hip/knee/ankle, independent real segment control.
  if t<.26:
   a=sm(t/.26);return {'body':1-a,prefix+'_upper':a}
  if t<1.30:
   a=sm((t-.72)/.58);return {prefix+'_upper':1-a,prefix+'_lower':a}
  if t<2.26:
   a=sm((t-1.74)/.52);return {prefix+'_lower':1-a,prefix+'_foot':a}
  return {prefix+'_foot':1.}
 sweep(B,P,R,prefix+'_upper',weights,sides=7 if B.level<2 else 12 if B.level==2 else 20)
 # Real digits, anatomically sized. Claws dark / naked digits appropriately.
 toe=Vector(P[3]);ank=Vector(P[2])
 if kind in ('ant','termite','dragonfly'):return
 count=4 if kind not in ('frog','salamander') else 4
 if B.level<=1:count=2
 spread=.055 if kind=='mole' else .043 if kind in ('frog','komodo','tortoise') else .032 if kind=='salamander' else .024
 reach=.07 if kind in ('komodo','mole','frog') else .05 if kind in ('tortoise','salamander') else .036
 for j in range(count):
  f=(j-(count-1)/2)/max(1,(count-1)/2)
  t=toe+Vector((reach*(1-.20*abs(f)),spread*f,.002))
  m=toe.lerp(t,.55);m.z+=.007
  sweep(B,[toe,m,t],[.010 if kind not in ('salamander','frog') else .006,.008 if kind not in ('salamander','frog') else .004,.002],prefix+'_foot',slot='accent' if kind in ('mole','rat','frog','salamander') else 'skin',sides=5)
  if B.level>=2 and kind not in ('frog','salamander'):
   tip=t+Vector((.022 if kind=='mole' else .013,0,-.007))
   sweep(B,[t,t+Vector((.01,0,.003)),tip],[.006,.004,.0008],prefix+'_foot',slot='dark',sides=4)
def skull_eye(B,kind,P):
 L=B.level;ex={'komodo':.59,'frog':.26,'salamander':.33,'hedgehog':.32,'porcupine':.37,'mole':.31,'squirrel':.39,'rat':.36,'bat':.275}[kind]
 for sg in (-1,1):
  theta=.24 if sg>0 else pi-.24
  p=body_surface(P,ex,theta,.0008)
  radius=.009 if kind=='mole' else .016 if kind in ('komodo','salamander','rat','bat') else .019 if kind in ('hedgehog','porcupine','squirrel') else .030
  if kind=='frog':
   # Natural low bulging orbital ridge; dark pupil small and flush.
   p=Vector((.24,sg*.125,.285));B.ell(p,(.041,.032,.028),'head','body',sides=14 if L>=2 else 8,rings=7);p+=Vector((.022,sg*.017,.018))
  if L>=1:B.ell(p,(radius*1.1,radius,.004 if kind!='frog' else .009),'head','iris' if kind=='frog' else 'dark',rot=(.30,sg*.92,.10),sides=10 if L>=2 else 7,rings=6)
  if L>=2 and kind=='frog':B.ell(p+Vector((.005,sg*.004,.003)),(.017,.010,.004),'head','dark',rot=(.35,sg*.91,.18),sides=9,rings=5)
  if L>=2 and kind not in ('mole','bat'):
   x0=P[-1][0]-.11
   pts=[body_surface(P,flerp(j/6,x0,P[-1][0]-.005),-.34 if sg>0 else pi+.34,.001) for j in range(7)]
   B.curve_skin(pts,.0015,'head')
  if kind in ('hedgehog','porcupine','squirrel','rat','bat'):
   hx={'hedgehog':.24,'porcupine':.27,'squirrel':.29,'rat':.25,'bat':.22}[kind];zz={'hedgehog':.215,'porcupine':.252,'squirrel':.402,'rat':.242,'bat':.255}[kind]
   if kind=='squirrel':
    B.blade([(hx,sg*.051,zz),(hx-.02,sg*.081,zz+.087),(hx+.026,sg*.116,zz+.061),(hx+.04,sg*.083,zz+.014)],'head',.017)
   elif kind=='bat':
    B.blade([(hx,sg*.043,zz),(hx-.02,sg*.077,zz+.115),(hx+.025,sg*.115,zz+.079),(hx+.04,sg*.08,zz+.02)],'head',.018)
   else:
    # Small rounded ears, partially hidden in hair/quills.
    B.ell((hx,sg*.081,zz),(.036,.026,.043),'head','body',sides=10 if L>=2 else 7,rings=6)
    if L>=3:B.ell((hx+.004,sg*.101,zz+.004),(.022,.005,.025),'head','iris',rot=(.25,sg*.93,.2),sides=10,rings=6)
 if kind in ('hedgehog','porcupine','mole','squirrel','rat','bat'):
  z,rr,w=cinterp(P,P[-1][0]-.013);B.ell((P[-1][0]-.003,0,z),(.021 if kind!='bat' else .014,.025,.015),'head','dark',sides=10 if L>=2 else 7,rings=5)
 if L>=3 and kind in ('rat','squirrel','mole','hedgehog','porcupine'):
  for sg in (-1,1):
   for j in range(4):
    x=P[-1][0]-.055;z=P[-1][1]+.012*j;p=(x,sg*.028,z);tip=(x+.055,sg*(.106+.020*j),z+.016*sin(j*1.4))
    sweep(B,[p,tip],[.0016,.0003],'head',slot='accent',sides=4,steps=1)
def append_spines(B,kind,P):
 # Dense directional individual keratin spines; realistic coverage varied by LOD.
 count=[9,24,78,185,580][B.level] if kind=='hedgehog' else [8,20,55,150,420][B.level]
 for j in range(count):
  # quasi-uniform upper-back sampling, no naked cartoon sparse spikes.
  t=(j+.5)/count;angle=2*pi*((j*.6180339887)%1)
  x=flerp(t,P[0][0]+.07,.17 if kind=='hedgehog' else .20)
  theta=.20+2.70*((j*.6180339887)%1)
  p=body_surface(P,x,theta,0)
  d=Vector((-.34+.10*cos(angle),cos(theta)*.72,max(.25,sin(theta))*.76)).normalized()
  ln=(.045+.023*(.5+.5*sin(j*5.19))) if kind=='hedgehog' else (.105+.12*(.5+.5*sin(j*3.29)))
  r=.0045 if kind=='hedgehog' else .007
  sweep(B,[p,p+d*ln*.58,p+d*ln],[r,r*.64,.00065],'body',slot='accent',sides=4 if B.level<3 else 7,steps=1)
def snake_worm(B,data):
 pts=data['axial'];rr=data['radii'];kind=B.kind;L=B.level
 def wt(t,p):
  j=min(len(pts)-2,int(t));a=sm(t-j);current='axial_%02d'%j
  if j>=len(pts)-2:return {current:1.}
  return {current:1-a,'axial_%02d'%(j+1):a}
 if kind=='cobra':
  # Continuous hood expanded on upper neck, not detached polygon wing.
  radius=[]
  for j,r in enumerate(rr):
   hood=.21 if j in (7,8) else .14 if j in (6,9) else r
   radius.append((min(r,.046) if j>=6 else r,max(r,hood)))
 else:radius=rr
 sweep(B,pts,radius,'body',wt,'skin',sides=[8,10,16,30,54][L],steps=[1,2,3,6,10][L])
 if kind!='worm':
  ex=Vector(pts[-1]);dire=(Vector(pts[-1])-Vector(pts[-2])).normalized()
  # Natural wedge-shaped head with short rostrum, continuous attachment to last spine.
  p0=ex-dire*.035;p1=ex+Vector((.050,0,.001));p2=ex+Vector((.10,0,-.005))
  role='axial_%02d'%(len(pts)-2)
  sweep(B,[p0,ex,p1,p2],[(.035,.042),(.055,.065),(.039,.052),(.015,.027)],role,sides=10 if L<3 else 24)
  for sg in (-1,1):
   if L>=1:B.ell(ex+Vector((.043,sg*.052,.018)),(.011,.008,.005),role,'dark',rot=(.28,sg*.94,.10),sides=8,rings=6)
   if L>=3:B.curve_skin([tuple(ex+Vector((.022,sg*.059,-.015))),tuple(ex+Vector((.074,sg*.036,-.018))),tuple(ex+Vector((.104,sg*.010,-.016)))],.0012,role)
  if L>=2:
   pp=ex+Vector((.10,0,-.010));tip=pp+Vector((.065,0,-.004))
   sweep(B,[pp,tip],[.004,.002],role,slot='accent',sides=4,steps=1)
   for sg in (-1,1):sweep(B,[tip,tip+Vector((.022,sg*.013,0))],[.002,.0006],role,slot='accent',sides=4,steps=1)
def insects(B,kind):
 L=B.level;ant=kind=='ant';dragon=kind=='dragonfly'
 if dragon:
  sweep(B,[(-.52,0,.146),(-.34,0,.15),(-.17,0,.159),(.015,0,.179),(.14,0,.189)],[.012,.026,.034,.053,.047],'body')
  B.ell((.06,0,.18),(.12,.071,.077),'body','body')
  B.ell((.19,0,.188),(.074,.077,.061),'head','body')
 else:
  B.ell((-.23,0,.145),(.167,.103,.091) if ant else (.187,.108,.102),'body','body',sides=[9,12,18,34,56][L],rings=[6,8,12,20,34][L])
  if ant:B.ell((-.061,0,.15),(.040,.042,.036),'body','body')
  else:sweep(B,[(-.09,0,.145),(.01,0,.151),(.12,0,.166)],[.071,.065,.059],'body')
  B.ell((.063,0,.155),(.105,.072,.065),'body','body')
  B.ell((.228,0,.167),(.094,.084,.073),'head','body')
 for sg,side in ((-1,'L'),(1,'R')):
  if dragon:
   B.ell((.221,sg*.045,.205),(.041,.035,.041),'head','iris',sides=12 if L>=2 else 7,rings=8)
   # True four separately shaped membranous wings, fore/hind on distinct bones.
   for j in range(2):
    role='wing_'+side if j==0 else 'hindwing_'+side
    x=.105-j*.090
    B.blade([(x,sg*.025,.195),(x+.07,sg*.222,.205),(x+.02,sg*.49,.21),(x-.10,sg*.46,.19),(x-.17,sg*.14,.190)],role,.004)
    if L>=2:
     for k in range(3):
      sweep(B,[(x,sg*.04,.202),(x-.025*k,sg*.23,.206),(x-.045*k,sg*(.39+.043*k),.202)],[.003,.002,.0005],role,slot='accent',sides=4,steps=1)
  else:
   if L>=1:B.ell((.255,sg*.067,.192),(.016,.009,.014),'head','dark',rot=(.28,sg*.94,.10),sides=8,rings=6)
   # Ant elbowed antenna versus termite bead-like straight outstretched antenna.
   P=[(.28,sg*.035,.207),(.34,sg*.086,.264),(.43,sg*.166,.249)] if ant else [(.28,sg*.035,.19),(.36,sg*.083,.223),(.45,sg*.14,.244)]
   sweep(B,P,[.009,.006,.002],'head',slot='accent',sides=5)
   if L>=1:
    sweep(B,[(.278,sg*.039,.143),(.354,sg*.073,.133),(.369,sg*.026,.137)],[.023,.016,.003],'head',slot='accent',sides=6)
def build_species(B):
 kind=B.kind;P=B.P;L=B.level;data=ANATOMY[B.aid]
 if kind in ('python','cobra','worm'):snake_worm(B,data);return
 if kind in ('ant','termite','dragonfly'):
  insects(B,kind)
  for name,row in data['legs'].items():leg_skin(B,name,row)
  return
 B.body()
 if kind=='komodo':
  sweep(B,[(-.39,0,.172),(-.54,.01,.142),(-.70,.043,.108),(-.87,.10,.072),(-1.04,.15,.039),(-1.14,.19,.020)],[.049,.048,.039,.025,.013,.0025],'tail')
 elif kind=='salamander':
  sweep(B,[(-.37,0,.132),(-.49,.019,.115),(-.65,.058,.084),(-.76,.10,.055),(-.83,.13,.032)],[.036,.034,.024,.012,.002],'tail')
 elif kind=='tortoise':
  B.ell((-.004,0,.107),(.31,.205,.045),'body','body',sides=[8,12,18,32,54][L],rings=[4,6,10,18,30][L])
  sweep(B,[(.28,0,.154),(.36,0,.164),(.45,0,.167),(.50,0,.160)],[.054,.060,.052,.024],'head')
  B.ell((.475,0,.163),(.063,.052,.040),'head','body')
  for sg in (-1,1):
   if L>=1:B.ell((.500,sg*.041,.186),(.010,.007,.006),'head','dark',rot=(.36,sg*.90,.18),sides=8,rings=5)
  sweep(B,[(-.35,0,.139),(-.40,.01,.119),(-.44,.014,.108)],[.025,.013,.003],'tail')
  if L>=3:
   for j in range(4):
    x=-.24+j*.128;pts=[body_surface(P,x+.022*sin(pi*k/12),.31+2.50*k/12,.0017) for k in range(13)];B.curve_skin(pts,.0018,'body')
 elif kind in ('hedgehog','porcupine'):
  append_spines(B,kind,P)
  if kind=='porcupine':sweep(B,[(-.42,0,.181),(-.54,.015,.169),(-.60,.04,.136)],[.041,.029,.007],'tail')
 elif kind=='mole':sweep(B,[(-.31,0,.13),(-.41,.015,.108),(-.47,.04,.08)],[.026,.014,.003],'tail',slot='accent')
 elif kind=='rat':
  sweep(B,[(-.35,0,.16),(-.48,.016,.103),(-.63,.071,.071),(-.78,.131,.06),(-.89,.18,.061)],[.027,.023,.017,.010,.002],'tail',slot='accent')
 elif kind=='squirrel':
  # Real curved bushy tail silhouette: smoothly tapering brush, not upright tube.
  sweep(B,[(-.30,0,.222),(-.43,.015,.258),(-.56,.015,.375),(-.59,.021,.540),(-.52,.045,.705),(-.40,.059,.787),(-.27,.067,.760)],[.039,.085,.127,.138,.124,.082,.004],'tail')
  if L>=3:
   for j in range(7 if L==3 else 20):
    t=j/(6 if L==3 else 19);p=Vector((-.53+.16*t,.07*sin(j*2.37),.50+.23*t));d=Vector((.09,.07*sin(j*1.78),.04))
    sweep(B,[p,p+d*.5,p+d],[.018,.012,.001],'tail',sides=5,steps=2)
 elif kind=='bat':
  # Membrane shape naturally spread in flight pose; real strut anatomy. 
  for sg,side in ((-1,'L'),(1,'R')):
   outline=[(.12,sg*.067,.173),(.23,sg*.218,.233),(.09,sg*.602,.200),(-.09,sg*.497,.155),(-.18,sg*.361,.113),(-.32,sg*.215,.089),(-.20,sg*.059,.13)]
   B.blade(outline,'wing_'+side,.010,root=.02)
   for x,y,z in ((.09,.602,.200),(-.09,.497,.155),(-.18,.361,.113),(-.32,.215,.089)):
    sweep(B,[(.23,sg*.218,.233),(x,sg*y,z)],[.007,.002],'wing_'+side,'accent' if False else None,slot='skin',sides=4,steps=3)
  B.blade([(-.18,-.08,.12),(-.35,-.11,.082),(-.40,.11,.082),(-.18,.08,.12)],'tail',.007)
 if kind!='tortoise':skull_eye(B,kind,P)
 for name,row in data.get('legs',{}).items():leg_skin(B,name,row)
def ik_leg(rig,S,row,name,phase,stride,lift,fast=False):
 prefix='limb_'+name;P=[Vector(p)*S for p in row['points']];H,K,A,T=P;L1=(K-H).length;L2=(A-K).length
 swing=max(0,sin(phase))
 target=A+Vector((stride*S*cos(phase),0,lift*S*swing))
 D=target-H;d=min(L1+L2-1e-5,max(abs(L1-L2)+1e-5,D.length));u=D.normalized();target=H+u*d
 rest_dir=(A-H).normalized();pole=(K-H)-rest_dir*(K-H).dot(rest_dir)
 pole=pole-u*pole.dot(u)
 if pole.length<1e-6:pole=u.cross(Vector((0,1,0)))
 pole.normalize();dist=(L1*L1-L2*L2+d*d)/(2*d);height=sqrt(max(0,L1*L1-dist*dist));kn=H+u*dist+pole*height
 upper=rig.pose.bones[prefix+'_upper'];lower=rig.pose.bones[prefix+'_lower'];foot=rig.pose.bones[prefix+'_foot']
 def set_abs(pb,head,tail,rest_head,rest_tail):
  rest_q=pb.bone.matrix_local.to_quaternion()
  q=(rest_tail-rest_head).normalized().rotation_difference((tail-head).normalized()) @ rest_q
  pb.matrix=__import__('mathutils').Matrix.Translation(head)@q.to_matrix().to_4x4()
  bpy.context.view_layer.update()
 set_abs(upper,H,kn,H,K);set_abs(lower,kn,target,K,A)
 # Foot orientation matches actual rest ground contact with slight swing curl.
 rest_q=foot.bone.matrix_local.to_quaternion();q=__import__('mathutils').Quaternion((0,1,0),.10*swing)@rest_q
 foot.matrix=__import__('mathutils').Matrix.Translation(target)@q.to_matrix().to_4x4()
 bpy.context.view_layer.update()
 return [upper,lower,foot]
def create_native_actions(aid,spec):
 _,_,kind,S,*_=spec;r=rigs[aid];data=ANATOMY[aid];existing=list(r.animation_data.nla_tracks)
 for tr in existing:tr.mute=True
 if not r.animation_data:r.animation_data_create()
 from mathutils import Quaternion
 actions=[];semantic={}
 if data.get('legs'):
  if kind in ('ant','termite','dragonfly'):names=[('walk','tripod_walk'),('run','tripod_fast')]
  elif kind=='frog':names=[('walk','amphibian_walk'),('run','hindlimb_bound')]
  elif kind=='tortoise':names=[('walk','tortoise_crawl'),('flee','tortoise_hurry')]
  else:names=[('walk','independent_walk'),('run','independent_run')]
  if kind in ('salamander','frog'):names.append(('swim','amphibian_swim'))
 elif 'axial'in data:names=[('walk','peristaltic_crawl' if kind=='worm' else 'articulated_slither'),('flee','peristaltic_fast' if kind=='worm' else 'articulated_escape')]
 elif kind=='bat':names=[('fly','articulated_wingbeat')]
 else:names=[]
 if kind=='dragonfly':names.append(('fly','four_wing_phase_flight'))
 for semantic_name,suffix in names:
  clip=aid+'_'+suffix;A=bpy.data.actions.new(clip);A.use_fake_user=True;r.animation_data.action=A
  duration=48 if semantic_name in ('walk','swim') else 32 if semantic_name in ('run','flee') else 24
  frames=range(1,duration+2,2)
  for f in frames:
   t=(f-1)/duration;cyc=2*pi*t;scene.frame_set(f)
   for p in r.pose.bones:p.rotation_mode='QUATERNION';p.matrix_basis.identity()
   bpy.context.view_layer.update()
   keyed=[]
   if 'axial'in data:
    serial=sorted([p for p in r.pose.bones if p.name.startswith('axial_')],key=lambda x:x.name)
    for j,p in enumerate(serial):
     phase=cyc-j*.78;amp=.058 if semantic_name=='flee' else .038
     p.rotation_quaternion=Quaternion(p.bone.matrix_local.to_3x3().inverted()@Vector((0,0,1)),amp*sin(phase))
     if kind=='worm':p.scale=(1.0,1+.018*cos(phase),1.0)
     keyed.append(p)
   elif semantic_name=='fly':
    for side,sg in (('L',1),('R',-1)):
     wp=r.pose.bones['wing_'+side];wp.rotation_quaternion=Quaternion(wp.bone.matrix_local.to_3x3().inverted()@Vector((1,0,0)),sg*.43*sin(cyc));keyed.append(wp)
     if kind=='bat':
      for label,j in (('elbow',1),('wrist',2)):
       p=r.pose.bones['wing_'+label+'_'+side];p.rotation_quaternion=Quaternion(p.bone.matrix_local.to_3x3().inverted()@Vector((1,0,0)),sg*.17*sin(cyc-j*.48));keyed.append(p)
     else:
      p=r.pose.bones['hindwing_'+side];p.rotation_quaternion=Quaternion(p.bone.matrix_local.to_3x3().inverted()@Vector((1,0,0)),sg*.36*sin(cyc+.70));keyed.append(p)
   else:
    for name,row in data['legs'].items():
     sg=0 if row['side']=='L' else 1;j=row['index']
     if kind in ('ant','termite','dragonfly'):phase=cyc+pi*((j+sg)%2)
     elif kind=='frog' and semantic_name=='run':phase=cyc+(0 if j==1 else pi*.65)
     elif semantic_name=='walk':phase=cyc+pi*sg+pi*.50*j
     else:phase=cyc+pi*((sg+j)%2)
     stride=(.028 if semantic_name=='walk' else .046);lift=(.016 if semantic_name=='walk' else .025)
     if kind in ('ant','termite','dragonfly'):stride*=.72;lift*=.75
     if kind=='tortoise':stride*=.70;lift*=.60
     if kind=='frog' and semantic_name=='run':stride*=1.2;lift*=1.45
     if semantic_name=='swim':stride=.058;lift=.045
     keyed.extend(ik_leg(r,S,row,name,phase,stride,lift))
    if semantic_name=='swim':
     p=r.pose.bones['tail'];p.rotation_quaternion=Quaternion(p.bone.matrix_local.to_3x3().inverted()@Vector((0,0,1)),.14*sin(cyc));keyed.append(p)
   for p in keyed:
    p.keyframe_insert('rotation_quaternion',frame=f,group=p.name)
    if p.name.startswith('limb_'):p.keyframe_insert('location',frame=f,group=p.name)
    if p.name.startswith('axial_') and kind=='worm':p.keyframe_insert('scale',frame=f,group=p.name)
  for fc in A.fcurves:
   for key in fc.keyframe_points:key.interpolation='LINEAR'
  tr=r.animation_data.nla_tracks.new();tr.name=clip;tr.strips.new(clip,1,A);tr.mute=True;r.animation_data.action=None
  actions.append(clip);semantic[semantic_name]=clip
 if 'run'in semantic:semantic.setdefault('flee',semantic['run'])
 if 'fly'in semantic and kind=='bat':semantic['flee']=semantic['fly']
 for p in r.pose.bones:p.matrix_basis.identity()
 for tr in r.animation_data.nla_tracks:tr.mute=False
 NEW_ACTIONS[aid]={'native_clips':actions,'action_mapping':semantic,'added_bones':[b.name for b in r.data.bones if b.name not in bind_before[aid]]}


def active(ob):
 bpy.ops.object.select_all(action='DESELECT');ob.hide_set(False);ob.select_set(True);bpy.context.view_layer.objects.active=ob
def decimate(ob,target):
 if len(ob.data.polygons)<=target:return
 active(ob);mod=ob.modifiers.new('Measured Android triangle budget','DECIMATE');mod.ratio=target/len(ob.data.polygons)*.994
 ob.modifiers.move(len(ob.modifiers)-1,0);bpy.ops.object.modifier_apply(modifier=mod.name)
 ob.data.calc_loop_triangles()
 if ob.vertex_groups:
  for v in ob.data.vertices:
   w=sorted([(g.group,g.weight) for g in v.groups if g.weight>1e-5],key=lambda x:-x[1])[:4]
   total=sum(x[1] for x in w);assert total>0
   for group in list(v.groups):ob.vertex_groups[group.group].remove([v.index])
   for idx,val in w:ob.vertex_groups[idx].add([v.index],val/total,'REPLACE')
 for p in ob.data.polygons:p.use_smooth=True
for spec in SPECS:prepare_rig(spec)
groups={};manifest=[]
for j,(aid,name,kind,S,P,dark,light,rough) in enumerate(SPECS):
 rig=rigs[aid];groups[aid]={}
 for lvl,tier in [(4,'MASTER'),(3,'HQ'),(2,'R0'),(1,'R1'),(0,'R2')]:
  B=Builder(j,S,lvl,P,kind);B.aid=aid;build_species(B)
  o=B.finish(aid+'_'+tier,tier,rig,HQMAT if tier in ('HQ','MASTER') else MOBILE)
  if tier=='HQ':decimate(o,8500)
  if tier=='R0':decimate(o,1500)
  if tier=='R1':decimate(o,460)
  if tier=='R2':decimate(o,184)
  o.data.calc_loop_triangles();groups[aid][tier]=o
  print("TERRESTRIAL_REALISTIC_LOD",aid,tier,len(o.data.loop_triangles),flush=True)
 manifest.append({'id':aid,'name':name,'profile':kind,'representative_length_scale_m':S,'triangles':{t:len(o.data.loop_triangles) for t,o in groups[aid].items()},'rig':rig.name,'bones':len(rig.data.bones),'native_clips':existing_actions[aid],'skin_materials':'Shared original 1024x1024 albedo/normal mobile; optional 2048x2048 albedo/normal HQ/source','geometry_detail':'Continuous closed axial body with species-distinct profile, sculpted foil fins, anatomically sized eyes and subtle mouth/gill features; ray continuous rounded disc with smoothly weighted wings.'})
# Canonical skeleton rest and native clip identity must be byte-for-byte semantically unchanged.
for spec in SPECS:create_native_actions(spec[0],spec)
for a,rig in rigs.items():
 for b in rig.data.bones:
  if b.name in bind_before[a]:assert bind_before[a][b.name]==[list(x) for x in b.matrix_local]
 assert set(existing_actions[a]).issubset({tr.name for tr in rig.animation_data.nla_tracks})
for a in manifest:
 a['rig_upgrade']=NEW_ACTIONS[a['id']];a['bones']=len(rigs[a['id']].data.bones);a['native_clips']=[tr.name for tr in rigs[a['id']].animation_data.nla_tracks]
bpy.ops.wm.save_as_mainfile(filepath=str(ROOT/'terrestrial_geometry_checkpoint.blend'),compress=True)
# Render actual improved assets with neutral studio lighting and actual texture materials.
scene.render.engine='CYCLES';scene.cycles.samples=32;scene.cycles.use_denoising=False
scene.world.use_nodes=True;scene.world.node_tree.nodes.get('Background').inputs['Color'].default_value=(.36,.43,.46,1);scene.world.node_tree.nodes.get('Background').inputs['Strength'].default_value=.55
scene.view_settings.view_transform='AgX';scene.render.resolution_x=640;scene.render.resolution_y=480;scene.render.resolution_percentage=100
scene.render.image_settings.file_format='PNG';scene.render.film_transparent=True
bpy.ops.object.light_add(type='AREA');key=bpy.context.object
bpy.ops.object.light_add(type='AREA');fill=bpy.context.object
bpy.ops.object.light_add(type='AREA');rim=bpy.context.object
bpy.ops.object.camera_add();cam=bpy.context.object;cam.data.type='ORTHO';scene.camera=cam
for rig in rigs.values():
 for tr in rig.animation_data.nla_tracks:tr.mute=True
 rig.animation_data.action=None
 for p in rig.pose.bones:p.matrix_basis.identity()
scene.frame_set(1)
R=ROOT/'preview';R.mkdir(exist_ok=True)
for aid,name,kind,S,*_ in SPECS:
 for tier in ('HQ','R0','R1'):
  for other,g in groups.items():
   for tn,o in g.items():
    o.hide_render=not(other==aid and tn==tier)
  target=Vector((-.02*S,0,(.38 if kind in ('cobra','squirrel') else .22)*S))
  if kind in ('bat','dragonfly','ant','termite'):loc=Vector((1.1*S,-1.8*S,2.1*S));ortho=1.6*S
  elif kind in ('python','cobra','worm'):loc=Vector((1.0*S,-2.25*S,1.55*S));ortho=1.6*S
  else:loc=Vector((.98*S,-2.60*S,1.14*S));ortho=(1.90 if kind in ('komodo','salamander','rat','squirrel') else 1.42)*S
  cam.location=loc;cam.rotation_euler=(target-loc).to_track_quat('-Z','Y').to_euler();cam.data.ortho_scale=ortho
  cam.data.clip_start=S*.001;cam.data.clip_end=S*50
  for lamp,pos,energy,size in [(key,(.8,-1.5,2.1),120,1.8),(fill,(-1.4,-.9,.65),42,1.3),(rim,(-.75,1.4,1.65),90,1.5)]:
   lamp.location=Vector(pos)*S;lamp.data.energy=energy*S*S;lamp.data.size=size*S;lamp.rotation_euler=(target-lamp.location).to_track_quat('-Z','Y').to_euler()
  scene.render.filepath=str(R/f'{aid}_{tier}.png');bpy.ops.render.render(write_still=True)
# Source opens with original R0 and all other LODs hidden; no unrelated subjects.
for a,g in groups.items():
 for tier,o in g.items():o.hide_render=(tier!='R0');o.hide_set(tier!='R0')
for rig in rigs.values():
 for tr in rig.animation_data.nla_tracks:tr.mute=False
scene.frame_set(1)
bpy.ops.wm.save_as_mainfile(filepath=str(ROOT/'Wildlife_Terrestrial_037_001.blend'),compress=True)
def export(tiers,filename):
 bpy.ops.object.select_all(action='DESELECT')
 for a,g in groups.items():
  for tier,o in g.items():
   if tier in tiers:o.hide_set(False);o.select_set(True)
  rigs[a].hide_set(False);rigs[a].select_set(True)
 bpy.ops.export_scene.gltf(filepath=str(ROOT/filename),export_format='GLB',use_selection=True,export_extras=True,export_animations=True,export_animation_mode='NLA_TRACKS',export_vertex_color='NONE')
export({'R0','R1','R2'},'Wildlife_Terrestrial_037_001.glb')
export({'HQ'},'Wildlife_Terrestrial_037_001_HQ.glb')
(ROOT/'manifest.json').write_text(json.dumps({'blender':bpy.app.version_string,'primary_count':len(manifest),'canonical_ids_unchanged':True,'canonical_original_rig_rest_preserved':True,'added_gait_joints_and_native_actions':NEW_ACTIONS,'assets':manifest},indent=2))
print('TERRESTRIAL_REALISTIC_REBUILD_COMPLETE',len(manifest),flush=True)
