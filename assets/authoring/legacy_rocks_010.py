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
STEM='Legacy_Rocks_010'
def build(i,d):
 M=Mesh(10000+i*89,d);q=M.r
 if i==0:
  # Individual water-rounded pebble scatter (not bulk fine gravel).
  cs=[(.38,.34,.28),(.31,.31,.29),(.47,.43,.34),(.22,.24,.23),(.57,.52,.41)]
  for k in range([3,6,10,17][d]):
   a=k*2.399;r=.42*sqrt((k+.4)/10);s=.12+.055*sin(k*1.7)
   M.boulder((r*cos(a),r*.78*sin(a),s*.50),(s,s*.76,s*.53),cs[k%len(cs)],k+20,theta=a,flat=.93)
 elif i==1:gravel_heap(M,[5,10,23,45][d],.68,.51,.28,(.41,.38,.31),43,.065,.92)
 elif i==2:
  # Fine stockpile with three spreading slopes and no bulky boulder form.
  M.boulder((0,0,.12),(.70,.53,.14),(.60,.49,.30),65,bands=lambda t,a:(.66,.54,.35) if .35+.13*sin(a)<t<.51+.10*sin(a) else (.58,.47,.31),flat=.93)
  for k in range([2,4,8,13][d]):
   a=k*2.399;r=.56*sqrt(k/max(1,[2,4,8,13][d]));plate(M,(r*cos(a),r*.65*sin(a),.13+.12*(1-r/.70)),.033,.027,.017,(.65,.53,.35),k,theta=k*.6)
 elif i==3:
  # Cohesive clay clods; one broad damp flattened cohesive mass.
  M.boulder((0,0,.16),(.46,.34,.17),(.35,.23,.13),13,flat=.46)
  for k in range([3,5,7,12][d]):
   a=k*2.4;r=.45*sqrt(k/7);M.boulder((r*cos(a),r*sin(a),.10),(.17,.14,.12),(.43,.29,.17),31+k,theta=a,flat=.37)
 elif i==4:
  for k in range([2,4,7,11][d]):
   a=k*2.4;r=.56*sqrt(k/7);s=.16+.07*sin(k+.5);box_rough(M,(r*cos(a),r*.7*sin(a),s*.78),(s,s*.69,s*.75),(.60,.58,.48),k+51,a,.24)
 elif i==5:
  for k in range([2,4,6,10][d]):
   a=k*2.39;r=.48*sqrt(k/6);s=.19+.06*sin(k*2)
   box_rough(M,(r*cos(a),r*.65*sin(a),.12+k*.008),(s*1.3,s*.8,.105),(.54,.38,.23),k,a,.13)
   if d>=1:plate(M,(r*cos(a),r*.65*sin(a),.23+k*.008),s*1.1,s*.76,.026,(.65,.48,.30),14+k,theta=a,taper=1)
 elif i==6:
  # Irregular thin fissile shards stacked and scattered.
  for k in range([3,5,8,13][d]):
   a=k*2.39;r=.45*sqrt(k/8);plate(M,(r*cos(a),r*sin(a),.024+k*.013),.23+.04*sin(k),.11+.03*cos(k),.025,(.24,.25,.24),k+77,theta=a,taper=.82)
 elif i==7:
  # Powdery angular chalk clods and broken faces.
  for k in range([3,4,7,11][d]):
   a=k*2.4;r=.42*sqrt(k/7);s=.16+.035*sin(k);M.boulder((r*cos(a),r*.80*sin(a),s*.62),(s,s*.68,s*.61),(.76,.73,.61),43+k,theta=a,flat=.44)
  gravel_heap(M,[2,3,5,9][d],.28,.22,.07,(.80,.76,.65),91,.035)
 elif i==8:
  # Pale striated gypsum rosette-like rough lumps.
  for k in range([2,3,5,8][d]):
   a=k*2.4;r=.44*sqrt(k/5);plate(M,(r*cos(a),r*.80*sin(a),.09+k*.014),.21,.13,.10,(.73,.70,.61),43+k,theta=a,taper=.78)
  M.boulder((0,0,.13),(.28,.23,.14),(.64,.63,.54),54,flat=.36)
 elif i==9:
  # Brown chalk cortex on flint with coherent dark conchoidal-looking exposed core.
  for k in range([2,4,6,9][d]):
   a=k*2.399;r=.44*sqrt(k/6);co=(.44,.38,.28)
   M.boulder((r*cos(a),r*.76*sin(a),.13),(.23,.15,.13),co,77+k,bands=lambda t,A:(.13,.15,.16)if .33+.17*sin(A)<t<.65+.14*sin(A)else co,theta=a,flat=.74)
 elif i==10:
  M.boulder((0,0,.37),(.65,.48,.39),(.40,.31,.22),31,flat=.48)
  for k in range([4,7,12,22][d]):
   a=k*2.399;r=.51*sqrt((k+.3)/12);z=.36+.39*sqrt(max(0,1-(r/.67)**2));s=.085+.03*sin(k)
   old=M.d;M.d=0 if d<=2 else 1;M.boulder((r*cos(a),r*.72*sin(a),z),(s,s*.74,s*.66),[(.62,.57,.44),(.28,.31,.29),(.52,.34,.24)][k%3],34+k,theta=a);M.d=old
 elif i==11:
  for k in range([2,3,5,7][d]):
   a=k*2.399;r=.44*sqrt(k/5);M.boulder((r*cos(a),r*.82*sin(a),.19),(.28,.21,.20),(.40,.39,.35),54+k,bands=lambda t,A: (.57,.53,.48)if int(17*t+6*sin(A*5))%4==0 else (.31,.31,.29)if int(11*t+3*cos(A))%3==0 else (.43,.41,.37),theta=a,flat=.51)
 elif i==12:
  # Hexagonal column fragments of differing broken heights.
  for k in range([2,3,5,8][d]):
   a=k*2.4;r=.36*sqrt(k/5);prism(M,(r*cos(a),r*sin(a),.02),.17,.15,.24+.14*sin(k*1.5),(.20,.22,.22),k,6,a,(.2*cos(a),.2*sin(a)),.03)
 elif i==13:
  # Fractured natural obsidian sheets; no shaped tool/weapon.
  for k in range([2,4,6,10][d]):
   a=k*2.4;r=.38*sqrt(k/6);plate(M,(r*cos(a),r*.78*sin(a),.055+k*.016),.22,.16,.10,(.055,.067,.082),14+k,N=5,theta=a,taper=.68,wave=.21)
 elif i==14:
  for k in range([2,3,5,8][d]):
   a=k*2.399;r=.37*sqrt(k/5);c=(.72,.69,.59);x=r*cos(a);y=r*.75*sin(a);M.boulder((x,y,.14),(.22,.18,.15),c,21+k,bands=lambda t,A: tuple(v*(.64 if int(t*20+A*5)%4==0 else 1) for v in c),theta=a,flat=.55)
   if d>=1:
    for j in range(3 if d>=2 else 1):pore(M,x+.06*cos(j*2.4),y+.06*sin(j*2.4),.285,.035,.017,c,j+k)
 elif i==15:
  for k in range([2,3,5,8][d]):
   a=k*2.399;r=.42*sqrt(k/5);x=r*cos(a);y=r*.76*sin(a);c=(.34,.19,.11);M.boulder((x,y,.16),(.23,.19,.17),c,48+k,bands=lambda t,A:tuple(v*(.52 if int(t*13+A*2)%4==0 else 1)for v in c),theta=a,flat=.40)
   if d>=1:pore(M,x,y,.323,.065,.038,c,k)
 elif i==16:
  for k in range([2,3,5,8][d]):
   a=k*2.399;r=.43*sqrt(k/5);M.boulder((r*cos(a),r*.74*sin(a),.13),(.30,.20,.14),(.64,.62,.56),63+k,bands=lambda t,A:(.32,.37,.35)if abs(t-(.52+.18*sin(A*2)))<.12 else (.71,.68,.61),theta=a,flat=.22)
 elif i==17:
  for k in range([3,5,8,13][d]):
   a=.21*sin(k);plate(M,(.025*sin(k),.04*cos(k),.035+k*.035),.30+.028*sin(k),.20+.02*cos(k),.037,(.25,.29,.31),74+k,N=5,theta=a,taper=.92)
 elif i==18:
  for k in range([3,4,6,9][d]):
   a=k*2.41;r=.32*sqrt(k/6);plate(M,(r*cos(a)*.55,r*sin(a)*.65,.035+k*.071),.30,.17,.076,(.46,.40,.32),81+k,theta=.25+.11*sin(k),taper=.82,wave=.38)
 elif i==19:
  M.boulder((0,0,.40),(.61,.44,.42),(.41,.38,.33),63,bands=lambda t,A:(.62,.58,.47)if int(10*t+1.1*sin(A*2))%3==0 else (.23,.25,.25)if int(10*t+.8*sin(A))%3==1 else (.43,.40,.35),theta=.12,flat=.47)
  for k in range([2,3,5,8][d]):plate(M,(.56*cos(k*2.4),.40*sin(k*2.4),.045),.14,.095,.065,(.36,.33,.28),63+k,theta=k*2.4)
 elif i==20:
  M.boulder((0,0,.13),(.58,.45,.15),(.18,.13,.085),18,flat=.71)
  for k in range([3,5,10,17][d]):
   a=k*2.39;r=.51*sqrt(k/10);old=M.d;M.d=max(0,d-1);M.boulder((r*cos(a),r*.72*sin(a),.18+.043*cos(k)),(.12,.10,.08),(.24,.17,.10),k+2,theta=a);M.d=old
   if k%2==0:rod(M,(r*cos(a)-.06,r*.72*sin(a),.24),(r*cos(a)+.09,r*.72*sin(a)+.07,.26),.008,(.38,.29,.13),k)
 return M
