import bpy, json, os, math, random, hashlib
from math import sin,cos,pi,sqrt
from mathutils import Vector,Quaternion
from pathlib import Path
D=Path(__file__).parent; rows=json.loads((D/'queue.json').read_text())
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
mat=bpy.data.materials.new("OriginFall rock and crystal | baked palette");mat.use_nodes=True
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
def box_rough(M,center,scale,c,seed=0,theta=0,power=.12):
 x,y,z=center;dx,dy,dz=scale;rr=random.Random(seed);v=[]
 for k in(-1,1):
  for j in(-1,1):
   for i in(-1,1):
    xx=i*dx*(1+rr.uniform(-power,power));yy=j*dy*(1+rr.uniform(-power,power));zz=k*dz*(1+rr.uniform(-power,power))
    v.append(M.point((x+xx*cos(theta)-yy*sin(theta),y+xx*sin(theta)+yy*cos(theta),z+zz),c))
 for f in((0,2,3,1),(4,5,7,6),(0,1,5,4),(2,6,7,3),(0,4,6,2),(1,3,7,5)):M.face(*(v[i]for i in f))
def plate(M,center,rx,ry,h,c,seed,N=None,theta=0,taper=.88,wave=.04):
 N=N or [5,6,8,12][M.d];rr=random.Random(seed);x,y,z=center;bot=[];top=[]
 for k in range(N):
  a=2*pi*k/N+theta;f=rr.uniform(.87,1.12);xx=rx*cos(a)*f;yy=ry*sin(a)*f
  bot.append(M.point((x+xx,y+yy,z-h*.5+wave*h*sin(k*2+seed)),c));top.append(M.point((x+xx*taper,y+yy*taper,z+h*.5+wave*h*cos(k*2+seed)),c))
 b=M.point((x,y,z-h*.5),c);t=M.point((x,y,z+h*.5),c)
 for i in range(N):
  k=(i+1)%N;M.face(b,bot[k],bot[i]);M.face(bot[i],bot[k],top[k],top[i]);M.face(t,top[i],top[k])
def gravel_heap(M,n,rx,ry,h,c,seed,grain=.12,roundness=.85):
 M.boulder((0,0,h*.42),(rx,ry,h*.55),c,seed,flat=.5)
 old=M.d;M.d=max(0,M.d-1)
 q=random.Random(seed)
 for k in range(n):
  a=k*2.399;rad=sqrt((k+.3)/n)*.91;xx=rx*rad*cos(a);yy=ry*rad*sin(a);zz=h*.43+h*.54*sqrt(max(0,1-rad*rad))
  s=grain*q.uniform(.64,1.22)
  M.boulder((xx,yy,zz),(s,s*q.uniform(.70,1.15),s*.58),c,seed*13+k,theta=a,flat=roundness)
 M.d=old
def pore(M,x,y,z,rad,dep,c,seed):
 # Small dark recessed faceted crater on visible rock relief. Art only; not a physical void specification.
 N=[5,6,8,12][M.d];outer=[];inner=[]
 for i in range(N):
  a=2*pi*i/N;rr=rad*(1+.12*sin(i*2+seed));outer.append(M.point((x+rr*cos(a),y+rr*sin(a),z),c));inner.append(M.point((x+rr*.55*cos(a),y+rr*.55*sin(a),z-dep),tuple(v*.32 for v in c)))
 p=M.point((x,y,z-dep),tuple(v*.25 for v in c))
 for i in range(N):k=(i+1)%N;M.face(outer[i],outer[k],inner[k],inner[i]);M.face(p,inner[i],inner[k])
def octa(M,base,r,h,c,seed=0,tilt=0):
 x,y,z=base;a0=tilt;ring=[M.point((x+r*cos(2*pi*i/4+a0),y+r*sin(2*pi*i/4+a0),z+h*.48),c)for i in range(4)];bot=M.point((x,y,z),c);top=M.point((x,y,z+h),c)
 for i in range(4):j=(i+1)%4;M.face(bot,ring[j],ring[i]);M.face(ring[i],ring[j],top)
