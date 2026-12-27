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
("FAU-000092","Tuna","tuna",1.45,[(-.47,.145,.018,.017),(-.37,.156,.037,.031),(-.24,.181,.066,.050),(-.06,.197,.111,.082),(.15,.200,.113,.097),(.29,.182,.082,.073),(.40,.170,.048,.043),(.48,.167,.016,.021),(.50,.166,.004,.008)],(.09,.18,.26),(.67,.69,.62),.48),
("FAU-000093","Salmon","salmon",.72,[(-.46,.15,.014,.018),(-.36,.165,.034,.032),(-.20,.187,.068,.050),(-.01,.201,.113,.083),(.18,.199,.114,.079),(.31,.185,.083,.061),(.42,.167,.043,.036),(.50,.163,.006,.012)],(.19,.26,.24),(.64,.59,.52),.53),
("FAU-000095","Carp","carp",.50,[(-.45,.161,.019,.019),(-.33,.174,.048,.039),(-.17,.210,.116,.066),(.00,.237,.169,.091),(.18,.222,.149,.100),(.32,.189,.092,.078),(.42,.165,.054,.047),(.49,.152,.022,.030),(.51,.152,.009,.016)],(.28,.23,.095),(.62,.54,.29),.59),
("FAU-000096","Catfish","catfish",.63,[(-.48,.149,.015,.019),(-.37,.157,.040,.038),(-.22,.174,.071,.067),(-.02,.186,.092,.096),(.18,.190,.106,.128),(.33,.174,.083,.133),(.44,.165,.052,.119),(.51,.158,.012,.073)],(.18,.17,.105),(.52,.45,.30),.58),
("FAU-000098","Electric eel","eel",1.4,[(-.59,.145,.008,.007),(-.44,.151,.020,.020),(-.25,.166,.037,.033),(-.03,.175,.052,.047),(.18,.175,.061,.048),(.36,.171,.058,.043),(.48,.170,.042,.034),(.55,.168,.012,.019),(.58,.167,.005,.008)],(.13,.145,.075),(.38,.35,.19),.64),
("FAU-000099","Seahorse","seahorse",.15,[],(.30,.18,.075),(.58,.40,.19),.67),
("FAU-000100","Clownfish","clown",.095,[(-.34,.15,.012,.015),(-.27,.166,.053,.034),(-.15,.181,.109,.058),(-.015,.202,.154,.079),(.14,.201,.151,.082),(.25,.180,.089,.058),(.33,.163,.033,.031),(.36,.160,.006,.009)],(.73,.19,.025),(.93,.88,.72),.50),
("FAU-000104","Octopus","octopus",.78,[],(.27,.11,.055),(.59,.30,.17),.50),
("FAU-000105","Squid","squid",.61,[],(.39,.22,.15),(.68,.45,.32),.47),
("FAU-000107","Jellyfish","jelly",.39,[],(.40,.55,.61),(.69,.78,.79),.38),
("FAU-000108","Sea turtle","seaturtle",.90,[(-.38,.17,.013,.029),(-.31,.18,.063,.11),(-.18,.209,.135,.201),(-.03,.227,.163,.245),(.13,.220,.139,.230),(.23,.196,.085,.172),(.30,.178,.035,.078),(.33,.171,.009,.025)],(.19,.16,.070),(.50,.40,.20),.65),
("FAU-000112","Crab","crab",.22,[],(.26,.14,.072),(.50,.30,.14),.62),
("FAU-000113","Lobster","lobster",.35,[],(.11,.15,.086),(.32,.27,.13),.68),
("FAU-000114","Shrimp","shrimp",.10,[],(.49,.37,.28),(.70,.52,.41),.55),
("FAU-000116","Starfish","starfish",.26,[],(.47,.14,.040),(.70,.31,.11),.83),
("FAU-000123","Axolotl","axolotl",.24,[(-.40,.13,.022,.019),(-.30,.147,.050,.039),(-.15,.169,.077,.067),(.03,.182,.093,.090),(.19,.183,.100,.104),(.31,.169,.076,.098),(.40,.156,.038,.064),(.43,.153,.009,.019)],(.13,.12,.080),(.36,.29,.17),.61),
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
  u=clamp(U/.76);x=u*1.06-.52;th=V*2*pi;dorsal=np.sin(th);side=np.abs(np.cos(th))
  col=mix(dark,light,smooth(-.15,-.74,dorsal))
  scale=1.0 if kind in ('carp','salmon','clown','tuna') else 0.
  px=u*(27 if kind=='carp' else 43);py=V*(37 if kind=='carp' else 58);yy=py%1;xx=(px+.5*(np.floor(py)%2))%1-.5
  sc=np.exp(-((np.abs(xx)-.48*np.sqrt(np.maximum(.03,1-(yy-.35)**2)))/.046)**2)
  grain=(np.sin(U*2*pi*101+np.sin(V*2*pi*39))*.008+np.cos(U*2*pi*87+V*2*pi*61)*.006)
  relief=grain-.013*sc*scale
  col=np.clip(col+relief[...,None],.004,.95)
  if kind=='salmon':
   dots=(np.cos(u*2*pi*24+3*np.sin(V*2*pi*7))*np.cos(V*2*pi*18)>.70)*smooth(.0,.5,dorsal)
   col=mix(col,(.048,.061,.051),dots*.70)
  if kind=='carp':col=mix(col,(.23,.19,.09),sc*.28)
  if kind=='clown':
   band=np.maximum.reduce([np.exp(-((x-v)/w)**6) for v,w in [(.187,.037),(-.018,.035),(-.251,.022)]])
   border=np.maximum.reduce([np.exp(-((x-v)/w)**6) for v,w in [(.187,.051),(-.018,.049),(-.251,.036)]])
   col=mix(dark,(.025,.022,.017),smooth(.12,.49,border))
   col=mix(col,(.91,.88,.76),smooth(.34,.70,band))
  if kind in ('catfish','eel','axolotl','seahorse'):
   mott=.5+.5*np.sin(u*2*pi*17+3*np.sin(V*2*pi*5))*np.cos(V*2*pi*13+np.sin(u*2*pi*7))
   col=mix(col,light,mott*.15)
  if kind=='axolotl':
   dots=(np.cos(u*2*pi*31)*np.cos(V*2*pi*27+np.sin(u*2*pi*10))>.73)
   col=mix(col,(.40,.33,.18),dots*.48)
  if kind in ('octopus','squid'):
   chromat=(np.sin(u*2*pi*34+np.sin(V*2*pi*22))*np.cos(V*2*pi*31+np.sin(u*2*pi*19))>.38)
   col=mix(col,light,chromat*.30)
  if kind=='seaturtle':
   # Organic scute pattern, radial radiating outlines, subdued olive-brown shell.
   sx=u*7.2;sy=V*6;dx=(sx+.5*(np.floor(sy)%2))%1-.5;dy=sy%1-.5
   edge=np.maximum(abs(dx)*.93,np.maximum(abs(dy)*.87,abs(dx*.57+dy*.62)))
   seam=smooth(.30,.49,edge)*smooth(-.25,.35,dorsal)
   mark=.5+.5*np.sin(sx*2*pi*3+sy*2*pi*2)
   col=mix(col,light,.18*mark*smooth(-.25,.35,dorsal))
   col=mix(col,(.066,.053,.024),seam*.67);relief-=.018*seam
  if kind in ('crab','lobster','shrimp','starfish'):
   spots=.5+.5*np.sin(u*2*pi*38+V*2*pi*15)*np.cos(V*2*pi*43+u*2*pi*12)
   col=mix(col,light,spots*.19)
   if kind=='starfish':relief+=.016*spots
  fin=(U>=.78)&(U<.91);fincol=mix(np.asarray(light)*.86,np.asarray(dark)*.86,smooth(.35,.63,V))
  if kind=='clown':fincol=mix(dark,(.055,.035,.02),smooth(.78,.99,(U-.78)/.13)*.8)
  if kind=='axolotl':fincol=mix((.51,.20,.16),(.20,.085,.06),smooth(.32,.74,V))
  col=np.where(fin[...,None],fincol,col)
  col=np.where((U>=.92)[...,None],np.asarray((.015,.013,.011)),col)
  col=np.where(((U>=.95)&(V>.5))[...,None],np.asarray((.11,.080,.047)),col)
  gy,gx=np.gradient(relief);nv=np.stack((-gx*2.8,-gy*2.8,np.ones_like(gx)),axis=-1);nv/=np.linalg.norm(nv,axis=-1,keepdims=True)
  row,co=divmod(j,4);rgb[row*tile:(row+1)*tile,co*tile:(co+1)*tile,:3]=col;norm[row*tile:(row+1)*tile,co*tile:(co+1)*tile,:3]=nv*.5+.5
  if kind=='jelly':
   rgb[row*tile:(row+1)*tile,co*tile:(co+1)*tile,3]=.43+.15*np.sin(u*2*pi*8)**2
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
MOBILE=material('Aquatic adult original skin — mobile atlas',1024)
HQMAT=material('Aquatic adult original skin — close atlas',2048)
def translucent(base):
 m=base.copy();m.name=base.name+' translucent jelly';m.surface_render_method='BLENDED'
 nd=m.node_tree.nodes;lk=m.node_tree.links;bs=nd.get('Principled BSDF');tx=next(x for x in nd if x.type=='TEX_IMAGE' and 'albedo' in x.image.name)
 lk.new(tx.outputs['Alpha'],bs.inputs['Alpha']);bs.inputs['Roughness'].default_value=.40
 return m
