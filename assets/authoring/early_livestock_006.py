"""OriginFall: ten authored livestock exterior structures; Blender 4.3.2.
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
tiles=['bark','cutwood','thatch','brick','reed','water','stone','mud','tile','slate','cord','moss','soil','straw','dark','weathered']
colors=[(91,59,37),(146,101,60),(141,110,57),(153,83,52),(146,125,73),(77,119,111),(101,105,104),(129,94,61),(142,75,45),(83,94,100),(126,102,64),(66,82,43),(91,71,49),(170,143,83),(57,44,30),(110,100,81)]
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
  if name in ('brick','tile','slate'):
   # material-specific courses, nonuniform mortar/weathering; visible on low-detail wall planes.
   rows=8 if name=='brick' else 10
   yp=yy*rows;xp=xx*(5 if name=='brick' else 7)+(np.floor(yp)%2)*.5
   seam=(np.minimum(yp%1,1-yp%1)<.045)|(np.minimum(xp%1,1-xp%1)<.033)
   h-=seam*.25
   h+=.055*np.sin(np.floor(xp)*2.4+np.floor(yp)*3.19)
  if name=='plaster':h*=.65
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
 for data,name,format in [(rgb,'housing_albedo','JPEG'),(normal,'housing_normal','PNG')]:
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
 mat=bpy.data.materials.new('OriginFall Livestock natural atlas');mat.use_nodes=True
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
# Exterior-only housing helpers.
def facade(m,w,l,z,h,tile,doors=True,window_count=2,frame=False,detail=5,offset=(0,0),half_damage=False):
 x0,y0=offset
 for side in [-1,1]:
  y=y0+side*l/2;breaks=[(-w/2,w/2)]
  # Make actual apertures instead of solid painted windows.
  if side==-1 and doors:openings=[(-.55,.55,0,min(h*.82,2.05))]
  else:openings=[]
  if window_count:
   for j in range(window_count):
    x=-w/2+w*(j+1)/(window_count+1)
    if side==-1 and abs(x)<.95 and doors:continue
    openings.append((x-.34,x+.34,h*.42,h*.72))
  openings.sort();xprev=-w/2
  def panel(a,b,zlo,zhi):
   if b-a>.01 and zhi-zlo>.01:
    m.poly([(x0+a,y,z+zlo),(x0+b,y,z+zlo),(x0+b,y,z+zhi),(x0+a,y,z+zhi)],tile)
  for a,b,lo,hi in openings:
   if a<xprev:continue
   panel(xprev,a,0,h);panel(a,b,0,lo);panel(a,b,hi,h);xprev=b
   if detail>=3:
    for xx in (a,b):m.rod((x0+xx,y+side*.015,z+lo),(x0+xx,y+side*.015,z+hi),.045,'cutwood',4,.96,1,0)
    m.rod((x0+a,y+side*.015,z+hi),(x0+b,y+side*.015,z+hi),.055,'cutwood',4,.96,1,0)
    if lo>.1:m.box((x0+(a+b)/2,y+side*.08,z+lo), (b-a+.18,.17,.12),'cutwood')
   if lo>.1:
    # dark inset, exterior-only; no inside modeled.
    m.poly([(x0+a,y-side*.09,z+lo),(x0+b,y-side*.09,z+lo),(x0+b,y-side*.09,z+hi),(x0+a,y-side*.09,z+hi)],'dark')
  panel(xprev,w/2,0,h)
 for side in [-1,1]:
  x=x0+side*w/2
  if half_damage and side>0:hh=h*.52
  else:hh=h
  if window_count>0:
   a=-.32;b=.32;lo=hh*.42;hi=hh*.74
   def P(ya,yb,za,zb):m.poly([(x,y0+ya,z+za),(x,y0+yb,z+za),(x,y0+yb,z+zb),(x,y0+ya,z+zb)],tile)
   P(-l/2,a,0,hh);P(b,l/2,0,hh);P(a,b,0,lo);P(a,b,hi,hh)
   m.poly([(x-side*.08,y0+a,z+lo),(x-side*.08,y0+b,z+lo),(x-side*.08,y0+b,z+hi),(x-side*.08,y0+a,z+hi)],'dark')
   if detail>=3:m.box((x+side*.055,y0,z+lo),(.17,b-a+.16,.10),'cutwood')
  else:m.poly([(x,y0-l/2,z),(x,y0+l/2,z),(x,y0+l/2,z+hh),(x,y0-l/2,z+hh)],tile)
def foundation(m,w,l,h=.27,detail=5,tile='stone',z=0):
 m.box((0,0,z+h/2),(w+.16,l+.16,h),tile,jitter=.02)
 if detail>=5:
  # uneven weathered basal fieldstones, only around exterior perimeter.
  for i in range(int(w/.6)+1):
   x=-w/2+i*w/max(1,int(w/.6))
   for y in [-l/2,l/2]:m.rock((x,y,z),(.30,.19,h*.9),tile,5)
  for i in range(1,int(l/.65)):
   y=-l/2+i*l/int(l/.65)
   for x in [-w/2,w/2]:m.rock((x,y,z),(.18,.32,h*.9),tile,5)
def posts(m,w,l,z,h,detail,bays=4,diagonal=False):
 for y in [-l/2,l/2]:
  for i in range(bays+1):
   x=-w/2+w*i/bays;m.rod((x,y,z),(x,y,z+h),.095,'bark',6 if detail>5 else 4,.90,1,.03)
  for zz in [z+.13,z+h-.12]:m.rod((-w/2,y,zz),(w/2,y,zz),.085,'bark',5,.94,1,.018)
  if diagonal and detail>=3:
   for x,s in [(-w/2,1),(w/2,-1)]:m.rod((x,y,z+.15),(x+s*w/bays,y,z+h-.15),.055,'bark',4,.96,1,.018)
 for x in [-w/2,w/2]:
  m.rod((x,-l/2,z+h),(x,l/2,z+h),.09,'bark',5,.94,1,.01)
def gable_ends(m,w,l,z,hh,tile='mud'):
 for x in [-w/2,w/2]:m.poly([(x,-l/2,z),(x,l/2,z),(x,0,z+hh)],tile)
def masonry_overlay(m,w,l,z,h,detail,tile='stone'):
 # Detail only at close source master and selectively corners on R0; wall shell remains watertight.
 if detail>=10:
  for y in [-l/2,l/2]:
   for j in range(int(h/.37)):
    for i in range(int(w/.53)):
     x=-w/2+(i+.5+(j%2)*.4)*w/int(w/.53)
     if abs(x)<.8 and y<0 and j<4:continue
     if x>w/2-.17:continue
     # Randomly show protruding fieldstone/brick units, preserve window openings.
     if m.r.random()<.52 or ((j>=2 and j<=4) and abs(x)>1.2):continue
     m.rock((x,y,z+j*.37),(.23,.07,.28),tile,5)
 elif detail>=5:
  for x in [-w/2,w/2]:
   for y in [-l/2,l/2]:
    for j in range(3):m.box((x,y,z+.24+j*h/4),(.34,.31,.25),tile,jitter=.012)
def flat_roof(m,w,l,z,tile='mud',detail=5,parapet=True,offset=(0,0)):
 ox,oy=offset
 m.box((ox,oy,z),(w+.16,l+.16,.17),tile,jitter=.015)
 if parapet:
  for y in [-l/2,l/2]:m.box((ox,oy+y,z+.25),(w+.12,.20,.4),tile,jitter=.018)
  for x in [-w/2,w/2]:m.box((ox+x,oy,z+.25),(.20,l,.4),tile,jitter=.018)
 if detail>=3:
  for i in range(max(3,detail)):m.rod((ox-w/2+i*w/(max(3,detail)-1),oy-l/2-.06,z-.06),(ox-w/2+i*w/(max(3,detail)-1),oy-l/2-.21,z-.055),.055,'cutwood',5,1,1,0)
def vessel(m,c,r,h,tile='mud',sides=10,shape='jar',lid=True):
 x,y,z=c
 if shape=='jar':prof=[(.65,0),(.90,.12),(1,.43),(.82,.72),(.48,.90),(.52,1)]
 elif shape=='basket':prof=[(.68,0),(.86,.12),(.95,.62),(1,.95),(1,1)]
 else:prof=[(.80,0),(.95,.15),(1,.50),(.95,.85),(.80,1)]
 rings=[[(x+r*k*math.cos(i*TAU/sides),y+r*k*math.sin(i*TAU/sides),z+h*zz) for i in range(sides)] for k,zz in prof]
 for q in range(len(rings)-1):
  for i in range(sides):
   n=(i+1)%sides;m.poly([rings[q][i],rings[q][n],rings[q+1][n],rings[q+1][i]],tile)
 m.poly(list(reversed(rings[0])),tile)
 if lid:
  m.poly(rings[-1],'cutwood' if shape=='barrel' else 'reed' if shape=='basket' else tile)
  m.rod((x-r*.15,y,z+h+.01),(x+r*.15,y,z+h+.015),.025,'cord' if shape=='basket' else 'cutwood',4,1,1,0)
 if shape=='barrel':
  for q in [1,len(rings)-2]:
   for i in range(sides):
    m.rod(rings[q][i],rings[q][(i+1)%sides],.018,'cord',3,1,1,0)
def circular_lid(m,rr,z,detail,tile='cutwood'):
 # Solid sealed round surface made of wooden planks and cross-rail.
 n=max(8,detail*3);pts=[(rr*math.cos(i*TAU/n),rr*math.sin(i*TAU/n),z) for i in range(n)]
 m.poly(pts,tile)
 for i in range(n):m.poly([pts[i],pts[(i+1)%n],(pts[(i+1)%n][0],pts[(i+1)%n][1],z-.10),(pts[i][0],pts[i][1],z-.10)],tile)
 for x in [-rr*.35,rr*.35]:m.rod((x,-rr*.75,z+.02),(x,rr*.75,z+.02),.055,'bark',5,1,1,0)
 if detail>=3:m.rod((-.16,0,z+.08),(.16,0,z+.08),.04,'cord',5,1,1,0)
def crate(m,c,size,detail):
 m.box(c,size,'cutwood',jitter=.012)
 x,y,z=c;w,l,h=size
 if detail>=3:
  for xx in [x-w*.45,x+w*.45]:
   for yy in [y-l*.5-.008,y+l*.5+.008]:m.box((xx,yy,z),(.07,.035,h),'weathered')
  for yy in [y-l*.5-.014,y+l*.5+.014]:m.rod((x-w*.46,yy,z-h*.43),(x+w*.46,yy,z+h*.43),.023,'weathered',4,1,1,0)
def annulus(m,r,inner,z,n,tile="stone"):
 for i in range(n):
  a=TAU*i/n;b=TAU*(i+1)/n
  m.poly([(inner*math.cos(a),inner*math.sin(a),z),(r*math.cos(a),r*math.sin(a),z),(r*math.cos(b),r*math.sin(b),z),(inner*math.cos(b),inner*math.sin(b),z)],tile)
def field_fence(m,length,y,z,detail,damage=False,woven=True):
 count=max(4,int(length/(1.1 if detail>=5 else 1.6 if detail>=3 else 2.1))+1)
 for i in range(count):
  if damage and count//3<=i<count//2:continue
  x=-length/2+i*length/(count-1)
  m.rod((x,y,z),(x,y,z+1.10+m.r.uniform(-.10,.1)),.065,'bark',5,.86,1,.018)
 for h in [.32,.72]:
  if damage:
   m.rod((-length/2,y,z+h),(-length/6,y,z+h),.036,'bark',4);m.rod((.5,y,z+h),(length/2,y,z+h),.036,'bark',4)
  else:m.rod((-length/2,y,z+h),(length/2,y,z+h),.036,'bark',4)
 if woven:
  for i in range(max(2,int(length*(3 if detail>=10 else 2 if detail>=5 else 1)))):
   x=-length/2+i*length/max(2,int(length*(3 if detail>=10 else 2 if detail>=5 else 1)))
   if damage and -length*.18<x<length*.10:continue
   m.rod((x,y+.025,z+.13),(x+.13,y+.04,z+.94),.021,'reed',3,.83,1,.02)
def fence_path(m,pts,h,detail,frame=False,damage=False,reeds=True,lowwall=False):
 for k,(a,b) in enumerate(zip(pts,pts[1:]+pts[:1])):
  a,b=Vector(a),Vector(b);length=(b-a).length;count=max(2,int(length/(.95 if detail>=5 else 1.45 if detail>=3 else 2.0)))
  for j in range(count):
   if damage and k==1 and 1<=j<count-1:continue
   p=a.lerp(b,j/count);m.rod(p,p+Vector((0,0,h+m.r.uniform(-.07,.10))),.073,'bark',5 if detail>=5 else 4,.89,1,.012)
  if frame:continue
  for hh in [.23,h*.77]:
   if damage and k==1:continue
   m.rod(a+Vector((0,0,hh)),b+Vector((0,0,hh)),.041,'bark',4)
  if reeds:
   for j in range(count):
    if damage and k==1 and 1<=j<count-1:continue
    p=a.lerp(b,j/count);q=a.lerp(b,(j+1)/count)
    m.poly([p+Vector((0,0,.14)),q+Vector((0,0,.14)),q+Vector((0,0,h*.85)),p+Vector((0,0,h*.85))],'reed')
    if detail>=5:
     m.rod(p+Vector((0,0,.20)),q+Vector((0,0,h*.76)),.024,'bark',3)
  if lowwall:
   for j in range(count):
    p=a.lerp(b,(j+.5)/count);m.rock(tuple(p),(.30,.30,.27),'stone',5)
def trough(m,w,l,h,detail,x=0,y=0,water=True):
 # Carved hollow exterior vessel (no building interior).
 a=w/2;b=l/2;wall=.14
 m.box((x,y,.10),(w,l,.20),'stone',jitter=.015)
 for side in [-1,1]:
  m.box((x,y+side*(b-wall/2),h/2),(w,wall,h),'stone',jitter=.018)
  m.box((x+side*(a-wall/2),y,h/2),(wall,l-2*wall,h),'stone',jitter=.018)
 if water:m.poly([(x-a+wall,y-b+wall,h*.74),(x+a-wall,y-b+wall,h*.74),(x+a-wall,y+b-wall,h*.74),(x-a+wall,y+b-wall,h*.74)],'water')
def hay_bale(m,c,w,l,h,detail):
 m.box(c,(w,l,h),'straw',jitter=.024)
 for x in [c[0]-w*.26,c[0]+w*.26]:
  for y in [c[1]-l/2-.012,c[1]+l/2+.012]:m.rod((x,y,c[2]-h/2),(x,y,c[2]+h/2),.018,'cord',3,1,1,0)
def ruin(m,n,w,l):
 if n in [51,53,55]:
  pts=[(-w*.42,-l*.38,0),(w*.42,-l*.38,0),(w*.42,l*.38,0),(-w*.42,l*.38,0)]
  for i,(a,b) in enumerate(zip(pts,pts[1:]+pts[:1])):
   if i==2:continue
   for j in range(3):
    p=Vector(a).lerp(Vector(b),j/3);m.rod(p,p+Vector((.14,.06,.25+m.r.uniform(0,.25))),.07,'weathered',4)
   if i==0:m.rod(Vector(a)+Vector((.02,.16,.1)),Vector(b)+Vector((0,-.1,.17)),.045,'bark',4)
  if n==55:
   for x in [-w*.37,-w*.15,w*.12]:m.rock((x,-l*.3,0),(.28,.22,.18),'stone',5)
 elif n==59:
  for x in [-w*.32,0,w*.28]:m.rock((x,-l*.22,0),(.42,.21,.28),'stone',5)
  m.box((w*.20,l*.11,.17),(w*.45,.16,.32),'stone',yaw=.12,jitter=.02)
 elif n==56:
  for x in [-1.4,1.4]:m.rod((x,.58,.02),(x+.18,.72,.38),.075,'weathered',4)
  m.strip((-1.35,-.75,.13),(1.05,-.64,.10),(.62,.58,.27),(-1.21,.42,.18),'reed',4,.06)
  m.box((.28,-.9,.14),(.57,.90,.09),'cutwood',yaw=.3)
 elif n==57:
  for j in range(3):
   x=-w*.36+j*w*.36;m.rod((x,-.85,.03),(x+.38,-.65,.25),.071,'bark',4)
  m.rod((-w*.39,-1,.11),(w*.32,.55,.18),.08,'weathered',5)
  for j in range(3):hay_bale(m,(-1.1+j*.62,.28,.17),.55,.40,.23,1)
 else:
  # Source-specific collapsed shelter remains with actual former structure footprint and material.
  if n in (54,58):foundation(m,w*.9,l*.86,.14,1,'stone')
  for x in [-w*.4,w*.4]:
   for y in [-l*.38,l*.38]:m.rod((x,y,.02),(x+.17,y+.1,.42 if x<0 else .2),.09,'weathered',5)
  m.rod((-w*.41,-l*.35,.13),(w*.40,l*.11,.2),.10,'bark',5)
  m.strip((-w*.35,-l*.38,.12),(-w*.02,-l*.30,.17),(-w*.06,l*.22,.28),(-w*.29,l*.18,.07),'thatch',4,.04)
  if n==58:
   for j in range(3):hay_bale(m,(w*.17+j*.55,.62,.24),.62,.48,.36,1)
  if n==60:vessel(m,(w*.31,-l*.24,.05),.18,.25,'mud',7,'jar',False)
 return m
def create(n,lod,state='finished'):
 detail={'MASTER':11,'R0':5,'R1':3,'R2':1}[lod];m=Mesh(n*1700+88);frame=state=='frame';damage=state=='damaged'
 dims={51:(8,8),52:(6,4),53:(10,8),54:(12,6),55:(8,6),56:(5,4),57:(8,3),58:(10,7),59:(4,2),60:(6,5)}
 if state=='ruined':return ruin(m,n,*dims[n])
 if n==51:
  # Rounded-corner woven pen with an open access break and visibly distinct low shelter.
  pts=[(-3.68,-3.05,0),(-3.68,3.05,0),(-2.7,3.68,0),(2.7,3.68,0),(3.68,3.05,0),(3.68,-3.05,0),(.72,-3.68,0),(.72,-3.42,0),(-.72,-3.42,0),(-.72,-3.68,0)]
  # Gate at one end represented by a low openable visual panel, not simulated.
  fence_path(m,pts,1.0,detail,frame,damage,True)
  if not frame:
   m.rod((-.70,-3.68,.12),(.70,-3.68,.12),.055,'cutwood',4)
   m.rod((-.70,-3.68,.83),(.70,-3.68,.83),.055,'cutwood',4)
 elif n==52:
  # Drier sloping goat shelter: raised stony base with asymmetric single-slope roof, ventilated front.
  w,l=5.55,3.40;foundation(m,w,l,.23,detail,'stone')
  for x in [-w/2,0,w/2]:
   m.rod((x,-l/2,.23),(x,-l/2,2.45),.095,'bark',5)
   m.rod((x,l/2,.23),(x,l/2,1.80),.095,'bark',5)
   m.rod((x,-l/2,2.45),(x,l/2,1.80),.078,'bark',5)
  if not frame:
   m.poly([(-w/2,l/2,.25),(w/2,l/2,.25),(w/2,l/2,1.79),(-w/2,l/2,1.79)],'weathered')
   for x in [-w/2,w/2]:m.poly([(x,-l/2,.25),(x,l/2,.25),(x,l/2,1.80),(x,-l/2,2.45)],'reed')
   for j in range(max(2,detail)):
    f=j/max(2,detail);g=min(1,(j+1.1)/max(2,detail))
    if damage and j>detail//2:continue
    y=-l/2-.19+f*(l+.38);yy=-l/2-.19+g*(l+.38)
    m.strip((-w/2-.22,y,2.51-.70*f),(w/2+.22,y,2.51-.70*f),(w/2+.22,yy,2.51-.70*g),(-w/2-.22,yy,2.51-.70*g),'thatch',detail+2,.025)
 elif n==53:
  # Sheep fold: large oval perimeter, partial thatch lean-to along back, no duplicated pig/pen geometry.
  nn=12 if detail>=5 else 10 if detail>=3 else 8
  pts=[(4.65*math.cos(TAU*i/nn),3.66*math.sin(TAU*i/nn),.03) for i in range(nn)]
  fence_path(m,pts,1.13,detail,frame,damage,True)
  if not frame:
   for x in [-2.2,0,2.2]:
    for y in [1.64,2.96]:m.rod((x,y,.03),(x,y,1.75 if y>2 else 2.11),.08,'bark',5)
   m.strip((-2.45,1.44,2.15),(2.45,1.44,2.15),(2.45,3.02,1.78),(-2.45,3.02,1.78),'thatch',detail+2,.04)
 elif n==54:
  # Cattle byre: large broad gabled shelter, partly open frontage with wide service bays and robust wood posts.
  w,l,h=11.25,5.35,2.55;foundation(m,w,l,.27,detail if detail<5 else 3)
  posts(m,w,l,.27,h,detail,5,True)
  if not frame:
   m.poly([(-w/2,l/2,.27),(w/2,l/2,.27),(w/2,l/2,.27+h),(-w/2,l/2,.27+h)],'weathered')
   for x in [-w/2,w/2]:m.poly([(x,-l/2,.27),(x,l/2,.27),(x,l/2,.27+h),(x,-l/2,.27+h)],'weathered')
   # Lower rail with broad entrances, visible bay divider posts remain accessible.
   for a,b in [(-w/2,-3.0),(-1.85,-.35),(1.05,2.65),(3.75,w/2)]:
    m.poly([(a,-l/2,.27),(b,-l/2,.27),(b,-l/2,1.26),(a,-l/2,1.26)],'weathered')
   gable_ends(m,w,l,.27+h,1.63,'weathered');roof_gable(m,12.0,6.0,.27+h,1.63,detail,damage)
   trough(m,2.35,.84,.55,detail,-w*.30,-l/2-.60,False)
 elif n==55:
  # Rectangular pig enclosure: low stone base + plank boundary, drainable muddy yard, sheltered corner.
  pts=[(-3.65,-2.65,0),(-3.65,2.65,0),(3.65,2.65,0),(3.65,-2.65,0)]
  fence_path(m,pts,.97,detail,frame,damage,False,True)
  if not frame:
   m.box((0,0,.04),(6.95,4.96,.08),'mud',jitter=.01)
   for a,b in zip(pts,pts[1:]+pts[:1]):
    a,b=Vector(a),Vector(b)
    if damage and a.x>0:continue
    m.poly([a+Vector((0,0,.24)),b+Vector((0,0,.24)),b+Vector((0,0,.90)),a+Vector((0,0,.90))],'weathered')
   for x in [-3.42,-1.1]:
    for y in [.83,2.43]:m.rod((x,y,.03),(x,y,1.42 if y>2 else 1.78),.085,'bark',5)
   m.strip((-3.62,.62,1.81),(-.92,.62,1.81),(-.92,2.57,1.45),(-3.62,2.57,1.45),'thatch',detail+1,.025)
 elif n==56:
  # Poultry coop small raised box and external ramp with fenced run.
  w,l,z,h=2.65,2.36,.50,1.37
  for x in [-w/2,w/2]:
   for y in [-l/2,l/2]:m.rod((x,y,0),(x,y,z+h),.075,'bark',5)
  if not frame:
   m.box((0,0,z),(w+.12,l+.12,.11),'cutwood')
   facade(m,w,l,z+.06,h,'reed',True,1,detail=detail,half_damage=damage)
   gable_ends(m,w,l,z+h,.76,'reed');roof_gable(m,3.20,2.96,z+h,.76,detail,damage)
   m.poly([(-.35,-l/2-.94,.04),(.35,-l/2-.94,.04),(.35,-l/2,.55),(-.35,-l/2,.55)],'cutwood')
   for j in range(5 if detail>=3 else 3):
    f=j/(5 if detail>=3 else 3);m.rod((-.35,-l/2-.94+.94*f,.08+.49*f),(.35,-l/2-.94+.94*f,.08+.49*f),.023,'cutwood',4)
   pts=[(-2.34,-1.94,0),(-2.34,1.75,0),(2.34,1.75,0),(2.34,-1.94,0)]
   fence_path(m,pts,.82,max(1,detail-2),False,damage,False)
 elif n==57:
  # Tall, open, sunny fodder rack with horizontal drying poles and sparse bundles.
  w,l=7.40,2.44
  for x in [-w/2,-w/6,w/6,w/2]:
   for y in [-l/2,l/2]:m.rod((x,y,0),(x,y,2.43),.09,'bark',5)
   m.rod((x,-l/2,2.40),(x,l/2,2.40),.07,'bark',5)
  for y in [-l/2,0,l/2]:
   for z in [.83,1.62,2.40]:m.rod((-w/2,y,z),(w/2,y,z),.045,'bark',4)
  if not frame:
   count=3 if detail<3 else 5 if detail<5 else 8
   for y in [-l/2,0,l/2]:
    for i in range(count):
     if damage and 2<=i<=3:continue
     x=-w/2+(i+.5)*w/count
     for z in [.87,1.66]:
      hay_bale(m,(x,y,z),min(.67,w/count*.85),.38,.22,detail)
 elif n==58:
  # Tall hay barn, stone plinth and high ridge with external fodder bales under eaves.
  w,l,h=9.4,6.35,3.46;foundation(m,w,l,.34,detail if detail<5 else 3)
  posts(m,w,l,.34,h,detail,4,True)
  if not frame:
   facade(m,w,l,.34,h,'weathered',True,1,detail=detail,half_damage=damage)
   gable_ends(m,w,l,.34+h,2.3,'weathered');roof_gable(m,10,7,.34+h,2.3,detail,damage)
   for x in [-3.75,3.75]:m.box((x,-l/2-.04,.34+2.95),(.24,.13,.19),'cutwood')
   for i in range(3 if detail<3 else 5):
    x=-3.4+(i%3)*.72 if i<3 else 2.8+(i-3)*.72
    hay_bale(m,(x,-l/2-.50,.36),(.60),.65,.52,detail)
 elif n==59:
  # Freestanding carved stone watering trough, visibly hollow basin with cheap water plane.
  if frame:
   m.box((0,0,.16),(3.7,1.68,.29),'stone',jitter=.025)
   m.box((0,-.79,.34),(3.7,.16,.48),'stone',jitter=.02)
  elif damage:
   m.box((0,0,.11),(3.7,1.7,.22),'stone',jitter=.02)
   m.box((0,.79,.40),(3.7,.18,.72),'stone',jitter=.02)
   m.box((-1.70,0,.39),(.24,1.48,.71),'stone',jitter=.02)
   for x in [-1.3,-.4,.45,1.2]:m.rock((x,-.65,.03),(.23,.22,.24),'stone',5)
  else:
   if detail<=1:
    # Far shell: outer sides, top rim and inner water plane, no hidden solid blocks.
    a,b,h=1.875,.84,.75;wall=.14
    m.poly([(-a,-b,0),(a,-b,0),(a,b,0),(-a,b,0)],'stone')
    for y,sg in [(-b,-1),(b,1)]:
     m.poly([(-a,y,0),(a,y,0),(a,y,h),(-a,y,h)],'stone')
     m.poly([(-a,y,h),(a,y,h),(a,y-sg*wall,h),(-a,y-sg*wall,h)],'stone')
    for x,sg in [(-a,-1),(a,1)]:
     m.poly([(x,-b,0),(x,b,0),(x,b,h),(x,-b,h)],'stone')
     m.poly([(x,-b,h),(x,b,h),(x-sg*wall,b,h),(x-sg*wall,-b,h)],'stone')
    m.poly([(-a+wall,-b+wall,h*.74),(a-wall,-b+wall,h*.74),(a-wall,b-wall,h*.74),(-a+wall,b-wall,h*.74)],'water')
   else:trough(m,3.75,1.68,.75,detail)
   if detail>=5:
    for x in [-1.25,0,1.25]:
     m.rock((x,-.82,.015),(.22,.14,.16),'stone',5)
 elif n==60:
  # Milking shed: compact open frontage, low wattle sides, angled covered service porch and visible jars.
  w,l,h=5.45,4.25,2.05;foundation(m,w,l,.26,detail)
  posts(m,w,l,.26,h,detail,3,True)
  if not frame:
   m.poly([(-w/2,l/2,.26),(w/2,l/2,.26),(w/2,l/2,.26+h),(-w/2,l/2,.26+h)],'reed')
   for x in [-w/2,w/2]:m.poly([(x,-l/2,.26),(x,l/2,.26),(x,l/2,.26+h),(x,-l/2,.26+.92)],'reed')
   for a,b in [(-w/2,-.74),(.74,w/2)]:m.poly([(a,-l/2,.26),(b,-l/2,.26),(b,-l/2,1.16),(a,-l/2,1.16)],'weathered')
   gable_ends(m,w,l,.26+h,1.02,'reed');roof_gable(m,6.0,5.0,.26+h,1.02,detail,damage)
   for x in [-1.84,1.84]:m.rod((x,-l/2-.56,.02),(x,-l/2-.56,1.94),.07,'bark',5)
   m.strip((-2.05,-l/2-.73,1.98),(2.05,-l/2-.73,1.98),(2.05,-l/2,2.34),(-2.05,-l/2,2.34),'reed',detail+2,.02)
   for i in range(2 if detail<=1 else 3):vessel(m,(-1.52+(i%3)*.42,-l/2-.32,.26),.16,.37,'mud',7 if detail>=3 else 5,'jar')
 return m
names=['Woven Animal Pen','Goat Shelter','Sheep Fold','Cattle Byre','Pig Enclosure','Poultry Coop','Fodder Drying Rack','Hay Barn','Animal Watering Trough','Primitive Milking Shed']
roles=['rounded woven pen and low gate','raised dry sloping goat shelter','large oval sheep fold with rear shelter','broad cattle byre with service openings and trough','low timber/stone pig yard and corner shade','raised poultry coop with ramp and enclosure','sunny open fodder drying rack and bundled straw','tall timber hay barn with bale staging','hollow stone watering trough','compact open milking shelter with service awning and clay jars']
root=bpy.context.scene.collection;collection=bpy.data.collections.new('OriginFall Livestock source');root.children.link(collection)
records=[];export_objs=[]
for n,name in enumerate(names,51):
 aid=f'BLD-{n:06}';col=bpy.data.collections.new(aid+' '+name);collection.children.link(col)
 rec={'id':aid,'name':name,'geometry_signature':roles[n-51],'material':'shared early housing natural atlas, albedo and normal','source':'docs/buildings/originfall_buildings_batch_002.md','source_collection':col.name,'lods':{},'states':{}}
 loc=((n-51)%5*27,(n-51)//5*27,0)
 for lod in ['MASTER','R0','R1','R2']:
  o=create(n,lod).mesh(aid+'_'+lod,col,loc if lod=='MASTER' else (0,0,0));o['asset_id']=aid;o['role']=roles[n-51];o['lod']=lod
  o.data.calc_loop_triangles();rec['lods'][lod]={'object':o.name,'triangles':len(o.data.loop_triangles),'vertices':len(o.data.vertices)}
  if lod!='MASTER':export_objs.append(o);o.hide_set(True);o.hide_render=True
 for state in ['frame','damaged','ruined']:
  o=create(n,'R1',state).mesh(aid+'_'+state,col);o['asset_id']=aid;o['state']=state;o.data.calc_loop_triangles()
  rec['states'][state]={'object':o.name,'triangles':len(o.data.loop_triangles)};o.hide_set(True);o.hide_render=True;export_objs.append(o)
 records.append(rec)
bpy.ops.wm.save_as_mainfile(filepath=str(OUT/'Early_Livestock_006.blend'),compress=True)
for o in bpy.context.selected_objects:o.select_set(False)
for o in export_objs:o.hide_set(False);o.hide_render=False;o.select_set(True)
bpy.context.view_layer.objects.active=export_objs[0]
bpy.ops.export_scene.gltf(filepath=str(OUT/'Early_Livestock_006.glb'),export_format='GLB',use_selection=True,export_apply=False,export_texcoords=True,export_normals=True,export_materials='EXPORT',export_yup=True,export_cameras=False)
for o in export_objs:o.select_set(False);o.hide_set(True);o.hide_render=True
world=scene.world;world.use_nodes=True;world.node_tree.nodes['Background'].inputs[0].default_value=(.43,.55,.70,1);world.node_tree.nodes['Background'].inputs[1].default_value=.65
ground_mat=bpy.data.materials.new('Preview ground');ground_mat.diffuse_color=(.18,.21,.18,1)
bpy.ops.mesh.primitive_plane_add(size=44);ground=bpy.context.object;ground.data.materials.append(ground_mat)
def aim(obj,pt):obj.rotation_euler=(Vector(pt)-obj.location).to_track_quat('-Z','Y').to_euler()
bpy.ops.object.light_add(type='AREA');key=bpy.context.object;key.data.energy=2900;key.data.shape='DISK';key.data.size=10
bpy.ops.object.light_add(type='AREA');fill=bpy.context.object;fill.data.energy=1200;fill.data.size=7
bpy.ops.object.camera_add();cam=bpy.context.object;scene.camera=cam;cam.data.type='ORTHO'
scene.render.engine='CYCLES';scene.cycles.samples=20;scene.cycles.use_denoising=False;scene.render.resolution_x=450;scene.render.resolution_y=450;scene.render.resolution_percentage=100;scene.render.image_settings.file_format='PNG';scene.view_settings.view_transform='AgX'
masters=[bpy.data.objects[f'BLD-{n:06}_MASTER'] for n in range(51,61)]
for n,o in enumerate(masters,51):
 for q in masters:q.hide_render=q!=o
 height=o.dimensions.z;span=max(o.dimensions.x,o.dimensions.y);pt=o.location+Vector((0,0,height*.40))
 ground.location=(o.location.x,o.location.y,-.14);key.location=o.location+Vector((4,-9,13));aim(key,pt)
 fill.location=o.location+Vector((-8,8,9));aim(fill,pt);cam.data.ortho_scale=max(9,span*1.48)
 cam.location=o.location+Vector((12,-16,11.0));aim(cam,pt);scene.render.filepath=str(OUT/f'preview_{n:02}.png');bpy.ops.render.render(write_still=True)
 o.hide_render=True;low=bpy.data.objects[f'BLD-{n:06}_R0'];low.location=o.location;low.hide_render=False
 scene.render.filepath=str(OUT/f'R0_{n:02}.png');bpy.ops.render.render(write_still=True);# Render a compact actual exterior map icon without ground or interior.
 ground.hide_render=True;scene.render.film_transparent=True;scene.render.resolution_x=128;scene.render.resolution_y=128
 scene.render.filepath=str(OUT/f'map_{n:02}.png');scene.cycles.samples=8;bpy.ops.render.render(write_still=True)
 scene.render.film_transparent=False;ground.hide_render=False;scene.render.resolution_x=450;scene.render.resolution_y=450;scene.cycles.samples=20
 low.hide_render=True;low.location=(0,0,0)
(OUT/'manifest.json').write_text(json.dumps({'pack':'Early Livestock 006','blender':bpy.app.version_string,'records':records,'note':'Exterior meshes only; no game implementation or measured Android FPS. R0-R2 and three state proxies; shared atlas.'},indent=2))
print('DONE',[(r['id'],r['lods']['R0']['triangles'],r['lods']['R1']['triangles'],r['lods']['R2']['triangles']) for r in records])