def prism(M,center,rx,ry,h,c,seed=0,sides=6,theta=0,tilt=(0,0),point=.16):
 x,y,z=center;Q=Vector((0,0,1)).rotation_difference(Vector((tilt[0],tilt[1],1)).normalized());base=Vector(center);bot=[];top=[]
 for i in range(sides):
  a=theta+2*pi*i/sides;bot.append(M.point(base+Q@Vector((rx*cos(a),ry*sin(a),0)),c));top.append(M.point(base+Q@Vector((rx*.89*cos(a),ry*.89*sin(a),h*(1-point))),c))
 t=M.point(base+Q@Vector((0,0,h)),tuple(min(1,k*1.12)for k in c));b=M.point(base,c)
 for i in range(sides):j=(i+1)%sides;M.face(b,bot[j],bot[i]);M.face(bot[i],bot[j],top[j],top[i]);M.face(top[i],top[j],t)
def rod(M,A,B,r,c,seed=0,N=None):
 A=Vector(A);B=Vector(B);axis=(B-A).normalized();Q=Vector((0,0,1)).rotation_difference(axis);N=N or [4,5,6,10][M.d];rs=[]
 for p in(A,B):rs.append([M.point(p+Q@Vector((r*cos(2*pi*i/N),r*sin(2*pi*i/N),0)),c)for i in range(N)])
 b=M.point(A,c);t=M.point(B,c)
 for i in range(N):j=(i+1)%N;M.face(b,rs[0][j],rs[0][i]);M.face(rs[0][i],rs[0][j],rs[1][j],rs[1][i]);M.face(t,rs[1][i],rs[1][j])
def metallic_branch(M,base,scale,c,seed,n):
 q=random.Random(seed);x,y,z=base
 P=Vector((x,y,z));E=Vector((x+.15*scale,y+.08*scale,z+scale))
 rod(M,P,E,.048*scale,c,seed)
 for k in range(n):
  a=k*2.399;h=(k+.4)/n;A=P.lerp(E,h);B=A+Vector((.38*scale*cos(a),.38*scale*sin(a),.23*scale));rod(M,A,B,.034*scale,c,k)
  if M.d>=1:
   C=B+Vector((.22*scale*cos(a+.6),.22*scale*sin(a+.6),.16*scale));rod(M,B,C,.022*scale,c,k+99)
