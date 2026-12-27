import bpy,math,json,os,random
from mathutils import Vector
from math import sin,cos,pi,sqrt
from array import array
OUT=os.path.dirname(os.path.abspath(__file__))
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
# Scale is approximate representative adult length in metres, city-scale exterior only.
specs=[
 ('FAU-000081','Dolphin — real adult wildlife visual','dolphin',2.6,(.30,.34,.36),(.64,.66,.65)),
 ('FAU-000082','Orca — real adult wildlife visual','orca',6.7,(.035,.040,.045),(.79,.80,.76)),
 ('FAU-000083','Blue whale — real adult wildlife visual','blue',23,(.22,.31,.36),(.42,.48,.49)),
 ('FAU-000084','Humpback whale — real adult wildlife visual','hump',13,(.15,.20,.22),(.60,.62,.61)),
 ('FAU-000085','Sperm whale — real adult wildlife visual','sperm',14,(.28,.29,.27),(.45,.44,.40)),
 ('FAU-000086','Great white shark — real adult wildlife visual','white',4.6,(.28,.34,.37),(.77,.77,.70)),
 ('FAU-000088','Hammerhead shark — real adult wildlife visual','hammer',3.6,(.29,.32,.27),(.68,.65,.57)),
 ('FAU-000089','Whale shark — real adult wildlife visual','whaleshark',9,(.20,.30,.32),(.61,.64,.60)),
 ('FAU-000090','Manta ray — real adult wildlife visual','manta',3.5,(.12,.15,.16),(.77,.77,.72)),
 ('FAU-000091','Stingray — real adult wildlife visual','stingray',1.35,(.36,.28,.18),(.58,.47,.32)),
]
mat=bpy.data.materials.new('OriginFall ecological pattern atlas');mat.use_nodes=True
nd=mat.node_tree.nodes;l=mat.node_tree.links
pbs=nd.get('Principled BSDF');pbs.inputs['Roughness'].default_value=.76
vc=nd.new('ShaderNodeVertexColor');vc.layer_name='Tint'
N=512;px=array('f')
for y in range(N):
 for x in range(N):
  s=.96+.011*cos(x*2.3+y*.7)+.013*sin(y*1.82+3*sin(x*2.3))+.008*sin(x*2.1-y*1.5)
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
def profile(B,P,col,pal):
 factor=[1,1,3,7][B.lev];pts=[];rs=[]
 for j in range(len(P)-1):
  a=v(P[j][:3]);b=v(P[j+1][:3])
  # P=(x,z,vertical radius,width); cubic interpolation for body contour only.
  A=P[max(j-1,0)];D=P[min(j+2,len(P)-1)];C=P[j+1];B0=P[j]
  for k in range(factor):
   t=k/factor
   r0=[.5*(2*B0[i]+(-A[i]+C[i])*t+(2*A[i]-5*B0[i]+4*C[i]-D[i])*t*t+(-A[i]+3*B0[i]-3*C[i]+D[i])*t*t*t) for i in range(4)]
   x,z,rr,ww=r0;pts.append((x,0,z));rs.append((max(.004,rr),max(.004,ww)))
 x,z,rr,ww=P[-1];pts.append((x,0,z));rs.append((rr,ww))
 B.sweep(pts,rs,col,palette=pal,sides=[6,8,16,32][B.lev])