JELLY_MOBILE=translucent(MOBILE);JELLY_HQ=translucent(HQMAT)
def matte(base):
 m=base.copy();m.name=base.name+' matte biological surface';bs=m.node_tree.nodes.get('Principled BSDF');bs.inputs['Roughness'].default_value=.75;bs.inputs['Specular IOR Level'].default_value=.25;return m
MATTE_MOBILE=matte(MOBILE);MATTE_HQ=matte(HQMAT)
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
  def uv(x,k):return (max(0,min(.76,(x+.52)/1.06*.76)),k/n)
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
def sweep3(B,pts,radii,role='body',slot='skin',sides=None,blendroot=False):
 # Smooth tubular appendage with actual anatomy path, taper, and skin texture.
 n=sides or [6,8,12,20,38][B.level];V=[Vector(p) for p in pts];sub=[1,1,2,4,7][B.level];PP=[];RR=[]
 for j in range(len(V)-1):
  a,b=V[j],V[j+1];pre=V[max(0,j-1)];post=V[min(len(V)-1,j+2)]
  for k in range(sub):
   t=k/sub;PP.append(.5*((2*a)+(-pre+b)*t+(2*pre-5*a+4*b-post)*t*t+(-pre+3*a-3*b+post)*t*t*t))
   r0=radii[j] if isinstance(radii[j],tuple) else (radii[j],radii[j]);r1=radii[j+1] if isinstance(radii[j+1],tuple) else (radii[j+1],radii[j+1]);RR.append(tuple(flerp(t,a,b) for a,b in zip(r0,r1)))
 PP.append(V[-1]);r=radii[-1];RR.append(r if isinstance(r,tuple) else (r,r));rows=[]
 def uv(t,k):
  if slot=='dark':return (.95,.25)
  if slot=='accent':return (.84,.28)
  return (.08+.62*t,k/n)
 for j,(p,(r,w)) in enumerate(zip(PP,RR)):
  tangent=(PP[min(j+1,len(PP)-1)]-PP[max(0,j-1)]).normalized();a=tangent.cross(Vector((0,1,0))).normalized()
  if a.length<.08:a=tangent.cross(Vector((0,0,1))).normalized()
  b=tangent.cross(a).normalized();t=j/(len(PP)-1);row=[]
  for k in range(n):
   th=k*2*pi/n;pos=p+a*r*cos(th)+b*w*sin(th)
   if blendroot and role!='body':
    z=sm(t*3+.15);weight={'body':1-z,role:z}
   elif role=='profile':weight=B.body_weights(pos)
   else:weight={role:1}
   row.append(B.point(pos,weight))
  rows.append(row)
 for j in range(len(rows)-1):
  t=j/(len(rows)-1);tt=(j+1)/(len(rows)-1)
  for k in range(n):
   k1=(k+1)%n;a,b,c,d=rows[j][k],rows[j][k1],rows[j+1][k1],rows[j+1][k]
   B.tri(a,b,c,[uv(t,k),uv(t,k+1),uv(tt,k+1)]);B.tri(a,c,d,[uv(t,k),uv(tt,k+1),uv(tt,k)])
 for j in (0,len(rows)-1):
  p=PP[j];weight=B.body_weights(p) if role=='profile' else {role:1};m=B.point(p,weight)
  for k in range(n):B.tri(m,rows[j][k],rows[j][(k+1)%n],[uv(j/(len(rows)-1),k+.5),uv(j/(len(rows)-1),k),uv(j/(len(rows)-1),k+1)])
