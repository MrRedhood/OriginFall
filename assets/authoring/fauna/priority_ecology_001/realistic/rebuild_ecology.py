import bpy,math,json,os,random
from mathutils import Vector,Quaternion
from math import sin,cos,pi,sqrt
from array import array
import numpy as np
OUT=os.path.dirname(os.path.abspath(__file__))
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
specs=[
 ('PAN-000028','Glimmerfin shoal','fish',.38,(.11,.27,.32),(.25,.66,.60)),
 ('PAN-000029','Reefglide ray','ray',.92,(.31,.26,.21),(.62,.51,.32)),
 ('PAN-000030','Tidehorn crustacean','crab',.42,(.38,.25,.15),(.59,.40,.20)),
 ('PAN-000031','Silkwing moth','moth',.19,(.48,.35,.23),(.71,.63,.43)),
 ('PAN-000032','Lanternback beetle','beetle',.12,(.14,.18,.10),(.53,.60,.16)),
 ('PAN-000033','Sparkspine salamander','salamander',.43,(.22,.26,.25),(.42,.57,.65)),
 ('PAN-000034','Pollinating butterfly primary animal model','butterfly',.11,(.22,.13,.055),(.73,.41,.09)),
]
def natural_material(name,N):
 mat=bpy.data.materials.new(name);mat.use_nodes=True;nd=mat.node_tree.nodes;lk=mat.node_tree.links;bs=nd.get('Principled BSDF');bs.inputs['Roughness'].default_value=.76;bs.inputs['Specular IOR Level'].default_value=.25
 U,V=np.meshgrid(np.arange(N)/N,np.arange(N)/N)
 sc=(np.sin(U*2*pi*83+2.2*np.sin(V*2*pi*31))*.038+np.cos(U*2*pi*59-V*2*pi*63)*.026+.026*np.sin(U*2*pi*39+V*2*pi*88))
 coarse=.075*np.sin(U*2*pi*13+2*np.sin(V*2*pi*7))*np.cos(V*2*pi*11+np.sin(U*2*pi*7))
 C=np.clip(.86+sc+coarse,.48,1)
 A=np.ones((N,N,4),np.float32);A[:,:,:3]=C[:,:,None]
 gy,gx=np.gradient(sc);nv=np.stack((-gx*5,-gy*5,np.ones_like(gx)),axis=-1);nv/=np.linalg.norm(nv,axis=-1,keepdims=True);Nrm=np.ones_like(A);Nrm[:,:,:3]=nv*.5+.5
 def img(n,d,c):
  o=bpy.data.images.new(n,width=N,height=N,alpha=True);o.colorspace_settings.name=c;o.pixels.foreach_set(d.ravel());o.pack();return o
 tex=nd.new('ShaderNodeTexImage');tex.image=img(name+' albedo',A,'sRGB');vc=nd.new('ShaderNodeVertexColor');vc.layer_name='Tint';mix=nd.new('ShaderNodeMixRGB');mix.blend_type='MULTIPLY';mix.inputs[0].default_value=1;lk.new(tex.outputs['Color'],mix.inputs[1]);lk.new(vc.outputs['Color'],mix.inputs[2]);lk.new(mix.outputs['Color'],bs.inputs['Base Color'])
 norm=nd.new('ShaderNodeTexImage');norm.image=img(name+' normal',Nrm,'Non-Color');nm=nd.new('ShaderNodeNormalMap');nm.inputs['Strength'].default_value=.55;lk.new(norm.outputs['Color'],nm.inputs['Color']);lk.new(nm.outputs['Normal'],bs.inputs['Normal']);return mat
mat=natural_material('Natural fictional wetland mobile atlas',1024)
hqmat=natural_material('Natural fictional ecology close atlas',2048)
def translucent(mat,tier):
 m=mat.copy();m.name='Natural insect transparent wing '+tier;m.surface_render_method='BLENDED';bs=m.node_tree.nodes.get('Principled BSDF');bs.inputs['Alpha'].default_value=.38;bs.inputs['Roughness'].default_value=.33;return m
