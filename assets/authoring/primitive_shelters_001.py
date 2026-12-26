"""OriginFall: ten authored primitive shelter models; Blender 4.3.2.
Offline source and optimized exterior meshes. No game-side implementation.
Run: blender -b --factory-startup --python build_shelters.py -- OUTPUT_DIR
"""
import bpy, math, random, json, sys, os, hashlib
import numpy as np
from mathutils import Vector
from pathlib import Path
TAU=math.tau; PI=math.pi
OUT=Path(sys.argv[sys.argv.index('--')+1]).resolve();OUT.mkdir(parents=True,exist_ok=True)
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
for c in list(bpy.data.collections):
 if c.name!='Collection' and c.users==0:bpy.data.collections.remove(c)
scene=bpy.context.scene;scene.unit_settings.system='METRIC'
# One shared, custom natural-material atlas; identical color identity on every LOD.
tiles=['bark','cutwood','thatch','leaf','reed','hide','stone','mud','snow','ice','cord','moss','soil','straw','dark','weathered']
colors=[(91,59,37),(146,101,60),(141,110,57),(69,93,43),(146,125,73),(139,94,67),(101,105,104),(129,94,61),(212,222,224),(150,184,196),(126,102,64),(66,82,43),(91,71,49),(170,143,83),(57,44,30),(110,100,81)]
N=256;S=N*4
def value_noise(seed,scale):
 rng=np.random.default_rng(seed); a=rng.random((scale+1,scale+1))
 y=np.linspace(0,scale-1e-6,N); x=y; iy=y.astype(int); f=y-iy;f=f*f*(3-2*f)
 return (a[iy[:,None],iy[None,:]]*(1-f[:,None])*(1-f[None,:])+a[iy[:,None]+1,iy[None,:]]*f[:,None]*(1-f[None,:])+a[iy[:,None],iy[None,:]+1]*(1-f[:,None])*f[None,:]+a[iy[:,None]+1,iy[None,:]+1]*f[:,None]*f[None,:])
