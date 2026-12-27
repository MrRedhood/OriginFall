import bpy, json, os, math, random, hashlib
from math import sin,cos,pi,sqrt
from mathutils import Vector,Quaternion
from pathlib import Path
D=Path(__file__).parent; rows=json.loads((D/'queue.json').read_text())
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
mat=bpy.data.materials.new("OriginFall mining site exterior | baked palette");mat.use_nodes=True
p=mat.node_tree.nodes.get('Principled BSDF');n=mat.node_tree.nodes.new('ShaderNodeVertexColor');n.layer_name='Palette';mat.node_tree.links.new(n.outputs['Color'],p.inputs['Base Color']);p.inputs['Roughness'].default_value=.72;mat.diffuse_color=(.35,.28,.20,1)
def col(c,j):
 return tuple(max(0,min(1,x*j)) for x in c)+(1,)
class Mesh:
 def __init__(self,seed,detail):
  self.v=[];self.f=[];self.c=[];self.r=random.Random(seed);self.d=detail;self.seed=seed
 def point(self,p,c):
  self.v.append(tuple(p));self.c.append(col(c,self.r.uniform(.76,1.18)));return len(self.v)-1
 def face(self,*v):
  if len(v)==4:self.f.extend(((v[0],v[1],v[2]),(v[0],v[2],v[3])))
  else:self.f.append(v)
 def boulder(self,center,scale,c,seed=0,bands=None,theta=0,flat=.65,shape='rough'):
  x,y,z=center; sx,sy,sz=scale;N=[6,8,12,20][self.d];R=[2,3,5,8][self.d];rs=random.Random(seed+777)
  a0=rs.uniform(0,2*pi);rings=[]
  bot=self.point((x,y,z-sz),bands(0,0) if bands else c)
  for j in range(1,R+1):
   t=pi*j/(R+1)
   ring=[]
   for i in range(N):
    a=2*pi*i/N+a0
    wav=1+.12*sin(a*3+seed)+.09*cos(a*5+1.8*t+seed)+.055*sin(j*2+i*1.3)
    rr=sin(t)**flat*wav
    xx=sx*rr*cos(a); yy=sy*rr*sin(a)
    zz=-sz*cos(t)+sz*.065*sin(a*2+seed)*sin(t)
    cc=bands((zz/sz+1)/2,a) if bands else c
    ring.append(self.point((x+xx*cos(theta)-yy*sin(theta),y+xx*sin(theta)+yy*cos(theta),z+zz),cc))
   rings.append(ring)
  top=self.point((x+sx*.075*sin(seed),y+sy*.045*cos(seed),z+sz),bands(1,0) if bands else c)
  for i in range(N):
   ii=(i+1)%N
   self.face(bot,rings[0][ii],rings[0][i])
   for j in range(R-1):self.face(rings[j][i],rings[j][ii],rings[j+1][ii],rings[j+1][i])
   self.face(rings[-1][i],rings[-1][ii],top)
 def crystal(self,base,r,h,c,seed=0,tilt=(0,0),sides=6,flat=False):
  rgen=random.Random(seed+31);N=sides;phi=rgen.uniform(0,2*pi);x,y,z=base
  # local axis rotates away from vertical with a definite mineral-specific habit
  axis=Vector((tilt[0],tilt[1],1)).normalized();q=Vector((0,0,1)).rotation_difference(axis)
  def add(p,cc):return self.point(Vector(base)+q@Vector(p),cc)
  ring1=[];ring2=[]
  for i in range(N):
   a=phi+2*pi*i/N
   rr=r*(.91+rgen.random()*.17)
   ring1.append(add((rr*cos(a),rr*sin(a),0),c))
   ring2.append(add((rr*.82*cos(a),rr*.82*sin(a),h*(.80 if not flat else 1)),c))
  tip=add((0,0,h),tuple(min(1,k*1.25) for k in c)) if not flat else None
  basei=add((0,0,0),c)
  cap=add((0,0,h),c) if flat else tip
  for i in range(N):
   j=(i+1)%N
   self.face(basei,ring1[j],ring1[i]);self.face(ring1[i],ring1[j],ring2[j],ring2[i]);self.face(ring2[i],ring2[j],cap)
 def scatter(self,base,amount,rx,ry,scale,c,seed):
  rr=random.Random(seed)
  for i in range(amount):
   a=rr.random()*2*pi;rad=sqrt(rr.random())
   xx=rx*rad*cos(a);yy=ry*rad*sin(a);r=scale*rr.uniform(.55,1.05)
   self.boulder((base[0]+xx,base[1]+yy,base[2]+r*.5),(r,r*rr.uniform(.60,1.25),r*.50),c,seed+i,theta=a,flat=.85)
 def cluster(self,n,base,span,h,r,c,seed,sides=6,tilt=.45):
  rr=random.Random(seed)
  for i in range(n):
   a=rr.uniform(0,2*pi);rad=rr.random()**.6*span
   self.crystal((base[0]+rad*cos(a),base[1]+rad*sin(a),base[2]+rr.uniform(-.04,.09)),r*rr.uniform(.64,1.25),h*rr.uniform(.55,1.33),c,seed+i,(tilt*cos(a),tilt*sin(a)),sides)
 def shell(self,center,rx,ry,rz,c_in,c_out,seed):
  # Open specimen: hollow geode wall, upright stone rim and contrasting interior.
  N=[8,12,18,28][self.d];R=[2,3,5,7][self.d];cx,cy,cz=center;rr=random.Random(seed);rims=[]
  for outer in [True,False]:
   rs=[]
   for j in range(R):
    t=.12+(pi*.61-.12)*j/(R-1)
    ring=[]
    for i in range(N):
     a=2*pi*i/N;r=1+.075*sin(3*a+seed)+.04*cos(a*5+seed)
     # cavity faces camera (-Y), so rotate bowl to near vertical
     px=rx*sin(t)*cos(a)*r; pz=rz*sin(t)*sin(a)*r; py=ry*cos(t)
     if not outer: px*=.77;pz*=.77;py*=.82
     ring.append(self.point((cx+px,cy+py,cz+pz),c_out if outer else c_in))
    rs.append(ring)
   rims.append(rs)
  for k,rs in enumerate(rims):
   for j in range(R-1):
    for i in range(N):
     a,b,c,d=rs[j][i],rs[j][(i+1)%N],rs[j+1][(i+1)%N],rs[j+1][i]
     if k:self.face(a,d,c,b)
     else:self.face(a,b,c,d)
  for j in [0,R-1]:
   for i in range(N):
    self.face(rims[0][j][i],rims[0][j][(i+1)%N],rims[1][j][(i+1)%N],rims[1][j][i])
 def make(self,id,tier,name):
  mesh=bpy.data.meshes.new(id+'_'+tier+'_mesh');mesh.from_pydata(self.v,[],self.f);mesh.update()
  att=mesh.color_attributes.new('Palette','BYTE_COLOR','POINT')
  for a,c in zip(att.data,self.c):a.color=c
  mesh.color_attributes.active_color=att
  ob=bpy.data.objects.new(id+'_'+tier,mesh);bpy.context.collection.objects.link(ob);mesh.materials.append(mat)
  ob['originfall_asset_id']=id;ob['name']=name;ob['tier']=tier
  for poly in mesh.polygons:poly.use_smooth=False
  return ob
