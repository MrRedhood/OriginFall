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
stone=(.20,.18,.14);rock=(.29,.25,.20);grey=(.30,.32,.31);sand=(.44,.35,.24);dark=(.065,.072,.075)
def build(i,d):
 M=Mesh(1200+i*31,d);q=M.r;lod=[.28,.52,.80,1][d]
 def b(c,s,co,seed=0,**kw):M.boulder(c,s,co,seed,**kw)
 def scat(n,rx,ry,s,c,seed):M.scatter((0,0,0),max(1,int(n*lod)),rx,ry,s,c,seed)
 def cl(n,base,span,h,r,c,seed,sides=6,tilt=.45):M.cluster(max(1,int(n*lod)),base,span,h,r,c,seed,sides,tilt)
 if i==0: # Survey outcrop: folded strata, exposed stepped cliff and scattered talus
  band=lambda t,a: ((.40,.31,.23) if int(t*7+.7*sin(a))%3==0 else (.23,.23,.20) if int(t*7)%3==1 else (.35,.35,.29))
  b((0,.1,.65),(1.55,.85,.68),rock,11,bands=band,theta=-.3,flat=.40)
  b((-.95,.30,.35),(.67,.65,.36),sand,19,bands=band,theta=.3,flat=.32)
  b((.8,.1,.38),(.74,.54,.39),grey,22,bands=band,flat=.50);scat(9,1.55,.91,.24,rock,94)
 elif i==1:
  band=lambda t,a: (.035,.036,.040) if .38+.06*sin(a)<t<.62+.06*sin(a) else (.33,.27,.19) if t>.62 else (.21,.18,.16)
  b((0,0,.62),(1.6,.7,.65),rock,28,bands=band,flat=.36)
  b((-.65,.32,.9),(.82,.4,.24),sand,45,bands=lambda t,a:(.29,.22,.15),flat=.3)
  for k in range(max(2,int(5*lod))):
   xx=-1+.48*k;b((xx,-.60+.08*abs(xx),.48+.06*sin(k)),(.34,.18,.16),dark,53+k,flat=.25)
  scat(7,1.25,.92,.22,dark,58)
 elif i==2:
  # Milky diagonal seam across fractured schist; visible metallic nodules.
  band=lambda t,a: (.83,.80,.69) if abs(t-(.52+.19*sin(a)))<.19 else (.24,.25,.25)
  b((0,0,.64),(1.27,.83,.64),grey,14,bands=band,flat=.32,theta=.24)
  for k in range(max(2,int(5*lod))):
   a=-.78+.36*k; b((a,-.76+.12*abs(a),.46+.16*sin(k*.7)),(.25,.12,.15),(.79,.76,.64),k+96,flat=.3)
   if k%2==0:b((a,-.87+.12*abs(a),.47+.16*sin(k*.7)),(.068,.055,.055),(.71,.48,.08),k+19)
  scat(6,1.2,.85,.15,grey,88)
 elif i==3:
  # Brecciated volcanic pipe outcrop, dark green xenolith matrix and octahedral inclusions.
  b((0,0,.63),(1.08,1.16,.67),(.16,.25,.18),74,flat=.32)
  for k in range(max(3,int(10*lod))):
   a=k*2.4;x=.79*cos(a);y=.79*sin(a); b((x,y,.5+.19*sin(k)),(.20,.17,.17),(.28,.32,.23),k+82)
  cl(4,(.1,-.22,1.05),.55,.34,.16,(.68,.76,.68),93,4,.65)
  scat(6,1.2,1.2,.18,(.17,.24,.18),41)
 elif i==4:
  # Impactite lens, vesicles represented by dark lobes and silver exposed glass shards
  b((0,0,.34),(1.18,.74,.35),(.16,.19,.22),42,flat=.7,theta=.46)
  cl(7,(0,-.12,.52),.67,.76,.13,(.50,.66,.72),16,5,.8)
  scat(7,1.16,.78,.14,(.23,.28,.31),16)
 elif i==5:
  b((0,0,.32),(.85,.61,.34),(.14,.27,.23),18)
  cl(8,(0,0,.52),.62,.56,.12,(.14,.71,.52),20,6,.3)
  cl(4,(-.31,.15,.48),.28,.36,.18,(.56,.29,.10),31,4,.5)
 elif i==6:
  b((0,0,.44),(1.06,.77,.45),(.22,.28,.34),23,flat=.38)
  for k in range(max(2,int(6*lod))):
   a=k*2.4;M.crystal((.46*cos(a),.46*sin(a),.69),.22,.48+q.random()*.2,(.43,.63,.75),23+k,(.4*cos(a),.4*sin(a)),4,True)
  scat(5,.87,.67,.19,(.27,.41,.49),61)
 elif i==7:
  M.shell((0,.05,.72),.85,.56,.69,(.22,.44,.20),(.22,.20,.11),36)
  # cluster short green prismatic points at opening and crushed fragments beneath.
  cl(9,(0,-.30,.36),.53,.39,.12,(.44,.70,.22),25,6,.9)
  scat(6,.8,.78,.15,(.29,.45,.13),11)
 elif i==8:
  # rounded placer nuggets layered on low bed; metallic silver lobes.
  scat(15,.92,.70,.28,(.48,.53,.54),27)
  b((.1,.14,.23),(.46,.36,.24),(.66,.69,.71),21,flat=.72)
  b((-.22,-.10,.17),(.33,.25,.18),(.50,.56,.60),44)
 elif i==9:
  # Obsidian-like fractured broad plates and knife-like facets (decorative stone, not tool).
  b((0,0,.25),(1.1,.85,.27),(.047,.042,.065),43,flat=.31)
  for k in range(max(2,int(5*lod))):
   a=k*2.6;M.crystal((.52*cos(a),.44*sin(a),.38),.24,.55+q.random()*.44,(.095,.06,.14),39+k,(.7*cos(a),.7*sin(a)),3)
 elif i==10:
  # Round laminated coastal nodules, one dominant nodule and companion small ones.
  band=lambda t,a:(.26,.35,.31) if int(t*9)%3 else (.49,.52,.39)
  b((.15,0,.46),(.62,.57,.47),grey,44,bands=band)
  b((-.63,.16,.28),(.39,.33,.29),rock,27,bands=band)
  b((.46,-.55,.21),(.33,.22,.22),rock,19,bands=band)
  scat(6,1.1,.72,.14,(.23,.34,.31),9)
 elif i==11:
  # tall narrow clear/milky prism habit on forest quartz matrix
  b((0,0,.27),(.78,.69,.28),(.33,.37,.29),25)
  M.crystal((.04,0,.48),.22,1.16,(.64,.77,.76),28,(.10,.04),6)
  cl(7,(0,.01,.40),.48,.79,.12,(.48,.67,.67),43,6,.62)
 elif i==12:
  b((0,0,.36),(1.0,.72,.38),(.18,.13,.11),20)
  band=lambda t,a:(.56,.22,.07) if int(t*9)%4==0 else (.25,.21,.16)
  b((.08,-.06,.58),(.73,.56,.42),(.27,.21,.16),13,bands=band,flat=.36)
  scat(8,.92,.79,.18,(.44,.28,.12),9)
 elif i==13:
  # Organic nodular metallic growth winding over dark host fragments
  b((0,0,.25),(.89,.65,.27),(.20,.17,.12),20)
  for k in range(max(3,int(12*lod))):
   t=k/10;a=k*2.3
   b(((t-.5)*1.3,.23*sin(a),.35+.1*cos(a)),(.17+q.random()*.09,.14,.13),(.66,.45,.09),23+k)
 elif i==14:
  # Open resonant angular cavities, octahedra set in gray calcareous matrix.
  M.shell((0,.02,.55),.67,.48,.52,(.27,.32,.36),(.40,.36,.29),20)
  cl(6,(0,-.32,.35),.37,.43,.15,(.48,.53,.57),82,4,.5)
 elif i==15:
  # Heavy blocky deep pressure ore; chunky broad square habits.
  b((0,0,.38),(.90,.70,.41),(.15,.15,.18),12,flat=.19)
  for k in range(max(2,int(5*lod))):
   a=k*2.3;M.crystal((.40*cos(a),.39*sin(a),.61),.24,.46+q.random()*.26,(.31,.32,.39),12+k,(.23*cos(a),.23*sin(a)),4,True)
 elif i==16:
  # Layered porous geothermal mineral in rounded terraced deposits
  for k in range(4):
   b((.05*k,0,.13+k*.17),(1.05-k*.19,.78-k*.13,.16),(.47-.047*k,.28+.015*k,.13),36+k,flat=.24,theta=.1*k)
  scat(5,1.15,.8,.13,(.42,.29,.16),33)
 elif i==17:
  b((0,0,.31),(.82,.72,.32),(.13,.25,.20),14)
  cl(10,(0,-.04,.51),.53,.48,.16,(.39,.72,.43),51,5,.68)
  scat(7,.81,.72,.14,(.26,.53,.28),33)
 elif i==18:
  band=lambda t,a:(.49,.43,.38) if int(t*10+.5*sin(a))%3==0 else (.32,.30,.35)
  b((0,0,.38),(1.03,.65,.39),(.31,.30,.32),24,bands=band,flat=.25,theta=.6)
  b((-.2,-.08,.65),(.72,.45,.24),(.38,.32,.36),43,bands=band,flat=.32,theta=-.25)
  cl(4,(.32,.03,.76),.23,.35,.16,(.56,.47,.59),82,5,.44)
 return M
