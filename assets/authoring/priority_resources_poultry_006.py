import bpy,json,math,random,os
from mathutils import Vector
from pathlib import Path
from math import sin,cos,pi,sqrt
D=Path(__file__).parent; data=json.loads((D/'queue.json').read_text())
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
mat=bpy.data.materials.new('OriginFall poultry stocks | baked palette');mat.use_nodes=True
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
def box(M,center,scale,c):
 x,y,z=center;dx,dy,dz=scale;v=[M.point((x+i*dx,y+j*dy,z+k*dz),c,.91+.12*(i+j+k+3)/6)for k in(-1,1)for j in(-1,1)for i in(-1,1)]
 for face in((0,2,3,1),(4,5,7,6),(0,1,5,4),(2,6,7,3),(0,4,6,2),(1,3,7,5)):M.face(*(v[i]for i in face))
def egg(M,center,rx,rz,c,seed,tilt=(0,0),speck=0,point=.16):
 q=random.Random(seed);N=[7,10,14,22][M.d];R=[3,4,7,12][M.d];Q=Vector((0,0,1)).rotation_difference(Vector((tilt[0],tilt[1],1)).normalized());A=Vector(center)
 def add(v,c):return M.point(A+Q@Vector(v),c,.95+.11*q.random())
 bot=add((0,0,-rz),c);rr=[]
 for j in range(1,R+1):
  phi=pi*j/(R+1);t=sin(phi)*(1-point*(-cos(phi)));ring=[]
  for i in range(N):
   a=i*2*pi/N
   color=c
   ring.append(add((rx*t*cos(a),rx*t*sin(a),-rz*cos(phi)),color))
  rr.append(ring)
 top=add((0,0,rz),c)
 for i in range(N):
  k=(i+1)%N;M.face(bot,rr[0][k],rr[0][i])
  for j in range(R-1):M.face(rr[j][i],rr[j][k],rr[j+1][k],rr[j+1][i])
  M.face(rr[-1][i],rr[-1][k],top)
 if speck and M.d>=1:
  # Genuine small irregular coloration patches, geometry only; no extra texture.
  spots=int([0,8,18,34][M.d]*(.6 if speck<.20 else 1.0))
  for k in range(spots):
   phi=q.uniform(.28,pi-.28);a=q.uniform(0,2*pi);dr=q.uniform(.055,.115)*(1 if speck>.20 else .66);da=dr/(max(.35,sin(phi)));ids=[]
   for offp,offa in ((dr,0),(-dr*.8,da),(-dr*.6,-da)):
    pp=phi+offp;aa=a+offa;t=sin(pp)*(1-point*(-cos(pp)));v=(rx*1.008*t*cos(aa),rx*1.008*t*sin(aa),-rz*1.008*cos(pp))
    ids.append(add(v,tuple(z*(.27 if speck>.20 else .47) for z in c)))
   M.face(*ids)
def tray(M,r,c,boxstyle=False):
 # Closed exterior carrier bottom and molded interstitial dividers.
 box(M,(0,0,.010),(.15,.105,.012),c)
 for sign in(-1,1):
  box(M,(sign*.15,0,.025),(.007,.105,.023),c);box(M,(0,sign*.105,.025),(.15,.007,.023),c)
 for j in range(2):
  for i in range(3):egg(M,(-.092+i*.092,-.052+j*.104,.037),r,.031,(.72,.63,.47),i+10*j,(.08*sin(i),.07*cos(j)),0,.17)
 # low raised dividers.
 for xx in(-.046,.046):box(M,(xx,0,.038),(.009,.096,.017),c)
 box(M,(0,0,.035),(.14,.011,.014),c)
 if boxstyle:
  # hinged molded carton lid shown as attached open upright cover, no mechanics.
  box(M,(0,.112,.121),(.15,.012,.106),c)
  for sign in(-1,1):box(M,(sign*.14,.13,.12),(.009,.016,.10),c)
 else:
  for x in(-.12,.12):box(M,(x,-.115,.035),(.024,.014,.009),(.36,.26,.15))