def sucker(B,p,r,role):
 # Sculpted shallow cupped circles with depressed center, not bead spheres.
 p=Vector(p);n=8 if B.level<4 else 14;rings=[]
 for radius,z in ((r,.0),(r*.75,-r*.20),(r*.42,-r*.18),(r*.18,-r*.04)):
  rings.append([B.point(p+Vector((radius*cos(2*pi*k/n),radius*sin(2*pi*k/n),z)),{role:1}) for k in range(n)])
 for j in range(3):
  for k in range(n):
   k1=(k+1)%n;a,b,c,d=rings[j][k],rings[j][k1],rings[j+1][k1],rings[j+1][k]
   B.tri(a,b,c,[(.84,.26)]*3);B.tri(a,c,d,[(.84,.26)]*3)
 center=B.point(p,{role:1})
 for k in range(n):B.tri(center,rings[-1][k],rings[-1][(k+1)%n],[(.84,.26)]*3)
def fish_body(B):
 kind=B.kind;P=B.P;L=B.level;B.body()
 if kind=='eel':
  # Continuous eel-shaped anal fin, not a separate fish tail.
  B.blade([(-.55,0,.137),(-.34,0,.118),(-.11,0,.105),(.13,0,.108),(.31,0,.125),(.17,0,.072),(-.13,0,.061),(-.40,0,.087),(-.57,0,.125)],'body',.007)
 elif kind=='clown':
  B.blade([(-.27,0,.154),(-.39,0,.238),(-.46,0,.222),(-.47,0,.155),(-.45,0,.074),(-.35,0,.068),(-.285,0,.123)],'tail',.012)
  B.blade([(.13,0,.322),(.065,0,.390),(-.055,0,.396),(-.19,0,.337),(-.25,0,.228),(-.12,0,.293),(.08,0,.320)],'body',.012)
 elif kind=='tuna':
  B.blade([(-.404,0,.153),(-.51,0,.242),(-.61,0,.344),(-.566,0,.180),(-.595,0,.002),(-.494,0,.098),(-.435,0,.122)],'tail',.010)
  B.blade([(.10,0,.303),(-.03,0,.425),(-.08,0,.362),(-.18,0,.270)],'body',.010)
  B.blade([(-.14,0,.258),(-.21,0,.347),(-.25,0,.29),(-.29,0,.216)],'body',.010)
  if L>=2:
   for j in range(4):
    x=-.27-.036*j;B.blade([(x,0,.217-.01*j),(x-.026,0,.250-.017*j),(x-.041,0,.201-.010*j)],'body',.005)
 elif kind=='carp':
  B.blade([(-.35,0,.173),(-.48,0,.311),(-.57,0,.257),(-.51,0,.17),(-.56,0,.062),(-.45,0,.083),(-.37,0,.143)],'tail',.016)
  B.blade([(.14,0,.330),(.075,0,.421),(-.035,0,.391),(-.22,0,.296),(-.28,0,.238),(-.13,0,.30)],'body',.011)
 elif kind=='catfish':
  B.blade([(-.40,0,.153),(-.52,0,.273),(-.57,0,.240),(-.53,0,.165),(-.58,0,.058),(-.46,0,.097)],'tail',.012)
  B.blade([(.15,0,.284),(.03,0,.395),(-.105,0,.275)],'body',.009)
 elif kind=='salmon':
  B.blade([(-.38,0,.15),(-.53,0,.288),(-.49,0,.18),(-.57,0,.047),(-.44,0,.098)],'tail',.012)
  B.blade([(.06,0,.30),(-.05,0,.421),(-.17,0,.294),(-.23,0,.250)],'body',.010)
  B.blade([(-.26,0,.242),(-.31,0,.29),(-.37,0,.211)],'body',.007)
 if kind!='eel':
  for s,side in ((-1,'L'),(1,'R')):
   B.blade([(.14,s*.066,.160),(.00,s*.19,.09),(-.17,s*.151,.07),(-.04,s*.066,.13)],'wing_'+side,.012,root=.063)
   B.blade([(-.18,s*.038,.13),(-.28,s*.089,.061),(-.34,s*.045,.10)],'body',.007)
 for s,side in ((-1,'L'),(1,'R')):
  theta=.18 if s>0 else pi-.18;ex=.29 if kind=='clown' else .43 if kind=='eel' else .39 if kind=='catfish' else .40
  p=body_surface(P,ex,theta,.0015);rad=.011 if kind!='clown' else .018
  if L>=1:B.ell(p,(rad*1.25,rad,.004),'head','dark',rot=(.25,s*.95,.05),sides=10 if L>=2 else 7,rings=6)
  if L>=3:B.ell(p+Vector((.001,s*.003,.0)),(rad*.50,rad*.52,.002),'head','iris',rot=(.25,s*.95,.05),sides=9,rings=5)
  if L>=2:
   # Operculum seam on sides (single curved fish gill cover), tiny mouth.
   gx=.15 if kind=='clown' else .28
   pts=[body_surface(P,gx-.034*sin(pi*k/6),flerp(k/6,.58 if s>0 else pi-.58,-.78 if s>0 else pi+.78),.001) for k in range(7)]
   if kind!='eel':B.curve_skin(pts,.002,'body')
   p=[body_surface(P,flerp(k/5,P[-1][0]-.075,P[-1][0]-.007),-.37 if s>0 else pi+.37,.0015) for k in range(6)]
   B.curve_skin(p,.0017,'head')
  if kind in ('catfish','carp'):
   if kind=='catfish':
    for j in range(3 if L>=2 else 1):
     length=.25-.045*j;sweep3(B,[(.45,s*.071,.159),(.52+length*.30,s*(.09+j*.021),.136-j*.018),(.49+length,s*(.16+j*.03),.108-j*.017)],[.009,.006,.001],'head','accent',sides=5)
   else:sweep3(B,[(.49,s*.029,.151),(.54,s*.046,.138),(.59,s*.057,.127)],[.006,.004,.001],'head','accent',sides=4)