# Abstract, closed exterior dioramas only; no operational mechanisms, dimensions are art footprints.
wood=(.24,.15,.09);stone=(.25,.25,.22);iron=(.26,.29,.30);rust=(.47,.24,.13);soil=(.31,.24,.16);water=(.08,.30,.35);grass=(.16,.28,.11);dark=(.041,.046,.053)
def box(M,center,scale,c):
 x,y,z=center;dx,dy,dz=scale;v=[M.point((x+i*dx,y+j*dy,z+k*dz),c) for k in(-1,1)for j in(-1,1)for i in(-1,1)]
 for face in((0,2,3,1),(4,5,7,6),(0,1,5,4),(2,6,7,3),(0,4,6,2),(1,3,7,5)):M.face(*(v[i] for i in face))
def gable(M,x,y,z,w,l,h,c):
 # closed pitched roof prism, ridge runs X.
 v=[M.point(p,c) for p in [(x-w,y-l,z),(x+w,y-l,z),(x+w,y+l,z),(x-w,y+l,z),(x-w,y,z+h),(x+w,y,z+h)]]
 for f in ((0,1,5,4),(4,5,2,3),(0,4,3),(1,2,5),(0,3,2,1)):M.face(*(v[i]for i in f))
def cabin(M,x,y,z,w,l,h,c,roof,mode='gable'):
 box(M,(x,y,z+h/2),(w,l,h/2),c)
 if mode=='gable':gable(M,x,y,z+h,w+.16,l+.16,h*.34,roof)
 else:box(M,(x,y,z+h+.10),(w+.18,l+.18,.12),roof)
 # opaque entry and window rectangles.
 box(M,(x-.25*w,y-l-.018,z+.49*h),(w*.23,.023,.45*h),(.10,.13,.14))
 box(M,(x+w*.52,y-l-.022,z+.66*h),(w*.19,.025,h*.19),(.12,.23,.25))
 if M.d>=1:
  box(M,(x+w*.52,y-l-.052,z+.66*h),(w*.018,.019,h*.19),iron)
  box(M,(x+w*.52,y-l-.052,z+.66*h),(w*.19,.019,h*.018),iron)
  box(M,(x,y-l-.16,z+.08),(w*.80,.18,.08),stone)
 if M.d>=2:
  for sign in(-1,1):box(M,(x+sign*(w-.10),y-l-.025,z+h*.49),(.06,.05,h*.49),roof)
  # Near exterior-only panel seams, window/door trim and siding detail.
  for xx in(-w*.76,-w*.42,w*.20,w*.79):
   box(M,(x+xx,y-l-.038,z+h*.48),(.014,.015,h*.47),tuple(v*.78 for v in c))
  for yy in(-l*.66,0,l*.66):
   box(M,(x+w+.019,y+yy,z+h*.49),(.018,.020,h*.48),tuple(v*.72 for v in c))
  for xx in(-w*.52,w*.40):
   if mode=='gable':
    box(M,(x+xx,y,z+h+h*.34+.034),(.014,.21,.026),roof)
   else:
    box(M,(x+xx,y,z+h+.238),(.018,l+.12,.008),tuple(v*.7 for v in roof))
  box(M,(x-.25*w,y-l-.060,z+h*.95),(w*.28,.05,.045),roof)
  box(M,(x+w*.52,y-l-.060,z+h*.88),(w*.24,.05,.038),roof)
  box(M,(x+w*.52,y-l-.060,z+h*.44),(w*.24,.05,.038),roof)