def swimming(B,kind,col,lit):
 # Individually authored profile parameters: longitudinal cross sections (x,z,vertical radius,width).
 P={
 'dolphin':[(-.40,.16,.022,.026),(-.28,.17,.052,.057),(-.04,.18,.105,.087),(.23,.20,.11,.091),(.36,.19,.070,.065),(.44,.16,.025,.045),(.51,.155,.012,.024)],
 'orca':[(-.42,.16,.026,.034),(-.27,.18,.080,.066),(-.04,.21,.134,.112),(.21,.22,.147,.109),(.38,.21,.110,.080),(.45,.18,.066,.062),(.47,.16,.028,.047)],
 'blue':[(-.48,.18,.025,.030),(-.36,.20,.053,.052),(-.12,.22,.116,.098),(.11,.22,.145,.112),(.31,.20,.127,.105),(.45,.17,.074,.074),(.49,.153,.026,.04)],
 'hump':[(-.48,.16,.027,.033),(-.33,.18,.064,.066),(-.10,.22,.150,.133),(.17,.21,.154,.117),(.35,.20,.117,.094),(.44,.18,.062,.057),(.49,.16,.028,.044)],
 'sperm':[(-.48,.15,.022,.029),(-.31,.17,.064,.059),(-.08,.20,.113,.101),(.14,.22,.145,.110),(.24,.24,.181,.124),(.42,.24,.168,.111),(.48,.24,.129,.099),(.50,.21,.07,.075)],
 'white':[(-.43,.15,.024,.025),(-.30,.17,.052,.051),(-.05,.20,.105,.092),(.19,.20,.114,.103),(.34,.19,.073,.067),(.48,.17,.013,.030)],
 'hammer':[(-.43,.15,.022,.024),(-.28,.17,.058,.053),(-.02,.20,.097,.084),(.23,.185,.087,.073),(.36,.175,.057,.062),(.43,.17,.028,.060)],
 'whaleshark':[(-.43,.15,.026,.034),(-.29,.17,.073,.077),(-.01,.21,.128,.129),(.20,.23,.148,.142),(.36,.22,.116,.141),(.47,.20,.056,.126),(.50,.19,.033,.092)]
 }[kind]
 cet=kind in ('dolphin','orca','blue','hump','sperm')
 def pal(p):
  x,y,z=p
  if kind=='whaleshark' and z>.17:
   spot=cos(68*x+6*sin(y*43))*cos(65*z+12*y)
   if spot>.44:return lit
  if kind=='orca':
   if z<.145 or (((x-.29)/.095)**2+((z-.245)/.035)**2<1.0 and abs(y)>.060):return lit
  if kind=='blue': return mix(col,lit,.22+.11*sin(43*x+15*y)*sin(z*57))
  return mix(col,lit,.73 if z<.115 else .28 if z<.15 else .03)
 profile(B,P,col,pal)
 tailz=.16;length=.16 if cet else .18
 if cet:
  for sign,side in ((-1,'L'),(1,'R')):
   B.membrane([(-.42,0,tailz),(-.50,sign*.095,tailz),(-.57,sign*(.24 if kind=='hump' else .21),tailz+.015),(-.58,sign*.055,tailz),(-.50,0,tailz)],col,'tail',pal)
 else:
  B.membrane([(-.39,0,.15),(-.54,0,.32 if kind!='whaleshark' else .29),(-.51,0,.20),(-.59,0,.13),(-.56,0,.035),(-.45,0,.095)],col,'tail',pal)
 if kind!='sperm':
  dh={'orca':.35,'dolphin':.16,'blue':.06,'hump':.075,'white':.23,'hammer':.20,'whaleshark':.21}[kind]
  dx=-.1 if kind in ('blue','hump') else .02
  B.membrane([(dx+.13,0,.27),(dx+.02,0,.28+dh),(dx-.08,0,.27+dh*.55),(dx-.17,0,.27)],col,'body')
 else:
  B.ell((-.13,0,.32),(.075,.058,.035),col,detail=-4)
 for s,side in ((-1,'L'),(1,'R')):
  w=.43 if kind=='hump' else .22 if kind=='orca' else .17
  B.membrane([(.16,s*.065,.16),(.04,s*w,.10),(-.19,s*(w*.83),.07),(-.08,s*.08,.10)],col,'wing_'+side,pal)
  if not cet:
   B.membrane([(-.19,s*.045,.13),(-.30,s*.11,.09),(-.34,s*.04,.11)],col,'body')
  # Actual eye and facial detail on sides rather than painted pupil only.
  if B.lev>=1:
   eyex=.35 if kind!='sperm' else .26
   ew=next(w for x,z,r,w in P if x>=eyex)
   if kind=='hammer':
    B.sweep([(.36,0,.18),(.39,s*.12,.18),(.42,s*.20,.173)],[.048,.045,.028],col,'head',sides=8 if B.lev<3 else 20)
    eyex=.426;ew=.203
   B.ell((eyex,s*(ew*.91 if kind!='hammer' else ew),.205 if kind!='hammer' else .177),(.013,.007,.012),(.015,.012,.010),'head',detail=-5)
  if B.lev>=2 and not cet:
   for j in range(4):B.sweep([(.19-j*.025,s*.098,.21),(.17-j*.025,s*.099,.15)],[.004,.003],(.10,.13,.13),'body',sides=4)
  if B.lev>=2 and kind in ('blue','hump'):
   for j in range(3):B.sweep([(.31,s*(.035+j*.012),.095),(.02,s*(.04+j*.013),.080),(-.18,s*(.021+j*.008),.12)],[.0035,.004,.002],mix(col,lit,.25),'body',sides=4)
  if B.lev>=2 and kind=='hump':
   for j in range(3):B.ell((.38+.03*j,s*.03,.28-.01*j),(.013,.011,.012),col,detail=-5)
 if kind=='sperm':
  B.sweep([(.42,0,.12),(.46,0,.105),(.50,0,.114)],[.055,.052,.032],mix(col,lit,.25),'head',sides=7 if B.lev<3 else 16,flatten=1.3)
