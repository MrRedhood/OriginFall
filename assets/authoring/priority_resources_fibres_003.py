import bpy,json,math,random,os
from mathutils import Vector
from pathlib import Path
from math import sin,cos,pi,sqrt
D=Path(__file__).parent; data=json.loads((D/'queue.json').read_text())
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
mat=bpy.data.materials.new('OriginFall raw fibre | baked shared palette');mat.use_nodes=True
p=mat.node_tree.nodes.get('Principled BSDF');n=mat.node_tree.nodes.new('ShaderNodeVertexColor');n.layer_name='Palette';mat.node_tree.links.new(n.outputs['Color'],p.inputs['Base Color']);p.inputs['Roughness'].default_value=.85
class Mesh:
 def __init__(self,d,seed):self.v=[];self.f=[];self.c=[];self.d=d;self.q=random.Random(seed);self.seed=seed
 def point(self,p,c,j=1):
  self.v.append(tuple(p));self.c.append(tuple(max(0,min(1,x*j)) for x in c)+(1,));return len(self.v)-1
 def face(self,*v):
  if len(v)==4:self.f.extend(((v[0],v[1],v[2]),(v[0],v[2],v[3])))
  else:self.f.append(v)
 def grain(self,xyz,size,c,form,rotation,seed=0):
  # Morphology is generated in local coordinates: longitudinal furrows, wedge kernels, lobes, flattened discs, ribbed seed coats.
  q=random.Random(seed);sx,sy,sz=size;cx,cy,cz=xyz;N=[5,6,8,12][self.d];R=[2,3,3,6][self.d];a0=rotation
  bot=self.point((cx,cy,cz-sz),c,.75);rings=[]
  for j in range(1,R+1):
   t=pi*j/(R+1);ring=[]
   for i in range(N):
    a=2*pi*i/N
    rr=sin(t)
    wav=1.0
    if form in ('rice','wheat','cumin','carrot'):wav+=.10*cos(a*3)+.07*sin(t*2)
    if form in ('maize','onion','beet'):wav+=.18*cos(a*3+seed)+.08*cos(a*5)
    if form=='chickpea':wav+=.17*cos(a*3)+.10*sin(t*3)
    if form in ('peanut','tuber'):wav+=.13*sin(a*3+t*3)+.045*cos(a*6-t)
    if form in ('coriander','okra','spinach'):wav+=.085*cos(a*5)+.08*sin(t*3)
    if form=='garlic':wav*=.82+.21*(-cos(t))
    if form=='sunflower':wav*=.86+.15*sin(t)
    if form=='sesame':wav*=.83+.16*(1+cos(a))
    if form=='millet':wav*=.88+.08*cos(a*4)
    xx=sx*cos(a)*rr*wav;yy=sy*sin(a)*rr*wav;zz=-sz*cos(t)
    # darker longitudinal stripes/furrows and lighter highlights 
    pigment=1+.08*cos(a*3+seed)+.07*cos(t*4)
    if form=='sunflower':pigment=.65 if abs(sin(a))<.35 else 1.25
    if form in ('wheat','rice','cumin','carrot','coriander'):pigment=.68 if abs(cos(a*2))>.95 else 1.12
    ring.append(self.point((cx+xx*cos(a0)-yy*sin(a0),cy+xx*sin(a0)+yy*cos(a0),cz+zz),c,pigment*q.uniform(.89,1.09)))
   rings.append(ring)
  top=self.point((cx+sx*.04*cos(rotation),cy+sy*.04*sin(rotation),cz+sz),c,1.13)
  for i in range(N):
   j=(i+1)%N;self.face(bot,rings[0][j],rings[0][i])
   for k in range(R-1):self.face(rings[k][i],rings[k][j],rings[k+1][j],rings[k+1][i])
   self.face(rings[-1][i],rings[-1][j],top)
 def tube(self,a,b,r0,r1,c,seed=0,rings=2):
  a=Vector(a);b=Vector(b);axis=(b-a).normalized();Q=Vector((0,0,1)).rotation_difference(axis);N=[5,6,8,12][self.d];rs=[]
  for j in range(rings):
   t=j/(rings-1);rad=r0+(r1-r0)*t
   rr=[]
   for i in range(N):
    ang=i*2*pi/N;rr.append(self.point(a+(b-a)*t+Q@Vector((rad*cos(ang),rad*sin(ang),0)),c,.83+.25*(i%3)/2))
   rs.append(rr)
  for j in range(rings-1):
   for i in range(N):
    ii=(i+1)%N;self.face(rs[j][i],rs[j][ii],rs[j+1][ii],rs[j+1][i])
  x=self.point(a,c,.65);y=self.point(b,c,1.2)
  for i in range(N):
   ii=(i+1)%N;self.face(x,rs[0][ii],rs[0][i]);self.face(y,rs[-1][i],rs[-1][ii])
 def leaf(self,a,b,width,col,angle):
  a=Vector(a);b=Vector(b);d=b-a;side=Vector((cos(angle),sin(angle),0))*width;mid=a+d*.48;v=[self.point(a,col,.78),self.point(mid+side,col,.94),self.point(b,col,1.13),self.point(mid-side,col,1.05),self.point(mid+Vector((0,0,width*.25)),col,1.17)];self.face(v[0],v[1],v[4]);self.face(v[1],v[2],v[4]);self.face(v[2],v[3],v[4]);self.face(v[3],v[0],v[4])
 def mound(self,c,rx,ry,h,seed):
  N=[8,10,16,28][self.d];rings=[2,3,4,7][self.d];q=random.Random(seed);rs=[]
  for j in range(rings):
   t=(j+1)/rings;rg=[]
   for i in range(N):
    a=i*2*pi/N; r=t*(1+.04*sin(5*a+seed)+.03*cos(3*a))
    z=h*(max(0,1-t*t)**.65)+.003+.003*sin(a*7+seed+j)
    rg.append(self.point((rx*r*cos(a),ry*r*sin(a),z),c,q.uniform(.74,1.25)))
   rs.append(rg)
  top=self.point((0,0,h+.003),c,1.08)
  for i in range(N):
   ii=(i+1)%N;self.face(top,rs[0][i],rs[0][ii])
   for j in range(rings-1):self.face(rs[j][i],rs[j+1][i],rs[j+1][ii],rs[j][ii])
  b=self.point((0,0,-.002),c,.63)
  for i in range(N):self.face(b,rs[-1][(i+1)%N],rs[-1][i])
 def make(self,id,tier,name):
  mesh=bpy.data.meshes.new(id+'_'+tier+'_mesh');mesh.from_pydata(self.v,[],self.f);mesh.update();att=mesh.color_attributes.new('Palette','BYTE_COLOR','POINT')
  for a,c in zip(att.data,self.c):a.color=c
  mesh.color_attributes.active_color=att;ob=bpy.data.objects.new(id+'_'+tier,mesh);bpy.context.collection.objects.link(ob);mesh.materials.append(mat);ob['originfall_asset_id']=id;ob['name']=name;ob['tier']=tier
  for poly in mesh.polygons:poly.use_smooth=True
  return ob