wing_mobile=translucent(mat,'mobile');wing_hq=translucent(hqmat,'HQ')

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
  # interpolate anatomical cross section landmarks into continuous smooth
  # profiles while retaining exact limb/joint endpoints.
  if len(pts)>2 and self.lev>=1:
   P=[v(p) for p in pts];R=[(float(r),float(r)*flatten) if isinstance(r,(int,float)) else tuple(r) for r in radii];pp=[];rr=[];steps=[1,2,3,5][self.lev]
   for j in range(len(P)-1):
    a,b=P[j],P[j+1];pre=P[max(0,j-1)];post=P[min(len(P)-1,j+2)]
    for k in range(steps):
     t=k/steps;pp.append(.5*((2*a)+(-pre+b)*t+(2*pre-5*a+4*b-post)*t*t+(-pre+3*a-3*b+post)*t*t*t));rr.append(tuple((1-t)*R[j][l]+t*R[j+1][l] for l in range(2)))
   pp.append(P[-1]);rr.append(R[-1]);pts=pp;radii=rr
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
  thin= CURRENT_ID in ('PAN-000031','PAN-000034','PAN-000060') and ('wing_' in bone or 'hindwing_' in bone)
  for side in (1,-1):
   inner=[]
   rings=2 if self.lev>=2 else 1
   for r in range(rings):
    fac=.48 if rings==1 else .75 if r==0 else .35
    for q in boundary:inner.append(c+(q-c)*fac+normal*(side*(.0025 if thin else .024)*(1-fac)))
   offset=len(verts);verts+=inner;mid=len(verts);verts.append(c+normal*(side*(.0032 if thin else .032)))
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
CENTERS=[(0,0,.16),(-.29,.25,.30),(.33,-.23,.20),(.13,.42,.12),(-.41,-.37,.38)]
BEE_CENTERS=[(0,0,.15),(-.32,.24,.37),(.32,-.30,.25)]
def fish(B,base,accent,river):
 count=5 if B.lev==3 else 3 if B.lev==2 else 2 if B.lev==1 else 1
 for j,(x,y,z) in enumerate(CENTERS[:count]):
  length=(.67 if river else .56)*(1-(.10 if not river else .13)*j);x0=x-length*.5;x1=x+length*.5;role=f'fish_{j}_body';tailrole=f'fish_{j}_tail'
  def pp(p):
   xx,yy,zz=p;t=(xx-x0)/length
   if river:return mix(base,accent,.73 if zz<z-.018 else .24+.14*sin(35*t+23*zz)**2)
   return mix(base,accent,.55 if abs(zz-z)<.014 and .19<t<.84 else .22 if zz>z+.025 and sin(t*34)>.4 else .12 if zz<z else .02)
  rv=[.011,.042,.073,.065,.033,.009] if river else [.012,.054,.083,.075,.035,.009]
  B.sweep([(x0,y,z),(x0+.13*length,y,z),(x0+.37*length,y,z+.007),(x0+.60*length,y,z+.006),(x0+.85*length,y,z-.005),(x1,y,z-.004)],rv,base,role,flatten=.58,palette=pp)
  tail=x0-(.17 if river else .13)
  B.membrane([(x0,y,z),(tail,y,z+.080),(tail+.055,y,z),(tail-.009,y,z-.074)],accent,tailrole)
  B.membrane([(x0+.25*length,y,z+.04),(x0+.37*length,y,z+.115),(x0+.56*length,y,z+.060)],base,role)
  for sg in (-1,1):
   B.membrane([(x0+.64*length,y+sg*.030,z),(x0+.40*length,y+sg*.10,z-.035),(x0+.52*length,y+sg*.088,z-.052)],accent,role)
   if B.lev>=1:B.ell((x0+.84*length,y+sg*.033,z+.012),(.008,.004,.008),(.010,.012,.014),role,detail=-5)
   if B.lev>=2:B.sweep([(x0+.73*length,y+sg*.035,z+.017),(x0+.69*length,y+sg*.037,z-.005),(x0+.73*length,y+sg*.032,z-.029)],[.0020,.0015,.0010],mix(base,(.035,.039,.036),.75),role,sides=4)