def sea_horse(B):
 L=B.level
 # Bony raised ring segments along the distinctive seahorse trunk, coronet,
 # curled grasping tail and angular horse-shaped snout.
 pts=[(-.19,0,.28),(-.16,0,.34),(-.11,0,.40),(-.085,0,.46),(-.08,0,.52),(-.10,0,.58),(-.12,0,.64),(-.11,0,.68),(-.07,0,.725),(-.018,0,.765)]
 rr=[(.052,.064),(.071,.075),(.101,.088),(.111,.095),(.114,.085),(.102,.076),(.074,.058),(.064,.052),(.053,.048),(.038,.043)]
 # Raised dermal plate ridges around the trunk: repeated cross-section tension.
 if L>=2:
  pp=[];rs=[]
  for k in range(len(pts)-1):
   a,b=Vector(pts[k]),Vector(pts[k+1]);r0=np.asarray(rr[k]);r1=np.asarray(rr[k+1])
   for j in range(3):
    t=j/3;pp.append(tuple(a.lerp(b,t)));r=r0*(1-t)+r1*t
    r*=1.065 if j==1 else .98;rs.append(tuple(r))
  pp.append(pts[-1]);rs.append(rr[-1]);pts,rr=pp,rs
 sweep3(B,pts,rr,'profile',sides=12 if L<3 else 22)
 # Profiled head continuous from the angular crest to the hollow narrow mouth.
 sweep3(B,[(-.063,0,.731),(-.014,0,.775),(.054,0,.761),(.109,0,.735),(.185,0,.708),(.237,0,.694)],[(.050,.051),(.070,.063),(.063,.056),(.038,.037),(.022,.023),(.010,.013)],'head')
 tail=[(-.19,0,.31),(-.24,0,.19),(-.31,.018,.10),(-.41,.032,.100),(-.48,.037,.159),(-.47,.044,.238),(-.40,.044,.282),(-.34,.040,.25),(-.339,.035,.202),(-.37,.030,.180)]
 sweep3(B,tail,[.060,.050,.040,.032,.025,.019,.015,.011,.008,.003],'tail')
 for sg,side in ((-1,'L'),(1,'R')):
  if L>=1:B.ell((.065,sg*.054,.775),(.008,.006,.004),'head','dark',rot=(.2,sg*.95,.15),sides=8,rings=5)
  B.blade([(-.108,sg*.030,.49),(-.223,sg*.047,.47),(-.255,sg*.046,.36),(-.127,sg*.032,.35)],'wing_'+side,.003,root=.01)
 if L>=2:
  for j in range(6 if L<4 else 13):
   z=.33+j*(.34/(6 if L<4 else 13));x=-.16-.015*sin(j*.8)
   sweep3(B,[(x,0,z),(x-.046,0,z+.020)],[.015,.002],'body',sides=5)
  for j in range(3):
   x=-.04+j*.027;z=.795+.008*sin(j)
   sweep3(B,[(x,0,z),(x-.015,0,z+.058-j*.008)],[.020,.002],'head',sides=6)