def platform(M,x,y,z,w,l):
 box(M,(x,y,z),(w,l,.11),wood)
 if M.d>=1:
  for xx in(-w*.75,w*.75):
   for yy in(-l*.70,l*.70):box(M,(x+xx,y+yy,z*.47),(.12,.12,z*.47),iron)
 if M.d>=2:
  for yy in(-l,l):
   for xx in(-w*.8,0,w*.8):box(M,(x+xx,y+yy,z+.45),(.052,.052,.45),iron)
   box(M,(x,y+yy,z+.88),(w,.06,.06),iron)
def terrain(M,w,l,kind,seed):
 N=[5,7,11,17][M.d];v=[];r=random.Random(seed)
 for j in range(N):
  for i in range(N):
   u=i/(N-1)*2-1;vv=j/(N-1)*2-1
   z=.02+.12*sin(3*u+seed)*cos(vv*4+seed)
   if kind=='grass':c=tuple(x*(.9+.16*sin(4*u+vv))for x in grass)
   elif kind=='snow':c=(.70,.77,.78);z+=.08*cos(u*4)*sin(vv*5)
   elif kind=='lava':c=(.13,.12,.115);z+=.17*sin(u*7)*sin(vv*5)
   elif kind=='salt':c=(.60,.58,.49);z*=.25
   elif kind=='coast':c=(.12,.33,.33) if vv<-.15 else (.38,.32,.22);z=.03 if vv<-.15 else max(.03,z)
   elif kind=='red':c=(.45,.26,.13)
   elif kind=='sand':c=(.64,.52,.34)
   else:c=soil
   c=tuple(max(0,min(1,x*(.89+.10*sin(13*u+11*vv+seed)+.07*cos(u*17-vv*9))))for x in c)
   v.append(M.point((w*u,l*vv,z),c))
 for j in range(N-1):
  for i in range(N-1):
   a=j*N+i;M.face(v[a],v[a+1],v[a+1+N],v[a+N])
