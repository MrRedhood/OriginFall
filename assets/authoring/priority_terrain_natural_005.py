import bpy, json, os, math, random, hashlib
from math import sin,cos,pi,sqrt
from mathutils import Vector,Quaternion
from pathlib import Path
D=Path(__file__).parent; rows=json.loads((D/'queue.json').read_text())
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
mat=bpy.data.materials.new("OriginFall natural terrain | baked palette");mat.use_nodes=True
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
def mix(a,b,t):return tuple(x+(y-x)*min(1,max(0,t))for x,y in zip(a,b))
def sample(kind,x,y):
 u=x/24;v=y/24
 noise=.14*sin(u*15+v*19)+.11*cos(u*23-v*13)+.07*sin(u*43+v*48)
 if kind==0:
  # Landslide exposed bedrock headwall transitions into winding debris chute and a wide downslope talus fan.
  z=3.0+5.4*(v+1)/2+1.3*sin(u*3.1+.5)*cos(v*2.2)+noise
  center=.16*sin(v*4+.7)-.15*v
  width=.23+.33*max(0,-v)+.11*sin(v*2.7)
  dist=abs(u-center)
  scar=dist<width
  if scar:
   edge=1-min(1,dist/width)
   z-=1.25*edge*(.55+.45*sin(pi*(v+1)/2))
   c=mix((.38,.30,.23),(.57,.33,.17),max(0,.6+.35*sin(v*8+u*4)))
   c=mix(c,(.26,.25,.23),max(0,.2+.28*sin(v*14)))
  else:c=mix((.17,.29,.13),(.32,.32,.18),.45+noise)
  # abrupt exposed strata at uphill headwall.
  if v>.58 and dist<width*1.3:
   z+=.32*sin((v-.58)*17);c=mix(c,(.36,.32,.28),.60)
  return z,c,scar
 center=.12*sin(v*3.2)+.08*sin(v*8.1)
 d=abs(u-center);width=.22+.085*cos(v*4)+.06*sin(v*9)
 pool=(u+.48)**2/.16+(v-.22)**2/.18<1 or (u-.62)**2/.12+(v+.28)**2/.13<1
 wet=d<width or pool
 if wet:
  z=.055;c=mix((.075,.215,.215),(.13,.38,.35),.46+noise)
 else:
  z=.09+min(.83,(d-width)*2.4)+.14*sin(v*5+u*6)+noise*.18
  z=max(.11,z)
  c=mix((.35,.31,.17),(.17,.31,.11),min(1,max(0,(d-width)*3)))
 return z,c,wet
def terrain(M,kind,N):
 vv=[]
 for j in range(N+1):
  for i in range(N+1):
   x=-24+48*i/N;y=-24+48*j/N;z,c,w=sample(kind,x,y)
   vv.append(M.point((x,y,z),c))
 for j in range(N):
  for i in range(N):
   a=j*(N+1)+i;M.face(vv[a],vv[a+1],vv[a+N+2],vv[a+N+1])
def reed(M,x,y,z,h,seed):
 a=seed*2.399;N=[2,4,7,9][M.d]
 for j in range(N):
  ang=a+j*2.16;rad=.16+j*.12
  bx=x+rad*cos(ang);by=y+rad*sin(ang)
  hc=h*(.76+.17*sin(ang)+.10*j)
  # folded tapered reed blades; true geometry, no alpha billboard.
  side=Vector((-.13*sin(ang),.13*cos(ang),0));base=Vector((bx,by,z));mid=base+Vector((.43*cos(ang),.43*sin(ang),hc*.63));tip=base+Vector((.82*cos(ang),.82*sin(ang),hc))
  ids=[M.point(base,(.25,.33,.10)),M.point(mid+side,(.36,.48,.13)),M.point(tip,(.55,.55,.18)),M.point(mid-side,(.27,.40,.11)),M.point(mid+Vector((0,0,.045)),(.46,.48,.17))]
  M.face(ids[0],ids[1],ids[4]);M.face(ids[1],ids[2],ids[4]);M.face(ids[2],ids[3],ids[4]);M.face(ids[3],ids[0],ids[4])
  if M.d>=1 and j==0:
   # slender seedhead as elongated tapered visible silhouette, not an independent flora primary.
   cen=mid+Vector((.12*cos(ang),.12*sin(ang),hc*.30))
   M.crystal(tuple(cen),.065,.26,(.44,.30,.12),seed+j,(.12*cos(ang),.12*sin(ang)),4)
