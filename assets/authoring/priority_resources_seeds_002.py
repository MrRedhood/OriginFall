import bpy,json,math,random,os
from mathutils import Vector
from pathlib import Path
from math import sin,cos,pi,sqrt
D=Path(__file__).parent; data=json.loads((D/'queue.json').read_text())
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
mat=bpy.data.materials.new('OriginFall planting stock | baked shared palette');mat.use_nodes=True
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
# form, individual display proportions, base coat (representative expanded stock units, no inventory volume claim)
S={4:('rice',(.032,.007,.007),(.63,.46,.23)),5:('wheat',(.024,.011,.010),(.62,.39,.16)),6:('maize',(.020,.016,.013),(.82,.52,.08)),7:('millet',(.010,.008,.008),(.70,.53,.28)),8:('sorghum',(.015,.012,.010),(.42,.26,.14)),9:('chickpea',(.023,.019,.018),(.69,.51,.29)),10:('lentil',(.017,.015,.006),(.43,.33,.17)),11:('soy',(.019,.016,.014),(.72,.57,.33)),12:('mustard',(.009,.009,.008),(.27,.16,.08)),13:('sesame',(.023,.009,.004),(.75,.63,.40)),14:('peanut',(.035,.015,.012),(.62,.41,.23)),15:('sunflower',(.035,.012,.006),(.23,.24,.20)),18:('onion',(.011,.009,.009),(.065,.064,.057)),20:('tomato',(.015,.009,.004),(.63,.54,.32)),23:('okra',(.015,.013,.012),(.25,.34,.22)),26:('carrot',(.020,.006,.006),(.35,.26,.16)),27:('spinach',(.014,.012,.012),(.43,.34,.20)),28:('coriander',(.016,.014,.014),(.61,.45,.22)),29:('cumin',(.026,.007,.006),(.41,.28,.13)),40:('beet',(.016,.014,.012),(.42,.30,.19))}
def build(num,d):
 M=Mesh(d,1000+num*43);q=M.q
 if num in S:
  form,size,c=S[num];rx=.13 if num in (12,18) else .15;ry=.095 if num in (4,5,28,29) else .115;h=.030 if num in (12,18,20) else .042
  M.mound(c,rx,ry,h,num)
  count=[5,10,25,52][d]
  # Set stock surface seeds in distinct natural resting orientations, layered mostly on mound.
  for k in range(count):
   a=k*2.399+num*.37;t=sqrt((k+.7)/count)*.91; x=rx*t*cos(a);y=ry*t*sin(a);z=h*(max(0,1-t*t)**.65)+.006
   s=q.uniform(.86,1.12);M.grain((x,y,z),(size[0]*s,size[1]*s,size[2]*s),c,form,q.uniform(0,2*pi),num*100+k)
 elif num==1:
  # Cut cane setts: obvious violet-green internodes and pale cut ends, independent stems.
  for k in range([2,3,5,7][d]):
   y=(k%4-.9)*.041;z=.024+k//4*.035;a=(-.145,y,z);b=(.14,y+.018*sin(k),z+.027*sin(k*.8))
   M.tube(a,b,.018,.016,(.36,.45,.14),k,3)
   A=Vector(a);B=Vector(b)
   for t in (.22,.65,.91):
    c=A+(B-A)*t;u=(B-A).normalized()*.004;M.tube(c-u,c+u,.019,.019,(.50,.38,.11),k)
 elif num==16:
  for k in range([2,4,6,8][d]):
   a=k*2.4;rad=.11*sqrt(k/8);x=rad*cos(a);y=rad*sin(a);z=.041+q.uniform(0,.017)
   M.grain((x,y,z),(.058,.038,.040),(.48,.34,.18),'tuber',a,k)
   # small eye sprouts on seed potato surface
   for j in range(2):
    xx=x+.025*cos(a+j*3);yy=y+.02*sin(a+j*3);M.tube((xx,yy,z+.030),(xx+.007*sin(j),yy,z+.042+.004*k),.004,.0025,(.32,.41,.17),j)
 elif num==17:
  for k in range([2,3,5,7][d]):
   a=k*2.4;x=.06*cos(a);y=.06*sin(a);tip=(x+.14*cos(a),y+.14*sin(a),.065+.02*sin(k));M.tube((x,y,.015),tip,.005,.003,(.22,.38,.13),k,3)
   for j in range(2+(d>1)):
    t=(j+1)/4;base=Vector((x,y,.015)).lerp(Vector(tip),t); end=base+Vector((.072*cos(a+j),.072*sin(a+j),.027));M.leaf(base,end,.040,(.22,.43,.16),a+j+pi/2)
 elif num==19:
  for k in range([2,4,7,11][d]):
   a=k*2.4;rad=.105*sqrt(k/11);x=rad*cos(a);y=rad*sin(a)
   M.grain((x,y,.025),(.044,.023,.024),(.77,.67,.44),'garlic',a,k)
 elif num in (30,31):
  c=(.64,.33,.075) if num==30 else (.64,.51,.31);baseN=[2,3,5,7][d]
  for k in range(baseN):
   a=k*2.4;x=.07*cos(a);y=.07*sin(a)
   M.grain((x,y,.03),(.055,.018,.017) if num==30 else (.047,.033,.028),c,'tuber',a,k)
   M.grain((x+.050*cos(a),y+.050*sin(a),.025),(.047,.014,.014) if num==30 else (.038,.027,.025),c,'tuber',a+.18,k+51)
   if d>0:M.grain((x+.078*cos(a+.36),y+.078*sin(a+.36),.023),(.036,.013,.012) if num==30 else (.031,.025,.023),c,'tuber',a+.36,k+91)
 elif num==32:
  for k in range([2,3,4,5][d]):
   a=k*2.4;x=.08*cos(a);y=.08*sin(a);z=.025
   M.grain((x,y,z),(.039,.032,.028),(.40,.29,.14),'tuber',a,k)
   M.tube((x,y,z),(x+.024*cos(a),y+.024*sin(a),.21),.019,.009,(.40,.55,.21),k,4)
   for j in range(2+(d>1)):
    an=a+j*2.1;M.leaf((x,y,.105+j*.030),(x+.09*cos(an),y+.09*sin(an),.18+j*.025),.033,(.24,.48,.18),an+pi/2)
 elif num==39:
  for k in range([2,3,5,7][d]):
   a=.4+.13*sin(k);y=(k%4-1.5)*.024;z=.013+k//4*.025
   start=Vector((-.14,y,z));end=Vector((.14,y+.04*sin(k),z+.04*cos(k)));M.tube(start,end,.008,.005,(.31,.18,.09),k,3)
   for j in (1,2,3):
    c=start.lerp(end,j*.24);end2=c+Vector((.02,.018*sin(j+k),.01+.012*sin(j)))
    M.tube(c,end2,.006,.002,(.37,.27,.11),j);M.grain(end2,(.007,.006,.005),(.32,.41,.19),'beet',k,j)
 return M