def feather(M,x,y,z,length,width,a,c,seed,down=False):
 # shape with visible central rachis and tapered barbed outline; no animal anatomy.
 A=Vector((x,y,z));D=Vector((cos(a),sin(a),.09));W=Vector((-sin(a),cos(a),0));N=[5,7,10,16][M.d];side1=[];side2=[];mid=[]
 for j in range(N+1):
  t=j/N;cen=A+D*(t*length)+Vector((0,0,.025*sin(t*pi)));w=width*(sin(pi*t)**(.65 if down else .78))*(.70+.28*t)*(1+.24*sin(j*2.5) if down else 1+.09*sin(j*3.1))+.0003
  side1.append(M.point(cen+W*w*(1+.07*sin(j*5)),c,.80+.18*sin(pi*t)))
  side2.append(M.point(cen-W*w*(.78+.1*cos(j*3)),c,.85+.10*cos(pi*t)))
  mid.append(M.point(cen+Vector((0,0,.004*sin(pi*t))),c,1.10))
 for j in range(N):
  M.face(side1[j],side1[j+1],mid[j+1],mid[j]);M.face(mid[j],mid[j+1],side2[j+1],side2[j])
 if M.d>=1:M.tube(A,A+D*(length*.86),.0018,.0006,(.50,.42,.29),seed)