def pit(M,cx,cy,rx,ry,depth,steps,c,seed,coal=False,crater=False):
 N=[10,14,20,32][M.d];rs=[]
 # Four art rings per terrace: shelf top and visible cut face, beneath grade; no actual civil engineering.
 for k in range(steps+1):
  frac=1-.68*k/steps;z=.06-depth*k/steps
  for face in (0,1):
   if k==steps and face==1:continue
   f=frac-(.06 if face else 0);zz=z-(depth/steps*.12 if face else 0)
   ring=[]
   for i in range(N):
    a=2*pi*i/N;wav=1+.07*sin(a*3+seed)+.04*cos(a*5+seed)
    cc=dark if coal and face==1 and k%2==1 else c if k%2==0 else tuple(x*.75 for x in c)
    ring.append(M.point((cx+rx*f*wav*cos(a),cy+ry*f*wav*sin(a),zz+.05*sin(a*3+seed)),cc))
   rs.append(ring)
 # Irregular perimeter ground band with a weathered edge, not a full surface over the excavation.
 edge=[]
 for i in range(N):
  a=2*pi*i/N;edge.append(M.point((cx+rx*1.24*cos(a),cy+ry*1.24*sin(a),.012),tuple(v*.92 for v in c)))
 for i in range(N):
  k=(i+1)%N;M.face(edge[i],edge[k],rs[0][k],rs[0][i])
 for j in range(len(rs)-1):
  for i in range(N):
   k=(i+1)%N;M.face(rs[j][i],rs[j][k],rs[j+1][k],rs[j+1][i])
 top=M.point((cx,cy,-depth),c)
 for i in range(N):M.face(rs[-1][i],rs[-1][(i+1)%N],top)
 # ring surroundings are only opaque exterior ground; negative centre reserved for terrain placement/cut later.
def mound(M,x,y,s,c,seed):
 M.boulder((x,y,.25*s),(s,.70*s,.30*s),c,seed,flat=.45)
def open_apron(M,x,y,w,l,c):box(M,(x,y,.10),(w,l,.065),c)
def pond(M,x,y,w,l,c,border=(.53,.48,.36),z=.10):
 box(M,(x,y,z),(w,l,.055),c)
 for xx in(-w,w):box(M,(x+xx,y,z+.11),(.12,l+.12,.13),border)
 for yy in(-l,l):box(M,(x,y+yy,z+.11),(w+.12,.12,.13),border)
def portal(M,x,y,z,w,h,frame,c):
 # Dark SILHOUETTE on sealed external facade, not an actual underground opening.
 box(M,(x,y+.42,z+h*.55),(w+.36,.52,h*.56),c)
 box(M,(x,y-.12,z+h*.43),(w*.67,.065,h*.43),dark)
 for xx in(-w,w):box(M,(x+xx*.78,y-.19,z+h*.47),(w*.11,.13,h*.47),frame)
 box(M,(x,y-.20,z+h*.91),(w+.30,.15,.11),frame)
def rail(M,x,y,w,l,c):
 n=[2,3,5,8][M.d]
 for j in range(n):
  xx=x-w+2*w*j/(n-1);box(M,(xx,y,.45),(.05,.05,.45),c)
 box(M,(x,y,.87),(w,.055,.055),c)