groups={};metadata=[]
for row in rows:
 id=row['id'];g=[]
 for d,tier in [(3,'MASTER'),(2,'R0'),(1,'R1'),(0,'R2')]:
  ob=build(row['number'],d).make(id,tier,row['name'])
  if row['old_id'] in ('river_pebble','river_gravel','river_sand','alluvial_clay','peat','pumice','scoria','opal','turquoise','jadeite'):
   for poly in ob.data.polygons:poly.use_smooth=True
  g.append(ob)
 groups[id]=g;metadata.append({**row,'lod_triangles':{o['tier']:len(o.data.polygons) for o in g},'material_count':1,'placement':'Independently addressable art stock or outdoor terrain; collision, exact resource quantity, functional integration and physical Android FPS not verified.'})
scene=bpy.context.scene;scene.render.engine='BLENDER_WORKBENCH';scene.display.shading.light='STUDIO';scene.display.shading.color_type='VERTEX';scene.display.shading.show_shadows=True;scene.display.shading.show_cavity=True;scene.display.shading.cavity_type='BOTH';scene.world.color=(.04,.04,.04);scene.render.film_transparent=True;scene.render.resolution_x=360;scene.render.resolution_y=360;scene.render.resolution_percentage=100;scene.render.image_settings.file_format='PNG'
bpy.ops.object.camera_add(location=(3,-5,3));cam=bpy.context.object;scene.camera=cam;cam.data.type='ORTHO'
for id,obs in groups.items():
 for a,oo in groups.items():
  for ob in oo:ob.hide_render=not(a==id and ob['tier']=='R0')
 vs=[v.co for v in obs[1].data.vertices];mi=Vector(tuple(min(v[k]for v in vs)for k in range(3)));ma=Vector(tuple(max(v[k]for v in vs)for k in range(3)));cen=(mi+ma)/2
 cam.location=cen+Vector((3,-5,3.5));cam.rotation_euler=(cen-cam.location).to_track_quat('-Z','Y').to_euler();cam.data.ortho_scale=max(ma-mi)*1.48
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