def cephalopod(B,squid):
 L=B.level
 if squid:
  # elongated pointed spindle mantle; fins flare at posterior, not at head.
  P=[(-.55,.205,.008,.009),(-.43,.213,.071,.068),(-.21,.205,.113,.113),(.02,.181,.104,.103),(.18,.159,.068,.079),(.22,.155,.014,.028)]
  B.P=P;B.body()
  B.ell((.24,0,.157),(.104,.097,.072),'head','body')
  for s,side in ((-1,'L'),(1,'R')):
   B.blade([(-.50,s*.016,.212),(-.38,s*.17,.179),(-.17,s*.13,.161),(-.12,s*.035,.182)],'body',.011)
 else:
  # Rounded octopus mantle subtly elongated behind head and smooth muscular web.
  B.ell((-.08,0,.245),(.244,.178,.181),'body','body',sides=[8,12,18,32,56][L],rings=[5,8,13,22,36][L])
  B.ell((.125,0,.19),(.139,.138,.104),'head','body',sides=[8,12,18,30,50][L],rings=[5,8,12,20,32][L])
 for s,side in ((-1,'L'),(1,'R')):
  c=(.287 if squid else .196,s*(.076 if squid else .115),.178 if squid else .235)
  if L>=1:
   B.ell(c,(.019,.014,.008),'head','iris',rot=(.23,s*.96,.10),sides=12,rings=6)
   B.ell(Vector(c)+Vector((0,s*.007,.001)),(.012,.008,.004),'head','dark',rot=(.23,s*.96,.10),sides=10,rings=5)
 for j in range(8):
  a=j*2*pi/8;sg=1 if sin(a)>0 else -1;role='wing_'+('L' if sg>0 else 'R')
  if squid:
   pts=[(.26,.068*sin(a),.124+.055*cos(a)),(.36,.10*sin(a),.111+.050*cos(a)),(.48,.135*sin(a),.083+.040*cos(a)),(.60+.06*cos(a),.17*sin(a),.060+.025*cos(a)),(.68+.075*cos(a),.20*sin(a),.041+.015*cos(a))]
   rad=[.034,.028,.020,.011,.002]
  else:
   pts=[(.10+.092*cos(a),.12*sin(a),.15),(.15+.19*cos(a),.23*sin(a),.11),(.19+.30*cos(a+.17),.32*sin(a+.17),.058),(.25+.40*cos(a+.19),.43*sin(a+.19),.04),(.27+.48*cos(a+.34),.46*sin(a+.34),.022+.017*sin(j*1.8))]
   rad=[.054,.046,.035,.020,.0025]
  sweep3(B,pts,rad,role,blendroot=True)
  if L>=3:
   for k in range(4 if L==3 else 10):
    t=(k+1)/(5 if L==3 else 11);p=Vector(pts[0]).lerp(Vector(pts[-2]),t);p.z-=.025*(1-.50*t);sucker(B,p,.013*(1-.55*t),role)
 if squid:
  for s,side in ((-1,'L'),(1,'R')):
   sweep3(B,[(.27,s*.05,.15),(.44,s*.08,.13),(.62,s*.14,.10),(.82,s*.19,.08),(.89,s*.20,.061)],[.025,.018,.013,.017,.003],'wing_'+side,blendroot=True)