def ray(B,base,accent):
 # Continuous anatomically cambered disc, not disconnected fins on ellipsoid.
 outline=[(.40,0,.14),(.32,.25,.14),(.09,.46,.10),(-.19,.67,.055),(-.28,.46,.052),(-.35,.16,.10),(-.36,0,.12),(-.35,-.16,.10),(-.28,-.46,.052),(-.19,-.67,.055),(.09,-.46,.10),(.32,-.25,.14)]
 def pal(p):
  return mix(base,accent,.15+.30*max(0,sin(19*p[0]+8*p[1])*cos(24*p[1]))) if p[2]>.10 else mix(base,accent,.56)
 # Shared blade with smoothly weighted body-to-pectoral tips in skin stage.
 B.membrane(outline,base,'disc',pal,center=(.02,0,.14))
 for sg in (-1,1):
  if B.lev>=1:
   B.ell((.235,sg*.101,.156),(.027,.022,.014),accent,'head',detail=-4)
   B.ell((.24,sg*.105,.166),(.011,.009,.007),(.010,.012,.010),'head',detail=-5)
   if B.lev>=2:
    for j in range(4):B.sweep([(.04-j*.032,sg*.07,.065),(.035-j*.032,sg*.125,.058)],[.004,.0025],mix(base,(.09,.07,.05),.7),'body',sides=4)
 B.sweep([(-.31,0,.11),(-.44,0,.095),(-.64,.049,.075),(-.84,.090,.10)],[.036,.025,.015,.003],accent,'tail',flatten=.60)
def crab(B,base,accent):
 # Segmented exoskeleton, eight articulated walks and separate pincers.
 B.ell((0,0,.18),(.29,.32,.086),base,palette=lambda p:mix(base,accent,.32*sin(14*p[1])**2))
 if B.lev>=2:
  for i in range(4):
   B.ell((-.13+i*.08,0,.275),(.052,.20-.018*abs(i-1.5),.010),mix(base,accent,.34),detail=-4)
 for s,side in [(-1,'L'),(1,'R')]:
  
  if B.lev>0:B.ell((.13,s*.12,.25),(.042,.031,.020),accent,detail=-3 if B.lev==1 else 0)
  for i in range(4 if B.lev>=2 else 2 if B.lev==1 else 1):
   xx=.13-i*.11
   B.sweep([(xx,s*.21,.13),(xx-.04,s*.35,.11),(xx-.1,s*.45,.02)],[.039,.029,.010],base,f'leg_{side}_{i}',sides=4 if B.lev<2 else 6 if B.lev==2 else 12)
  B.sweep([(.12,s*.21,.18),(.26,s*.33,.18),(.43,s*.34,.16)] if B.lev>0 else [(.12,s*.21,.18),(.43,s*.34,.16)],[.06,.072,.047] if B.lev>0 else [.055,.047],accent,'wing_'+side,sides=8 if B.lev>=2 else 5)
  B.ell((.43,s*.34,.16),(.12,.081,.045),base,'wing_'+side,detail=-5 if B.lev<2 else -2)
  for a in ((-1,1) if B.lev>0 else [0]):
   B.sweep([(.45,s*.34+a*.035,.16),(.53,s*.34+a*.065,.16),(.62,s*.34+a*.032,.15)],[.044,.035,.006],accent,'wing_'+side,sides=6)
  
  if B.lev>0:B.sweep([(.16,s*.075,.28),(.22,s*.10,.34)],[.023,.018],accent,'head',sides=5)
  if B.lev>0:B.ell((.22,s*.10,.34),(.012,.011,.012),(.008,.008,.010),'head',detail=-5)