STEM='Legacy_Natural_Terrain_014'
def mix(a,b,t):return tuple(x+(y-x)*min(1,max(0,t))for x,y in zip(a,b))
def sample(i,x,y):
 u=x/24;v=y/24;noise=.10*sin(u*17+v*23)+.08*cos(u*31-v*16)+.04*sin(u*59+v*47);ground=(.24,.32,.16);wet=(.085,.28,.31);sand=(.54,.43,.27)
 if i==0:
  # River branches fan downstream into an exposed alluvial delta.
  center=.08*sin(v*6);spread=max(0,-v)*.69;dist=min(abs(u-center),abs(u-center-spread),abs(u-center+spread));width=.055+.065*max(0,-v)
  sea=v<-.83;water=dist<width or sea
  if water:z=.03;c=mix((.09,.27,.30),(.15,.37,.34),.45+noise)
  else:z=.07+min(1.10,(dist-width)*4.3)+.23*max(0,v);c=mix((.52,.41,.23),(.21,.33,.14),min(1,max(0,(dist-width)*4.0)))
 elif i==1:
  # Wind-deposited bluff and eroded gulley grooves across high block of loess.
  edge=.13*sin(u*5.2)+.04*cos(u*13)
  t=(v-edge);z=.15+5.8/(1+math.exp(-11*t))
  z+=.32*sin(u*13+v*4)*max(0,1-abs(t)*4)+noise*.60
  r=max(0,1-abs(t)*2.5);c=mix((.26,.35,.18),(.57,.42,.25),r)
  c=mix(c,(.41,.30,.18),.28*max(0,sin(u*14+v*2))*r)
 elif i==2:
  # Crescent glacial moraine ridges and shallow tarn.
  rr=sqrt((u+.07)**2+(v+.12)**2);z=.25+3.1*math.exp(-((rr-.62)/.11)**2)+.22*sin(u*13)*cos(v*9)
  water=rr<.30
  if water:z=.11;c=(.15,.35,.43)
  else:c=mix((.29,.33,.27),(.50,.48,.42),.6*math.exp(-((rr-.62)/.17)**2)+noise);z+=.25*noise
 elif i==3:
  center=.40*sin(v*2.7);d=abs(u-center);width=.20+.055*cos(v*6)
  water=d<width
  if water:z=.03;c=mix((.08,.27,.33),(.13,.39,.38),.45+noise)
  else:
   bar=(d-width);z=.07+min(1.25,bar*3.1);inside=(u-center)*v>0
   c=mix((.57,.45,.28),(.21,.33,.13),min(1,bar*3.5))
   if inside and bar<.14:c=mix(c,(.33,.31,.20),.42+.20*sin(v*11))
 elif i==4:
  coast=.08*sin(u*5)+.07*cos(u*9);dist=v-coast
  if dist<0:z=.03;c=mix((.07,.20,.27),(.12,.36,.39),max(0,1+dist*5))
  else:z=.08+min(1.8,dist*2.6)+.09*sin(u*10+v*5);c=mix((.12,.14,.15),(.25,.26,.23),min(1,dist*2))
  if abs(dist)<.055:c=mix(c,(.48,.53,.51),.52)
 elif i==5:
  coast=-.08+.11*sin(u*4.3)+.05*cos(u*8);dist=v-coast
  if dist<0:z=.025;c=mix((.055,.25,.32),(.22,.57,.56),max(0,1+dist*4))
  else:z=.06+min(1.,dist*1.8)+.06*sin(v*8+u*5);c=mix((.75,.67,.45),(.46,.48,.28),min(1,dist*1.5))
  if -.32<dist<-.10:c=mix(c,(.39,.44,.32),.40+.23*sin(u*12+v*15))
 elif i==6:
  # Asymmetrical wind-sculpted dune ridges, no water.
  phase=5.3*u+1.6*sin(v*2.9)+.64*cos(v*5.1);ridge=(.5+.5*sin(phase))**1.8;z=.12+3.55*ridge+.32*sin(v*4+u*3)
  c=mix((.65,.47,.25),(.84,.64,.35),.31+.5*ridge);c=mix(c,(.49,.35,.19),.20*max(0,cos(phase)))
 elif i==7:
  # Irregular solidified lava flow lobes in ash landscape.
  flow=.5+.5*sin(u*8+2*sin(v*3));z=.18+.76*flow+.44*sin(u*4-v*5)+noise*.8
  z=max(.03,z);c=mix((.10,.105,.11),(.27,.25,.22),.68*flow+noise)
  if sin(v*7+u*10)>.83:c=mix(c,(.35,.28,.19),.38)
 elif i==8:
  # Karst cliff and sinkhole apron outside a sealed visual cave entrance.
  z=.15+4.4*math.exp(-((v-.48)/.25)**2)*(1-.38*math.exp(-(u/.22)**2))+1.25*max(0,v)
  z+=.20*cos(u*15)*max(0,v);c=mix((.23,.34,.15),(.58,.56,.45),min(1,z/3.8));c=mix(c,(.43,.41,.34),noise)
 elif i==9:
  z=.10+3.0*math.exp(-((v-.36)/.34)**2)+.85*sin(u*8+v*4)*max(0,v)+noise*.35
  z=max(.025,z);c=mix((.15,.15,.16),(.25,.23,.21),min(1,z/3.0));c=mix(c,(.33,.26,.17),.15+.12*sin(u*12+v*10))
 elif i==10:
  ridge=math.exp(-((u+.17*sin(v*4))/.29)**2);z=.32+7.5*ridge*(.62+.38*cos(v*4)**2)+.45*sin(u*9+v*3)
  z=max(.06,z);c=mix((.25,.35,.17),(.45,.43,.38),min(1,z/4.5));c=mix(c,(.58,.54,.48),.20*noise+.14*max(0,sin(u*16+v*7)))
 elif i==11:
  r=sqrt((u-.10)**2+(v+.08)**2);z=.20+3.4*min(1,max(0,(r-.30)/.70))**1.3+.25*sin(u*8)*cos(v*6)
  bands=int(z/.44)%3;c=[(.37,.27,.17),(.53,.40,.24),(.28,.24,.20)][bands];c=mix(c,(.22,.31,.15),max(0,1-r)*.25)
 elif i==12:
  # Salt crust polygon traces and shallow basin centre (no artificial pan).
  r=sqrt((u+.12)**2+(v-.07)**2);z=.03+.26*r*r+.07*sin(u*12)*cos(v*14)
  pat=abs(sin(u*27))*abs(sin((u*.5+v*.866)*27))*abs(sin((u*.5-v*.866)*27))
  c=mix((.48,.45,.38),(.80,.77,.64),max(0,min(1,.7+noise+pat*.22)))
  if pat<.025:c=mix(c,(.45,.42,.34),.4)
 elif i==13:
  # Natural impact crater with ejecta ridge; no settlement or extraction shell.
  r=sqrt((u-.05)**2+(v+.06)**2);rim=3.6*math.exp(-((r-.56)/.075)**2);bowl=-2.1*max(0,1-r/.55)**2
  z=.45+rim+bowl+.23*sin(u*14)*sin(v*13);c=mix((.37,.31,.22),(.37,.36,.32),min(1,rim/2.6));c=mix(c,(.22,.25,.28),max(0,1-r/.5)*.72)
 else:
  # Natural desert oasis pool with low arid rim and dune away from central fresh water.
  r=sqrt((u+.08)**2/.30+(v-.07)**2/.19);water=r<1
  if water:z=.10;c=mix((.09,.31,.33),(.20,.48,.43),max(0,r-.25))
  else:
   z=.16+min(1.5,(r-1)*.88)+.85*max(0,sin(u*5+v*2))*(min(1,max(0,(r-1)*.55)))
   c=mix((.26,.40,.18),(.72,.53,.27),min(1,max(0,(r-1)*1.9)))
 return z,tuple(max(0,min(1,k*(1+noise*.22)))for k in c)