def crystal(M,x,y,z,r,h,c,seed,sides=5):M.crystal((x,y,z),r,h,c,seed,(.19*sin(seed),.18*cos(seed)),sides)
def rocks(M,n,x,y,rx,ry,s,c,seed):M.scatter((x,y,.02),max(1,int(n*[.28,.43,.67,1][M.d])),rx,ry,s,c,seed)
def plant(M,x,y,h,seed):
 box(M,(x,y,h*.35),(.07,.07,h*.35),wood)
 # stylized leafy mass geometry; decorative landscape component of whole site, not a new botanical primary.
 M.boulder((x,y,h*.82),(h*.36,h*.31,h*.30),(.19,.34,.12),seed,flat=.72)
def build(i,d):
 M=Mesh(6000+i*71,d);q=M.r
 if i==0:
  # New deep terraced coal pit silhouette; generic BLD open metal pit is reused for metal sites.
  pit(M,0,0,10,7,3.1,4,(.30,.23,.16),43,coal=True)
  open_apron(M,-6,-6,3,2,(.28,.23,.17));cabin(M,-6,-6,.18,1.4,1.0,1.5,iron,(.17,.18,.19),'flat')
  for k in range(3-(d==0)):mound(M,5.0+k*1.3,-5.6,.68,dark,k+12)
  if d>=2:rocks(M,5,6.0,-5.6,1.5,.75,.19,dark,56)
  if d>=1:rail(M,0,-7.4,3,.1,wood)
 elif i==1:
  terrain(M,10,7,'red',26)
  # Shallow laterite strip-cut and separate broad red ore pads.
  for k in range(3):box(M,(-4.9+k*1.25,2.4,.28+k*.28),(3.2-k*.34,3.2,.25+k*.28),(.55-.06*k,.29-.025*k,.14))
  for k in range(3):mound(M,5.2,-3+k*2,1.35,(.57,.26,.095),k+18)
  if d>=1:rocks(M,5,-3,0,3,.8,.27,(.44,.20,.085),19)
  cabin(M,5,4,.10,1.55,1.15,1.9,(.39,.34,.24),rust,'gable');open_apron(M,1.3,-5.2,3,1.0,(.31,.24,.16))
 elif i==2:
  terrain(M,11,7,'salt',18)
  for k in range(3):
   for j in range(2):pond(M,-6.5+k*4.5,-2+j*3.2,1.95,1.35,[(.15,.37,.36),(.22,.42,.36),(.43,.57,.49)][k],(.63,.57,.46))
  cabin(M,8.2,4.8,.14,1.65,1.10,1.75,iron,(.58,.59,.57),'flat')
  open_apron(M,7.8,-3.8,2.3,1.2,(.48,.48,.42))
 elif i==3:
  terrain(M,10,7,'sand',35)
  for k in range(3):mound(M,-5+4*k,2.5,2.2-k*.15,(.68,.57,.39),k+48)
  for k in range(2):box(M,(-2+k*4,5,.38+k*.14),(2.1,1.55,.35+k*.14),(.58,.48,.32))
  cabin(M,-6,-4,.10,1.5,1.25,1.60,(.45,.39,.29),(.34,.33,.31),'gable')
  open_apron(M,2.6,-3.7,4,1.35,(.53,.44,.30))
 elif i==4:
  terrain(M,11,7,'grass',43)
  pond(M,-1.2,1.2,5.4,3.5,(.30,.30,.23),(.34,.26,.17))
  # dry tailings and observable rehabilitation strips; water is illustrative and not treated as safe.
  for j in range(3):open_apron(M,-4.7+j*3.0,-3.6,1.15,.80,(.28,.21,.14))
  for k in range(5 if d>=2 else 3):
   x=6.6+.58*(k%2);y=-4.6+1.7*k;plant(M,x,y,.70+.09*k,44+k)
  cabin(M,7.9,4.4,.13,1.25,.95,1.40,(.45,.42,.31),(.32,.39,.32),'flat')
 elif i==5:
  pit(M,-1,1,7.2,5.4,1.9,3,(.23,.28,.31),66,crater=True)
  for a in range(4 if d>=2 else 2):crystal(M,-2.3+.9*a,1.5,-1.3,.18,.7,(.49,.61,.70),12+a)
  open_apron(M,7,-2,2.4,2,(.35,.30,.25));cabin(M,7,-2,.12,1.7,1.45,1.9,(.44,.46,.42),(.15,.21,.27),'flat')
  mound(M,6.0,-5,.70,(.21,.28,.32),33)
 elif i==6:
  terrain(M,9.5,6.5,'grass',85)
  # Steep rocky cliff silhouette with closed dark shafthead facade, adjacent storage shed.
  M.boulder((0,3.4,2.9),(6.9,2.7,3.1),(.16,.17,.19),84,flat=.40)
  portal(M,-1.3,1.0,.12,1.5,2.7,iron,(.25,.27,.28))
  cabin(M,5,-2,.08,1.65,1.25,1.7,(.34,.36,.35),(.20,.23,.26),'gable')
  rocks(M,7,-4,-3,2,1.2,.42,(.12,.15,.16),91)
 elif i==7:
  terrain(M,8.8,6.7,'grass',24)
  M.boulder((0,3.1,2.55),(5.8,3.0,2.7),(.25,.29,.24),29,flat=.57)
  portal(M,0,.88,.10,1.65,2.3,wood,(.24,.30,.27))
  for k in range(3 if d>=2 else 2):crystal(M,-2.0+k*.7,-.1,.15,.23,.61,(.15,.55,.44),31+k,6)
  cabin(M,-5,-3,.10,1.4,1.3,1.55,(.33,.24,.14),(.24,.30,.24),'gable')
  rail(M,2,-2.8,2,0,wood) if d>=1 else None
 elif i==8:
  terrain(M,9.5,6.8,'snow',45)
  M.boulder((-2,3.4,2.0),(5.4,2.5,2.1),(.38,.48,.56),43,flat=.48)
  portal(M,-2,1.0,.09,1.4,2.2,iron,(.38,.47,.54))
  platform(M,4.2,-1.2,.55,2.7,1.6);cabin(M,4.2,-1.2,.65,2.0,1.35,1.85,(.40,.49,.56),(.63,.73,.78),'gable')
  for k in range(3 if d>=1 else 1):mound(M,-5+k,-4.8,.70,(.70,.76,.77),30+k)
 elif i==9:
  terrain(M,8.5,6,'grass',19)
  for k in range(3):
   open_apron(M,-4.5+k*3.3,0,1.35,2.0,(.25,.20,.12))
   for j in range(3 if d>=2 else 2):
    M.boulder((-4.5+k*3.3,-1.1+1.05*j,.31),(.38,.35,.35),(.22,.43,.15),k*10+j)
  for k in range(3 if d>=1 else 2):plant(M,-5+k*4.7,4.2,1.8,30+k)
  cabin(M,5.8,-3.1,.10,1.25,1.0,1.55,wood,(.32,.35,.16),'gable')
 elif i==10:
  terrain(M,10,6.5,'grass',52)
  box(M,(0,.6,.21),(4.4,2.3,.19),(.33,.31,.26));cabin(M,0,.60,.38,3.5,1.85,1.75,(.43,.44,.43),(.30,.32,.33),'flat')
  for xx in(-4.8,4.8):
   box(M,(xx,2.8,1.6),(.08,.08,1.6),iron)
   box(M,(xx,2.8,3.17),(.17,.17,.16),(.53,.47,.22))
  for k in range(3 if d>=2 else 1):mound(M,-2.8+k*2.5,-4.3,.75,(.42,.47,.48),10+k)
 elif i==11:
  terrain(M,10,6.8,'lava',11)
  platform(M,0,0,1.05,4.4,2.7);cabin(M,-1.9,.6,1.17,1.65,1.4,1.75,iron,(.19,.16,.13),'flat')
  for k in range(3 if d>=1 else 2):crystal(M,1.3+k*.70,-.8,1.2,.28,.61,(.21,.08,.14),51+k,3)
  for k in range(3):mound(M,-5+k*4,4.4,1.1,(.09,.08,.10),13+k)
 elif i==12:
  terrain(M,10.2,7.3,'coast',33)
  platform(M,0,-2.5,.65,2.2,3.7);platform(M,0,-5.9,.66,4.9,1.3)
  cabin(M,0,2.5,.10,2.3,1.65,1.75,wood,(.31,.37,.33),'gable')
  for k in range(4 if d>=2 else 2):M.boulder((-3.2+k*1.93,-5.9,.89),(.32,.28,.25),(.30,.39,.34),20+k)
 elif i==13:
  terrain(M,10,6.9,'salt',101)
  for k in range(3):
   for j in range(2):
    x=-5.4+k*4.6;y=-2.5+j*3.9;pond(M,x,y,1.75,1.40,(.58,.55,.46),(.62,.58,.43))
    for a in range(2 if d>=1 else 1):crystal(M,x-.5+a*.85,y,.19,.28,.85,(.81,.64,.23),20+k*3+j+a,6)
  cabin(M,7.5,3.8,.12,1.35,1.0,1.6,(.42,.39,.30),(.31,.39,.40),'gable')
 return M