def make_atlas():
 rgb=np.zeros((S,S,4),dtype=np.float32); normal=np.zeros_like(rgb)
 yy,xx=np.mgrid[0:N,0:N]/N
 for idx,name in enumerate(tiles):
  rng=np.random.default_rng(513+idx); n=value_noise(100+idx,7); n2=value_noise(220+idx,28); fine=rng.random((N,N))
  h=(n-.5)*.44+(n2-.5)*.20+(fine-.5)*.08
  if name in ('bark','cutwood','thatch','reed','straw','cord','weathered'):
   # fibrous, irregular streaks; no copied textures
   frequency={'bark':20,'cutwood':24,'thatch':58,'reed':32,'straw':66,'cord':34,'weathered':33}[name]
   h+=.20*np.sin(TAU*(xx*frequency+n*.8+n2*.6))
   h+=.075*np.sin(TAU*(xx*frequency*2.7+yy*.33+n2))
   if name=='bark':h-=.12*(np.sin(TAU*(xx*9+n))>.78)
  if name=='leaf':
   h+=.09*np.sin(TAU*(yy*6+abs(xx-.5)*4))
   h+=.12*np.exp(-((xx-.5)/.015)**2)
  if name in ('stone','mud','soil','moss'):
   h+=.09*np.sin(TAU*(xx*4+yy*3+n2))
   if name=='mud':h-=.17*(np.abs(np.sin(TAU*(xx*5+yy*4+n)))<.07)
  if name in ('snow','ice'):h*=.45
  if name=='hide':
   h+=.1*np.sin(TAU*(yy*3+n))
  tint=np.asarray(colors[idx],dtype=np.float32)/255
  # use sRGB-like colors converted to linear for Blender image storage.
  base=np.clip(tint[None,None,:]*(1+h[:,:,None]*.65)+h[:,:,None]*.045,0,1)
  dy,dx=np.gradient(h);norm=np.stack([-dx*4,-dy*4,np.ones_like(h)],axis=-1)
  norm/=np.linalg.norm(norm,axis=-1,keepdims=True)
  r,c=divmod(idx,4);sl=(slice(r*N,(r+1)*N),slice(c*N,(c+1)*N))
  rgb[sl][:,:,:3]=base;rgb[sl][:,:,3]=1
  normal[sl][:,:,:3]=norm*.5+.5;normal[sl][:,:,3]=1
 for data,name,format in [(rgb,'primitive_albedo','JPEG'),(normal,'primitive_normal','PNG')]:
  if name.endswith('normal'):
   # Shared mobile normal atlas: 512 square, preserve tile boundaries.
   data=data.reshape(S//2,2,S//2,2,4).mean(axis=(1,3))
  dim=data.shape[0]
  im=bpy.data.images.new(name,width=dim,height=dim,alpha=False)
  if name.endswith('normal'):im.colorspace_settings.name='Non-Color'
  im.pixels.foreach_set(data.reshape(-1))
  im.filepath_raw=str(OUT/(name+('.jpg' if format=='JPEG' else '.png')));im.file_format=format
  im.save();im.pack()
  if name.endswith('albedo'):albedo=im
  else:normmap=im
 mat=bpy.data.materials.new('OriginFall Primitive natural atlas');mat.use_nodes=True
 nt=mat.node_tree;bs=nt.nodes.get('Principled BSDF')
 bs.inputs['Roughness'].default_value=.87
 tex=nt.nodes.new('ShaderNodeTexImage');tex.image=albedo;tex.interpolation='Linear'
 nt.links.new(tex.outputs['Color'],bs.inputs['Base Color'])
 normal_tex=nt.nodes.new('ShaderNodeTexImage');normal_tex.image=normmap
 nm=nt.nodes.new('ShaderNodeNormalMap');nm.inputs['Strength'].default_value=.52
 nt.links.new(normal_tex.outputs['Color'],nm.inputs['Color']);nt.links.new(nm.outputs['Normal'],bs.inputs['Normal'])
 return mat
MAT=make_atlas()
class Mesh:
 def __init__(self,seed):self.r=random.Random(seed);self.v=[];self.f=[];self.uv=[]
 def poly(self,points,tile,uv=None):
  # Remove coincident apex corners and zero-area polygons before export.
  points=[Vector(p) for p in points]
  keep=[]
  for i,p in enumerate(points):
   if all((p-points[j]).length>1e-5 for j in keep):keep.append(i)
  if len(keep)<3:return
  if uv is not None:uv=[uv[i] for i in keep]
  points=[points[i] for i in keep]
  if sum(((points[i]-points[0]).cross(points[i+1]-points[0])).length for i in range(1,len(points)-1))<1e-7:return
  start=len(self.v);self.v.extend([tuple(p) for p in points]);self.f.append(tuple(range(start,start+len(points))))
  idx=tiles.index(tile);row,col=divmod(idx,4)
  if uv is None:
   uv=[(.07,.07),(.93,.07),(.93,.93),(.07,.93)] if len(points)==4 else [(0.5+.43*math.cos(TAU*i/len(points)),0.5+.43*math.sin(TAU*i/len(points))) for i in range(len(points))]
  self.uv.append([((col+.015+.97*u)/4,(row+.015+.97*v)/4) for u,v in uv])
 def rod(self,a,b,r,tile='bark',sides=6,taper=.82,segments=1,bend=.04):
  a,b=Vector(a),Vector(b);d=b-a
  if d.length<1e-6:return
  axis=d.normalized();u=axis.cross(Vector((0,0,1)))
  if u.length<.1:u=axis.cross(Vector((0,1,0)))
  u.normalize();v=axis.cross(u).normalized();rings=[]
  phase=self.r.random()*TAU
  for j in range(segments+1):
   f=j/segments;center=a+d*f+u*(math.sin(PI*f)*bend)
   rr=r*(1+(taper-1)*f)
   rings.append([center+(u*math.cos(phase+TAU*i/sides)+v*math.sin(phase+TAU*i/sides))*rr*(1+self.r.uniform(-.11,.11)) for i in range(sides)])
  for j in range(segments):
   for i in range(sides):
    k=(i+1)%sides;self.poly([rings[j][i],rings[j][k],rings[j+1][k],rings[j+1][i]],tile,[(.05,j/segments),(.95,j/segments),(.95,(j+1)/segments),(.05,(j+1)/segments)])
  self.poly(list(reversed(rings[0])),'cutwood' if tile=='bark' else tile)
  self.poly(rings[-1],'cutwood' if tile=='bark' else tile)
 def box(self,c,s,tile='cutwood',yaw=0,jitter=.0):
  cx,cy,cz=c;lx,ly,lz=[x/2 for x in s];co,si=math.cos(yaw),math.sin(yaw)
  vs=[]
  for x,y,z in [(-lx,-ly,-lz),(lx,-ly,-lz),(lx,ly,-lz),(-lx,ly,-lz),(-lx,-ly,lz),(lx,-ly,lz),(lx,ly,lz),(-lx,ly,lz)]:
   vs.append((cx+x*co-y*si+self.r.uniform(-jitter,jitter),cy+x*si+y*co+self.r.uniform(-jitter,jitter),cz+z+self.r.uniform(-jitter,jitter)))
  for k in [(3,2,1,0),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7),(4,5,6,7)]:self.poly([vs[i] for i in k],tile)
 def rock(self,c,s,tile='stone',sides=6):
  cx,cy,cz=c;lx,ly,lz=s
  ring=[]
  for j in range(2):
   z=cz+lz*(.08 if j==0 else .65)
   ring.append([(cx+lx*math.cos(i*TAU/sides+j*.19)*self.r.uniform(.7,1.1),cy+ly*math.sin(i*TAU/sides+j*.19)*self.r.uniform(.7,1.1),z+self.r.uniform(0,lz*.18)) for i in range(sides)])
  for i in range(sides):
   k=(i+1)%sides;self.poly([ring[0][i],ring[0][k],ring[1][k],ring[1][i]],tile)
  self.poly(ring[1],tile);self.poly(list(reversed(ring[0])),tile)
 def leaf(self,a,b,w,tile='leaf'):
  a,b=Vector(a),Vector(b);d=b-a;u=d.cross(Vector((0,0,1)))
  if u.length<.001:u=Vector((1,0,0))
  u.normalize();m=(a+b)*.5+Vector((0,0,w*.16))
  self.poly([a,m-u*w,b,m+u*w],tile)
 def strip(self,p0,p1,p2,p3,tile='thatch',sub=3,fringe=.04):
  a,b,c,d=map(Vector,(p0,p1,p2,p3))
  for i in range(sub):
   t=i/sub;tt=(i+1)/sub
   A=a.lerp(b,t);B=a.lerp(b,tt);C=d.lerp(c,tt);D=d.lerp(c,t)
   zz=self.r.uniform(-fringe,fringe);A.z+=zz;B.z+=zz;C.z+=self.r.uniform(-fringe,fringe);D.z+=self.r.uniform(-fringe,fringe)
   self.poly([A,B,C,D],tile)
 def lash(self,p,r=.06,axis=(0,0,1),turns=2):
  p=Vector(p);axis=Vector(axis).normalized();u=axis.cross(Vector((0,0,1)))
  if u.length<.1:u=axis.cross(Vector((0,1,0)))
  u.normalize();v=axis.cross(u).normalized()
  for j in range(turns):
   pts=[p+axis*(j*.025)+r*(u*math.cos(i*TAU/6)+v*math.sin(i*TAU/6)) for i in range(7)]
   for a,b in zip(pts,pts[1:]):self.rod(a,b,.012,'cord',3,1,1,0)
 def mesh(self,name,col,loc=(0,0,0)):
  m=bpy.data.meshes.new(name);m.from_pydata(self.v,[],self.f);m.update();m.validate(verbose=False)
  uv=m.uv_layers.new(name='AtlasUV')
  for face,coords in zip(m.polygons,self.uv):
   for loop,xy in zip(face.loop_indices,coords):uv.data[loop].uv=xy
  o=bpy.data.objects.new(name,m);col.objects.link(o);o.location=loc;m.materials.append(MAT)
  # weld overlapping vertices only within constructor? UV seams preserved because loops retain UV.
  return o