def build(num,d):
 M=Mesh(d,6900+num*23);q=M.q
 if num in (25,28,29,30,31):
  # Actual egg stock approximations at visible relative scale; quantity is decorative, not inventory.
  configs={25:(.024,.033,3,(.75,.68,.52),0,.17),28:(.035,.053,2,(.81,.78,.63),0,.12),29:(.030,.044,3,(.73,.65,.48),.16,.22),30:(.014,.020,6,(.69,.61,.45),.38,.17),31:(.070,.081,1,(.78,.73,.59),0,.055)}
  rx,rz,n,c,speck,point=configs[num]
  if num==31:egg(M,(0,0,rx*.94),rx,rz,c,num,(2.7,.8),speck,point)
  else:
   for k in range(n):
    a=k*2.399;rad=(0 if n==1 else 1.1*rx*sqrt(k+1));x=rad*cos(a);y=rad*sin(a);mag=2.4+.8*(k%2);tilt=(mag*cos(a),mag*sin(a));height=sqrt((rz*rz+rx*rx*mag*mag)/(1+mag*mag));egg(M,(x,y,height),rx,rz,c,num*100+k,tilt,speck,point)
 elif num==32:tray(M,.023,(.48,.40,.24))
 elif num==33:
  # External ventilated transport crate with no exposed live contents.
  box(M,(0,0,.080),(.17,.11,.075),(.56,.42,.24));box(M,(0,0,.165),(.175,.115,.012),(.44,.32,.18))
  n=[3,4,6,8][d]
  for i in range(n):
   x=-.13+.26*i/(n-1)
   box(M,(x,-.111,.097),(.006,.005,.029),(.07,.075,.065))
  for i in range(max(2,n-2)):
   y=-.078+.156*i/max(1,n-3);box(M,(.171,y,.097),(.005,.006,.029),(.07,.075,.065))
  for xx in(-.14,.14):box(M,(xx,-.117,.08),(.012,.012,.070),(.39,.28,.16))
  box(M,(0,-.118,.041),(.055,.007,.013),(.31,.24,.14))
 elif num in (34,35,36,37,45):
  c={34:(.56,.38,.16),35:(.55,.43,.26),36:(.28,.37,.18),37:(.74,.70,.57),45:(.23,.17,.10)}[num]
  M.mound(c,.15,.11,.05,num)
  n=[5,10,25,52][d]
  for k in range(n):
   a=k*2.399;rad=sqrt((k+.4)/n)*.88;x=.15*rad*cos(a);y=.11*rad*sin(a);z=.05*(max(0,1-rad*rad)**.65)+.009
   if num==34:
    forms=[('maize',(.017,.014,.010),(.80,.51,.11)),('wheat',(.024,.009,.009),(.61,.42,.16)),('millet',(.009,.008,.008),(.72,.58,.27))]
    f,size,co=forms[k%3];M.grain((x,y,z),size,co,f,a,k)
   elif num==35:M.grain((x,y,z),(.013,.009,.009),tuple(v*(.9+.2*sin(k))for v in c),'beet',a,k)
   elif num==36:
    A=Vector((x-.010*cos(a),y-.010*sin(a),z));B=Vector((x+.010*cos(a),y+.010*sin(a),z+.005*sin(k)));M.tube(A,B,.005,.004,c,k)
   elif num==37:M.grain((x,y,z),(.023,.014,.004),c,'onion',a,k)
   else:
    M.grain((x,y,z),(.014,.011,.009),c,'beet',a,k)
    if k%3==0:
     M.tube((x-.017,y,z),(x+.038*cos(a),y+.027*sin(a),z+.014),.0028,.0016,(.48,.36,.14),k)
 elif num==38:
  for k in range([4,9,18,32][d]):
   a=q.uniform(-.38,.38);x=(k%6-2.5)*.018;y=q.uniform(-.05,.05);z=.009+.007*(k//6)
   A=(x-.13*cos(a),y-.13*sin(a),z);B=(x+.13*cos(a),y+.13*sin(a),z+.007*sin(k));M.tube(A,B,.0026,.002,(.67,.47,.17),k)
   if d>=1 and k%4==0:M.leaf(A,(x+.01,y+.020,z+.018),.006,(.62,.43,.15),pi/2)
 elif num in (39,40,41):
  # Conventional non-graphic, whole dressed poultry ingredient: compact breast and tucked limbs, clean food product only.
  s=1.0 if num==39 else 1.42 if num==40 else 1.19
  c=(.73,.53,.36) if num!=41 else (.66,.43,.28)
  # Turkey broad body vs elongated waterfowl; chicken balanced.
  size=(.084*s,.060*s,.053*s) if num==39 else (.105*s,.082*s,.061*s) if num==40 else (.125*s,.052*s,.050*s)
  M.grain((0,.005,.058*s),size,c,'tuber',pi/2,num)
  for sign in(-1,1):
   M.grain((sign*.050*s,.014*s,.055*s),(.042*s,.017*s,.023*s),c,'garlic',sign*.48,num+sign)
   M.grain((sign*.034*s,-.065*s,.034*s),(.056*s,.022*s,.025*s),c,'garlic',pi/2+sign*.25,num+sign+5)
   M.grain((sign*.034*s,-.107*s,.025*s),(.024*s,.010*s,.012*s),c,'tuber',pi/2,num+sign+15)
  # rounded trimmed neck end represented as smooth clean skin, no wound/gore.
  M.grain((0,.087*s,.040*s),(.025*s,.025*s,.023*s),c,'garlic',0,num+71)
  if d>=2:
   for j in range(8):
    a=j*2.399;x=.055*s*cos(a);y=.040*s*sin(a);M.grain((x,y,.102*s),(.004*s,.004*s,.002*s),tuple(v*1.08 for v in c),'soy',a,j)
 elif num in (43,44):
  c=(.58,.49,.35) if num==43 else (.77,.73,.61);n=[3,5,9,15][d]
  for k in range(n):
   a=k*2.399;r=.075*sqrt(k/n);x=r*cos(a);y=r*sin(a);z=.01+.007*(k%3)
   feather(M,x,y,z,.18 if num==43 else .095,.038 if num==43 else .043,a,c,k,num==44)
 elif num==46:tray(M,.023,(.46,.43,.36),True)
 return M
groups={};metadata=[]
for row in data:
 id=row['id'];g=[]
 for d,tier in [(3,'MASTER'),(2,'R0'),(1,'R1'),(0,'R2')]:g.append(build(row['number'],d).make(id,tier,row['name']))
 groups[id]=g;metadata.append({**row,'lod_triangles':{o['tier']:len(o.data.polygons) for o in g},'material_count':1,'placement':'representative poultry resource/packaging stock; quantity, welfare, food safety and processing simulation deferred'})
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
bpy.ops.wm.save_as_mainfile(filepath=str(D/'Priority_Resources_Poultry_006.blend'),compress=True)
bpy.ops.object.select_all(action='DESELECT')
for obs in groups.values():
 for ob in obs:
  if ob['tier']!='MASTER':ob.hide_set(False);ob.select_set(True)
bpy.ops.export_scene.gltf(filepath=str(D/'Priority_Resources_Poultry_006.glb'),export_format='GLB',use_selection=True,export_extras=True,export_vertex_color='ACTIVE')
(D/'manifest.json').write_text(json.dumps({'asset_count':len(metadata),'assets':metadata,'shared_material':'vertex palette; no runtime textures','blender':bpy.app.version_string},indent=2))
