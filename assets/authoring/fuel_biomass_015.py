"""OriginFall: ten authored fuel and biomass exterior structures; Blender 4.3.2.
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
 mat=bpy.data.materials.new('OriginFall Shore natural atlas');mat.use_nodes=True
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
def woodpile(m,x,y,w,l,rows,d):
 # Actual cut-log cross-sections and surface bark, shared atlas. No decorative trees in building mesh.
 cnt=4 if d>=5 else 3 if d>=3 else 2
 for j in range(rows):
  for i in range(max(1,cnt-j)):
   xx=x-w*.42+(i+.5+j*.4)*w*.85/cnt;z=.13+j*.24
   m.rod((xx,y-l*.45,z),(xx+.07*m.r.uniform(-1,1),y+l*.45,z+.035),.13,'bark',7 if d>=5 else 5 if d>=3 else 4,.93,2 if d>=5 else 1,.025)
def mound(m,x,y,r,h,d,tile='mud',damage=False,base=.13):
 # Neutral sculpted exterior only; no real production process or internal geometry.
 N=28 if d>=5 else 18 if d>=3 else 10;B=7 if d>=5 else 5 if d>=3 else 3
 def P(a,t):return (x+r*math.cos(t*PI/2)*math.cos(a)*(1+.035*math.sin(5*a)),y+r*math.cos(t*PI/2)*math.sin(a)*(1+.035*math.sin(5*a)),base+h*math.sin(t*PI/2))
 for j in range(B):
  for k in range(N):
   if damage and j>=B//2 and k in (1,2,3):continue
   a=k*TAU/N;b=(k+1)*TAU/N;m.poly([P(a,j/B),P(b,j/B),P(b,(j+1)/B),P(a,(j+1)/B)],tile)
def shell_ring(m,r,h,d,tile='brick',damage=False):
 N=24 if d>=5 else 16 if d>=3 else 10
 for k in range(N):
  a=k*TAU/N;b=(k+1)*TAU/N
  if damage and k in (1,2,3):continue
  m.poly([(r*math.cos(a),r*math.sin(a),.10),(r*math.cos(b),r*math.sin(b),.10),(r*.93*math.cos(b),r*.93*math.sin(b),h),(r*.93*math.cos(a),r*.93*math.sin(a),h)],tile)
 m.poly([(r*.93*math.cos(k*TAU/N),r*.93*math.sin(k*TAU/N),h) for k in range(N)],'dark')
def shed(m,w,l,h,d,frame,damage=False,roof='thatch'):
 for x in [-w*.42,w*.42]:
  for y in [-l*.39,l*.39]:m.rod((x,y,.08),(x,y,h),.10,'bark',6 if d>=3 else 4)
 for y in [-l*.39,l*.39]:m.rod((-w*.43,y,h),(w*.43,y,h),.08,'bark',5)
 if not frame:roof_gable(m,w,l,h,.94,d,damage,roof)
def ruin(m,n,w,l):
 if n==141:
  for i in range(8):
   a=i*TAU/11;m.rock((w*.28*math.cos(a),l*.26*math.sin(a),.02),(.26,.28,.23+.09*(i%3)),'mud',5)
  m.box((.08,.13,.06),(w*.36,l*.32,.10),'dark',jitter=.03)
 elif n==142:
  mound(m,.14,.06,2.0,.37,1,'soil',True)
  for i in range(5):
   a=i*TAU/9;m.rock((2.15*math.cos(a),2.15*math.sin(a),.03),(.30,.32,.16),'mud',5)
 elif n==143:
  foundation(m,w*.80,l*.77,.10,1,'stone')
  for i in range(6):
   a=i*TAU/9;m.rock((1.61*math.cos(a),1.61*math.sin(a),.10),(.29,.38,.38+.13*(i%3)),'mud',5)
  m.box((-.60,-1.52,.31),(.33,.30,.38),'stone');m.box((.60,-1.52,.31),(.33,.30,.38),'stone')
 elif n==144:
  foundation(m,w*.80,l*.77,.12,1,'stone')
  for i in range(8):
   a=i*TAU/12;b=(i+1)*TAU/12;h=.40+.14*(i%3)
   m.poly([(1.88*math.cos(a),1.88*math.sin(a),.12),(1.88*math.cos(b),1.88*math.sin(b),.12),(1.79*math.cos(b),1.79*math.sin(b),h),(1.79*math.cos(a),1.79*math.sin(a),h)],'brick')
  for i in range(5):m.rock((-.9+i*.42,-1.2,.13),(.25,.21,.27),'brick',5)
 elif n==150:
  foundation(m,w*.84,l*.72,.12,1,'stone')
  m.box((-2.24,.3,.43),(.35,3.09,.65),'brick',jitter=.03)
  m.box((-.87,1.34,.32),(2.7,.35,.44),'brick',jitter=.03)
  m.box((-2.51,-.15,.69),(.54,.54,1.15),'brick',jitter=.02)
  vessel(m,(1.48,-1.1,.13),.31,.29,'mud',6,'jar',False)
 elif n in (145,147,148):
  foundation(m,w*.87,l*.77,.16,1)
  m.box((-w*.34,-.13,.46),(.30,l*.64,.84),'brick',jitter=.03)
  m.box((.08,l*.30,.32),(w*.62,.34,.60),'stone',jitter=.03)
  for i in range(5):m.rock((-1.12+i*.62,-l*.22,.15),(.27,.24,.25),'slate',5)
  if n==145:m.rod((-1.5,-l*.28,.42),(.15,-l*.13,.39),.36,'slate',7,1,1,0)
  if n==148:m.rod((1.1,-l*.27,.51),(3.05,-l*.12,.49),.50,'slate',8,1,1,0)
 else:
  foundation(m,w*.82,l*.73,.1,1,'soil')
  for x in [-w*.35,w*.35]:m.rod((x,-l*.29,.05),(x+.16,-l*.22,.42),.09,'weathered',5)
  if n==146:woodpile(m,0,.18,w*.60,l*.42,1,1)
  else:
   for k in range(5):m.rock((-1.1+k*.5,.15,.12),(.34,.32,.19),'weathered',5)
 return m
def create(n,lod,state='finished'):
 d={'MASTER':11,'R0':5,'R1':3,'R2':1}[lod];m=Mesh(n*1913+17);frame=state=='frame';damage=state=='damaged'
 dims={141:(5.2,4.2),142:(6.8,5.5),143:(5.6,5.1),144:(7.5,6.3),145:(11.0,7.5),146:(8.3,5.6),147:(10,7.3),148:(17,10.5),149:(7,5.8),150:(9.4,7.3)}
 w,l=dims[n]
 if state=='ruined':return ruin(m,n,w,l)
 if n==141:
  # Flat terrain inset with ash-colored center and irregular perimeter; no operating internals.
  count=16 if d>=5 else 10 if d>=3 else 7
  for i in range(count):
   a=i*TAU/count;b=(i+1)*TAU/count
   m.poly([(w*.43*math.cos(a),l*.43*math.sin(a),.12),(w*.43*math.cos(b),l*.43*math.sin(b),.12),(w*.28*math.cos(b),l*.28*math.sin(b),-.18),(w*.28*math.cos(a),l*.28*math.sin(a),-.18)],'mud')
  m.poly([(w*.28*math.cos(i*TAU/count),l*.28*math.sin(i*TAU/count),-.17 if frame else -.10) for i in range(count)],'soil' if frame else 'dark')
  if not frame:
   for i in range(count):
    if damage and 2<=i<5:continue
    a=i*TAU/count;m.rock((w*.40*math.cos(a),l*.40*math.sin(a),.04),(.23,.19,.20),'stone',5)
 elif n==142:
  if frame:
   for i in range(9 if d>=3 else 6):
    a=i*TAU/(9 if d>=3 else 6);m.rock((2.19*math.cos(a),2.19*math.sin(a),.02),(.27,.25,.22),'stone',5)
  else:
   mound(m,0,0,2.45,1.45,d,'soil',damage)
   for i in range(5 if d>=3 else 3):
    a=(i+1)*.74;m.rock((2.40*math.cos(a),2.40*math.sin(a),.02),(.25,.22,.21),'mud',5)
 elif n==143:
  foundation(m,w*.84,l*.85,.20,d)
  if frame:shell_ring(m,1.62,.62,d,'mud')
  else:
   mound(m,0,.28,1.88,2.15,d,'mud',damage)
   m.box((0,-1.58,.49),(.90,.12,.66),'dark')
   m.box((0,-1.64,.91),(1.21,.36,.23),'stone')
   for x in [-.60,.60]:m.rock((x,-1.50,.23),(.24,.28,.54),'stone',5)
   woodpile(m,-1.72,-1.87,.88,1.24,1,d)
 elif n==144:
  foundation(m,w*.87,l*.84,.27,d)
  if frame:shell_ring(m,2.10,.76,d,'brick')
  else:
   shell_ring(m,2.19,1.79,d,'brick',damage);mound(m,0,0,2.04,1.55,d,'brick',damage,1.79)
   m.box((0,-2.14,.79),(1.16,.14,1.14),'dark')
   for x in [-.73,.73]:m.box((x,-2.17,.85),(.30,.42,1.30),'brick')
   m.box((0,-2.18,1.53),(1.75,.32,.26),'stone')
   m.box((2.50,.35,.54),(.83,1.02,.64),'brick')
 elif n==145:
  # Industrial closed vessel silhouette and external weather shelter; no internal parts.
  foundation(m,w*.94,l*.88,.35,d);posts(m,w*.92,l*.80,.35,3.60,d,4)
  if not frame:
   facade(m,w*.92,l*.80,.35,3.60,'brick',True,3,detail=min(d,3),half_damage=damage)
   flat_roof(m,w,l,3.95,'slate',d,False)
   m.box((2.48,-l*.41,1.26),(2.3,.18,2.10),'weathered')
   for x in [-3.05,-1.03]:
    m.rod((x,-l*.43,.47),(x,-l*.43,2.52),.67,'slate',12 if d>=5 else 8 if d>=3 else 6,1,1,0)
   m.box((w*.36,l*.13,4.37),(.68,.68,.78),'slate')
 elif n==146:
  m.box((0,0,.055),(w*.94,l*.89,.11),'soil')
  for x in [-3.42,3.42]:
   for y in [-1.86,1.86]:m.rod((x,y,.08),(x,y,1.08),.09,'bark',5 if d>=3 else 4)
  if not frame:
   for x in [-2.40,1.93]:woodpile(m,x,.31,2.70,2.8,2 if d>=3 else 1,d)
   for x,y in [(-1.4,-1.77),(1.33,-1.75)]:m.rod((x,y,.04),(x,y,.65),.35,'bark',8 if d>=5 else 6 if d>=3 else 5,.94,1,0)
   if not damage:
    for i in range(4 if d>=3 else 2):m.box((-1.1+i*.61,-.80,.14),(.37,1.2,.18),'cutwood',yaw=.07*i)
 elif n==147:
  foundation(m,w*.95,l*.88,.32,d);posts(m,w*.91,l*.85,.32,3.3,d,4)
  if not frame:
   facade(m,w*.91,l*.85,.32,3.3,'slate',True,2,detail=d,half_damage=damage)
   gable_ends(m,w*.91,l*.85,3.62,1.15,'slate');roof_gable(m,w,l,3.62,1.15,d,damage,'slate')
   m.box((-1.92,-l*.46,.52),(2.23,1.24,.55),'stone')
   m.box((1.71,-l*.45,1.28),(2.1,.17,2.35),'weathered')
   for i in range(4 if d>=3 else 2):m.rock((-2.55+i*.42,-l*.47,.85),(.34,.23,.12),'cutwood',5)
 elif n==148:
  foundation(m,w*.94,l*.87,.38,3 if d==5 else d)
  if frame:posts(m,w*.92,l*.83,.38,4.52,d,4)
  else:
   facade(m,w*.92,l*.83,.38,4.52,'brick',True,3,detail=min(d,3),half_damage=damage);flat_roof(m,w,l,4.90,'slate',d,False)
   for x in [-5.3,-2.5]:
    # Opaque silo-like exterior shapes; no working internals.
    m.rod((x,l*.20,4.92),(x,l*.20,7.05),1.03,'slate',16 if d>=5 else 10 if d>=3 else 8,.98,1,0)
    m.rod((x,l*.20,7.05),(x,l*.20,7.62),1.0,'slate',12 if d>=5 else 8,.12,1,0)
   for x in [-5.2,0,5.2]:m.box((x,-l*.44,1.69),(2.62,.17,2.92),'weathered')
   m.box((w*.30,l*.21,5.19),(1.65,1.42,.57),'slate')
 elif n==149:
  foundation(m,w*.94,l*.87,.17,d,'stone')
  shed(m,w*.85,l*.68,2.27,d,frame,damage,'reed')
  if not frame:
   for x in [-2.10,0,2.10]:
    m.box((x,-l*.30,.49),(1.43,1.14,.69),'stone')
    m.box((x,-l*.30,.87),(1.32,.99,.10),'weathered',jitter=.02)
   for i in range(3 if d>=3 else 1):vessel(m,(-.9+i*.85,l*.12,.18),.26,.43,'mud',8 if d>=5 else 6,'jar',True)
 elif n==150:
  foundation(m,w*.92,l*.83,.28,d)
  if frame:posts(m,w*.85,l*.78,.28,2.41,d,3)
  else:
   m.box((-1.62,.20,1.36),(4.38,4.25,2.29),'brick')
   flat_roof(m,4.6,4.5,2.50,'tile',min(3,d),True,offset=(-1.62,.20))
   m.box((-2.64,-.18,3.52),(.66,.66,2.18),'brick')
   m.box((-2.64,-.18,4.66),(.85,.85,.16),'stone')
   # Exterior covered stock platform, distinct role silhouette.
   for x in [1.03,3.92]:
    for y in [-1.74,1.42]:m.rod((x,y,.29),(x,y,2.36),.09,'bark',5 if d>=3 else 4)
   m.strip((.78,-2.02,2.35),(4.18,-2.02,2.35),(4.18,1.62,2.83),(.78,1.62,2.83),'tile',max(1,d),.025)
   for i in range(3 if d>=3 else 1):vessel(m,(1.48+i*.79,-1.45,.30),.34,.52,'mud',9 if d>=5 else 6,'jar',not damage)
 return m
names=['Primitive Charcoal Pit','Earthen Charcoal Mound','Clay Charcoal Kiln','Brick Charcoal Kiln','Industrial Charcoal Retort','Firewood Cutting Yard','Woodchip Production Workshop','Wood Pellet Factory','Wood Ash Collection and Processing Yard','Wood Tar and Pitch Production Kiln']
roles=['shallow clay and earth exterior depression','rounded earthen mound','clay dome masonry exterior','brick circular kiln shell with exterior door','industrial vessel silhouettes and closed brick shell','open wood yard and grouped logs','metal roof woodworking factory and loading apron','industrial pellets factory with exterior storage silhouettes','covered ash yard and sealed bins','brick kiln exterior with covered stock platform']
root=bpy.context.scene.collection;collection=bpy.data.collections.new('OriginFall Fuel and biomass source');root.children.link(collection)
records=[];export_objs=[]
for n,name in enumerate(names,141):
 aid=f'BLD-{n:06}';col=bpy.data.collections.new(aid+' '+name);collection.children.link(col)
 rec={'id':aid,'name':name,'geometry_signature':roles[n-141],'material':'shared early housing natural atlas, albedo and normal','source':'docs/buildings/originfall_buildings_batch_004.md','source_collection':col.name,'lods':{},'states':{}}
 loc=((n-141)%5*27,(n-141)//5*27,0)
 for lod in ['MASTER','R0','R1','R2']:
  o=create(n,lod).mesh(aid+'_'+lod,col,loc if lod=='MASTER' else (0,0,0));o['asset_id']=aid;o['role']=roles[n-141];o['lod']=lod
  o.data.calc_loop_triangles();rec['lods'][lod]={'object':o.name,'triangles':len(o.data.loop_triangles),'vertices':len(o.data.vertices)}
  if lod!='MASTER':export_objs.append(o);o.hide_set(True);o.hide_render=True
 for state in ['frame','damaged','ruined']:
  o=create(n,'R1',state).mesh(aid+'_'+state,col);o['asset_id']=aid;o['state']=state;o.data.calc_loop_triangles()
  rec['states'][state]={'object':o.name,'triangles':len(o.data.loop_triangles)};o.hide_set(True);o.hide_render=True;export_objs.append(o)
 records.append(rec)
bpy.ops.wm.save_as_mainfile(filepath=str(OUT/'Fuel_Biomass_015.blend'),compress=True)
for o in bpy.context.selected_objects:o.select_set(False)
for o in export_objs:o.hide_set(False);o.hide_render=False;o.select_set(True)
bpy.context.view_layer.objects.active=export_objs[0]
bpy.ops.export_scene.gltf(filepath=str(OUT/'Fuel_Biomass_015.glb'),export_format='GLB',use_selection=True,export_apply=False,export_texcoords=True,export_normals=True,export_materials='EXPORT',export_yup=True,export_cameras=False)
for o in export_objs:o.select_set(False);o.hide_set(True);o.hide_render=True
world=scene.world;world.use_nodes=True;world.node_tree.nodes['Background'].inputs[0].default_value=(.43,.55,.70,1);world.node_tree.nodes['Background'].inputs[1].default_value=.65
ground_mat=bpy.data.materials.new('Preview ground');ground_mat.diffuse_color=(.18,.21,.18,1)
bpy.ops.mesh.primitive_plane_add(size=220);ground=bpy.context.object;ground.data.materials.append(ground_mat)
def aim(obj,pt):obj.rotation_euler=(Vector(pt)-obj.location).to_track_quat('-Z','Y').to_euler()
bpy.ops.object.light_add(type='AREA');key=bpy.context.object;key.data.energy=2900;key.data.shape='DISK';key.data.size=10
bpy.ops.object.light_add(type='AREA');fill=bpy.context.object;fill.data.energy=1200;fill.data.size=7
bpy.ops.object.camera_add();cam=bpy.context.object;scene.camera=cam;cam.data.type='ORTHO'
scene.render.engine='CYCLES';scene.cycles.samples=20;scene.cycles.use_denoising=False;scene.render.resolution_x=450;scene.render.resolution_y=450;scene.render.resolution_percentage=100;scene.render.image_settings.file_format='PNG';scene.view_settings.view_transform='AgX'
masters=[bpy.data.objects[f'BLD-{n:06}_MASTER'] for n in range(141,151)]
for n,o in enumerate(masters,141):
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
(OUT/'manifest.json').write_text(json.dumps({'pack':'Fuel and Biomass 015','blender':bpy.app.version_string,'records':records,'note':'Exterior meshes only; no game implementation or measured Android FPS. R0-R2 and three state proxies; shared atlas.'},indent=2))
print('DONE',[(r['id'],r['lods']['R0']['triangles'],r['lods']['R1']['triangles'],r['lods']['R2']['triangles']) for r in records])
