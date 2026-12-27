import bpy,math,json,os,random
from mathutils import Vector
from math import sin,cos,pi,sqrt
from array import array
OUT=os.path.dirname(os.path.abspath(__file__))
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
specs=[
 ('PAN-000059','Wild river fish school visual','fish',.47,(.31,.33,.24),(.60,.59,.45)),
 ('PAN-000060','Honeybee colony and hive visual','bee',.075,(.38,.24,.065),(.72,.53,.15)),
]
mat=bpy.data.materials.new('OriginFall ecological pattern atlas');mat.use_nodes=True
nd=mat.node_tree.nodes;l=mat.node_tree.links
pbs=nd.get('Principled BSDF');pbs.inputs['Roughness'].default_value=.76
vc=nd.new('ShaderNodeVertexColor');vc.layer_name='Tint'
N=512;px=array('f')
for y in range(N):
 for x in range(N):
  s=.91+.025*cos(x*2.3+y*.7)+.036*sin(y*.92+3*sin(x*.2))+.018*sin(x*2.1-y*1.5)
  if x>450 or y>450:s=1
  px.extend((s,s,s,1))
img=bpy.data.images.new('Fine natural surface relief',width=N,height=N,alpha=False);img.pixels.foreach_set(px);img.pack()
tx=nd.new('ShaderNodeTexImage');tx.image=img
mul=nd.new('ShaderNodeMixRGB');mul.blend_type='MULTIPLY';mul.inputs[0].default_value=1;l.new(vc.outputs['Color'],mul.inputs[1]);l.new(tx.outputs['Color'],mul.inputs[2]);l.new(mul.outputs['Color'],pbs.inputs['Base Color'])
def mix(a,b,t):return tuple(a[i]*(1-t)+b[i]*t for i in range(3))
def v(x):return Vector(x)
def rgba(c,k=1):return tuple(max(.003,min(.98,x*k)) for x in c)+(1,)
class B:
 def __init__(self,S,lev):self.S=S;self.lev=lev;self.n=[6,8,12,24][lev];self.v=[];self.f=[];self.c=[];self.w=[]
 def add(self,verts,faces,col,bone='body',palette=None):
  off=len(self.v);self.v.extend(tuple(v(p)*self.S) for p in verts);self.f.extend(tuple(off+i for i in f) for f in faces)
  for i,p in enumerate(verts):self.c.append(rgba(palette(p) if palette else col,.94+.09*sin(sum(p)*43+i*.53)))
  self.w.extend([bone]*len(verts))
 def sweep(self,pts,radii,col,bone='body',sides=None,flatten=1,palette=None):
  n=sides or self.n;verts=[];faces=[]
  for j,p in enumerate(pts):
   P=v(p);d=(v(pts[min(j+1,len(pts)-1)])-v(pts[max(j-1,0)])).normalized();a=d.cross(Vector((0,1,0)))
   if a.length<.01:a=d.cross(Vector((0,0,1)))
   a.normalize();bb=d.cross(a).normalized()
   for i in range(n):
    t=2*pi*i/n;r=radii[j] if isinstance(radii[j],(int,float)) else radii[j][0];r2=r*flatten if isinstance(radii[j],(int,float)) else radii[j][1]
    verts.append(P+r*a*cos(t)+r2*bb*sin(t))
  for j in range(len(pts)-1):
   for i in range(n):
    a=j*n+i;b=j*n+(i+1)%n;faces.extend([(a,b,a+n),(b,b+n,a+n)])
  for j,k in [(0,True),(len(pts)-1,False)]:
   z=len(verts);verts.append(v(pts[j]))
   for i in range(n):
    a=j*n+i;b=j*n+(i+1)%n;faces.append((z,b,a) if k else (z,a,b))
  self.add(verts,faces,col,bone,palette)
 def ell(self,c,r,col,bone='body',detail=0,palette=None):
  n=max(5,self.n+detail);m=max(3,[3,4,6,12][self.lev]+detail//2);verts=[(c[0],c[1],c[2]+r[2])];faces=[]
  for j in range(1,m):
   t=pi*j/m
   for i in range(n):
    p=2*pi*i/n;verts.append((c[0]+r[0]*sin(t)*cos(p),c[1]+r[1]*sin(t)*sin(p),c[2]+r[2]*cos(t)))
  end=len(verts);verts.append((c[0],c[1],c[2]-r[2]))
  for i in range(n):
   k=(i+1)%n;faces.append((0,1+i,1+k))
   for j in range(m-2):
    a=1+j*n+i;b=1+j*n+k;faces.extend([(a,a+n,b+n),(a,b+n,b)])
   faces.append((end,1+(m-2)*n+k,1+(m-2)*n+i))
  self.add(verts,faces,col,bone,palette)
 def membrane(self,outline,col,bone='body',pattern=None,center=None):
  # Curved closed wing or fin blade: interpolated natural scalloped outline,
  # separate interior rings capture camber, actual patterns and gill/wing edges.
  pts=[v(q) for q in outline];n=len(pts)
  c=sum(pts,Vector())/n if center is None else v(center)
  normal=(pts[1]-pts[0]).cross(pts[2]-pts[0])
  if normal.length<.001:normal=(pts[2]-pts[0]).cross(pts[3]-pts[0])
  normal.normalize()
  sub=[1,1,2,5][self.lev]
  boundary=[]
  for j in range(n):
   a,b=pts[j],pts[(j+1)%n];pre=pts[(j-1)%n];post=pts[(j+2)%n]
   for k in range(sub):
    t=k/sub;v0=.5*((2*a)+(-pre+b)*t+(2*pre-5*a+4*b-post)*t*t+(-pre+3*a-3*b+post)*t*t*t);boundary.append(v0)
  n=len(boundary);verts=list(boundary);faces=[]
  for side in (1,-1):
   inner=[]
   rings=2 if self.lev>=2 else 1
   for r in range(rings):
    fac=.48 if rings==1 else .75 if r==0 else .35
    for q in boundary:inner.append(c+(q-c)*fac+normal*(side*.024*(1-fac)))
   offset=len(verts);verts+=inner;mid=len(verts);verts.append(c+normal*(side*.032))
   prev=list(range(n))
   for r in range(rings):
    cur=list(range(offset+r*n,offset+(r+1)*n))
    for j in range(n):
     k=(j+1)%n;faces.extend([(prev[j],prev[k],cur[k]),(prev[j],cur[k],cur[j])])
    prev=cur
   for j in range(n):faces.append((prev[j],prev[(j+1)%n],mid))
  self.add(verts,faces,col,bone,pattern)
 def finish(self,id,name,tier):
  import bmesh
  f=[x for x in self.f if (v(self.v[x[1]])-v(self.v[x[0]])).cross(v(self.v[x[2]])-v(self.v[x[0]])).length_squared>1e-20]
  me=bpy.data.meshes.new(id+'_'+tier+'_mesh');me.from_pydata(self.v,[],f);me.update();bm=bmesh.new();bm.from_mesh(me);bmesh.ops.recalc_face_normals(bm,faces=bm.faces);bm.to_mesh(me);bm.free()
  tint=me.color_attributes.new(name='Tint',type='BYTE_COLOR',domain='POINT');me.color_attributes.active_color=tint
  for a,c in zip(tint.data,self.c):a.color=c
  uv=me.uv_layers.new(name='DetailUV')
  for pp in me.polygons:
   pp.use_smooth=True
   for li in pp.loop_indices:
    p=me.vertices[me.loops[li].vertex_index].co/self.S;uv.data[li].uv=(.42+p.x*.24+.06*abs(p.y),.42+p.z*.24+.10*p.y)
  ob=bpy.data.objects.new(id+'_'+tier,me);bpy.context.collection.objects.link(ob);ob.data.materials.append(mat);ob['primary_id']=id;ob['asset_name']=name;ob['lod']=tier
  return ob
def fish(B,base,accent):
 # River school proxy with classic slender stream cyprinid silhouette, ordinary silver
 # countershading, top fin, fork tail and lateral fins. No luminous side patches.
 centers=[(0,0,.16),(-.29,.25,.30),(.33,-.23,.20)] if B.lev>=2 else [(0,0,.16),(-.26,.24,.25)] if B.lev==1 else [(0,0,.16)]
 if B.lev>=3:centers +=[(.13,.42,.12),(-.41,-.37,.38)]
 for j,(x,y,z) in enumerate(centers):
  length=.67*(1-.13*j);x0=x-length*.5;x1=x+length*.5
  def pp(p):
   xx,yy,zz=p;t=(xx-x0)/length
   return mix(base,accent,.8 if zz<z-.015 else .31+.17*sin(35*t+23*zz)**2)
  B.sweep([(x0,y,z),(x0+.18*length,y,z),(x0+.42*length,y,z),(x0+.73*length,y,z),(x1,y,z)],[.015,.052,.08,.068,.021],base,'body',flatten=.58,palette=pp)
  tail=x0-.17
  B.membrane([(x0,y,z),(tail,y,z+.083),(tail+.065,y,z),(tail-.012,y,z-.075)],accent,'tail')
  B.membrane([(x0+.24*length,y,z+.04),(x0+.48*length,y,z+.13),(x0+.63*length,y,z+.045)],base)
  for sign in (-1,1):
   B.membrane([(x0+.63*length,y+sign*.034,z),(x0+.36*length,y+sign*.10,z-.035),(x0+.49*length,y+sign*.09,z-.060)],accent)
   if B.lev>=1:B.ell((x0+.86*length,y+sign*.033,z+.015),(.012,.006,.013),(.008,.012,.016),'head',detail=-5)
def bee(B,base,accent):
 # Living colony visual only. Existing hive exterior remains separate. Three
 # representative workers in flight, each with thorax/striped abdomen and four wings.
 centers=[(0,0,.15),(-.32,.24,.37),(.32,-.30,.25)] if B.lev>=2 else [(0,0,.15)]
 for j,(x,y,z) in enumerate(centers):
  if B.lev==2 and j==2: break
  scale=1-.16*j
  off=len(B.v)
  def p(a,b,c):return (x+a*scale,y+b*scale,z+c*scale)
  def pal(q):return (.10,.075,.035) if sin((q[0]-x)/scale*58)>.20 else accent
  B.ell(p(-.18,0,0),(.16*scale,.090*scale,.087*scale),accent,'body',detail=-2,palette=pal)
  B.ell(p(.010,0,.025),(.092*scale,.074*scale,.073*scale),base,'body',detail=-3)
  if B.lev>0:B.ell(p(.112,0,.035),(.058*scale,.068*scale,.061*scale),(.13,.085,.04),'body',detail=-4)
  for sign,side in ((-1,'L'),(1,'R')):
   if B.lev>=2:
    B.ell(p(.15,sign*.052,.045),(.026*scale,.017*scale,.025*scale),(.022,.016,.011),'body',detail=-4)
    B.sweep([p(.15,sign*.03,.07),p(.20,sign*.065,.11),p(.23,sign*.08,.13)],[.009*scale,.005*scale,.002*scale],(.12,.09,.04),'body',sides=4)
    for k in range(3):B.sweep([p(.06-k*.060,sign*.05,-.02),p(.025-k*.060,sign*.105,-.05),p(.06-k*.06,sign*.16,-.085)],[.011*scale,.007*scale,.002*scale],(.16,.11,.04),'body',sides=4)
   B.membrane([p(.045,sign*.04,.073),p(.17,sign*.2,.10),p(.05,sign*.33,.11),p(-.10,sign*.23,.09),p(-.035,sign*.065,.067)],(.59,.56,.48),'body')
   if B.lev>0:B.membrane([p(-.02,sign*.045,.065),p(-.10,sign*.19,.08),p(-.18,sign*.25,.075),p(-.16,sign*.10,.068)],(.55,.51,.43),'body')
def ray(B,base,accent):
 # Broad diamond pectoral disc, raised eyes, gill/mouth on underside, narrow tapering tail.
 B.ell((.07,0,.13),(.36,.23,.10),base)
 for s,side in [(-1,'L'),(1,'R')]:
  pts=[(.39,0,.13),(.23,s*.20,.14),(.05,s*.48,.09),(-.19,s*.67,.055),(-.28,s*.46,.052),(-.35,s*.16,.10),(-.25,0,.13)]
  def pal(p):return mix(base,accent,.18+.45*max(0,sin(17*p[0]+8*p[1])*cos(21*p[1])))
  B.membrane(pts,base,'wing_'+side,pal,center=(.02,s*.28,.16))
  if B.lev>=2:
   B.ell((.21,s*.09,.212),(.042,.04,.022),accent,'head',detail=-4)
   B.ell((.22,s*.095,.230),(.019,.014,.009),(.01,.01,.009),'head',detail=-4)
   for j in range(4):B.sweep([(.05-j*.032,s*.07,.07),(.04-j*.032,s*.13,.061)],[.007,.003],(.14,.11,.08),sides=5)
 B.sweep([(-.29,0,.12),(-.43,0,.093),(-.64,.04,.075),(-.84,.09,.10)],[.050,.037,.021,.004],accent,'tail',flatten=.60)
def crab(B,base,accent):
 # Segmented exoskeleton, eight articulated walks and separate pincers.
 B.ell((0,0,.18),(.27,.30,.13),base,palette=lambda p:mix(base,accent,.32*sin(14*p[1])**2))
 if B.lev>=2:
  for i in range(4):
   B.ell((-.13+i*.08,0,.275),(.061,.20-.018*abs(i-1.5),.024),mix(base,accent,.34),detail=-4)
 for s,side in [(-1,'L'),(1,'R')]:
  
  if B.lev>0:B.ell((.13,s*.12,.25),(.075,.045,.05),accent,detail=-3 if B.lev==1 else 0)
  for i in range(4 if B.lev>=2 else 2 if B.lev==1 else 1):
   xx=.13-i*.11
   B.sweep([(xx,s*.21,.13),(xx-.04,s*.35,.11),(xx-.1,s*.45,.02)],[.039,.029,.010],base,'wing_'+side,sides=4 if B.lev<2 else 6 if B.lev==2 else 12)
  B.sweep([(.12,s*.21,.18),(.26,s*.33,.18),(.43,s*.34,.16)] if B.lev>0 else [(.12,s*.21,.18),(.43,s*.34,.16)],[.06,.072,.047] if B.lev>0 else [.055,.047],accent,'wing_'+side,sides=8 if B.lev>=2 else 5)
  B.ell((.43,s*.34,.16),(.12,.093,.075),base,'wing_'+side,detail=-5 if B.lev<2 else -2)
  for a in ((-1,1) if B.lev>0 else [0]):
   B.sweep([(.45,s*.34+a*.035,.16),(.53,s*.34+a*.065,.16),(.62,s*.34+a*.032,.15)],[.044,.035,.006],accent,'wing_'+side,sides=6)
  
  if B.lev>0:B.sweep([(.16,s*.075,.28),(.22,s*.10,.34)],[.023,.018],accent,'head',sides=5)
  if B.lev>0:B.ell((.22,s*.10,.34),(.023,.023,.025),(.008,.008,.010),'head',detail=-5)
def insect(B,kind,base,accent):
 flying=kind in ('moth','butterfly')
 B.sweep([(-.28,0,.15),(-.17,0,.16),(.02,0,.18),(.18,0,.20),(.26,0,.20)],[.03,.08,.073,.055,.028],base,'body',flatten=.80)
 
 if B.lev>0:B.ell((.23,0,.20),(.070,.075,.064),base,'head',detail=-3)
 for ss,side in [(-1,'L'),(1,'R')]:
  
  if B.lev>0:B.ell((.27,ss*.060,.22),(.025,.012,.025),(.012,.012,.008),'head',detail=-4)
  if B.lev>=1:
   B.sweep([(.28,ss*.035,.23),(.39,ss*.12,.30),(.44,ss*.19,.34)],[.010,.007,.004],accent,'head',sides=5)
  for i in range(3 if B.lev>=2 else 2 if B.lev==1 else 0):
   xx=.13-i*.115
   B.sweep([(xx,ss*.06,.13),(xx-.025,ss*.18,.10),(xx-.06,ss*.26,.025)],[.014,.010,.004],base,'wing_'+side,sides=5)
  if flying:
   # Fore and hind wings with separate contours, natural vein relief and patterned points.
   if kind=='moth':
    fore=[(.10,ss*.05,.20),(.33,ss*.25,.28),(.29,ss*.65,.31),(-.05,ss*.56,.29),(-.15,ss*.24,.20)]
    hind=[(-.13,ss*.06,.16),(-.16,ss*.31,.20),(-.42,ss*.43,.22),(-.40,ss*.12,.19)]
   else:
    fore=[(.12,ss*.055,.20),(.27,ss*.21,.25),(.34,ss*.48,.28),(.14,ss*.65,.31),(-.08,ss*.51,.29),(-.15,ss*.23,.21)]
    hind=[(-.11,ss*.065,.16),(-.17,ss*.34,.20),(-.30,ss*.49,.22),(-.41,ss*.37,.22),(-.36,ss*.15,.19)]
   def pal(p):
    rr=sqrt((p[0]-.04)**2+(abs(p[1])-.39)**2);ring=abs(rr-.105)
    if kind=='butterfly':
     if abs(p[1])>.53 or ring<.035:return base
     if rr<.07:return (.055,.065,.050)
     return mix(accent,(.54,.24,.052),.12+.27*sin(33*p[0]+12*abs(p[1]))**2)
    if ring<.026:return (.19,.14,.09)
    if rr<.075:return (.63,.54,.39)
    return mix(accent,base,.2+.51*sin(abs(p[1])*22+4*p[0])**2)
   B.membrane(fore,accent,'wing_'+side,pal);B.membrane(hind,accent,'wing_'+side,pal)
   if B.lev>=2:
    for j,p in enumerate(fore[1:-1]):
     B.sweep([fore[0],((p[0]+fore[0][0])*.50,(p[1]+fore[0][1])*.5,(p[2]+fore[0][2])*.5+.013),p],[.006,.004,.002],base,'wing_'+side,sides=5)
  else:
   # Separate elytra with a central seam, shield thorax and patterned luminescent patches.
   B.ell((-.11,ss*.075,.19),(.22,.095,.087),base,'wing_'+side,palette=lambda p:mix(base,accent,.78 if -.22<p[0]<-.04 and abs(p[1])>.085 else .12))
def salam(B,base,accent):
 B.sweep([(-.31,0,.13),(-.12,0,.16),(.08,0,.17),(.24,0,.18),(.36,0,.17)],[.055,.09,.115,.10,.06],base,flatten=.83)
 
 if B.lev>0:B.ell((.31,0,.18),(.13,.10,.067),base,'head')
 B.sweep([(-.31,0,.13),(-.46,.02,.13),(-.64,.08,.11),(-.78,.11,.085)],[.055,.046,.027,.004],base,'tail',flatten=.68)
 for s,side in [(-1,'L'),(1,'R')]:
  for i,xx in enumerate([.14,-.18] if B.lev>0 else [.13]):
   B.sweep([(xx,s*.075,.13),(xx-.08,s*.18,.07),(xx+.02,s*.25,.025)],[.040,.027,.014],base,'wing_'+side,sides=6)
   if B.lev>=2:
    for t in [-1,0,1]:B.sweep([(xx+.02,s*.25,.025),(xx+.10+t*.025,s*.28+.02*abs(t),.018)],[.010,.002],accent,'wing_'+side,sides=4)
  
  if B.lev>0:B.ell((.34,s*.082,.215),(.018,.013,.019),(.013,.014,.012),'head',detail=-4)
  if B.lev>=1:
   for i in range(3 if B.lev==1 else 6):
    x=-.22+.43*i/(2 if B.lev==1 else 5)
    B.ell((x,s*.075,.23),(.025,.013,.009),accent,'body',detail=-4)
for i in range(1):
 pass
def rig(id,obj,B,kind,S):
 arm=bpy.data.armatures.new(id+'_skeleton');ao=bpy.data.objects.new(id+'_rig',arm);bpy.context.collection.objects.link(ao);bpy.context.view_layer.objects.active=ao;ao.select_set(True);bpy.ops.object.mode_set(mode='EDIT')
 def bone(n,h,t,p=None):
  b=arm.edit_bones.new(n);b.head=v(h)*S;b.tail=v(t)*S
  if p:b.parent=arm.edit_bones[p]
 bone('body',(0,0,.10),(.15,0,.15))
 bone('head',(.15,0,.15),(.32,0,.18),'body');bone('tail',(-.15,0,.13),(-.48,0,.1),'body')
 for s,side in [(-1,'L'),(1,'R')]:bone('wing_'+side,(0,s*.05,.15),(0,s*.25,.18),'body')
 bpy.ops.object.mode_set(mode='OBJECT');ao.select_set(False)
 for b in arm.bones:
  vg=obj.vertex_groups.new(name=b.name);ix=[i for i,w in enumerate(B.w) if (('body' if kind in ('fish','bee') else w)==b.name)]
  if ix:vg.add(ix,1,'REPLACE')
 mod=obj.modifiers.new('Ecological articulation','ARMATURE');mod.object=ao;obj.parent=ao
 for f,t in [(1,0),(12,.32),(24,0)]:
  for name in (('body',) if kind in ('fish','bee') else ('wing_L','wing_R','tail')):
   pb=ao.pose.bones[name];pb.rotation_mode='XYZ';pb.rotation_euler=(0,0,t*.2) if name=='body' else (t*(1 if name!='wing_R' else -1),0,0) if name!='tail' else (0,0,t*.5)
   pb.keyframe_insert('rotation_euler',frame=f)
 ac=ao.animation_data.action;ac.name=id+'_behavior';tr=ao.animation_data.nla_tracks.new();tr.name=id+'_behavior';tr.strips.new(ac.name,1,ac);ao.animation_data.action=None;bpy.context.scene.frame_set(1)
 return ao
scene=bpy.context.scene;scene.render.engine='CYCLES';scene.cycles.samples=16;scene.cycles.use_denoising=False;scene.world.use_nodes=True;scene.world.node_tree.nodes.get('Background').inputs['Strength'].default_value=.75
scene.view_settings.view_transform='AgX';scene.render.resolution_x=420;scene.render.resolution_y=420;scene.render.resolution_percentage=100;scene.render.image_settings.file_format='PNG';scene.render.film_transparent=True
bpy.ops.object.light_add(type='AREA');key=bpy.context.object
bpy.ops.object.light_add(type='AREA');rim=bpy.context.object
bpy.ops.object.camera_add();cam=bpy.context.object;scene.camera=cam;cam.data.type='ORTHO'
groups={};rigs={};rows=[]
for id,name,kind,S,base,accent in specs:
 groups[id]={}
 for level,tier in [(3,'MASTER'),(2,'R0'),(1,'R1'),(0,'R2')]:
  b=B(S,level)
  if kind=='fish':fish(b,base,accent)
  elif kind=='bee':bee(b,base,accent)
  elif kind=='ray':ray(b,base,accent)
  elif kind=='crab':crab(b,base,accent)
  elif kind=='salamander':salam(b,base,accent)
  else:insect(b,kind,base,accent)
  ob=b.finish(id,name,tier);groups[id][tier]=ob
  if tier=='R0':rigs[id]=rig(id,ob,b,kind,S)
 rows.append({'id':id,'name':name,'kind':kind,'size_scale_m':S,'triangles':{t:len(o.data.polygons) for t,o in groups[id].items()},'bones':5,'clip':'Simple fin/wing/tail articulation only, no full locomotion or gameplay'})
for id,name,kind,S,_,_ in specs:
 for aid,g in groups.items():
  for tier,o in g.items():o.hide_render=not(aid==id and tier=='R0')
 target=Vector((0,0,.14*S))
 loc=(1.8*S,-2.6*S,2.7*S) if kind in ('ray','crab','moth','butterfly') else (1.8*S,-3.0*S,1.8*S)
 cam.location=loc;cam.rotation_euler=(target-cam.location).to_track_quat('-Z','Y').to_euler();cam.data.ortho_scale=1.65*S
 for lamp,loc,energy,size in [(key,(1*S,-2*S,3*S),95*S*S,1.8*S),(rim,(-1*S,1.5*S,2*S),75*S*S,1.5*S)]:
  lamp.location=loc;lamp.data.energy=energy;lamp.data.size=size;lamp.rotation_euler=(target-lamp.location).to_track_quat('-Z','Y').to_euler()
 scene.render.filepath=os.path.join(OUT,id+'_R0.png');bpy.ops.render.render(write_still=True)
 scene.render.resolution_x=128;scene.render.resolution_y=128;scene.render.filepath=os.path.join(OUT,id+'_icon.png');bpy.ops.render.render(write_still=True);scene.render.resolution_x=420;scene.render.resolution_y=420
for g in groups.values():
 for tier,o in g.items():o.hide_render=False;o.hide_set(tier!='R0')
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT,'Priority_Ecology_Final.blend'),compress=True)
bpy.ops.object.select_all(action='DESELECT')
for id,g in groups.items():
 for tier,o in g.items():
  if tier!='MASTER':o.hide_set(False);o.select_set(True)
 rigs[id].select_set(True)
l.new(tx.outputs['Color'],pbs.inputs['Base Color'])
bpy.ops.export_scene.gltf(filepath=os.path.join(OUT,'Priority_Ecology_Final.glb'),export_format='GLB',use_selection=True,export_extras=True,export_vertex_color='ACTIVE',export_animations=True,export_animation_mode='NLA_TRACKS')
json.dump({'primary_count':len(rows),'blender':bpy.app.version_string,'assets':rows},open(os.path.join(OUT,'manifest.json'),'w'),indent=2)
