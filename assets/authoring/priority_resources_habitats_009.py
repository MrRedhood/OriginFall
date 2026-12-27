import bpy, json, os, math, random, hashlib
from math import sin,cos,pi,sqrt
from mathutils import Vector,Quaternion
from pathlib import Path
D=Path(__file__).parent; rows=json.loads((D/'queue.json').read_text())
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
mat=bpy.data.materials.new("OriginFall ecology habitats | baked palette");mat.use_nodes=True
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
def slope(M,x,y0,y1,w,z0,z1,c,thickness=.18):
 # Simple visible wedge side and top surface, no structural specification.
 v=[M.point(p,c)for p in((x-w,y0,.05),(x+w,y0,.05),(x+w,y1,.05),(x-w,y1,.05),(x-w,y0,z0),(x+w,y0,z0),(x+w,y1,z1),(x-w,y1,z1))]
 for f in((0,2,3,1),(4,5,6,7),(0,1,5,4),(2,6,7,3),(0,4,7,3),(1,2,6,5)):M.face(*(v[i]for i in f))
def flower(M,x,y,z,h,seed):
 # Small flowers form integral habitat decor; not separately counted species models.
 box(M,(x,y,z+h*.45),(.018,.018,h*.45),(.25,.41,.17))
 color=[(.68,.49,.15),(.54,.23,.19),(.51,.38,.62),(.75,.70,.52)][seed%4]
 N=[3,4,5,7][M.d];old=M.d;M.d=0 if old<=2 else 1
 for k in range(N):
  a=k*2*pi/N;M.boulder((x+.06*cos(a),y+.06*sin(a),z+h),(.052,.041,.027),color,seed*13+k,flat=.75)
 M.d=old
def tree_small(M,x,y,z,h,seed,mangrove=False):
 # Whole habitat unit uses ornamental small habitat seedlings, not separate botanical primaries.
 box(M,(x,y,z+h*.38),(.045,.045,h*.38),(.31,.25,.14))
 if mangrove:
  for k in range([2,3,3,6][M.d]):
   a=k*2*pi/[2,3,3,6][M.d];r=.26*h;A=Vector((x+r*cos(a),y+r*sin(a),z));B=Vector((x,y,z+h*.32));vec=B-A;q=Vector((0,0,1)).rotation_difference(vec.normalized());N=4
   rs=[]
   for t in (0,1):
    p=A+vec*t;rr=[M.point(p+q@Vector((.027*cos(j*2*pi/N),.027*sin(j*2*pi/N),0)),(.32,.26,.16))for j in range(N)];rs.append(rr)
   for j in range(N):k2=(j+1)%N;M.face(rs[0][j],rs[0][k2],rs[1][k2],rs[1][j])
 N=2 if M.d==3 else 1;old=M.d;M.d=0 if old<=2 else 2
 for k in range(N):
  a=seed*.8+k*2.2;M.boulder((x+h*.13*cos(a),y+h*.13*sin(a),z+h*.83+k*h*.07),(h*.29,h*.24,h*.18),(.19,.38,.17),seed*13+k,flat=.75)
 M.d=old
