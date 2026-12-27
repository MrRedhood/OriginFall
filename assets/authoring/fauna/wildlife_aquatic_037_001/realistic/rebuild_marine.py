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
("FAU-000081","Dolphin","dolphin",2.60,[(-.47,.145,.018,.025),(-.42,.155,.029,.031),(-.32,.165,.044,.047),(-.20,.181,.075,.066),(-.06,.191,.104,.086),(.12,.199,.118,.090),(.23,.202,.106,.084),(.31,.195,.083,.068),(.36,.179,.046,.051),(.42,.166,.023,.034),(.49,.163,.022,.025),(.53,.161,.008,.012)],(.17,.22,.25),(.54,.57,.56),.44),
("FAU-000082","Orca","orca",6.70,[(-.48,.149,.019,.028),(-.41,.158,.039,.042),(-.32,.177,.070,.064),(-.17,.201,.115,.100),(.04,.213,.143,.123),(.21,.218,.144,.124),(.34,.204,.127,.106),(.44,.184,.086,.078),(.485,.176,.038,.050),(.50,.175,.008,.012)],(.019,.025,.027),(.79,.80,.76),.42),
("FAU-000083","Blue whale","blue",23.0,[(-.49,.145,.017,.024),(-.43,.153,.030,.033),(-.34,.170,.061,.055),(-.20,.188,.096,.079),(-.04,.205,.132,.104),(.13,.208,.143,.112),(.29,.193,.113,.103),(.40,.178,.078,.082),(.47,.168,.037,.049),(.50,.166,.008,.012)],(.13,.24,.31),(.41,.47,.48),.50),
("FAU-000084","Humpback whale","hump",13.0,[(-.49,.135,.021,.031),(-.41,.152,.041,.041),(-.32,.185,.078,.065),(-.14,.222,.147,.125),(.06,.225,.163,.138),(.22,.211,.143,.119),(.34,.194,.113,.094),(.43,.177,.068,.061),(.475,.166,.034,.039),(.50,.166,.009,.012)],(.09,.15,.18),(.55,.59,.56),.50),
("FAU-000085","Sperm whale","sperm",14.0,[(-.49,.137,.019,.026),(-.41,.151,.036,.038),(-.31,.171,.074,.062),(-.13,.198,.111,.094),(.07,.220,.143,.110),(.20,.238,.183,.119),(.32,.246,.181,.122),(.43,.244,.172,.114),(.477,.225,.145,.100),(.50,.207,.087,.076),(.515,.190,.016,.018)],(.23,.23,.21),(.40,.40,.36),.58),
("FAU-000086","Great white shark","white",4.60,[(-.48,.151,.015,.021),(-.40,.157,.027,.030),(-.30,.171,.046,.047),(-.16,.190,.079,.078),(.01,.211,.113,.098),(.18,.209,.112,.103),(.31,.195,.086,.081),(.40,.179,.053,.052),(.47,.170,.024,.032),(.505,.168,.005,.010)],(.19,.26,.29),(.71,.73,.67),.57),
("FAU-000088","Hammerhead shark","hammer",3.60,[(-.48,.154,.015,.019),(-.39,.160,.035,.035),(-.27,.180,.061,.056),(-.09,.198,.092,.084),(.10,.204,.105,.091),(.26,.194,.085,.076),(.35,.180,.063,.062),(.42,.170,.038,.059),(.46,.167,.011,.036)],(.21,.26,.20),(.64,.63,.55),.57),
("FAU-000089","Whale shark","whaleshark",9.00,[(-.48,.145,.019,.027),(-.39,.156,.040,.045),(-.29,.182,.075,.079),(-.10,.209,.119,.120),(.09,.224,.150,.142),(.26,.222,.145,.149),(.39,.205,.102,.133),(.46,.199,.067,.115),(.50,.190,.035,.106),(.51,.188,.009,.085)],(.12,.22,.26),(.69,.70,.61),.55),
("FAU-000090","Manta ray","manta",3.50,[],(.055,.100,.115),(.72,.74,.68),.53),
("FAU-000091","Stingray","stingray",1.35,[],(.26,.20,.13),(.61,.54,.39),.58),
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
 us,vs=np.meshgrid(np.linspace(0,1,tile,dtype=np.float32),np.linspace(0,1,tile,dtype=np.float32))
 for j,(aid,name,kind,S,P,dark,light,rough) in enumerate(SPECS):
  # first 76% U: body from caudal root to nose; last 24%: fin/pigment/eyes.
  u=clamp(us/.76);x=u*1.06-.52;th=vs*2*pi;dorsal=np.sin(th);side=np.abs(np.cos(th))
  if kind=='orca':
   ventral=smooth(-.18,-.50,dorsal+0.13*np.sin(20*x))
   eye=np.maximum(np.exp(-(((x-.302)/.079)**2+((side-.99)/.075)**2+((dorsal-.28)/.25)**2)*2.0),0)
   patch=np.maximum(smooth(.34,.66,eye),ventral)
   col=mix(dark,light,patch)
   saddle=np.exp(-((x+.145)/.13)**2)*smooth(.47,.92,dorsal)
   col=mix(col,(.27,.30,.29),saddle*.42)
  elif kind=='whaleshark':
   col=mix(dark,light,smooth(-.40,-.78,dorsal))
   # Staggered realistic pale pinspots, lightly irregular and separated.
   px=u*23.0;py=vs*20.;row=np.floor(py)
   dx=(px+(row%2)*.5)%1-.5;dy=py%1-.5
   jitter=.040*np.sin(np.floor(px)*2.9+row*3.7)
   spot=smooth(.235+jitter,.12+jitter,np.sqrt(dx**2+dy**2))*smooth(-.22,.12,dorsal)
   stripes=.06*(.5+.5*np.cos(px*2*pi))*smooth(-.1,.8,dorsal)
   col=mix(col,(.78,.78,.66),spot*.88+stripes)
  else:
   edge=(-.13 if kind in ('white','hammer') else -.28)
   pale=smooth(edge-.05,edge-.60,dorsal)
   col=mix(dark,light,pale)
   if kind=='hump':
    # pale ventral pleats, mottled belly, dark dorsal skin.
    col=mix(col,(.72,.69,.62),smooth(-.58,-.92,dorsal)*smooth(-.18,.30,x)*.35)
   if kind=='sperm':
    col=mix(col,(.39,.37,.32),smooth(.12,.48,x)*.23)
   if kind=='blue':
    m=(.5+.5*np.sin(u*46+np.sin(vs*29))*np.sin(vs*43+np.sin(u*30)))
    col=mix(col,(.29,.39,.44),m*.20)
   if kind in ('manta','stingray'):
    # Broad dorsal disc, ventral surface base pale.
    m=.12*(.5+.5*np.sin(u*53+3*np.sin(vs*39))*np.cos(vs*46+2*np.cos(u*36)))
    col=mix(col,np.asarray(dark)*.72,m)
  # Fine scale/pore detail and longitudinal scrape lines, not broad artificial repeating waves.
  grain=(np.sin(us*2*pi*113+np.sin(vs*2*pi*73))*.010+np.cos(us*2*pi*87+vs*2*pi*69)*.008+np.sin(us*2*pi*63-vs*2*pi*91)*.006)
  low=.013*np.sin(us*2*pi*7+2*np.sin(vs*2*pi*5))*np.cos(vs*2*pi*9+2*np.cos(us*2*pi*8))
  if kind in ('white','hammer','whaleshark','manta','stingray'):
   # Very fine placoid skin detail, directionally aligned but visually restrained.
   grain*=1.3
  col=np.clip(col+grain[...,None]+low[...,None],.004,.95)
  # Fin area: smooth dorsal to ventral pigment in first 14%, then mouth/eye swatches.
  fin=(us>=.78)&(us<.91);finshade=smooth(.40,.65,vs)
  fincol=mix(np.asarray(light)*.8,np.asarray(dark)*.88,finshade)
  col=np.where(fin[...,None],fincol,col)
  col=np.where((us>=.92)[...,None],np.asarray((.015,.013,.011)),col)
  col=np.where(((us>=.95)&(vs>.5))[...,None],np.asarray((.095,.074,.052)),col)
  # subtle ventral grooves of baleen whales, using pigment and fine relief.
  relief=grain
  if kind in ('blue','hump'):
   grooves=np.exp(-((np.sin(vs*2*pi*13))/.16)**2)*smooth(-.35,-.85,dorsal)*smooth(-.18,.22,x)
   relief=relief-.020*grooves
   col=np.clip(col-.025*grooves[...,None],.004,.95)
  gy,gx=np.gradient(relief);nv=np.stack((-gx*2.5,-gy*2.5,np.ones_like(gx)),axis=-1);nv/=np.linalg.norm(nv,axis=-1,keepdims=True)
  row,colidx=divmod(j,4);rgb[row*tile:(row+1)*tile,colidx*tile:(colidx+1)*tile,:3]=col
  norm[row*tile:(row+1)*tile,colidx*tile:(colidx+1)*tile,:3]=nv*.5+.5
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
MOBILE=material('Marine adult original skin — mobile atlas',1024)
HQMAT=material('Marine adult original skin — close atlas',2048)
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
def build_species(B):
 kind=B.kind;P=B.P;L=B.level
 cet=kind in ('dolphin','orca','blue','hump','sperm')
 if kind in ('manta','stingray'):
  manta=kind=='manta';B.ray_disc(manta)
  # Subtle raised eyes/spiracles integrated on upper disc. Small, not cartoon eyes.
  if L>=1:
   for s in (-1,1):
    c=(.245,s*.126,.224 if manta else .222)
    B.ell(c,(.014,.011,.006),'head','dark',rot=(.26,s*.70,.66))
    if L>=3:B.ell((c[0]+.004,c[1]+s*.008,c[2]+.002),(.006,.006,.004),'head','iris',rot=(.26,s*.70,.66))
  if manta:
   for s in (-1,1):
    B.blade([(.31,s*.085,.162),(.47,s*.135,.15),(.53,s*.105,.115),(.40,s*.09,.105)],'head',.026)
  # Tail tapers naturally and bends subtly; stingray longer whip.
  tail=[(-.37,0,.143),(-.48,.012,.124),(-.60,.027,.103),(-.74,.042,.085),(-.83,.055,.073)]
  if not manta:tail +=[(-.97,.067,.065),(-1.10,.090,.064)]
  B.slender(tail,[.035,.027,.019,.012,.007]+([] if manta else [.004,.0015]),'tail')
  if not manta and L>=2:B.slender([(-.73,.042,.085),(-.80,.048,.120),(-.86,.050,.122)],[.009,.005,.001],'tail',sides=5)
  return
 B.body()
 # True flukes in a horizontal plane on cetaceans; forked heterocercal tail on sharks.
 if cet:
  span={'dolphin':.20,'orca':.245,'blue':.215,'hump':.29,'sperm':.25}[kind]
  for s in (-1,1):
   B.blade([(-.421,0,.157),(-.457,s*.105,.154),(-.555,s*span,.153),(-.603,s*(span*.93),.150),(-.552,s*.065,.151),(-.503,0,.158)],'tail',.016 if kind!='hump' else .022)
 else:
  h=.19 if kind=='white' else .17 if kind=='hammer' else .20
  B.blade([(-.405,0,.156),(-.495,0,.218),(-.595,0,.17+h),(-.555,0,.195),(-.580,0,.107),(-.581,0,.018),(-.496,0,.093),(-.433,0,.124)],'tail',.018)
 # Dorsal fins distinct (sperm whale low knuckle rather than false shark fin).
 if kind=='orca':
  B.blade([(.175,0,.320),(.030,0,.341),(-.010,0,.665),(-.038,0,.620),(-.087,0,.420),(-.210,0,.307)],'body',.012)
 elif kind=='dolphin':
  B.blade([(.135,0,.277),(.045,0,.304),(-.045,0,.442),(-.080,0,.400),(-.105,0,.344),(-.178,0,.276)],'body',.009)
 elif kind=='blue':
  B.blade([(-.13,0,.292),(-.22,0,.310),(-.29,0,.359),(-.34,0,.327),(-.38,0,.229)],'body',.014)
 elif kind=='hump':
  B.blade([(-.09,0,.351),(-.17,0,.381),(-.245,0,.452),(-.31,0,.361),(-.33,0,.271)],'body',.016)
 elif kind=='sperm':
  B.blade([(-.12,0,.284),(-.21,0,.302),(-.28,0,.337),(-.35,0,.245)],'body',.028)
  if L>=2:
   for j in range(3):B.ell((-.32-.04*j,0,.227-.018*j),(.027,.022,.012),'body','body')
 else:
  h=.20 if kind=='white' else .20 if kind=='hammer' else .17
  B.blade([(.12,0,.277),(0,0,.320),(-.071,0,.34+h),(-.147,0,.384),(-.202,0,.268)],'body',.020)
  if L>=1:B.blade([(-.255,0,.232),(-.315,0,.294),(-.355,0,.265),(-.39,0,.204)],'body',.010)
 for s,side in ((-1,'L'),(1,'R')):
  span={'dolphin':.165,'orca':.21,'blue':.19,'hump':.42,'sperm':.16,'white':.23,'hammer':.25,'whaleshark':.23}[kind]
  pectoral=[(.145,s*.074,.172),(.092,s*.103,.148),(-.04,s*span,.107),(-.15 if kind!='hump' else -.30,s*(span*.93),.082),(-.13,s*.113,.127),(-.04,s*.074,.163)]
  if kind=='orca':pectoral=[(.18,s*.098,.177),(.13,s*.128,.14),(.035,s*.224,.10),(-.15,s*.245,.078),(-.19,s*.17,.106),(-.09,s*.100,.15)]
  B.blade(pectoral,'wing_'+side,.014 if kind in ('orca','hump') else .010,root=.078)
  if not cet:
   B.blade([(-.175,s*.052,.136),(-.253,s*.117,.098),(-.344,s*.094,.095),(-.294,s*.043,.128)],'body',.009)
  if kind=='hammer':
   # Genuine cephalofoil, broad flat rounded wing-shaped head rather than
   # disconnected spheres at eye stalks. Smooth shell merges into core head.
   B.blade([(.345,s*.015,.183),(.445,s*.13,.185),(.473,s*.235,.180),(.425,s*.250,.172),(.351,s*.205,.168),(.326,s*.07,.175)],'head',.034)
  if kind=='hump' and L>=2:
   # Leading-edge flipper tubercles, small actual rounded scallops.
   for k in range(3 if L==2 else 7):
    t=(k+1)/(4 if L==2 else 8)
    pt=Vector((.13,s*.10,.15)).lerp(Vector((-.10,s*.37,.102)),t)
    B.ell(pt,(.013,.009,.009),'wing_'+side,'body',sides=7 if L==2 else 14,rings=6)
  if L>=1:
   # Eye follows anatomical surface with small dark iris; no large toy ball.
   ex={'dolphin':.355,'orca':.37,'blue':.39,'hump':.385,'sperm':.30,'white':.389,'hammer':.442,'whaleshark':.46}[kind]
   theta=.15 if s==1 else pi-.15
   p=body_surface(P,ex,theta,.0018)
   if kind=='hammer':p=Vector((.438,s*.235,.188))
   if kind=='whaleshark':p=Vector((.463,s*.108,.211))
   normal=Vector((.20,s*.97,.08)).normalized()
   rad=.0075 if kind in ('blue','sperm','hump','whaleshark') else .010 if kind in ('dolphin','orca') else .009
   B.ell(p,(rad*1.22,rad,.0038),'head','dark',rot=normal,sides=10 if L>=2 else 7,rings=6)
   if L>=3:B.ell(p+normal*.003,(rad*.57,rad*.55,.0019),'head','iris',rot=normal,sides=12,rings=7)
  if L>=2:
   # Dark natural mouth seam follows the body, not floating rods.
   mouth_start={'dolphin':.31,'orca':.27,'blue':.27,'hump':.25,'sperm':.22,'white':.30,'hammer':.32,'whaleshark':.34}[kind]
   theta=-.37 if s>0 else pi+.37
   if kind in ('white','hammer'):theta=-.80 if s>0 else pi+.80
   if kind=='sperm':theta=-1.05 if s>0 else pi+1.05
   pts=[body_surface(P,flerp(k/7,mouth_start,P[-1][0]-.005),theta-.065*sin(pi*k/7) if s>0 else theta+.065*sin(pi*k/7),.0015) for k in range(8)]
   B.curve_skin(pts,.0018 if L>=3 else .0025,'head')
   if not cet:
    for j in range(5):
     x=.17-j*.021 if kind!='whaleshark' else .24-j*.028
     lo=-.53 if s>0 else pi+.53;hi=.34 if s>0 else pi-.34
     pts=[body_surface(P,x-.016*sin(pi*k/5),flerp(k/5,hi,lo),.0015) for k in range(6)]
     B.curve_skin(pts,.0027 if kind=='whaleshark' else .0016,'body')
   if kind=='hump':
    for k in range(4 if L==2 else 8):
     ex=.32+k*.016;theta=(.40+.12*sin(k)) if s>0 else pi-(.40+.12*sin(k));p=body_surface(P,ex,theta,0)
     B.ell(p,(.009,.008,.007),'head','body',sides=8,rings=5)
 if kind=='sperm':
  # Long narrow lower jaw beneath the huge forehead; integrate at posterior.
  B.blade([(.14,0,.084),(.28,.061,.074),(.49,.052,.095),(.50,0,.101),(.49,-.052,.095),(.28,-.061,.074)],'head',.023)

