"""OriginFall: ten authored settlement exteriors exterior archetypes; Blender 4.3.2.
Offline source and optimized exterior meshes. No game-side implementation.
Run: blender -b --factory-startup --python build.py -- NUMERIC_PACK_DIRECTORY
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
tiles=['bark','cutwood','thatch','copper','reed','water','stone','mud','iron','tin','cord','moss','soil','bronze','coal','snow']
colors=[(91,59,37),(146,101,60),(141,110,57),(182,178,153),(121,136,66),(39,113,106),(115,112,106),(177,112,70),(136,76,50),(100,104,113),(126,102,64),(66,82,43),(91,71,49),(132,69,42),(42,43,45),(223,231,235)]
N=192;S=N*4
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
  if name in ('bark','cutwood','thatch','reed','cord'):
   # fibrous, irregular streaks; no copied textures
   frequency={'bark':20,'cutwood':24,'thatch':58,'reed':32,'straw':66,'cord':34,'weathered':33}[name]
   h+=.20*np.sin(TAU*(xx*frequency+n*.8+n2*.6))
   h+=.075*np.sin(TAU*(xx*frequency*2.7+yy*.33+n2))
   if name=='bark':h-=.12*(np.sin(TAU*(xx*9+n))>.78)
  if name=='moss':
   h+=.09*np.sin(TAU*(yy*6+abs(xx-.5)*4))
   h+=.12*np.exp(-((xx-.5)/.015)**2)
  if name in ('granite','mud','soil','moss','limestone','sandstone','bronze','coal','snow'):
   h+=.09*np.sin(TAU*(xx*4+yy*3+n2))
   if name=='mud':h-=.17*(np.abs(np.sin(TAU*(xx*5+yy*4+n)))<.07)
  if name in ('iron','tile'):
   # material-specific courses, nonuniform mortar/weathering; visible on low-detail wall planes.
   rows=8 if name=='iron' else 10
   yp=yy*rows;xp=xx*(5 if name=='iron' else 7)+(np.floor(yp)%2)*.5
   seam=(np.minimum(yp%1,1-yp%1)<.045)|(np.minimum(xp%1,1-xp%1)<.033)
   h-=seam*.25
   h+=.055*np.sin(np.floor(xp)*2.4+np.floor(yp)*3.19)
  if name=='bronze':h+=.06*np.exp(-abs(np.sin(TAU*(xx*3+yy*2+n*.46)))*13)
  if name=='stone':h+=.10*(fine-.5)
  if name=='tin':h+=.095*np.sin(TAU*(yy*15+n*.27))
  if name=='copper':
   # Birch bark: pale with horizontal dark irregular lenticels.
   h+=.12*np.sin(TAU*(yy*7+n2*.35));h-=.40*((np.sin(TAU*(yy*9+n*.32))>.90)&(n2>.49))
  if name=='snow':h+=.18*np.sin(TAU*(xx*13+yy*9+n*1.3))
  if name=='sand':h*=.42
  if name=='obsidian':h*=.30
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
 for data,name,format in [(rgb,'settlement_exteriors_albedo','JPEG'),(normal,'settlement_exteriors_normal','PNG')]:
  if name.endswith('normal'):
   # Shared mobile normal atlas: 384 square, preserve tile boundaries.
   data=data.reshape(S//2,2,S//2,2,4).mean(axis=(1,3))
  dim=data.shape[0]
  im=bpy.data.images.new(name,width=dim,height=dim,alpha=False)
  if name.endswith('normal'):im.colorspace_settings.name='Non-Color'
  im.pixels.foreach_set(data.reshape(-1))
  im.filepath_raw=str(OUT/(name+('.jpg' if format=='JPEG' else '.png')));im.file_format=format
  im.save();im.pack()
  if name.endswith('albedo'):albedo=im
  else:normmap=im
 mat=bpy.data.materials.new('OriginFall Settlement exterior atlas');mat.use_nodes=True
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
  tile={'straw':'thatch','dark':'coal','brick':'iron','tile':'iron','weathered':'cutwood','salt':'snow','sand':'bronze','flint':'tin','obsidian':'coal','slate':'tin'}.get(tile,tile);idx=tiles.index(tile);row,col=divmod(idx,4)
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
 def leaf(self,a,b,w,tile='moss'):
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
# Distinct era-aware exterior architectural interpretations of the catalog's shared
# refining works visual family, not actual process design. No internal equipment.
def move(m,local,x,y,z=0):
 for face,uv in zip(local.f,local.uv):
  q=[local.v[i] for i in face];b=len(m.v);m.v.extend([(a+x,c+y,h+z) for a,c,h in q]);m.f.append(tuple(range(b,b+len(q))));m.uv.append(uv)
def hall(m,x,y,w,l,h,shape,tile,roof,d,frame,damage,windows=3):
 q=Mesh(int((x+11)*1049+(y+13)*881+w*487+l*337+h*29))
 if frame or d>=5:posts(q,w,l,.24,h,min(d,3),max(2,min(5,int(w/2))),shape=='gable')
 if not frame:
  if d==1:
   q.box((0,0,.24+h/2),(w,l,h),tile)
  else:facade(q,w,l,.24,h,tile,True,windows if d>=5 else min(windows,2),detail=min(d,3),half_damage=damage)
  if damage:q.box((w*.38,-l*.38,.40),(.35,.7,.32),'stone',yaw=.15)
  if shape=='gable':
   roof_gable(q,w+.4,l+.4,h+.24,l*.26,d,damage,roof);gable_ends(q,w,l,h+.24,l*.26,tile)
  elif shape=='monitor':
   flat_roof(q,w+.35,l+.35,h+.24,roof,min(d,3),False)
   q.box((0,.15,h+.60),(w*.74,l*.37,.75),tile)
   roof_gable(q,w*.80,l*.44,h+1.0,.6,d,damage,roof)
   for i in range(max(2,int(w/1.8))):
    xx=-w*.32+w*.64*(i+.5)/max(2,int(w/1.8))
    if d>=2:q.box((xx,-l*.19,h+.57),(.42,.1,.30),'dark')
  elif shape=='shed':
   q.poly([(-w/2,l/2,h+.24),(w/2,l/2,h+.24),(w/2,l/2,h+1.12),(-w/2,l/2,h+1.12)],tile)
   for xx in (-w/2,w/2):q.poly([(xx,-l/2,h+.24),(xx,l/2,h+.24),(xx,l/2,h+1.12)],tile)
   q.strip((-w*.53,-l*.53,h+.24),(w*(.23 if damage else .53),-l*.53,h+.24),(w*.53,l*.53,h+1.13),(-w*.53,l*.53,h+1.13),roof,max(1,d),.018)
  elif shape=='barrel':
   N=10 if d>=5 else 5 if d>=2 else 3
   for i in range(N):
    a=PI*i/N;b=PI*(i+1)/N
    q.strip((-w/2,l*.52*math.cos(a),h+.24+l*.18*math.sin(a)),(w*(.27 if damage and i==2 else .52),l*.52*math.cos(a),h+.24+l*.18*math.sin(a)),(w*.52,l*.52*math.cos(b),h+.24+l*.18*math.sin(b)),(-w*.52,l*.52*math.cos(b),h+.24+l*.18*math.sin(b)),roof,max(1,min(4,d)),.012)
   for xx in [-w/2,w/2]:
    q.poly([(xx,l*.5*math.cos(i*PI/N),h+.24+l*.18*math.sin(i*PI/N)) for i in range(N+1)],tile)
  else:flat_roof(q,(w+.35)*(.72 if damage else 1),l+.35,h+.24,roof,min(d,3),True,offset=(-w*.12 if damage else 0,0))
 move(m,q,x,y)
def gate(m,x,y,w,h,tile='cutwood'):
 if getattr(m,'tier',5)==1:
  m.poly([(x-w/2,y-.08,.24),(x+w/2,y-.08,.24),(x+w/2,y-.08,h+.24),(x-w/2,y-.08,h+.24)],tile);return
 m.box((x,y,h/2+.24),(w,.12,h),tile)
 m.box((x-w*.5,y-.07,h/2+.24),(.13,.15,h+.10),'iron')
 m.box((x+w*.5,y-.07,h/2+.24),(.13,.15,h+.10),'iron')
def storeyard(m,x,y,w,l,d,tile):
 m.box((x,y,.20),(w,l,.17),'stone')
 for i in range(4 if d>=3 else 1 if d==1 else 2):
  m.box((x-w*.25+i*w*.17,y,.39),(.36,.72,.24),tile,yaw=.04*i)
def stack(m,x,y,h,r,d,tile='iron',damage=False):
 h*=.62 if damage else 1
 m.rod((x,y,.26),(x,y,h),r,tile,12 if d>=5 else 8,.68,1,0)
 if d>=2:m.rod((x,y,h-.18),(x,y,h+.04),r*.76,tile,10 if d>=3 else 6,1,1,0)
def wall(m,pts,h,d,tile='stone'):
 for a,b in zip(pts,pts[1:]):
  x,y=a;u,v=b
  m.box(((x+u)/2,(y+v)/2,h/2+.25),(math.hypot(u-x,v-y),.23,h),tile,math.atan2(v-y,u-x))
def entry(m,x,y,w,d):
 m.box((x,y,.15),(w,.9,.15),'stone')
 if d>=3:
  for i in range(1,3):m.box((x,y-.24*i,.08-.025*i),(w,.29,.1),'stone')
# A separate casting visual family: sheltered exterior loading/handling yards
# and high clear-span doors form the silhouettes. No working process geometry.
def canopy(m,x,y,w,l,h,d,frame,damage=False,tile='tin',gable=False):
 for xx in (-w*.45,w*.45):
  for yy in (-l*.45,l*.45):
   m.box((x+xx,y+yy,.24+h/2),(.13,.13,h),'bark' if tile in ('tile','thatch') else 'tin')
 if d>=2:
  for yy in (-l*.45,l*.45):m.box((x,y+yy,h+.15),(w*.94,.15,.18),'bark' if tile in ('tile','thatch') else 'tin')
 if not frame:
  q=Mesh(int(w*1800+l*100+h*17))
  if gable:roof_gable(q,w,l,h+.24,l*.22,d,damage,tile)
  else:q.strip((-w*.51,-l*.51,h+.24),(w*(.12 if damage else .51),-l*.51,h+.24),(w*.51,l*.51,h+.60),(-w*.51,l*.51,h+.60),tile,max(1,d),.014)
  move(m,q,x,y)
def lane(m,x,y,w,l,d):
 m.box((x,y,.245),(w,l,.11),'stone')
 if d>=3:
  for xx in (-w*.44,w*.44):m.box((x+xx,y,.32),(.10,l,.10),'tin')
def archfacade(m,x,y,w,h,d,tile='iron'):
 # Stylized bricked outer lintel, visible entry, not a structural blueprint.
 if d>=2:
  for i in range(7 if d>=3 else 4):
   a=PI*i/(7 if d>=3 else 4);b=PI*(i+1)/(7 if d>=3 else 4)
   r=w*.51;R=r+.22
   m.poly([(x+r*math.cos(a),y,h+r*.44*math.sin(a)),(x+R*math.cos(a),y,h+R*.44*math.sin(a)),(x+R*math.cos(b),y,h+R*.44*math.sin(b)),(x+r*math.cos(b),y,h+r*.44*math.sin(b))],tile)
# Architectural exterior art for civil craft workshops, distinct by period,
# scale and public/loading access. No weapon or process-specific design.
def pilaster(m,x,y,h,d,t='iron'):
 if d>=3:
  m.box((x,y,h/2+.22),(.19,.23,h),t)
  m.box((x,y,h+.16),(.29,.30,.13),t)
def slim_windows(m,x,y,w,h,d):
 if d>=2:
  m.poly([(x-w/2,y,h-.32),(x+w/2,y,h-.32),(x+w/2,y,h+.14),(x-w/2,y,h+.14)],'dark')
 if d>=5:
  for i in range(3):m.box((x-w/2+w*i/2,y-.008,h-.08),(.055,.07,.50),'cutwood')
def stepped_entry(m,x,y,w,z,d):
 m.box((x,y,z/2),(w,.65,z),'stone')
 if d>=3:m.box((x,y-.35,z*.24),(w,.37,z*.48),'stone')
# Ten finishing works exterior art: workshop halls, courtyards, receiving bays
# and shelter profiles. No internal process/chemical machinery or hazardous procedures.
def hipped(m,x,y,w,l,h,rise,tile,d,damage=False):
 # Architectural roof silhouette, not construction blueprint.
 roof=Mesh(int(w*347+l*613+h*299));a=w/2;b=l/2;ridge=w*.28
 for side in [-1,1]:
  y0=side*b
  if not(damage and side==1):roof.strip((-a,y0,h),(a,y0,h),(ridge,0,h+rise),(-ridge,0,h+rise),tile,max(1,d),.015)
 for side in [-1,1]:
  if not(damage and side==1):roof.poly([(side*a,-b,h),(side*a,b,h),(side*ridge,0,h+rise)],tile)
 move(m,roof,x,y)
def hip_hall(m,x,y,w,l,h,tile,roof,d,frame,damage,windows=2):
 q=Mesh(int(w*723+l*517+h*391))
 if frame or d>=5:posts(q,w,l,.24,h,min(d,3),max(2,min(4,int(w/2))))
 if not frame:
  if d==1:q.box((0,0,.24+h/2),(w,l,h),tile)
  else:facade(q,w,l,.24,h,tile,True,windows,detail=min(d,3),half_damage=damage)
  hipped(q,0,0,w+.36,l+.36,h+.24,l*.25,roof,d,damage)
 move(m,q,x,y)
def table_yard(m,x,y,w,l,d,tile):
 # External staging slab, a few static covered parcels, no process equipment.
 m.box((x,y,.18),(w,l,.14),'stone')
 for k in range(3 if d>=3 else 1):
  xx=x-w*.24+k*w*.24;m.box((xx,y,.31),(.34,.55,.20),tile)
def facade_strip(m,x,y,w,h,d,tile='iron'):
 if d>=2:m.box((x,y,h),(w,.18,.13),tile)
# Exterior mill archetypes, protective grain reception and distinct handling structures.
# Original artwork only; no equipment engineering or recipe implementation.
def grain_sacks(m,x,y,w,l,d,jute='cord'):
 if d==1:m.box((x,y,.36),(w,l,.28),jute);return
 k=4 if d>=5 else 2;N=8 if d>=5 else 5
 for j in range(k):
  xx=x+(j-(k-1)/2)*w/k;rx=w/k*.44;ry=l*.40
  rings=[]
  for z,scale in [(.19,.80),(.35,1.0),(.50,.66)]:
   rings.append([(xx+rx*scale*math.cos(a*TAU/N),y+ry*scale*math.sin(a*TAU/N),z) for a in range(N)])
  m.poly(list(reversed(rings[0])),jute)
  for n in range(2):
   for a in range(N):
    b=(a+1)%N;m.poly([rings[n][a],rings[n][b],rings[n+1][b],rings[n+1][a]],jute)
  m.poly(rings[-1],jute)
  if d>=5:m.box((xx,y+.32*ry,.54),(.08,.11,.08),'cutwood')
def bin_round(m,x,y,r,h,d,frame,damage,tile='cutwood',roof='thatch'):
 # Cylindrical weather-protected grain-store exterior.
 if frame:
  for a in range(4):m.rod((x+r*.8*math.cos(a*PI/2),y+r*.8*math.sin(a*PI/2),.23),(x+r*.8*math.cos(a*PI/2),y+r*.8*math.sin(a*PI/2),h*.62),.08,'bark',4,1,1,0)
  return
 N=10 if d>=5 else 8 if d>=2 else 6
 for k in range(N):
  a=TAU*k/N;b=TAU*(k+1)/N
  m.poly([(x+r*math.cos(a),y+r*math.sin(a),.35),(x+r*math.cos(b),y+r*math.sin(b),.35),(x+r*math.cos(b),y+r*math.sin(b),h),(x+r*math.cos(a),y+r*math.sin(a),h)],tile)
  if not(damage and k in (1,2)):
   m.poly([(x+r*1.08*math.cos(a),y+r*1.08*math.sin(a),h),(x+r*1.08*math.cos(b),y+r*1.08*math.sin(b),h),(x,y,h+r*.62)],roof)
 if d>=2:
  for a in range(4):m.rod((x+r*.67*math.cos(a*PI/2),y+r*.67*math.sin(a*PI/2),.15),(x+r*.67*math.cos(a*PI/2),y+r*.67*math.sin(a*PI/2),.35),.08,'bark',4,1,1,0)
def sorted_tray(m,x,y,w,l,d,tile='reed',z=.45):
 # Exterior shallow crop display/drying bay, closed tray and rim silhouette.
 m.box((x,y,z),(w,l,.12),tile)
 if d>=2:
  for yy in [-l*.47,l*.47]:m.box((x,y+yy,z+.10),(w,.08,.17),'cutwood')
  for xx in [-w*.47,w*.47]:m.box((x+xx,y,z+.10),(.08,l,.17),'cutwood')
  for xx in [-w*.42,w*.42]:
   for yy in [-l*.39,l*.39]:m.box((x+xx,y+yy,z*.52),(.12,.12,z*.75),'bark')
def raised(m,x,y,w,l,h,d,frame,damage,tile='cutwood',roof='thatch'):
 # Raised wet-field reception under timber shade.
 floor=.71
 for xx in [-w*.43,w*.43]:
  for yy in [-l*.43,l*.43]:m.box((x+xx,y+yy,floor*.5),(.18,.18,floor),'bark')
 if not frame:
  q=Mesh(7021);hall(q,0,0,w,l,h,'gable',tile,roof,d,False,damage,2);move(m,q,x,y,floor-.24)
  m.box((x,y,floor-.07),(w*1.05,l*1.07,.14),'cutwood')
  if d>=2:
   for j in range(3):m.box((x,y-l*.54-j*.28,floor*(3-j)/4),(.95,.30,floor*(3-j)/4),'cutwood')
 else:canopy(m,x,y,w,l,h+floor,d,True,damage,'thatch',True)
def tower_mill(m,x,y,w,l,h,d,frame,damage,t='stone',roof='tin'):
 hall(m,x,y,w,l,h,'gable',t,roof,d,frame,damage,2)
 if not frame and d>=2:
  m.box((x,y-l*.5-.11,h*.68),(.55,.12,.8),'cutwood');entry(m,x,y-l*.5,w*.52,d)
# Exterior-only crop storage/food house visuals; sealed props are decorative art.
# No fermentation methods, operation recipes, or interior.
def sealed(m,x,y,r,h,d,kind='jar',tile='mud'):
 if d==1:m.rod((x,y,.24),(x,y,.24+h),r,tile,5,.82,1,0);return
 n=8 if d>=5 else 6;profile=[(.72,0),(1,.24),(1,.69),(.58,1)] if kind=='jar' else [(.86,0),(1,.22),(1,.78),(.87,1)]
 rings=[[(x+r*k*math.cos(a*TAU/n),y+r*k*math.sin(a*TAU/n),.24+z*h) for a in range(n)] for k,z in profile]
 for j in range(3):
  for a in range(n):
   b=(a+1)%n;m.poly([rings[j][a],rings[j][b],rings[j+1][b],rings[j+1][a]],tile)
 m.poly(list(reversed(rings[0])),tile);m.poly(rings[-1],'cutwood')
 if d>=5:
  m.box((x,y,.28+h),(.10,.23,.07),'cutwood')
  if kind=='barrel':
   for frac in (.22,.78):
    for a in range(n):
     b=(a+1)%n;z=.24+h*frac;rr=r*1.02;m.poly([(x+rr*math.cos(a*TAU/n),y+rr*math.sin(a*TAU/n),z-.03),(x+rr*math.cos(b*TAU/n),y+rr*math.sin(b*TAU/n),z-.03),(x+rr*math.cos(b*TAU/n),y+rr*math.sin(b*TAU/n),z+.03),(x+rr*math.cos(a*TAU/n),y+rr*math.sin(a*TAU/n),z+.03)],'cord')
def cellar_front(m,x,y,w,l,h,d,frame,damage,tile='stone'):
 # Low earth-covered exterior store and recessed face (no interior).
 if frame:
  wall(m,[(x-w/2,y-l/2),(x-w/2,y+l/2),(x+w/2,y+l/2)],.78,d,tile);return
 n=10 if d>=5 else 6 if d>=2 else 4
 for i in range(n):
  a=i*PI/n;b=(i+1)*PI/n
  if damage and i==2:continue
  m.poly([(x+w*.5*math.cos(a),y-l/2,.24+h*math.sin(a)),(x+w*.5*math.cos(a),y+l/2,.24+h*math.sin(a)),(x+w*.5*math.cos(b),y+l/2,.24+h*math.sin(b)),(x+w*.5*math.cos(b),y-l/2,.24+h*math.sin(b))],'moss')
 for yy in [y-l/2,y+l/2]:m.poly([(x+w*.5*math.cos(i*PI/n),yy,.24+h*math.sin(i*PI/n)) for i in range(n+1)],tile)
 gate(m,x,y-l/2-.06,w*.28,h*.64,'cutwood')
def jar_row(m,x,y,w,d,t='mud',kind='jar',h=.82):
 for i in range(3 if d>=5 else 2 if d>=2 else 1):sealed(m,x+(i-(1 if d>=5 else .5 if d>=2 else 0))*w*.34,y,.33 if kind=='jar' else .39,h,d,kind,t)
# Fiber preparation exterior family: weather-protected fiber stacks and racks.
# No interiors, tools/working equipment or process instructions.
def fiber_bundle(m,x,y,z,w,l,d,t='reed'):
 if d==1:m.box((x,y,z),(w,l,.26),t);return
 for i in range(4 if d>=5 else 2):
  xx=x+(i-(1.5 if d>=5 else .5))*w/(4 if d>=5 else 2)
  m.box((xx,y,z),(w/(4 if d>=5 else 2)*.91,l,.15),t)
 for yy in [-l*.30,l*.30]:m.box((x,y+yy,z),(w*.99,.075,.19),'cord')
def rack(m,x,y,w,d,t='reed'):
 if d==1:m.box((x,y,.62),(w,.45,.5),t);return
 for xx in [x-w*.46,x+w*.46]:m.box((xx,y,.72),(.12,.12,.96),'bark')
 m.box((x,y,1.16),(w,.10,.10),'bark')
 for k in range(6 if d>=5 else 3):
  xx=x-w*.40+w*.8*(k+.5)/(6 if d>=5 else 3)
  m.box((xx,y,.78),(w*.10,.10,.62),t)
def bale(m,x,y,d,t='reed'):
 m.box((x,y,.47),(.76,.60,.43),t)
 if d>=2:
  for xx in [-.22,.22]:m.box((x+xx,y,.48),(.06,.64,.46),'cord')
def pad(m,x,y,w,l,d,t='stone'):
 m.box((x,y,.24),(w,l,.17),t)
 if d>=2:m.box((x,y-l*.48,.34),(w,.09,.035),'coal')
def shutters(m,x,y,w,h,d):
 m.box((x,y,.25+h*.5),(w,.09,h),'cutwood')
 if d>=2:
  for k in range(3):m.box((x,y-.06,.4+k*h*.25),(w,.07,.045),'iron')
def hanging_hanks(m,x,y,w,d):
 # Exterior finished-yarn drying display, not detailed interior spinning equipment.
 if d==1:
  m.box((x,y,1.25),(w,.18,.58),'reed');return
 for xx in [x-w*.46,x+w*.46]:m.box((xx,y,.88),(.12,.12,1.3),'bark')
 m.box((x,y,1.55),(w,.13,.13),'cutwood')
 for j in range(7 if d>=5 else 3):
  xx=x-w*.40+w*.80*(j+.5)/(7 if d>=5 else 3)
  # Two loops of draped hanks, one compact silhouette.
  m.box((xx,y,1.24),(.20,.13,.55),'reed' if j%3 else 'cord')
  if d>=5:m.box((xx,y,.97),(.12,.15,.06),'cord')
def cloth_display(m,x,y,w,d):
 # Exterior flat finished-cloth rolls or hanging textiles; indoor production abstract.
 if d==1:m.box((x,y,.53),(w,.22,.40),'reed');return
 for xx in [x-w*.46,x+w*.46]:m.box((xx,y,.83),(.13,.13,1.3),'bark')
 m.box((x,y,1.48),(w,.12,.10),'cutwood')
 for j in range(5 if d>=5 else 3):
  xx=x-w*.42+w*.84*(j+.5)/(5 if d>=5 else 3);ww=w*(.145 if d>=5 else .235)
  m.box((xx,y,1.10),(ww,.060,.68),'reed' if j%3 else 'cord')
  if d>=5:m.box((xx,y-.04,1.35),(ww,.027,.08),'thatch')
def arch_hall(m,x,y,w,l,h,r,d,frame,damage,tile='stone',roof='tin'):
 # Broad shallow barrel-vault exterior roof, different from standard gables.
 q=Mesh(int(w*761+l*389));postw=w*.40
 if frame:
  posts(q,w,l,.24,h,min(d,3),max(2,int(w/3)));move(m,q,x,y);return
 if d==1:q.box((0,0,.24+h/2),(w,l,h),tile)
 else:facade(q,w,l,.24,h,tile,True,4,detail=min(d,3),half_damage=damage)
 seg=14 if d>=5 else 8 if d>=2 else 5
 for j in range(seg):
  a=PI*j/seg;b=PI*(j+1)/seg
  if damage and j>=seg//2 and j<seg-1:continue
  x0=w*.52*math.cos(a);x1=w*.52*math.cos(b);z0=.24+h+r*math.sin(a);z1=.24+h+r*math.sin(b)
  q.strip((x0,-l*.53,z0),(x0,l*.53,z0),(x1,l*.53,z1),(x1,-l*.53,z1),roof,max(1,d//2),.012)
 for yy in [-l/2,l/2]:q.poly([(w*.5*math.cos(PI*k/seg),yy,.24+h+r*math.sin(PI*k/seg)) for k in range(seg+1)],tile)
 move(m,q,x,y)
def gambrel_hall(m,x,y,w,l,h,d,frame,damage):
 # Broken-pitch roof silhouette, broad usable work loft without modeled interior.
 q=Mesh(6101)
 if frame:posts(q,w,l,.24,h,min(d,3),3)
 else:
  if d==1:q.box((0,0,.24+h/2),(w,l,h),'mud')
  else:facade(q,w,l,.24,h,'mud',True,3,detail=min(d,3),half_damage=damage)
  for sign in [-1,1]:
   for k,(f,g,zz,ZZ) in enumerate([(1,.57,0,.70),(.57,0,.70,1.10)]):
    if damage and sign==1 and k==1:continue
    q.strip((-w*.53,sign*l*.53*f,h+.24+zz),(w*.53,sign*l*.53*f,h+.24+zz),(w*.53,sign*l*.53*g,h+.24+ZZ),(-w*.53,sign*l*.53*g,h+.24+ZZ),'thatch',max(1,d//2),.02)
  for xx in [-w/2,w/2]:q.poly([(xx,-l*.50,h+.24),(xx,-l*.30,h+.94),(xx,0,h+1.34),(xx,l*.30,h+.94),(xx,l*.50,h+.24)],'cutwood')
 move(m,q,x,y)
def dye_vat(m,x,y,r,h,d,tile='cutwood',color='copper'):
 # Decorative stationary exterior vessel silhouette and opaque liquid surface.
 # Not an operational process or plumbing blueprint.
 sides=12 if d>=5 else 8 if d>=2 else 5
 z=.20;ring=[(x+r*math.cos(k*TAU/sides),y+r*math.sin(k*TAU/sides),z+h) for k in range(sides)]
 base=[(x+r*.88*math.cos(k*TAU/sides),y+r*.88*math.sin(k*TAU/sides),z) for k in range(sides)]
 inner=[(x+r*.83*math.cos(k*TAU/sides),y+r*.83*math.sin(k*TAU/sides),z+h-.08) for k in range(sides)]
 for k in range(sides):
  j=(k+1)%sides;m.poly([base[k],base[j],ring[j],ring[k]],tile)
  if d>=2:m.poly([ring[k],ring[j],inner[j],inner[k]],'cutwood' if tile=='cutwood' else tile)
 m.poly(inner if d>=2 else ring,color)
def dye_rail(m,x,y,w,d):
 if d==1:m.box((x,y,.87),(w,.12,.43),'reed');return
 for xx in [x-w*.47,x+w*.47]:m.box((xx,y,.9),(.12,.12,1.46),'bark')
 m.box((x,y,1.57),(w,.12,.11),'cutwood')
 count=6 if d>=5 else 3
 for j in range(count):
  xx=x-w*.44+w*.88*(j+.5)/count;ww=w*.78/count
  m.box((xx,y,1.14),(ww,.08,.76),['copper','reed','iron','bronze','cord','moss'][j%6])
def roll_stack(m,x,y,d,t='reed'):
 # Finished cloth rolls staged outside the store, no interior machinery.
 sides=8 if d>=5 else 5 if d>=2 else 4
 n=3 if d>=5 else 2 if d>=2 else 1
 for j in range(n):
  xx=x+(j-(n-1)/2)*.43
  m.rod((xx,y-.40,.48),(xx,y+.40,.48),.19,t,sides,1,1,0)
  if d>=5:m.rod((xx,y-.41,.48),(xx,y-.35,.48),.07,'cord',5,1,1,0)
def log_rod(m,x,y,z,length,r,d,t='bark',axis=0):
 # Original visual log geometry with bark side and exposed cutwood caps; no
 # working forestry machinery or real cutting procedures.
 sides=10 if d>=5 else 6 if d>=2 else 4
 u=Vector((math.cos(axis),math.sin(axis),0));v=Vector((-math.sin(axis),math.cos(axis),0));Z=Vector((0,0,1))
 c=Vector((x,y,z));rings=[]
 for end in [-1,1]:
  p=c+u*(length*.5*end)
  rings.append([p+(v*math.cos(k*TAU/sides)+Z*math.sin(k*TAU/sides))*r*(1+.04*math.sin(k*2.1)) for k in range(sides)])
 for k in range(sides):
  j=(k+1)%sides;m.poly([rings[0][k],rings[0][j],rings[1][j],rings[1][k]],t)
 for ring in rings:m.poly(ring,'cutwood')
def logs(m,x,y,length,r,d,t='bark',axis=0,full=True):
 # Representative stack shape and different length assortments.
 n=4 if d>=5 else 3 if d>=2 else 2
 side=Vector((-math.sin(axis),math.cos(axis),0))
 for j in range(n):
  p=Vector((x,y,.20+r))+side*(j-(n-1)/2)*r*2.04
  log_rod(m,p.x,p.y,p.z,length*(.86+.09*(j%3)),r,d,t,axis)
 if full:
  for j in range(max(1,n-1) if d>=2 else 1):
   p=Vector((x,y,.20+2.73*r))+side*(j-(n-2)/2)*r*2.04
   log_rod(m,p.x,p.y,p.z,length*.91,r,d,t,axis)
def board_stack(m,x,y,w,l,d,t='cutwood'):
 if d==1:m.box((x,y,.52),(w,l,.64),t);return
 for j in range(5 if d>=5 else 3):
  z=.31+j*.12
  m.box((x,y,z),(w*(.96+.04*(j%2)),l,.095),t)
  if d>=5:
   for xx in [-w*.39,w*.39]:m.box((x+xx,y,z+.06),(.07,l,.04),'bark')
def vents(m,x,y,z,w,h,d,side=False,material='dark'):
 # Exterior slatted louvers only; no interior or functional equipment engineering.
 if side:
  m.box((x,y,z),(.095,w,h),material)
  if d>=2:
   for j in range(4 if d>=5 else 2):m.box((x+.065,y,z-h*.38+j*h*.76/(3 if d>=5 else 1)),(.065,w,.075),'cutwood')
 else:
  m.box((x,y,z),(w,.085,h),material)
  if d>=2:
   for j in range(4 if d>=5 else 2):m.box((x,y-.07,z-h*.38+j*h*.76/(3 if d>=5 else 1)),(w,.065,.075),'cutwood')
def storage_rack(m,x,y,w,l,d,t='cutwood',h=.95):
 # Static stacks separated by spacer bands and end restraints, exterior silhouette.
 m.box((x,y,.25),(w,l,.20),'stone')
 if d==1:m.box((x,y,h*.56+.27),(w*.91,l*.90,h*.90),t)
 else:
  layers=5 if d>=5 else 2
  for j in range(layers):m.box((x,y,.34+h*(j+.25)/layers),(w*.94,l*.91,h*.54/layers),t)
  if d>=5:
   for xx in [x-w*.37,x+w*.37]:
    m.box((xx,y,h*.52+.29),(.09,l+.05,h+.08),'bark')
def mill_wheel(m,x,y,z,r,d,frame,damage,tile='cutwood'):
 # Wheel lies in Y/Z plane with two visible rims, radial spokes and axle stub.
 n=16 if d>=5 else 10 if d>=2 else 7
 width=.38 if d>=2 else .20
 if frame:
  m.box((x,y,z),(.50,.24,.24),'bark');return
 for k in range(n):
  a=k*TAU/n;b=(k+1)*TAU/n
  if damage and k in (1,2):continue
  for xx in [x-width*.5,x+width*.5] if d>=2 else [x]:
   m.poly([(xx,y+r*math.cos(a),z+r*math.sin(a)),(xx,y+r*math.cos(b),z+r*math.sin(b)),(xx,y+r*.83*math.cos(b),z+r*.83*math.sin(b)),(xx,y+r*.83*math.cos(a),z+r*.83*math.sin(a))],tile)
  if d>=5 and k%2==0 or d==2 and k%3==0:
   m.rod((x,y,z),(x,y+r*.86*math.cos(a),z+r*.86*math.sin(a)),.075,tile,4,.90,1,0)
  elif d==1 and k%2==0:
   m.poly([(x,y-.09,z),(x,y+r*.88*math.cos(a),z+r*.88*math.sin(a)),(x,y+.09,z)],tile)
  if d>=5:m.box((x,y+r*.92*math.cos(a),z+r*.92*math.sin(a)),(width,.18,.16),tile)
 m.rod((x-.32,y,z),(x+.35,y,z),.16,'bark',6 if d>=2 else 4,.90,1,0)
def feed_lane(m,x,y,w,l,d,t='bark',axis=0):
 # Visual covered receiving track, external timber handling silhouette. No
 # functioning cutting apparatus or process/engineering simulation.
 m.box((x,y,.21),(w,l,.15),'stone')
 angle=axis;u=Vector((math.cos(angle),math.sin(angle),0));v=Vector((-math.sin(angle),math.cos(angle),0));c=Vector((x,y,.38))
 for sig in [-1,1]:
  p=c+v*min(w,l)*.28
  m.box(tuple(p),(max(w,l),.14,.15),'weathered',yaw=angle)
 if d>=5:
  for j in range(4):
   p=c+u*max(w,l)*(-.33+j*.22);m.box((p.x,p.y,.29),(.15,min(w,l)*.7,.15),'cutwood',yaw=angle)
def roof_housing(m,x,y,z,w,l,d,damage=False):
 h=.62 if damage else .93
 m.box((x,y,z+h*.5),(w,l,h),'tin')
 m.box((x,y,z+h+.05),(w+.22,l+.18,.12),'iron')
 if d>=2:
  for xx in [-w*.24,w*.24]:m.box((x+xx,y-l*.51,z+h*.64),(.17,.065,.35),'dark')
def panel_load(m,x,y,w,l,d,t='cutwood'):
 # Flat stacked pressed-product appearance; no process or equipment engineering.
 if d>=2:m.box((x,y,.24),(w+.20,l+.20,.19),'stone')
 if d==1:m.box((x,y,.48),(w,l,.45),t)
 else:
  for j in range(7 if d>=5 else 3):
   h=.075 if d>=5 else .15
   m.box((x,y,.33+j*h*1.08),(w*(.97+(.025 if j%2 else 0)),l,h),t)
  if d>=5:
   for xx in [x-w*.4,x+w*.4]:m.box((xx,y,.63),(.075,l+.04,.56),'bark')
def pier_facade(m,x,y,w,z,d,t='stone'):
 # Static buttress/door rhythm gives a visually heavy workshop frontage.
 for k in range(4 if d>=2 else 2):
  xx=x+w*(k/(3 if d>=2 else 1)-.5);m.box((xx,y,z*.5+.24),(.22,.27,z),t)
def tank(m,x,y,r,h,d,tile='iron',frame=False,damage=False):
 z=.13
 if frame:return
 sides=12 if d>=5 else (8 if d>=2 else 6)
 q=Mesh(1271);circle_wall(q,r,z,h,sides,tile,False)
 for i in range(sides):
  a=i*math.tau/sides;b=(i+1)*math.tau/sides;q.poly([(r*math.cos(a),r*math.sin(a),z+h),(r*math.cos(b),r*math.sin(b),z+h),(0,0,z+h+r*.35)],'tin')
 move(m,q,x,y)
 if d>=2:m.box((x,y,z+.10),(r*2.12,r*2.12,.20),'stone')
 if d>=5:
  for i in range(4):
   ang=i*math.pi/2;xx=x+r*math.cos(ang);yy=y+r*math.sin(ang);m.rod((xx,yy,z+.16),(xx,yy,z+h-.1),.045,'iron',4)
def biomass_yard(m,x,y,w,l,d,tile='bark'):
 if d<=1:return
 m.box((x,y,.17),(w,l,.12),'soil')
 for i in range(3 if d>=5 else 1):m.rock((x+(i-1)*w*.23 if d>=5 else x,y,.42),(w*.30 if d>=5 else w*.65,l*.35,.43),tile,6 if d>=2 else 4)
# Ten aquatic cold-store exterior designs: varied massing (earthen icehouse,
# polygon, sawtooth, stepped industrial bay, elevated pod, twin cylinders,
# U-court, transverse twin wings, barrel vault, earth-sheltered block).
# Static visual art. No refrigeration engineering, storage process or interiors.
def shore(m,w,l,d,k):
 m.box((0,0,.07),(w+.12,l+.12,.14),'water')
 frac=[.78,.74,.78,.80,.71,.74,.81,.79,.76,.82][k]
 m.box((0,l*(.5-frac*.5),.16),(w,l*frac,.31),'soil' if k in (0,1,4,9) else 'stone')
 if d>=2:
  for i in range(6 if d>=5 else 3):
   xx=-w*.45+w*.90*(i+.5)/(6 if d>=5 else 3)
   m.box((xx,l*(.5-frac),.24),(w/(6 if d>=5 else 3)*.89,.57,.43),'stone')
def loading(m,x,y,w,l,d,t='stone',z=.39):
 m.box((x,y,z*.5),(w,l,z),t)
 if d>=2:m.box((x,y-l*.52,z*.28),(w*.72,.65,z*.54),t)
def door(m,x,y,w,h,d,t='cutwood',z=.31):
 if d==1:
  m.poly([(x-w/2,y,z),(x+w/2,y,z),(x+w/2,y,z+h),(x-w/2,y,z+h)],t);return
 m.box((x,y,z+h*.5),(w,.10,h),t)
 for xx in [-w*.47,w*.47]:m.box((x+xx,y-.07,z+h*.5),(.10,.08,h),'iron')
 if d>=5:
  m.box((x,y-.07,z+h*.56),(w*.90,.07,.08),'iron')
  m.box((x,y-.12,z+h*.44),(.10,.05,.20),'coal')
def packed(m,x,y,w,l,d,t='cutwood'):
 if d==1:return
 m.box((x,y,.35),(w,l,.15),'cutwood')
 for i in range(3 if d>=5 else 2):
  xx=x+(i-(1 if d>=5 else .5))*w/(3 if d>=5 else 2)
  crate(m,(xx,y,.59),(w/(3 if d>=5 else 2)*.84,l*.85,.43),min(d,3))
def exterior_louver(m,x,y,z,w,h,d):
 if d==1:return
 vents(m,x,y,z,w,h,min(d,3),False,'dark')
def polygon_store(m,x,y,r,h,d,frame,damage,t='stone',roof='tin',sides=8,raised_by=0):
 N=sides if d>=2 else max(6,sides-2);phase=PI/N
 z=.31+raised_by
 ring=[(x+r*math.cos(phase+i*TAU/N),y+r*math.sin(phase+i*TAU/N)) for i in range(N)]
 if frame:
  for i,(xx,yy) in enumerate(ring):
   if i%2==0:m.box((xx,yy,z+h*.5),(.15,.15,h),'bark')
  return
 for i in range(N):
  j=(i+1)%N;A=ring[i];B=ring[j]
  m.poly([(A[0],A[1],z),(B[0],B[1],z),(B[0],B[1],z+h),(A[0],A[1],z+h)],t)
  if damage and i in (1,2):continue
  C=(x+(A[0]-x)*.55,y+(A[1]-y)*.55,z+h+r*.38);D=(x+(B[0]-x)*.55,y+(B[1]-y)*.55,z+h+r*.38)
  m.poly([(A[0],A[1],z+h),(B[0],B[1],z+h),D,C],roof)
  m.poly([C,D,(x,y,z+h+r*.53)],roof)
 if d>=2:
  door(m,x,y-r*.96-.09,r*.7,h*.64,d,'cutwood',z)
  if raised_by:
   for i in range(3):m.box((x,y-r-.25-i*.27,.18+raised_by*(3-i)/6),(1.1,.30,.35+raised_by*(3-i)/3),'cutwood')
 if d>=5:
  for i,(xx,yy) in enumerate(ring):
   if i%2==0:m.box((xx,yy,z+h*.5),(.13,.13,h),'bark')
def sawtooth_store(m,x,y,w,l,h,d,frame,damage,t='stone',roof='tin'):
 # Repeating asymmetric roof teeth across a long industrial cold suite.
 q=Mesh(5702)
 if frame:posts(q,w,l,.31,h,min(d,3),4);move(m,q,x,y);return
 q.box((0,0,.31+h/2),(w,l,h),t)
 N=3
 for i in range(N):
  ya=-l/2+l*i/N;yb=-l/2+l*(i+1)/N;mid=ya+(yb-ya)*.68
  z=.31+h;peak=z+.92
  q.poly([(-w*.52,ya,z),(w*.52,ya,z),(w*.52,mid,peak),(-w*.52,mid,peak)],roof)
  if not (damage and i==1):q.poly([(-w*.52,mid,peak),(w*.52,mid,peak),(w*.52,yb,z),(-w*.52,yb,z)],'tin')
  for xx in [-w/2,w/2]:q.poly([(xx,ya,z),(xx,mid,peak),(xx,yb,z)],t)
  if d>=2:
   for xx in [-w*.30,0,w*.30]:q.box((xx,mid-.02,peak-.20),(.55,.07,.23),'coal')
 move(m,q,x,y)
 for xx in [-w*.31,0,w*.31]:door(m,x+xx,y-l*.51,w*.22,h*.69,d,'cutwood')
def stepped_store(m,x,y,w,l,h,d,frame,damage,t='stone',roof='tin'):
 # Lower wide insulated suite with higher offset service volume, different
 # skyline than gable or monitor roof. No equipment or machinery internals.
 if frame:
  q=Mesh(8910);posts(q,w,l,.31,h,min(d,3),4);move(m,q,x,y);return
 m.box((x,y,.31+h*.5),(w,l,h),t)
 m.box((x-w*.20,y+.2,l*.0+h+.71),(w*.50,l*.69,1.18),t)
 m.box((x-w*(.29 if damage else .20),y+.2,h+1.34),(w*(.34 if damage else .52),l*.73,.15),roof)
 m.box((x+w*.21,y+(l*.11 if damage else 0),h+.38),(w*.56,l*(.81 if damage else 1.04),.17),roof)
 if damage:m.box((x+w*.38,y-l*.47,.34),(.55,.8,.29),'stone',yaw=.15)
 if d>=2:
  for xx in [-w*.29,0,w*.29]:door(m,x+xx,y-l*.51,w*.23,h*.68,d,'cutwood')
  exterior_louver(m,x-w*.20,y-l*.36,h+.93,w*.33,.46,d)
def turned_hall(m,x,y,w,l,h,d,frame,damage,t='stone',roof='tile',shape='gable',angle=PI/2):
 q=Mesh(8771)
 if d==1 and shape=='flat' and not frame:
  q.box((0,0,.24+h*.5),(w,l,h),t);q.box((0,0,.24+h),(w+.20,l+.20,.16),roof)
 else:hall(q,0,0,w,l,h,shape,t,roof,d,frame,damage,2)
 c,s=math.cos(angle),math.sin(angle)
 q.v=[(a*c-b*s,a*s+b*c,z) for a,b,z in q.v];move(m,q,x,y)
# Canonical water intake stations: external architectural and landscape proxies only.
def pipe(m,pts,r,d,t='tin'):
 for a,b in zip(pts,pts[1:]):
  if d==1: # coarse pipe on a visible side elevation
   m.rod(a,b,r,t,4,1,1,0)
  else:
   m.rod(a,b,r,t,6 if d==2 else 8,1,1,0)
 if d>=5:
  for a,b in zip(pts,pts[1:]):
   A,B=Vector(a),Vector(b);center=A.lerp(B,.51);unit=(B-A).normalized()
   m.rod(center-unit*.08,center+unit*.08,r*1.2,'iron',8,1,1,0)
def open_basin(m,x,y,w,l,d,water='water',z=.34,t='stone',grate=False,damage=False):
 m.box((x,y,z-.12),(w,l,.22),water)
 for ax,ay,ww,ll in [(x-w*.5,y,.20,l),(x+w*.5,y,.20,l),(x,y-l*.5,w+.20,.20),(x,y+l*.5,w+.20,.20)]:
  if d==1:
   if ww>ll:m.poly([(ax-ww/2,ay,z-.04),(ax+ww/2,ay,z-.04),(ax+ww/2,ay,z+.3),(ax-ww/2,ay,z+.3)],t)
   else:m.poly([(ax,ay-ll/2,z-.04),(ax,ay+ll/2,z-.04),(ax,ay+ll/2,z+.3),(ax,ay-ll/2,z+.3)],t)
  else:m.box((ax,ay,z+.13),(ww,ll,.35),t)
 if grate and d>=2:
  for i in range(5 if d>=5 else 3):
   m.box((x-w*.36+i*w*.72/(4 if d>=5 else 2),y,z+.38),(.10,l*.9,.09),'tin')
 if damage and d>=2:m.box((x+w*.25,y-l*.12,z+.2),(.55,.3,.25),'stone',yaw=.3)
def bank(m,w,l,d,k):
 m.box((0,0,.02),(w,l,.08),'water' if k in (0,1,5,6,7) else 'soil')
 if k in (0,1,5,6,7):
  # site water margin, land section and rock lining
  f={0:.56,1:.61,5:.58,6:.54,7:.69}[k]
  m.box((0,(1-f)*l*.5,.15),(w,l*f,.22),'stone' if k in (6,7) else 'soil')
  if d>=2:
   for i in range(6 if d>=5 else 3):
    xx=-w*.45+w*.9*(i+.5)/(6 if d>=5 else 3)
    m.rock((xx,l*(.5-f),.13),(w/(6 if d>=5 else 3)*.47,.5,.35),'stone',5)
def shell(m,x,y,w,l,h,d,frame,damage,t,roof,kind):
 # distinct silhouette at each category; low-tier functions have bounded topology.
 if kind=='saw':sawtooth_store(m,x,y,w,l,h,d,frame,damage,t,roof)
 elif kind=='step':stepped_store(m,x,y,w,l,h,d,frame,damage,t,roof)
 elif kind=='arch':arch_hall(m,x,y,w,l,h,1.0,d,frame,damage,t,roof)
 elif kind=='hip':hip_hall(m,x,y,w,l,h,t,roof,d,frame,damage,2)
 else:hall(m,x,y,w,l,h,kind,t,roof,d,frame,damage,2)
def screen(m,x,y,w,d,damage=False):
 m.box((x-w*.5,y,.81),(.19,.25,1.40),'stone')
 m.box((x+w*.5,y,.81),(.19,.25,1.40),'stone')
 m.box((x,y,1.50),(w,.18,.13),'tin')
 if d>=2:
  for i in range(7 if d>=5 else 4):
   xx=x-w*.43+i*w*.86/(6 if d>=5 else 3)
   m.box((xx,y,.80),(.08,.10,1.25 if not damage else .9),'tin')
 else:m.poly([(x-w*.44,y,.20),(x+w*.44,y,.20),(x+w*.44,y,1.38),(x-w*.44,y,1.38)],'coal')
def collector(m,x,y,w,l,z,d,frame,damage):
 # broad inverted pitched collector with converging channels, supporting posts.
 if frame: 
  q=Mesh(7018);posts(q,w,l,.23,z-.23,min(d,3),3);move(m,q,x,y);return
 for xx in [-w*.45,w*.45]:
  for yy in [-l*.35,l*.35]:m.box((x+xx,y+yy,z*.50),(.18,.18,z),'tin')
 m.poly([(x-w*.52,y-l*.5,z+.9),(x,y-l*.5,z),(x,y+l*.5,z),(x-w*.52,y+l*.5,z+.9)],'tin')
 m.poly([(x,y-l*.5,z),(x+w*.52,y-l*.5,z+.9),(x+w*.52,y+l*(.15 if damage else .5),z+.9),(x,y+l*(.15 if damage else .5),z)],'tin')
 if d>=2:
  for yy in [-l*.4,0,l*.4]:m.box((x,y+yy,z-.04),(w,.13,.10),'iron')
# Ten exterior water treatment works. The visual basin/clarifier/equipment forms
# identify each habitat and facility; they do not specify engineering processes.
def circular_basin(m,x,y,r,d,t='stone',water='water',z=.32,damaged=False,bridge=True):
 N=16 if d>=5 else 10 if d>=2 else 6
 rings=lambda rr,zz:[(x+rr*math.cos(i*TAU/N),y+rr*math.sin(i*TAU/N),zz) for i in range(N)]
 outer,lip,inner,bottom=rings(r,z-.20),rings(r,z+.43),rings(r-.16,z+.43),rings(r-.16,z+.14)
 m.poly(bottom,water)
 for i in range(N):
  j=(i+1)%N
  if damaged and i==1:continue
  m.poly([outer[i],outer[j],lip[j],lip[i]],t)
  m.poly([lip[i],lip[j],inner[j],inner[i]],t)
  if d>=2:m.poly([inner[i],inner[j],bottom[j],bottom[i]],t)
 if bridge and d>=2:
  m.box((x,y,z+.53),(r*1.81,.38,.15),'tin')
  if d>=5:
   for xx in [x-r*.72,x+r*.72]:
    for yy in [-.17,.17]:m.box((xx,y+yy,z+.78),(.06,.06,.53),'iron')
  m.box((x,y,z+.71),(.45,.48,.35),'tin')
def site(m,w,l,k,d):
 if k not in (0,1,6,7):m.box((0,0,.06),(w,l,.12),'soil')
 if k in (0,1,6,7):
  m.box((0,l*.06,.06),(w,l*.88,.12),'stone')
  # Shore strips lower than the constructed service slab, a local visual marker.
  m.box((0,-l*.44,.035),(w,l*.12,.07),'water')
  if d>=2:
   for i in range(5 if d>=5 else 3):m.rock((-w*.43+w*.86*(i+.5)/(5 if d>=5 else 3),-l*.37,.10),(w*.07,.48,.23),'stone',5)
 if k==7 and d>=2:
  for i in range(4):m.rock((-w*.42+i*.9,l*.43,.25),(.72,.5,.65),'copper',5)
def bed(m,x,y,w,l,d,t='soil',damage=False):
 # Visible framed gravel or sand beds, not a functioning filter.
 if d==1:
  m.box((x,y,.27),(w,l,.34),'stone');m.poly([(x-w*.44,y-l*.44,.47),(x+w*.44,y-l*.44,.47),(x+w*.44,y+l*.44,.47),(x-w*.44,y+l*.44,.47)],t);return
 m.box((x,y,.24),(w,l,.25),'stone');m.box((x,y,.42),(w-.40,l-.40,.12),t)
 for y0 in [-l*.45,l*.45]:m.box((x,y+y0,.52),(w,.20,.27),'stone')
 for x0 in [-w*.45,w*.45]:m.box((x+x0,y,.52),(.20,l,.27),'stone')
 if d>=5:
  for i in range(3):m.box((x-w*.35+i*w*.35,y,.50),(.10,l*.78,.07),'tin')
 if damage:m.rock((x-w*.30,y-l*.20,.48),(.26,.25,.32),'stone',5)
def low_tank(m,x,y,r,h,d,damage=False,t='tin'):
 n=10 if d>=5 else 8 if d>=2 else 6
 q=Mesh(338);circle_wall(q,r,.14,h,n,t,False)
 for i in range(n):
  a,b=i*TAU/n,(i+1)*TAU/n
  if damage and i==1:continue
  q.poly([(r*math.cos(a),r*math.sin(a),h+.14),(r*math.cos(b),r*math.sin(b),h+.14),(0,0,h+.28)],t)
 move(m,q,x,y)
 if d>=2:m.box((x,y,.21),(2*r+.16,2*r+.16,.24),'stone')
 if d>=5:
  m.box((x,y,h+.31),(.42,.42,.16),'iron')
def simple_shed(m,x,y,w,l,h,d,frame,damage,t='stone'):
 # Offset diagonal roof plane masses not a duplicate of the treatment intake.
 if frame:
  q=Mesh(977);posts(q,w,l,.24,h,min(3,d),3);move(m,q,x,y);return
 m.box((x,y,.24+h*.5),(w,l,h),t)
 m.poly([(x-w*.53,y-l*.53,h+.24),(x+w*.53,y-l*.53,h+.24),(x+w*.53,y+l*.53,h+.94),(x-w*.53,y+l*.53,h+.94)],'tin')
 m.poly([(x-w*.5,y+l*.5,h+.24),(x+w*.5,y+l*.5,h+.24),(x+w*.5,y+l*.5,h+.90),(x-w*.5,y+l*.5,h+.90)],t)
 for xx in [-w*.5,w*.5]:m.poly([(x+xx,y-l*.5,h+.24),(x+xx,y+l*.5,h+.24),(x+xx,y+l*.5,h+.90)],t)
 door(m,x,y-l*.51,w*.28,h*.70,d,'cutwood',.24)
 if damage:m.box((x+w*.26,y-l*.46,.32),(.55,.5,.33),'stone',yaw=.3)
 if d>=2:exterior_louver(m,x+w*.22,y-l*.51,h*.65,w*.22,.5,d)
# Storage reservoirs, exterior visual representations only: no hydraulic design,
# water resource operation, or gameplay simulation.
def shape_poly(x,y,rx,ry,n,phase=0):
 return [(x+rx*math.cos(i*TAU/n+phase),y+ry*math.sin(i*TAU/n+phase)) for i in range(n)]
def reservoir(m,pts,center,d,frame,damage,ruin=False,z=.17,h=1.1,wall='stone',top='stone',wet='water',bank=1.10):
 # Sloped masonry or vegetated embankment; continuous polygon boundary.
 # Input footprint vertices CCW only; no overlapping water/land surfaces.
 cx,cy=center;N=len(pts);rings=[]
 for f,zz in [(bank,z),(1,z+h),(.88,z+h),(.78,z+.13)]:
  rings.append([(cx+(x-cx)*f,cy+(y-cy)*f,zz) for x,y in pts])
 a,b,c,e=rings
 if frame:hfactor=.27
 elif ruin:hfactor=.24
 else:hfactor=1
 if hfactor!=1:
  def squash(r):return [(x,y,z+(zz-z)*hfactor) for x,y,zz in r]
  a,b,c,e=map(squash,(a,b,c,e))
 if not frame and not ruin:
  wz=z+h*(.48 if damage else .77)
  wf=.855 if damage else .875
  m.poly([(cx+(x-cx)*wf,cy+(y-cy)*wf,wz) for x,y in pts],wet)
 else:m.poly([(cx+(x-cx)*.77,cy+(y-cy)*.77,z+.027) for x,y in pts],'soil')
 for i in range(N):
  j=(i+1)%N
  if ruin and i in (1,3):continue
  if damage and i==1:
   m.poly([a[i],a[j],e[j],e[i]],wall);continue
  m.poly([a[i],a[j],b[j],b[i]],wall)
  m.poly([b[i],b[j],c[j],c[i]],top)
  m.poly([c[i],c[j],e[j],e[i]],wall)
  if d>=5 and not ruin and not frame:
   u=Vector(b[i]);v=Vector(b[j]);length=(v-u).length
   for k in range(max(2,int(length/1.2))):
    p=u.lerp(v,(k+.5)/max(2,int(length/1.2)))
    m.box((p.x,p.y,p.z+.045),(.14,.15,.13),'tin')
 if d>=2 and (ruin or damage):
  x,y=pts[1];m.rock((x,y,z+.08),(.42,.32,.36),'stone',5)
def roofed_cistern(m,x,y,w,l,h,d,frame,damage,roof='tin',tile='stone',angle=0):
 # Low enclosed store exterior with thick weathered cap; no modeled interior.
 q=Mesh(9476)
 if frame:
  q.box((0,0,.18),(w,l,.23),'stone')
  for xx in [-w*.43,w*.43]:
   for yy in [-l*.43,l*.43]:q.box((xx,yy,h*.45),(.18,.18,h*.70),'tin')
 else:
  q.box((0,0,.20+h*.5),(w,l,h),tile)
  q.box(((-w*.12 if damage else 0),0,.20+h+.08),(w*(.72 if damage else 1.045),l*1.045,.16),roof)
  if d>=2:
   for xx in [-w*.29,w*.29]:q.box((xx,-l*.37,h+.31),(.7,.7,.18),'tin')
  if d>=5:
   for xx in [-w*.31,w*.31]:
    for yy in [-l*.44,l*.44]:q.box((xx,yy,h*.5+.2),(.15,.18,h),'stone')
 ca,sa=math.cos(angle),math.sin(angle);q.v=[(a*ca-b*sa,a*sa+b*ca,z) for a,b,z in q.v];move(m,q,x,y)
def elevated_cistern(m,x,y,r,d,frame,damage,h=4.2):
 # Elevated circular storage bowl and independent support pylons.
 for xx,yy in [(-1,-1),(1,-1),(1,1),(-1,1)]:
  m.box((x+xx*r*.53,y+yy*r*.53,h*.5),(.32,.32,h),'stone')
  if d>=2:
   m.rod((x+xx*r*.53,y+yy*r*.53,.45),(x-xx*r*.53,y+yy*r*.53,h*.83),.10,'tin',4,1,1,0)
 if frame:return
 n=12 if d>=5 else 8 if d>=2 else 6
 ring=[shape_poly(x,y,r*f,r*f,n,PI/n) for f in (.60,1,1,.80)]
 zz=[h-.20,h+.45,h+1.85,h+2.16]
 for j in range(3):
  for i in range(n):
   k=(i+1)%n
   if damage and j==2 and i==1:continue
   m.poly([(*ring[j][i],zz[j]),(*ring[j][k],zz[j]),(*ring[j+1][k],zz[j+1]),(*ring[j+1][i],zz[j+1])],'tin')
 m.poly([(*p,zz[-1]) for p in ring[-1]],'tin')
 m.poly([(*p,zz[0]) for p in reversed(ring[0])],'tin')
 if d>=2:pipe(m,[(x,y,.22),(x,y,h-.18)],.24,d)
 if d>=5:
  for i in range(5):m.box((x-r*.5,y-r*.51,.62+i*.56),(.40,.11,.07),'iron')
def service(m,x,y,w,l,h,d,frame,damage,kind='shed',wall='stone',roof='tin'):
 if d==1 and not frame:
  roofed_cistern(m,x,y,w,l,h,d,False,damage,roof,wall);return
 shell(m,x,y,w,l,h,d,frame,damage,wall,roof,kind)
def shore_site(m,w,l,k,d):
 if k in (0,1,6,7):
  m.box((0,l*.06,.06),(w,l*.88,.12),'soil' if k==0 else 'stone')
  m.box((0,-l*.44,.035),(w,l*.12,.07),'water')
  if d>=2:
   for i in range(5 if d>=5 else 3):m.rock((-w*.44+w*.88*(i+.5)/(5 if d>=5 else 3),-l*.38,.12),(w*.08,.43,.25),'stone',5)
 else:m.box((0,0,.06),(w,l,.12),'soil')
def skirt(m,x,y,r,h,d,frame,damage,t='stone'):
 # Low domed earth-covered reservoir with visible neck/access.
 n=12 if d>=5 else 8 if d>=2 else 6
 rr=[(r, .14),(r*.86,.14+h*.54),(r*.64,.14+h),(r*.38,.14+h*1.14)]
 if frame:
  reservoir(m,shape_poly(x,y,r,r,n),(x,y),d,True,False,z=.15,h=.5,wall=t,top=t);return
 rings=[[(a,b,z) for a,b in shape_poly(x,y,rad,rad,n)] for rad,z in rr]
 for j in range(3):
  for i in range(n):
   k=(i+1)%n
   if damage and j==2 and i in (1,2):continue
   m.poly([rings[j][i],rings[j][k],rings[j+1][k],rings[j+1][i]],t if j==0 else 'moss')
 m.poly(rings[-1],'moss')
 if not damage or d>=2:m.box((x,y,h*1.14+.30),(r*.48,r*.38,.38),'stone')
 if d>=5:m.box((x,y-r*.14,h*1.14+.53),(r*.23,.23,.09),'tin')
# Static exterior pumping stations, visible pump housings and pipelines are
# decorative visual proxies rather than operational or engineering plans.
def pump_unit(m,x,y,z,d,t='tin',damage=False,axis=0):
 # recognizably shaped mounted pump motor and volute housing. Closed shells.
 q=Mesh(7129);q.box((0,0,z+.13),(1.9,1.05,.26),'stone')
 if d==1:q.box((0,0,z+.54),(1.54,.82,.65),t)
 else:
  q.rod((-.72,0,z+.65),(.18,0,z+.65),.37,t,8 if d>=5 else 6,1,1,0)
  q.rod((.16,-.08,z+.67),(.69,-.08,z+.67),.49,'iron',10 if d>=5 else 6,1,1,0)
  q.rod((.62,-.08,z+.67),(.89,-.08,z+.67),.23,'tin',6,1,1,0)
  if d>=5:
   for j in range(4):
    xx=-.64+j*.18;q.rod((xx-.022,0,z+.65),(xx+.022,0,z+.65),.40,'coal',8,1,1,0)
   q.box((-.26,0,z+1.02),(.37,.38,.18),'tin')
   if damage:q.box((.42,-.38,z+.31),(.31,.18,.19),'iron',yaw=.35)
 ca,sa=math.cos(axis),math.sin(axis);q.v=[(a*ca-b*sa,a*sa+b*ca,c) for a,b,c in q.v];move(m,q,x,y)
def tall_hall(m,x,y,w,l,h,d,frame,damage,roof='tile',tile='stone'):
 # Tall narrow pump-engine house with monitor clerestory and chimney.
 q=Mesh(724);hall(q,0,0,w,l,h,'gable',tile,roof,d,frame,damage,2)
 if not frame:
  q.box((0,0,h+.8),(w*.35,l*.68,1.03),tile)
  q.box((0,.14 if not damage else l*.12,h+1.43),(w*.43,l*(.74 if not damage else .54),.14),roof)
  if d>=2:
   for yy in [-l*.24,0,l*.24]:q.box((-w*.18,yy,h+.93),(.07,.45,.46),'coal')
   for yy in [-l*.24,0,l*.24]:q.box((w*.18,yy,h+.93),(.07,.45,.46),'coal')
 move(m,q,x,y)
def external_pipe(m,x,y,d,damage=False,turn=0,z=.65,L=3.5,r=.23):
 # Elbow-like visible joined pipe runs, shown once at reduced distance.
 q=Mesh(917);pipe(q,[(0,-L*.45,z),(0,L*.20,z),(0,L*.33,z+.28),(0,L*.48,z+.28)],r,min(d,3),'tin')
 if d>=2:
  for yy in [-L*.20,L*.16]:q.box((0,yy,z*.40),(.36,.38,z*.72),'stone')
 if d>=5:
  q.rod((0,-L*.18,z),(0,-L*.04,z),r*1.27,'iron',8,1,1,0)
 ca,sa=math.cos(turn),math.sin(turn);q.v=[(a*ca-b*sa,a*sa+b*ca,c) for a,b,c in q.v];move(m,q,x,y)
def pipe_gantry(m,x,y,w,h,d,frame,damage=False):
 # Elevated pipe bridge across a service yard.
 for xx in [-w*.44,w*.44]:
  m.box((x+xx,y,h*.50),(.24,.27,h),'stone')
 if not frame:
  m.box((x,y,h),(w,.28,.25),'tin')
  if d>=2:pipe(m,[(x-w*.49,y,h+.36),(x+w*(.23 if damage else .49),y,h+.36)],.19,d)
  if d>=5:
   for xx in [-w*.44,w*.44]:m.box((x+xx,y,h+.35),(.40,.36,.60),'iron')
def bank69(m,w,l,k,d):
 if k in (0,1,5,6,7):
  f={0:.28,1:.27,5:.34,6:.31,7:.22}[k]
  m.box((0,-l*(1-f)*.5,.035),(w,l*f,.07),'water')
  m.box((0,l*f*.5,.14),(w,l*(1-f),.26),'stone' if k in (6,7) else 'soil')
  if d>=2:
   for i in range(5 if d>=5 else 3):
    m.rock((-w*.43+w*.86*(i+.5)/(5 if d>=5 else 3),l*(f-.5),.14),(w*.07,.49,.25),'stone',5)
 else:m.box((0,0,.13),(w,l,.26),'soil')
def steel_tower(m,x,y,w,l,h,d,frame,damage):
 # Tall tapered external wellhead frame with enclosed lower shell.
 if frame:
  for xx in [-w*.42,w*.42]:
   for yy in [-l*.42,l*.42]:
    m.rod((x+xx,y+yy,.25),(x+xx*.47,y+yy*.47,h),.10,'tin',4,1,1,0)
  return
 m.box((x,y,.50),(w*1.08,l*1.08,.5),'stone')
 m.box((x,y,1.30),(w,l,1.30),'stone')
 for xx in [-w*.42,w*.42]:
  for yy in [-l*.42,l*.42]:
   m.rod((x+xx,y+yy,1.9),(x+xx*.47,y+yy*.47,h),.10,'tin',4,1,1,0)
 m.box((x,y,h),(w*.55,l*.55,.19),'tin')
 if d>=2:
  for yy in [-l*.4,l*.4]:
   m.rod((x-w*.38,y+yy,2),(x+w*.22,y+yy*.60,h-.35),.085,'tin',4,1,1,0)
  pipe(m,[(x,y,.7),(x,y,h-.25)],.18,d)
 if damage:m.box((x+w*.37,y-l*.34,.88),(.55,.33,.36),'iron',yaw=.31)
def steep_mountain_house(m,x,y,w,l,h,d,frame,damage):
 q=Mesh(2468)
 if frame:posts(q,w,l,.26,h,min(d,3),3);move(m,q,x,y);return
 q.box((0,0,.26+h*.50),(w,l,h),'stone')
 z=.26+h;ridge=z+w*.46
 q.poly([(-w*.53,-l*.52,z),(0,-l*.52,ridge),(0,l*.52,ridge),(-w*.53,l*.52,z)],'tin')
 if not damage:q.poly([(0,-l*.52,ridge),(w*.53,-l*.52,z),(w*.53,l*.52,z),(0,l*.52,ridge)],'tin')
 else:q.poly([(0,.1,ridge),(w*.53,.1,z),(w*.53,l*.52,z),(0,l*.52,ridge)],'tin')
 for yy in [-l*.5,l*.5]:q.poly([(-w*.5,yy,z),(0,yy,ridge),(w*.5,yy,z)],'cutwood')
 move(m,q,x,y)
 door(m,x,y-l*.51,w*.28,h*.68,d,'cutwood',.26)
 if d>=2:
  for xx in [-w*.30,w*.30]:m.box((x+xx,y-l*.51,h*.65),(.40,.10,.51),'coal')
# Fuel preparation yards for the ten canonical power-source categories.
# Environmental energy types use equipment staging and logistics art rather than
# fictitious fuel manufacturing. Designs are static exterior-only, nonoperational.
def base71(m,w,l,k,d):
 if k==5:
  m.box((0,-l*.35,.035),(w,l*.30,.07),'water')
  m.box((0,l*.15,.10),(w,l*.70,.18),'stone')
  if d>=2:
   for i in range(5 if d>=5 else 3):m.rock((-w*.44+w*.88*(i+.5)/(5 if d>=5 else 3),-l*.20,.14),(w*.07,.46,.32),'stone',6)
 else:m.box((0,0,.09),(w,l,.18),'soil' if k in (0,1,2,6,7,8) else 'stone')
def low_frame71(m,x,y,w,l,h,d,frame,damage=False,roof='tin',angle=0):
 # Tall fully open bay / covered equipment staging.
 q=Mesh(819);canopy(q,0,0,w,l,h,d,frame,damage,roof,False)
 c,s=math.cos(angle),math.sin(angle);q.v=[(a*c-b*s,a*s+b*c,z) for a,b,z in q.v];move(m,q,x,y)
def coal_mound71(m,x,y,rx,ry,h,d,material='coal'):
 n=10 if d>=5 else 7 if d>=2 else 5
 ring=[(x+rx*math.cos(i*TAU/n),y+ry*math.sin(i*TAU/n),.20) for i in range(n)]
 top=[(x+rx*.44*math.cos(i*TAU/n+.12),y+ry*.36*math.sin(i*TAU/n+.12),.20+h*(1+m.r.uniform(-.14,.10))) for i in range(n)]
 for i in range(n):
  j=(i+1)%n;m.poly([ring[i],ring[j],top[j],top[i]],material)
 m.poly(top,material)
 if d>=5:
  for i in range(5):
   a=i*TAU/5
   m.rock((x+rx*.7*math.cos(a),y+ry*.7*math.sin(a),.34),(rx*.12,ry*.13,.31),material,5)
def logpile71(m,x,y,w,L,d,axis=0):
 # Staged bundles of wood logs, exact same palette as other timber assets.
 q=Mesh(7101)
 if d==1:
  q.box((0,0,.49),(w,L,.60),'bark')
  q.poly([(-w/2,-L/2-.01,.20),(w/2,-L/2-.01,.20),(w/2,-L/2-.01,.79),(-w/2,-L/2-.01,.79)],'cutwood')
 else:
  n=5 if d>=5 else 3
  for j in range(2):
   for i in range(n-j):
    xx=-w*.4+(i+j*.5)*w*.8/(n-1)
    q.rod((xx,-L/2,.35+j*.36),(xx,L/2,.35+j*.36),w*.36/n,'bark',6 if d>=5 else 5,1,1,0)
 c,s=math.cos(axis),math.sin(axis);q.v=[(a*c-b*s,a*s+b*c,z) for a,b,z in q.v];move(m,q,x,y)
def opaque_container71(m,x,y,w,l,h,d,t='tin',damage=False):
 # Generic sealed shipping module; no interior, fuel handling or contents.
 m.box((x,y,.24+h*.5),(w,l,h),t)
 if d>=2:
  for xx in [-w*.42,w*.42]:m.box((x+xx,y-l*.51,h*.54+.24),(.12,.12,h*.90),'iron')
  m.box((x,y-l*.52,.24+h*.65),(.28,.1,.27),'coal')
 if d>=5:
  for i in range(4):m.box((x-w*.37+i*w*.247,y-l*.52,.24+h*.35),(.065,.10,h*.50),'tin')
 if damage:m.box((x+w*.3,y-l*.45,.25+h*.18),(.34,.23,.21),'stone',yaw=.24)
def horizontal_shell71(m,x,y,w,L,d,r=.66,t='tin',axis=0):
 # Decorative exterior cylindrical cargo shell on transport cradles.
 q=Mesh(7104)
 q.rod((0,-L/2,.29+r),(0,L/2,.29+r),r,t,8 if d>=5 else 6 if d>=2 else 4,1,1,0)
 if d>=2:
  for yy in [-L*.34,L*.34]:q.box((0,yy,.40),(r*2.08,.45,.49),'stone')
 if d>=5:
  for yy in [-L*.4,L*.4]:q.rod((0,yy-.06,.29+r),(0,yy+.06,.29+r),r*1.10,'iron',8,1,1,0)
 c,s=math.cos(axis),math.sin(axis);q.v=[(a*c-b*s,a*s+b*c,z) for a,b,z in q.v];move(m,q,x,y)
def staged_blade71(m,x,y,length,d,angle=0,h=.72,damage=False):
 # Wind blade component resting on transport cradles, no rotor or operation.
 q=Mesh(7107);n=5 if d>=2 else 3
 xx=[-length*.5,-length*.26,0,length*.28,length*.5];ww=[.42,.64,.48,.22,.06]
 if n==3:xx=[xx[0],xx[1],xx[-1]];ww=[ww[0],ww[1],ww[-1]]
 rings=[[(a,-w0,h),(a,0,h+.16 if j<n-1 else h+.035),(a,w0,h-.025),(a,0,h-.09)] for j,(a,w0) in enumerate(zip(xx,ww))]
 for j in range(n-1):
  if damage and j==n-2:continue
  for i in range(4):
   k=(i+1)%4;q.poly([rings[j][i],rings[j][k],rings[j+1][k],rings[j+1][i]],'copper')
 q.poly(list(reversed(rings[0])),'tin');q.poly(rings[-1],'copper')
 if d>=2:
  for xx0 in [-length*.28,length*.30]:q.box((xx0,0,.36),(.36,1.35,.42),'stone')
 c,s=math.cos(angle),math.sin(angle);q.v=[(a*c-b*s,a*s+b*c,z) for a,b,z in q.v];move(m,q,x,y)
def panel_rack71(m,x,y,w,L,d,damage=False):
 # Solar panel preparation/display rack, tilted but not an operating array.
 z=.42
 if d==1:
  m.poly([(x-w*.42,y-L*.37,.18),(x+w*.42,y-L*.37,.18),(x+w*.42,y-L*.37,z),(x-w*.42,y-L*.37,z)],'tin')
  m.poly([(x-w*.42,y+L*.37,.18),(x+w*.42,y+L*.37,.18),(x+w*.42,y+L*.37,z+.58),(x-w*.42,y+L*.37,z+.58)],'tin')
 else:
  for xx in [-w*.43,w*.43]:
   m.box((x+xx,y-L*.37,.29),(.12,.13,.42),'tin')
   m.box((x+xx,y+L*.37,.55),(.12,.13,.94),'tin')
 for i in range(3 if d>=2 else 1):
  count=3 if d>=2 else 1;x1=x-w*.5+i*w/count;x2=x-w*.5+(i+1)*w/count-.04
  if damage and i==count-1:continue
  m.poly([(x1,y-L*.5,z),(x2,y-L*.5,z),(x2,y+L*.5,z+.68),(x1,y+L*.5,z+.68)],'coal')
 if d>=2:
  for i in range(4 if d>=5 else 2):
   yy=y-L*.45+i*L*.9/(3 if d>=5 else 1);m.box((x,yy,z+.06+(yy-y+L*.5)*.68/L),(w,.045,.035),'tin')
def transport_saddle71(m,x,y,w,l,d,t='cutwood'):
 m.box((x,y,.22),(w,l,.20),t)
 if d>=2:
  m.box((x,y-l*.29,.40),(w*.97,.20,.30),'iron')
  m.box((x,y+l*.29,.40),(w*.97,.20,.30),'iron')
# Energy generation houses: visible civil industrial exterior art only.
# Generic architectural silhouettes and decorative equipment do not constitute
# engineering plans. Nuclear exterior is opaque and does not model internals.
def base72(m,w,l,k,d):
 if k==5:
  m.box((0,-l*.30,.045),(w,l*.40,.09),'water')
  m.box((0,l*.20,.12),(w,l*.60,.22),'stone')
  if d>=2:
   for i in range(5 if d>=5 else 3):m.rock((-w*.43+w*.86*(i+.5)/(5 if d>=5 else 3),-l*.10,.14),(w*.07,.52,.30),'stone',5)
 else:m.box((0,0,.09),(w,l,.18),'soil' if k in (0,1,6,7,8) else 'stone')
def column72(m,x,y,h,r,d,t='iron',damage=False):
 # Closed decorative exterior chimney silhouette, no internal flue or process.
 n=10 if d>=5 else 8 if d>=2 else 6
 hh=h*(.65 if damage else 1)
 m.rod((x,y,.19),(x,y,hh),r,t,n,.76,1,0)
 if d>=2:
  m.box((x,y,.31),(r*2.4,r*2.4,.38),'stone')
  m.rod((x,y,hh-.20),(x,y,hh),r*.90,'tin',n,1,1,0)
 if d>=5:
  m.rod((x,y,hh*.68),(x,y,hh*.73),r*.82,'copper',n,1,1,0)
def yard72(m,x,y,w,l,d,t='stone'):
 m.box((x,y,.24),(w,l,.18),t)
 if d>=2:
  for xx in [-w*.42,w*.42]:m.box((x+xx,y,.30),(.14,l*.94,.13),'stone')
def monitor72(m,x,y,w,l,h,d,frame,damage,t='stone',roof='tin'):
 # Low broad clerestory block different from a gable or sawtooth shed.
 q=Mesh(7842)
 if frame:
  posts(q,w,l,.20,h,min(d,3),3);move(m,q,x,y);return
 q.box((0,0,.20+h*.5),(w,l,h),t)
 q.box((0,0,.20+h+.10),(w*1.037,l*1.04,.22),roof)
 q.box((0,.20,h+.68),(w*.50,l*.52,.82),t)
 q.box((0,.20+(l*.10 if damage else 0),h+1.16),(w*.54,l*(.43 if damage else .57),.16),roof)
 if d>=2:
  for xx in [-w*.19,w*.19]:
   q.box((xx,-l*.26,h+.77),(.5,.08,.38),'coal')
  for xx in [-w*.29,0,w*.29]:door(q,xx,-l*.5,w*.19,h*.65,d,'cutwood',.20)
  vents(q,0,l*.5,.3+h*.64,w*.53,.62,min(d,3),False,'coal')
 else:door(q,0,-l*.51,w*.36,h*.66,1,'cutwood',.2)
 move(m,q,x,y)
def cooling72(m,x,y,r,h,d,frame,damage=False,t='stone'):
 # Familiar cooling-tower-like civil building silhouette only. No physical
 # engineering or internal structures modeled.
 n=16 if d>=5 else 10 if d>=2 else 6
 if frame:
  for i in range(6 if d>=2 else 4):
   a=i*TAU/(6 if d>=2 else 4);m.box((x+r*.88*math.cos(a),y+r*.88*math.sin(a),.75),(.21,.21,1.4),'stone')
  return
 profile=[(1,.2),(.82,h*.35),(.61,h*.70),(.72,h)]
 rings=[[(x+r*f*math.cos(i*TAU/n),y+r*f*math.sin(i*TAU/n),z) for i in range(n)] for f,z in profile]
 for j in range(len(rings)-1):
  for i in range(n):
   k=(i+1)%n
   if damage and j==2 and i in (0,1):continue
   m.poly([rings[j][i],rings[j][k],rings[j+1][k],rings[j+1][i]],t)
 # dark opaque top face visually suggests a recess, but no modeled interior.
 top=[(x+r*.72*math.cos(i*TAU/n),y+r*.72*math.sin(i*TAU/n),h-.01) for i in range(n)]
 m.poly(top,'coal')
 if d>=2:
  for i in range(n):
   k=(i+1)%n;A=rings[-1][i];B=rings[-1][k];C=(x+(B[0]-x)*.90,y+(B[1]-y)*.90,B[2]);D=(x+(A[0]-x)*.90,y+(A[1]-y)*.90,A[2]);m.poly([A,B,C,D],'stone')
def dome72(m,x,y,r,h,d,frame,damage=False):
 # Opaque round civil power building with dome-like exterior, no reactor,
 # internal geometry, technical parameters, materials or fuel handling.
 n=16 if d>=5 else 10 if d>=2 else 6
 if frame:
  for i in range(n//2):
   a=i*TAU/(n//2);m.box((x+r*math.cos(a),y+r*math.sin(a),h*.44),(.2,.2,h*.83),'stone')
  return
 ring=lambda f,z:[(x+r*f*math.cos(i*TAU/n),y+r*f*math.sin(i*TAU/n),z) for i in range(n)]
 rings=[ring(1,.2),ring(1,h),ring(.85,h+r*.44),ring(.52,h+r*.75)]
 for j in range(3):
  for i in range(n):
   k=(i+1)%n
   if damage and j==2 and i==1:continue
   m.poly([rings[j][i],rings[j][k],rings[j+1][k],rings[j+1][i]],'stone')
 for i in range(n):
  if damage and i==1:continue
  m.poly([rings[-1][i],rings[-1][(i+1)%n],(x,y,h+r*.89)],'stone')
 if d>=2:door(m,x,y-r*.98-.08,r*.4,h*.48,d,'tin',.20)
def turbine72(m,x,y,h,r,d,frame,damage=False):
 # Static decorative wind turbine silhouette with three fixed blade shapes.
 # Not executable mechanical design or generation functionality.
 n=10 if d>=5 else 8 if d>=2 else 5
 m.rod((x,y,.20),(x,y,h),.47,'copper',n,.40,1,0)
 if frame:return
 m.box((x,y,h),(.94,1.58,.65),'copper')
 m.rod((x,y-.92,h),(x,y-.48,h),.43,'tin',n,1,1,0)
 yy=y-.98
 for i in range(3):
  if damage and i==1:continue
  a=TAU*i/3+.20;co,si=math.cos(a),math.sin(a)
  # Blade front and back visual shell, tapered stylized profile.
  pts=[(.28,-.17),(.73,-.27),(r*.66,-.20),(r,.04),(r*.68,.16),(.54,.21)]
  coords=[(x+u*co-v*si,yy,h+u*si+v*co) for u,v in pts]
  m.poly(coords,'copper')
  if d>=2:
   back=[(a0,b+.095,c) for a0,b,c in coords];m.poly(list(reversed(back)),'copper')
   for q in range(len(coords)):
    j=(q+1)%len(coords);m.poly([coords[q],coords[j],back[j],back[q]],'copper')
def solar_roof72(m,x,y,w,l,h,d,frame,damage=False):
 # Long energy service hall with dark near-roof panels, not a wiring plan.
 q=Mesh(728)
 if frame:posts(q,w,l,.20,h,min(d,3),3);move(m,q,x,y);return
 q.box((0,0,.20+h*.5),(w,l,h),'stone')
 q.poly([(-w*.52,-l*.52,h+.20),(w*.52,-l*.52,h+.20),(w*.52,l*.52,h+1.0),(-w*.52,l*.52,h+1.0)],'tin')
 q.poly([(-w*.5,l*.5,h+.20),(w*.5,l*.5,h+.20),(w*.5,l*.5,h+1),(-w*.5,l*.5,h+1)],'stone')
 for xx in [-w*.5,w*.5]:q.poly([(xx,-l*.5,h+.2),(xx,l*.5,h+.2),(xx,l*.5,h+1)],'stone')
 for i in range(4 if d>=5 else 2 if d>=2 else 1):
  nn=4 if d>=5 else 2 if d>=2 else 1;xa=-w*.43+i*w*.86/nn;xb=xa+w*.86/nn-.05
  if damage and i==nn-1:continue
  q.poly([(xa,-l*.38,h+.32),(xb,-l*.38,h+.32),(xb,l*.38,h+.93),(xa,l*.38,h+.93)],'coal')
 move(m,q,x,y)
 if d>=2:
  for xx in [-w*.3,0,w*.3]:door(m,x+xx,y-l*.51,w*.20,h*.68,d,'cutwood',.2)
# Energy conversion plants, exterior-only civil industrial art. Generic
# cabinets and equipment cladding are nonfunctional decorative silhouettes,
# not transformer layouts, fuel processing, reactor engineering or internals.
def enclosure73(m,x,y,w,l,h,d,frame,damage,roof='tin',t='stone'):
 # Long closed converter hall with broad low sloped roof; offset roofline
 # and shaded receiving doors differentiate from earlier preparation yards.
 q=Mesh(3103)
 if frame:
  posts(q,w,l,.19,h,min(d,3),3);move(m,q,x,y);return
 q.box((0,0,.19+h*.5),(w,l,h),t)
 z=h+.19
 q.poly([(-w*.53,-l*.52,z),(w*.53,-l*.52,z),(w*.53,l*.52,z+.85),(-w*.53,l*.52,z+.85)],roof)
 q.poly([(-w*.5,l*.5,z),(w*.5,l*.5,z),(w*.5,l*.5,z+.85),(-w*.5,l*.5,z+.85)],t)
 for xx in [-w*.5,w*.5]:q.poly([(xx,-l*.5,z),(xx,l*.5,z),(xx,l*.5,z+.85)],t)
 if d>=2:
  for xx in [-w*.31,0,w*.31]:
   door(q,xx,-l*.51,w*.23,h*.68,min(d,3),'cutwood',.19)
  for xx in [-w*.46,w*.46]:q.box((xx,-l*.51,z-.4),(.15,.12,.71),'iron')
  if d>=5:
   for yy in [-l*.31,0,l*.31]:q.box((w*.5+.015,yy,z-.8),(.05,.65,.46),'coal')
 else:door(q,0,-l*.51,w*.31,h*.7,1,'cutwood',.19)
 if damage:q.box((w*.33,-l*.41,.35),(.61,.38,.32),'stone',yaw=.3)
 move(m,q,x,y)
def cabinet73(m,x,y,w,l,h,d,damage=False,t='tin'):
 # Opaque industrial cabinet visual. No exposed electrical internals,
 # circuit or wiring, only exterior seams and decorative ventilation texture.
 m.box((x,y,.20+h*.5),(w,l,h),t)
 if d>=2:
  m.box((x,y-l*.51,.20+h*.58),(w*.68,.08,h*.20),'coal')
  for xx in [-w*.42,w*.42]:m.box((x+xx,y-l*.51,.20+h*.54),(.09,.08,h*.82),'iron')
  if d>=5:
   for j in range(3):m.box((x,y-l*.56,.20+h*.51+j*h*.08),(w*.62,.06,.05),'tin')
  if damage:m.box((x+w*.33,y-l*.47,.33),(.23,.20,.22),'stone',yaw=.4)
def cabinet_bank73(m,x,y,W,L,d,damage=False,count=3,axis=0,pad=True):
 # Distinct outdoor opaque enclosure array with a narrow shared service pad.
 q=Mesh(651);spacing=W/count
 if pad:q.box((0,0,.22),(W+1.0,L+1.1,.24),'stone')
 for i in range(count):
  xx=-W*.5+spacing*(i+.5)
  cabinet73(q,xx,0,spacing*.73,L*.73,1.35+.18*(i%2),d,damage and i==count-1,'tin')
 c,s=math.cos(axis),math.sin(axis);q.v=[(a*c-b*s,a*s+b*c,z) for a,b,z in q.v];move(m,q,x,y)
def industrial_screen73(m,x,y,w,h,d):
 # Freestanding service shade with closed cladding across upper section;
 # no energized wiring or functional components.
 for xx in [-w*.45,w*.45]:m.box((x+xx,y,h*.5),(.16,.20,h),'tin')
 m.box((x,y,h),(w,.27,.15),'tin')
 if d>=2:
  for i in range(4 if d>=5 else 2):m.box((x-w*.37+i*w*.74/(3 if d>=5 else 1),y,h*.70),(.10,.17,.40),'tin')
def base73(m,w,l,k,d):
 if k==5:
  m.box((0,-l*.34,.035),(w,l*.32,.07),'water')
  m.box((0,l*.16,.10),(w,l*.68,.18),'stone')
  if d>=2:
   for i in range(5 if d>=5 else 3):m.rock((-w*.43+w*.86*(i+.5)/(5 if d>=5 else 3),-l*.18,.14),(w*.07,.47,.28),'stone',5)
 else:m.box((0,0,.09),(w,l,.18),'soil' if k in (0,1,6,7,8) else 'stone')
def stepped_tower73(m,x,y,w,l,h,d,frame,damage,t='stone',roof='tin'):
 # Narrow vertical architecturally stepped utility annex, opaque exterior.
 if frame:
  q=Mesh(870);posts(q,w,l,.19,h,min(d,3),3);move(m,q,x,y);return
 m.box((x,y,.19+h*.5),(w,l,h),t)
 m.box((x-w*.12,y+.2,h+.67),(w*.58,l*.67,.95),t)
 m.box((x-w*.12,y+.2,h+1.23),(w*.60,l*(.56 if damage else .70),.18),roof)
 m.box((x+w*.22,y,h+.30),(w*.56,l*1.04,.18),roof)
 if d>=2:door(m,x,y-l*.51,w*.5,h*.65,min(d,3),'cutwood',.19)
 if damage:m.box((x+w*.26,y-l*.43,.35),(.43,.33,.39),'iron',yaw=.24)
def panel_wall73(m,x,y,w,l,h,d,frame,damage):
 # Slanted roof service wing with dark cladding panel front; energy color
 # reference only, not active solar hardware.
 q=Mesh(805)
 if frame:posts(q,w,l,.20,h,min(d,3),3);move(m,q,x,y);return
 q.box((0,0,.20+h*.5),(w,l,h),'stone')
 q.poly([(-w*.53,-l*.53,h+.24),(w*.53,-l*.53,h+.24),(w*.53,l*.53,h+.94),(-w*.53,l*.53,h+.94)],'tin')
 q.poly([(-w*.5,l*.5,h+.20),(w*.5,l*.5,h+.20),(w*.5,l*.5,h+.91),(-w*.5,l*.5,h+.91)],'stone')
 for xx in [-w*.5,w*.5]:q.poly([(xx,-l*.5,h+.2),(xx,l*.5,h+.2),(xx,l*.5,h+.91)],'stone')
 for i in range(3 if d>=2 else 1):
  n=3 if d>=2 else 1;a=-w*.43+i*w*.86/n;b=a+w*.86/n-.06
  if damage and i==n-1:continue
  q.poly([(a,-l*.36,h+.38),(b,-l*.36,h+.38),(b,l*.38,h+.90),(a,l*.38,h+.90)],'coal')
 if d>=2:
  for xx in [-w*.29,w*.29]:door(q,xx,-l*.51,w*.23,h*.71,min(d,3),'cutwood',.2)
 move(m,q,x,y)
def opaque_polygon73(m,x,y,r,h,d,frame,damage):
 # Broad faceted civil administrative/industrial enclosure with flat opaque
 # cap, purely architectural enclosure, no internal details.
 n=10 if d>=5 else 8 if d>=2 else 6
 ring=[(x+r*math.cos(PI/n+i*TAU/n),y+r*math.sin(PI/n+i*TAU/n)) for i in range(n)]
 if frame:
  for i,(a,b) in enumerate(ring):
   if i%2==0:m.box((a,b,h*.46),(.20,.20,h*.82),'stone')
  return
 for i in range(n):
  j=(i+1)%n;A,B=ring[i],ring[j];m.poly([(*A,.19),(*B,.19),(*B,h),(*A,h)],'stone')
  if not (damage and i in (1,2)):
   C=(x+(B[0]-x)*.92,y+(B[1]-y)*.92,h+.21);D=(x+(A[0]-x)*.92,y+(A[1]-y)*.92,h+.21)
   m.poly([(*A,h),(*B,h),C,D],'tin')
 m.poly([(x+(a-x)*( .77 if damage else .92),y+(b-y)*(.77 if damage else .92),h+.22) for a,b in ring],'tin')
 if d>=2:
  door(m,x,y-r*.94-.06,r*.65,h*.52,d,'tin',.19)
  if d>=5:
   for i in range(n):
    if i%2==0:
     a,b=ring[i];m.box((a,b,h*.5),(.15,.15,h*.8),'stone')
# Energy storage facility exterior visual models only. Renewable energy
# categories use generic sealed storage bays/landscape proxies, not fictional
# consumable wind or sunlight. No battery, fuel, gas or nuclear processes.
def base74(m,w,l,k,d):
 if k==5:
  m.box((0,-l*.43,.035),(w,l*.14,.07),'water')
  m.box((0,l*.07,.09),(w,l*.86,.18),'stone')
  if d>=2:
   for i in range(5 if d>=5 else 3):m.rock((-w*.43+w*.86*(i+.5)/(5 if d>=5 else 3),-l*.36,.15),(w*.07,.50,.28),'stone',5)
 else:m.box((0,0,.09),(w,l,.18),'soil' if k in (0,1,2,6,7,8) else 'stone')
def closed_silo74(m,x,y,r,h,d,frame,damage=False,t='stone',cap='tin'):
 # Opaque tower form; exterior texture, no internal construction or storage
 # mechanism or actual capacity. Frame shows only perimeter posts.
 n=12 if d>=5 else 8 if d>=2 else 6
 ring=[(x+r*math.cos(i*TAU/n+PI/n),y+r*math.sin(i*TAU/n+PI/n)) for i in range(n)]
 if frame:
  for i,(a,b) in enumerate(ring):
   if i%2==0:m.box((a,b,h*.43),(.19,.19,h*.86),'stone')
  return
 for i in range(n):
  j=(i+1)%n;A=ring[i];B=ring[j]
  m.poly([(*A,.19),(*B,.19),(*B,h),(*A,h)],t)
  if damage and i==1:continue
  C=(x+(B[0]-x)*.88,y+(B[1]-y)*.88,h+r*.17);D=(x+(A[0]-x)*.88,y+(A[1]-y)*.88,h+r*.17)
  m.poly([(*A,h),(*B,h),C,D],cap)
 m.poly([(x+(a-x)*(.67 if damage else .88),y+(b-y)*(.67 if damage else .88),h+r*.18) for a,b in ring],cap)
 if d>=2:
  door(m,x,y-r*.94-.07,r*.44,h*.40,min(d,3),'tin',.19)
  if d>=5:
   for i,(a,b) in enumerate(ring):
    if i%2==0:m.box((a,b,h*.5),(.13,.13,h*.85),t)
def closed_globe74(m,x,y,r,d,frame,damage=False,t='tin'):
 # Nonfunctional opaque round storage visual on simple plinth,
 # no pressure-system specifications or internal mechanisms.
 n=12 if d>=5 else 8 if d>=2 else 6
 m.box((x,y,.27),(r*1.5,r*1.5,.37),'stone')
 if frame:
  for xx in [-r*.44,r*.44]:
   for yy in [-r*.44,r*.44]:m.box((x+xx,y+yy,.73),(.19,.19,.94),'stone')
  return
 rings=[]
 prof=[(.50,.58),(.86,r*.50), (1,r*1.08),(.85,r*1.65),(.42,r*1.99)]
 for f,z in prof:rings.append([(x+r*f*math.cos(i*TAU/n),y+r*f*math.sin(i*TAU/n),z) for i in range(n)])
 for j in range(len(rings)-1):
  for i in range(n):
   k=(i+1)%n
   if damage and j==3 and i==1:continue
   m.poly([rings[j][i],rings[j][k],rings[j+1][k],rings[j+1][i]],t)
 m.poly(list(reversed(rings[0])),t);m.poly(rings[-1],t)
 if d>=2:
  for xx in [-r*.45,r*.45]:
   for yy in [-r*.45,r*.45]:m.box((x+xx,y+yy,.48),(.22,.22,.65),'stone')
def bulky74(m,x,y,w,L,h,d,damage=False,axis=0,t='tin'):
 # Closed opaque storage module exterior with shallow roof overhang and
 # contrasted wall surfaces. No internal battery/fuel configuration.
 q=Mesh(7401)
 q.box((0,0,.19+h*.5),(w,L,h),t)
 q.box((0,0,.19+h+.07),(w*1.04,L*1.04,.16),'tin')
 if d>=2:
  q.box((0,-L*.51,.19+h*.58),(w*.80,.08,h*.23),'coal')
  for xx in [-w*.42,w*.42]:q.box((xx,-L*.52,.19+h*.52),(.09,.08,h*.81),'iron')
 if d>=5:
  for j in range(4):q.box((-w*.35+j*w*.233,-L*.55,.19+h*.30),(.055,.09,h*.54),'tin')
 if damage:q.box((w*.3,-L*.47,.29),(.24,.20,.18),'stone',yaw=.35)
 c,s=math.cos(axis),math.sin(axis);q.v=[(a*c-b*s,a*s+b*c,z) for a,b,z in q.v];move(m,q,x,y)
# Civil energy distribution substations: closed industrial exterior structures
# and abstract metal framing/enclosure silhouettes. No operational circuits,
# energized wiring, electrical schematics, reactor design or fuel engineering.
def base75(m,w,l,k,d):
 if k==5:
  m.box((0,-l*.36,.04),(w,l*.28,.08),'water')
  m.box((0,l*.14,.10),(w,l*.72,.18),'stone')
  if d>=2:
   for i in range(5 if d>=5 else 3):m.rock((-w*.43+w*.86*(i+.5)/(5 if d>=5 else 3),-l*.22,.13),(w*.07,.49,.26),'stone',5)
 else:m.box((0,0,.09),(w,l,.18),'soil' if k in (0,1,6,7,8) else 'stone')
def finbox75(m,x,y,w,l,h,d,damage=False,t='tin',z=.19):
 # Opaque cabinet with visible decorative fins and ceramic-colored caps.
 # Visual resemblance only; no actual electrical design or connections.
 m.box((x,y,z+h*.5),(w,l,h),t)
 if d>=2:
  m.box((x,y-l*.51,z+h*.68),(w*.71,.10,h*.18),'coal')
  for xx in [-w*.43,w*.43]:m.box((x+xx,y-l*.52,z+h*.42),(.09,.09,h*.69),'iron')
  if d>=5:
   for xx in [-w*.51,w*.51]:
    for i in range(3):m.box((x+xx,y-l*.29+i*l*.29,z+h*.5),(.13,.10,h*.79),'tin')
  if not damage:
   for xx in [-w*.27,w*.27]:
    m.rod((x+xx,y,z+h),(x+xx,y,z+h+.34),.09,'copper',4,1,1,0)
  else:m.box((x+w*.31,y-l*.47,z+.13),(.22,.19,.20),'stone',yaw=.3)
 elif not damage:m.box((x,y,z+h+.08),(w*.52,.28,.16),'copper')
def yard_bank75(m,x,y,w,L,d,damage=False,axis=0,units=3,z=.19,qdetail=None):
 q=Mesh(7503);q.box((0,0,z+.10),(w+.82,L+.83,.20),'stone')
 step=w/units
 for i in range(units):finbox75(q,-w/2+step*(i+.5),0,step*.70,L*.62,1.25+.17*(i%2),qdetail or d,damage and i==units-1,z=z+.20)
 c,s=math.cos(axis),math.sin(axis);q.v=[(a*c-b*s,a*s+b*c,zz) for a,b,zz in q.v];move(m,q,x,y)
def portal75(m,x,y,w,h,d,frame,damage=False,angle=0,z=.19):
 # Generic industrial portal/frame and opaque suspended service cladding.
 # No wires, insulator strings or live equipment arrangement.
 q=Mesh(7504)
 for xx in [-w*.45,w*.45]:
  q.box((xx,0,z+h*.5),(.16,.19,h),'tin')
  if d>=2:q.box((xx,0,z+.08),(.42,.45,.16),'stone')
 if not frame:
  q.box((0,0,z+h),(w,.22,.21),'tin')
  if d>=2:
   for xx in [-w*.35,w*.35]:q.rod((xx,0,z+h*.78),(xx*.7,0,z+h),.07,'iron',4,1,1,0)
  if d>=5:
   for xx in [-w*.27,0,w*.27]:q.box((xx,0,z+h-.25),(.22,.23,.38),'copper')
  if damage:q.box((w*.31,.09,z+h-.32),(.16,.22,.42),'iron',yaw=.3)
 c,s=math.cos(angle),math.sin(angle);q.v=[(a*c-b*s,a*s+b*c,zz) for a,b,zz in q.v];move(m,q,x,y)
def mast75(m,x,y,h,d,frame,damage=False):
 # Nonfunctional decorative framework mast; no wiring, energized system,
 # or actual electrical installation.
 z=.19;div=3 if d>=5 else 2 if d==2 and not damage else 1;hh=h*(.75 if damage else 1)
 pts=lambda f,zz:[(x+u*f,y+v*f,zz) for u,v in [(-.85,-.62),(.85,-.62),(.85,.62),(-.85,.62)]]
 rings=[pts(1-i*.54/div,z+hh*i/div) for i in range(div+1)]
 for i in range(div):
  for q in range(4):
   k=(q+1)%4;straight=(rings[i][q],rings[i+1][q])
   m.rod(*straight,.075,'tin',4,1,1,0)
   if d>=2:m.rod(rings[i][q],rings[i+1][k],.054,'tin',4,1,1,0)
 if not frame:
  m.box((x,y,z+hh),(.93,1.02,.19),'tin')
  if d>=2:m.box((x,y,z+hh+.19),(1.65,.24,.16),'tin')
def yardwall75(m,x,y,w,l,d,damage=False,t='stone'):
 # Low exterior access boundary. No security-system engineering.
 if d==1:
  for xx in [-w*.5,w*.5]:m.poly([(x+xx,y-l*.48,.19),(x+xx,y+l*.48,.19),(x+xx,y+l*.48,.58),(x+xx,y-l*.48,.58)],t)
  return
 for xx in [-w*.5,w*.5]:
  m.box((x+xx,y,.48),(.27,l*.97,.59),t)
  if d>=5:
   for yy in [-l*.42,0,l*.42]:m.box((x+xx,y+yy,.80),(.42,.40,.47),t)
 if damage:m.rock((x+w*.44,y-l*.32,.20),(.32,.23,.31),'stone',5)
# Transport loading depot exterior art, original cargo and access cues.
# Static decorative sketches only; no operating machinery, pipeline design,
# orbital launcher/vehicle, or technical loading process.
def base76(m,w,l,k,d):
 if k in (3,4):
  f=.45 if k==3 else .48
  m.box((0,-l*(1-f)*.5,.04),(w,l*f,.08),'water')
  m.box((0,l*f*.5,.13),(w,l*(1-f),.24),'soil' if k==3 else 'stone')
  if d>=2:
   for i in range(5 if d>=5 else 3):m.rock((-w*.44+w*.88*(i+.5)/(5 if d>=5 else 3),l*(f-.5),.13),(w*.06,.45,.28),'stone',5)
 else:m.box((0,0,.10),(w,l,.20),'soil' if k in (0,1,2) else 'stone')
def cargo76(m,x,y,w,l,d,t='cutwood',damage=False,base=0):
 # Palletized closed crates; no internal cargo details.
 m.box((x,y,.27+base),(w,l,.20),'cutwood')
 if d==1:
  m.box((x,y,.62+base),(w*.86,l*.79,.50),t);return
 n=3 if d>=5 else 2
 for i in range(n):
  xx=x-w*.5+w*(i+.5)/n
  crate(m,(xx,y,.55+base),(w/n*.77,l*.77,.42),min(d,3))
  if d>=5 and i==0:m.box((xx,y-.4,.90+base),(w/n*.67,l*.6,.28),t)
 if damage:m.rock((x+w*.42,y-l*.42,.20+base),(.25,.25,.27),'stone',5)
def lane76(m,x,y,w,l,d,t='stone',road=False):
 m.box((x,y,.225),(w,l,.05),t)
 if road:
  if d>=2:
   for i in range(4 if d>=5 else 2):
    m.poly([(x-.055,y-l*.43+i*l*.86/(3 if d>=5 else 1),.257),(x+.055,y-l*.43+i*l*.86/(3 if d>=5 else 1),.257),(x+.055,y-l*.43+i*l*.86/(3 if d>=5 else 1)+.65,.257),(x-.055,y-l*.43+i*l*.86/(3 if d>=5 else 1)+.65,.257)],'copper')
  else:m.poly([(x-.055,y-l*.36,.257),(x+.055,y-l*.36,.257),(x+.055,y+l*.36,.257),(x-.055,y+l*.36,.257)],'copper')
def deck76(m,x,y,w,l,d,z=.35,t='cutwood'):
 m.box((x,y,z*.5),(w,l,z),t)
 if d>=2:
  for xx in [-w*.43,w*.43]:
   for yy in [-l*.43,l*.43]:m.box((x+xx,y+yy,z*.45),(.27,.27,z*.92),'bark')
 if d>=5:
  for i in range(6):
   yy=y-l*.45+i*l*.90/5;m.box((x,yy,z+.018),(w,.065,.036),'bark')
def dock_post76(m,x,y,h,d,t='bark'):
 m.box((x,y,h*.5),(.23,.23,h),t)
 if d>=2:m.box((x,y,h+.06),(.33,.33,.12),'cutwood')
def hoist76(m,x,y,h,L,d,frame,damage=False,t='cutwood',turn=0):
 # Small static exterior cargo derrick silhouette, no operation,
 # control, rigging specifications or actual lifting mechanism.
 q=Mesh(7617);q.box((0,0,.29),(1.20,1.15,.45),'stone')
 q.rod((0,0,.45),(0,0,h),.15,t,4 if d==1 else 6,1,1,0)
 if not frame:
  end=L*(.66 if damage else 1)
  q.rod((0,0,h-.15),(end,0,h+.11),.10,t,4,1,1,0)
  if d>=2:q.rod((0,0,h-1.35),(end*.45,0,h-.05),.085,t,4,1,1,0)
  if d>=5:q.rod((end,0,h+.11),(end,0,h-1.0),.022,'cord',4,1,1,0)
 c,s=math.cos(turn),math.sin(turn);q.v=[(a*c-b*s,a*s+b*c,z) for a,b,z in q.v];move(m,q,x,y)
def track76(m,x,y,w,l,d):
 # Static track visual cue only; no vehicle or network integration.
 n=8 if d>=5 else 4 if d>=2 else 2
 m.box((x,y,.23),(l,w+1.0,.05),'soil')
 for i in range(n):
  xx=x-l*.45+i*l*.90/max(1,n-1)
  m.box((xx,y,.28),(.23,w,.13),'cutwood')
 for yy in [-w*.31,w*.31]:m.box((x,y+yy,.37),(l,.09,.12),'tin')
def stock_door76(m,x,y,w,h,d):
 # Closed roll-up loading doors and shadowed loading lip.
 if d==1:
  m.poly([(x-w*.5,y,.24),(x+w*.5,y,.24),(x+w*.5,y,h),(x-w*.5,y,h)],'coal');return
 m.box((x,y,.24+h*.5),(w,.11,h),'tin')
 if d>=5:
  for i in range(3):m.box((x,y-.075,.24+h*(.24+i*.25)),(w*.92,.06,.065),'coal')
def angular_terminal76(m,x,y,w,l,h,d,frame,damage):
 # Far-future ground cargo terminal only: angular faceted roof shell with
 # broad sealed doors and opaque cargo blocks, no rocket or launch equipment.
 q=Mesh(760)
 if frame:
  posts(q,w,l,.22,h,min(d,3),3);move(m,q,x,y);return
 q.box((0,0,.22+h*.5),(w,l,h),'stone')
 z=.22+h;R=w*.22
 q.poly([(-w*.52,-l*.52,z),(-R,-l*.52,z+1.0),(-R,l*.52,z+1.0),(-w*.52,l*.52,z)],'tin')
 q.poly([(-R,-l*.52,z+1.0),(R,-l*.52,z+1.0),(R,l*(.12 if damage else .52),z+1.0),(-R,l*(.12 if damage else .52),z+1.0)],'copper')
 q.poly([(R,-l*.52,z+1.0),(w*.52,-l*.52,z),(w*.52,l*.52,z),(R,l*.52,z+1.0)],'tin')
 for yy in [-l*.5,l*.5]:
  q.poly([(-w*.5,yy,z),(-R,yy,z+1.0),(R,yy,z+1.0),(w*.5,yy,z)],'stone')
 if d>=2:
  for xx in [-w*.28,w*.28]:stock_door76(q,xx,-l*.51,w*.38,h*.75,min(d,3))
 else:stock_door76(q,0,-l*.51,w*.62,h*.7,1)
 move(m,q,x,y)
def dock_hall76(m,x,y,w,l,h,d,frame,damage,shape='gable',t='stone',roof='tin'):
 q=Mesh(174);hall(q,0,0,w,l,h,shape,t,roof,d,frame,damage,2);move(m,q,x,y)
 if not frame and d>=2:
  for xx in [-w*.29,0,w*.29]:stock_door76(m,x+xx,y-l*.51,w*.23,h*.70,min(d,3))
# Transfer terminals: visible exchange courtyards, through routes and distinct
# modes. All geometry is static exterior art; no operative vehicles, track
# systems, load machinery, pipelines, launches or other engineering details.
def base77(m,w,l,k,d):
 if k in (3,4):
  f=.48 if k==3 else .53
  m.box((0,-l*(1-f)*.5,.04),(w,l*f,.08),'water')
  m.box((0,l*f*.5,.13),(w,l*(1-f),.24),'soil' if k==3 else 'stone')
  if d>=2:
   for i in range(5 if d>=5 else 3):
    m.rock((-w*.44+w*.88*(i+.5)/(5 if d>=5 else 3),l*(f-.5),.13),(w*.07,.49,.27),'stone',5)
 else:m.box((0,0,.10),(w,l,.20),'soil' if k<3 else 'stone')
def path77(m,x,y,w,l,d,angle=0,t='soil',rut=False):
 q=Mesh(774)
 q.box((0,0,.222+.004*abs(math.sin(angle))),(w,l,.045),t)
 if rut:
  for xx in [-w*.23,w*.23]:q.poly([(xx-.08,-l*.44,.251),(xx+.08,-l*.44,.251),(xx+.08,l*.44,.251),(xx-.08,l*.44,.251)],'cutwood')
 c,s=math.cos(angle),math.sin(angle);q.v=[(a*c-b*s,a*s+b*c,z) for a,b,z in q.v];move(m,q,x,y)
def fence77(m,pts,d,frame,damage=False):
 # Open segmented exterior fence, light mid/far representations.
 for i,(a,b) in enumerate(zip(pts,pts[1:])):
  A=Vector((*a,.20));B=Vector((*b,.20))
  count=3 if d>=2 else 2
  for j in range(count):
   p=A.lerp(B,j/(count-1))
   if d==1:
    m.poly([(p.x-.07,p.y,.2),(p.x+.07,p.y,.2),(p.x+.07,p.y,1.04),(p.x-.07,p.y,1.04)],'bark')
    m.poly([(p.x,p.y-.07,.2),(p.x,p.y+.07,.2),(p.x,p.y+.07,1.04),(p.x,p.y-.07,1.04)],'bark')
   else:m.box((p.x,p.y,.62),(.15,.15,.85),'bark')
  if frame or damage and i==1:continue
  if d==1:m.poly([tuple(A+Vector((0,0,.34))),tuple(B+Vector((0,0,.34))),tuple(B+Vector((0,0,.46))),tuple(A+Vector((0,0,.46)))],'cutwood')
  else:
   for zz in [.29,.64]:m.rod(A+Vector((0,0,zz)),B+Vector((0,0,zz)),.06,'bark',4,1,1,0)
def passage77(m,x,y,w,l,h,d,frame,damage,roof='tile',t='cutwood',angle=0):
 # Open-sided exchange passage canopy; shape stays visually thin at distance.
 q=Mesh(7732)
 canopy(q,0,0,w,l,h,d,frame,damage,roof,True)
 if not frame and d>=2:
  for xx in [-w*.40,w*.40]:
   q.box((xx,0,.20),(w*.12,l*.86,.13),t)
 c,s=math.cos(angle),math.sin(angle);q.v=[(a*c-b*s,a*s+b*c,z) for a,b,z in q.v];move(m,q,x,y)
def dockroof77(m,x,y,w,l,h,d,frame,damage):
 # Wide roofed transfer shelter over island platform; no actual track design.
 q=Mesh(776);canopy(q,0,0,w,l,h,min(d,3),frame,damage,'tin',True);move(m,q,x,y,.46)
def raised_cargo77(m,x,y,w,l,d,base=0,damage=False):
 cargo76(m,x,y,w,l,d,damage=damage,base=base)
def corner_terminal77(m,x,y,w,l,h,d,frame,damage):
 # Angular end terminal for speculative ground cargo exchange. Opaque exterior.
 q=Mesh(770)
 if frame:
  posts(q,w,l,.20,h,min(d,3),3);move(m,q,x,y);return
 q.box((0,0,.20+h*.5),(w,l,h),'stone')
 z=.20+h
 pts=[(-w*.52,-l*.41),(-w*.31,-l*.52),(w*.31,-l*.52),(w*.52,-l*.41),(w*.52,l*.41),(w*.31,l*.52),(-w*.31,l*.52),(-w*.52,l*.41)]
 for i,(a,b) in enumerate(pts):
  c,e=pts[(i+1)%len(pts)]
  if damage and i==1:continue
  q.poly([(a,b,z),(c,e,z),(c*.68,e*.68,z+.88),(a*.68,b*.68,z+.88)],'tin')
 q.poly([(a*.68,b*.68,z+.90) for a,b in pts],'copper')
 if d>=2:
  for xx in [-w*.29,w*.29]:stock_door76(q,xx,-l*.51,w*.33,h*.72,min(d,3))
 else:stock_door76(q,0,-l*.51,w*.59,h*.70,1)
 move(m,q,x,y)
def track77(m,x,y,w,l,d):
 if d>=2:track76(m,x,y,w,l,d);return
 m.poly([(x-l*.5,y-(w+1)*.5,.225),(x+l*.5,y-(w+1)*.5,.225),(x+l*.5,y+(w+1)*.5,.225),(x-l*.5,y+(w+1)*.5,.225)],'soil')
 for xx in [x-l*.34,x+l*.34]:m.poly([(xx-.11,y-w*.5,.28),(xx+.11,y-w*.5,.28),(xx+.11,y+w*.5,.28),(xx-.11,y+w*.5,.28)],'cutwood')
 for yy in [-w*.31,w*.31]:m.box((x,y+yy,.36),(l,.09,.12),'tin')
# Maintenance workshops: closed exterior building shells and decorative spare
# part props. No functioning vehicle, lifting, pipeline, aircraft or orbital
# maintenance systems or technical procedures.
def base78(m,w,l,k,d):
 if k in (3,4):
  f=.46 if k==3 else .49
  m.box((0,-l*(1-f)*.5,.04),(w,l*f,.08),'water')
  m.box((0,l*f*.5,.13),(w,l*(1-f),.24),'soil' if k==3 else 'stone')
  if d>=2:
   for i in range(5 if d>=5 else 3):m.rock((-w*.43+w*.86*(i+.5)/(5 if d>=5 else 3),l*(f-.5),.15),(w*.06,.46,.27),'stone',5)
 else:m.box((0,0,.10),(w,l,.20),'soil' if k<3 else 'stone')
def workbench78(m,x,y,w,l,d,z=.20,t='cutwood',damage=False):
 # Small exposed workbench and inert generic wood/stone spares.
 m.box((x,y,z+.65),(w,l,.18),t)
 for xx in [-w*.40,w*.40]:
  if d>=2:
   for yy in [-l*.38,l*.38]:m.box((x+xx,y+yy,z+.31),(.15,.15,.62),'bark')
  else:m.poly([(x+xx,y-l*.38,z),(x+xx,y+l*.38,z),(x+xx,y+l*.38,z+.6),(x+xx,y-l*.38,z+.6)],'bark')
 if d>=2:
  for i in range(3 if d>=5 else 2):
   xx=x-w*.34+i*w*.68/(2 if d>=5 else 1)
   m.box((xx,y,z+.81),(.28,.19,.16),'stone' if i%2==0 else 'iron',yaw=.12*i)
 if damage:m.box((x+w*.34,y-.2,z+.13),(.32,.22,.25),'cutwood',yaw=.35)
def wheel78(m,x,y,r,d,t='cutwood',axis=0,z=.20,tire=False):
 # Decorative wheel-like spare on rack. No functional vehicle hardware.
 q=Mesh(783);n=10 if d>=5 else 8 if d>=2 else 5
 rr=r*.72;zz=z+r
 ring=lambda R,yy:[(R*math.cos(i*TAU/n),yy,zz+R*math.sin(i*TAU/n)) for i in range(n)]
 outer=ring(r,0);inner=ring(rr,0)
 for i in range(n):
  j=(i+1)%n;q.poly([outer[i],outer[j],inner[j],inner[i]],'coal' if tire else t)
 if d>=2:
  outer2=ring(r,.12);inner2=ring(rr,.12)
  for i in range(n):
   j=(i+1)%n;q.poly([outer[i],outer[j],outer2[j],outer2[i]],'coal' if tire else t)
   q.poly([inner[i],inner[j],inner2[j],inner2[i]],'coal' if tire else t)
   q.poly([outer2[i],outer2[j],inner2[j],inner2[i]],'coal' if tire else t)
  if not tire:
   for i in range(5 if d>=5 else 3):
    a=i*TAU/(5 if d>=5 else 3)
    q.rod((0,.05,zz),(rr*.94*math.cos(a),.05,zz+rr*.94*math.sin(a)),.055,t,4,1,1,0)
  else:q.rod((0,-.035,zz),(0,.13,zz),rr*.82,'tin',6,1,1,0)
 c,s=math.cos(axis),math.sin(axis);q.v=[(a*c-b*s,a*s+b*c,zz) for a,b,zz in q.v];move(m,q,x,y)
def plankrack78(m,x,y,w,L,d,z=.2,axis=0):
 # Spare board pile atop stable exterior rack.
 q=Mesh(7841)
 q.box((0,0,z+.12),(w,L,.22),'stone')
 if d==1:q.box((0,0,z+.43),(w*.86,L*.91,.40),'cutwood')
 else:
  for j in range(2):
   for i in range(4 if d>=5 else 3):
    n=4 if d>=5 else 3;xx=-w*.42+w*.84*(i+.5)/n
    q.box((xx,0,z+.34+j*.17),(w*.78/n,L*.96,.14),'cutwood')
 c,s=math.cos(axis),math.sin(axis);q.v=[(a*c-b*s,a*s+b*c,zz) for a,b,zz in q.v];move(m,q,x,y)
def slip78(m,x,y,w,l,d,z=.25,material='cutwood',angle=0):
 # Sloping exterior maintenance landing visual, not an engineered slipway.
 q=Mesh(7819);z1=z+.82;z0=.12
 P=[(-w*.5,-l*.5,z0),(w*.5,-l*.5,z0),(w*.5,l*.5,z1),(-w*.5,l*.5,z1)]
 q.poly(P,material)
 q.poly([(-w*.5,-l*.5,.08),(-w*.5,l*.5,.08),P[3],P[0]],'stone')
 q.poly([(w*.5,-l*.5,.08),(w*.5,l*.5,.08),P[2],P[1]],'stone')
 if d>=2:
  for i in range(5 if d>=5 else 3):
   f=(i+.4)/(5 if d>=5 else 3);yy=-l*.5+l*f;zz=z0+(z1-z0)*f+.035
   q.box((0,yy,zz),(w*.96,.13,.07),'bark')
 c,s=math.cos(angle),math.sin(angle);q.v=[(a*c-b*s,a*s+b*c,zz) for a,b,zz in q.v];move(m,q,x,y)
def bayhouse78(m,x,y,w,l,h,d,frame,damage,shape='gable',t='stone',roof='tin'):
 # Closed industrial workshop front with broad repair bay doors; no visible
 # interiors or operational maintenance equipment.
 q=Mesh(7861);hall(q,0,0,w,l,h,shape,t,roof,d,frame,damage,2)
 if not frame:
  if d>=2:
   for xx in [-w*.30,0,w*.30]:stock_door76(q,xx,-l*.52,w*.25,h*.70,min(d,3))
  else:stock_door76(q,0,-l*.52,w*.53,h*.67,1)
 move(m,q,x,y)
def angled_garage78(m,x,y,w,l,h,d,frame,damage,angle,t='stone',roof='tin'):
 q=Mesh(7871);bayhouse78(q,0,0,w,l,h,d,frame,damage,'gable',t,roof)
 c,s=math.cos(angle),math.sin(angle);q.v=[(a*c-b*s,a*s+b*c,z) for a,b,z in q.v];move(m,q,x,y)
# Freight storage hubs: architecture and closed cargo visual props only.
def cargo_stack79(m,x,y,w,l,h,d,damage=False,t='cutwood'):
 m.box((x,y,.30),(w,l,.20),'cutwood')
 if d==1:m.box((x,y,.40+h*.5),(w*.90,l*.90,h),t);return
 N=3 if d>=5 else 2
 for i in range(N):
  xx=x-w*.46+w*.92*(i+.5)/N
  crate(m,(xx,y,.40+h*.30),(w*.84/N,l*.86,h*.58),min(d,3))
  if not damage or i!=0:crate(m,(xx,y+.05,.42+h*.79),(w*.77/N,l*.75,h*.37),min(d,3))
def quay79(m,x,y,w,l,d,z=.60):
 deck76(m,x,y,w,l,d,z,'cutwood')
 if d>=2:
  for xx in [-w*.43,w*.43]:dock_post76(m,x+xx,y-l*.44,z+.63,min(d,3))
def crate_hall79(m,x,y,w,l,h,d,frame,damage,shape='gable',t='stone',roof='tin'):
 q=Mesh(790);hall(q,0,0,w,l,h,shape,t,roof,d,frame,damage,2)
 if not frame:
  if d>=2:
   for xx in [-w*.30,0,w*.30]:stock_door76(q,xx,-l*.52,w*.22,h*.65,min(d,3))
  else:stock_door76(q,0,-l*.51,w*.58,h*.65,1)
 move(m,q,x,y)
# Dispatch offices and sheltered transport waypoints. Exterior-only visual
# architecture, inert signboards and waiting spaces; no functioning systems.
def notice80(m,x,y,w,h,d,t='cutwood',z=.2):
 for xx in [-w*.44,w*.44]:m.box((x+xx,y,z+h*.50),(.10,.14,h),t)
 m.box((x,y,z+h*.79),(w,.12,h*.38),t)
 if d>=2:
  m.box((x,y-.07,z+h*.79),(w*.80,.035,h*.28),'stone')
  if d>=5:
   for j in range(3):m.poly([(x-w*.33,y-.092,z+h*(.70+.08*j)),(x+w*.33,y-.092,z+h*(.70+.08*j)),(x+w*.33,y-.092,z+h*(.71+.08*j)),(x-w*.33,y-.092,z+h*(.71+.08*j))],'dark')
def office80(m,x,y,w,l,h,d,frame,damage,t='stone',roof='tin',style='tower'):
 # Opaque two-story office with upper wraparound glazing represented by
 # colored facade surfaces, no interiors or operating communications systems.
 if frame:
  q=Mesh(8080);posts(q,w,l,.23,h,min(d,3),3);move(m,q,x,y);return
 z=.24
 m.box((x,y,z+h*.50),(w,l,h),t)
 if style=='tower':
  m.box((x,y,z+h+.36),(w*1.12,l*1.12,.72),'tin')
  m.box((x,y,z+h+.82),(w*1.16,l*1.16,.20),roof)
  if d>=2:
   for xx in [-w*.32,0,w*.32]:m.box((x+xx,y-l*.57,z+h+.35),(w*.26,.04,.46),'dark')
   for yy in [-l*.29,l*.29]:m.box((x+w*.57,y+yy,z+h+.35),(.04,l*.43,.46),'dark')
  else:m.poly([(x-w*.48,y-l*.565,z+h+.1),(x+w*.48,y-l*.565,z+h+.1),(x+w*.48,y-l*.565,z+h+.6),(x-w*.48,y-l*.565,z+h+.6)],'dark')
 elif style=='terrace':
  m.box((x-w*.12,y+.3,z+h+.42),(w*.72,l*.73,.84),t)
  m.box((x-w*.12,y+.3,z+h+.92),(w*(.54 if damage else .76),l*.78,.16),roof)
  m.box((x+w*.29,y,z+h+.10),(w*.31,l*1.05,.20),roof)
 else:
  m.box((x,y,z+h+.10),(w*1.05,l*1.05,.20),roof)
 if not damage:
  m.poly([(x-w*.38,y-l*.505,z+h*.62),(x+w*.38,y-l*.505,z+h*.62),(x+w*.38,y-l*.505,z+h*.83),(x-w*.38,y-l*.505,z+h*.83)],'dark')
 if d>=2:
  door(m,x,y-l*.51,w*.24,h*.48,min(d,3),'cutwood',z)
  if d>=5:
   for xx in [-w*.30,-w*.10,w*.10,w*.30]:m.box((x+xx,y-l*.508,z+h*.725),(.055,.05,h*.22),'tin')
 if damage:m.box((x+w*.35,y-l*.46,z+.17),(.45,.55,.3),'stone',yaw=.28)
def waiting80(m,x,y,w,l,d,damage=False,t='cutwood'):
 m.box((x,y,.26),(w,l,.1),'stone' if t=='tin' else 'cutwood')
 m.box((x,y+.15,.63),(w*.84,.44,.14),t)
 if d>=2:
  for xx in [-w*.37,w*.37]:m.box((x+xx,y+.15,.44),(.12,.33,.34),'bark' if t=='cutwood' else 'tin')
  m.box((x,y+.36,.89),(w*(.68 if damage else .84),.09,.25),t)
# Care shelter exterior scenery. No modeled patients, treatments, medication,
# medical engineering, diagnosis, or clinical interior.
def garden81(m,x,y,w,l,d,damage=False):
 m.box((x,y,.26),(w,l,.12),'stone')
 m.box((x,y,.35),(w*.91,l*.84,.08),'soil')
 if d==1:
  m.poly([(x-w*.37,y-l*.3,.41),(x+w*.37,y-l*.3,.41),(x+w*.37,y+l*.3,.41),(x-w*.37,y+l*.3,.41)],'moss');return
 for i in range(5 if d>=5 else 3):
  n=5 if d>=5 else 3;xx=x-w*.44+w*.88*(i+.5)/n
  if damage and i==1:continue
  m.rock((xx,y,.45),(w*.58/n,l*.57,.31),'reed' if i%2 else 'moss',5 if d>=5 else 4)
def walkway81(m,x,y,w,l,d):
 m.box((x,y,.225),(w,l,.05),'stone')
 if d>=5:
  for i in range(4):m.poly([(x-w*.49,y-l*.4+i*l*.25,.254),(x+w*.49,y-l*.4+i*l*.25,.254),(x+w*.49,y-l*.4+i*l*.25+.04,.254),(x-w*.49,y-l*.4+i*l*.25+.04,.254)],'coal')
def ramp81(m,x,y,w,l,d):
 # Low masonry frontage access visual; no engineering specifications.
 z=.24;A=(x-w/2,y-l/2,.21);B=(x+w/2,y-l/2,.21);C=(x+w/2,y+l/2,z+.25);D=(x-w/2,y+l/2,z+.25)
 m.poly([A,B,C,D],'stone')
 m.poly([A,D,(D[0],D[1],.20)],'stone')
 m.poly([B,C,(C[0],C[1],.20)],'stone')
 if d>=2:
  for xx in [-w*.47,w*.47]:
   m.rod((x+xx,y-l*.44,.69),(x+xx,y+l*.44,.94),.04,'cutwood',4,1,1,0)
   if d>=5:
    for yy in [-l*.38,l*.38]:m.box((x+xx,y+yy,.49),(.075,.075,.58),'cutwood')
def plaque81(m,x,y,z,w,d):
 m.poly([(x-w*.5,y,z-.16),(x+w*.5,y,z-.16),(x+w*.5,y,z+.16),(x-w*.5,y,z+.16)],'reed')
 if d>=2:m.poly([(x-w*.40,y-.006,z-.10),(x+w*.40,y-.006,z-.10),(x+w*.40,y-.006,z+.10),(x-w*.40,y-.006,z+.10)],'copper')
def shelter81(m,x,y,w,l,h,d,frame,damage,shape='gable',wall='copper',roof='tile'):
 q=Mesh(8181);hall(q,0,0,w,l,h,shape,wall,roof,d,frame,damage,3)
 if not frame:
  plaque81(q,0,-l*.51,h*.83,w*.36,d)
  if d>=2:
   for xx in [-w*.40,w*.40]:q.box((xx,-l*.515,.54),(.5,.14,.65),'stone')
 move(m,q,x,y)
# Healthcare treatment clinic exterior art only. Visual architectural shells,
# no patients, procedures, medical equipment or operational medical systems.
def clinic82(m,x,y,w,l,h,d,frame,damage,t='copper',roof='tin',roofstyle='flat',floors=1):
 q=Mesh(8282)
 if frame:posts(q,w,l,.24,h,min(d,3),3);move(m,q,x,y);return
 q.box((0,0,.24+h*.5),(w,l,h),t)
 z=h+.24
 if roofstyle=='hip':hipped(q,0,0,w+.3,l+.3,z,l*.22,roof,min(d,3),damage)
 elif roofstyle=='gable':
  roof_gable(q,w+.35,l+.35,z,l*.23,min(d,3),damage,roof);gable_ends(q,w,l,z,l*.23,t)
 elif roofstyle=='barrel':
  N=8 if d>=5 else 4 if d>=2 else 3
  for i in range(N):
   a,b=PI*i/N,PI*(i+1)/N
   if damage and i==2:continue
   q.poly([(-w*.52,l*.52*math.cos(a),z+l*.20*math.sin(a)),(w*.52,l*.52*math.cos(a),z+l*.20*math.sin(a)),(w*.52,l*.52*math.cos(b),z+l*.20*math.sin(b)),(-w*.52,l*.52*math.cos(b),z+l*.20*math.sin(b))],roof)
  for xx in [-w*.5,w*.5]:q.poly([(xx,l*.5*math.cos(i*PI/N),z+l*.20*math.sin(i*PI/N)) for i in range(N+1)],t)
 else:q.box(((-w*.13 if damage else 0),0,z+.09),(w*(.73 if damage else 1.06),l*1.05,.18),roof)
 # Opaque painted windows and contrasting plinth. No interiors.
 for floor in range(floors):
  zz=.24+h*(floor+.57)/floors
  q.poly([(-w*.42,-l*.504,zz-.35),(w*.42,-l*.504,zz-.35),(w*.42,-l*.504,zz+.35),(-w*.42,-l*.504,zz+.35)],'coal')
  if d>=2:
   for j in range(5 if d>=5 else 3):
    N=5 if d>=5 else 3;xx=-w*.42+w*.84*(j+.5)/N
    q.box((xx,-l*.509,zz),(.065,.055,.86),'copper')
   q.poly([(w*.504,-l*.37,zz-.35),(w*.504,l*.37,zz-.35),(w*.504,l*.37,zz+.35),(w*.504,-l*.37,zz+.35)],'coal')
   if d>=5:
    for yy in [-l*.25,0,l*.25]:q.box((w*.508,yy,zz),(.055,.075,.86),'copper')
 if d>=2:
  door(q,0,-l*.514,w*.18,min(2.15,h*.55),min(d,3),'cutwood',.24)
  if d>=5:
   for xx in [-w*.46,w*.46]:q.box((xx,-l*.51,h*.48+.24),(.14,.10,h*.96),'stone')
 plaque81(q,0,-l*.518,.24+h*.83,w*.36,d)
 if damage:q.box((w*.36,-l*.42,.36),(.48,.62,.28),'stone',yaw=.18)
 move(m,q,x,y)
def arcade82(m,x,y,w,l,d,damage,frame=False):
 # Compact entrance canopy with masonry piers and broad shade.
 n=4 if d>=5 else 3 if d>=2 else 2
 m.box((x,y,.26),(w,l,.10),'stone')
 if not frame:m.box((x-(w*.11 if damage else 0),y,2.55),(w*(.78 if damage else 1.0),l,.18),'tin')
 for i in range(n):
  xx=x-w*.44+w*.88*i/(n-1)
  m.box((xx,y-l*.40,1.39),(.17,.17,2.30),'stone')
# Specialist healthcare architecture. Exterior visual models, not medical or
# clinical layouts, procedures, machinery or treatments.
def block83(m,x,y,w,l,h,d,frame,damage,t='copper',roof='tin',floors=2,style='flat',turn=0):
 q=Mesh(8383)
 clinic82(q,0,0,w,l,h,d,frame,damage,t,roof,style,floors)
 if not frame:
  # Setbacks contrasted with vertical face banding, exterior only.
  if d>=2:
   for floor in range(floors):
    zz=.24+h*(floor+.57)/floors
    q.box((0,-l*.512,zz-.40),(w*.94,.13,.11),'stone')
   if d>=5:
    for xx in [-w*.45,w*.45]:q.box((xx,-l*.516,h*.5+.24),(.15,.12,h),'tin')
 if turn:
  c,s=math.cos(turn),math.sin(turn);q.v=[(a*c-b*s,a*s+b*c,z) for a,b,z in q.v]
 move(m,q,x,y)
def pavilion83(m,x,y,w,l,h,d,frame,damage,roof='tile',t='copper'):
 q=Mesh(8334);hall(q,0,0,w,l,h,'monitor',t,roof,d,frame,damage,3)
 if not frame:plaque81(q,0,-l*.518,h*.83,w*.35,d)
 move(m,q,x,y)
def terrace83(m,x,y,w,l,d,damage=False):
 # Static ornamental terrace with a shallow contrasting retaining edge.
 m.box((x,y,.27),(w,l,.14),'stone')
 m.box((x,y,.37),(w*.96,l*.93,.07),'copper')
 if d>=2:
  for xx in [-w*.41,w*.41]:m.box((x+xx,y-l*.40,.52),(.5,.5,.33),'stone')
 if d>=5:
  for j in range(3):m.poly([(x-w*.45,y-l*.32+j*l*.25,.410),(x+w*.45,y-l*.32+j*l*.25,.410),(x+w*.45,y-l*.32+j*l*.25+.06,.410),(x-w*.45,y-l*.32+j*l*.25+.06,.410)],'stone')
# Diagnostic laboratory exterior art. No clinical procedures, instrumentation,
# medical equipment, biosafety engineering, organisms or interior models.
def lab84(m,x,y,w,l,h,d,frame,damage,t='copper',roof='tin',kind='flat'):
 # Restricted-looking opaque exterior with narrow repetitive facade bands,
 # decorative upper bays, no technical laboratory layout or internals.
 q=Mesh(8484)
 if frame:posts(q,w,l,.24,h,min(d,3),3);move(m,q,x,y);return
 q.box((0,0,.24+h*.5),(w,l,h),t)
 z=h+.24
 if kind=='shed':
  q.poly([(-w*.52,-l*.52,z),(w*.52,-l*.52,z),(w*.52,l*.52,z+1.0),(-w*.52,l*.52,z+1.0)],roof)
  q.poly([(-w*.5,l*.5,z),(w*.5,l*.5,z),(w*.5,l*.5,z+1.0),(-w*.5,l*.5,z+1.0)],t)
  for xx in [-w*.5,w*.5]:q.poly([(xx,-l*.5,z),(xx,l*.5,z),(xx,l*.5,z+1.0)],t)
 elif kind=='hip':hipped(q,0,0,w+.34,l+.34,z,l*.21,roof,min(d,3),damage)
 elif kind=='gable':
  roof_gable(q,w+.34,l+.34,z,l*.22,min(d,3),damage,roof);gable_ends(q,w,l,z,l*.22,t)
 elif kind=='monitor':
  q.box((0,0,z+.09),(w*1.06,l*1.05,.18),roof)
  q.box((w*.02,0,z+.55),(w*.78,l*.37,.87),t)
  q.box((w*.02,0,z+1.05),(w*(.56 if damage else .82),l*.42,.16),roof)
  q.poly([(-w*.33,-l*.19,z+.36),(w*.37,-l*.19,z+.36),(w*.37,-l*.19,z+.72),(-w*.33,-l*.19,z+.72)],'coal')
 else:q.box(((-w*.13 if damage else 0),0,z+.10),(w*(.72 if damage else 1.04),l*1.04,.20),roof)
 # Upper window ribbon & lower pale plinth material, visual exterior.
 q.poly([(-w*.44,-l*.505,z-.90),(w*.44,-l*.505,z-.90),(w*.44,-l*.505,z-.48),(-w*.44,-l*.505,z-.48)],'coal')
 q.poly([(w*.505,-l*.42,z-.90),(w*.505,l*.42,z-.90),(w*.505,l*.42,z-.48),(w*.505,-l*.42,z-.48)],'coal')
 if h>4:
  q.poly([(-w*.44,-l*.505,z*.50-.27),(w*.44,-l*.505,z*.50-.27),(w*.44,-l*.505,z*.50+.16),(-w*.44,-l*.505,z*.50+.16)],'coal')
 if d>=2:
  door(q,0,-l*.514,w*.17,min(2.05,h*.65),min(d,3),'cutwood',.24)
  q.box((0,-l*.513,.44),(w*.97,.08,.35),'stone')
  for i in range(6 if d>=5 else 3):
   n=6 if d>=5 else 3;xx=-w*.42+w*.84*(i+.5)/n
   q.box((xx,-l*.512,z-.69),(.07,.065,.52),'copper')
  if d>=5:
   for yy in [-l*.28,0,l*.28]:q.box((w*.512,yy,z-.69),(.065,.07,.52),'copper')
 plaque81(q,0,-l*.519,max(2.3,h*.58),w*.30,d)
 if damage:q.box((w*.37,-l*.42,.38),(.55,.61,.30),'stone',yaw=.25)
 move(m,q,x,y)
def courtyard84(m,x,y,w,l,d):
 m.box((x,y,.233),(w,l,.065),'stone')
 if d>=2:
  for xx in [-w*.4,w*.4]:m.box((x+xx,y-l*.39,.43),(.32,.32,.36),'stone')
 if d>=5:
  for j in range(3):m.poly([(x-w*.48,y-l*.31+j*l*.27,.271),(x+w*.48,y-l*.31+j*l*.27,.271),(x+w*.48,y-l*.31+j*l*.27+.06,.271),(x-w*.48,y-l*.31+j*l*.27+.06,.271)],'copper')
# Medical supply facility exteriors. Closed generic containers and storage
# architecture only; no medicine production, processes or biological materials.
def supply85(m,x,y,w,l,h,d,frame,damage,kind='flat',wall='copper',roof='tin'):
 q=Mesh(8505);lab84(q,0,0,w,l,h,d,frame,damage,wall,roof,kind)
 if not frame:
  if d>=2:
   for xx in [-w*.30,w*.30]:stock_door76(q,xx,-l*.522,w*.23,h*.52,min(d,3))
  else:stock_door76(q,0,-l*.523,w*.55,h*.52,1)
 move(m,q,x,y)
def closed_supply85(m,x,y,w,l,d,damage=False):
 # Decorative closed generic crates, deliberately no medicine contents.
 m.box((x,y,.26),(w,l,.12),'cutwood')
 if d==1:m.box((x,y,.66),(w*.85,l*.85,.65),'copper');return
 n=3 if d>=5 else 2
 for i in range(n):
  xx=x-w*.45+w*.90*(i+.5)/n
  m.box((xx,y,.58),(w*.82/n,l*.75,.50),'copper')
  if d>=2:m.box((xx,y-l*.385,.67),(w*.57/n,.045,.10),'reed')
  if d>=5 and not(damage and i==0):
   m.box((xx,y+.04,1.01),(w*.70/n,l*.64,.35),'copper')
   m.box((xx,y-l*.283,1.04),(w*.48/n,.05,.10),'reed')
def loading85(m,x,y,w,l,d,damage,frame):
 # Covered external loading pier. No equipment, operational layout or contents.
 m.box((x,y,.28),(w,l,.16),'stone')
 if not frame:m.box((x-w*(.12 if damage else 0),y,2.88),(w*(.75 if damage else 1.0),l,.16),'tin')
 n=4 if d>=5 else 3 if d>=2 else 2
 for i in range(n):
  xx=x-w*.44+w*.88*i/(n-1)
  m.box((xx,y-l*.39,1.58),(.15,.15,2.42),'tin')
# Teaching shelters: exterior scenery and decorative classroom/craft props,
# no instructional content, functioning machinery or modeled interiors.
def board86(m,x,y,w,h,d,t='cutwood'):
 for xx in [-w*.44,w*.44]:m.box((x+xx,y,h*.5+.24),(.13,.16,h),t)
 m.box((x,y,h*.76+.24),(w,.13,h*.46),t)
 m.poly([(x-w*.44,y-.071,h*.56+.24),(x+w*.44,y-.071,h*.56+.24),(x+w*.44,y-.071,h*.93+.24),(x-w*.44,y-.071,h*.93+.24)],'coal')
 if d>=5:
  # Simple abstract faint strokes, no text/instruction.
  for j in range(3):m.poly([(x-w*.31,y-.075,h*(.65+j*.11)+.24),(x+w*.31,y-.075,h*(.65+j*.11)+.24),(x+w*.31,y-.075,h*(.66+j*.11)+.24),(x-w*.31,y-.075,h*(.66+j*.11)+.24)],'copper')
def bench86(m,x,y,w,d,t='cutwood'):
 m.box((x,y,.63),(w,.62,.14),t)
 if d>=2:
  for xx in [-w*.42,w*.42]:m.box((x+xx,y,.40),(.15,.45,.34),'bark')
def classroom86(m,x,y,w,l,d,damage=False):
 if d==1:
  for yy in [-l*.30,l*.19]:m.box((x,y+yy,.43),(w*.75,.50,.40),'cutwood')
 else:
  for yy in [-l*.32,0,l*.32]:
   if not damage or yy!=0:bench86(m,x,y+yy,w*.80,min(d,3))
def stone_sample86(m,x,y,d):
 for i in range(3 if d>=5 else 2 if d>=2 else 1):
  xx=x+i*.90;m.box((xx,y,.42),(.72,.72,.43),'stone',yaw=.09*i)
  if d>=5:m.box((xx,y,.76),(.57,.61,.28),'stone',yaw=.07*i)
# Apprenticeship workshop exterior artwork. Inert craft samples, tables and
# boards, no functional tools, mechanisms or technical procedures.
def workyard87(m,x,y,w,l,d,damage=False):
 if d==1:m.box((x,y,.47),(w*.65,.8,.43),'cutwood')
 else:
  for xx in [-w*.25,w*.25]:
   workbench78(m,x+xx,y,w*.39,1.1,min(d,3),damage=damage)
def learning87(m,x,y,w,l,h,d,frame,damage,t='stone',roof='tile',kind='gable'):
 q=Mesh(8787);hall(q,0,0,w,l,h,kind,t,roof,d,frame,damage,3)
 if not frame:
  plaque81(q,0,-l*.518,h*.84,w*.32,d)
  if d>=5:
   for xx in [-w*.40,w*.40]:q.box((xx,-l*.51,.58),(.12,.12,.72),'bark')
 move(m,q,x,y)
# Learning halls: educational institutional exterior silhouettes across
# architectural periods. No operational machinery, interiors, or lesson content.
def portico88(m,x,y,w,l,d,frame,damage=False,t='stone',roof='tile'):
 # Exterior entrance portico with slender columns, simple broad gabled roof.
 q=Mesh(8888)
 q.box((0,0,.28),(w,l,.16),t)
 n=4 if d>=5 else 3 if d>=2 else 2
 for i in range(n):
  xx=-w*.43+w*.86*i/(n-1)
  q.box((xx,-l*.39,1.50),(.22,.22,2.50),t)
  if d>=5:q.box((xx,-l*.39,.36),(.37,.37,.17),t)
 if not frame:
  roof_gable(q,w+.20,l+.24,2.83,.55,min(d,3),damage,roof)
  gable_ends(q,w,l,2.83,.55,t)
 move(m,q,x,y)
def lecture88(m,x,y,w,l,h,d,frame,damage,t='stone',roof='tin',kind='gable'):
 q=Mesh(881);clinic82(q,0,0,w,l,h,d,frame,damage,t,roof,kind,2 if h>=4.7 else 1)
 if not frame:
  if d>=2:
   q.box((0,-l*.51,h*.50),(w*.95,.14,.18),'stone')
   if d>=5:
    for xx in [-w*.34,0,w*.34]:q.box((xx,-l*.515,h*.52),(.13,.10,h*.95),'stone')
 move(m,q,x,y)
# Technical schools. Exterior campuses only, decorative training objects
# without functional equipment, dangerous instruction, or interiors.
def school89(m,x,y,w,l,h,d,frame,damage,roof='tile',t='copper',kind='hip',turn=0):
 q=Mesh(8989);block83(q,0,0,w,l,h,d,frame,damage,t,roof,2 if h>=4.5 else 1,kind)
 if not frame and d>=2:
  q.box((0,-l*.516,.49),(w*.94,.12,.43),'stone')
  if d>=5:
   for xx in [-w*.40,-w*.13,w*.13,w*.40]:q.box((xx,-l*.515,h*.50),(.12,.10,h*.92),'stone')
  plaque81(q,0,-l*.523,h*.80,w*.35,d)
 c,s=math.cos(turn),math.sin(turn);q.v=[(a*c-b*s,a*s+b*c,z) for a,b,z in q.v]
 move(m,q,x,y)
def linked89(m,x,y,w,l,h,d,frame,damage):
 # Small covered exterior connector shell, not an explorable corridor.
 if d==1 and not frame:
  m.box((x,y,.24+h*.5),(w,l,h),'stone');return
 q=Mesh(8981);hall(q,0,0,w,l,h,'flat','stone','tin',min(d,3),frame,damage,1);move(m,q,x,y)
# Knowledge archives: exterior archival/library architecture, no modeled
# interiors, records, server systems or instructional/technical contents.
def archive90(m,x,y,w,l,h,d,frame,damage,t='stone',roof='tile',kind='hip'):
 # Monumental opaque storage facade: narrower upper windows, thick cornice,
 # and distinctive pale pilasters. Roof shapes vary by archive archetype.
 q=Mesh(9090)
 if frame:posts(q,w,l,.24,h,min(d,3),3);move(m,q,x,y);return
 q.box((0,0,.24+h*.5),(w,l,h),t)
 z=.24+h
 if kind=='hip':hipped(q,0,0,w+.40,l+.40,z,l*.22,roof,min(d,3),damage)
 elif kind=='gable':
  roof_gable(q,w+.4,l+.4,z,l*.24,min(d,3),damage,roof);gable_ends(q,w,l,z,l*.24,t)
 elif kind=='step':
  q.box((0,0,z+.09),(w*1.08,l*1.07,.18),roof)
  q.box((-.10,.15,z+.67),(w*.73,l*.68,1.15),t)
  q.box((-.10,.15,z+1.29),(w*(.51 if damage else .77),l*.71,.15),roof)
 elif kind=='barrel':
  N=8 if d>=5 else 5 if d>=2 else 3
  for i in range(N):
   a,b=PI*i/N,PI*(i+1)/N
   if damage and i==1:continue
   q.poly([(-w*.52,l*.52*math.cos(a),z+l*.19*math.sin(a)),(w*.52,l*.52*math.cos(a),z+l*.19*math.sin(a)),(w*.52,l*.52*math.cos(b),z+l*.19*math.sin(b)),(-w*.52,l*.52*math.cos(b),z+l*.19*math.sin(b))],roof)
  for xx in [-w*.5,w*.5]:q.poly([(xx,l*.5*math.cos(i*PI/N),z+l*.19*math.sin(i*PI/N)) for i in range(N+1)],t)
 else:q.box(((-w*.13 if damage else 0),0,z+.13),(w*(.74 if damage else 1.06),l*1.06,.26),roof)
 if d>=2:
  q.box((0,-l*.51,z-.38),(w*.97,.13,.20),'copper')
  q.box((0,-l*.51,.55),(w*.97,.15,.48),'stone')
  N=5 if d>=5 else 3
  for i in range(N):
   xx=-w*.40+w*.8*(i+.5)/N
   q.poly([(xx-.22,-l*.516,z-h*.49),(xx+.22,-l*.516,z-h*.49),(xx+.22,-l*.516,z-h*.15),(xx-.22,-l*.516,z-h*.15)],'coal')
  if d>=5:
   for xx in [-w*.45,-w*.225,0,w*.225,w*.45]:
    q.box((xx,-l*.516,h*.5+.24),(.17,.14,h*.90),'copper')
 door(q,0,-l*.522,w*.19,min(2.35,h*.65),min(d,3),'cutwood',.24)
 if damage:q.box((w*.35,-l*.40,.38),(.43,.60,.30),'stone',yaw=.22)
 move(m,q,x,y)
def stair90(m,x,y,w,l,d):
 # Broad civic entrance steps, illustrative exterior only.
 if d==1:m.box((x,y,.30),(w,l,.20),'stone');return
 for i in range(3 if d>=5 else 2):
  N=3 if d>=5 else 2;f=(i+1)/N
  m.box((x,y-l*.5+l*f*.5,.20+f*.18),(w,l*f,.36*f),'stone')
# Research observation stations. Exterior visual art, non-operational
# study sites, generic sample blocks, no experiments, dangerous processes,
# weapon, fire, electrical, chemistry, rocket or functional engineering.
def stonepatch91(m,x,y,w,l,d):
 m.box((x,y,.26),(w,l,.12),'soil')
 n=5 if d>=5 else 3 if d>=2 else 1
 for i in range(n):
  xx=x-w*.40+w*.80*(i+.5)/n
  m.rock((xx,y+(.23 if i%2 else -.23),.42),(w*.56/n,l*.35,.40),'stone',5 if d>=2 else 4)
def roundcourt91(m,x,y,r,d,damage=False):
 # Generic circular weathered stone service courtyard. No fire, fuel,
 # combustion assembly or technical configuration.
 n=12 if d>=5 else 8 if d>=2 else 6
 ring=[(x+r*math.cos(i*TAU/n),y+r*math.sin(i*TAU/n),.241) for i in range(n)]
 m.poly(ring,'soil')
 if d>=2:
  for i in range(n):
   if damage and i==2:continue
   a=i*TAU/n
   m.rock((x+r*.93*math.cos(a),y+r*.93*math.sin(a),.29),(.30,.28,.21),'stone',4)
def overlook91(m,x,y,w,l,h,d,frame,damage):
 # Raised exterior deck and awning, no operating devices.
 m.box((x,y,h*.51),(w,l,h),'stone')
 if d>=2:
  for xx in [-w*.43,w*.43]:
   for yy in [-l*.40,l*.40]:m.box((x+xx,y+yy,h+.75),(.13,.13,1.45),'bark')
 else:
  for xx in [-w*.43,w*.43]:
   for yy in [-l*.40,l*.40]:m.poly([(x+xx-.1,y+yy,h),(x+xx+.1,y+yy,h),(x+xx+.1,y+yy,h+1.54),(x+xx-.1,y+yy,h+1.54)],'bark')
 if not frame:
  q=Mesh(9177);roof_gable(q,w+.3,l+.3,h+1.54,.48,min(d,3),damage,'tile');move(m,q,x,y)
 if not frame and d>=2:
  m.box((x,y-l*.51,h+.37),(w,.13,.60),'cutwood')
# Experimental workshops. Original, nonfunctional exterior visual forms.
# No experiments, dangerous processes, operating equipment, weapons, launch
# systems, chemical/biological procedures, or working electrical assemblies.
def closed_samples92(m,x,y,w,l,d,damage=False):
 # Sealed generic sample boxes on a weathered static shelf.
 m.box((x,y,.31),(w,l,.22),'cutwood')
 if d==1:m.box((x,y,.52),(w*.8,l*.82,.30),'stone');return
 N=3 if d>=5 else 2
 for i in range(N):
  xx=x-w*.42+w*.84*(i+.5)/N
  if damage and i==0:continue
  m.box((xx,y,.54),(w*.74/N,l*.72,.25),'stone')
  if d>=5:m.box((xx,y,.69),(w*.78/N,l*.76,.07),'copper')
def openwork92(m,x,y,w,l,d,damage=False):
 if d==1:m.box((x,y,.51),(w,l*.55,.48),'cutwood');return
 workbench78(m,x,y,w,l*.55,min(d,3),damage=damage)
 if d>=5:
  for xx in [-w*.35,w*.35]:m.box((x+xx,y+.12,.90),(.30,.25,.18),'stone')
# Applied research laboratory exterior art. Nonfunctional architectural
# silhouettes, decorative static courtyard shapes only, no experiments,
# dangerous or military technology, laboratory equipment, biological or
# chemical processes, electrical systems, launch or vehicle engineering.
def research93(m,x,y,w,l,h,d,frame,damage,kind='flat',t='stone',roof='tin'):
 q=Mesh(9393);lab84(q,0,0,w,l,h,d,frame,damage,t,roof,kind)
 if not frame and d>=2:
  q.box((0,-l*.518,h*.64+.24),(w*.94,.12,.13),'copper')
  if d>=5:
   for xx in [-w*.42,-w*.21,w*.21,w*.42]:q.box((xx,-l*.520,h*.50+.24),(.13,.12,h*.91),'tin')
 move(m,q,x,y)
def slab93(m,x,y,w,l,d,damage=False):
 # Decorative mineral display plaza, no specimen handling or testing.
 m.box((x,y,.30),(w,l,.20),'stone')
 if d==1:m.box((x,y,.49),(w*.68,l*.73,.20),'cutwood')
 else:
  for j in range(2):
   if damage and j:continue
   m.box((x-w*.24+j*w*.48,y,.53),(w*.36,l*.77,.28),'stone')
   if d>=5:m.box((x-w*.24+j*w*.48,y,.69),(w*.30,l*.66,.08),'copper')
# Prototype testing facility exterior visual scene assets. No prototype,
# operating tests, dangerous procedures, machinery, weapon, chemistry,
# electricity, propulsion or launch designs. Generic architectural art only.
def test_court94(m,x,y,w,l,d,t='stone'):
 # Decorative open rectangular civic forecourt, not a testing apparatus.
 m.box((x,y,.238),(w,l,.075),t)
 if d>=2:
  for xx in [-w*.43,w*.43]:
   m.box((x+xx,y-l*.42,.39),(.27,.27,.29),'stone')
 if d>=5:
  for j in range(3):
   m.poly([(x-w*.43,y-l*.34+j*l*.32,.278),(x+w*.43,y-l*.34+j*l*.32,.278),(x+w*.43,y-l*.34+j*l*.32+.07,.278),(x-w*.43,y-l*.34+j*l*.32+.07,.278)],'copper')
def shutter_facade94(m,x,y,w,h,d,t='tin'):
 # Opaque decorative doors/trim, no interior or operational machinery.
 if d>=2:
  for xx in [-w*.29,w*.29]:stock_door76(m,x+xx,y,w*.27,h,min(d,3))
 else:stock_door76(m,x,y,w*.58,h,1)
# Research archive exteriors. Distinct architectural monuments/storage
# structures, no experiment records, processes, working equipment, weapons,
# propulsion or engineering information.
def records95(m,x,y,w,l,h,d,frame,damage,kind='hip',t='stone',roof='tile'):
 q=Mesh(9595);archive90(q,0,0,w,l,h,d,frame,damage,t,roof,kind)
 if not frame:
  plaque81(q,0,-l*.526,h*.82,w*.32,d)
  if d>=2:
   q.box((0,-l*.525,h*.56+.24),(w*.95,.11,.13),'copper')
   if d>=5:
    for xx in [-w*.36,-w*.12,w*.12,w*.36]:q.box((xx,-l*.527,h*.50+.24),(.105,.10,h*.88),'stone')
 move(m,q,x,y)
def plaza95(m,x,y,w,l,d):
 # Decorative archive civic plaza surface, no functioning infrastructure.
 m.box((x,y,.242),(w,l,.085),'stone')
 if d>=2:
  for xx in [-w*.39,w*.39]:m.box((x+xx,y-l*.39,.41),(.32,.32,.30),'stone')
 if d>=5:
  for yy in [-l*.24,l*.24]:m.poly([(x-w*.40,y+yy,.288),(x+w*.40,y+yy,.288),(x+w*.40,y+yy+.055,.288),(x-w*.40,y+yy+.055,.288)],'copper')
# Household shelters, Stone Age–Neolithic. Exterior-only natural material
# structures. Environment patches illustrate site identity, not terrain systems.
def patch96(m,x,y,w,l,t,z=.215):
 m.poly([(x-w*.5,y-l*.5,z),(x+w*.5,y-l*.5,z),(x+w*.5,y+l*.5,z),(x-w*.5,y+l*.5,z)],t)
def tuft96(m,x,y,d,t='reed',z=.22):
 N=4 if d>=5 else 2 if d>=2 else 1
 for i in range(N):
  a=i*TAU/N+.3;h=.25+.12*(i%3);dx=.14*math.cos(a);dy=.14*math.sin(a)
  m.poly([(x-dy*.25,y+dx*.25,z),(x+dy*.25,y-dx*.25,z),(x+dx,y+dy,z+h)],t)
def terrain96(m,w,l,k,d):
 if k in (3,4,5,7):
  f={3:.32,4:.39,5:.35,7:.44}[k]
  m.box((0,-l*(1-f)*.5,.055),(w,l*f,.11),'water')
  m.box((0,l*f*.5,.12),(w,l*(1-f),.24),'reed' if k==7 else 'soil' if k!=5 else 'copper')
  if d>=2:
   for i in range(4 if d>=5 else 2):
    n=4 if d>=5 else 2;xx=-w*.42+w*.84*(i+.5)/n;yy=l*(f-.5)+.22
    if k in (3,7):tuft96(m,xx,yy,d,'reed')
    else:m.rock((xx,yy,.18),(.45,.32,.18),'stone',5)
 else:
  t=['moss','mud','stone','soil','soil','soil','reed','soil','copper','coal'][k]
  m.box((0,0,.10),(w,l,.20),t)
  if k in (0,6,8,9):
   for i in range(3 if d>=5 else 1):
    xx=-w*.30+i*w*.28;yy=-l*.34+(i%2)*.58
    patch96(m,xx,yy,w*.20,l*.17,'soil' if k!=9 else 'stone',.205)
  if d>=2 and k in (0,6,8):
   for i in range(4 if d>=5 else 2):
    n=4 if d>=5 else 2;xx=-w*.42+w*.84*(i+.5)/n
    tuft96(m,xx,-l*.38,min(d,3),'moss' if k!=6 else 'reed')
  if d>=2 and k in (2,9):
   for x,y in [(-w*.39,-l*.2),(w*.36,l*.31),(-w*.33,l*.30)]:
    m.rock((x,y,.29),(.55,.40,.38),'coal' if k==9 else 'stone',6)
def closed_door96(m,x,y,z,w,h,d,t='cutwood'):
 m.poly([(x-w*.5,y,z),(x+w*.5,y,z),(x+w*.5,y,z+h),(x-w*.5,y,z+h)],t)
 if d>=2:
  for xx in [-w*.48,w*.48]:m.box((x+xx,y-.02,z+h*.5),(.06,.09,h),'bark')
  m.box((x,y-.025,z+h), (w+.10,.10,.08),'bark')
def hut96(m,x,y,w,l,h,rh,d,frame,damage,t='cutwood',roof='thatch',kind='gable',z=.24):
 # Low shell with opaque dark doorway and simple material overlays, no
 # explorable interior. Purposeful wall/roof proportions for each biome.
 q=Mesh(9601)
 if frame:
  posts(q,w,l,z,h,min(d,3),3,kind=='gable')
 else:
  q.box((0,0,z+h*.50),(w,l,h),t)
  if kind=='hip':hipped(q,0,0,w+.30,l+.30,z+h,rh,roof,min(d,4),damage)
  elif kind=='flat':
   q.box(((-w*.12 if damage else 0),0,z+h+.09),(w*(.76 if damage else 1.06),l*1.08,.18),roof)
   if d>=2:
    q.box((0,l*.48,z+h+.20),(w,.15,.25),t)
    for xx in [-w*.48,w*.48]:q.box((xx,0,z+h+.20),(.15,l,.25),t)
  else:
   roof_gable(q,w+.36,l+.36,z+h,rh,min(d,4),damage,roof);gable_ends(q,w,l,z+h,rh,t)
  closed_door96(q,0,-l*.511,z,.8,min(1.5,h*.82),min(d,3),'cord' if t in ('reed','mud') else 'coal')
  if d>=2:
   for xx in [-w*.43,w*.43]:q.box((xx,-l*.513,z+h*.5),(.13,.10,h),'bark' if t in ('cutwood','reed') else 'stone')
   if d>=5:
    if t in ('cutwood','reed'):
     for xx in [-w*.27,w*.27]:q.box((xx,-l*.514,z+h*.5),(.07,.08,h*.90),'bark')
     for yy in [-l*.25,0,l*.25]:q.box((w*.513,yy,z+h*.5),(.07,.08,h*.90),'bark')
    else:
     for zz in [z+h*.25,z+h*.50,z+h*.75]:q.poly([(-w*.45,-l*.505,zz),(w*.45,-l*.505,zz),(w*.45,-l*.505,zz+.025),(-w*.45,-l*.505,zz+.025)],'stone')
  if damage:q.box((w*.35,-l*.38,z+.10),(.28,.35,.22),'stone',yaw=.3)
 move(m,q,x,y)
def roundhut96(m,x,y,r,h,rh,d,frame,damage,t='reed',roof='thatch',dome=False,z=.24):
 q=Mesh(9602);N=16 if d>=5 else 10 if d>=2 else 7
 if frame:
  for i in range(0,N,2):
   a=i*TAU/N;q.box((r*.92*math.cos(a),r*.92*math.sin(a),z+h*.5),(.13,.13,h),'bark')
 else:
  circle_wall(q,r,z,h,N,t,False)
  # low-tier conical/domed closed exterior roof with bounded ring strips.
  bands=5 if d>=5 else 3 if d>=2 else 2
  for j in range(bands):
   f=j/bands;g=(j+1)/bands
   for i in range(N):
    if damage and i in (1,2) and j>=1:continue
    a=i*TAU/N;b=(i+1)*TAU/N
    def P(ang,u):
     R=r*1.10*(math.cos(u*PI*.5) if dome else 1-u)**1.0
     zz=z+h+rh*(math.sin(u*PI*.5) if dome else u)
     return (R*math.cos(ang),R*math.sin(ang),zz)
    q.poly([P(a,f),P(b,f),P(b,g),P(a,g)],roof)
  closed_door96(q,0,-r*.96-.04,z,.75,min(h*.9,1.20),min(d,3),'cord' if t in ('reed','mud') else 'coal')
  if d>=5:
   for i in range(0,N,2):
    a=i*TAU/N;q.box((r*.98*math.cos(a),r*.98*math.sin(a),z+h*.50),(.09,.09,h),'bark')
 move(m,q,x,y)
def stilt96(m,x,y,w,l,h,rh,d,frame,damage,z=.76,t='reed',roof='thatch'):
 for xx in [-w*.43,w*.43]:
  for yy in [-l*.41,l*.41]:m.box((x+xx,y+yy,z*.50),(.18,.18,z),'bark')
 if not frame:m.box((x,y,z-.07),(w*1.07,l*1.08,.14),'cutwood')
 hut96(m,x,y,w,l,h,rh,d,frame,damage,t,roof,'gable',z)
 if not frame:
  if d>=2:
   for i in range(3):m.box((x,y-l*.58-i*.24,z*(3-i)/6),(.85,.28,z*(3-i)/3),'cutwood')
  else:m.box((x,y-l*.61,z*.38),(.9,.50,z*.70),'cutwood')
# Stone Age–Neolithic family residences, exterior-only. Larger domestic
# building forms than primitive household shelters, biome-specific base.
def turnhut97(m,x,y,w,l,h,rh,d,frame,damage,t='cutwood',roof='thatch',kind='gable',angle=PI/2,z=.24):
 q=Mesh(9701);hut96(q,0,0,w,l,h,rh,d,frame,damage,t,roof,kind,z)
 c,s=math.cos(angle),math.sin(angle);q.v=[(a*c-b*s,a*s+b*c,zz) for a,b,zz in q.v];move(m,q,x,y)
def lean97(m,x,y,w,l,z,d,frame,damage,roof='thatch'):
 # Low exterior shaded porch with wood support poles and pitched overhang.
 if not frame:
  m.poly([(x-w*.5,y-l*.5,z+.18),(x+w*.5,y-l*.5,z+.18),(x+w*(.28 if damage else .5),y+l*.5,z+.60),(x-w*.5,y+l*.5,z+.60)],roof)
 for xx in [-w*.43,w*.43]:
  if d>=2:m.box((x+xx,y-l*.40,(z+.19)*.5),(.13,.13,z+.19),'bark')
  else:m.poly([(x+xx-.05,y-l*.40,.24),(x+xx+.05,y-l*.40,.24),(x+xx+.05,y-l*.40,z+.22),(x+xx-.05,y-l*.40,z+.22)],'bark')
 if d>=5 and not frame:
  for i in range(4):
   xx=x-w*.44+w*.88*i/3;m.rod((xx,y-l*.51,z+.13),(xx,y+l*.51,z+.57),.045,'cutwood',4,1,1,0)
def yard97(m,x,y,w,l,d,t='cutwood'):
 m.box((x,y,.29),(w,l,.18),t)
 if d>=5:
  for i in range(5):
   yy=y-l*.42+i*l*.21;m.poly([(x-w*.47,yy,.383),(x+w*.47,yy,.383),(x+w*.47,yy+.035,.383),(x-w*.47,yy+.035,.383)],'bark')
def oval97(m,x,y,rx,ry,h,rh,d,frame,damage,t='reed',roof='thatch',z=.24):
 q=Mesh(9702);N=16 if d>=5 else 10 if d>=2 else 7
 ring=[(rx*math.cos(i*TAU/N),ry*math.sin(i*TAU/N)) for i in range(N)]
 if frame:
  for i,(a,b) in enumerate(ring):
   if i%2==0:q.box((a,b,z+h*.5),(.13,.13,h),'bark')
 else:
  for i,(a,b) in enumerate(ring):
   x2,y2=ring[(i+1)%N];q.poly([(a,b,z),(x2,y2,z),(x2,y2,z+h),(a,b,z+h)],t)
   if damage and i in (1,2):continue
   q.poly([(a*1.10,b*1.10,z+h),(x2*1.10,y2*1.10,z+h),(x2*.53,y2*.53,z+h+rh*.68),(a*.53,b*.53,z+h+rh*.68)],roof)
   q.poly([(a*.53,b*.53,z+h+rh*.68),(x2*.53,y2*.53,z+h+rh*.68),(0,0,z+h+rh)],roof)
  closed_door96(q,0,-ry*.98-.05,z,.95,min(1.5,h*.9),min(d,3),'coal')
  if d>=5:
   for i,(a,b) in enumerate(ring):
    if i%2==0:q.box((a*.99,b*.99,z+h*.5),(.09,.09,h),'bark')
 move(m,q,x,y)
def stilt97(m,x,y,w,l,h,rh,d,frame,damage,z=.76,t='reed',roof='thatch'):
 if d>=2 or frame:stilt96(m,x,y,w,l,h,rh,d,frame,damage,z,t,roof);return
 # Preserve four visible stilt posts using crossed planes at long range.
 for xx in [-w*.43,w*.43]:
  for yy in [-l*.41,l*.41]:
   X=x+xx;Y=y+yy
   m.poly([(X-.10,Y,.12),(X+.10,Y,.12),(X+.10,Y,z),(X-.10,Y,z)],'bark')
   m.poly([(X,Y-.10,.12),(X,Y+.10,.12),(X,Y+.10,z),(X,Y-.10,z)],'bark')
 m.box((x,y,z-.07),(w*1.07,l*1.08,.14),'cutwood')
 hut96(m,x,y,w,l,h,rh,d,frame,damage,t,roof,'gable',z)
 m.box((x,y-l*.61,z*.38),(.9,.50,z*.70),'cutwood')
# Communal residences: larger shared residential structures and external
# gathering courts differentiated across ten biomes. No interior or gameplay.
def patch98(m,x,y,rx,ry,z,t,d,seed=1):
 # Irregular habitat ground patches, bounded geometry. No world generation.
 rng=random.Random(seed);N=8 if d>=5 else 6 if d>=2 else 4
 pts=[]
 for i in range(N):
  a=i*TAU/N;s=rng.uniform(.83,1.07)
  pts.append((x+rx*s*math.cos(a),y+ry*s*math.sin(a),z))
 m.poly(pts,t)
def terrain98(m,w,l,k,d):
 # Earth/stone/grass top and water seam, keep material palette consistent.
 if k in (3,4,5,7):
  f={3:.30,4:.37,5:.34,7:.41}[k];seam=l*(f-.5)
  m.box((0,-l*(1-f)*.5,.05),(w,l*f,.10),'water')
  m.box((0,l*f*.5,.12),(w,l*(1-f),.24),'moss' if k==7 else 'copper' if k==5 else 'soil')
  if d>=2:
   for i in range(4 if d>=5 else 2):
    N=4 if d>=5 else 2;x=-w*.44+w*.88*(i+.5)/N
    patch98(m,x,seam+.35,.65 if k<5 else .85,.45,.246,'reed' if k==7 else 'stone',min(d,3),i+100)
    if k==7:tuft96(m,x,seam+.4,min(d,3),'reed',.25)
 else:
  t=['moss','mud','stone','soil','soil','soil','moss','moss','copper','coal'][k]
  m.box((0,0,.10),(w,l,.20),t)
  for i in range(4 if d>=5 else 2 if d>=2 else 1):
   N=4 if d>=5 else 2 if d>=2 else 1
   x=-w*.38+w*.76*(i+.5)/N;y=-l*.36+(i%2)*.55
   patch98(m,x,y,w*.105,l*.09,.205,'soil' if k in (0,6,8) else 'stone' if k in (2,9) else 'copper',min(d,3),i+200+k)
   if d>=2 and k in (0,6,8):tuft96(m,x,y,min(d,3),'reed',.21)
  if d>=2 and k in (2,9):
   for x,y in [(-w*.42,-l*.25),(w*.39,l*.30),(-w*.39,l*.28)]:
    m.rock((x,y,.32),(.65,.48,.43),'coal' if k==9 else 'stone',5)
def community98(m,x,y,w,l,d,t='soil'):
 # Broad gathering apron visual with gently irregular edges.
 patch98(m,x,y,w*.5,l*.5,.245 if t=='cutwood' else .215,t,d,714)
 if d>=2:
  for xx in [-w*.25,w*.25]:bench86(m,x+xx,y-l*.26,w*.32,min(d,3))
def long98(m,x,y,w,l,h,rh,d,frame,damage,t='cutwood',roof='thatch',z=.24,kind='gable'):
 hut96(m,x,y,w,l,h,rh,d,frame,damage,t,roof,kind,z)
 if not frame and d>=2:
  # Extra visible doorway facades appropriate for communal buildings.
  for xx in [-w*.27,w*.27]:closed_door96(m,x+xx,y-l*.514,z,.85,min(1.55,h*.82),min(d,3),'coal')
  if d>=5:
   for xx in [-w*.36,-w*.12,w*.12,w*.36]:
    m.box((x+xx,y-l*.515,z+h*.48),(.11,.12,h*.91),'bark' if t in ('cutwood','reed') else 'stone')
def communal_stilt98(m,x,y,w,l,h,rh,d,frame,damage,z,t,roof):
 # Same compact far support scheme as family stilt models; add centered
 # near supports on larger residence only.
 stilt97(m,x,y,w,l,h,rh,d,frame,damage,z,t,roof)
 if d>=2:
  for yy in [-l*.41,l*.41]:m.box((x,y+yy,z*.50),(.19,.19,z),'bark')
# Worker housing: modest shared boarding for work crews, with distinct
# repetitive door bays and environmental access. Exterior only.
def worker99(m,x,y,w,l,h,rh,d,frame,damage,t='cutwood',roof='thatch',kind='gable',z=.24,bays=3,angle=0):
 q=Mesh(9901)
 if frame:
  posts(q,w,l,z,h,min(d,3),bays+1,kind=='gable')
 else:
  q.box((0,0,z+h*.50),(w,l,h),t)
  if kind=='hip':hipped(q,0,0,w+.3,l+.3,z+h,rh,roof,min(d,4),damage)
  elif kind=='flat':
   q.box((0,0,z+h+.09),(w*(.78 if damage else 1.04),l*1.07,.18),roof)
   if d>=2:q.box((0,l*.48,z+h+.23),(w,.15,.27),t)
  elif kind=='shed':
   # Single-slope roof and closed wedge wall silhouette.
   q.poly([(-w/2,-l/2,z+h),(w/2,-l/2,z+h),(w/2,-l/2,z+h+rh),(-w/2,-l/2,z+h+rh)],t)
   q.poly([(-w/2,-l/2,z+h),(-w/2,l/2,z+h),(-w/2,-l/2,z+h+rh)],t)
   q.poly([(w/2,-l/2,z+h),(w/2,l/2,z+h),(w/2,-l/2,z+h+rh)],t)
   x1=w*.30 if damage else w*.54
   q.poly([(-w*.54,-l*.55,z+h+rh+.04),(x1,-l*.55,z+h+rh+.04),(x1,l*.55,z+h-.04),(-w*.54,l*.55,z+h-.04)],roof)
  else:
   roof_gable(q,w+.36,l+.36,z+h,rh,min(d,4),damage,roof);gable_ends(q,w,l,z+h,rh,t)
  for i in range(bays):
   xx=-w*.5+w*(i+.5)/bays
   closed_door96(q,xx-w*.10/bays,-l*.507,z,.78,min(1.68,h*.84),min(d,3),'coal')
   if d>=2:
    wx=xx+w*.22/bays;zz=z+h*.56
    q.poly([(wx-.23,-l*.510,zz),(wx+.23,-l*.510,zz),(wx+.23,-l*.510,zz+.40),(wx-.23,-l*.510,zz+.40)],'iron')
    if d>=5:q.box((wx,-l*.525,zz-.025),(.52,.14,.08),'cutwood')
   if d>=5 and i<bays-1:q.box((xx+w*.50/bays,-l*.525,z+h*.50),(.13,.13,h),'bark' if t=='cutwood' else 'stone')
  if d>=2:
   for yy in [-l*.30,l*.30]:
    X=w*.507;zz=z+h*.52
    q.poly([(X,yy-.25,zz),(X,yy+.25,zz),(X,yy+.25,zz+.38),(X,yy-.25,zz+.38)],'coal')
  if d>=5 and t=='cutwood':
   for y1 in [-l*.40,0,l*.40]:q.box((w*.514,y1,z+h*.5),(.09,.09,h),'bark')
  if damage:q.box((w*.35,-l*.38,z+.10),(.30,.35,.24),'stone',yaw=.3)
 c,s=math.cos(angle),math.sin(angle);q.v=[(a*c-b*s,a*s+b*c,zz) for a,b,zz in q.v];move(m,q,x,y)
def bunk99(m,x,y,w,l,h,rh,d,frame,damage,z,t,roof,bays=3,kind='gable'):
 for xx in [-w*.43,w*.43]:
  for yy in [-l*.41,l*.41]:
   X=x+xx;Y=y+yy
   if d>=2 or frame:m.box((X,Y,z*.53),(.16,.16,z),'bark')
   else:
    m.poly([(X-.1,Y,.12),(X+.1,Y,.12),(X+.1,Y,z),(X-.1,Y,z)],'bark')
    m.poly([(X,Y-.1,.12),(X,Y+.1,.12),(X,Y+.1,z),(X,Y-.1,z)],'bark')
 if d>=2:
  for yy in [-l*.42,l*.42]:m.box((x,y+yy,z*.52),(.16,.16,z),'bark')
 m.box((x,y,z-.07),(w*1.04,l*1.06,.14),'cutwood')
 worker99(m,x,y,w,l,h,rh,d,frame,damage,t,roof,kind,z,bays)
def work_apron99(m,x,y,w,l,d,t='soil'):
 patch98(m,x,y,w*.50,l*.50,.245 if t=='cutwood' else .215,t,d,991)
 if d>=2:
  bench86(m,x-w*.25,y-l*.20,w*.32,min(d,3))
  if d>=5:
   crate(m,(x+w*.29,y+.28,.39),(.45,.38,.36),2)
# Stone Age–Neolithic gathering camps. Each site has an exterior shelter
# with material containers and visible habitat cues; no harvesting simulation.
def ground101(m,w,l,d,t='soil',wet=False,shore=False):
 if wet or shore:
  terrain98(m,w,l,7 if wet else 5,d)
 else:
  m.box((0,0,.10),(w,l,.20),t)
  for i in range(3 if d>=5 else 2 if d>=2 else 1):
   x=-w*.34+i*w*.34;patch98(m,x,-l*.28+(i%2)*.59,w*.13,l*.11,.205,'soil' if t=='moss' else 'moss' if t=='soil' else 'stone',min(d,3),101+i)
def basket101(m,x,y,d,r=.33,t='reed'):
 if d==1:
  m.box((x,y,.39),(r*1.5,r*1.5,.37),t)
 else:
  # Compact basket shape with slightly wider lip; closed opaque top.
  S=7 if d>=5 else 5
  for i in range(S):
   a=i*TAU/S;b=(i+1)*TAU/S
   m.poly([(x+r*.65*math.cos(a),y+r*.65*math.sin(a),.24),(x+r*.65*math.cos(b),y+r*.65*math.sin(b),.24),(x+r*math.cos(b),y+r*math.sin(b),.62),(x+r*math.cos(a),y+r*math.sin(a),.62)],'reed')
  m.poly([(x+r*math.cos(i*TAU/S),y+r*math.sin(i*TAU/S),.62) for i in range(S)],t)
def plant101(m,x,y,d,h=.75,t='reed',grain=False):
 if d==1:
  m.poly([(x-.12,y,.22),(x+.12,y,.22),(x,y,h)],t)
  return
 N=5 if d>=5 else 3
 for i in range(N):
  a=i*TAU/N;X=x+.15*math.cos(a);Y=y+.15*math.sin(a);H=.24+h*(.60+.35*(i%3)/2)
  m.poly([(x-.04,y,.23),(x+.04,y,.23),(X+.035,Y,H),(X-.035,Y,H)],t)
  if grain:m.poly([(X-.07,Y,H-.12),(X+.07,Y,H-.12),(X+.04,Y,H+.13),(X-.04,Y,H+.13)],'snow')
  elif d>=5:m.leaf((X,Y,H-.25),(X+.22*math.cos(a),Y+.22*math.sin(a),H-.06),.12,t)
def berry101(m,x,y,d,r=.6):
 m.rock((x,y,.22+r*.42),(r,r*.84,r*.82),'moss',5 if d>=2 else 4)
 if d>=2:
  for i in range(4 if d>=5 else 2):
   a=i*TAU/(4 if d>=5 else 2)
   m.rock((x+r*.35*math.cos(a),y+r*.35*math.sin(a),.22+r*.73),(.11,.11,.11),'bronze',4)
def fungus101(m,x,y,d,r=.24,h=.42):
 if d==1:
  m.poly([(x-r,y,.22),(x+r,y,.22),(x+r*.7,y,h+.22),(x-r*.7,y,h+.22)],'copper')
  return
 m.rod((x,y,.22),(x,y,.22+h*.65),r*.17,'cord',4,1,1,0)
 m.rock((x,y,.22+h*.75),(r*1.65,r*1.65,h*.44),'copper' if int(x*10)%2 else 'mud',5)
def trunk101(m,x,y,d,h=3.2,r=.28):
 if d==1:
  m.poly([(x-r,y,.22),(x+r,y,.22),(x+r*.35,y,h),(x-r*.35,y,h)],'bark')
  m.poly([(x-.8,y,h*.7),(x+.8,y,h*.7),(x,y,h+.6)],'moss')
 else:
  m.rod((x,y,.22),(x+.07,y,h),r,'bark',5 if d>=5 else 4,.58,1,.01)
  for i in range(3 if d>=5 else 2):
   a=i*TAU/3;m.rod((x,y,h*.60),(x+.68*math.cos(a),y+.68*math.sin(a),h*.90),r*.40,'bark',4,.55,1,0)
  m.rock((x,y,h), (1.55,1.46,1.0),'moss',6 if d>=5 else 5)
def camp_canopy101(m,x,y,w,l,h,d,frame,damage,roof='thatch',gable=False):
 # Low far supports remain explicit planes; near supports are wood posts.
 if d>=2:
  for xx in [-w*.45,w*.45]:
   for yy in [-l*.45,l*.45]:
    m.rod((x+xx,y+yy,.24),(x+xx+.015,y+yy,h+.24),.078,'bark',5 if d>=5 else 4,.81,1,0)
    if d>=5:m.lash((x+xx,y+yy,h+.13),.10,turns=1)
  for yy in [-l*.45,l*.45]:m.box((x,y+yy,h+.16),(w*.94,.12,.15),'bark')
  if not frame:
   q=Mesh(1015)
   if gable:roof_gable(q,w,l,h+.24,l*.22,min(d,4),damage,roof)
   else:q.strip((-w*.51,-l*.51,h+.24),(w*(.12 if damage else .51),-l*.51,h+.24),(w*.51,l*.51,h+.60),(-w*.51,l*.51,h+.60),roof,min(d,4),.014)
   move(m,q,x,y)
  return
 for xx in [-w*.44,w*.44]:
  for yy in [-l*.43,l*.43]:
   X=x+xx;Y=y+yy;m.poly([(X-.07,Y,.23),(X+.07,Y,.23),(X+.07,Y,h+.24),(X-.07,Y,h+.24)],'bark')
 if not frame:
  if gable:
   q=Mesh(1012);roof_gable(q,w,l,h+.24,l*.22,1,damage,roof);move(m,q,x,y)
  else:m.poly([(x-w*.51,y-l*.51,h+.24),(x+w*(.12 if damage else .51),y-l*.51,h+.24),(x+w*.51,y+l*.51,h+.60),(x-w*.51,y+l*.51,h+.60)],roof)
def camp_lean101(m,x,y,w,l,h,d,frame,damage,roof='thatch'):
 # Asymmetrical lean-to with rear wind screen.
 if not frame:
  m.poly([(x-w*.5,y-l*.5,h),(x+w*.5,y-l*.5,h),(x+w*(.30 if damage else .5),y+l*.5,h*.58),(x-w*.5,y+l*.5,h*.58)],roof)
  m.poly([(x-w*.5,y+l*.49,.24),(x+w*.5,y+l*.49,.24),(x+w*.5,y+l*.49,h*.58),(x-w*.5,y+l*.49,h*.58)],'reed')
 for xx in [-w*.46,w*.46]:
  for yy,H in [(-l*.44,h),(l*.44,h*.58)]:
   if d>=2:m.box((x+xx,y+yy,H*.5),(.12,.12,H),'bark')
   else:m.poly([(x+xx-.06,y+yy,.24),(x+xx+.06,y+yy,.24),(x+xx+.06,y+yy,H),(x+xx-.06,y+yy,H)],'bark')
def bundle101(m,x,y,d,t='reed',z=.30):
 if d==1:m.box((x,y,z+.13),(.9,.35,.26),t);return
 for i in range(4 if d>=5 else 2):
  yy=y-.16+i*.11
  log_rod(m,x,yy,z+.06,1.05,.07,min(d,3),t,axis=.14)
 if d>=5:
  m.box((x-.23,y,z+.10),(.06,.49,.10),'cord')
  m.box((x+.23,y,z+.10),(.06,.49,.10),'cord')
# Harvest shelters, Stone Age to Neolithic. More dedicated covered
# receiving/storage spaces than the earlier gathering camp exteriors.
def screen102(m,x,y,w,h,d,t='reed',z=.24,angle=0):
 q=Mesh(10201);q.poly([(-w*.5,0,z),(w*.5,0,z),(w*.5,0,z+h),(-w*.5,0,z+h)],t)
 if d>=2:
  for xx in [-w*.48,w*.48]:q.box((xx,0,z+h*.5),(.12,.12,h),'bark')
  if d>=5:
   for i in range(3):q.box((-w*.26+i*w*.26,0,z+h*.5),(.065,.075,h),'bark')
 c,s=math.cos(angle),math.sin(angle);q.v=[(a*c-b*s,a*s+b*c,zz) for a,b,zz in q.v];move(m,q,x,y)
def shelter102(m,x,y,w,l,h,d,frame,damage,roof='thatch',gable=True,t='reed',sides=1):
 # Closed wind-screen at rear, optional side screen and open front.
 camp_canopy101(m,x,y,w,l,h,d,frame,damage,roof,gable)
 if not frame:
  screen102(m,x,y+l*.43,w*.88,h*.84,d,t)
  if sides>=2:screen102(m,x-w*.43,y,l*.86,h*.74,d,t,.24,PI/2)
  if sides>=3:screen102(m,x+w*.43,y,l*.86,h*.74,d,t,.24,PI/2)
def tray102(m,x,y,w,l,d,t='reed',z=.65):
 # Opaque shallow container with raised rim on visible simple support.
 m.box((x,y,z),(w,l,.10),t)
 if d>=2:
  for X in [-w*.45,w*.45]:
   for Y in [-l*.40,l*.40]:m.box((x+X,y+Y,z*.5),(.09,.09,z),'bark')
  for Y in [-l*.46,l*.46]:m.box((x,y+Y,z+.09),(w,.07,.14),'cutwood')
  if d>=5:
   for X in [-w*.46,w*.46]:m.box((x+X,y,z+.09),(.07,l,.14),'cutwood')
 else:
  for X in [-w*.43,w*.43]:m.poly([(x+X-.05,y,.24),(x+X+.05,y,.24),(x+X+.05,y,z),(x+X-.05,y,z)],'bark')
def arch102(m,x,y,w,l,h,d,frame,damage,roof='thatch',t='reed'):
 # Low curved barrel shelter with open face and opaque rear screen.
 N=8 if d>=5 else 5 if d>=2 else 3
 for i in range(N+1):
  a=PI*i/N;X=x+w*.50*math.cos(a);Z=.25+h*math.sin(a)
  if frame:
   if i<N:
    b=PI*(i+1)/N;XX=x+w*.5*math.cos(b);ZZ=.25+h*math.sin(b)
    for Y in [-l*.42,l*.42]:m.rod((X,y+Y,Z),(XX,y+Y,ZZ),.065,'bark',4,1,1,0)
  elif i<N:
   b=PI*(i+1)/N;XX=x+w*.5*math.cos(b);ZZ=.25+h*math.sin(b)
   if damage and i==1:continue
   m.poly([(X,y-l*.52,Z),(XX,y-l*.52,ZZ),(XX,y+l*.52,ZZ),(X,y+l*.52,Z)],roof)
  if d>=2 and frame:m.rod((X,y-l*.45,Z),(X,y+l*.45,Z),.055,'bark',4,1,1,0)
 if not frame:
  m.poly([(x+w*.50*math.cos(PI*i/N),y+l*.50,.25+h*math.sin(PI*i/N)) for i in range(N+1)],t)
  if d>=2:
   for xx in [-w*.43,w*.43]:m.rod((x+xx,y-l*.45,.24),(x+xx,y-l*.45,.25+h*.50),.065,'bark',4,1,1,0)
# Technology-dependent sorting stations. Exterior material separation
# is represented with dedicated divided surfaces and collection bays only.
def table103(m,x,y,w,l,d,t1='reed',t2='moss',t3='snow',z=.71,angle=0):
 q=Mesh(10301)
 tray102(q,0,0,w,l,d,t1,z)
 for i,t in enumerate([t1,t2,t3]):
  X=-w/2+w*(i+.5)/3
  q.poly([(X-w*.15,-l*.39,z+.056),(X+w*.15,-l*.39,z+.056),(X+w*.15,l*.39,z+.056),(X-w*.15,l*.39,z+.056)],t)
 if d>=2:
  for X in [-w/6,w/6]:q.box((X,0,z+.10),(.065,l*.90,.10),'cutwood')
  # Separate shallow containers visual, not a process or engineered equipment.
  if d>=5:
   for X,t in [(-w/3,t1),(0,t2),(w/3,t3)]:
    q.rock((X,0,z+.14),(w*.14,l*.50,.16),t,5)
 c,s=math.cos(angle),math.sin(angle);q.v=[(a*c-b*s,a*s+b*c,zz) for a,b,zz in q.v];move(m,q,x,y)
def yard103(m,x,y,w,l,d,t='soil'):
 # Low inset sorting apron, with raised timber perimeter strips at close tiers.
 m.box((x,y,.25),(w,l,.10),t)
 if d>=2:
  for xx in [-w*.48,w*.48]:m.box((x+xx,y,.33),(.11,l,.16),'cutwood')
  m.box((x,y+l*.48,.33),(w,.12,.16),'cutwood')
def roof103(m,x,y,w,l,h,d,frame,damage,t='thatch'):
 # Broad hipped shade, no enclosed rooms. Low tiers preserve post/roof.
 for xx in [-w*.44,w*.44]:
  for yy in [-l*.43,l*.43]:
   X=x+xx;Y=y+yy
   if d>=2:m.rod((X,Y,.24),(X,Y,h+.24),.073,'bark',5 if d>=5 else 4,.88,1,0)
   else:m.poly([(X-.06,Y,.24),(X+.06,Y,.24),(X+.06,Y,h+.24),(X-.06,Y,h+.24)],'bark')
 if not frame:hipped(m,x,y,w,l,h+.24,l*.24,t,min(d,4),damage)
def bins103(m,x,y,w,l,d,tiles=('stone','coal','mud')):
 # Three neighboring outdoor collection bays separated visually.
 for i,t in enumerate(tiles):
  X=x-w*.5+w*(i+.5)/3
  m.box((X,y,.255),(w*.28,l,.11),'cutwood')
  if d>=2:
   m.box((X,y+l*.47,.37),(w*.28,.10,.22),'bark')
   if i<2:m.box((X+w*.165,y,.37),(.10,l,.22),'bark')
  for j in range(2 if d>=5 else 1):
   m.rock((X+(j-.5)*w*.09,y+(j-.5)*l*.35,.36),(w*.11,l*.34,.35),t,5 if d>=2 else 4)
# Preservation depot architecture. Enclosed weather shelter, raised
# storage and opaque exterior containers. No processing instructions.
def depot104(m,x,y,w,l,h,rh,d,frame,damage,t='cutwood',roof='thatch',kind='gable',z=.24,angle=0,doors=2):
 q=Mesh(10401)
 if frame:posts(q,w,l,z,h,min(d,3),3,kind=='gable')
 else:
  q.box((0,0,z+h*.5),(w,l,h),t)
  zz=z+h
  if kind=='hip':hipped(q,0,0,w+.36,l+.36,zz,rh,roof,min(d,4),damage)
  elif kind=='flat':
   q.box(((-w*.10 if damage else 0),0,zz+.12),(w*(.80 if damage else 1.06),l*1.06,.24),roof)
   if d>=2:
    q.box((0,l*.48,zz+.33),(w,.13,.28),t)
    for xx in [-w*.48,w*.48]:q.box((xx,0,zz+.33),(.13,l,.28),t)
  elif kind=='shed':
   q.poly([(-w/2,-l/2,zz),(w/2,-l/2,zz),(w/2,-l/2,zz+rh),(-w/2,-l/2,zz+rh)],t)
   for xx in [-w/2,w/2]:q.poly([(xx,-l/2,zz),(xx,l/2,zz),(xx,-l/2,zz+rh)],t)
   X=w*.3 if damage else w*.54
   q.poly([(-w*.54,-l*.55,zz+rh+.04),(X,-l*.55,zz+rh+.04),(X,l*.55,zz-.04),(-w*.54,l*.55,zz-.04)],roof)
  else:roof_gable(q,w+.36,l+.36,zz,rh,min(d,4),damage,roof);gable_ends(q,w,l,zz,rh,t)
  for i in range(doors):
   X=-w*.50+w*(i+.5)/doors
   closed_door96(q,X,-l*.506,z,min(1.4,w*.55/doors),min(1.8,h*.82),min(d,3),'bark')
   if d>=2:
    # Opaque horizontal grille-like shutter panel above loading door.
    Z=z+h*.81;W=min(1.2,w*.34/doors)
    q.poly([(X-W*.5,-l*.511,Z),(X+W*.5,-l*.511,Z),(X+W*.5,-l*.511,Z+.18),(X-W*.5,-l*.511,Z+.18)],'coal')
    if d>=5:
     q.box((X,-l*.521,Z+.09),(W,.08,.045),'cutwood')
    if i<doors-1:q.box((X+w*.50/doors,-l*.512,z+h*.5),(.12,.10,h),'bark' if t=='cutwood' else 'stone')
  if d>=2:
   for y1 in [-l*.25,l*.25]:
    Z=z+h*.78;X=w*.508
    q.poly([(X,y1-.34,Z),(X,y1+.34,Z),(X,y1+.34,Z+.16),(X,y1-.34,Z+.16)],'coal')
   if d>=5 and t=='cutwood':
    for y1 in [-l*.42,0,l*.42]:q.box((w*.514,y1,z+h*.5),(.10,.10,h*.94),'bark')
  if damage:q.box((w*.31,-l*.40,z+.13),(.33,.45,.24),'stone',yaw=.3)
 c,s=math.cos(angle),math.sin(angle);q.v=[(a*c-b*s,a*s+b*c,p) for a,b,p in q.v];move(m,q,x,y)
def elevated104(m,x,y,w,l,h,rh,d,frame,damage,z,t,roof,kind='gable',doors=2):
 for xx in [-w*.43,w*.43]:
  for yy in [-l*.41,l*.41]:
   X=x+xx;Y=y+yy
   if d>=2:m.box((X,Y,z*.5),(.19,.19,z),'bark')
   else:
    m.poly([(X-.10,Y,.14),(X+.10,Y,.14),(X+.10,Y,z),(X-.10,Y,z)],'bark')
    m.poly([(X,Y-.10,.14),(X,Y+.10,.14),(X,Y+.10,z),(X,Y-.10,z)],'bark')
 m.box((x,y,z-.075),(w*1.06,l*1.06,.15),'cutwood')
 depot104(m,x,y,w,l,h,rh,d,frame,damage,t,roof,kind,z,0,doors)
def jars104(m,x,y,d,n=3,t='mud'):
 for i in range(n if d>=2 else 1):
  X=x+(i-(n-1)*.5)*.64
  if d>=2:vessel(m,(X,y,.24),.24,.55,t,6 if d>=5 else 5,'jar',True)
  else:m.box((X,y,.40),(.43,.43,.32),t)
def bench104(m,x,y,w,l,d,t='cutwood'):
 # Exterior receiving slab with discrete low storage containers.
 yard103(m,x,y,w,l,min(d,3),t)
 for i in range(3 if d>=5 else 2 if d>=2 else 1):
  X=x-w*.28+i*w*.28
  basket101(m,X,y,d,.31,'reed')
# Resource-regeneration station exterior art. Distinct habitat plots,
# low protective perimeters and observation/maintenance shelter.
# Geological site restoration cues do not imply renewable ore/stone.
def fence105(m,pts,d,t='cutwood'):
 # Low visible timber rails following habitat edge. No simulation.
 for (x,y),(X,Y) in zip(pts,pts[1:]):
  if d>=2:
   m.rod((x,y,.66),(X,Y,.66),.055,t,4,1,1,0)
   if d>=5:m.rod((x,y,.42),(X,Y,.42),.04,t,4,1,1,0)
  else:m.poly([(x,y,.58),(X,Y,.58),(X,Y,.70),(x,y,.70)],t)
 for x,y in (pts if d>=2 else [pts[0],pts[-1]]):
  if d>=2:m.box((x,y,.49),(.11,.11,.78),'bark')
  else:m.poly([(x-.045,y,.20),(x+.045,y,.20),(x+.045,y,.88),(x-.045,y,.88)],'bark')
def bed105(m,x,y,w,l,d,t='soil',edge='cutwood',z=.22):
 m.box((x,y,z+.06),(w,l,.12),t)
 if d>=2:
  for xx in [-w*.48,w*.48]:m.box((x+xx,y,z+.14),(.10,l,.15),edge)
  for yy in [-l*.47,l*.47]:m.box((x,y+yy,z+.14),(w,.10,.15),edge)
 else:
  m.poly([(x-w*.5,y-l*.5,z+.13),(x+w*.5,y-l*.5,z+.13),(x+w*.5,y-l*.43,z+.13),(x-w*.5,y-l*.43,z+.13)],edge)
def shrub105(m,x,y,d,r=.5,z=.25):
 # Small natural leafy shrubs, local habitat props not standalone flora.
 m.rock((x,y,z+r*.45),(r,r*.80,r*.82),'moss',5 if d>=2 else 4)
 if d>=2:
  for i in range(3 if d>=5 else 2):
   a=i*TAU/3
   m.rock((x+r*.32*math.cos(a),y+r*.32*math.sin(a),z+r*.60),(.34*r,.34*r,.34*r),'reed',4)
def sapling105(m,x,y,d,h=1.9,r=.4):
 if d>=2:
  m.rod((x,y,.23),(x,y,h),.075,'bark',4,.65,1,0)
  for i in range(3 if d>=5 else 2):
   a=i*TAU/3
   m.rod((x,y,h*.55),(x+r*.7*math.cos(a),y+r*.7*math.sin(a),h*.86),.032,'bark',4,.5,1,0)
  m.rock((x,y,h), (r*2,r*1.8,r*1.6),'moss',5)
 else:
  m.poly([(x-.05,y,.23),(x+.05,y,.23),(x+.05,y,h),(x-.05,y,h)],'bark')
  m.poly([(x-r,y,h*.60),(x+r,y,h*.60),(x,y,h+.3)],'moss')
def flower105(m,x,y,d,t='snow'):
 if d==1:m.poly([(x-.11,y,.22),(x+.11,y,.22),(x,y,.64)],'reed');return
 plant101(m,x,y,d,.44,'moss')
 m.rock((x,y,.70),(.18,.18,.13),t,5 if d>=5 else 4)
# Prospecting camp exterior architecture and geological context.
# Geological rock props are illustrative storage/outcrop art, not
# actual excavation designs, technical extraction procedures or weapons.
def rockface106(m,x,y,w,l,h,d,t='stone',stripe='copper',style='layered'):
 # Profile silhouette on natural irregular ground. Single broad
 # cliff-like rock surface, visual natural strata, no excavation.
 # Polygonal asymmetric bedding outcrop, layered topographically
 # instead of a cut box. Natural contour and nonparallel seams.
 N=8 if d>=5 else 6 if d>=2 else 5
 rng=random.Random(int((x+20)*177+(y+20)*319+w*61+h*29))
 p=[];q=[];offs=[]
 for i in range(N):
  a=i*TAU/N+.23
  r=rng.uniform(.85,1.05);X=w*.50*r*math.cos(a);Y=l*.50*r*math.sin(a)
  p.append((x+X,y+Y,.22))
  q.append((x+X*rng.uniform(.54,.82)+.10,y+Y*rng.uniform(.63,.88)+.16,.22+h*rng.uniform(.70,1.02)))
  offs.append(rng.uniform(-.07,.07))
 def edge(i,f):
  a=f if f in (0,1) else min(.97,max(.03,f+offs[i]))
  return tuple(Vector(p[i]).lerp(Vector(q[i]),a))
 bands=[(0,t),(.29,stripe),(.35,t),(.54,stripe),(.60,t),(.79,stripe),(.85,t),(1,t)] if d>=5 else [(0,t),(.39,stripe),(.46,t),(.69,stripe),(.75,t),(1,t)] if d>=2 else [(0,t),(.49,stripe),(.58,t),(1,t)]
 for i in range(N):
  j=(i+1)%N
  for (lo,mat),(hi,_) in zip(bands,bands[1:]):
   m.poly([edge(i,lo),edge(j,lo),edge(j,hi),edge(i,hi)],mat)
 m.poly(q,t)
def mound106(m,x,y,w,l,h,d,t='stone',secondary=None):
 N=8 if d>=5 else 6 if d>=2 else 4
 rng=random.Random(int((x+20)*197+(y+20)*211+h*65))
 B=[];M=[];T=[]
 for i in range(N):
  a=i*TAU/N;s=rng.uniform(.86,1.0)
  B.append((x+w*.5*s*math.cos(a),y+l*.5*s*math.sin(a),.22))
  M.append((x+w*.34*s*math.cos(a),y+l*.34*s*math.sin(a),.22+h*.54*rng.uniform(.85,1.07)))
  T.append((x+w*.12*s*math.cos(a),y+l*.13*s*math.sin(a),.22+h*rng.uniform(.85,1.07)))
 for i in range(N):
  j=(i+1)%N
  if d>=2:
   m.poly([B[i],B[j],M[j],M[i]],t)
   m.poly([M[i],M[j],T[j],T[i]],secondary if secondary and i%3==0 else t)
  else:m.poly([B[i],B[j],T[j],T[i]],t)
 m.poly(T,t)
def sample106(m,x,y,w,l,d,colors=('stone','coal','copper')):
 # Small external rock-sample display bench, no extraction steps.
 tray102(m,x,y,w,l,d,'cutwood',.63)
 for i,t in enumerate(colors if d>=2 else colors[:2]):
  X=x-w*.29+i*w*.28
  m.rock((X,y,.79),(w*.15,l*.48,.23),t,5 if d>=2 else 4)
def stakes106(m,pts,d,t='cutwood'):
 for i,(x,y) in enumerate(pts if d>=2 else pts[:2]):
  if d>=2:
   m.rod((x,y,.22),(x+.025,y,.95),.055,'bark',4,.85,1,0)
   if d>=5:m.box((x,y,.76),(.18,.07,.08),t)
  else:m.poly([(x-.04,y,.22),(x+.04,y,.22),(x+.04,y,.85),(x-.04,y,.85)],'bark')
# Mineral extraction face exterior scene. Dominant exposed geological
# surfaces, distinct natural coloration and simple visible shelter art.
# No functional mining design, tunneling, blasting or engineering.
def exposed107(m,x,y,w,l,h,d,t='stone',stripe='copper',form='cliff',seed=1):
 # Irregular exposed front face and rear rock mass. Heights and
 # coloration are visual terrain motifs, not a mining specification.
 rng=random.Random(seed);N=7 if d>=5 else 5 if d>=2 else 4
 F=[];Q=[];R=[];S=[]
 for i in range(N):
  a=i/(N-1);X=x+w*(a-.5)
  y0=y-l*.5+rng.uniform(-.11,.16)*l
  H=h*(.72+.28*rng.random())
  if form=='terrace':H*=.68+.30*a
  if form=='basalt':H*=.70+.30*(i%3)/2
  if form=='sand':H*=.65+.33*math.sin(a*PI)
  F.append((X,y0,.22))
  Q.append((X+rng.uniform(-.12,.12),y0+l*(.15 if form=='cliff' else .24),.22+H))
  R.append((X+rng.uniform(-.13,.13),y+l*.44,.22+H*rng.uniform(.85,1.06)))
  S.append((X,y+l*.5,.22))
 def edge(i,f):return tuple(Vector(F[i]).lerp(Vector(Q[i]),f))
 for i in range(N-1):
  j=i+1
  if form=='granite':bands=[(0,t),(1,t)]
  elif form=='marble':bands=[(0,t),(.47,stripe),(.51,t),(1,t)] if i%3!=1 else [(0,t),(1,t)]
  elif form=='copper':bands=[(0,t),(.29+.04*(i%3),stripe),(.38+.04*(i%3),t),(1,t)] if i%2==0 else [(0,t),(1,t)]
  elif form=='coal':bands=[(0,t),(.28,stripe),(.48,t),(.75,t),(1,t)]
  elif form=='sand':bands=[(0,t),(.60,stripe),(.68,t),(1,t)]
  elif form=='basalt':bands=[(0,t),(.72,stripe),(.79,t),(1,t)]
  else:bands=[(0,t),(.31,stripe),(.39,t),(.62,stripe),(.69,t),(1,t)] if d>=2 else [(0,t),(.48,stripe),(.57,t),(1,t)]
  for (lo,mat),(hi,_) in zip(bands,bands[1:]):
   m.poly([edge(i,lo),edge(j,lo),edge(j,hi),edge(i,hi)],mat)
  m.poly([Q[i],Q[j],R[j],R[i]],t)
  m.poly([R[i],R[j],S[j],S[i]],t)
 for i in [0,N-1]:
  m.poly([F[i],Q[i],R[i],S[i]],t)
def marker107(m,x,y,d):
 if d>=2:
  m.rod((x,y,.22),(x,y,1.12),.07,'bark',4,.9,1,0)
  m.box((x,y,1.01),(.30,.09,.19),'cutwood')
 else:
  m.poly([(x-.05,y,.22),(x+.05,y,.22),(x+.05,y,1.0),(x-.05,y,1.0)],'bark')
def rubble107(m,x,y,w,l,d,t='stone',other='copper',seed=1):
 rng=random.Random(seed);N=7 if d>=5 else 4 if d>=2 else 2
 for i in range(N):
  xx=x+w*rng.uniform(-.44,.44);yy=y+l*rng.uniform(-.41,.41);r=rng.uniform(.30,.62)
  m.rock((xx,yy,.22+r*.25),(r,r*.85,r*.72),other if i%3==0 else t,5 if d>=2 else 4)
def path107(m,x,y,w,l,d,t='soil'):
 patch98(m,x,y,w*.50,l*.50,.212,t,min(d,3),177)
# Haulage station exterior architecture. Handcart/container shapes
# are static visual cues, no engineering, mechanism or operation.
def cart108(m,x,y,d,t='stone',angle=0):
 q=Mesh(10801);z=.57
 q.box((0,0,z),(1.7,.87,.14),'cutwood')
 q.box((0,.41,z+.18),(1.7,.08,.40),'cutwood')
 q.box((0,-.41,z+.18),(1.7,.08,.40),'cutwood')
 q.box((-.81,0,z+.18),(.09,.87,.40),'cutwood')
 q.box((.81,0,z+.18),(.09,.87,.40),'cutwood')
 # Opaque static wooden wheels, silhouettes only.
 N=10 if d>=5 else 6 if d>=2 else 4
 for yy in [-.53,.53]:
  cx=.10;cz=.45;r=.34
  q.poly([(cx+r*math.cos(i*TAU/N),yy,cz+r*math.sin(i*TAU/N)) for i in range(N)],'bark')
  if d>=2:
   Y=yy+(.018 if yy>0 else -.018)
   q.poly([(cx+r*.77*math.cos(i*TAU/N),Y,cz+r*.77*math.sin(i*TAU/N)) for i in range(N)],'cutwood')
 q.box((0,0,.84),(1.25,.67,.12),t)
 if d>=2:
  for i in range(2):q.rock((-.35+i*.66,0,.93),(.43,.42,.23),t,5)
 c,s=math.cos(angle),math.sin(angle);q.v=[(a*c-b*s,a*s+b*c,z) for a,b,z in q.v];move(m,q,x,y)
def cartfar108(m,x,y,d,t='stone',angle=0):
 # Far cart keeps the loading silhouette using one box and wheel planes.
 if d>=2:cart108(m,x,y,d,t,angle);return
 q=Mesh(10804);q.box((0,0,.58),(1.65,.9,.45),t)
 for Y in [-.52,.52]:
  q.poly([(.10+.34*math.cos(i*TAU/4),Y,.45+.34*math.sin(i*TAU/4)) for i in range(4)],'bark')
 c,s=math.cos(angle),math.sin(angle);q.v=[(a*c-b*s,a*s+b*c,z) for a,b,z in q.v];move(m,q,x,y)
def loadyard108(m,x,y,w,l,d,t='soil'):
 # Wide visible road/yard apron with low stone or timber edging.
 patch98(m,x,y,w*.5,l*.5,.213,t,min(d,3),881)
 if d>=2:
  for xx in [-w*.45,w*.45]:
   m.box((x+xx,y,.29),(.18,l*.92,.15),'stone')
def loading108(m,x,y,w,l,d,z=.45,t='cutwood'):
 m.box((x,y,z*.5),(w,l,z),t)
 if d>=2:
  for xx in [-w*.45,w*.45]:m.box((x+xx,y,z+.035),(.12,l,.07),'bark')
  for yy in [-l*.42,l*.42]:m.box((x,y+yy,z+.035),(w,.10,.07),'bark')
  if d>=5:
   for i in range(3):m.box((x,y-l*.30+i*l*.30,z+.015),(w,.06,.03),'bark')
def stack108(m,x,y,w,l,h,d,t='stone'):
 # Inert stacked stone block forms with stepped level silhouettes.
 m.box((x,y,.22+h*.23),(w,l,h*.46),t)
 m.box((x-w*.06,y,.22+h*.66),(w*.78,l*.86,h*.38),t)
 if d>=2:
  for xx in [-w*.22,w*.22]:m.poly([(x+xx,y-l*.503,.23),(x+xx+.025,y-l*.503,.23),(x+xx+.025,y-l*.503,.22+h*.46),(x+xx,y-l*.503,.22+h*.46)],'coal' if t!='coal' else 'stone')
# Ore preparation works: generic architectural exterior silhouettes,
# closed storage and material courtyards. No functional process machinery,
# treatment chemistry, operational systems or engineering instructions.
def workshop109(m,x,y,w,l,h,rh,d,frame,damage,t='stone',roof='thatch',kind='gable',z=.24,doors=2,angle=0):
 q=Mesh(10901)
 depot104(q,0,0,w,l,h,rh,d,frame,damage,t,roof,'gable' if kind=='monitor' else kind,z,0,doors)
 if kind=='monitor' and not frame:
  # Closed raised roof monitor silhouette only, decorative small
  # black shutter faces and single ridge cap above hall.
  Q=z+h+rh*.60;W=w*.54;L=l*.29
  q.box((0,0,Q+.43),(W,L,.86),t)
  roof_gable(q,W+.18,L+.20,Q+.86,rh*.36,min(d,3),damage,roof)
  gable_ends(q,W,L,Q+.86,rh*.36,t)
  if d>=2:
   q.poly([(-W*.42,-L*.505,Q+.18),(W*.42,-L*.505,Q+.18),(W*.42,-L*.505,Q+.54),(-W*.42,-L*.505,Q+.54)],'coal')
   if d>=5:
    for xx in [-W*.25,0,W*.25]:q.box((xx,-L*.512,Q+.35),(.08,.10,.42),'bark')
 if not frame and d>=2:
  # Opaque side inset facades, vertical timber/masonry rhythm.
  for i in range(3 if d>=5 else 2):
   YY=-l*.37+i*l*.37 if d>=5 else -l*.28+i*l*.56
   q.box((w*.513,YY,z+h*.5),(.15,.13,h*.90),'stone' if t in ('stone','mud','coal') else 'bark')
 c,s=math.cos(angle),math.sin(angle);q.v=[(a*c-b*s,a*s+b*c,zz) for a,b,zz in q.v];move(m,q,x,y)
def cylinder109(m,x,y,r,h,d,frame,damage,t='stone',roof='thatch'):
 # Closed circular material-store shell, broad conical roof cap.
 N=14 if d>=5 else 10 if d>=2 else 6
 if frame:
  for i in range(N):
   a=i*TAU/N;X=x+r*math.cos(a);Y=y+r*math.sin(a)
   m.rod((X,Y,.24),(X,Y,h+.24),.09,'bark',4,.8,1,0)
  return
 for i in range(N):
  j=(i+1)%N;a=i*TAU/N;b=j*TAU/N
  A=(x+r*math.cos(a),y+r*math.sin(a));B=(x+r*math.cos(b),y+r*math.sin(b))
  m.poly([(A[0],A[1],.24),(B[0],B[1],.24),(B[0],B[1],h+.24),(A[0],A[1],h+.24)],t)
  if not damage or i!=1:m.poly([(x+r*1.05*math.cos(a),y+r*1.05*math.sin(a),h+.27),(x+r*1.05*math.cos(b),y+r*1.05*math.sin(b),h+.27),(x,y,h+.27+r*.52)],roof)
 if d>=2:
  closed_door96(m,x,y-r*.98,.24,.85,min(h*.62,1.7),min(d,3),'bark')
  if d>=5:
   for a in [0,PI*.5,PI,PI*1.5]:
    X=x+r*math.cos(a);Y=y+r*math.sin(a)
    m.box((X,Y,h*.50+.24),(.11,.11,h*.90),'bark' if t=='cutwood' else 'stone')
def corridor109(m,x,y,w,l,h,d,frame,damage,t='cutwood',roof='thatch'):
 # Small closed connecting lower wing with raised roof, exterior only.
 depot104(m,x,y,w,l,h,.18,d,frame,damage,t,roof,'flat',.24,0,1)
def courtyard109(m,x,y,w,l,d,t='soil'):
 patch98(m,x,y,w*.50,l*.50,.215,t,min(d,3),109)
 if d>=2:
  for xx in [-w*.44,w*.44]:m.box((x+xx,y,.29),(.17,l*.82,.17),'stone')
# Mine safety stations: exterior check-in and shelter architecture,
# abstract non-operational marker signs, open meeting areas and
# site context only. No mine safety procedure or functional engineering.
def marker110(m,x,y,z,d,t='cutwood'):
 # Generic decorative marker sign, no legible or instructional symbol.
 if d>=2:
  m.box((x,y,z*.5),(.13,.13,z),'bark')
  m.box((x,y,z-.10),(.68,.12,.52),t)
  if d>=5:
   m.poly([(x-.21,y-.065,z-.24),(x+.21,y-.065,z-.24),(x+.21,y-.065,z),(x-.21,y-.065,z)],'coal')
 else:
  m.poly([(x-.055,y,.22),(x+.055,y,.22),(x+.055,y,z),(x-.055,y,z)],'bark')
  m.poly([(x-.31,y-.01,z-.38),(x+.31,y-.01,z-.38),(x+.31,y-.01,z+.08),(x-.31,y-.01,z+.08)],t)
def assembly110(m,x,y,w,l,d,t='soil'):
 # Open marked courtyard apron with a small resting bench; signs
 # are purely decorative, not evacuation route specifications.
 patch98(m,x,y,w*.50,l*.50,.215,t,min(d,3),110)
 if d>=2:
  bench86(m,x-w*.23,y+l*.23,w*.27,min(d,3))
  marker110(m,x+w*.35,y-l*.24,1.45,min(d,3),'snow')
 else:marker110(m,x+w*.35,y-l*.24,1.45,1,'snow')
def safety110(m,x,y,w,l,h,rh,d,frame,damage,t='cutwood',roof='thatch',kind='gable',z=.24,angle=0):
 q=Mesh(11001);depot104(q,0,0,w,l,h,rh,d,frame,damage,t,roof,kind,z,0,2)
 if not frame:
  # Front window shapes are opaque and small, giving a check-in
  # office appearance, no interior represented.
  for xx in ([-w*.41,w*.41] if w>=6 else []):
   ZZ=z+h*.52
   q.poly([(xx-.26,-l*.510,ZZ),(xx+.26,-l*.510,ZZ),(xx+.26,-l*.510,ZZ+.48),(xx-.26,-l*.510,ZZ+.48)],'coal')
   if d>=2:q.box((xx,-l*.525,ZZ-.04),(.60,.13,.10),'cutwood')
  if w<6:
   ZZ=z+h*.45;X=w*.509
   q.poly([(X,-.36,ZZ),(X,.36,ZZ),(X,.36,ZZ+.51),(X,-.36,ZZ+.51)],'coal')
   if d>=2:q.box((X+.035,0,ZZ-.04),(.13,.82,.10),'cutwood')
  if d>=5:
   for xx in [-w*.48,w*.48]:q.box((xx,-l*.519,z+h*.5),(.11,.10,h),'bark' if t=='cutwood' else 'stone')
 c,s=math.cos(angle),math.sin(angle);q.v=[(a*c-b*s,a*s+b*c,zz) for a,b,zz in q.v];move(m,q,x,y)
def checkcanopy110(m,x,y,w,l,h,d,frame,damage,roof='thatch',z=.24):
 camp_canopy101(m,x,y,w,l,h,d,frame,damage,roof,True)
 if not frame and d>=2:
  # Narrow static bench outline on sheltered side.
  bench86(m,x,y+l*.26,w*.72,min(d,3))
# Civic community office exterior architecture. No governance, medical
# or emergency operations, interior layouts or simulation systems.
def office111(m,x,y,w,l,h,rh,d,frame,damage,t='stone',roof='tile',kind='hip',z=.24,floors=1,bays=5,angle=0,public=False):
 q=Mesh(11101);FH=h/floors
 if frame:
  for f in range(floors):
   Z=z+f*FH
   # Bounded visual framing: six posts and four perimeter members
   # per floor, without redundant duplicate horizontal floor beams.
   for yy in [-l*.47,l*.47]:
    for xx in [-w*.47,0,w*.47]:q.box((xx,yy,Z+FH*.5),(.15,.15,FH),'bark')
    q.box((0,yy,Z+FH-.08),(w*.96,.15,.15),'bark')
   for xx in [-w*.47,w*.47]:q.box((xx,0,Z+FH-.08),(.15,l*.94,.15),'bark')
 else:
  q.box((0,0,z+h*.5),(w,l,h),t)
  Z=z+h
  if kind=='hip':hipped(q,0,0,w+.36,l+.36,Z,rh,roof,min(d,4),damage)
  elif kind=='flat':
   q.box(((-w*.10 if damage else 0),0,Z+.10),(w*(.79 if damage else 1.04),l*1.05,.21),roof)
   if d>=2:
    q.box((0,l*.48,Z+.28),(w,.15,.25),t)
    for xx in [-w*.48,w*.48]:q.box((xx,0,Z+.28),(.15,l,.25),t)
  elif kind=='shed':
   q.poly([(-w/2,-l/2,Z),(w/2,-l/2,Z),(w/2,-l/2,Z+rh),(-w/2,-l/2,Z+rh)],t)
   for xx in [-w/2,w/2]:q.poly([(xx,-l/2,Z),(xx,l/2,Z),(xx,-l/2,Z+rh)],t)
   X=w*.3 if damage else w*.54
   q.poly([(-w*.54,-l*.55,Z+rh+.04),(X,-l*.55,Z+rh+.04),(X,l*.55,Z-.04),(-w*.54,l*.55,Z-.04)],roof)
  else:
   roof_gable(q,w+.36,l+.36,Z,rh,min(d,4),damage,roof);gable_ends(q,w,l,Z,rh,t)
  # Opaque civic façade windows and entrance. Bounded separate
  # pane silhouettes, no interior glass or lighting.
  N=bays if d>=2 else min(bays,3)
  for f in range(floors):
   base=z+FH*f
   for i in range(N):
    xx=-w*.41+w*.82*i/max(1,N-1)
    if f==0 and i==N//2:continue
    ww=min(1.12,w*.50/N);hh=min(.90,FH*.44);zz=base+FH*.48
    if public and f==0 and min(abs(xx-w*.30),abs(xx+w*.30))<min(1.25,w*.14)*.50+ww*.50+.06:continue
    q.poly([(xx-ww*.5,-l*.505,zz-hh*.5),(xx+ww*.5,-l*.505,zz-hh*.5),(xx+ww*.5,-l*.505,zz+hh*.5),(xx-ww*.5,-l*.505,zz+hh*.5)],'coal')
    if d>=2:
     if d>=5:q.box((xx,-l*.520,zz-hh*.52),(ww+.13,.14,.11),'stone' if t!='cutwood' else 'cutwood')
     else:
      Y=-l*.513;Z1=zz-hh*.52
      q.poly([(xx-(ww+.13)*.5,Y,Z1-.055),(xx+(ww+.13)*.5,Y,Z1-.055),(xx+(ww+.13)*.5,Y,Z1+.055),(xx-(ww+.13)*.5,Y,Z1+.055)],'stone' if t!='cutwood' else 'cutwood')
     if d>=5:
      q.poly([(xx-.028,-l*.522,zz-hh*.5),(xx+.028,-l*.522,zz-hh*.5),(xx+.028,-l*.522,zz+hh*.5),(xx-.028,-l*.522,zz+hh*.5)],'copper' if t!='cutwood' else 'bark')
   if d>=2:
    for yy in [-l*.25,l*.25]:
     xx=w*.505;zz=base+FH*.49
     q.poly([(xx,yy-.32,zz-.34),(xx,yy+.32,zz-.34),(xx,yy+.32,zz+.34),(xx,yy-.32,zz+.34)],'coal')
    if f>0:q.box((0,-l*.511,base-.05),(w,.13,.12),'stone')
  closed_door96(q,0,-l*.510,z,min(w*.18,1.75),min(FH*.80,2.0),min(d,3),'cutwood')
  if d>=2:
   plaque81(q,0,-l*.519,z+FH*.89,min(1.75,w*.25),min(d,3))
   for xx in [-w*.46,w*.46]:q.box((xx,-l*.513,z+h*.5),(.12,.13,h),'bark' if t=='cutwood' else 'stone')
  if damage:q.box((w*.36,-l*.42,z+.13),(.45,.50,.24),'stone',yaw=.2)
 c,s=math.cos(angle),math.sin(angle);q.v=[(a*c-b*s,a*s+b*c,zz) for a,b,zz in q.v];move(m,q,x,y)
def civicplaza111(m,x,y,w,l,d,t='stone'):
 # Separate civic plaza surface with minimal bounded path texture.
 m.box((x,y,.242),(w,l,.085),t)
 if d>=2:
  for xx in [-w*.42,w*.42]:m.box((x+xx,y-l*.36,.40),(.34,.34,.28),'stone')
  if d>=5:
   for yy in [-l*.28,l*.28]:m.poly([(x-w*.40,y+yy,.288),(x+w*.40,y+yy,.288),(x+w*.40,y+yy+.055,.288),(x-w*.40,y+yy+.055,.288)],'copper')
def flag111(m,x,y,d,t='reed',h=3.0):
 # Abstract civic pennant in coherent palette, no real flag or text.
 if d>=2:m.rod((x,y,.24),(x,y,h),.065,'bark',4,.90,1,0)
 else:m.poly([(x-.045,y,.24),(x+.045,y,.24),(x+.045,y,h),(x-.045,y,h)],'bark')
 m.poly([(x,y,h),(x+1.0,y+.14,h-.10),(x+.82,y+.14,h-.64),(x,y,h-.54)],t)
# Records hall exterior architecture: enclosed archive civic shells,
# narrow opaque high windows, varied storage wings and public entrances.
# No records data, governance, interior layouts or gameplay.
def archive112(m,x,y,w,l,h,rh,d,frame,damage,t='stone',roof='tile',kind='hip',z=.24,floors=1,bays=4,angle=0):
 q=Mesh(11201);FH=h/floors
 if frame:
  for f in range(floors):
   Z=z+f*FH
   for yy in [-l*.47,l*.47]:
    for xx in [-w*.47,0,w*.47]:q.box((xx,yy,Z+FH*.5),(.15,.15,FH),'bark')
    q.box((0,yy,Z+FH-.075),(w*.95,.15,.15),'bark')
   for xx in [-w*.47,w*.47]:q.box((xx,0,Z+FH-.075),(.15,l*.94,.15),'bark')
 else:
  q.box((0,0,z+h*.5),(w,l,h),t);Z=z+h
  if kind=='hip':hipped(q,0,0,w+.36,l+.36,Z,rh,roof,min(d,4),damage)
  elif kind=='flat':
   q.box(((-w*.10 if damage else 0),0,Z+.11),(w*(.79 if damage else 1.04),l*1.06,.22),roof)
   if d>=2:q.box((0,l*.48,Z+.29),(w,.15,.25),t)
  elif kind=='barrel':
   # Closed barrel-vault silhouette, exterior only.
   N=8 if d>=5 else 5 if d>=2 else 3
   for i in range(N):
    a=PI*i/N;b=PI*(i+1)/N
    if damage and i==2:continue
    q.poly([(-w*.53,l*.53*math.cos(a),Z+rh*math.sin(a)),(w*.53,l*.53*math.cos(a),Z+rh*math.sin(a)),(w*.53,l*.53*math.cos(b),Z+rh*math.sin(b)),(-w*.53,l*.53*math.cos(b),Z+rh*math.sin(b))],roof)
   for xx in [-w*.5,w*.5]:q.poly([(xx,l*.50*math.cos(i*PI/N),Z+rh*math.sin(i*PI/N)) for i in range(N+1)],t)
  elif kind=='monitor':
   roof_gable(q,w+.35,l+.35,Z,rh,min(d,3),damage,roof);gable_ends(q,w,l,Z,rh,t)
   W=w*.48;L=l*.31;ZZ=Z+rh*.61
   q.box((0,0,ZZ+.39),(W,L,.78),t)
   roof_gable(q,W+.18,L+.18,ZZ+.78,rh*.35,min(d,3),damage,roof);gable_ends(q,W,L,ZZ+.78,rh*.35,t)
   if d>=2:q.poly([(-W*.37,-L*.505,ZZ+.16),(W*.37,-L*.505,ZZ+.16),(W*.37,-L*.505,ZZ+.48),(-W*.37,-L*.505,ZZ+.48)],'coal')
  else:roof_gable(q,w+.36,l+.36,Z,rh,min(d,4),damage,roof);gable_ends(q,w,l,Z,rh,t)
  N=bays if d>=2 else min(bays,3)
  # High small recessed-looking windows: archive rather than office
  # frontage. Keep solid walls and broad stone doorway.
  for f in range(floors):
   base=z+FH*f
   for i in range(N):
    xx=-w*.37+w*.74*i/max(1,N-1)
    ww=min(.75,w*.38/N);hh=min(.72,FH*.34);zz=base+FH*.67
    q.poly([(xx-ww*.50,-l*.505,zz-hh*.5),(xx+ww*.50,-l*.505,zz-hh*.5),(xx+ww*.50,-l*.505,zz+hh*.5),(xx-ww*.50,-l*.505,zz+hh*.5)],'coal')
    if d>=5:q.box((xx,-l*.520,zz-hh*.53),(ww+.13,.13,.09),'stone')
    elif d>=2:
     Y=-l*.513;Z1=zz-hh*.53
     q.poly([(xx-(ww+.13)*.5,Y,Z1-.045),(xx+(ww+.13)*.5,Y,Z1-.045),(xx+(ww+.13)*.5,Y,Z1+.045),(xx-(ww+.13)*.5,Y,Z1+.045)],'stone')
   if d>=2:
    for yy in [-l*.27,l*.27]:
     xx=w*.505;zz=base+FH*.67
     q.poly([(xx,yy-.27,zz-.28),(xx,yy+.27,zz-.28),(xx,yy+.27,zz+.28),(xx,yy-.27,zz+.28)],'coal')
    if f>0:q.box((0,-l*.510,base-.045),(w,.13,.13),'stone')
  closed_door96(q,0,-l*.513,z,min(w*.23,2.1),min(FH*.76,2.15),min(d,3),'cutwood')
  if d>=2:
   plaque81(q,0,-l*.519,z+FH*.91,min(1.9,w*.26),min(d,3))
   for xx in [-w*.46,w*.46]:q.box((xx,-l*.513,z+h*.50),(.15,.13,h),'stone' if t!='cutwood' else 'bark')
  if damage:q.box((w*.35,-l*.42,z+.13),(.42,.50,.25),'stone',yaw=.21)
 if angle:
  c,s=math.cos(angle),math.sin(angle);q.v=[(a*c-b*s,a*s+b*c,zz) for a,b,zz in q.v]
 move(m,q,x,y)
def archiveporch112(m,x,y,w,l,h,d,frame,damage,t='stone',roof='tile'):
 # Thick public entrance portico with deliberately wider roof and
 # opaque pediment geometry, no structural engineering claim.
 Q=Mesh(1125)
 n=3 if d>=2 else 2
 for i in range(n):
  X=-w*.43+w*.86*i/(n-1)
  if d>=2:Q.box((X,-l*.41,.24+h*.5),(.25,.25,h),t)
  else:Q.poly([(X-.09,-l*.41,.24),(X+.09,-l*.41,.24),(X+.09,-l*.41,.24+h),(X-.09,-l*.41,.24+h)],t)
 if not frame:
  roof_gable(Q,w+.20,l+.20,.24+h,.62,min(d,3),damage,roof)
  gable_ends(Q,w,l,.24+h,.62,t)
 Q.box((0,0,.30),(w,l,.15),t)
 move(m,Q,x,y)
# Public service center exterior art. Public-facing covered reception,
# multiple civic entrances and open courts. No operational systems.
def arcade113(m,x,y,w,l,h,d,frame,damage,t='stone',roof='tile',kind='hip',angle=0,z=.24):
 q=Mesh(11301)
 if not frame:q.box((0,0,z+.045),(w,l,.09),t)
 N=5 if d>=5 else 3 if d>=2 else 2
 for i in range(N):
  X=-w*.44+w*.88*i/(N-1)
  for Y in [-l*.43,l*.43] if d>=2 else [-l*.43]:
   if d>=2:q.box((X,Y,z+h*.5),(.19,.19,h),t)
   else:q.poly([(X-.08,Y,z),(X+.08,Y,z),(X+.08,Y,z+h),(X-.08,Y,z+h)],t)
 if d==1:
  for X in [-w*.44,w*.44]:
   q.poly([(X-.08,l*.43,z),(X+.08,l*.43,z),(X+.08,l*.43,z+h),(X-.08,l*.43,z+h)],t)
 if not frame:
  if kind=='flat':q.box(((-w*.09 if damage else 0),0,z+h+.10),(w*(.80 if damage else 1.04),l*1.06,.20),roof)
  elif kind=='gable':
   roof_gable(q,w+.2,l+.25,z+h,l*.18,min(d,3),damage,roof)
   gable_ends(q,w,l,z+h,l*.18,t)
  else:hipped(q,0,0,w+.22,l+.23,z+h,l*.18,roof,min(d,3),damage)
 if d>=2 and not frame:
  for X in [-w*.40,w*.40]:q.box((X,0,z+.48),(.38,l*.55,.12),'cutwood')
 c,s=math.cos(angle),math.sin(angle);q.v=[(a*c-b*s,a*s+b*c,h1) for a,b,h1 in q.v];move(m,q,x,y)
def service113(m,x,y,w,l,h,rh,d,frame,damage,t='stone',roof='tile',kind='hip',z=.24,floors=1,bays=5,angle=0):
 # Shared office-derived public facade, with wide public-facing entrance
 # surface and side ornamental columns, no real interiors.
 q=Mesh(11311);office111(q,0,0,w,l,h,rh,d,frame,damage,t,roof,kind,z,floors,bays,0,True)
 if not frame:
  # A second set of opaque public entrance panels is placed
  # away from the central door and below facade windows.
  for xx in [-w*.30,w*.30]:
   W=min(1.25,w*.14);H=min(1.75,h/floors*.74)
   q.poly([(xx-W*.50,-l*.515,z),(xx+W*.50,-l*.515,z),(xx+W*.50,-l*.515,z+H),(xx-W*.50,-l*.515,z+H)],'cutwood')
   if d>=5:q.box((xx,-l*.527,z+H+.03),(W+.19,.15,.10),'stone')
 c,s=math.cos(angle),math.sin(angle);q.v=[(a*c-b*s,a*s+b*c,zz) for a,b,zz in q.v];move(m,q,x,y)
def arrival113(m,x,y,w,l,d,t='stone'):
 # Broad public arrival courtyard, side planting beds and
 # resting benches, generic abstract accessibility art only.
 civicplaza111(m,x,y,w,l,min(d,3),t)
 if d>=2:
  for xx in [-w*.31,w*.31]:bench86(m,x+xx,y+l*.26,w*.20,min(d,3))
# Inspection office exterior art: compact civic check-in halls,
# observation windows, generic outdoor sample tables and plazas.
# No real inspection processes, healthcare, engineering or gameplay.
def bay114(m,x,y,w,l,h,d,frame,damage,t='stone',roof='tile',kind='flat',angle=0):
 q=Mesh(11401);q.box((0,0,.28),(w,l,.16),t)
 for X in [-w*.44,w*.44]:
  for Y in [-l*.43,l*.43]:
   if d>=2:q.box((X,Y,.24+h*.5),(.17,.17,h),'bark' if t=='cutwood' else 'stone')
   else:q.poly([(X-.07,Y,.24),(X+.07,Y,.24),(X+.07,Y,.24+h),(X-.07,Y,.24+h)],t)
 if not frame:
  if kind=='gable':
   roof_gable(q,w+.25,l+.25,.24+h,l*.20,min(d,3),damage,roof)
   gable_ends(q,w,l,.24+h,l*.20,t)
  elif kind=='hip':hipped(q,0,0,w+.25,l+.25,.24+h,l*.18,roof,min(d,3),damage)
  else:q.box(((-w*.10 if damage else 0),0,.24+h+.08),(w*(.78 if damage else 1.04),l*1.05,.16),roof)
  if d>=2:
   tray102(q,0,.3,w*.64,1.05,min(d,3),'cutwood',.72)
 c,s=math.cos(angle),math.sin(angle);q.v=[(a*c-b*s,a*s+b*c,zz) for a,b,zz in q.v];move(m,q,x,y)
def observation114(m,x,y,w,l,h,rh,d,frame,damage,t='stone',roof='tile',kind='hip',z=.24,floors=1,bays=3,angle=0):
 q=Mesh(11403)
 office111(q,0,0,w,l,h,rh,d,frame,damage,t,roof,kind,z,floors,bays)
 if not frame and d>=2:
  # Broad opaque side bay facade, abstract observation pane,
  # not real instrumentation or room layout.
  Y=-l*.03;Z=z+(h/floors)*.63;X=w*.508
  q.poly([(X,Y-.53,Z-.23),(X,Y+.53,Z-.23),(X,Y+.53,Z+.23),(X,Y-.53,Z+.23)],'iron')
  if d>=5:
   q.box((X+.04,Y,Z-.26),(.14,1.18,.10),'stone' if t!='cutwood' else 'cutwood')
 c,s=math.cos(angle),math.sin(angle);q.v=[(a*c-b*s,a*s+b*c,zz) for a,b,zz in q.v];move(m,q,x,y)
def fore114(m,x,y,w,l,d,t='stone'):
 civicplaza111(m,x,y,w,l,min(d,3),t)
 if d>=2:
  marker110(m,x+w*.40,y-l*.30,1.5,min(d,3),'snow')
 else:marker110(m,x+w*.40,y-l*.30,1.5,1,'snow')
# Coastal raised housing exterior art only, distinct biome material and
# raised silhouette; not an engineering certification or gameplay rules.
def coast121(m,w,l,k,d):
 f=[.31,.26,.26,.30,.47,.32,.30,.52,.29,.27][k]
 seam=l*(f-.5);m.box((0,-l*(1-f)*.5,.055),(w,l*f,.11),'water')
 t=['soil','moss','copper','coal','mud','stone','soil','mud','stone','stone'][k]
 m.box((0,l*f*.5,.12),(w,l*(1-f),.24),t)
 for i in range(4 if d>=5 else 2 if d>=2 else 1):
  N=4 if d>=5 else 2 if d>=2 else 1;X=-w*.42+w*.84*(i+.5)/N
  patch98(m,X,seam+.22,w*.10,.55,.245,'sand' if k in (0,2,6) else 'moss' if k in (1,4,7) else 'stone',min(d,3),121+i+k)
  if d>=2 and k in (3,5,8):m.rock((X,seam+.25,.34),(.65,.48,.37),'coal' if k==3 else 'stone',5)
def raised121(m,x,y,w,l,z,h,rh,d,frame,damage,t='cutwood',roof='thatch',kind='gable',angles=0,foot='bark',porch=1.3,rails=True):
 q=Mesh(1210)
 # Static exterior supports and floor, no required gameplay structure specs.
 for X in [-w*.40,w*.40]:
  for Y in [-l*.39,l*.39]:
   if d>=2:q.box((X,Y,z*.51),(.26,.26,z),'stone' if foot=='stone' else 'bark')
   else:
    q.poly([(X-.12,Y,.13),(X+.12,Y,.13),(X+.12,Y,z),(X-.12,Y,z)],foot)
    q.poly([(X,Y-.12,.13),(X,Y+.12,.13),(X,Y+.12,z),(X,Y-.12,z)],foot)
 if d>=5 and z>1:
  for X in [-w*.40,w*.40]:q.box((X,0,z*.51),(.23,.23,z),foot)
 if not frame:
  q.box((0,-porch*.46,z-.08),(w*1.10,l+porch,.16),'cutwood' if foot!='stone' else 'stone')
 hut96(q,0,0,w,l,h,rh,d,frame,damage,t,roof,kind,z)
 if not frame:
  # Opaque household facade window panels with plank shutters.
  if d>=2:
   for X in [-w*.29,w*.29]:
    Y=-l*.512;Z=z+h*.54;W=min(.43,w*.075);H=min(.43,h*.18)
    q.poly([(X-W,Y,Z-H),(X+W,Y,Z-H),(X+W,Y,Z+H),(X-W,Y,Z+H)],'coal')
    if d>=5:
     for xx in [X-W-.11,X+W+.11]:q.box((xx,Y-.018,Z),(.19,.07,H*2),'cutwood')
     q.box((X,Y-.035,Z-H-.035),(W*2+.20,.14,.08),'stone' if foot=='stone' else 'cutwood')
  if d>=2:
   for i in range(4 if d>=5 else 3):
    N=4 if d>=5 else 3;Y=-l*.5-porch-.15-i*.26;H=z*(N-i)/N
    q.box((0,Y,H*.50),(.98,.30,H),'stone' if foot=='stone' else 'cutwood')
   if rails:
    for X in [-w*.49,w*.49]:
     for Y in [-l*.5-porch,-l*.5+.1]:q.box((X,Y,z+.42),(.11,.11,.84),'bark' if foot!='stone' else 'stone')
     q.box((X,-l*.5-porch*.48,z+.79),(.12,porch+.14,.12),'cutwood' if foot!='stone' else 'stone')
    for X in [-w*.29,w*.29]:q.box((X,-l*.5-porch,z+.40),(.11,.11,.80),'cutwood')
    for X in [-w*.36,w*.36]:q.box((X,-l*.5-porch,z+.76),(w*.27,.11,.12),'cutwood')
  else:q.box((0,-l*.5-porch-.34,z*.40),(.95,.76,z*.75),'cutwood')
 c,s=math.cos(angles),math.sin(angles);q.v=[(a*c-b*s,a*s+b*c,zz) for a,b,zz in q.v];move(m,q,x,y)
def palm121(m,x,y,d,h=3.8):
 # Generic contextual palm silhouette, not a distinct catalog asset.
 m.rod((x,y,.24),(x+.17,y-.08,h),.10,'bark',5 if d>=2 else 4,.6,2 if d>=5 else 1,.015)
 for i in range(7 if d>=5 else 5 if d>=2 else 3):
  a=i*TAU/(7 if d>=5 else 5 if d>=2 else 3)
  m.leaf((x+.17,y-.08,h),(x+.17+1.20*math.cos(a),y-.08+1.20*math.sin(a),h-.40),.34,'moss')
# Storm-resistant named catalog houses: visual civilian exterior only.
# No actual hazard protection, structural design or engineering certification.
def house122(m,x,y,w,l,h,rh,d,frame,damage,t='cutwood',roof='tile',kind='hip',angle=0,z=.39,shutters=True):
 q=Mesh(122)
 q.box((0,0,(z+.20)*.50),(w*1.06,l*1.06,z-.20),'stone')
 hut96(q,0,0,w,l,h,rh,d,frame,damage,t,roof,kind,z)
 if not frame:
  # Exterior opaque window and painted shutter art; no real hazard claims.
  if d>=2:
   for X in [-w*.29,w*.29]:
    Y=-l*.515;Z=z+h*.56;W=.42;H=.37
    q.poly([(X-W,Y,Z-H),(X+W,Y,Z-H),(X+W,Y,Z+H),(X-W,Y,Z+H)],'coal')
    if shutters:
     for XX in [X-W-.14,X+W+.14]:
      if d>=5:q.box((XX,Y-.035,Z),(.24,.08,H*2),'cutwood')
      else:q.poly([(XX-.11,Y-.001,Z-H),(XX+.11,Y-.001,Z-H),(XX+.11,Y-.001,Z+H),(XX-.11,Y-.001,Z+H)],'cutwood')
   Y=-l*.54
   q.box((0,Y,z-.10),(1.35,.45,.20),'stone')
   if d>=5:
    for YY in [-l*.25,l*.25]:
     X=w*.512;ZZ=z+h*.60
     q.poly([(X,YY-.35,ZZ-.37),(X,YY+.35,ZZ-.37),(X,YY+.35,ZZ+.37),(X,YY-.35,ZZ+.37)],'coal')
   if damage:q.box((w*.24,-l*.54,z-.12),(.42,.38,.26),'stone',yaw=.4)
 c,s=math.cos(angle),math.sin(angle);q.v=[(a*c-b*s,a*s+b*c,zz) for a,b,zz in q.v];move(m,q,x,y)
def porch122(m,x,y,w,l,h,d,frame,damage,t='cutwood',roof='tile',kind='hip',angle=0):
 q=Mesh(1261)
 if not frame:q.box((0,0,.30),(w,l,.17),'stone' if t=='stone' else 'cutwood')
 for X in [-w*.42,w*.42]:
  for Y in [-l*.40,l*.40]:
   if d>=2:q.box((X,Y,.39+h*.5),(.17,.17,h),t)
   else:q.poly([(X-.08,Y,.39),(X+.08,Y,.39),(X+.08,Y,.39+h),(X-.08,Y,.39+h)],t)
 if not frame:
  if kind=='hip':hipped(q,0,0,w+.22,l+.22,.39+h,l*.22,roof,min(d,3),damage)
  elif kind=='gable':roof_gable(q,w+.25,l+.25,.39+h,l*.23,min(d,3),damage,roof);gable_ends(q,w,l,.39+h,l*.23,t)
  else:q.box((0,0,.39+h+.09),(w*(.75 if damage else 1.05),l*1.05,.18),roof)
 c,s=math.cos(angle),math.sin(angle);q.v=[(a*c-b*s,a*s+b*c,zz) for a,b,zz in q.v];move(m,q,x,y)
plans={154: [8.4, 4.6, 2.5, 1.4, 0.39, 'mud', 'thatch', 'hip', 'wall'], 155: [6.6, 4.2, 2.7, 1.7, 0.33, 'cutwood', 'tile', 'gable', 'porch'], 156: [6.5, 4.7, 2.2, 1.2, 0.52, 'stone', 'moss', 'gable', 'turf'], 157: [5.2, 4.5, 1.6, 2.3, 0.2, 'snow', 'snow', 'dome', 'tunnel'], 158: [6.9, 4.6, 2.4, 1.7, 1.65, 'cutwood', 'tin', 'gable', 'pile'], 159: [5.2, 3.8, 2.5, 1.4, 0.86, 'iron', 'tin', 'gable', 'mast'], 160: [11.7, 5.4, 3.1, 2.5, 0.63, 'bark', 'tin', 'gable', 'hall'], 161: [6.4, 4.9, 2.8, 1.6, 0.48, 'coal', 'tile', 'hip', 'buttress'], 162: [6.8, 4.3, 2.5, 2.4, 0.45, 'stone', 'tin', 'gable', 'stack'], 163: [7.4, 4.5, 2.7, 1.4, 0.34, 'copper', 'tile', 'hip', 'vents'], 164: [5.7, 4.2, 2.6, 1.2, 0.72, 'stone', 'tin', 'hip', 'screen'], 165: [7.6, 4.9, 2.75, 0.1, 0.63, 'stone', 'tin', 'flat', 'upper'], 166: [4.3, 3.4, 1.8, 1.75, 0.22, 'cord', 'thatch', 'cone', 'camp'], 167: [5.8, 3.8, 2.45, 1.2, 0.19, 'cutwood', 'thatch', 'open', 'sort'], 168: [4.7, 3.7, 2.4, 1.45, 0.37, 'mud', 'tile', 'gable', 'bins'], 169: [5.3, 3.5, 2.3, 1.2, 0.25, 'reed', 'thatch', 'hip', 'loom'], 170: [7.7, 4.8, 3.0, 1.9, 0.56, 'cutwood', 'tile', 'gable', 'store'], 171: [4.8, 3.9, 2.2, 1.7, 0.21, 'cord', 'cord', 'hip', 'camp'], 172: [5.1, 3.6, 2.2, 1.35, 0.22, 'stone', 'tin', 'open', 'bins'], 173: [5.4, 3.7, 2.3, 1.18, 0.31, 'cutwood', 'tin', 'hip', 'basin'], 174: [6.9, 3.75, 2.7, 1.38, 0.35, 'bark', 'thatch', 'open', 'dry'], 175: [4.6, 4.1, 2.6, 1.55, 0.31, 'stone', 'tile', 'gable', 'bench'], 176: [5.9, 3.9, 2.35, 1.9, 0.44, 'bark', 'thatch', 'gable', 'porch'], 177: [4.9, 3.8, 2.4, 1.4, 0.24, 'cutwood', 'cutwood', 'hip', 'drums'], 178: [6.35, 3.6, 2.55, 1.46, 0.32, 'bark', 'cutwood', 'gable', 'bench'], 179: [5.2, 3.9, 2.4, 1.8, 0.36, 'reed', 'thatch', 'gable', 'dry'], 180: [7.45, 4.2, 3.0, 1.68, 0.69, 'cutwood', 'tin', 'hip', 'store'], 181: [4.85, 3.65, 2.1, 1.4, 0.58, 'reed', 'cord', 'hip', 'camp'], 182: [6.1, 3.75, 2.5, 1.25, 0.54, 'cutwood', 'tin', 'open', 'sort'], 183: [6.65, 4.5, 2.7, 1.68, 1.38, 'cutwood', 'tile', 'gable', 'pile'], 184: [5.3, 3.5, 2.26, 1.04, 0.43, 'reed', 'thatch', 'open', 'loom'], 185: [6.75, 4.1, 2.68, 1.7, 0.72, 'bark', 'tin', 'hip', 'pier'], 186: [4.2, 3.35, 2.07, 1.23, 2.05, 'bark', 'reed', 'hip', 'hide'], 187: [5.95, 4.5, 2.85, 1.77, 0.49, 'cutwood', 'tile', 'gable', 'mast'], 188: [4.55, 3.5, 2.3, 1.45, 0.27, 'reed', 'cord', 'hip', 'beds'], 189: [4.9, 3.7, 2.45, 1.62, 0.88, 'cutwood', 'tin', 'gable', 'lookout'], 190: [6.85, 4.65, 2.6, 1.63, 0.38, 'cutwood', 'tile', 'hip', 'pen'], 191: [5.6, 3.85, 2.51, 1.48, 0.32, 'stone', 'tile', 'gable', 'beds'], 192: [7.4, 4.5, 3.12, 0.1, 0.46, 'copper', 'tin', 'flat', 'upper'], 193: [5.35, 3.94, 2.55, 1.4, 0.52, 'copper', 'tile', 'hip', 'screen'], 194: [4.6, 3.6, 2.33, 1.22, 0.29, 'mud', 'tin', 'open', 'basin'], 195: [8.2, 4.8, 3.05, 1.74, 0.48, 'copper', 'tin', 'gable', 'wing'], 196: [6.4, 4.32, 2.7, 1.34, 0.45, 'cutwood', 'tile', 'hip', 'porch'], 197: [7.9, 4.86, 3.1, 1.78, 0.49, 'copper', 'tin', 'gable', 'wing'], 198: [9.25, 5.67, 3.4, 2.38, 0.46, 'iron', 'tin', 'gable', 'barn'], 199: [5.25, 3.79, 2.52, 1.39, 0.48, 'cutwood', 'thatch', 'open', 'pen'], 200: [8.55, 5.25, 3.23, 0.1, 0.57, 'stone', 'tin', 'flat', 'upper'], 201: [5.75, 4.12, 2.4, 1.54, 0.24, 'copper', 'cord', 'hip', 'shade'], 202: [6.36, 4.56, 2.86, 1.26, 0.58, 'copper', 'tin', 'hip', 'mast'], 203: [8.34, 5.14, 3.12, 1.59, 0.45, 'copper', 'tile', 'gable', 'wing']}
def create(n,lod,state='finished'):
 d={'MASTER':11,'R0':5,'R1':2,'R2':1}[lod]
 m=Mesh(n*17579);m.tier=d;k=n-start;f=family
 frame=state=='frame';damage=state=='damaged';ruin=state=='ruined'
 box=m.box
 w,l,h,r,z,wall,roof,form,mode=plans[f]
 w+=(-.23,.31,.64,-.51,.17,.44,-.12,.79,-.58,.052)[k]
 l+=(.15,-.35,.46,.21,-.11,.54,.33,-.22,.73,-.04)[k]
 z+=.016*k;h+=.095*((k+1)%4);r+=.14*((k+3)%5) if form!='flat' else 0
 side=-1 if k in (1,3,5,6,9) else 1
 accent=['iron','water','bronze','reed','tin','water','snow','iron','bark','water'][k]
 if f in (154,155) and k in (2,4,7):roof='thatch';wall='mud'
 if 156<=f<=160 and f!=157:
  if k in (2,4,6,8):r+=.45
  if k in (0,5,9):accent='iron';wall='cutwood'
 if 161<=f<=165:
  if k in (0,1,4,8):wall='coal'
  if k in (2,6,9):roof='tile';r+=.28
 if f in (166,167,168,169,170,176,177,178,179,180) and k in (0,2,5,7):roof='thatch'
 if 171<=f<=175:accent=['stone','copper','coal','tin','stone','mud','snow','cord','copper','coal'][k]
 if 181<=f<=185 and k in (0,1,7,8):roof='thatch'
 if 186<=f<=190 and k in (2,5,7):roof='tin';r+=.39
 if 191<=f<=203 and k in (0,2,4,7):wall='copper' if f!=198 else 'iron'
 # Profile-specific materials and shelter frontage. Only the ten catalog alternatives within each family share a base.
 if f>=166:
  if form in ('gable','hip') and k in (1,4,7):form='hip' if form=='gable' else 'gable'
  if k in (2,5,8) and form not in ('flat','cone'):r+=.37
  if k in (0,6) and form!='open':w+=.63
  if k in (3,7):l+=.66
  if f in (167,169,172,174,179,182,184,194,199) and k in (1,5,9):roof='tin'
  if 186<=f<=190 and k in (3,7,9):wall='reed';roof='thatch'
  if f>=191 and form!='open' and k in (1,3,8):wall='stone'
 foot='stone' if f<=165 or f>=191 else 'bark'
 def post(x,y,a,b,s=.16,t='bark'):
  box((x,y,(a+b)/2),(s,s,b-a),t)
 def pane(x,y,b,width=.77,height=.86):
  mid=b+height*.5
  m.poly([(x-width/2,y,b),(x+width/2,y,b),(x+width/2,y,b+height),(x-width/2,y,b+height)],'coal')
  if d>=5:
   box((x,y-.05,b-.05),(width+.19,.19,.1),'cutwood')
   box((x,y-.04,mid),(.06,.06,height),accent)
   box((x,y-.04,mid),(width,.06,.06),accent)
   for j in [-1,1]:box((x+j*(width*.5+.105),y-.045,mid),(.17,.09,height),accent)
   if d>5:
    for j in range(5):box((x,y-.06,b+height+.09+j*.035),(width+.34-j*.035,.18,.032),'bark')
 def rail(a,b,y,q):
  if d<2 or frame:return
  for X in [a,b]:post(X,y,q,q+.83,.11)
  box(((a+b)/2,y,q+.83),(b-a+.1,.115,.12),'cutwood')
  if d>=5:
   for i in range(1,6):post(a+(b-a)*i/6,y,q,q+.79,.064,'cutwood')
 def canopy(x,y,width,depth,q,height,style):
  for i in [-1,1]:post(x+i*width*.44,y-depth*.88,q,q+height,.155)
  if frame:return
  if style=='cross' and d>=2:
   a=Mesh(n);roof_gable(a,depth+.36,width,height+q,.77,min(d,3),damage,roof);gable_ends(a,depth+.32,width,height+q,.77,wall)
   a.v=[(-v,u,Z) for u,v,Z in a.v];move(m,a,x,y-depth*.5)
  else:box((x,y-depth*.49,q+height+.055),(width,depth+.19,.14),roof)
  if d>=5:
   box((x,y-depth+.09,q+height-.077),(width,.17,.15),accent)
   for j in range(7):box((x+(j-3)*width/7.3,y-depth-.04,q+height-.08),(.09,.26,.1),'bark')
 raised=mode in ('pile','hide')
 roundplan=form in ('dome','cone')
 xedge=w*.5
 y=-l*.5 if not roundplan else -w*.5
 if ruin:
  if not raised and not roundplan:box((0,0,.09),(w,l,.18),foot)
  for j in [-1,1]:
   for i in [-1,1]:post(j*w*.41,i*l*.39,0,.38+z*(.46+.13*i)+.16*(j+1),.29,foot)
  for j in range(6):
   box(((j-2.5)*w*.12,.42*math.sin(j+k),.12 if raised or roundplan else .30),(.26,l*.51,.24),wall if j%2 else foot,yaw=.19*j)
  return m
 if roundplan:
  roundhut96(m,0,0,w*.5,h,r,d,frame,damage,wall,roof,form=='dome',0)
  if mode=='tunnel':
   box((0,y-.46,.61),(1.52,1.48,1.22),'snow')
   if not frame:
    box((0,y-1.21,.47),(.85,.05,.94),'coal')
    if d>=2:
     for i in [-1,1]:post(i*.62,y-1.26,0,1.12,.26,'snow')
     box((0,y-1.25,1.18),(1.46,.33,.24),'snow')
  if not frame and d>=2:
   for j in range(2 if d==2 else 5):
    N=10 if d==2 else 16
    for i in range(N):
     a=i*TAU/N;b=(i+1)*TAU/N
     def pt(q,H):return (w*.503*math.cos(q),w*.503*math.sin(q),H)
     Z=h*(j+1)/(3 if d==2 else 6)
     if math.sin(a)>-.91:m.poly([pt(a,Z),pt(b,Z),pt(b,Z+.04),pt(a,Z+.04)],'copper' if form=='dome' else 'bark')
 elif raised:
  for i in [-1,1]:
   for j in [-1,1]:
    X=i*w*.43;Y=j*l*.4-.5
    post(X,Y,0,z-.04,.27,foot)
    if d>=2:box((X,Y,.11),(.48,.48,.22),'stone')
    if d>=5:m.rod((X,Y,z*.41),(X*.43,Y,z-.19),.098,'cutwood',5,1)
  box((0,-.53,z-.09),(w+.82,l+1.58,.18),'cutwood')
  rail(-w*.49,-.73,y-1.22,z);rail(.73,w*.49,y-1.22,z)
 else:
  box((0,0,z/2),(w+.12,l+.14,z),foot)
 if not roundplan:
  if form=='open':
   for X in (-w*.45,0,w*.45):
    for Y in (-l*.43,l*.43):post(X,Y,z,z+h,.19)
   if not frame:
    hipped(m,0,0,w+.49,l+.49,z+h,r,roof,min(d,3),damage)
    box((0,l*.43,z+h*.32),(w*.92,.14,h*.64),wall)
    if d>=2:
     for j in [-1,1]:box((0,j*l*.43,z+h-.1),(w,.16,.2),'cutwood')
  else:
   hut96(m,0,0,w,l,h,r,min(d,4),frame,damage,wall,roof,form,z)
   if not frame:
    for F in ([-.38,-.19,.19,.38] if w>8 else [-.29,.29]):pane(F*w,y-.068,z+h*.43,.86,.34 if mode=='hide' else .87)
    if d>=5:
     for j in [-1,1]:
      X=xedge+.06;Y=l*.24*j;H=z+h*.55
      box((X,Y,H),(.075,.76,.8),'coal');box((X+.045,Y,H),(.06,.07,.85),accent)
      box((X,Y,H-.43),(.23,.9,.095),'cutwood')
     for j in range(7 if d==5 else 13):
      N=7 if d==5 else 13
      box(((j+.5-N/2)*w/N,y-.11,z+h-.1),(.12,.28,.15),'bark')
     if d>5:
      for j in range(12):box((w*((j+.5)/12-.5),y-.08,z+.1),(w/12-.03,.16,.19),foot)
     for j in (-1,1):box((j*.38,y-.087,z+.81),(.09,.12,1.62),accent)
  if not frame:
   N=(6 if d>=5 else 3 if d==2 else 1) if raised else (2 if d>=2 else 1)
   for j in range(N):
    H=z*(j+1)/(N+1);depth=1.68 if raised else .78
    box((0,y-(1.31 if raised else .06)-depth*(1-(j+.5)/N),H/2),(1.32,depth/N+.03,H),foot)
 # Architectural volumes and civic frontages
 if mode in ('wall','turf','screen','buttress'):
  for i in [-1,1]:
   if mode=='wall':box((i*w*.46,y-1.2,.65),(.23,2.5,1.3),'mud')
   elif mode=='turf':
    for j in range(2):box((i*(xedge+.16+j*.35),0,(z+h-.68*j)/2),(.36,l+.28,z+h-.68*j),'moss')
   elif mode=='buttress':
    for j in [-1,1]:post(i*xedge,j*l*.42,0,h+z+.34,.51,'stone')
   else:box((i*(xedge-.61),y-.91,1.1),(1.45,.35,2.2),wall)
 if mode in ('upper','wing','hall') or (k in (1,5,9) and mode in ('porch','wall','stack','vents','barn','turf','mast','buttress','screen','shade')):
  upper=mode=='upper';A=w*.58 if upper else 2.38+.17*(k%4);B=l*.8
  X=side*((w-A)*.43 if upper else (w+A)*.5);Y=.18 if upper else -.67;Z=z+h+.17 if upper else z*.78
  if not upper:box((X,Y,Z/2),(A,B,Z),foot)
  hut96(m,X,Y,A,B,2.04,1.04,min(d,2),frame,damage,wall,roof,'hip' if k%2 else 'gable',Z)
  if d>=2 and not frame:pane(X,Y-B*.5-.07,Z+.92,.56,.61)
 if mode in ('stack','vents','hall','turf') and not frame:
  for sx in ([-1,1] if mode=='vents' else [side]):
   X=w*.29*sx;Z=z+h+r
   box((X,.17,Z-.33),(.51,.56,1.78),foot)
   if d>=2:box((X,.17,Z+.61),(.66,.71,.13),'tin')
 if mode in ('porch','shade','hall','wing','wall','stack','upper','store','screen','mast') or (mode in ('pile','hide','barn','buttress','vents','turf') and k in (0,2,3,6,8)):
  span=w*.88 if mode in ('store','shade') or k in (3,6) else 2.23
  canopy(0,y,span,1.27,z if raised else 0,1.94 if raised else 2.05+z,'cross' if span<3 and mode!='shade' else 'shade')
 if mode in ('mast','lookout'):
  X=side*(xedge+.77)
  post(X,-.36,0,h+z+r+1,.16)
  if d>=2:box((X+.48,-.36,h+z+r+.63),(.94,.065,.65),accent)
  if mode=='lookout':
   for j in [-1,1]:post(X,j*1.1,0,z+1.75)
   box((X,0,z+1.69),(1.55,2.5,.18),'cutwood')
 # Yard equipment is static exterior artwork.
 if mode in ('sort','bins','bench','beds','basin','store','camp','drums','pen','loom','dry','pier','barn'):
  X=side*(xedge+1.26);Y=-.44;span=l*.86
  if mode in ('sort','bench','store','camp','barn'):
   width=2.1 if mode!='store' else 2.63
   if mode in ('sort','bench'):X=side*w*.26;Y=y-1.17
   height=.47 if mode in ('store','barn') else .91
   box((X,Y,height-.09),(width,1.24,.18),'cutwood')
   for i in [-1,1]:
    for j in ([-1,1] if d>=2 else [0]):post(X+i*width*.4,Y+j*.44,0,height-.13,.19)
   if not frame and d>=2:
    for j in range(2+k%3):
     box((X+(j-(1+k%3)/2)*.45,Y,height+.17),(.42,.71,.34),accent)
     if d>=5:box((X+(j-(1+k%3)/2)*.45,Y,height+.34),(.45,.75,.054),'bark')
   if mode=='barn' and not frame:
    for i in [-1,1]:box((i*.56,y-.16,z+1.22),(1.1,.16,2.44),'cutwood')
  if mode in ('bins','beds','basin'):
   height=.64 if mode=='bins' else .34
   box((X,Y,height/2),(2.09,span,height),foot)
   if d>=2:
    box((X,Y,height+.015),(1.85,span-.18,.03),'water' if mode=='basin' else 'soil')
    for i in range(4):box((X,Y+span*(i/3-.5),height+.08),(2.11,.13,.19),'cutwood')
    for i in [-1,1]:box((X+i,Y,height+.08),(.13,span,.2),'cutwood')
   if d>=5:
    for i in range(3):box((X,Y+span*(i-1)/3,height+.08),(.1,span/3,.21),accent)
  if mode=='drums':
   for j in [-1,0,1]:
    H=1.02+.1*j;C=Y+j*1.17
    if d==1:box((X,C,H/2),(.94,.92,H),'cutwood')
    else:
     q=Mesh(n);circle_wall(q,.5,0,H,8,'cutwood',False)
     q.poly([(.5*math.cos(i*TAU/8),.5*math.sin(i*TAU/8),H) for i in range(8)],'bark');move(m,q,X,C)
  if mode in ('loom','dry','pen'):
   for j in [-1,1]:
    Xj=X+j*.91;H=1.24 if mode=='pen' else 2.11
    for i in [-1,1]:post(Xj,Y+i*span/2,0,H,.13)
    for v in ([.36,.68,.93] if d>=2 else [.91]):box((Xj,Y,H*v),(.09,span,.09),'cutwood')
    if mode!='pen' and d>=5 and not frame:
     for i in range(5):box((Xj,Y+span*(i-2)*.16,H*.69),(.105,span*.115,H*.48),accent if i%2 else 'thatch')
   if mode=='pen':
    for i in [-1,1]:box((X,Y+i*span/2,1.1),(1.82,.11,.12),'cutwood')
  if mode=='pier':
   X=side*w*.32;Y=y-1.82
   box((X,Y,.34),(1.65,3.58,.21),'cutwood')
   for sx in [-1,1]:
    for sy in [-1,1]:post(X+sx*.7,Y+sy*1.64,0,.83,.19)
 if k in (0,3,7) and not frame and d>=5 and form!='open':
  for j in (-1,1):box((j*w*.44,y-.074,z+h/2),(.11,.135,h),'bark')
 if f>=166:
  if k in (1,4,7) and mode not in ('wing','upper','barn','mast','porch','shade','store','pile','hide','lookout'):
   canopy(-side*w*.23,y,w*.47,1.09,0,min(z+h-.16,2.28),'shade')
  if k in (2,5,8) and mode not in ('mast','lookout','pen','wing','upper'):
   X=-side*(xedge+.67)
   post(X,.69,0,z+h+.66,.14)
   if d>=2:box((X+.38,.69,z+h+.35),(.77,.07,.54),accent)
  if form=='open' and k in (0,3,6,9):
   for i in [-1,1]:
    box((i*w*.45,.06,z+h*.26),(.14,l*.76,h*.52),wall)
    if d>=5:
     for j in range(5):post(i*w*.45,l*(j-2)*.14,z+h*.52,z+h,.073,accent)
  if f>=191 and not frame and d>=2 and form!='open':
   box((0,y-.16,z+h-.38),(w*.37,.16,.35),accent)
   if d>=5:
    for j in range(3):box((.23*(j-1),y-.25,z+h-.38),(.12,.03,.18),'snow')
  if f>=201 and not frame and d>=2:
   # Teal diamond plaques identify the health district.
   X=w*.17;Y=y-.176;H=z+1.57;S=.32
   m.poly([(X-S,Y,H),(X,Y,H-S),(X+S,Y,H),(X,Y,H+S)],'water')
   m.poly([(X-.15,Y-.02,H),(X,Y-.02,H-.15),(X+.15,Y-.02,H),(X,Y-.02,H+.15)],'snow')
 if damage:box((.38,y-.56,(z if raised else 0)+.13),(.55,.33,.26),'bark',yaw=.63)
 return m
family=int(OUT.name)
start=family*10-9
pack,names,desc=json.loads(Path(__file__).with_name('info.json').read_text())[str(family)]
roles=[name+' / '+desc for name in names]
root=bpy.context.scene.collection;collection=bpy.data.collections.new('OriginFall Settlement Exteriors exterior source');root.children.link(collection)
records=[];export_objs=[]
for n,name in enumerate(names,start):
 aid=f'BLD-{n:06}';col=bpy.data.collections.new(aid+' '+name);collection.children.link(col)
 rec={'id':aid,'name':name,'geometry_signature':roles[n-start],'material':'shared settlement exterior natural bark and facade atlas, albedo and normal','source':'docs/buildings/originfall_buildings_mega_batch_031_060.md.gz','source_collection':col.name,'lods':{},'states':{}}
 loc=((n-start)%5*39,(n-start)//5*39,0)
 for lod in ['MASTER','R0','R1','R2']:
  o=create(n,lod).mesh(aid+'_'+lod,col,loc if lod=='MASTER' else (0,0,0));o['asset_id']=aid;o['role']=roles[n-start];o['lod']=lod
  o.data.calc_loop_triangles();rec['lods'][lod]={'object':o.name,'triangles':len(o.data.loop_triangles),'vertices':len(o.data.vertices)}
  if lod!='MASTER':export_objs.append(o);o.hide_set(True);o.hide_render=True
 for state in ['frame','damaged','ruined']:
  o=create(n,'R1',state).mesh(aid+'_'+state,col);o['asset_id']=aid;o['state']=state;o.data.calc_loop_triangles()
  rec['states'][state]={'object':o.name,'triangles':len(o.data.loop_triangles)};o.hide_set(True);o.hide_render=True;export_objs.append(o)
 records.append(rec)
bpy.ops.wm.save_as_mainfile(filepath=str(OUT/(pack+'.blend')),compress=True)
for o in bpy.context.selected_objects:o.select_set(False)
for o in export_objs:o.hide_set(False);o.hide_render=False;o.select_set(True)
bpy.context.view_layer.objects.active=export_objs[0]
bpy.ops.export_scene.gltf(filepath=str(OUT/(pack+'.glb')),export_format='GLB',use_selection=True,export_apply=False,export_texcoords=True,export_normals=True,export_materials='EXPORT',export_yup=True,export_cameras=False)
for o in export_objs:o.select_set(False);o.hide_set(True);o.hide_render=True
print('COUNTS',[[v['triangles'] for v in r['lods'].values()] for r in records],flush=True)
(OUT/'manifest.json').write_text(json.dumps({'pack':'' + pack + '','blender':bpy.app.version_string,'records':records,'note':'Exterior meshes only; no game implementation or measured Android FPS. R0-R2 and three state proxies; shared atlas.'},indent=2))
print('DONE',[(r['id'],r['lods']['R0']['triangles'],r['lods']['R1']['triangles'],r['lods']['R2']['triangles']) for r in records])