def build(i,d):
 M=Mesh(9530+i*43,d)
 if i==0:
  terrain(M,10.2,7.5,'grass',41)
  # Visible road beneath a broad planted green overcrossing, no engineering-validated dimensions.
  box(M,(0,0,.13),(10.1,1.55,.11),(.13,.15,.15))
  for x in(-8,-4,0,4,8):box(M,(x,0,.25),(.85,.034,.012),(.66,.60,.41))
  # End supports outside the central dark opening; deck is a continuous green terrain art strip.
  for y in(-1.95,1.95):box(M,(0,y,1.06),(2.5,.38,1.02),(.36,.36,.33))
  box(M,(0,0,2.14),(2.65,2.37,.17),(.25,.37,.17))
  slope(M,0,-7.25,-2.3,2.65,.10,2.31,(.22,.35,.14));slope(M,0,2.3,7.25,2.65,2.31,.10,(.22,.35,.14))
  if d>=1:
   for x in(-2.45,2.45):
    for y in(-4.8,-2.3,0,2.3,4.8):
     z=2.36 if abs(y)<2.4 else 1.40;box(M,(x,y,z+.26),(.05,.05,.29),wood)
  for k in range([2,3,5,8][d]):
   x=(-1 if k%2 else 1)*(.85+(k%2)*.70);y=-5.7+11.4*k/max(1,[2,3,5,8][d]-1)
   z=2.30 if abs(y)<2.3 else .10+max(0,(7.25-abs(y))/4.95)*2.21;tree_small(M,x,y,z,1.15,29+k)
 elif i==1:
  terrain(M,6.0,4.8,'grass',13)
  for j in range(3):
   x=-3.2+3.2*j;slope(M,x,-2.4,2.8,1.18,.15,.98,(.38,.27,.17) if j==1 else (.26,.37,.15))
   # Rills are shallow visible contrasting erosion traces, not actual hydrology.
   if j==1 and d>=1:
    for k in range(3):slope(M,x-.65+k*.65,-1.9,2.5,.10,.17,.93,(.24,.17,.12))
   for y in(-2.35,2.78):box(M,(x-1.07,y,1.08 if y>0 else .33),(.045,.045,.24),wood)
   pond(M,x,-3.2,1.10,.45,(.25,.23,.17),(.38,.34,.27),.08)
  box(M,(4.8,2.9,1.1),(.11,.11,1.1),iron);box(M,(4.8,2.9,2.10),(.34,.19,.30),(.31,.38,.36))
 elif i==2:
  terrain(M,4.8,3.4,'grass',55)
  # Small insect nesting structure: sealed patterned faces, coarse wood/reed modules and flowers. 
  box(M,(0,.60,.24),(.76,.52,.19),wood)
  for x in(-.59,.59):box(M,(x,.62,.83),(.075,.50,.59),wood)
  box(M,(0,.62,1.11),(.67,.50,.43),(.37,.25,.14));gable(M,0,.62,1.56,.84,.64,.36,(.26,.21,.14))
  # contrasting blocked nesting bore silhouettes; no living insects or actual nest engineering.
  for j in range([2,3,4,5][d]):
   for k in range([3,4,5,7][d]):
    x=-.48+.96*k/max(1,[3,4,5,7][d]-1);z=.79+.58*j/max(1,[2,3,4,5][d]-1)
    box(M,(x,.108,z),(.038,.016,.041),(.084,.070,.052))
  for i in range([2,3,5,8][d]):flower(M,-3.2+i*.85,-1.65+.42*sin(i*2),.09,.32+.10*sin(i),i)
  rocks(M,4,2.65,1.9,.74,.6,.17,(.37,.30,.20),14)
 elif i==3:
  terrain(M,7.5,5.9,'coast',18)
  # Small nursery habitat with tidal water, rows of mangrove seedlings and raised walkway.
  platform(M,0,-.15,.42,5.35,.38)
  for j in range([1,2,3,5][d]):
   for k in range(2 if d==0 else 3):
    x=-5.6+3.55*k;y=.65+j*1.0
    box(M,(x,y,.12),(1.25,.36,.09),(.36,.27,.16));tree_small(M,x-.55,y,.20,.66,20+j*3+k,True)
    if d>=2:tree_small(M,x+.48,y,.20,.61,31+j*3+k,True)
  for x in((0,) if d==0 else (-5,5) if d==1 else (-5,0,5)):tree_small(M,x,-2.4,.07,.60,70+int(x),True)
 elif i==4:
  terrain(M,9,6,'coast',36)
  # Exterior stepped passage beside a broad channel barrier. Flat opaque water art; no flow or hydraulic design claim.
  box(M,(-2.4,-.7,.27),(5.8,.42,.27),(.39,.40,.38))
  for j in range(3 if d==0 else 5):
   N=3 if d==0 else 5;y=-3.0+j*6/(N-1);z=.12+j*.12;pond(M,4.03,y,1.21,1.04 if d==0 else .65,(.12,.39,.39),(.43,.43,.38),z)
  for x in(2.74,5.32):box(M,(x,0,.38),(.14,3.75,.33),(.37,.39,.36))
  open_apron(M,-4.8,1.2,3.1,.68,(.44,.42,.36))
 elif i==5:
  terrain(M,5.5,4.8,'coast',77)
  platform(M,0,-1.45,.46,2.0,1.44)
  box(M,(.90,-1.3,1.36),(.10,.10,.90),iron)
  box(M,(.9,-1.3,2.15),(.45,.32,.36),(.51,.53,.47))
  box(M,(.9,-1.638,2.18),(.25,.018,.16),(.09,.23,.28))
  box(M,(-.95,-1.52,.70),(.28,.25,.22),(.22,.36,.39))
  if d>=1:
   for x in(-1.9,1.9):box(M,(x,-2.5,.88),(.06,.06,.46),iron)
   box(M,(0,-2.88,.99),(1.9,.063,.064),iron)
  for j in range(2):M.boulder((-2.6+j*.75,1.5,.16),(.28,.21,.18),stone,j)
 elif i==6:
  terrain(M,5.0,3.8,'grass',25)
  # Distinct apiary hive boxes, standalone exterior visual. No living bee colony.
  for j in range(2 if d==0 else 3):
   x=-2.5+2.5*j;y=.75+.15*sin(j)
   # stands, stacked timber hives, blocked entrance slits and pitched rain caps.
   if d==0:box(M,(x,y,.19),(.43,.35,.16),wood)
   else:
    for xx in(-.45,.45):
     for yy in(-.35,.35):box(M,(x+xx,y+yy,.23),(.055,.055,.23),wood)
   box(M,(x,y,.49),(.57,.46,.07),wood)
   for k in range(3):box(M,(x,y,.68+k*.25),(.48,.39,.11),(.56-.075*k,.41-.055*k,.23-.025*k))
   box(M,(x,y-.40,.57),(.25,.025,.025),dark);gable(M,x,y,1.18,.64,.52,.20,(.27,.28,.24))
   if d>=1:
    for k in range(2):box(M,(x,y-.407,.78+k*.25),(.18,.020,.035),(.24,.16,.085))
  for j in range([1,2,5,8][d]):flower(M,-3.5+j*.85,-1.7+.38*sin(j*2),.08,.34+.10*sin(j),j+5)
 return M
groups={};metadata=[]
for row in rows:
 id=row['id'];g=[]
 for d,t in [(3,'MASTER'),(2,'R0'),(1,'R1'),(0,'R2')]:g.append(build(row['number'],d).make(id,t,row['name']))
 groups[id]=g;metadata.append({**row,'lod_triangles':{o['tier']:len(o.data.polygons) for o in g},'material_count':1,'placement':'exterior habitat-only module, art scale; functional ecology, hydrology, safety, navigation and collision deferred'})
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
bpy.ops.wm.save_as_mainfile(filepath=str(D/'Priority_Resources_Habitats_009.blend'),compress=True)
bpy.ops.object.select_all(action='DESELECT')
for obs in groups.values():
 for ob in obs:
  if ob['tier']!='MASTER':ob.hide_set(False);ob.select_set(True)
bpy.ops.export_scene.gltf(filepath=str(D/'Priority_Resources_Habitats_009.glb'),export_format='GLB',use_selection=True,export_extras=True,export_vertex_color='ACTIVE')
(D/'manifest.json').write_text(json.dumps({'asset_count':len(metadata),'assets':metadata,'shared_material':'vertex palette; no runtime textures','blender':bpy.app.version_string},indent=2))