groups={};metadata=[]
for row in rows:
 id=row['id'];g=[]
 for d,t in [(3,'MASTER'),(2,'R0'),(1,'R1'),(0,'R2')]:g.append(build(row['number'],d).make(id,t,row['name']))
 groups[id]=g;metadata.append({**row,'lod_triangles':{o['tier']:len(o.data.polygons) for o in g},'material_count':1,'placement':'closed exterior diorama at origin; terrain-cut/ground blending, collision and operation deferred'})
scene=bpy.context.scene;scene.render.engine='BLENDER_WORKBENCH';scene.display.shading.light='STUDIO';scene.display.shading.color_type='VERTEX';scene.display.shading.show_shadows=True;scene.display.shading.show_cavity=True;scene.display.shading.cavity_type='BOTH';scene.world.color=(.04,.04,.04);scene.render.film_transparent=True;scene.render.resolution_x=360;scene.render.resolution_y=360;scene.render.resolution_percentage=100;scene.render.image_settings.file_format='PNG'
bpy.ops.object.camera_add(location=(30,-40,45));cam=bpy.context.object;scene.camera=cam;cam.data.type='ORTHO'
for id,obs in groups.items():
 for a,oo in groups.items():
  for ob in oo:ob.hide_render=not(a==id and ob['tier']=='R0')
 vs=[v.co for v in obs[1].data.vertices];mi=Vector(tuple(min(v[k]for v in vs)for k in range(3)));ma=Vector(tuple(max(v[k]for v in vs)for k in range(3)));cen=(mi+ma)/2
 cam.location=cen+Vector((30,-40,45));cam.rotation_euler=(cen-cam.location).to_track_quat('-Z','Y').to_euler();cam.data.ortho_scale=max(ma-mi)*1.48
 scene.render.filepath=str(D/(id+'.png'));bpy.ops.render.render(write_still=True)
for obs in groups.values():
 for ob in obs:ob.hide_render=False;ob.hide_set(ob['tier']!='R0')
bpy.ops.wm.save_as_mainfile(filepath=str(D/'Priority_Resources_Sites_004.blend'),compress=True)
bpy.ops.object.select_all(action='DESELECT')
for obs in groups.values():
 for ob in obs:
  if ob['tier']!='MASTER':ob.hide_set(False);ob.select_set(True)
bpy.ops.export_scene.gltf(filepath=str(D/'Priority_Resources_Sites_004.glb'),export_format='GLB',use_selection=True,export_extras=True,export_vertex_color='ACTIVE')
(D/'manifest.json').write_text(json.dumps({'asset_count':len(metadata),'assets':metadata,'shared_material':'vertex palette; no runtime textures','blender':bpy.app.version_string},indent=2))