def insect(B,kind,base,accent):
 flying=kind in ('moth','butterfly')
 B.sweep([(-.28,0,.15),(-.17,0,.16),(.02,0,.18),(.18,0,.20),(.26,0,.20)],[.03,.08,.073,.055,.028],base,'body',flatten=.80)
 
 if B.lev>0:B.ell((.23,0,.20),(.060,.065,.055),base,'head',detail=-3)
 for ss,side in [(-1,'L'),(1,'R')]:
  
  if B.lev>0:B.ell((.27,ss*.060,.22),(.016,.008,.016),(.012,.012,.008),'head',detail=-4)
  if B.lev>=1:
   B.sweep([(.28,ss*.035,.23),(.39,ss*.12,.30),(.44,ss*.19,.34)],[.010,.007,.004],accent,'head',sides=5)
  for i in range(3 if B.lev>=2 else 2 if B.lev==1 else 0):
   xx=.13-i*.115
   B.sweep([(xx,ss*.06,.13),(xx-.025,ss*.18,.10),(xx-.06,ss*.26,.025)],[.014,.010,.004],base,f'leg_{side}_{i}',sides=5)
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
   B.membrane(fore,accent,'wing_'+side,pal);B.membrane(hind,accent,'hindwing_'+side,pal)
   if B.lev>=2:
    for j,p in enumerate(fore[1:-1]):
     B.sweep([fore[0],((p[0]+fore[0][0])*.50,(p[1]+fore[0][1])*.5,(p[2]+fore[0][2])*.5+.013),p],[.006,.004,.002],base,f'leg_{side}_{i}',sides=5)
  else:
   # Separate elytra with a central seam, shield thorax and patterned luminescent patches.
   B.ell((-.11,ss*.075,.19),(.22,.095,.087),base,'wing_'+side,palette=lambda p:mix(base,accent,.78 if -.22<p[0]<-.04 and abs(p[1])>.085 else .12))
def salam(B,base,accent):
 B.sweep([(-.31,0,.13),(-.12,0,.16),(.08,0,.17),(.24,0,.18),(.36,0,.17)],[.055,.09,.115,.10,.06],base,flatten=.83)
 
 if B.lev>0:B.ell((.31,0,.18),(.126,.082,.054),base,'head')
 B.sweep([(-.31,0,.13),(-.46,.02,.13),(-.64,.08,.11),(-.78,.11,.085)],[.055,.046,.027,.004],base,'tail',flatten=.68)
 for s,side in [(-1,'L'),(1,'R')]:
  for i,xx in enumerate([.14,-.18] if B.lev>0 else [.13]):
   B.sweep([(xx,s*.075,.13),(xx-.08,s*.18,.07),(xx+.02,s*.25,.025)],[.040,.027,.014],base,f'leg_{side}_{i}',sides=6)
   if B.lev>=2:
    for t in [-1,0,1]:B.sweep([(xx+.02,s*.25,.025),(xx+.10+t*.025,s*.28+.02*abs(t),.018)],[.010,.002],accent,f'leg_{side}_{i}',sides=4)
  
  if B.lev>0:B.ell((.34,s*.082,.215),(.010,.007,.009),(.013,.014,.012),'head',detail=-4)
  if B.lev>=1:
   for i in range(3 if B.lev==1 else 6):
    x=-.22+.43*i/(2 if B.lev==1 else 5)
    B.ell((x,s*.075,.23),(.025,.013,.009),accent,'body',detail=-4)

def bee(B,base,accent):
 count=3 if B.lev==3 else 2 if B.lev==2 else 1
 for j,(x,y,z) in enumerate(BEE_CENTERS[:count]):
  S0=1-.16*j;role=f'bee_{j}_body'
  def p(a,b,c):return (x+a*S0,y+b*S0,z+c*S0)
  def pal(q):return mix((.083,.057,.027),accent,.10 if sin((q[0]-x)/S0*54)>.25 else .84)
  B.ell(p(-.175,0,0),(.158*S0,.078*S0,.080*S0),accent,role,detail=-2,palette=pal)
  B.ell(p(.010,0,.025),(.085*S0,.073*S0,.065*S0),base,role,detail=-3)
  if B.lev>0:B.ell(p(.112,0,.035),(.051*S0,.061*S0,.050*S0),(.10,.065,.025),role,detail=-4)
  for sg,side in ((-1,'L'),(1,'R')):
   wr=f'bee_{j}_wing_{side}'
   if B.lev>=2:
    B.ell(p(.143,sg*.043,.046),(.016*S0,.011*S0,.016*S0),(.016,.013,.009),role,detail=-4)
    B.sweep([p(.147,sg*.029,.066),p(.194,sg*.062,.105),p(.221,sg*.080,.125)],[.006*S0,.003*S0,.001*S0],(.10,.07,.025),role,sides=4)
    for k in range(3):B.sweep([p(.06-k*.06,sg*.05,-.02),p(.025-k*.06,sg*.10,-.048),p(.06-k*.06,sg*.15,-.075)],[.008*S0,.005*S0,.002*S0],(.13,.09,.034),role,sides=4)
   B.membrane([p(.045,sg*.04,.073),p(.17,sg*.2,.10),p(.05,sg*.33,.11),p(-.10,sg*.23,.09),p(-.035,sg*.065,.067)],(.59,.57,.48),wr)
   if B.lev>0:B.membrane([p(-.02,sg*.045,.065),p(-.10,sg*.19,.08),p(-.18,sg*.25,.075),p(-.16,sg*.10,.068)],(.54,.52,.46),wr)