groups={};metadata=[]
for i,row in enumerate(rows):
 id=row['id'];g=[]
 for d,tier in [(3,'MASTER'),(2,'R0'),(1,'R1'),(0,'R2')]:g.append(build(i,d).make(id,tier,row['name']))
 groups[id]=g
 metadata.append({**row,'lod_triangles':{o['tier']:len(o.data.polygons) for o in g},'material_count':1,'placement':'ground specimen, independent LOD node at origin; no deposit/extraction logic'})
scene=bpy.context.scene;scene.render.engine='BLENDER_WORKBENCH';scene.display.shading.light='STUDIO';scene.display.shading.color_type='VERTEX';scene.display.shading.show_shadows=True;scene.display.shading.show_cavity=True;scene.display.shading.cavity_type='BOTH';scene.world.color=(.04,.04,.04);scene.render.film_transparent=True
scene.render.resolution_x=320;scene.render.resolution_y=320;scene.render.resolution_percentage=100;scene.render.image_settings.file_format='PNG'
bpy.ops.object.camera_add(location=(3,-5,3));cam=bpy.context.object;cam.data.type='ORTHO';scene.camera=cam
for id,obs in groups.items():
 for a,oo in groups.items():
  for ob in oo:ob.hide_render=not(a==id and ob['tier']=='R0')
 o=obs[1]; vv=[v.co for v in o.data.vertices];mins=Vector(tuple(min(v[k] for v in vv) for k in range(3)));maxs=Vector(tuple(max(v[k] for v in vv) for k in range(3)));cent=(mins+maxs)/2;extent=max(maxs-mins)
 cam.location=cent+Vector((3,-5,3));cam.rotation_euler=(cent-cam.location).to_track_quat('-Z','Y').to_euler();cam.data.ortho_scale=extent*1.55
 scene.render.filepath=str(D/(id+'.png'));bpy.ops.render.render(write_still=True)
for obs in groups.values():
 for ob in obs:ob.hide_render=False;ob.hide_set(ob['tier']!='R0')
bpy.ops.wm.save_as_mainfile(filepath=str(D/'Priority_Resources_Geology_001.blend'),compress=True)
bpy.ops.object.select_all(action='DESELECT')
for obs in groups.values():
 for ob in obs:
  if ob['tier']!='MASTER':ob.hide_set(False);ob.select_set(True)
bpy.ops.export_scene.gltf(filepath=str(D/'Priority_Resources_Geology_001.glb'),export_format='GLB',use_selection=True,export_extras=True,export_vertex_color='ACTIVE')
(D/'manifest.json').write_text(json.dumps({'asset_count':len(metadata),'assets':metadata,'shared_material':'vertex palette; 0 textures','blender':bpy.app.version_string},indent=2))