def strand(M,pts,r,c,phase=0):
 N=[3,4,5,8][M.d];rs=[]
 for j,P in enumerate(pts):
  p=Vector(P);v=Vector(pts[min(j+1,len(pts)-1)])-Vector(pts[max(j-1,0)]);axis=v.normalized();Q=Vector((0,0,1)).rotation_difference(axis);rr=[]
  for i in range(N):
   a=i*2*pi/N;rr.append(M.point(p+Q@Vector((r*cos(a),r*sin(a),0)),c,.81+.32*(.5+.5*sin(a+phase+j*.24))))
  rs.append(rr)
 for j in range(len(rs)-1):
  for i in range(N):
   k=(i+1)%N;M.face(rs[j][i],rs[j][k],rs[j+1][k],rs[j+1][i])
 a=M.point(pts[0],c,.76);b=M.point(pts[-1],c,1.06)
 for i in range(N):
  k=(i+1)%N;M.face(a,rs[0][k],rs[0][i]);M.face(b,rs[-1][i],rs[-1][k])
def box(M,center,scale,c):
 x,y,z=center;dx,dy,dz=scale;v=[M.point((x+i*dx,y+j*dy,z+k*dz),c,.89+.14*(i+j+k+3)/6)for k in(-1,1)for j in(-1,1)for i in(-1,1)]
 for face in((0,2,3,1),(4,5,7,6),(0,1,5,4),(2,6,7,3),(0,4,6,2),(1,3,7,5)):M.face(*(v[i]for i in face))