def sm(x):x=max(0,min(1,x));return x*x*(3-2*x)
def pts(kind,sg,j):
 if kind=='crab':
  x=.13-j*.11;return [(x,sg*.21,.13),(x-.04,sg*.35,.11),(x-.1,sg*.45,.02)]
 if kind=='salamander':
  x=.14 if j==0 else -.18;return [(x,sg*.075,.13),(x-.08,sg*.18,.07),(x+.02,sg*.25,.025)]
 x=.13-j*.115;return [(x,sg*.06,.13),(x-.025,sg*.18,.10),(x-.06,sg*.26,.025)]
def skin(ob,B,r,kind,S):
 groups={b.name:ob.vertex_groups.new(name=b.name) for b in r.data.bones}
 for i,role in enumerate(B.w):
  q=ob.data.vertices[i].co/S;W={role:1}
  if role=='disc':
   amount=sm((abs(q.y)-.10)/.43);W={'body':1-amount,'wing_'+('L' if q.y<0 else 'R'):amount}
  if role.startswith('leg_'):
   _,side,j=role.split('_');j=int(j);P=[v(p) for p in pts(kind,-1 if side=='L' else 1,j)]
   d=[]
   for k in range(2):
    A,C=P[k:k+2];vv=C-A;t=max(0,min(1,(q-A).dot(vv)/vv.length_squared));d.append((q-(A+vv*t)).length)
   k=0 if d[0]<d[1] else 1;lo=1/(1+math.exp(max(-30,min(30,(d[1]-d[0])/.025))))
   amp=sm((abs(q.y)-abs(P[0].y)+.014)/.08)
   W={'body':1-amp,role+'_upper':amp*(1-lo),role+'_lower':amp*lo}
  if role.startswith('fish_') and role.endswith('_tail'):
   j=int(role.split('_')[1]);length=(.67 if CURRENT_ID=='PAN-000059' else .56)*(1-(.13 if CURRENT_ID=='PAN-000059' else .10)*j);x0=CENTERS[j][0]-length*.5
   amp=sm((x0-q.x+.009)/.065);W={f'fish_{j}_body':1-amp,role:amp}
  W={k:t for k,t in W.items() if t>1e-6 and k in groups};tot=sum(W.values());assert tot>0,(CURRENT_ID,role)
  for k,t in W.items():groups[k].add([i],t/tot,'REPLACE')
 mod=ob.modifiers.new('Canonical ecological skin','ARMATURE');mod.object=r;ob.parent=r