def terrain(M,i,N):
 vv=[]
 for j in range(N+1):
  for k in range(N+1):
   x=-24+48*k/N;y=-24+48*j/N;z,c=sample(i,x,y);vv.append(M.point((x,y,z),c))
 for j in range(N):
  for k in range(N):
   a=j*(N+1)+k;M.face(vv[a],vv[a+1],vv[a+N+2],vv[a+N+1])
def rock_on(M,kind,x,y,s,c,seed,flat=.62):
 z,_=sample(kind,x,y);old=M.d;M.d=max(0,old-1);M.boulder((x,y,z+s*.22),(s,s*.69,s*.46),c,seed,theta=seed*.37,flat=flat);M.d=old
def sealed_entrance(M,kind,x,y,w,h,col):
 # Natural arch-shaped outside silhouette: dark sealed visual opening plane only.
 z,_=sample(kind,x,y);N=[7,10,14,22][M.d];base=[];inner=[]
 for i in range(N):
  a=pi*i/(N-1);px=x+w*cos(a);pz=z+h*sin(a)
  base.append(M.point((px,y-.12,pz),col));inner.append(M.point((x+w*.72*cos(a),y-.21,z+h*.73*sin(a)),(.055,.055,.049)))
 bot=M.point((x,y-.23,z),(.038,.039,.038))
 for i in range(N-1):M.face(base[i],base[i+1],inner[i+1],inner[i]);M.face(bot,inner[i+1],inner[i])
def reed_blade(M,x,y,z,h,seed):
 a=seed*2.4;side=Vector((-.10*sin(a),.10*cos(a),0));base=Vector((x,y,z));mid=base+Vector((.27*cos(a),.27*sin(a),h*.56));tip=base+Vector((.60*cos(a),.60*sin(a),h));c=(.27,.44,.15)
 a,b,c1,d,e=[M.point(q,c)for q in(base,mid+side,tip,mid-side,mid+Vector((0,0,.035)))]
 M.face(a,b,e);M.face(b,c1,e);M.face(c1,d,e);M.face(d,a,e)