def roof_gable(m,w,l,h,rh,detail,damage=False,tile='thatch'):
 # each roof side, overlapping shingles/reed bands, uneven eave and ridge
 for side in [-1,1]:
  for row in range(detail):
   f=row/detail;g=(row+1.14)/detail
   y0=side*(l/2)*(1-f);y1=side*(l/2)*(1-min(g,1))
   z0=h+rh*f;z1=h+rh*min(g,1)
   if damage and side==1 and row>=detail//2:
    x0=-w*.5;x1=w*.05
   else:x0=-w/2;x1=w/2
   m.strip((x0,y0,z0),(x1,y0,z0),(x1,y1,z1),(x0,y1,z1),tile,max(2,detail+1),.035)
 # sparse visible rough thatch ends at lower eaves, not individual grass for the district.
 if detail>=5:
  for side in [-1,1]:
   for i in range(int(w*(18 if detail>=10 else 6))):
    x=m.r.uniform(-w/2,w/2);yy=side*l/2;zz=h+m.r.uniform(-.04,.035)
    m.poly([(x,yy,zz),(x+.018,yy,zz+.012),(x+.012,yy+side*m.r.uniform(.04,.17),zz-m.r.uniform(.04,.11))],'straw')
 # rounded irregular ridge cover
 if not damage:m.rod((-w/2,0,h+rh+.055),(w/2,0,h+rh+.055),.08,tile,5,1,1,.025)
def cone_roof(m,r,z,h,detail,damage=False,tile='thatch',dome=False):
 n=max(9,detail*5);bands=max(2,detail)
 for j in range(bands):
  f=j/bands;g=min(1,(j+1.08)/bands)
  for i in range(n):
   if damage and i>=n//8 and i<n//3 and j>=bands//3:continue
   a=i*TAU/n;b=(i+1)*TAU/n
   def P(angle,t):
    q=(math.cos(t*PI*.5) if dome else 1-t);zz=z+h*(math.sin(t*PI*.5) if dome else t)
    return (r*q*math.cos(angle),r*q*math.sin(angle),zz+m.r.uniform(-.025,.025))
   m.poly([P(a,f),P(b,f),P(b,g),P(a,g)],tile)
 if detail>=5:
  for k in range(int(TAU*r*(15 if detail>=10 else 5))):
   a=m.r.uniform(0,TAU);p=(r*math.cos(a),r*math.sin(a),z)
   m.poly([p,((r+.025)*math.cos(a+.012),(r+.025)*math.sin(a+.012),z+.02),((r+.15)*math.cos(a),(r+.15)*math.sin(a),z-m.r.uniform(.05,.12))],'straw')