def rig(aid,ob,B,kind,S):
 arm=bpy.data.armatures.new(aid+'_skeleton');r=bpy.data.objects.new(aid+'_rig',arm);bpy.context.collection.objects.link(r);bpy.context.view_layer.objects.active=r;r.select_set(True);bpy.ops.object.mode_set(mode='EDIT')
 def bone(n,h,t,p=None):
  b=arm.edit_bones.new(n);b.head=v(h)*S;b.tail=v(t)*S
  if p:b.parent=arm.edit_bones[p]
 bone('body',(0,0,.10),(.15,0,.15));bone('head',(.15,0,.15),(.32,0,.18),'body');bone('tail',(-.15,0,.13),(-.48,0,.1),'body')
 for sg,side in ((-1,'L'),(1,'R')):bone('wing_'+side,(0,sg*.05,.15),(0,sg*.25,.18),'body')
 if kind=='fish':
  for j,(x,y,z) in enumerate(CENTERS):
   L=(.67 if aid=='PAN-000059' else .56)*(1-(.13 if aid=='PAN-000059' else .10)*j)
   bone(f'fish_{j}_body',(x,y,z),(x+.18*L,y,z),'body')
   bone(f'fish_{j}_tail',(x-L*.48,y,z),(x-L*.48-.12,y,z),f'fish_{j}_body')
 elif kind=='bee':
  for j,(x,y,z) in enumerate(BEE_CENTERS):
   scale=1-.16*j;bone(f'bee_{j}_body',(x,y,z),(x+.14*scale,y,z), 'body')
   for sg,side in ((-1,'L'),(1,'R')):bone(f'bee_{j}_wing_{side}',(x+.02*scale,y+sg*.035*scale,z+.07*scale),(x,y+sg*.30*scale,z+.11*scale),f'bee_{j}_body')
 elif kind in ('moth','butterfly'):
  for sg,side in ((-1,'L'),(1,'R')):bone('hindwing_'+side,(-.13,sg*.06,.16),(-.25,sg*.39,.22),'body')
 if kind in ('moth','butterfly','beetle','crab','salamander'):
  for sg,side in ((-1,'L'),(1,'R')):
   for j in range(4 if kind=='crab' else 2 if kind=='salamander' else 3):
    P=pts(kind,sg,j);k=f'leg_{side}_{j}';bone(k+'_upper',P[0],P[1],'body');bone(k+'_lower',P[1],P[2],k+'_upper')
 bpy.ops.object.mode_set(mode='OBJECT');r.select_set(False)
 for b in r.pose.bones:b.rotation_mode='XYZ'
 skin(ob,B,r,kind,S)
 # historical native group/wing behavior retained with exact existing clip.
 for f,t in [(1,0),(12,.32),(24,0)]:
  for name in (('body',) if kind in ('fish','bee') else ('wing_L','wing_R','tail')):
   b=r.pose.bones[name];b.rotation_euler=(0,0,t*.2) if name=='body' else (t*(1 if name!='wing_R' else -1),0,0) if name!='tail' else (0,0,t*.5);b.keyframe_insert('rotation_euler',frame=f)
 ac=r.animation_data.action;ac.name=aid+'_behavior';tr=r.animation_data.nla_tracks.new();tr.name=ac.name;tr.strips.new(ac.name,1,ac);tr.mute=True;r.animation_data.action=None
 actions={}
 if kind in ('fish','ray'):types=[('swim','swim',36),('flee','fast_swim',24)]
 elif kind in ('moth','butterfly','bee'):types=[('fly','flight',24),('flee','fast_flight',20)]
 elif kind=='salamander':types=[('walk','walk',48),('run','run',32)]
 else:types=[('walk','walk',48),('run','run',32)]
 def turn(name,axis,angle,f):
  b=r.pose.bones[name];A=b.bone.matrix_local.to_3x3().inverted()@Vector(axis);b.rotation_mode='XYZ';b.rotation_euler=Quaternion(A.normalized(),angle).to_euler('XYZ');b.keyframe_insert('rotation_euler',frame=f,group=name)
 for semantic,name,duration in types:
  clip=aid+'_natural_'+name;ac=bpy.data.actions.new(clip);r.animation_data.action=ac
  for f in range(1,duration+2,2):
   cyc=2*pi*(f-1)/duration;fast=1.35 if semantic in ('run','flee') else 1
   for b in r.pose.bones:b.rotation_euler=(0,0,0);b.location=(0,0,0)
   if kind=='fish':
    for j in range(len(CENTERS)):
     phase=cyc+j*.83
     turn(f'fish_{j}_body',(0,0,1),fast*.075*sin(phase),f);turn(f'fish_{j}_tail',(0,0,1),fast*.30*sin(phase+.50),f)
   elif kind=='ray':
    for sg,side in ((-1,'L'),(1,'R')):turn('wing_'+side,(1,0,0),sg*.24*fast*sin(cyc),f)
    turn('tail',(0,0,1),.12*fast*sin(cyc+.6),f)
   elif kind=='bee':
    for j in range(len(BEE_CENTERS)):
     turn(f'bee_{j}_body',(0,1,0),.07*sin(cyc+j*.7),f)
     for sg,side in ((-1,'L'),(1,'R')):turn(f'bee_{j}_wing_{side}',(1,0,0),sg*.48*fast*sin(cyc*3+j*.9),f)
   elif kind in ('moth','butterfly'):
    for sg,side in ((-1,'L'),(1,'R')):
     turn('wing_'+side,(1,0,0),sg*.35*fast*sin(cyc),f);turn('hindwing_'+side,(1,0,0),sg*.29*fast*sin(cyc+.55),f)
   else:
    n=4 if kind=='crab' else 2 if kind=='salamander' else 3
    for sg,side in ((-1,'L'),(1,'R')):
     for j in range(n):
      phase=cyc+pi*((j+(sg>0))%2);k=f'leg_{side}_{j}'
      # Alternating real walking hinges; crab's side-oriented limbs use
      # separate vertical and yaw axes, four pairs independent.
      turn(k+'_upper',(0,0,1),sg*.16*fast*cos(phase),f);turn(k+'_lower',(1,0,0),sg*.23*fast*max(0,sin(phase)),f)
    if kind=='salamander':turn('tail',(0,0,1),.13*sin(cyc+.7),f)
   # preserve exact actual gait cycle, no global teleport/scale
  tr=r.animation_data.nla_tracks.new();tr.name=clip;tr.strips.new(clip,1,ac);tr.mute=True;r.animation_data.action=None;actions[semantic]=clip
 if 'run'in actions:actions['flee']=actions['run']
 for b in r.pose.bones:b.rotation_euler=(0,0,0);b.location=(0,0,0)
 bpy.context.scene.frame_set(1);return r,actions