def active(ob):
 bpy.ops.object.select_all(action='DESELECT');ob.hide_set(False);ob.select_set(True);bpy.context.view_layer.objects.active=ob
def decimate(ob,target):
 if len(ob.data.polygons)<=target:return
 active(ob);mod=ob.modifiers.new('Measured Android triangle budget','DECIMATE');mod.ratio=target/len(ob.data.polygons)*.994
 bpy.ops.object.modifier_apply(modifier=mod.name)
 ob.data.calc_loop_triangles()
 if ob.vertex_groups:
  for v in ob.data.vertices:
   w=sorted([(g.group,g.weight) for g in v.groups if g.weight>1e-5],key=lambda x:-x[1])[:4]
   total=sum(x[1] for x in w);assert total>0
   for group in list(v.groups):ob.vertex_groups[group.group].remove([v.index])
   for idx,val in w:ob.vertex_groups[idx].add([v.index],val/total,'REPLACE')
 for p in ob.data.polygons:p.use_smooth=True
groups={};manifest=[]
for j,(aid,name,kind,S,P,dark,light,rough) in enumerate(SPECS):
 rig=rigs[aid];groups[aid]={}
 for lvl,tier in [(4,'MASTER'),(3,'HQ'),(2,'R0'),(1,'R1'),(0,'R2')]:
  B=Builder(j,S,lvl,P,kind);build_species(B)
  o=B.finish(aid+'_'+tier,tier,rig,HQMAT if tier in ('HQ','MASTER') else MOBILE)
  if tier=='HQ':decimate(o,8500)
  if tier=='R0':decimate(o,1500 if kind in ('hump','orca','manta','whaleshark') else 1400)
  if tier=='R1':decimate(o,460)
  if tier=='R2':decimate(o,184)
  o.data.calc_loop_triangles();groups[aid][tier]=o
  print("MARINE_LOD",aid,tier,len(o.data.loop_triangles),flush=True)
 manifest.append({'id':aid,'name':name,'profile':kind,'representative_length_scale_m':S,'triangles':{t:len(o.data.loop_triangles) for t,o in groups[aid].items()},'rig':rig.name,'bones':len(rig.data.bones),'native_clips':existing_actions[aid],'skin_materials':'Shared original 1024x1024 albedo/normal mobile; optional 2048x2048 albedo/normal HQ/source','geometry_detail':'Continuous closed axial body with species-distinct profile, sculpted foil fins, anatomically sized eyes and subtle mouth/gill features; ray continuous rounded disc with smoothly weighted wings.'})