def rayreal(B,kind,base,accent):
 manta=kind=='manta'
 B.ell((.08,0,.14),(.34,.25 if manta else .31,.09),base)
 for s,side in [(-1,'L'),(1,'R')]:
  pts=[(.39,0,.14),(.28,s*.23,.16),(.10,s*(.62 if manta else .44),.12),(-.18,s*(.80 if manta else .49),.07),(-.38,s*.32,.09),(-.40,s*.12,.12),(-.26,0,.14)]
  def pal(p):return mix(base,accent,.16 if p[2]>.12 else .38)
  B.membrane(pts,base,'wing_'+side,pal,center=(.02,s*.25,.17))
  if manta:B.sweep([(.31,s*.10,.14),(.44,s*.15,.15),(.50,s*.12,.17)],[.047,.038,.013],base,'head',sides=7)
  if B.lev>=1:
   B.ell((.26,s*(.12 if manta else .09),.215),(.031,.03,.016),base,'head',detail=-4)
   B.ell((.27,s*(.13 if manta else .095),.227),(.015,.011,.008),(.01,.01,.009),'head',detail=-5)
  if B.lev>=2:
   for j in range(4):B.sweep([(.05-j*.025,s*.07,.06),(.04-j*.025,s*.14,.058)],[.006,.002],(.13,.11,.08),sides=4)
 B.sweep([(-.30,0,.13),(-.44,0,.10),(-.68,.04,.084),(-.94 if not manta else -.74,.08,.10)],[.041,.027,.013,.0025],base,'tail',flatten=.65)
 if not manta and B.lev>=1:B.sweep([(-.62,.04,.08),(-.70,.045,.12)],[.010,.001],accent,'tail',sides=5)
