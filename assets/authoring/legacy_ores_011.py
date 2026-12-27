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
STEM='Legacy_Ores_011'
def build(i,d):
 M=Mesh(12000+i*93,d);q=M.r
 def host(c=(.25,.25,.22),s=.62):
  M.boulder((0,0,.20),(s,s*.74,.22),c,i*17+3,flat=.45)
 if i==0:
  host((.25,.21,.15),.47);metallic_branch(M,(0,0,.25),.60,(.68,.29,.095),19,[3,5,7,11][d])
  for k in range([1,2,3,5][d]):M.boulder((.28*cos(k*2.4),.23*sin(k*2.4),.21),(.13,.09,.08),(.57,.25,.08),28+k)
 elif i==1:
  # Rounded banded botryoidal green masses.
  for k in range([2,4,6,10][d]):
   a=k*2.4;r=.36*sqrt(k/6);M.boulder((r*cos(a),r*.84*sin(a),.18),(.23,.19,.18),(.19,.43,.25),35+k,bands=lambda t,A:(.09,.26,.15)if int(12*t+1.4*sin(A))%3==0 else (.37,.60,.32)if int(12*t+1.4*sin(A))%3==1 else (.15,.38,.21),theta=a,flat=.75)
 elif i==2:
  host((.37,.24,.16),.56)
  for k in range([2,4,7,11][d]):
   a=k*2.4;r=.41*sqrt(k/7);prism(M,(r*cos(a),r*.72*sin(a),.36),.17,.11,.28+.13*sin(k),(.12,.28,.59),39+k,4,a,(.38*cos(a),.43*sin(a)),.13)
 elif i==3:
  # Rough brassy sulfide with irregular crests and oxidized matrix.
  M.boulder((0,0,.26),(.65,.48,.29),(.28,.25,.18),56,bands=lambda t,A:(.55,.43,.17)if int(t*10+3*sin(A))%3==0 else (.32,.30,.20),flat=.33)
  for k in range([2,3,6,10][d]):
   a=k*2.4;r=.39*sqrt(k/6);octa(M,(r*cos(a),r*.70*sin(a),.51-.09*r/.40),.11,.17,(.67,.49,.14),seed=k,tilt=a)
 elif i==4:
  host((.36,.34,.28),.55)
  for k in range([2,4,6,9][d]):
   a=k*2.4;r=.39*sqrt(k/6);prism(M,(r*cos(a),r*.75*sin(a),.31),.16,.13,.35+.12*sin(k),(.24,.17,.13),k,4,a,(.22*cos(a),.25*sin(a)),.28)
 elif i==5:
  for k in range([2,4,7,11][d]):
   a=k*2.399;r=.43*sqrt(k/7);M.boulder((r*cos(a),r*.77*sin(a),.15),(.25,.19,.16),(.32,.16,.12),31+k,bands=lambda t,A:(.47,.20,.095)if int(13*t+2*cos(A))%3==0 else (.22,.20,.20),theta=a,flat=.36)
 elif i==6:
  host((.29,.27,.22),.58)
  for k in range([2,4,7,11][d]):
   a=k*2.4;r=.44*sqrt(k/7);octa(M,(r*cos(a),r*.80*sin(a),.35),.19,.33+.07*sin(k),(.12,.14,.15),k,a)
 elif i==7:
  # Brown iron oxide rounded, botryoidal growth on earthy bed.
  M.boulder((0,0,.14),(.53,.40,.16),(.34,.23,.12),17)
  for k in range([4,7,11,19][d]):
   a=k*2.4;r=.42*sqrt(k/11);old=M.d;M.d=max(0,d-1);M.boulder((r*cos(a),r*.70*sin(a),.22+.05*cos(k)),(.14,.12,.12),(.31,.21,.10),k+40,flat=.93);M.d=old
 elif i==8:
  host((.36,.33,.27),.53)
  for k in range([2,4,6,9][d]):
   a=k*2.4;r=.38*sqrt(k/6);prism(M,(r*cos(a),r*.75*sin(a),.31),.18,.14,.28+.05*cos(k),(.54,.40,.23),k,4,a+.6,(.28*cos(a),.20*sin(a)),.20)
 elif i==9:
  host((.22,.23,.23),.52)
  for k in range([2,4,6,9][d]):
   a=k*2.4;r=.38*sqrt(k/6);s=.18+.03*sin(k);box_rough(M,(r*cos(a),r*.78*sin(a),.34+s*.75),(s,s*.89,s*.79),(.38,.40,.41),43+k,a,.036)
 elif i==10:
  host((.32,.29,.20),.51)
  for k in range([2,3,6,9][d]):
   a=k*2.4;r=.40*sqrt(k/6);prism(M,(r*cos(a),r*.75*sin(a),.32),.17,.17,.29+.07*cos(k),(.36,.24,.12),k,3,a,(.32*cos(a),.38*sin(a)),.42)
 elif i==11:
  # Loose dense gold nuggets, intentionally no quartz host.
  for k in range([3,5,9,15][d]):
   a=k*2.4;r=.43*sqrt((k+.5)/9);s=.16+.05*sin(k);M.boulder((r*cos(a),r*.73*sin(a),s*.52),(s,s*.67,s*.58),(.69,.48,.09),73+k,flat=.67,theta=a)
 elif i==12:
  host((.25,.27,.26),.42);metallic_branch(M,(0,0,.24),.62,(.62,.65,.68),37,[3,5,8,13][d])
  # fine hooked side tendrils make physical habit distinct from compact copper tree.
  for k in range([1,2,3,5][d]):
   a=k*2.4;A=Vector((.12*cos(a),.12*sin(a),.39));B=A+Vector((.21*cos(a+.6),.21*sin(a+.6),.18));C=B+Vector((.08*cos(a),.08*sin(a),-.11));rod(M,A,B,.018,(.57,.60,.62),k);rod(M,B,C,.014,(.62,.65,.67),k)
 elif i==13:
  # Bauxite pisolitic ore: distinct lateritic red nodules embedded in rough stock.
  M.boulder((0,0,.24),(.58,.45,.26),(.52,.25,.12),31,flat=.54)
  for k in range([3,6,11,17][d]):
   a=k*2.4;r=.41*sqrt(k/11);old=M.d;M.d=max(0,d-1);M.boulder((r*cos(a),r*.76*sin(a),.46-.12*r/.42+.04*sin(k)),(.12,.11,.10),(.63,.31,.13),56+k,flat=.92);M.d=old
 elif i==14:
  host((.41,.37,.31),.54)
  for k in range([2,3,6,9][d]):
   a=k*2.4;r=.40*sqrt(k/6);octa(M,(r*cos(a),r*.73*sin(a),.31),.20,.36+.10*sin(k),(.64,.54,.27),k,a+.23)
 elif i==15:
  for k in range([3,5,8,13][d]):
   a=k*.63;plate(M,(.039*sin(k),.055*cos(k),.025+k*.029),.30,.19,.038,(.23,.29,.34),k+52,N=6,theta=a,taper=.92)
 elif i==16:
  host((.29,.24,.18),.49)
  for k in range([3,5,9,15][d]):
   a=k*2.4;r=.36*sqrt(k/9);prism(M,(r*cos(a),r*.75*sin(a),.29),.055,.045,.47+.19*sin(k),(.48,.19,.10),k,5,a,(.45*cos(a),.42*sin(a)),.14)
 elif i==17:
  host((.40,.42,.36),.50)
  for k in range([2,3,5,8][d]):
   a=k*2.4;r=.32*sqrt(k/5);prism(M,(r*cos(a),r*.74*sin(a),.28),.23,.075,.62+.13*sin(k),(.58,.65,.51),37+k,4,a,(.34*cos(a),.28*sin(a)),.08)
 elif i==18:
  # Fan of pinkish fine lamellar sheet stacks (not simple recolored molybdenite layers).
  host((.39,.34,.35),.45)
  for k in range([3,5,8,13][d]):
   a=.26*k;plate(M,(.15*cos(a),.07*sin(a),.24+k*.033),.27-.008*k,.18-.004*k,.037,(.58,.45,.57),31+k,N=7,theta=a,taper=.85,wave=.22)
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