def circle_wall(m,r,z,h,n,tile,door=True):
 for i in range(n):
  a=i*TAU/n;b=(i+1)*TAU/n
  if door and math.sin((a+b)/2)<-.88 and abs(math.cos((a+b)/2))<.4:continue
  m.poly([(r*math.cos(a),r*math.sin(a),z),(r*math.cos(b),r*math.sin(b),z),(r*math.cos(b),r*math.sin(b),z+h),(r*math.cos(a),r*math.sin(a),z+h)],tile)
def rect_wall(m,w,l,z,h,tile,doorwidth=.85):
 for y in [-l/2,l/2]:
  if y<0:
   for a,b in [(-w/2,-doorwidth/2),(doorwidth/2,w/2)]:
    m.poly([(a,y,z),(b,y,z),(b,y,z+h),(a,y,z+h)],tile)
   if h>1.6:m.poly([(-doorwidth/2,y,z+1.5),(doorwidth/2,y,z+1.5),(doorwidth/2,y,z+h),(-doorwidth/2,y,z+h)],tile)
  else:m.poly([(-w/2,y,z),(w/2,y,z),(w/2,y,z+h),(-w/2,y,z+h)],tile)
 for x in [-w/2,w/2]:m.poly([(x,-l/2,z),(x,l/2,z),(x,l/2,z+h),(x,-l/2,z+h)],tile)