def rig(id,obj,B,kind,S):
 arm=bpy.data.armatures.new(id+'_skeleton');ao=bpy.data.objects.new(id+'_rig',arm);bpy.context.collection.objects.link(ao);bpy.context.view_layer.objects.active=ao;ao.select_set(True);bpy.ops.object.mode_set(mode='EDIT')
 def bone(n,h,t,p=None):
  b=arm.edit_bones.new(n);b.head=v(h)*S;b.tail=v(t)*S
  if p:b.parent=arm.edit_bones[p]
 bone('body',(0,0,.16),(.15,0,.19))
 bone('head',(.27,0,.17),(.44,0,.18),'body');bone('tail',(-.27,0,.16),(-.52,0,.15),'body')
 for s,side in [(-1,'L'),(1,'R')]:bone('wing_'+side,(.06,s*.06,.16),(-.10,s*.22,.12),'body')
 bpy.ops.object.mode_set(mode='OBJECT');ao.select_set(False)
 groups={b.name:obj.vertex_groups.new(name=b.name) for b in arm.bones}
 def sm(x):x=max(0,min(1,x));return x*x*(3-2*x)
 for i,vert in enumerate(obj.data.vertices):
  x,y,z=vert.co/S;w=B.w[i]
  if w=='tail':weights={'tail':1}
  elif w.startswith('wing_'):weights={w:1}
  elif w=='head':weights={'body':1}
  else:
   a=sm((-.15-x)/.22);weights={'tail':a,'body':1-a}
  for name,t in weights.items():
   if t>0:groups[name].add([i],t,'REPLACE')
 mod=obj.modifiers.new('Ecological articulation','ARMATURE');mod.object=ao;obj.parent=ao
 for f,t in [(1,0),(12,.17),(24,0)]:
  for name in ('tail','wing_L','wing_R'):
   pb=ao.pose.bones[name];pb.rotation_mode='XYZ'
   pb.rotation_euler=(0,t*.12,0) if name!='tail' else ((t,0,0) if kind in ('dolphin','orca','blue','hump','sperm') else (0,0,t))
   pb.keyframe_insert('rotation_euler',frame=f)
 ac=ao.animation_data.action;ac.name=id+'_swim_gesture';tr=ao.animation_data.nla_tracks.new();tr.name=ac.name;tr.strips.new(ac.name,1,ac);ao.animation_data.action=None;bpy.context.scene.frame_set(1)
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
  if kind in ('manta','stingray'):rayreal(b,kind,base,accent)
  else:swimming(b,kind,base,accent)
  ob=b.finish(id,name,tier);groups[id][tier]=ob
  if tier in ('R1','R2'):
   target=470 if tier=='R1' else 190
   if len(ob.data.polygons)>target:
    bpy.context.view_layer.objects.active=ob;mod=ob.modifiers.new('Mobile distance budget','DECIMATE');mod.ratio=target/len(ob.data.polygons);bpy.ops.object.modifier_apply(modifier=mod.name)
  if tier=='R0':rigs[id]=rig(id,ob,b,kind,S)
 rows.append({'id':id,'name':name,'kind':kind,'size_scale_m':S,'triangles':{t:len(o.data.polygons) for t,o in groups[id].items()},'bones':5,'clip':'Simple fin/wing/tail articulation only, no full locomotion or gameplay'})
for id,name,kind,S,_,_ in specs:
 for aid,g in groups.items():
  for tier,o in g.items():o.hide_render=not(aid==id and tier=='R0')
 target=Vector((0,0,.14*S))
 loc=(1.3*S,-2.2*S,2.8*S) if kind in ('manta','stingray') else (1.3*S,-3.0*S,1.6*S)
 cam.location=loc;cam.rotation_euler=(target-cam.location).to_track_quat('-Z','Y').to_euler();cam.data.clip_start=max(.000001,S*.001);cam.data.clip_end=max(1,S*100);cam.data.ortho_scale=(2.1 if kind in ('manta','stingray') else 1.42)*S
 for lamp,loc,energy,size in [(key,(1*S,-2*S,3*S),95*S*S,1.8*S),(rim,(-1*S,1.5*S,2*S),75*S*S,1.5*S)]:
  lamp.location=loc;lamp.data.energy=energy;lamp.data.size=size;lamp.rotation_euler=(target-lamp.location).to_track_quat('-Z','Y').to_euler()
 scene.render.filepath=os.path.join(OUT,id+'_R0.png');bpy.ops.render.render(write_still=True)
 scene.render.resolution_x=128;scene.render.resolution_y=128;scene.render.filepath=os.path.join(OUT,id+'_icon.png');bpy.ops.render.render(write_still=True);scene.render.resolution_x=420;scene.render.resolution_y=420
for g in groups.values():
 for tier,o in g.items():o.hide_render=False;o.hide_set(tier!='R0')
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT,'Wildlife_Aquatic_037_001.blend'),compress=True)
bpy.ops.object.select_all(action='DESELECT')
for id,g in groups.items():
 for tier,o in g.items():
  if tier!='MASTER':o.hide_set(False);o.select_set(True)
 rigs[id].select_set(True)
l.new(tx.outputs['Color'],pbs.inputs['Base Color'])
bpy.ops.export_scene.gltf(filepath=os.path.join(OUT,'Wildlife_Aquatic_037_001.glb'),export_format='GLB',use_selection=True,export_extras=True,export_vertex_color='ACTIVE',export_animations=True,export_animation_mode='NLA_TRACKS')
json.dump({'primary_count':len(rows),'blender':bpy.app.version_string,'assets':rows},open(os.path.join(OUT,'manifest.json'),'w'),indent=2)
