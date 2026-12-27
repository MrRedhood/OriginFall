import bpy,json,math,random,os
from mathutils import Vector
from pathlib import Path
from math import sin,cos,pi,sqrt
D=Path(__file__).parent; data=json.loads((D/'queue.json').read_text())
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
mat=bpy.data.materials.new('OriginFall finished textile stock | baked palette');mat.use_nodes=True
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
def panel(M,x,y,z,w,l,c):
 # abstract cut textile shape, arm curves and shallow neckline with stacked fabric thickness.
 # polygon front outline with vest-style shoulder/neck not body armor hardware or protection certification.
 outline=[(-.50,-.50),(.50,-.50),(.50,.16),(.39,.26),(.38,.47),(.17,.51),(.08,.39),(0,.34),(-.08,.39),(-.17,.51),(-.38,.47),(-.39,.26),(-.50,.16)]
 verts=[]
 for t in (0,.013):
  verts.append([M.point((x+u*w,y+v*l,z+t),c,.89 if t==0 else 1.07)for u,v in outline])
 for j,V in enumerate(verts):
  center=M.point((x,y,z+.013*j),c,1)
  for i in range(len(V)):
   k=(i+1)%len(V)
   if j:M.face(center,V[i],V[k])
   else:M.face(center,V[k],V[i])
 for i in range(len(outline)):
  j=(i+1)%len(outline);M.face(verts[0][i],verts[0][j],verts[1][j],verts[1][i])
 if M.d>=1:
  # visible cut-edge stitching and weave lines, only appearance.
  for i in range(0,len(outline),2):
   a,b=outline[i],outline[(i+1)%len(outline)];M.tube((x+a[0]*w*.94,y+a[1]*l*.93,z+.015),(x+b[0]*w*.94,y+b[1]*l*.93,z+.015),.0021,.0021,(.40,.30,.12),i)
def build(num,d):
 M=Mesh(d,9000+num*20);q=M.q
 if num==0:
  # Thick sisal rope as a continuous laid spiral, with a visibly free curved tail.
  pts=[];turns=3.65;N=[18,34,65,132][d]
  for j in range(N):
   t=j/(N-1);a=t*turns*2*pi;rr=.055+.112*t;pts.append((rr*cos(a),rr*sin(a),.012+.01*(1-t)))
  start=Vector(pts[-1]);prev=Vector(pts[-2]);axis=(start-prev).normalized()
  for k in range(1,[4,6,9,18][d]):
   t=k/([4,6,9,18][d]-1);p=start+axis*(.11*t)+Vector((.05*t*t,-.04*t*t,.007*sin(pi*t)));pts.append(tuple(p))
  strand(M,pts,.012,(.54,.41,.21),12)
  if d>=2:
   # A smaller twisted fiber accent across the outer turns, integrated as low-decal geometry.
   rr=[.125,.151]
   for k,r in enumerate(rr):
    N=21 if d==2 else 38;ps=[(r*cos(j*2*pi/(N-1)),r*sin(j*2*pi/(N-1)),.023+.002*cos(j*2)) for j in range(N)]
    strand(M,ps,.0024,(.64,.49,.27),k)
 elif num==1:
  panel(M,-.015,.0,.012,.29,.39,(.65,.53,.15));panel(M,.025,.033,.038,.28,.38,(.72,.59,.18))
  if d>=2:
   for y in(-.11,-.045,.02):
    M.tube((-.088,y,.054),(.125,y,.054),.0018,.0018,(.51,.40,.12),0)
 elif num==2:
  # Industrial erosion cloth roll with exposed core and extended unfolded sheet, unlike handheld canvas roll.
  L=1.55;r=.23
  M.tube((-L*.5,0,r),(L*.5,0,r),r,r,(.17,.22,.18),5,3)
  # separately rendered core end discs as exterior relief; no manufacturing process.
  for sign in(-1,1):
   x=sign*(L*.5+.008);M.tube((x-sign*.014,0,r),(x,0,r),r*.37,r*.37,(.47,.35,.20),9,2)
  N=[3,5,10,20][d];rows=[];c=(.21,.28,.23)
  for j in range(N):
   t=j/(N-1);y=.03+t*1.25;z=.018+.065*max(0,1-t*3)**2
   rows.append([M.point((-L*.5,y,z),c,.92),M.point((L*.5,y,z+.016*sin(t*7)),c,1.03)])
  for j in range(N-1):M.face(rows[j][0],rows[j][1],rows[j+1][1],rows[j+1][0])
  if d>=1:
   for k in range([2,4,7,12][d]):
    x=-.67+1.34*k/max(1,[2,4,7,12][d]-1);M.tube((x,.18,.021),(x,1.23,.026),.006,.006,(.33,.38,.29),k)
  if d>=2:
   for y in(.31,.55,.79,1.03):M.tube((-.73,y,.031),(.73,y,.031),.004,.004,(.12,.17,.14),5)
 return M
groups={};metadata=[]
for row in data:
 id=row['id'];g=[]
 for d,tier in [(3,'MASTER'),(2,'R0'),(1,'R1'),(0,'R2')]:g.append(build(row['number'],d).make(id,tier,row['name']))
 groups[id]=g;metadata.append({**row,'lod_triangles':{o['tier']:len(o.data.polygons)for o in g},'material_count':1,'placement':'representative stock, independent of gameplay quantity; no safety or engineering certification'})
scene=bpy.context.scene;scene.render.engine='BLENDER_WORKBENCH';scene.display.shading.light='STUDIO';scene.display.shading.color_type='VERTEX';scene.display.shading.show_shadows=True;scene.display.shading.show_cavity=True;scene.display.shading.cavity_type='BOTH';scene.world.color=(.04,.04,.04);scene.render.film_transparent=True;scene.render.resolution_x=360;scene.render.resolution_y=360;scene.render.resolution_percentage=100;scene.render.image_settings.file_format='PNG'
bpy.ops.object.camera_add(location=(3,-5,3));cam=bpy.context.object;scene.camera=cam;cam.data.type='ORTHO'
for id,obs in groups.items():
 for a,oo in groups.items():
  for ob in oo:ob.hide_render=not(a==id and ob['tier']=='R0')
 vs=[v.co for v in obs[1].data.vertices];mi=Vector(tuple(min(v[k]for v in vs)for k in range(3)));ma=Vector(tuple(max(v[k]for v in vs)for k in range(3)));cen=(mi+ma)/2
 cam.location=cen+Vector((3,-5,4));cam.rotation_euler=(cen-cam.location).to_track_quat('-Z','Y').to_euler();cam.data.ortho_scale=max(ma-mi)*1.48
 scene.render.filepath=str(D/(id+'.png'));bpy.ops.render.render(write_still=True)
for obs in groups.values():
 for ob in obs:ob.hide_render=False;ob.hide_set(ob['tier']!='R0')
bpy.ops.wm.save_as_mainfile(filepath=str(D/'Priority_Resources_Textile_008.blend'),compress=True)
bpy.ops.object.select_all(action='DESELECT')
for obs in groups.values():
 for ob in obs:
  if ob['tier']!='MASTER':ob.hide_set(False);ob.select_set(True)
bpy.ops.export_scene.gltf(filepath=str(D/'Priority_Resources_Textile_008.glb'),export_format='GLB',use_selection=True,export_extras=True,export_vertex_color='ACTIVE')
(D/'manifest.json').write_text(json.dumps({'asset_count':len(metadata),'assets':metadata,'shared_material':'vertex palette; no runtime textures','blender':bpy.app.version_string},indent=2))