def build(kind,d):
 M=Mesh(7198+kind*3,d);terrain(M,kind,[8,14,24,56][d]);rr=random.Random(100+kind)
 if kind==0:
  n=[4,10,19,36][d]
  for k in range(n):
   # Stable positions sampled along the exposed debris chute, distributed downslope.
   v=-.85+1.6*(k+.55)/n;center=.16*sin(v*4+.7)-.15*v
   width=.23+.33*max(0,-v)+.11*sin(v*2.7);u=center+width*.74*sin(k*2.399)
   x=24*u;y=24*v;z,_,w=sample(0,x,y)
   r=rr.uniform(.38,1.38)*(1+.26*max(0,-v))
   old=M.d;M.d=max(0,d-1)
   M.boulder((x,y,z+r*.28),(r,r*.64,r*.48),(.32,.29,.25),47+k,theta=k*.7,flat=.47);M.d=old
  for j in range(2 if d>=1 else 1):
   x=-3+j*3.5;y=16.2;z,_,_=sample(0,x,y);M.boulder((x,y,z+.12),(2.4,1.6,1.2),(.36,.30,.25),53+j,flat=.32)
 else:
  n=[5,11,25,65][d];added=0
  # Concentrated stands form actual reed beds rather than solitary reeds scattered uniformly.
  centers=[]
  for v in(-.68,-.30,.13,.49,.76):
   center=.12*sin(v*3.2)+.08*sin(v*8.1);width=.22+.085*cos(v*4)+.06*sin(v*9)
   for sign in(-1,1):centers.append((24*(center+sign*(width+.075)),24*v,sign))
  for k in range(2000):
   cx,cy,sign=centers[(k//max(1,n//len(centers)))%len(centers)]
   x=cx+rr.uniform(-1.4,1.4);y=cy+rr.uniform(-1.8,1.8)
   if abs(x)>22 or abs(y)>22:continue
   z,c,wet=sample(1,x,y)
   if wet:continue
   if not any(sample(1,x+dx,y+dy)[2] for dx,dy in((3.3,0),(-3.3,0),(0,3.3),(0,-3.3))):continue
   reed(M,x,y,z,rr.uniform(1.65,2.45),k+2);added+=1
   if added>=n:break
 return M
groups={};metadata=[]
for row in rows:
 id=row['id'];g=[]
 for d,t in [(3,'MASTER'),(2,'R0'),(1,'R1'),(0,'R2')]:
  ob=build(row['number'],d).make(id,t,row['name'])
  for poly in ob.data.polygons:
   if poly.index<2*[8,14,24,56][d]**2:poly.use_smooth=True
  g.append(ob)
 groups[id]=g;metadata.append({**row,'lod_triangles':{o['tier']:len(o.data.polygons) for o in g},'material_count':1,'footprint_m':[48,48],'placement':'48 m terrain patch. Shared coordinate height equations across tiers; tile transition/ground blending/collision and game simulation deferred.'})
scene=bpy.context.scene;scene.render.engine='BLENDER_WORKBENCH';scene.display.shading.light='STUDIO';scene.display.shading.color_type='VERTEX';scene.display.shading.show_shadows=True;scene.display.shading.show_cavity=True;scene.display.shading.cavity_type='BOTH';scene.world.color=(.04,.04,.04);scene.render.film_transparent=True;scene.render.resolution_x=640;scene.render.resolution_y=640;scene.render.resolution_percentage=100;scene.render.image_settings.file_format='PNG'
bpy.ops.object.camera_add(location=(52,-65,68));cam=bpy.context.object;scene.camera=cam;cam.data.type='ORTHO'
for id,obs in groups.items():
 for a,oo in groups.items():
  for ob in oo:ob.hide_render=not(a==id and ob['tier']=='R0')
 vs=[v.co for v in obs[1].data.vertices];mi=Vector(tuple(min(v[k]for v in vs)for k in range(3)));ma=Vector(tuple(max(v[k]for v in vs)for k in range(3)));cen=(mi+ma)/2
 cam.location=cen+Vector((52,-65,68));cam.rotation_euler=(cen-cam.location).to_track_quat('-Z','Y').to_euler();cam.data.ortho_scale=76
 scene.render.filepath=str(D/(id+'.png'));bpy.ops.render.render(write_still=True)
for obs in groups.values():
 for ob in obs:ob.hide_render=False;ob.hide_set(ob['tier']!='R0')
bpy.ops.wm.save_as_mainfile(filepath=str(D/'Priority_Terrain_Natural_005.blend'),compress=True)
bpy.ops.object.select_all(action='DESELECT')
for obs in groups.values():
 for ob in obs:
  if ob['tier']!='MASTER':ob.hide_set(False);ob.select_set(True)
bpy.ops.export_scene.gltf(filepath=str(D/'Priority_Terrain_Natural_005.glb'),export_format='GLB',use_selection=True,export_extras=True,export_vertex_color='ACTIVE')
(D/'manifest.json').write_text(json.dumps({'asset_count':len(metadata),'assets':metadata,'shared_material':'vertex palette; no runtime textures','blender':bpy.app.version_string},indent=2))