def bundle(M,num,c,long,radius,spread,wave,shape='straight'):
 d=M.d;q=M.q;n=[2,4,8,23][d]
 for k in range(n):
  # Arranged strands with diverse natural bends. Each strand carries own geometry.
  a=k*2.399;r=spread*sqrt((k+.4)/n);yy=r*cos(a);zz=r*sin(a)+spread+.012
  seg=[3,5,7,18][d];pts=[]
  for j in range(seg):
   t=j/(seg-1);x=(t-.5)*long+q.uniform(-.009,.009);y=yy+wave*sin(t*4*pi+a);z=zz+wave*.55*cos(t*3*pi+a)+.014*cos(t*pi)
   if shape=='curl':y+=wave*1.4*sin(t*10*pi);z+=wave*.8*cos(t*10*pi)
   if shape=='fan':y+=spread*(t-.5)*cos(a)*1.8;z+=.02*t
   pts.append((x,y,z))
  strand(M,pts,radius*q.uniform(.78,1.18),c,a)
 # low-bulk tight binding bands in distinct places, not decorative textile.
 for x in(-long*.24,long*.22):
  N=[6,8,10,20][d];pts=[(x,spread*1.02*cos(2*pi*j/N),spread+.011+spread*1.04*sin(2*pi*j/N)) for j in range(N+1)]
  # duplicate endpoint positions are only connected to neighboring distinct rings; end caps share geometry but no degenerate tris.
  strand(M,pts,.0035,(.25,.17,.085),x)
def blob(M,xyz,size,c,seed):M.grain(xyz,size,c,'tuber',0.2*seed,seed)
def bale(M,kind,c,shape=(.19,.125,.09)):
 # actual rectangular bale outer silhouette with a compressed matted fibre surface and tight bandings.
 dx,dy,dz=shape;box(M,(0,0,dz),shape,c);q=M.q
 n=[4,6,11,30][M.d]
 for i in range(n):
  a=i*2.399;x=dx*.86*cos(a)*sqrt((i+1)/n);y=dy*.87*sin(a)*sqrt((i+1)/n);z=2*dz+.004
  if kind=='cotton':blob(M,(x,y,z),(.040,.034,.020),c,i)
  elif kind=='recycled':
   co=[(.48,.28,.23),(.30,.39,.44),(.56,.50,.35),(.39,.24,.27),(.43,.47,.28)][i%5];M.leaf((x-.028,y,z),(x+.035,y+.014,z+.009),.018,co,a)
  else:
   pts=[(x+.030*cos(k*.8+a),y+.015*sin(k*.8+a),z+.006*sin(k))for k in range([3,5,6,12][M.d])];strand(M,pts,.0047,c,a)
 for x in(-dx*.56,dx*.56):
  box(M,(x,0,2*dz+.009),(.008,dy+.013,.004),(.23,.15,.065));box(M,(x,-dy-.001,dz),(.008,.004,dz+.008),(.23,.15,.065));box(M,(x,dy+.001,dz),(.008,.004,dz+.008),(.23,.15,.065))
