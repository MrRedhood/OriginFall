import bpy, json, os, math, random, hashlib
from math import sin,cos,pi,sqrt
from mathutils import Vector,Quaternion
from pathlib import Path
D=Path(__file__).parent
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
mat=bpy.data.materials.new("OriginFall Gravemica cave | shared baked palette");mat.use_nodes=True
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
  x,y,z=center; sx,sy,sz=scale;N=[5,6,8,20][self.d];R=[1,2,3,8][self.d];rs=random.Random(seed+777)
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

def build(d):
 M=Mesh(89417,d);N=[9,15,25,42][d]
 stone=(.255,.235,.282);shadow=(.012,.010,.016);mineral=(.45,.38,.53);soil=(.30,.268,.25)
 # Natural opening is an opaque exterior occlusion silhouette, NOT an explorable volume.
 # Irregular ellipse front, broken apron and deeply layered exterior rock slope.
 rings=[]
 for k,(rx,rz,cy,c) in enumerate([(1.52,2.13,-2.68,shadow),(1.76,2.37,-2.83,stone),(2.57,2.92,-2.57,stone),(3.7,3.73,-1.10,stone),(4.2,4.1,.68,stone),(3.4,3.3,2.62,stone),(1.7,1.66,3.42,stone)]):
  ri=[]
  for i in range(N+1):
   a=pi*i/N
   wave=1+.10*sin(3*a+1.2)+.082*cos(7*a+.6)+.037*sin(13*a+k*.6)+(.075*sin(5*a+2*k) if k>1 else 0)
   x=rx*cos(a)*wave+.13*sin(a)
   z=max(.03,rz*sin(a)*wave)
   y=cy if k==0 else cy+.19*sin(4*a+k*.65)+.13*cos(9*a+1.4*k)
   # colour strata follow height, rendered palette, not physical properties
   if k==0:c1=shadow
   else:
    layer=int(5*z+.7*x)
    tint=[(.26,.235,.25),(.33,.296,.35),(.39,.335,.40),(.22,.225,.255),(.285,.255,.32)][layer%5]
    if k in [2,3] and abs(z-(2.62+.16*x+.19*sin(3*a)))<.28:tint=(.41,.345,.46)
    c1=tuple(v*(.78 if k==1 else 1) for v in tint)
   ri.append(M.point((x,y,z),c1))
  rings.append(ri)
 for j in range(len(rings)-1):
  for i in range(N):
   M.face(rings[j][i],rings[j][i+1],rings[j+1][i+1],rings[j+1][i])
 # Fill visible mouth using opaque dark planar silhouette (not a cave room).
 ctr=M.point((0,-2.68,.04),shadow)
 for i in range(N):M.face(ctr,rings[0][i],rings[0][i+1])
 # Close rear as external slope and base.
 ctr=M.point((0,3.58,.04),stone)
 for i in range(N):M.face(ctr,rings[-1][i+1],rings[-1][i])
 for j in range(len(rings)-1):M.face(rings[j][0],rings[j+1][0],rings[j+1][-1],rings[j][-1])
 # Broken stratified exterior rock ledges near the mouth, asymmetrical.
 # Use flat angular wedges and visible mica-cleavage laminations; no mining mechanism.
 for side,phase in [(-1,.15),(1,.58)]:
  for k in range([2,3,4,6][d]):
   bx=side*(2.22+.29*k);by=-2.18+.21*k;bz=.28+.46*k
   M.boulder((bx,by,bz),(.73-.05*k,.42,.27),(.33,.30,.36),600+k+int(phase*100),theta=phase-.12*k,flat=.28)
 # Gravemica at selected exposed ledges: violet-grey stacked, chipped plates.
 for n,(x,y,z) in enumerate([(-2.33,-2.63,.44),(2.45,-2.50,.65),(2.83,-1.02,1.07)]):
  if d==0 and n==2:continue
  for k in range([2,3,4,6][d]):
   r=.48*(1-.075*k)
   M.boulder((x+.055*sin(k),y-.03*k,z+.095*k),(r,r*.57,.09),(.40+.025*(k%3),.34,.47),701+k+20*n,theta=.6*n+.13*sin(k),flat=.20)
 # Rubble scattered outside sides only, keep the apparent entrance clear.
 for side in [-1,1]:
  M.scatter((side*2.8,-3.11,.00),[2,4,6,10][d],.80,.51,.28,stone,123+side)
 # Small exterior ground apron, irregular outline with very few triangles.
 radii=[(0,-4.10),(2.8,-3.9),(4.6,-2.1),(4.65,1.8),(3.3,3.5),(-3.0,3.5),(-4.5,1.7),(-4.5,-2.3),(-2.7,-3.8)]
 base=[M.point((x,y,-.045),soil) for x,y in radii];center=M.point((0,0,-.045),soil)
 for i in range(len(base)):M.face(center,base[i],base[(i+1)%len(base)])
 return M
id='PRS-000117';name='Gravemica cavern extraction chamber — exterior entrance'
g=[build(d).make(id,tier,name) for d,tier in [(3,'MASTER'),(2,'R0'),(1,'R1'),(0,'R2')]]
scene=bpy.context.scene;scene.render.engine='BLENDER_WORKBENCH';scene.display.shading.light='STUDIO';scene.display.shading.color_type='VERTEX';scene.display.shading.show_shadows=True;scene.display.shading.show_cavity=True;scene.display.shading.cavity_type='BOTH';scene.world.color=(.035,.035,.035);scene.render.film_transparent=True;scene.render.resolution_x=720;scene.render.resolution_y=600;scene.render.resolution_percentage=100;scene.render.image_settings.file_format='PNG'
bpy.ops.object.camera_add(location=(5,-12,7));cam=bpy.context.object;scene.camera=cam;cam.data.type='ORTHO'
for ob in g:ob.hide_render=ob['tier']!='R0'
focus=Vector((0,0,1.65));cam.location=(5,-12,7);cam.rotation_euler=(focus-cam.location).to_track_quat('-Z','Y').to_euler();cam.data.ortho_scale=13
scene.render.filepath=str(D/'contact.png');bpy.ops.render.render(write_still=True)
scene.render.resolution_x=scene.render.resolution_y=128;scene.render.filepath=str(D/'icon.png');bpy.ops.render.render(write_still=True)
for ob in g:ob.hide_render=False;ob.hide_set(ob['tier']!='R0')
bpy.ops.wm.save_as_mainfile(filepath=str(D/'Gravemica_Cave_Exterior.blend'),compress=True)
bpy.ops.object.select_all(action='DESELECT')
for ob in g:
 if ob['tier']!='MASTER':ob.hide_set(False);ob.select_set(True)
bpy.ops.export_scene.gltf(filepath=str(D/'Gravemica_Cave_Exterior.glb'),export_format='GLB',use_selection=True,export_extras=True,export_vertex_color='ACTIVE')
(D/'manifest.json').write_text(json.dumps({'id':id,'name':name,'source_row':'| 9 | ⬜ Review/create | Gravemica cavern extraction chamber | Extracts layered dampening mineral | Gravemica |','lod_triangles':{o['tier']:len(o.data.polygons) for o in g},'material_count':1,'runtime_textures':0,'placement':'independent exterior cliff entrance at origin; opaque dark mouth, no interior geometry, gameplay, or extraction system','related_checked_mineral':'PRS-000103','blender':bpy.app.version_string},indent=2))