scene=bpy.context.scene;scene.render.engine='CYCLES';scene.cycles.samples=16;scene.cycles.use_denoising=False;scene.world.use_nodes=True;scene.world.node_tree.nodes.get('Background').inputs['Strength'].default_value=.75
scene.view_settings.view_transform='AgX';scene.render.resolution_x=420;scene.render.resolution_y=420;scene.render.resolution_percentage=100;scene.render.image_settings.file_format='PNG';scene.render.film_transparent=True
bpy.ops.object.light_add(type='AREA');key=bpy.context.object
bpy.ops.object.light_add(type='AREA');rim=bpy.context.object
bpy.ops.object.camera_add();cam=bpy.context.object;scene.camera=cam;cam.data.type='ORTHO'
from pathlib import Path
groups={};rigs={};rows=[];UPGRADES={}
def decimate(ob,target):
 if len(ob.data.polygons)<=target:return
 bpy.ops.object.select_all(action='DESELECT');ob.hide_set(False);ob.select_set(True);bpy.context.view_layer.objects.active=ob;mod=ob.modifiers.new('Measured Android triangle budget','DECIMATE');mod.ratio=target/len(ob.data.polygons)*.994;ob.modifiers.move(len(ob.modifiers)-1,0);bpy.ops.object.modifier_apply(modifier=mod.name)
 if ob.vertex_groups:
  for vtx in ob.data.vertices:
   w=sorted([(g.group,g.weight) for g in vtx.groups if g.weight>1e-6],key=lambda a:-a[1])[:4];tot=sum(a[1] for a in w);assert tot>0
   for g in list(vtx.groups):ob.vertex_groups[g.group].remove([vtx.index])
   for j,w0 in w:ob.vertex_groups[j].add([vtx.index],w0/tot,'REPLACE')
 ob.data.validate(verbose=False,clean_customdata=False);ob.data.update()