def jellyfish(B):
 L=B.level;n=[12,18,28,48,80][L];rings=[3,5,8,14,26][L]
 # Transparent, domed bell with concave underside and narrow rounded edge.
 rim=[]
 for j in range(rings+1):
  t=j/rings;a=pi*.50*t;r=.37*sin(a);z=.46+.23*cos(a)
  if j==0:r=.003
  row=[]
  for k in range(n):
   q=2*pi*k/n;rr=r*(1+.025*cos(q*8));row.append(B.point((rr*cos(q),rr*sin(q),z+.009*cos(q*8)*t*t),{'body':1}))
  rim.append(row)
 for j in range(rings):
  for k in range(n):
   k1=(k+1)%n
   for f in [(rim[j][k],rim[j][k1],rim[j+1][k1]),(rim[j][k],rim[j+1][k1],rim[j+1][k])]:B.tri(*f,[(.23,.20)]*3)
 prev=rim[-1]
 for j in range(1,rings+1):
  t=j/rings;r=.37*cos(t*pi/2);z=.46+.09*sin(t*pi/2)
  if j==rings:r=.004
  cur=[B.point((r*cos(2*pi*k/n),r*sin(2*pi*k/n),z),{'body':1}) for k in range(n)]
  for k in range(n):
   k1=(k+1)%n
   for f in [(prev[k],prev[k1],cur[k1]),(prev[k],cur[k1],cur[k])]:B.tri(*f,[(.30,.31)]*3)
  prev=cur
 for j in range([5,8,12,24,48][L]):
  a=j*2*pi/([5,8,12,24,48][L]);r=.33;side='L' if sin(a)>0 else 'R'
  pts=[(r*cos(a),r*sin(a),.46),(.29*cos(a+.10),.29*sin(a+.10),.32),(.22*cos(a-.15),.22*sin(a-.15),.16),(.18*cos(a+.16),.18*sin(a+.16),-.06-.04*cos(j))]
  sweep3(B,pts,[.009,.007,.004,.0009],'wing_'+side,'accent',sides=5)
 for j in range(4 if L>=1 else 2):
  a=j*pi/2;pts=[(.075*cos(a),.075*sin(a),.51),(.09*cos(a+.3),.09*sin(a+.3),.33),(.085*cos(a-.4),.085*sin(a-.4),.16),(.10*cos(a+.4),.10*sin(a+.4),.06)]
  sweep3(B,pts,[.041,.032,.019,.003],'tail','accent',sides=6)
def turtle(B):
 L=B.level;B.body()
 # Distinct scute shell profile and plastron, four broad swimming flippers.
 B.ell((-.025,0,.122),(.29,.218,.046),'body','body',sides=[8,12,18,32,56][L],rings=[4,6,10,15,24][L])
 sweep3(B,[(.245,0,.170),(.337,0,.178),(.407,0,.185),(.478,0,.181)],[.065,.073,.069,.039],'head',blendroot=True)
 B.ell((.428,0,.184),(.089,.065,.054),'head','body')
 for s,side in ((-1,'L'),(1,'R')):
  B.blade([(.17,s*.152,.177),(.09,s*.33,.154),(-.14,s*.49,.105),(-.27,s*.36,.102),(-.15,s*.21,.151)],'wing_'+side,.017,root=.135)
  B.blade([(-.23,s*.12,.160),(-.36,s*.27,.116),(-.50,s*.20,.098),(-.37,s*.092,.140)],'body',.015)
  if L>=1:B.ell((.456,s*.054,.205),(.012,.009,.007),'head','dark',rot=(.30,s*.92,.15),sides=8,rings=5)
  if L>=2:B.curve_skin([(.48,s*.035,.168),(.515,s*.022,.159),(.524,s*.013,.158)],.002,'head')
 if L>=3:
  for k in range(4):
   x=-.27+.13*k;pts=[body_surface(B.P,x+.024*sin(pi*j/10),.33+j*2.48/10,.003) for j in range(11)]
   B.curve_skin(pts,.0018,'body')
 sweep3(B,[(-.36,0,.158),(-.44,0,.143),(-.48,.015,.125)],[.029,.019,.003],'tail')