def open_cocoon(M,xyz,s,c,rot):
 x,y,z=xyz;N=[6,7,8,14][M.d];R=[3,3,4,7][M.d];sx,sy,sz=s;rr=[]
 # Elliptic hollow where silkmoth emerged; cut end visible.
 for outer in [1,.76]:
  rs=[]
  for j in range(R):
   t=.17+(pi*.73-.17)*j/(R-1);row=[]
   for i in range(N):
    a=2*pi*i/N;xx=sx*cos(t);yy=sy*sin(t)*cos(a)*outer;zz=sz*sin(t)*sin(a)*outer
    row.append(M.point((x+xx*cos(rot)-yy*sin(rot),y+xx*sin(rot)+yy*cos(rot),z+zz),c,(.85 if outer<1 else 1.08)+.12*sin(i*2+j)))
   rs.append(row)
  rr.append(rs)
 for k,rs in enumerate(rr):
  for j in range(R-1):
   for i in range(N):
    u=(i+1)%N;a,b,c,d=rs[j][i],rs[j][u],rs[j+1][u],rs[j+1][i]
    M.face(a,b,c,d) if k==0 else M.face(a,d,c,b)
 for j in (0,R-1):
  for i in range(N):
   u=(i+1)%N;M.face(rr[0][j][i],rr[0][j][u],rr[1][j][u],rr[1][j][i])