def build(i,d):
 M=Mesh(18300+i*57,d);terrain(M,i,[6,12,24,48][d]);q=M.r
 if i in(1,2,4,7,10,11,13):
  n=[3,6,12,26][d]
  for k in range(n):
   a=k*2.4;r=.77*sqrt((k+.3)/n);x=24*r*cos(a);y=24*r*sin(a)
   if i==1:y=3+q.uniform(-3.2,4)
   elif i==2:x=14*cos(a);y=12*sin(a)
   elif i==4:y=3+q.uniform(0,6)
   elif i==7:x=q.uniform(-18,18);y=q.uniform(-18,18)
   elif i==10:x=3*sin(a);y=q.uniform(-19,19)
   elif i==13:x=14*cos(a);y=14*sin(a)
   c={1:(.49,.36,.21),2:(.43,.45,.43),4:(.13,.16,.17),7:(.12,.13,.14),10:(.47,.43,.37),11:(.39,.30,.21),13:(.30,.29,.26)}[i]
   rock_on(M,i,x,y,q.uniform(.45,1.35),c,k+40,.41 if i in(7,10)else .62)
 elif i==5:
  for k in range([2,4,7,14][d]):rock_on(M,i,-19+k*5.0,-4.5+1.3*sin(k),.45,(.67,.65,.50),k,.73)
 elif i in(8,9):
  # Distinct cliff portal exterior, entrance represented by dark sealed area and rock overhang.
  color=(.52,.50,.42)if i==8 else (.16,.17,.18)
  for k in range([2,4,6,10][d]):rock_on(M,i,-8+k*16/max(1,[2,4,6,10][d]-1),11.5+1.5*sin(k),1.6+.40*cos(k),color,k,.36)
  sealed_entrance(M,i,0,7.4,3.5 if i==8 else 4.3,3.0 if i==8 else 2.1,color)
  for x in(-3.7,3.7):rock_on(M,i,x,8.0,1.9,color,13+int(x),.31)
 elif i==14:
  n=[5,10,18,34][d]
  for k in range(n):
   a=k*2.399;r=.96+q.uniform(.02,.23);x=24*(sqrt(.30)*r*cos(a)-.08);y=24*(sqrt(.19)*r*sin(a)+.07);z,_=sample(i,x,y);reed_blade(M,x,y,z,1.2+.6*sin(k),k)
 return M
groups={};metadata=[]
for row in rows:
 id=row['id'];g=[]
 for d,tier in [(3,'MASTER'),(2,'R0'),(1,'R1'),(0,'R2')]:
  ob=build(row['number'],d).make(id,tier,row['name'])
  for poly in ob.data.polygons:
   if poly.index < 2*[6,12,24,48][d]**2:poly.use_smooth=True
  g.append(ob)
 groups[id]=g;metadata.append({**row,'lod_triangles':{o['tier']:len(o.data.polygons) for o in g},'material_count':1,'placement':'Independently addressable art stock or outdoor terrain; collision, exact resource quantity, functional integration and physical Android FPS not verified.'})
scene=bpy.context.scene;scene.render.engine='BLENDER_WORKBENCH';scene.display.shading.light='STUDIO';scene.display.shading.color_type='VERTEX';scene.display.shading.show_shadows=True;scene.display.shading.show_cavity=True;scene.display.shading.cavity_type='BOTH';scene.world.color=(.04,.04,.04);scene.render.film_transparent=True;scene.render.resolution_x=360;scene.render.resolution_y=360;scene.render.resolution_percentage=100;scene.render.image_settings.file_format='PNG'
bpy.ops.object.camera_add(location=(3,-5,3));cam=bpy.context.object;scene.camera=cam;cam.data.type='ORTHO'
for id,obs in groups.items():
 for a,oo in groups.items():
  for ob in oo:ob.hide_render=not(a==id and ob['tier']=='R0')
 vs=[v.co for v in obs[1].data.vertices];mi=Vector(tuple(min(v[k]for v in vs)for k in range(3)));ma=Vector(tuple(max(v[k]for v in vs)for k in range(3)));cen=(mi+ma)/2
 cam.location=cen+Vector((52,-65,68));cam.rotation_euler=(cen-cam.location).to_track_quat('-Z','Y').to_euler();cam.data.ortho_scale=max(ma-mi)*1.48
 scene.render.filepath=str(D/(id+'.png'));bpy.ops.render.render(write_still=True)
for obs in groups.values():
 for ob in obs:ob.hide_render=False;ob.hide_set(ob['tier']!='R0')
bpy.ops.wm.save_as_mainfile(filepath=str(D/(STEM+'.blend')),compress=True)
bpy.ops.object.select_all(action='DESELECT')
for obs in groups.values():
 for ob in obs:
  if ob['tier']!='MASTER':ob.hide_set(False);ob.select_set(True)
bpy.ops.export_scene.gltf(filepath=str(D/(STEM+'.glb')),export_format='GLB',use_selection=True,export_extras=True,export_vertex_color='ACTIVE')
(D/'manifest.json').write_text(json.dumps({'asset_count':len(metadata),'assets':metadata,'shared_material':'vertex palette; no runtime textures','blender':bpy.app.version_string},indent=2))