for id,name,kind,S,base,accent in specs:
 CURRENT_ID=id;groups[id]={}
 for level,tier in [(3,'MASTER'),(2,'R0'),(3,'HQ'),(1,'R1'),(0,'R2')]:
  b=B(S,level)
  if kind=='fish':fish(b,base,accent,CURRENT_ID=='PAN-000059')
  elif kind=='bee':bee(b,base,accent)
  elif kind=='ray':ray(b,base,accent)
  elif kind=='crab':crab(b,base,accent)
  elif kind=='salamander':salam(b,base,accent)
  else:insect(b,kind,base,accent)
  ob=b.finish(id,name,tier);groups[id][tier]=ob
  if tier in ('HQ','MASTER'):ob.data.materials[0]=hqmat
  if kind=='bee':
   ob.data.materials.append(wing_hq if tier in ('HQ','MASTER') else wing_mobile)
   for face in ob.data.polygons:
    if all('_wing_' in b.w[i] for i in face.vertices):face.material_index=1
  if tier=='R0':rigs[id],actions=rig(id,ob,b,kind,S);UPGRADES[id]={'added_bones':[x.name for x in rigs[id].data.bones if x.name not in ('body','head','tail','wing_L','wing_R')],'native_clips':sorted(set(actions.values())),'action_mapping':actions}
  if tier=='HQ':skin(ob,b,rigs[id],kind,S)
  if tier!='MASTER':decimate(ob,{'HQ':8500,'R0':1500,'R1':460,'R2':184}[tier])
  ob.data.calc_loop_triangles();print('WETLAND_LOD',id,tier,len(ob.data.loop_triangles),flush=True)
 rows.append({'id':id,'name':name,'kind':kind,'scale':S,'triangles':{t:len(o.data.loop_triangles) for t,o in groups[id].items()},'native_clips':[tr.name for tr in rigs[id].animation_data.nla_tracks]})
preview=Path(OUT)/'preview';preview.mkdir(exist_ok=True)
for id,name,kind,S,*_ in specs:
 target=Vector((0,0,.19*S));cam.location=(1.3*S,-2.5*S,2.05*S);cam.rotation_euler=(target-cam.location).to_track_quat('-Z','Y').to_euler();cam.data.ortho_scale=(1.7 if kind in ('fish','bee') else 1.65)*S
 for la,lo,en,sz in [(key,(2*S,-3*S,3.5*S),185*S*S,2.4*S),(rim,(-1.7*S,2*S,2.5*S),135*S*S,2*S)]:
  la.location=lo;la.data.energy=en;la.data.size=sz;la.rotation_euler=(target-la.location).to_track_quat('-Z','Y').to_euler()
 for tier in ('HQ','R0','R1'):
  for a,g in groups.items():
   for t,o in g.items():o.hide_render=not(a==id and t==tier)
  scene.render.filepath=str(preview/(id+'_'+tier+'.png'));bpy.ops.render.render(write_still=True)
for a,g in groups.items():
 for t,o in g.items():o.hide_render=t!='R0';o.hide_set(t!='R0')
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT,'Priority_Ecology_001.blend'),compress=True)
def export(tiers,file):
 bpy.ops.object.select_all(action='DESELECT')
 for id,g in groups.items():
  for t,o in g.items():
   if t in tiers:o.hide_set(False);o.select_set(True)
  rigs[id].select_set(True)
  for tr in rigs[id].animation_data.nla_tracks:tr.mute=False
 bpy.ops.export_scene.gltf(filepath=os.path.join(OUT,file),export_format='GLB',use_selection=True,export_extras=True,export_vertex_color='ACTIVE',export_animation_mode='NLA_TRACKS',export_animations=True)
export(('R0','R1','R2'),'Priority_Ecology_001.glb')
export(('HQ',),'Priority_Ecology_001_HQ.glb')
json.dump({'primary_count':len(rows),'blender':bpy.app.version_string,'assets':rows,'added_gait_joints_and_native_actions':UPGRADES},open(os.path.join(OUT,'manifest.json'),'w'),indent=2)
print('FICTIONAL_ECOLOGY_REALISTIC_COMPLETE',len(rows))