def build(num,d):
 M=Mesh(d,5000+num*35);q=M.q
 if num in (1,4,5):
  n=([3,5,9,19] if num==5 else [3,6,12,19])[d];c={1:(.82,.76,.58),4:(.48,.33,.17),5:(.73,.59,.40)}[num]
  for k in range(n):
   a=k*2.399;rad=.13*sqrt((k+.4)/n);x=rad*cos(a);y=rad*.8*sin(a);z=.027+.015*(k%3==0)
   if num==5:open_cocoon(M,(x,y,z),(.041,.025,.026),c,a)
   else:M.grain((x,y,z),(.037 if num==1 else .046,.021 if num==1 else .026,.022),c,'tuber' if num==4 else 'rice',a,k)
   if num==4 and k%3==0:M.tube((x+.032*cos(a),y+.032*sin(a),z),(x+.047*cos(a),y+.047*sin(a),z+.012),.0038,.0025,(.29,.19,.10),k)
 elif num==2:
  for k in range([4,7,13,22][d]):
   a=k*2.399;r=.13*sqrt((k+.2)/15);x=r*cos(a);y=r*sin(a);z=.012+.012*(k%4)
   A=Vector((x-.035*cos(a),y-.035*sin(a),z));B=Vector((x+.065*cos(a),y+.065*sin(a),z+.015));W=Vector((-sin(a),cos(a),0));P=[M.point(A,(.19,.40,.13),.73)]
   for j in range(1,6):
    t=j/6;w=.037*sin(pi*t)*(1+.11*(-1)**j);P.append(M.point(A.lerp(B,t)+W*w,(.23,.43,.14),.80+j*.04))
   P.append(M.point(B,(.27,.49,.13),1.15))
   for j in range(5,0,-1):
    t=j/6;w=.037*sin(pi*t)*(1+.11*(-1)**j);P.append(M.point(A.lerp(B,t)-W*w,(.19,.42,.12),1-.025*j))
   cc=M.point(A.lerp(B,.43)+Vector((0,0,.006)),(.33,.49,.15),1.12)
   for j in range(len(P)):M.face(cc,P[j],P[(j+1)%len(P)])
   if d>1:M.tube(A,B,.0015,.0007,(.48,.58,.22),k)
 elif num==3:
  # Low continuous silk skein with visible loops and tied middle.
  for k in range([1,3,5,12][d]):
   seg=[10,15,22,48][d];rr=.058+k*.0018;pts=[(.11*cos(t*2*pi/(seg-1)),rr*sin(t*2*pi/(seg-1)),.014+k*.003+.005*cos(4*pi*t/(seg-1)))for t in range(seg)]
   strand(M,pts,.0033,(.77,.66,.43),k)
  box(M,(0,0,.026),(.010,.081,.008),(.43,.29,.13))
 elif num==7:bale(M,'cotton',(.76,.75,.64),(.17,.12,.09))
 elif num==8:
  for k in range([4,8,18,35][d]):
   a=k*2.399;r=.13*sqrt((k+.4)/18);x=r*cos(a);y=r*sin(a);z=.018+.009*(k%3)
   M.grain((x,y,z),(.022,.013,.012),(.28,.23,.15),'onion',a,k)
   if k%2==0:blob(M,(x+.008*cos(a),y+.008*sin(a),z+.010),(.013,.009,.007),(.63,.59,.45),k)
 elif num==9:bundle(M,num,(.64,.50,.27),.42,.0055,.046,.006)
 elif num==10:bundle(M,num,(.44,.29,.12),.38,.009,.062,.013,'fan')
 elif num==12:bundle(M,num,(.72,.71,.58),.46,.0045,.031,.005)
 elif num==14:bale(M,'coir',(.36,.21,.095),(.19,.125,.078))
 elif num==15:bundle(M,num,(.63,.60,.35),.34,.0065,.065,.010,'fan')
 elif num==17:
  # Open kapok pod with pale fine fibre; scattered tufts.
  for k in range([2,3,5,8][d]):
   a=k*2.4;rad=.105*sqrt(k/8);x=rad*cos(a);y=rad*sin(a)
   blob(M,(x,y,.025),(.049,.024,.021),(.43,.25,.12),k)
   for j in range(2+(d>1)):blob(M,(x+.021*cos(a+j),y+.021*sin(a+j),.044+.012*j),(.036,.030,.021),(.86,.80,.65),k+j)
 elif num==18:
  for k in range([3,6,10,16][d]):
   a=.15*sin(k);y=.017*(k%5-2);z=.011+k//5*.011
   # Flattened wet pale strips with torn fibers.
   M.leaf((-.20,y,z),(.20,y+.020*sin(k),z+.015),.021,(.65,.57,.32),pi/2)
   if d>1 and k%2==0:M.tube((-.18,y,z+.004),(.195,y+.017*sin(k),z+.018),.0028,.001,(.79,.70,.40),k)
 elif num in (20,21,22):
  col={20:(.69,.65,.49),21:(.53,.47,.37),22:(.79,.70,.51)}[num]
  M.mound(col,.18,.13,.058,num)
  n=[3,5,9,25][d]
  for k in range(n):
   a=k*2.399;r=.15*sqrt((k+.3)/n);x=r*cos(a);y=r*.78*sin(a);z=.045+.016*(1-r/.15)
   if num==21:
    # Soft fine undercoat tufts, individual narrow combed lock form.
    blob(M,(x,y,z),(.052,.028,.018),col,k)
    if d>0:strand(M,[(x-.028+.056*j/6,y+.006*sin(j),z+.015) for j in range(7)],.0027,col,k)
   elif num==20:
    # Rounded fleece masses are textured with a small number of visible thick crimped locks.
    blob(M,(x,y,z),(.036,.031,.026),col,k)
    if k%2==0:
     seg=[7,9,15,26][d];rr=.008;length=.038
     pts=[(x+length*(j/(seg-1)-.5)*cos(a)+rr*cos(2*pi*j/(seg-1)*1.6),y+length*(j/(seg-1)-.5)*sin(a)+rr*sin(2*pi*j/(seg-1)*1.6),z+.020+.005*sin(2*pi*j/(seg-1)*1.6))for j in range(seg)]
     strand(M,pts,.005,col,k)
   else:
    # Mohair long, smooth, elongated crimped locks rather than wool's rounded curls.
    seg=[7,11,17,27][d];rr=.006;length=.094
    pts=[(x+length*(j/(seg-1)-.5)*cos(a)+rr*cos(2*pi*j/(seg-1)*1.2),y+length*(j/(seg-1)-.5)*sin(a)+rr*sin(2*pi*j/(seg-1)*1.2),z+.007*sin(2*pi*j/(seg-1)*1.2))for j in range(seg)]
    strand(M,pts,.007,col,k)
 elif num==25:
  # Combed synthetic staples compressed in packet, visible fine straight cuts.
  bundle(M,num,(.80,.81,.74),.22,.0042,.055,.003)
 elif num==26:
  # Wound nylon spool: distinct cylindrical core and pronounced flange pair.
  M.tube((0,0,.015),(0,0,.19),.064,.064,(.23,.26,.23),22,4)
  for z in(.017,.184):M.tube((0,0,z-.009),(0,0,z+.009),.095,.095,(.43,.32,.18),2,2)
  n=[2,4,6,18][d]
  for k in range(n):
   seg=[8,10,16,32][d];z=.040+.12*k/max(1,n-1)
   pts=[(.070*cos(t*2*pi/(seg-1)),.070*sin(t*2*pi/(seg-1)),z+.003*t/(seg-1))for t in range(seg)]
   strand(M,pts,.0043,(.67,.73,.70),k)
 elif num==27:
  # Flat technical tow ribbons layered with visibly squared, aligned ends.
  for k in range([3,6,11,20][d]):
   y=.014*(k%5-2);z=.014+k//5*.014
   M.leaf((-.20,y,z),(.20,y+.008*sin(k),z+.003),.0095,(.66,.53,.15),pi/2)
   if d>1:M.tube((-.195,y,z+.001),(.195,y,z+.004),.0022,.0022,(.77,.62,.23),k)
  for x in(-.10,.10):box(M,(x,0,.04),(.010,.042,.027),(.32,.26,.12))
 elif num==28:bale(M,'recycled',(.35,.31,.28),(.18,.12,.09))
 return M
