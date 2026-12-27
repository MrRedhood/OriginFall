import bpy,math,json,os,random
from mathutils import Vector
from math import sin,cos,pi,sqrt
from array import array
OUT=os.path.dirname(os.path.abspath(__file__))
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
specs=[
 ('PAN-000043','Mossback terrapin','terrapin',.72,(.18,.27,.12),(.30,.42,.16)),
 ('PAN-000044','Barkshield tortoise','tortoise',.86,(.31,.22,.11),(.47,.33,.16)),
 ('PAN-000045','Sunsail lizard','sail',.58,(.40,.26,.12),(.72,.45,.12)),
 ('PAN-000046','Ironhide pangolin','pangolin',.84,(.37,.27,.14),(.54,.43,.27)),
 ('PAN-000047','Ashburrow mole','mole',.20,(.13,.115,.10),(.39,.26,.20)),
 ('PAN-000048','Echoowl','owl',.49,(.32,.26,.20),(.63,.56,.43)),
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
def shell(B,kind,base,accent):
 # Carapace follows anatomical relief; low aquatic terrapin and high domed woodland tortoise.
 rx=.47;ry=.33 if kind=='terrapin' else .37;h=.19 if kind=='terrapin' else .38;cz=.14 if kind=='terrapin' else .25
 n=[10,14,28,64][B.lev];rings=[4,6,10,24][B.lev]
 vs=[(0,0,cz+h)];fs=[]
 for j in range(1,rings+1):
  t=(pi*.5)*j/rings
  for i in range(n):
   p=2*pi*i/n;x=rx*sin(t)*cos(p);y=ry*sin(t)*sin(p)
   a=x/rx*(2.8 if kind=='terrapin' else 3.3)+.08*sin(y*12);b=y/ry*(2.3 if kind=='terrapin' else 2.8)+.13*sin(x*13)
   seam=max(math.exp(-((a-round(a))/.067)**2),math.exp(-((b-round(b))/.070)**2))
   z=cz+h*cos(t)-(.012 if kind=='terrapin' else .025)*seam*(sin(t)**.40)
   z+=.009*sin(5*p+6*t) if kind=='tortoise' else .004*sin(8*p+5*t);vs.append((x,y,z))
 for i in range(n):
  k=(i+1)%n;fs.append((0,1+i,1+k))
  for j in range(rings-1):
   a=1+j*n+i;b=1+j*n+k;fs.extend([(a,a+n,b+n),(a,b+n,b)])
 center=len(vs);vs.append((0,0,cz-.015))
 for i in range(n):fs.append((center,1+(rings-1)*n+(i+1)%n,1+(rings-1)*n+i))
 def pal(p):
  x,y,z=p;t=math.atan2(y/ry,x/rx);u=sqrt((x/rx)**2+(y/ry)**2);az=x/rx*(2.8 if kind=='terrapin' else 3.3)+.08*sin(y*12);rad=y/ry*(2.3 if kind=='terrapin' else 2.8)+.13*sin(x*13)
  edge=max(math.exp(-((az-round(az))/.11)**2),math.exp(-((rad-round(rad))/.10)**2))
  moss=max(0,sin(18*x+7*y)*sin(13*y+5*x));c=mix(base,accent,.26+.45*moss) if kind=='terrapin' else mix(base,accent,.32+.18*cos(rad*14))
  return mix(c,(.065,.065,.045),.65*edge)
 B.add(vs,fs,base,'body',pal)
 B.ell((0,0,cz-.026),(rx*.9,ry*.87,.075 if kind=='terrapin' else .11),mix(base,accent,.40),detail=-2)
 hz=cz-.01 if kind=='terrapin' else .22
 B.sweep([(.32,0,hz),(.45,0,hz+.01),(.59,0,hz+.02)],[.076,.065,.055],base,'head',sides=7 if B.lev<3 else 16,flatten=.83)
 B.ell((.61,0,hz+.035),(.095,.069,.063),base,'head',detail=-2)
 for s,side in [(-1,'L'),(1,'R')]:
  for xx in (.23,-.23):
   if kind=='terrapin':
    pts=[(xx,s*.23,cz-.04),(xx-.04,s*.36,.11),(xx-.08,s*.47,.07)]
    B.sweep(pts,[.082,.058,.046],base,'wing_'+side,sides=6 if B.lev<3 else 14,flatten=.68)
    if B.lev>=1:B.membrane([pts[-1],(xx-.16,s*.55,.05),(xx-.11,s*.59,.048),(xx-.04,s*.56,.056)],accent,'wing_'+side)
   else:
    pts=[(xx,s*.23,cz-.06),(xx+.03,s*.31,.13),(xx+.05,s*.33,.055)]
    B.sweep(pts,[.10,.085,.072],base,'wing_'+side,sides=6 if B.lev<3 else 14,flatten=.90)
    if B.lev>=2:
     for t in (-1,0,1):B.sweep([(xx+.05,s*.33+t*.034,.055),(xx+.11,s*.34+t*.037,.018)],[.013,.0025],(.49,.42,.28),'wing_'+side,sides=4)
  if B.lev>=1:B.ell((.64,s*.060,hz+.061),(.016,.008,.019),(.023,.018,.007),'head',detail=-4)
 B.sweep([(-.39,0,cz-.025),(-.51,0,cz-.06),(-.58,.018,.06)],[.045,.027,.004],base,'tail',sides=5 if B.lev<2 else 8)
def sail_lizard(B,base,accent):
 B.sweep([(-.32,0,.13),(-.17,0,.17),(.03,0,.19),(.22,0,.18),(.36,0,.17)],[.055,.096,.12,.10,.057],base,'body',flatten=.70,palette=lambda p:mix(base,accent,.38*sin(p[0]*39)**2))
 B.ell((.34,0,.18),(.16,.092,.071),base,'head',detail=-1)
 B.sweep([(.43,0,.17),(.53,0,.15)],[.055,.025],base,'head',sides=7,flatten=.66)
 B.sweep([(-.31,0,.13),(-.48,0,.12),(-.69,.05,.11),(-.93,.11,.08)],[.058,.044,.025,.004],base,'tail',flatten=.80)
 N=[3,4,7,13][B.lev];outline=[(-.29,0,.23)]
 for i in range(N+1):
  x=-.29+.65*i/N;hh=.25+.20*sin(pi*i/N);outline.append((x,0,hh))
 outline.append((.36,0,.23))
 B.membrane(outline,accent,'body',pattern=lambda p:mix(base,accent,.32+.46*sin(31*p[0])**2))
 if B.lev>=2:
  for i in range(1,N):
   x=-.29+.65*i/N;hh=.25+.20*sin(pi*i/N);B.sweep([(x,.006,.24),(x,.006,hh)],[.007,.003],mix(base,accent,.55),'body',sides=4)
 for s,side in [(-1,'L'),(1,'R')]:
  for xx in (.15,-.18):
   B.sweep([(xx,s*.075,.15),(xx-.08,s*.18,.075),(xx+.02,s*.29,.025)],[.041,.029,.015],base,'wing_'+side,sides=6 if B.lev<3 else 12)
   if B.lev>=2:
    for k in (-1,0,1):B.sweep([(xx+.02,s*.29,.025),(xx+.10+k*.023,s*.32+abs(k)*.02,.016)],[.011,.002],accent,'wing_'+side,sides=4)
  if B.lev>0:B.ell((.41,s*.080,.224),(.023,.011,.024),(.065,.033,.011),'head',detail=-4)
def pangolin(B,base,accent):
 # Curved body, fine tapered snout, thick armoured tail and distinct overlapping scales.
 B.sweep([(-.36,0,.17),(-.22,0,.28),(0,0,.32),(.22,0,.27),(.40,0,.19)],[.11,.19,.20,.15,.065],base,'body',flatten=.88)
 B.sweep([(.34,0,.21),(.44,0,.20),(.55,0,.14)],[.085,.060,.024],base,'head',sides=8 if B.lev<3 else 20,flatten=.75)
 B.sweep([(-.35,0,.18),(-.51,0,.15),(-.72,.04,.10),(-.89,.12,.055)],[.14,.10,.061,.008],base,'tail',flatten=.82)
 # Scales are real closed overlapping geometry at near and detailed source.
 nrows=[0,4,7,15][B.lev];ncols=[0,5,8,12][B.lev]
 for i in range(nrows):
  xx=.28-.65*i/max(1,nrows-1)
  def srf(x,a,off):
   rad=.20-.08*abs(x/.44);zc=.32-.13*abs(x/.44);return (x,(rad*.88+off)*sin(a),zc+(rad+off)*cos(a))
  for j in range(ncols):
   a=-1.28+2.56*j/max(1,ncols-1)+(.06 if i%2 else 0);da=.18 if B.lev<3 else .12
   # Each leaf overlaps its rear neighbour, hugging actual shell surface.
   pts=[srf(xx+.063,a-da,.004),srf(xx+.045,a-da*1.12,.009),srf(xx-.092,a,.013),srf(xx+.045,a+da*1.12,.009),srf(xx+.063,a+da,.004)]
   c=srf(xx+.005,a,.021);fs=[];verts=pts+[c,srf(xx+.005,a,.001)]
   for k in range(5):fs.extend([(k,(k+1)%5,5),((k+1)%5,k,6)])
   B.add(verts,fs,mix(base,accent,.44+.16*sin(i*2+j*3)),'body')
 if B.lev>=2:
  for i in range(4 if B.lev==2 else 10):
   x=-.46-.32*i/(3 if B.lev==2 else 9);rad=.10*(1-i/(5 if B.lev==2 else 12))
   for a in (-.6,0,.6):
    y=rad*sin(a);z=.11+rad*cos(a);pts=[(x+.04,y-.025,z),(x-.055,y,z+.015),(x+.04,y+.025,z), (x,y,z+.032)];B.add(pts,[(0,1,2),(0,3,1),(1,3,2),(2,3,0)],accent,'tail')
 for s,side in [(-1,'L'),(1,'R')]:
  for xx in (.19,-.24):
   B.sweep([(xx,s*.12,.21),(xx+.02,s*.18,.10),(xx+.06,s*.19,.045)],[.08,.052,.035],base,'wing_'+side,sides=6 if B.lev<3 else 12)
   if B.lev>=2:
    for k in (-1,0,1):B.sweep([(xx+.055,s*.19+k*.024,.045),(xx+.12,s*.19+k*.028,.018)],[.016,.003],(.58,.49,.33),'wing_'+side,sides=4)
  if B.lev>=1:B.ell((.45,s*.052,.20),(.017,.007,.015),(.015,.012,.008),'head',detail=-5)
def mole(B,base,accent):
 B.sweep([(-.32,0,.16),(-.18,0,.22),(.02,0,.22),(.22,0,.20),(.34,0,.17)],[.08,.15,.17,.13,.075],base,'body',flatten=.88)
 B.sweep([(.26,0,.18),(.38,0,.17),(.50,0,.14)],[.10,.075,.028],base,'head',flatten=.78)
 B.ell((.51,0,.14),(.036,.039,.032),accent,'head',detail=-2)
 for s,side in [(-1,'L'),(1,'R')]:
  B.sweep([(.12,s*.11,.17),(.20,s*.23,.09),(.31,s*.27,.043)],[.074,.065,.035],accent,'wing_'+side,sides=7 if B.lev<3 else 14)
  B.ell((.31,s*.27,.042),(.11,.085,.029),accent,'wing_'+side,detail=-2)
  if B.lev>=1:
   for k in range(4 if B.lev<3 else 5):
    yy=s*.27+(k-1.5)*.027;B.sweep([(.36,yy,.046),(.42,yy,.026)],[.016,.003],(.54,.45,.34),'wing_'+side,sides=4)
  B.sweep([(-.22,s*.12,.12),(-.27,s*.19,.045)],[.057,.035],accent,'wing_'+side,sides=6)
  if B.lev>=1:B.ell((.37,s*.067,.202),(.010,.006,.010),(.012,.010,.008),'head',detail=-4)
 B.sweep([(-.29,0,.14),(-.39,.015,.095),(-.46,.04,.065)],[.037,.022,.004],accent,'tail',sides=6)
def owl(B,base,accent):
 B.ell((0,0,.42),(.22,.27,.29),base,'body',detail=1,palette=lambda p:mix(base,accent,.25 if p[0]>.06 else .08))
 B.ell((.015,0,.75),(.20,.26,.22),base,'head',detail=1)
 for s,side in [(-1,'L'),(1,'R')]:
  B.ell((.154,s*.103,.77),(.035,.128,.132),mix(base,accent,.64),'head',detail=-2,palette=lambda p:mix(accent,base,.24*sin(math.atan2(p[2]-.77,p[1]-s*.112)*18)**2))
  B.ell((.181,s*.103,.775),(.022,.041,.046),(.095,.072,.042),'head',detail=-4)
  B.ell((.194,s*.103,.775),(.009,.029,.032),(.013,.013,.009),'head',detail=-5)
  B.ell((-.06,s*.22,.48),(.17,.090,.27),base,'wing_'+side,detail=-3,palette=lambda p:mix(base,accent,.42*max(0,sin(p[2]*43+5*p[0]))))
  if B.lev>=2:
   for j in range(3 if B.lev==2 else 8):
    z=.35+j*.051;pts=[(-.03,s*.290,z+.04),(-.13,s*.303,z+.02),(-.25,s*.27,z-.03),(-.12,s*.295,z-.025),(-.14,s*.312,z+.01)];B.add(pts,[(0,1,4),(1,2,4),(2,3,4),(3,0,4),(0,3,2),(0,2,1)],accent,'wing_'+side)
  B.sweep([(.05,s*.11,.19),(.10,s*.12,.06)],[.030,.022],(.47,.35,.21),'wing_'+side,sides=5)
  if B.lev>=1:
   for k in (-1,0,1):B.sweep([(.10,s*.12,.06),(.18,s*.12+k*.035,.016)],[.014,.003],(.28,.22,.16),'wing_'+side,sides=4)
  if B.lev>=2:B.sweep([(-.01,s*.18,.88),(-.08,s*.20,1.00)],[.035,.004],base,'head',sides=5)
 B.sweep([(.19,0,.67),(.27,0,.65),(.27,0,.58)],[.047,.033,.004],(.59,.45,.25),'head',sides=6)
 B.membrane([(-.15,-.10,.30),(-.35,-.15,.18),(-.38,.12,.18),(-.15,.10,.30)],base,'tail')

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
  for name in (('wing_L','wing_R','head','tail') if kind=='owl' else ('head','tail')):
   pb=ao.pose.bones[name];pb.rotation_mode='XYZ';pb.rotation_euler=(0,t*.18,0) if name=='head' else (t*.18*(1 if name!='wing_R' else -1),0,0) if name!='tail' else (0,0,t*.3)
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
  if kind in ('terrapin','tortoise'):shell(b,kind,base,accent)
  elif kind=='sail':sail_lizard(b,base,accent)
  elif kind=='pangolin':pangolin(b,base,accent)
  elif kind=='mole':mole(b,base,accent)
  else:owl(b,base,accent)
  ob=b.finish(id,name,tier);groups[id][tier]=ob
  if tier in ('R1','R2'):
   target=490 if tier=='R1' else 185;old=len(ob.data.polygons)
   if old>target:
    bpy.context.view_layer.objects.active=ob;mod=ob.modifiers.new('Measured far animal mesh budget','DECIMATE');mod.ratio=target/old*.995;bpy.ops.object.modifier_apply(modifier=mod.name)
  if tier=='R0':rigs[id]=rig(id,ob,b,kind,S)
 rows.append({'id':id,'name':name,'kind':kind,'size_scale_m':S,'triangles':{t:len(o.data.polygons) for t,o in groups[id].items()},'bones':5,'clip':'Simple fin/wing/tail articulation only, no full locomotion or gameplay'})
for id,name,kind,S,_,_ in specs:
 for aid,g in groups.items():
  for tier,o in g.items():o.hide_render=not(aid==id and tier=='R0')
 target=Vector((0,0,.52*S if kind=='owl' else .18*S))
 loc=(1.8*S,-2.6*S,2.7*S) if kind in ('terrapin','tortoise','pangolin') else (1.8*S,-3.0*S,1.8*S)
 cam.location=loc;cam.rotation_euler=(target-cam.location).to_track_quat('-Z','Y').to_euler();cam.data.ortho_scale=1.65*S if kind!='sail' else 1.85*S
 for lamp,loc,energy,size in [(key,(1*S,-2*S,3*S),95*S*S,1.8*S),(rim,(-1*S,1.5*S,2*S),75*S*S,1.5*S)]:
  lamp.location=loc;lamp.data.energy=energy;lamp.data.size=size;lamp.rotation_euler=(target-lamp.location).to_track_quat('-Z','Y').to_euler()
 scene.render.filepath=os.path.join(OUT,id+'_R0.png');bpy.ops.render.render(write_still=True)
 scene.render.resolution_x=128;scene.render.resolution_y=128;scene.render.filepath=os.path.join(OUT,id+'_icon.png');bpy.ops.render.render(write_still=True);scene.render.resolution_x=420;scene.render.resolution_y=420
for g in groups.values():
 for tier,o in g.items():o.hide_render=False;o.hide_set(tier!='R0')
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT,'Priority_Wetland_001.blend'),compress=True)
bpy.ops.object.select_all(action='DESELECT')
for id,g in groups.items():
 for tier,o in g.items():
  if tier!='MASTER':o.hide_set(False);o.select_set(True)
 rigs[id].select_set(True)
l.new(tx.outputs['Color'],pbs.inputs['Base Color'])
bpy.ops.export_scene.gltf(filepath=os.path.join(OUT,'Priority_Wetland_001.glb'),export_format='GLB',use_selection=True,export_extras=True,export_vertex_color='ACTIVE',export_animations=True,export_animation_mode='NLA_TRACKS')
json.dump({'primary_count':len(rows),'blender':bpy.app.version_string,'assets':rows},open(os.path.join(OUT,'manifest.json'),'w'),indent=2)