# Canonical skeleton rest and native clip identity must be byte-for-byte semantically unchanged.
assert bind_before=={a:{b.name:[list(x) for x in b.matrix_local] for b in rig.data.bones} for a,rig in rigs.items()}
assert existing_actions=={a:[tr.name for tr in rig.animation_data.nla_tracks] for a,rig in rigs.items()}
bpy.ops.wm.save_as_mainfile(filepath=str(ROOT/'marine_geometry_checkpoint.blend'),compress=True)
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
  target=Vector((-.02*S,0,.17*S))
  if kind in ('manta','stingray'):loc=Vector((1.25*S,-1.55*S,2.45*S));ortho=2.08*S
  else:loc=Vector((.78*S,-2.60*S,1.07*S));ortho=(1.47 if kind=='orca' else 1.32)*S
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
bpy.ops.wm.save_as_mainfile(filepath=str(ROOT/'Wildlife_Aquatic_037_001.blend'),compress=True)
def export(tiers,filename):
 bpy.ops.object.select_all(action='DESELECT')
 for a,g in groups.items():
  for tier,o in g.items():
   if tier in tiers:o.hide_set(False);o.select_set(True)
  rigs[a].hide_set(False);rigs[a].select_set(True)
 bpy.ops.export_scene.gltf(filepath=str(ROOT/filename),export_format='GLB',use_selection=True,export_extras=True,export_animations=True,export_animation_mode='NLA_TRACKS',export_vertex_color='NONE')
export({'R0','R1','R2'},'Wildlife_Aquatic_037_001.glb')
export({'HQ'},'Wildlife_Aquatic_037_001_HQ.glb')
(ROOT/'manifest.json').write_text(json.dumps({'blender':bpy.app.version_string,'primary_count':len(manifest),'canonical_ids_unchanged':True,'canonical_rig_rest_and_native_tracks_unchanged':True,'assets':manifest},indent=2))
print('MARINE_REALISTIC_REBUILD_COMPLETE',len(manifest),flush=True)