def crust(B,kind):
 L=B.level;crab=kind=='crab';shrimp=kind=='shrimp'
 if crab:
  B.P=[(-.31,.161,.012,.030),(-.26,.174,.054,.190),(-.15,.188,.084,.270),(.0,.188,.082,.302),(.12,.177,.073,.287),(.23,.164,.047,.218),(.28,.160,.012,.147)]
  B.body()
  if L>=2:
   for sg in (-1,1):
    for j in range(5):
     x=-.20+j*.075;y=sg*(.24+.045*sin(j*pi/5))
     sweep3(B,[(x,y,.17),(x+.028,y+sg*.035,.168)],[.013,.0018],'body',sides=5)
 else:
  B.ell((.08,0,.19),(.215,.109,.098),'body','body',sides=[8,12,18,32,56][L],rings=[5,8,13,22,34][L])
  points=[(-.07,0,.176),(-.17,0,.176),(-.27,0,.157),(-.36,0,.123),(-.44,0,.08),(-.48,0,.032)]
  if shrimp:points=[(-.09,0,.18),(-.19,0,.184),(-.29,0,.177),(-.38,0,.130),(-.40,0,.072),(-.34,0,.030)]
  for j,p in enumerate(points):
   radius=.105-.010*j if not shrimp else .080-.009*j
   # Overlapping armored abdomen segments with distinct shell edges.
   B.ell(p,(.092 if not shrimp else .073,radius,radius*.80),'tail','body',sides=[8,10,14,22,40][L],rings=[5,6,8,14,24][L])
  for s in (-1,1):
   B.blade([points[-2],(-.54,s*.105,.037),(-.66,s*.087,.019),(-.60,s*.012,.021)],'tail',.010)
 for s,side in ((-1,'L'),(1,'R')):
  role='wing_'+side;y=.22 if crab else .09
  for j in range(4):
   x=.10-j*.099
   pts=[(x,s*y,.151),(x+.028,s*(y+.095),.142),(x-.029,s*(y+.164),.067),(x-.092,s*(y+.214),.021)]
   if shrimp:pts=[(x,s*.073,.145),(x+.02,s*.136,.113),(x-.040,s*.166,.045),(x-.004,s*.196,.018)]
   sweep3(B,pts,[.027,.022,.016,.003] if crab else [.020,.017,.011,.0025],role,blendroot=True,sides=6 if L<3 else 14)
  if not shrimp:
   y=.23 if crab else .076
   # Unequal lobster crusher/ cutter claws (distinct adult asymmetry).
   factor=1.12 if kind=='lobster' and s>0 else .84 if kind=='lobster' else 1.0
   pts=[(.14,s*y,.16),(.245,s*(y+.111),.186),(.38,s*(y+.143),.164)]
   sweep3(B,pts,[.053,.061,.046],role,blendroot=True)
   B.ell((.411,s*(y+.142),.167),(.105*factor,.065*factor,.044*factor),role,'body',sides=[8,12,16,28,48][L],rings=[5,7,10,18,30][L])
   for t in (-1,1):
    pts=[(.45,s*(y+.143)+t*.029,.164),(.56*factor+.041*(1-factor),s*(y+.143)+t*.043,.158),(.65*factor+.04*(1-factor),s*(y+.143)+t*.014,.153)]
    sweep3(B,pts,[(.022*factor,.030*factor),(.015*factor,.023*factor),(.0028,.003)],role,sides=7 if L<3 else 16)
  else:
   sweep3(B,[(.15,s*.07,.153),(.25,s*.112,.138),(.35,s*.093,.111)],[.020,.016,.003],role,blendroot=True,sides=6)
  # Real stalked tiny eyes and antennae, not giant eyeballs.
  ec=(.23 if crab else .28,s*(.12 if crab else .086),.240)
  sweep3(B,[(.16,s*.065,.23),ec],[.018,.012],'head',sides=6)
  if L>=1:B.ell(ec,(.017,.014,.015),'head','dark',sides=8,rings=6)
  if not crab:
   sweep3(B,[(.18,s*.057,.242),(.37,s*.110,.267),(.61,s*.159,.292),(.76,s*.197,.294)],[.007,.005,.003,.0008],'head','accent',sides=5)
  if L>=2:sweep3(B,[(.205,s*.039,.202),(.31,s*.078,.211),(.40,s*.098,.204)],[.006,.004,.001],'head','accent',sides=4)
def starfish(B):
 L=B.level
 B.ell((0,0,.070),(.151,.151,.035),'body','body',sides=[9,12,18,30,55][L],rings=[5,7,11,18,30][L])
 for j in range(5):
  a=j*2*pi/5+.09;pts=[(.075*cos(a),.075*sin(a),.075),(.19*cos(a+.03),.19*sin(a+.03),.061),(.33*cos(a+.05),.33*sin(a+.05),.046),(.47*cos(a+.08),.47*sin(a+.08),.021)]
  sweep3(B,pts,[(.026,.105),(.032,.093),(.024,.059),(.004,.007)],'body',slot='skin')
  if L>=2:
   for k in range(3 if L==2 else 9 if L==3 else 20):
    n=(4 if L==2 else 10 if L==3 else 21);t=(k+1)/n;r=.12+.30*t
    p=(r*cos(a),r*sin(a),.105-.062*t)
    B.ell(p,(.010*(1-.5*t),.010*(1-.5*t),.006),'body','body',sides=8,rings=5)
def axolotl(B):
 L=B.level;B.body()
 sweep3(B,[(-.37,0,.142),(-.49,.017,.134),(-.64,.056,.104),(-.77,.11,.071)],[(.057,.052),(.043,.041),(.028,.021),(.005,.006)],'tail')
 B.blade([(-.29,0,.185),(-.49,.017,.261),(-.65,.056,.169),(-.77,.11,.071),(-.39,.0,.137)],'tail',.006)
 for s,side in ((-1,'L'),(1,'R')):
  for j,x in enumerate((.16,-.22)):
   role='wing_'+side
   sweep3(B,[(x,s*.076,.143),(x-.07,s*.159,.071),(x+.017,s*.235,.026)],[.028,.020,.010],role,blendroot=True)
   if L>=2:
    for k in (-1,0,1,2):
     sweep3(B,[(x+.017,s*.235,.026),(x+.068+k*.012,s*(.272+.005*abs(k)),.015)],[.005,.0008],role,sides=4)
  if L>=1:B.ell((.35,s*.087,.200),(.014,.010,.008),'head','dark',rot=(.25,s*.95,.10),sides=8,rings=6)
  # Three actual external gill stalks each side, branched feathery filaments.
  for j in range(3):
   x=.19-j*.060;z=.177+j*.024
   pts=[(x,s*.078,z),(x-.047,s*.145,z+.058),(x-.09,s*.218,z+.115)]
   sweep3(B,pts,[.020,.016,.003],'head','accent',sides=6)
   if L>=2:
    for k in range(6 if L==2 else 12):
     t=(k+1)/(7 if L==2 else 13);P=Vector(pts[0]).lerp(Vector(pts[-1]),t)
     sweep3(B,[P,P+Vector((-.024,s*.016,.019)),P+Vector((-.041,s*.029,.032))],[.0048,.003,.0006],'head','accent',sides=4)