groups={};metadata=[]
for row in data:
 id=row['id'];g=[]
 for d,tier in [(3,'MASTER'),(2,'R0'),(1,'R1'),(0,'R2')]:g.append(build(row['number'],d).make(id,tier,row['name']))
 groups[id]=g;metadata.append({**row,'lod_triangles':{o['tier']:len(o.data.polygons) for o in g},'material_count':1,'placement':'representative planting stock display; not literal seed quantity or growth simulation'})
scene=bpy.context.scene;scene.render.engine='BLENDER_WORKBENCH';scene.display.shading.light='STUDIO';scene.display.shading.color_type='VERTEX';scene.display.shading.show_shadows=True;scene.display.shading.show_cavity=True;scene.display.shading.cavity_type='BOTH';scene.world.color=(.04,.04,.04);scene.render.film_transparent=True;scene.render.resolution_x=320;scene.render.resolution_y=320;scene.render.resolution_percentage=100;scene.render.image_settings.file_format='PNG'
bpy.ops.object.camera_add(location=(3,-5,3));cam=bpy.context.object;scene.camera=cam;cam.data.type='ORTHO'
for id,obs in groups.items():
 for a,oo in groups.items():
  for ob in oo:ob.hide_render=not(a==id and ob['tier']=='R0')
 vs=[v.co for v in obs[1].data.vertices];mi=Vector(tuple(min(v[k] for v in vs) for k in range(3)));ma=Vector(tuple(max(v[k] for v in vs) for k in range(3)));cen=(mi+ma)/2
 cam.location=cen+Vector((3,-5,4));cam.rotation_euler=(cen-cam.location).to_track_quat('-Z','Y').to_euler();cam.data.ortho_scale=max(ma-mi)*1.45
 scene.render.filepath=str(D/(id+'.png'));bpy.ops.render.render(write_still=True)
for obs in groups.values():
 for ob in obs:ob.hide_render=False;ob.hide_set(ob['tier']!='R0')
bpy.ops.wm.save_as_mainfile(filepath=str(D/'Priority_Resources_Seeds_002.blend'),compress=True)
bpy.ops.object.select_all(action='DESELECT')
for obs in groups.values():
 for ob in obs:
  if ob['tier']!='MASTER':ob.hide_set(False);ob.select_set(True)
bpy.ops.export_scene.gltf(filepath=str(D/'Priority_Resources_Seeds_002.glb'),export_format='GLB',use_selection=True,export_extras=True,export_vertex_color='ACTIVE')
(D/'manifest.json').write_text(json.dumps({'asset_count':len(metadata),'assets':metadata,'shared_material':'vertex palette; no runtime textures','blender':bpy.app.version_string},indent=2))
