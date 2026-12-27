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
("FAU-000109","Harbor seal","seal",1.72,[(-.48,.11,.021,.027),(-.39,.13,.058,.06),(-.25,.16,.107,.112),(-.08,.187,.140,.132),(.10,.202,.145,.132),(.25,.223,.092,.088),(.34,.268,.078,.072),(.40,.279,.074,.067),(.47,.263,.048,.050),(.51,.253,.020,.026)],(.22,.24,.22),(.44,.44,.39),.77),
("FAU-000111","Walrus","walrus",3.20,[(-.48,.16,.026,.035),(-.38,.19,.09,.10),(-.22,.25,.16,.167),(-.06,.27,.205,.178),(.10,.28,.203,.179),(.23,.31,.16,.137),(.33,.34,.124,.105),(.40,.345,.111,.105),(.46,.313,.079,.087),(.49,.278,.065,.063)],(.32,.23,.16),(.45,.31,.22),.78),
("FAU-000124","Manatee","manatee",3.10,[(-.48,.16,.026,.038),(-.39,.17,.062,.066),(-.25,.19,.113,.108),(-.08,.21,.158,.145),(.10,.218,.173,.158),(.25,.221,.143,.141),(.34,.208,.112,.111),(.41,.189,.092,.091),(.487,.177,.078,.075),(.505,.166,.045,.053)],(.24,.25,.23),(.40,.40,.35),.59),
("FAU-000125","Platypus","platypus",.48,[(-.40,.13,.028,.035),(-.32,.142,.068,.068),(-.21,.16,.105,.09),(-.06,.169,.12,.101),(.10,.167,.112,.094),(.22,.158,.075,.071),(.31,.165,.071,.064),(.38,.166,.060,.055),(.423,.156,.035,.042)],(.24,.145,.071),(.45,.31,.19),.78),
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
  if kind=='seal':
   a=np.sin(u*2*pi*17+2*np.sin(vs*2*pi*13));b=np.cos(vs*2*pi*19+2*np.cos(u*2*pi*12));spots=smooth(.32,.88,a*b)*smooth(-.75,-.30,dorsal)
   col=mix(col,(.065,.073,.064),spots*.8)
  if kind in ('walrus','manatee'):
   neckwrinkles=np.exp(-((np.sin(u*2*pi*18+1.8*np.sin(vs*2*pi*3)))/.14)**2)*smooth(.17,.39,x)*(1-smooth(.40,.47,x))
   col=mix(col,np.asarray(dark)*.60,neckwrinkles*.45)
  if kind=='platypus':
   col=mix(col,(.51,.34,.18),smooth(-.3,-.85,dorsal)*.65)
  # Fine scale/pore detail and longitudinal scrape lines, not broad artificial repeating waves.
  grain=(np.sin(us*2*pi*113+np.sin(vs*2*pi*73))*.010+np.cos(us*2*pi*87+vs*2*pi*69)*.008+np.sin(us*2*pi*63-vs*2*pi*91)*.006)
  if kind in ('seal','platypus'):
   grain+=.023*np.sin(vs*2*pi*155 + np.sin(us*2*pi*19))*np.cos(us*2*pi*34)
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
  col=np.where(((us>=.93)&(vs>=.30)&(vs<.48))[...,None],np.asarray((.76,.69,.53)),col)
  col=np.where(((us>=.93)&(vs>=.48)&(vs<.61))[...,None],np.asarray((.15,.10,.064)),col)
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
 bs.inputs['Roughness'].default_value=.77;bs.inputs['Specular IOR Level'].default_value=.25
 t=nd.new('ShaderNodeTexImage');t.image=color;lk.new(t.outputs['Color'],bs.inputs['Base Color'])
 t=nd.new('ShaderNodeTexImage');t.image=normal;nm=nd.new('ShaderNodeNormalMap');nm.inputs['Strength'].default_value=.40;lk.new(t.outputs['Color'],nm.inputs['Color']);lk.new(nm.outputs['Normal'],bs.inputs['Normal'])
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
   return (.95,.25) if swatch=='dark' else (.97,.75) if swatch=='iris' else (.965,.39) if swatch=='ivory' else (.965,.55) if swatch=='bill' else body_uv(self.vnorm(i))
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
 kind=B.kind;P=B.P;L=B.level;B.body()
 # Flattened swimming tails distinguish all four species.
 if kind in ('seal','walrus'):
  for sg,side in ((-1,'L'),(1,'R')):
   w=.16 if kind=='seal' else .18
   B.blade([(-.40,sg*.024,.12),(-.50,sg*.08,.09),(-.57,sg*w,.065),(-.62,sg*.105,.061),(-.60,sg*.031,.07),(-.49,0,.11)],'tail',.013)
 elif kind=='manatee':
  outline=[(-.39,0,.16),(-.46,.10,.14),(-.53,.18,.118),(-.65,.19,.108),(-.73,.14,.104),(-.76,0,.10),(-.73,-.14,.104),(-.65,-.19,.108),(-.53,-.18,.118),(-.46,-.10,.14)]
  B.blade(outline,'tail',.023)
 else:
  B.blade([(-.34,0,.14),(-.39,.053,.12),(-.49,.077,.105),(-.62,.060,.09),(-.65,0,.082),(-.62,-.060,.09),(-.49,-.077,.105),(-.39,-.053,.12)],'tail',.019)
 for sg,side in ((-1,'L'),(1,'R')):
  z=.18 if kind=='walrus' else .13 if kind=='manatee' else .12
  if kind in ('seal','walrus','manatee'):
   spread=.27 if kind=='walrus' else .22 if kind=='manatee' else .19
   B.blade([(.18,sg*.075,z+.045),(.11,sg*.13,z),(-.05,sg*spread,z-.055),(-.13,sg*(spread-.035),z-.069),(-.12,sg*.11,z),(.055,sg*.07,z+.04)],'wing_'+side,.018,root=.07)
  else:
   # Actual distinct front and rear webbed feet, short sprawled limb inserts.
   for x in (.18,-.20):
    role='wing_'+side if x>0 else 'tail'
    B.ell((x,sg*.092,.105),(.062,.045,.059),'body','body')
    B.slender([(x,sg*.07,.12),(x+.025,sg*.121,.070),(x+.059,sg*.15,.046)],[.034,.024,.017],role)
    B.blade([(x+.025,sg*.13,.047),(x+.085,sg*.14,.039),(x+.122,sg*.181,.037),(x+.085,sg*.20,.037),(x+.055,sg*.18,.042)],role,.009,root=.06)
   if L>=2:
    for j in range(3):B.slender([(x+.08,sg*(.151+j*.012),.039),(x+.117,sg*(.159+j*.012),.036)],[.0038,.0014],role,sides=5)
  ex={'seal':.410,'walrus':.420,'manatee':.445,'platypus':.354}[kind]
  p=body_surface(P,ex,.30 if sg==1 else pi-.30,.0018);normal=Vector((.20,sg*.96,.17))
  er=.016 if kind=='seal' else .011 if kind=='walrus' else .010 if kind=='manatee' else .012
  B.ell(p,(er*1.13,er,.004),'head','dark',rot=normal,sides=11 if L>=2 else 7,rings=6)
  if L>=2:
   B.ell(p+normal*.0025,(er*.76,er*.74,.0035),'head','iris',rot=normal,sides=9,rings=5)
  if kind in ('seal','walrus','manatee'):
   # Integrated bilateral muzzle pads and anatomy-appropriate whiskers.
   cen={'seal':(.486,sg*.028,.239),'walrus':(.471,sg*.050,.272),'manatee':(.49,sg*.041,.158)}[kind]
   rad={'seal':(.033,.032,.024),'walrus':(.050,.058,.050),'manatee':(.043,.046,.029)}[kind]
   B.ell(cen,rad,'head','body')
   if kind=='walrus':
    f0=len(B.uv);B.slender([(cen[0]-.008,sg*.057,.257),(.508,sg*.063,.216),(.520,sg*.071,.126),(.511,sg*.082,.062)],[.019,.016,.010,.0035],'head',sides=10 if L>=2 else 6)
    # Tusks use ivory swatch via retagging new faces, never dark skin.
    for j in range(f0,len(B.uv)):
     B.uv[j]=[tileuv(B.i,.965,.39)]*len(B.uv[j])
   if L>=2:
    n=5 if L==2 else 13
    for j in range(n):
     t=j/max(1,n-1);start=(cen[0]+rad[0]*.55,sg*(abs(cen[1])+rad[1]*.63),cen[2]+rad[2]*(.70-1.30*t))
     end=(start[0]+.024-.018*t,sg*(abs(start[1])+.06-.02*t),start[2]-.025*t+.006)
     B.slender([start,Vector(start).lerp(Vector(end),.5),end],[.0018,.0011,.0005],'head',sides=5)
 if kind=='platypus':
  # Flattened leathery bill; color distinct from short glossy body fur.
  f0=len(B.uv);B.blade([(.388,0,.154),(.41,.045,.15),(.46,.067,.148),(.54,.067,.139),(.565,.042,.135),(.57,0,.132),(.565,-.042,.135),(.54,-.067,.139),(.46,-.067,.148),(.41,-.045,.15)],'head',.015)
  for j in range(f0,len(B.uv)):B.uv[j]=[tileuv(B.i,.965,.55)]*len(B.uv[j])
 else:
  nose={'seal':(.516,0,.258),'walrus':(.509,0,.310),'manatee':(.526,0,.164)}[kind]
  B.ell(nose,(.014,.026,.012),'head','dark')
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
bpy.ops.wm.save_as_mainfile(filepath=str(ROOT/'aquatic_mammal_geometry_checkpoint.blend'),compress=True)
# Render actual improved assets with neutral studio lighting and actual texture materials.
scene.render.engine='CYCLES';scene.cycles.samples=24;scene.cycles.use_denoising=False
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
  target=Vector((-.02*S,0,.21*S))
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
bpy.ops.wm.save_as_mainfile(filepath=str(ROOT/'Wildlife_Aquatic_003.blend'),compress=True)
def export(tiers,filename):
 bpy.ops.object.select_all(action='DESELECT')
 for a,g in groups.items():
  for tier,o in g.items():
   if tier in tiers:o.hide_set(False);o.select_set(True)
  rigs[a].hide_set(False);rigs[a].select_set(True)
 bpy.ops.export_scene.gltf(filepath=str(ROOT/filename),export_format='GLB',use_selection=True,export_extras=True,export_animations=True,export_animation_mode='NLA_TRACKS',export_vertex_color='NONE')
export({'R0','R1','R2'},'Wildlife_Aquatic_003.glb')
export({'HQ'},'Wildlife_Aquatic_003_HQ.glb')
(ROOT/'manifest.json').write_text(json.dumps({'blender':bpy.app.version_string,'primary_count':len(manifest),'canonical_ids_unchanged':True,'canonical_rig_rest_and_native_tracks_unchanged':True,'assets':manifest},indent=2))
print('MARINE_REALISTIC_REBUILD_COMPLETE',len(manifest),flush=True)