def build_species(B):
 k=B.kind
 if k in ('tuna','salmon','carp','catfish','eel','clown'):
  fish_body(B)
  if k=='eel':
   B.verts=[(x,y+B.S*.045*sin((x/B.S+.4)*6),z) for x,y,z in B.verts]
 elif k=='seahorse':sea_horse(B)
 elif k in ('octopus','squid'):cephalopod(B,k=='squid')
 elif k=='jelly':jellyfish(B)
 elif k=='seaturtle':turtle(B)
 elif k in ('crab','lobster','shrimp'):crust(B,k)
 elif k=='starfish':starfish(B)
 elif k=='axolotl':axolotl(B)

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
groups={};manifest=[]
for j,(aid,name,kind,S,P,dark,light,rough) in enumerate(SPECS):
 rig=rigs[aid];groups[aid]={}
 for lvl,tier in [(4,'MASTER'),(3,'HQ'),(2,'R0'),(1,'R1'),(0,'R2')]:
  B=Builder(j,S,lvl,P,kind);build_species(B)
  o=B.finish(aid+'_'+tier,tier,rig,(JELLY_HQ if tier in ('HQ','MASTER') else JELLY_MOBILE) if kind=='jelly' else ((MATTE_HQ if tier in ('HQ','MASTER') else MATTE_MOBILE) if kind in ('starfish','seaturtle','crab','lobster','seahorse','axolotl') else (HQMAT if tier in ('HQ','MASTER') else MOBILE)))
  if tier=='HQ':decimate(o,8500)
  if tier=='R0':decimate(o,1500)
  if tier=='R1':decimate(o,460)
  if tier=='R2':decimate(o,184)
  o.data.calc_loop_triangles();groups[aid][tier]=o
  print("AQUATIC_REALISTIC_LOD",aid,tier,len(o.data.loop_triangles),flush=True)
 manifest.append({'id':aid,'name':name,'profile':kind,'representative_length_scale_m':S,'triangles':{t:len(o.data.loop_triangles) for t,o in groups[aid].items()},'rig':rig.name,'bones':len(rig.data.bones),'native_clips':existing_actions[aid],'skin_materials':'Shared original 1024x1024 albedo/normal mobile; optional 2048x2048 albedo/normal HQ/source','geometry_detail':'Original continuous species-specific profiles, true forked fins/appendages, segmented armor, sculpted sucker rows, anatomically sized eyes and gill/mouth details. Dedicated translucent jellyfish bell material.'})
# Canonical skeleton rest and native clip identity must be byte-for-byte semantically unchanged.
assert bind_before=={a:{b.name:[list(x) for x in b.matrix_local] for b in rig.data.bones} for a,rig in rigs.items()}
assert existing_actions=={a:[tr.name for tr in rig.animation_data.nla_tracks] for a,rig in rigs.items()}
bpy.ops.wm.save_as_mainfile(filepath=str(ROOT/'aquatic_geometry_checkpoint.blend'),compress=True)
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
  target=Vector((-.02*S,0,(.35 if kind in ('seahorse','jelly') else .18)*S))
  if kind in ('octopus','crab','starfish','seaturtle'):loc=Vector((1.1*S,-1.7*S,2.2*S));ortho=1.5*S
  elif kind in ('seahorse','jelly'):loc=Vector((.7*S,-2.4*S,1.0*S));ortho=1.32*S
  else:loc=Vector((.70*S,-2.60*S,1.07*S));ortho=(1.72 if kind in ('catfish','lobster','shrimp') else 1.52 if kind in ('eel','squid','axolotl') else 1.32)*S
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
bpy.ops.wm.save_as_mainfile(filepath=str(ROOT/'Wildlife_Aquatic_002.blend'),compress=True)
def export(tiers,filename):
 bpy.ops.object.select_all(action='DESELECT')
 for a,g in groups.items():
  for tier,o in g.items():
   if tier in tiers:o.hide_set(False);o.select_set(True)
  rigs[a].hide_set(False);rigs[a].select_set(True)
 bpy.ops.export_scene.gltf(filepath=str(ROOT/filename),export_format='GLB',use_selection=True,export_extras=True,export_animations=True,export_animation_mode='NLA_TRACKS',export_vertex_color='NONE')
export({'R0','R1','R2'},'Wildlife_Aquatic_002.glb')
export({'HQ'},'Wildlife_Aquatic_002_HQ.glb')
(ROOT/'manifest.json').write_text(json.dumps({'blender':bpy.app.version_string,'primary_count':len(manifest),'canonical_ids_unchanged':True,'canonical_rig_rest_and_native_tracks_unchanged':True,'assets':manifest},indent=2))
print('AQUATIC_REALISTIC_REBUILD_COMPLETE',len(manifest),flush=True)