groups={};metadata=[]
for row in data:
 id=row['id'];g=[]
 for d,tier in [(3,'MASTER'),(2,'R0'),(1,'R1'),(0,'R2')]:g.append(build(row['number'],d).make(id,tier,row['name']))
 groups[id]=g;metadata.append({**row,'lod_triangles':{o['tier']:len(o.data.polygons) for o in g},'material_count':1,'placement':'representative raw fibre stock; no production/processing simulation'})
scene=bpy.context.scene;scene.render.engine='BLENDER_WORKBENCH';scene.display.shading.light='STUDIO';scene.display.shading.color_type='VERTEX';scene.display.shading.show_shadows=True;scene.display.shading.show_cavity=True;scene.display.shading.cavity_type='BOTH';scene.world.color=(.04,.04,.04);scene.render.film_transparent=True;scene.render.resolution_x=320;scene.render.resolution_y=320;scene.render.resolution_percentage=100;scene.render.image_settings.file_format='PNG'
bpy.ops.object.camera_add(location=(3,-5,3));cam=bpy.context.object;scene.camera=cam;cam.data.type='ORTHO'
for id,obs in groups.items():
 for a,oo in groups.items():
  for ob in oo:ob.hide_render=not(a==id and ob['tier']=='R0')
 vs=[v.co for v in obs[1].data.vertices];mi=Vector(tuple(min(v[k] for v in vs) for k in range(3)));ma=Vector(tuple(max(v[k] for v in vs) for k in range(3)));cen=(mi+ma)/2
 cam.location=cen+Vector((3,-5,4));cam.rotation_euler=(cen-cam.location).to_track_quat('-Z','Y').to_euler();cam.data.ortho_scale=max(ma-mi)*1.48
 scene.render.filepath=str(D/(id+'.png'));bpy.ops.render.render(write_still=True)
for obs in groups.values():
 for ob in obs:ob.hide_render=False;ob.hide_set(ob['tier']!='R0')
bpy.ops.wm.save_as_mainfile(filepath=str(D/'Priority_Resources_Fibres_003.blend'),compress=True)
bpy.ops.object.select_all(action='DESELECT')
for obs in groups.values():
 for ob in obs:
  if ob['tier']!='MASTER':ob.hide_set(False);ob.select_set(True)
bpy.ops.export_scene.gltf(filepath=str(D/'Priority_Resources_Fibres_003.glb'),export_format='GLB',use_selection=True,export_extras=True,export_vertex_color='ACTIVE')
(D/'manifest.json').write_text(json.dumps({'asset_count':len(metadata),'assets':metadata,'shared_material':'vertex palette; no runtime textures','blender':bpy.app.version_string},indent=2))
