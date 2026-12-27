import bpy,math,json,os,random
from mathutils import Vector
from math import sin,cos,pi,sqrt
from array import array
OUT=os.path.dirname(os.path.abspath(__file__))
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
specs=[
 ('FAU-000109','Seal — real adult wildlife visual','seal',1.65,(.32,.32,.29),(.58,.56,.48)),
 ('FAU-000111','Walrus — real adult wildlife visual','walrus',2.8,(.35,.26,.19),(.65,.54,.37)),
 ('FAU-000124','Manatee — real adult wildlife visual','manatee',2.9,(.38,.40,.36),(.56,.56,.49)),
 ('FAU-000125','Platypus — real adult wildlife visual','platypus',.46,(.32,.23,.14),(.49,.37,.23)),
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
def mammals(B,kind,col,accent):
 # Each adult has distinct profile proportions, forelimb geometry, muzzle and tail.
 spec={
 'seal':[(-.46,.19,.04,.04),(-.32,.20,.09,.10),(-.08,.25,.20,.18),(.17,.24,.17,.14),(.35,.26,.10,.095),(.45,.27,.06,.065)],
 'walrus':[(-.43,.19,.08,.10),(-.26,.24,.18,.20),(-.04,.29,.24,.23),(.22,.30,.20,.18),(.38,.33,.16,.14),(.48,.31,.12,.12)],
 'manatee':[(-.45,.19,.05,.065),(-.29,.24,.14,.15),(-.06,.27,.23,.22),(.20,.26,.20,.19),(.36,.25,.13,.12),(.46,.23,.10,.088)],
 'platypus':[(-.33,.13,.06,.07),(-.20,.16,.11,.13),(-.02,.18,.16,.15),(.19,.185,.13,.11),(.35,.17,.07,.07)]
 }[kind]
 def pal(p):
  x,y,z=p
  if kind=='seal' and z>.18 and sin(x*67+10*y)*cos(53*z)> .40:return mix(col,accent,.34)
  return mix(col,accent,.26 if z<.19 else .09+.09*sin(39*x+12*z)**2)
 profile(B,spec,col,pal)
 if kind=='platypus':
  # Flat laminate bill, distinct from a bird's narrow beak.
  B.ell((.34,0,.18),(.12,.105,.074),col,'head')
  B.sweep([(.38,0,.15),(.49,0,.144),(.59,0,.141)],[ (.045,.085),(.040,.110),(.020,.09)],(.25,.25,.21),'head',sides=10 if B.lev>=2 else 6)
  B.membrane([(-.28,-.07,.16),(-.46,-.16,.13),(-.64,-.12,.09),(-.65,.12,.09),(-.46,.16,.13),(-.28,.07,.16)],accent,'tail')
 elif kind=='manatee':
  B.ell((.45,0,.22),(.095,.11,.087),col,'head')
  B.membrane([(-.40,-.035,.18),(-.53,-.16,.17),(-.67,-.20,.15),(-.72,0,.13),(-.67,.20,.15),(-.53,.16,.17),(-.40,.035,.18)],col,'tail')
 else:
  B.ell((.45,0,.28 if kind=='seal' else .32),(.095,.09,.080) if kind=='seal' else (.13,.145,.12),col,'head')
  for s,side in ((-1,'L'),(1,'R')):
   B.membrane([(-.39,s*.035,.18),(-.52,s*.075,.15),(-.64,s*.18,.11),(-.67,s*.075,.10),(-.53,0,.14)],col,'tail')
 for s,side in ((-1,'L'),(1,'R')):
  if kind=='manatee':
   B.membrane([(.22,s*.12,.21),(.16,s*.23,.12),(-.01,s*.31,.085),(-.05,s*.18,.15)],col,'wing_'+side)
  elif kind=='platypus':
   for j,x in enumerate((.12,-.24)):
    B.sweep([(x,s*.10,.14),(x-.05,s*.22,.075),(x+.02,s*.26,.036)],[.038,.029,.019],col,'wing_'+side,sides=6)
    B.membrane([(x+.01,s*.24,.036),(x+.13,s*.23,.025),(x+.11,s*.34,.02),(x-.01,s*.29,.026)],accent,'wing_'+side)
  else:B.membrane([(.20,s*.11,.18),(.08,s*.22,.085),(-.18,s*.30,.035),(-.10,s*.14,.11)],accent,'wing_'+side)
  if kind=='walrus':
   B.ell((.49,s*.075,.29),(.105,.078,.071),accent,'head',detail=-2)
   B.sweep([(.49,s*.073,.27),(.53,s*.085,.16),(.51,s*.09,.055),(.47,s*.095,.012)],[.038,.031,.019,.004],(.79,.73,.56),'head',sides=8 if B.lev>=2 else 5)
   if B.lev>=2:
    for j in range(4):B.sweep([(.53,s*(.07+.016*j),.30),(.62,s*(.11+.016*j),.28+.012*j)],[.003,.0006],(.62,.52,.35),'head',sides=4)
  if B.lev>=1:
   ex=.38 if kind=='platypus' else .45;ey=.07 if kind=='platypus' else .10 if kind=='manatee' else .10 if kind=='seal' else .14
   B.ell((ex,s*ey,.20 if kind=='platypus' else .27 if kind=='manatee' else .315 if kind=='seal' else .36),(.015,.008,.015),(.013,.011,.009),'head',detail=-5)
 if kind=='seal':B.ell((.515,0,.267),(.030,.035,.023),(.12,.115,.10),'head',detail=-3)
 if kind=='manatee':B.ell((.52,0,.18),(.065,.092,.056),col,'head',detail=-2)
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
  vg=obj.vertex_groups.new(name=b.name);ix=[i for i,w in enumerate(B.w) if (('body' if kind=='fish' else w)==b.name)]
  if ix:vg.add(ix,1,'REPLACE')
 mod=obj.modifiers.new('Ecological articulation','ARMATURE');mod.object=ao;obj.parent=ao
 for f,t in [(1,0),(12,.32),(24,0)]:
  for name in (('body',) if kind=='fish' else ('wing_L','wing_R','tail')):
   pb=ao.pose.bones[name];pb.rotation_mode='XYZ';pb.rotation_euler=(0,0,t*.2) if name=='body' else (t*.30*(1 if name!='wing_R' else -1),0,0) if name!='tail' else (0,0,t*.20)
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
  mammals(b,kind,base,accent)
  ob=b.finish(id,name,tier);groups[id][tier]=ob
  if tier in ('R1','R2'):
   target=470 if tier=='R1' else 192
   if len(ob.data.polygons)>target:
    bpy.context.view_layer.objects.active=ob;mod=ob.modifiers.new('Mobile distance budget','DECIMATE');mod.ratio=target/len(ob.data.polygons);bpy.ops.object.modifier_apply(modifier=mod.name)
  if tier=='R0':rigs[id]=rig(id,ob,b,kind,S)
 rows.append({'id':id,'name':name,'kind':kind,'size_scale_m':S,'triangles':{t:len(o.data.polygons) for t,o in groups[id].items()},'bones':5,'clip':'Simple fin/wing/tail articulation only, no full locomotion or gameplay'})
for id,name,kind,S,_,_ in specs:
 for aid,g in groups.items():
  for tier,o in g.items():o.hide_render=not(aid==id and tier=='R0')
 target=Vector((0,0,.14*S))
 loc=(1.8*S,-2.6*S,2.7*S) if kind in ('ray','crab','moth','butterfly') else (1.8*S,-3.0*S,1.8*S)
 cam.location=loc;cam.rotation_euler=(target-cam.location).to_track_quat('-Z','Y').to_euler();cam.data.clip_start=max(.000001,S*.001);cam.data.clip_end=max(1,S*100);cam.data.ortho_scale=1.65*S
 for lamp,loc,energy,size in [(key,(1*S,-2*S,3*S),95*S*S,1.8*S),(rim,(-1*S,1.5*S,2*S),75*S*S,1.5*S)]:
  lamp.location=loc;lamp.data.energy=energy;lamp.data.size=size;lamp.rotation_euler=(target-lamp.location).to_track_quat('-Z','Y').to_euler()
 scene.render.filepath=os.path.join(OUT,id+'_R0.png');bpy.ops.render.render(write_still=True)
 scene.render.resolution_x=128;scene.render.resolution_y=128;scene.render.filepath=os.path.join(OUT,id+'_icon.png');bpy.ops.render.render(write_still=True);scene.render.resolution_x=420;scene.render.resolution_y=420
for g in groups.values():
 for tier,o in g.items():o.hide_render=False;o.hide_set(tier!='R0')
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT,'Wildlife_Aquatic_003.blend'),compress=True)
bpy.ops.object.select_all(action='DESELECT')
for id,g in groups.items():
 for tier,o in g.items():
  if tier!='MASTER':o.hide_set(False);o.select_set(True)
 rigs[id].select_set(True)
l.new(tx.outputs['Color'],pbs.inputs['Base Color'])
bpy.ops.export_scene.gltf(filepath=os.path.join(OUT,'Wildlife_Aquatic_003.glb'),export_format='GLB',use_selection=True,export_extras=True,export_vertex_color='ACTIVE',export_animations=True,export_animation_mode='NLA_TRACKS')
json.dump({'primary_count':len(rows),'blender':bpy.app.version_string,'assets':rows},open(os.path.join(OUT,'manifest.json'),'w'),indent=2)