def create(n,lod,state='finished'):
 # LOD master=high-detail exterior authoring; R0 near, R1 mid, R2 far.
 detail={'MASTER':11,'R0':5,'R1':3,'R2':1}[lod];sides={'MASTER':8,'R0':5,'R1':4,'R2':3}[lod]
 m=Mesh(n*1000+23)
 frame=state=='frame';damage=state=='damaged';complete=not frame
 R=m.r
 def rod(a,b,r=.07,t='bark',seg=1):m.rod(a,b,r,t,sides,.83,seg,.035)
 def stones(w,l,count=7,t='stone'):
  for i in range(count):
   x=-w/2+(i/(max(count-1,1)))*w
   for y in [-l/2,l/2]:m.rock((x,y,.01),(.14,.11,.17),t,5 if detail<5 else 6)
 if n==1:
  # sloping lean-to on asymmetric forked posts; broad-leaf layers and anchored branches
  for x in [-1.28,1.28]:
   rod((x,-.7,0),(x,-.7,1.90),.10,seg=2 if detail>3 else 1)
   rod((x,-.7,1.83),(x,.98,.18),.085)
   if detail>=5:m.lash((x,-.7,1.77),.13,turns=2)
  rod((-1.45,-.7,1.85),(1.45,-.7,1.9),.12,seg=2 if detail>=5 else 1)
  rod((-1.45,.98,.19),(1.45,.98,.19),.09)
  for i in range(detail+3):
   x=-1.35+i*2.7/(detail+2);rod((x,-.73,1.84),(x,1.01,.19),.045)
  if complete:
   for j in range(detail+1):
    f=j/(detail+1);g=min(1,(j+1.25)/(detail+1))
    for k in range(detail+2):
     if damage and k>=detail//2 and j>detail//2:continue
     x=-1.48+k*2.96/(detail+2);xx=x+2.96/(detail+2)+.03
     y=-.76+f*1.83;yy=-.76+g*1.83;z=1.91-1.72*f;zz=1.91-1.72*g
     m.poly([(x,y,z+R.uniform(-.02,.02)),(xx,y,z),(xx,yy,zz),(x,yy,zz-.03)],'leaf')
     if detail>=5:
      m.leaf((x+.07,y,z+.045),(xx-.03,yy,zz+.02),.11,'leaf')
      if detail>=10:m.leaf((xx-.06,y,z+.035),(x+.02,yy,zz+.025),.085,'leaf')
   stones(2.65,1.83,5 if detail>3 else 3)
 elif n==2:
  # U-shaped windbreak, open to sky, woven raw reeds, distinct wind orientation.
  pts=[(-1.5,-.86),(-1.5,.78),(-.95,1.0),(1.1,.97),(1.48,.55),(1.5,-.7)]
  for i,(x,y) in enumerate(pts):rod((x,y,0),(x,y,1.65-(.25 if i in (0,5) else 0)),.08)
  for a,b in zip(pts,pts[1:]):
   for h in [.35,.8,1.25]:rod((a[0],a[1],h),(b[0],b[1],h+.015),.04,'reed')
   if complete:
    steps=max(2,detail*2)
    for j in range(steps):
     if damage and a==pts[2] and j>steps//2:continue
     x=a[0]+(b[0]-a[0])*j/steps;y=a[1]+(b[1]-a[1])*j/steps
     xx=a[0]+(b[0]-a[0])*(j+1)/steps;yy=a[1]+(b[1]-a[1])*(j+1)/steps
     high=1.38+R.uniform(-.10,.16);m.poly([(x,y,.05),(xx,yy,.05),(xx,yy,high),(x,y,high-.03)],'reed')
     if detail>=5:rod((x,y,.08),(x+R.uniform(-.025,.025),y,high+.06),.018,'straw')
   if detail>=5:m.lash((a[0],a[1],1.23),.075)
  stones(2.7,1.7,4)
 elif n==3:
  # asymmetrical conical portable hide tent, sewn gore panels, outward guy ropes.
  size=1.82;tip=(.13,.06,3.0);nn=8
  pts=[(size*math.cos(TAU*i/nn),size*math.sin(TAU*i/nn),.035) for i in range(nn)]
  for p in pts:rod(p,(tip[0]+p[0]*.035,tip[1]+p[1]*.035,3.25),.06)
  if detail>=5:m.lash((.13,.06,2.86),.15,turns=3)
  if complete:
   for i in range(nn):
    a,b=pts[i],pts[(i+1)%nn];mid=(Vector(a)+Vector(b))*.5
    door=i==5
    if damage and i in [1,2]:continue
    if door:
     m.poly([a,(mid.x-.38,mid.y,.08),(mid.x-.25,mid.y*.55,1.62),tip],'hide')
     m.poly([(mid.x+.38,mid.y,.08),b,tip,(mid.x+.25,mid.y*.55,1.62)],'hide')
    else:m.poly([a,b,tip],'hide')
    if detail>=3:rod(a,tip,.014,'cord')
   for i in range(0,nn,2):
    p=Vector(pts[i]);top=p.lerp(Vector(tip),.45);stake=p*1.10;stake.z=.06
    rod(stake,(stake.x,stake.y,.27),.045);rod(top,stake,.016,'cord')
 elif n==4:
  # domed bendwood rib shell with irregular turf/brush covering and small opening.
  rr=2.27;hh=2.62;nn=10 if detail>=3 else 6
  for i in range(nn):
   ang=TAU*i/nn
   pts=[(rr*math.cos(ang)*math.cos(t*PI/2),rr*math.sin(ang)*math.cos(t*PI/2),hh*math.sin(t*PI/2)) for t in [0,.24,.49,.74,1]]
   if detail<=1:pts=pts[::2]
   for a,b in zip(pts,pts[1:]):rod(a,b,.055)
  for j in range(1,4 if detail>=3 else 2):
   f=j/4;r=rr*math.cos(f*PI/2);z=hh*math.sin(f*PI/2)
   for i in range(nn):
    a=TAU*i/nn;b=TAU*(i+1)/nn;rod((r*math.cos(a),r*math.sin(a),z),(r*math.cos(b),r*math.sin(b),z),.035)
  if complete:
   nseg=max(10,detail*4+4);bands=max(3,detail)
   for j in range(bands):
    f=j/bands;g=min(1,(j+1.07)/bands)
    for i in range(nseg):
     a=TAU*i/nseg;b=TAU*(i+1)/nseg
     if j<bands*.4 and math.sin((a+b)/2)<-.89 and abs(math.cos((a+b)/2))<.40:continue
     if damage and i in range(nseg//3,nseg//2) and j>bands//3:continue
     def P(t,q):return (rr*math.cos(q*PI/2)*math.cos(t),rr*math.cos(q*PI/2)*math.sin(t),hh*math.sin(q*PI/2)+R.uniform(-.035,.04))
     m.poly([P(a,f),P(b,f),P(b,g),P(a,g)],'thatch' if R.random()>.35 else 'weathered')
   for x in [-.48,.48]:rod((x,-2.15,0),(x*.8,-1.98,1.4),.07)
   rod((-.41,-1.98,1.4),(.41,-1.98,1.4),.08)
 elif n==5:
  # permanent roundhouse: wattle/daub circular wall, tall layered conical roof.
  rr=2.6;h=1.75;nn=12 if detail>=3 else 8
  for i in range(nn):
   a=TAU*i/nn
   if math.sin(a)<-.93:continue
   rod((rr*math.cos(a),rr*math.sin(a),.02),(rr*math.cos(a),rr*math.sin(a),h+.13),.10)
  for i in range(nn):
   a=TAU*i/nn;b=TAU*(i+1)/nn
   rod((rr*math.cos(a),rr*math.sin(a),h),(rr*math.cos(b),rr*math.sin(b),h),.085)
   rod((rr*math.cos(a),rr*math.sin(a),h),(0,0,4.1),.07)
  if complete:
   circle_wall(m,rr,.12,h-.12,nn*2,'mud')
   cone_roof(m,2.98,h,2.4,detail,damage)
   # stone skirt, exterior door frame
   for i in range(nn if detail>=3 else 6):
    a=TAU*i/(nn if detail>=3 else 6)
    if math.sin(a)<-.95:continue
    m.rock((rr*math.cos(a),rr*math.sin(a),.01),(.21,.24,.20),'stone',5)
   rod((-.53,-2.55,.08),(-.53,-2.55,1.65),.085);rod((.53,-2.55,.08),(.53,-2.55,1.65),.085);rod((-.57,-2.55,1.65),(.57,-2.55,1.65),.085)
 elif n==6:
  # sunken pit house: low roofline at terrain, earthen berm & raised vent, no modeled interior.
  w,l=5.6,4.4
  for x in [-2.45,0,2.45]:
   rod((x,-l/2,.22),(x,0,1.7),.11);rod((x,0,1.7),(x,l/2,.22),.11)
  rod((-2.7,0,1.7),(2.7,0,1.7),.13)
  if complete:
   roof_gable(m,w,l,.20,1.5,detail,damage,'thatch')
   # irregular earthen berm, small stone entrance retaining sides.
   for i in range(max(6,detail*2)):
    x=-w/2+i*w/max(5,detail*2-1)
    for y in [-l/2,l/2]:m.rock((x,y,.02),(.34,.34,.22),'soil',5)
   for x in [-w/2,w/2]:
    if x<0:m.poly([(x,-l/2,.22),(x,l/2,.22),(x,0,1.7)],'weathered')
    else:
     m.poly([(x,-l/2,.22),(x,-.55,.22),(x,-.55,1.32),(x,0,1.7)],'weathered')
     m.poly([(x,.55,.22),(x,l/2,.22),(x,0,1.7),(x,.55,1.32)],'weathered')
   m.box((.15,0,1.82),(.44,.26,.33),'cutwood',.07)
   m.box((.15,0,2.0),(.56,.37,.07),'thatch',.07)
   for i in range(3):m.rock((2.82+i*.10,-.58-i*.08,.01),(.21,.20,.18),'stone')
 elif n==7:
  # attachment only: existing geographic rock overhang separately supplied by terrain.
  # fieldstone low wind wall + tied hide screens, leave actual cliff open behind.
  for x in [-2.3,-1.2,0,1.2,2.3]:rod((x,-1.12,.02),(x,-1.12,1.90),.095,seg=2 if detail>5 else 1)
  rod((-2.42,-1.12,1.84),(2.42,-1.12,1.84),.105)
  for x in [-2.28,2.28]:rod((x,-1.12,1.8),(x,.95,1.33),.065)
  if complete:
   for row in range(2 if detail>=3 else 1):
    for i in range(max(8,detail*3)):
     x=-2.42+i*4.84/max(8,detail*3); 
     if abs(x)<.63:continue
     m.rock((x,-1.12,.20*row),(.24,.19,.22),'stone',5)
   for a,b in [(-2.32,-.67),(.67,2.32)]:
    if damage and a>0:continue
    m.strip((a,-1.13,.52),(b,-1.13,.52),(b,-1.13,1.81),(a,-1.13,1.81),'hide',max(2,detail),.027)
    if detail>=5:m.lash((a,-1.12,1.76),.095)
   for x in [-2.28,2.28]:
    for j in range(max(3,detail)):m.rock((x,-.8+j*1.8/max(3,detail),.02),(.21,.23,.28),'stone',5)
 elif n==8:
  # truly open-sided post shelter; clean gable roof with distinct timber beams.
  w,l,h=4.55,3.55,2.05
  for x in [-w/2,0,w/2]:
   for y in [-l/2,l/2]:
    rod((x,y,0),(x,y,h),.12,seg=2 if detail>3 else 1)
    if detail>=3:rod((x,y,h-.57),(x+(0.44 if x<=0 else -.44),y,h),.06)
   rod((x,-l/2,h),(x,0,h+1.35),.10);rod((x,0,h+1.35),(x,l/2,h),.10)
  for y in [-l/2,0,l/2]:rod((-w/2,y,h+(1.35 if y==0 else 0)),(w/2,y,h+(1.35 if y==0 else 0)),.12)
  if complete:
   roof_gable(m,5.0,4.05,h,1.35,detail,damage)
   for x in [-w/2,0,w/2]:
    for y in [-l/2,l/2]:m.rock((x,y,.03),(.22,.21,.14),'stone',5)
 elif n==9:
  # compact snow-block dome, distinct spiral-like visible blocks and tunnel entrance.
  r=1.64;h=1.95;nseg=12 if detail>=3 else 8
  rings=max(4,detail)
  for j in range(rings if complete else max(2,rings//2)):
   f=j/rings;g=min(1,(j+1)/rings)
   for i in range(nseg):
    a=TAU*(i+(j*.5))/nseg;b=a+TAU/nseg
    if j<rings*.32 and math.sin((a+b)/2)<-.93 and abs(math.cos((a+b)/2))<.32:continue
    if damage and j>rings*.42 and i in [2,3]:continue
    def P(t,q):return (r*math.cos(q*PI/2)*math.cos(t),r*math.cos(q*PI/2)*math.sin(t),h*math.sin(q*PI/2))
    m.poly([P(a,f),P(b,f),P(b,g),P(a,g)],'snow')
    # narrow seam surface between blocks, matte ice
    if detail>=3:
     aa=P(b,f);bb=P(b,g);m.rod(aa,bb,.008,'ice',3,1,1,0)
  if complete:
   # portal arch with six snow blocks around aperture; exterior tunnel cap.
   n=6
   for j in range(n):
    a=PI*j/n;b=PI*(j+1)/n
    for k in range(2):
     y=-1.58-.26*k;yy=y-.26
     m.poly([(.65*math.cos(a),y,.70*math.sin(a)),(.65*math.cos(b),y,.70*math.sin(b)),(.65*math.cos(b),yy,.70*math.sin(b)),(.65*math.cos(a),yy,.70*math.sin(a))],'snow')
   m.rod((0,.28,1.88),(0,.28,2.02),.06,'ice',5,1,1,0)
 elif n==10:
  # raised wetland home: open understructure, piles, platform, reed walls, steep roof and exterior stairs.
  w,l=4.35,3.30;z=1.21;h=2.88
  for x in [-w/2,0,w/2]:
   for y in [-l/2,l/2]:
    rod((x,y,-.20),(x,y,h+.04),.13,seg=2 if detail>3 else 1)
    if detail>=3:rod((x,y,.13),(x+(.7 if x<=0 else -.7),y,z-.12),.065)
  for x in [-w/2,0,w/2]:rod((x,-l/2,z),(x,l/2,z),.12)
  for y in [-l/2,l/2]:rod((-w/2,y,z),(w/2,y,z),.11)
  if complete:
   m.box((0,0,z), (w+.14,l+.13,.14),'cutwood')
   rect_wall(m,w,l,z+.08,h-z-.08,'reed',.95)
   roof_gable(m,4.96,3.99,h,1.48,detail,damage,'reed')
   for x in [-w/2,w/2]:
    m.poly([(x,-l/2,h),(x,l/2,h),(x,0,h+1.30)],'reed')
   # angled exterior stairs, real stair treads / side posts, no indoor furniture.
   for j in range(5):
    yy=-l/2-1.02+j*.193;zz=.16+j*.213
    m.box((0,yy,zz),(.86,.24,.095),'cutwood')
   for x in [-.48,.48]:rod((x,-l/2-1.1,.02),(x,-l/2,z),.055)
   if detail>=5:
    for x in [-w/2,w/2]:
     for y in [-l/2,l/2]:m.lash((x,y,z+.13),.145)
  else:
   for x in [-w/2,0,w/2]:
    rod((x,-l/2,h),(x,0,h+1.48),.085);rod((x,0,h+1.48),(x,l/2,h),.085)
  if damage:
   # visible weather damage from missing roof sectors; no arbitrary interior.
   for x in [-w/2,w/2]:m.rock((x,-l/2,0),(.25,.23,.19),'moss')
 return m
names=['Lean-to Branch Shelter','Reed Windbreak','Hide Tent','Brushwood Dome Hut','Grass-Thatch Roundhouse','Pit House','Rock Overhang Enclosure','Timber Post Shelter','Snow Shelter','Raised Wetland Hut']
roles=['open sloping leaf shelter','U-shaped woven reed barrier, no roof','sewn conical hides and guy ropes','rounded brushwood dome and small opening','wattle/daub circular mass and conical roof','low earth-bermed gable and entrance','existing cliff attachment only','open-sided posts and high gable roof','snow dome with tunnel arch','pile-supported reed house with elevated platform and exterior stairs']
root=bpy.context.scene.collection;collection=bpy.data.collections.new('OriginFall Shelters source');root.children.link(collection)
records=[];export_objs=[]
for n,name in enumerate(names,1):
 aid=f'BLD-{n:06}';col=bpy.data.collections.new(aid+' '+name);collection.children.link(col)
 rec={'id':aid,'name':name,'geometry_signature':roles[n-1],'material':'shared natural atlas, albedo and normal','source':'docs/buildings/originfall_buildings_batch_001.md','source_collection':col.name,'lods':{},'states':{}}
 # Source master placed in layout for preview; exports of individual variant meshes have local identity at world origin.
 loc=((n-1)%5*8, (n-1)//5*8,0)
 for lod in ['MASTER','R0','R1','R2']:
  o=create(n,lod).mesh(aid+'_'+lod,col,loc if lod=='MASTER' else (0,0,0))
  o['asset_id']=aid;o['role']=roles[n-1];o['lod']=lod
  o.data.calc_loop_triangles();tri=len(o.data.loop_triangles);rec['lods'][lod]={'object':o.name,'triangles':tri,'vertices':len(o.data.vertices)}
  if lod!='MASTER':export_objs.append(o);o.hide_set(True);o.hide_render=True
 for state in ['frame','damaged']:
  o=create(n,'R1',state).mesh(aid+'_'+state,col)
  o['asset_id']=aid;o['state']=state;o.data.calc_loop_triangles()
  rec['states'][state]={'object':o.name,'triangles':len(o.data.loop_triangles)};o.hide_set(True);o.hide_render=True;export_objs.append(o)
 records.append(rec)
# Save source with packaged textures and editable mesh collections.
bpy.ops.wm.save_as_mainfile(filepath=str(OUT/'Primitive_Shelters_001.blend'),compress=True)
# Export each LOD/state pack: one shared atlas, separate named meshes, no render camera/lights.
for o in bpy.context.selected_objects:o.select_set(False)
for o in export_objs:o.hide_set(False);o.hide_render=False;o.select_set(True)
bpy.context.view_layer.objects.active=export_objs[0]
bpy.ops.export_scene.gltf(filepath=str(OUT/'Primitive_Shelters_001.glb'),export_format='GLB',use_selection=True,export_apply=False,export_texcoords=True,export_normals=True,export_materials='EXPORT',export_yup=True,export_cameras=False)
for o in export_objs:o.select_set(False);o.hide_set(True);o.hide_render=True
# Render from actual source meshes in a simple neutral outdoor contact sheet.
# Not saved in runtime Blender source; previews are generated from original geometry.
world=scene.world;world.use_nodes=True;world.node_tree.nodes['Background'].inputs[0].default_value=(.43,.55,.70,1);world.node_tree.nodes['Background'].inputs[1].default_value=.65
# Ground neutral matte, per-asset individual render for inspection.
ground_mat=bpy.data.materials.new('Preview ground');ground_mat.diffuse_color=(.18,.21,.18,1)
bpy.ops.mesh.primitive_plane_add(size=18);ground=bpy.context.object;ground.data.materials.append(ground_mat)
def aim(obj,pt):obj.rotation_euler=(Vector(pt)-obj.location).to_track_quat('-Z','Y').to_euler()
bpy.ops.object.light_add(type='AREA',location=(2,-5,9));key=bpy.context.object;key.data.energy=1250;key.data.shape='DISK';key.data.size=7
bpy.ops.object.light_add(type='AREA',location=(-4,5,4));fill=bpy.context.object;fill.data.energy=650;fill.data.size=5
bpy.ops.object.camera_add();cam=bpy.context.object;scene.camera=cam;cam.data.type='ORTHO';cam.data.ortho_scale=7.8
scene.render.engine='CYCLES';scene.cycles.samples=20;scene.cycles.use_denoising=False;scene.render.resolution_x=420;scene.render.resolution_y=420;scene.render.resolution_percentage=100
scene.render.image_settings.file_format='PNG';scene.view_settings.view_transform='AgX'
masters=[bpy.data.objects[f'BLD-{n:06}_MASTER'] for n in range(1,11)]
for n,o in enumerate(masters,1):
 for q in masters:q.hide_render=q!=o
 pt=o.location+Vector((0,0,1.1));ground.location=(o.location.x,o.location.y,-.12)
 key.location=o.location+Vector((2,-5,9));aim(key,pt);fill.location=o.location+Vector((-4,5,4));aim(fill,pt)
 cam.location=o.location+Vector((7,9 if n==1 else -9,6.2));aim(cam,pt)
 scene.render.filepath=str(OUT/f'preview_{n:02}.png');bpy.ops.render.render(write_still=True)
 # Actual Android-intended R0 model, same material and viewpoint, no desktop master geometry.
 o.hide_render=True;low=bpy.data.objects[f'BLD-{n:06}_R0'];low.location=o.location;low.hide_render=False
 scene.render.filepath=str(OUT/f'R0_{n:02}.png');bpy.ops.render.render(write_still=True)
 low.hide_render=True;low.location=(0,0,0)
(OUT/'manifest.json').write_text(json.dumps({'pack':'Primitive Shelters 001','blender':bpy.app.version_string,'records':records,'note':'Exterior meshes only; no game implementation or measured Android FPS. R0-R2 and two authoring state proxies; shared atlas.'},indent=2))
print('DONE',[(r['id'],r['lods']['R0']['triangles'],r['lods']['R1']['triangles'],r['lods']['R2']['triangles']) for r in records])
