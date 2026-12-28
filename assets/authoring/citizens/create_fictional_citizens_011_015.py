"""Original OriginFall Blender citizen revision: 011–015.
Close-inspection smooth surfaces, shared original PBR atlas, blended joints, static distant LOD.
Visual designs only, not biological canon. Preserve v1 visual identifiers and animation naming.
Blender 4.3+: blender -b -t 2 -P this.py -- /absolute/checkout/root
"""
import bpy, math, json, sys, hashlib, random
from pathlib import Path
from mathutils import Vector
from math import sin,cos,pi,exp,sqrt,atan2
ROOT=Path(sys.argv[sys.argv.index("--")+1])
SPEC={
11:('Frostbound',1.08,1.22,(.46,.34,.27),(.21,.29,.34),(.29,.23,.16),(.83,.79,.66)),
12:('Aerie',1.02,.91,(.55,.43,.34),(.26,.35,.31),(.35,.28,.17),(.77,.68,.47)),
13:('Noctari',.98,.94,(.35,.28,.35),(.19,.21,.29),(.16,.18,.25),(.48,.46,.36)),
14:('Verdant Mycari',1.00,1.04,(.38,.43,.30),(.30,.27,.19),(.38,.28,.19),(.61,.43,.27)),
15:('Astral Nomads',1.06,.96,(.48,.34,.26),(.27,.35,.39),(.21,.25,.28),(.67,.61,.45)),
}
def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
def shade(c,fac=1):return tuple(max(.014,min(.95,v*fac)) for v in c[:3])+(1.,)
def mix(a,b,t):return tuple(a[i]*(1-t)+b[i]*t for i in range(3))+(1,)
def blend(a,b,t):return {a:1-t,b:t} if a!=b else {a:1.}
def norm(v):return v.normalized() if v.length>1e-8 else Vector((1,0,0))
def pair(axis):
 u=Vector((1,0,0));u=u-axis*u.dot(axis)
 if u.length<.05:u=Vector((0,1,0))-axis*axis.y
 u=norm(u);return u,axis.cross(u)
class Model:
 def __init__(self):
  self.v=[];self.faces=[];self.colors=[];self.weights=[];self.uv=[]
 def vtx(self,p,c,g,uv=(.5,.5),surface=1):
  self.v.append(tuple(p));self.colors.append(tuple(c));self.weights.append({g:1.} if isinstance(g,str) else dict(g))
  # UV quadrants with 4-pixel padding: skin, textile, leather/insulation, natural feather/fungus
  tx=surface%2;ty=surface//2
  self.uv.append((tx*.5+.018+uv[0]*.464,ty*.5+.018+uv[1]*.464))
  return len(self.v)-1
 def f(self,*ids):self.faces.append(tuple(ids))
 def ell(self,center,radii,col,weight,n=14,m=8,surface=0,axis=None,detail=.025):
  cen=Vector(center);a=norm(Vector(axis or (0,0,1)));u,v=pair(a)
  bot=self.vtx(cen-a*radii[2],shade(col,.92),weight,(.5,0),surface)
  rows=[]
  for j in range(1,m):
   angle=-pi/2+pi*j/m;row=[]
   for i in range(n):
    h=2*pi*i/n;c=shade(col,1+detail*cos(h*3)+.035*sin(angle))
    row.append(self.vtx(cen+(u*radii[0]*cos(angle)*cos(h)+v*radii[1]*cos(angle)*sin(h)+a*radii[2]*sin(angle)),c,weight,(i/n,j/m),surface))
   rows.append(row)
  top=self.vtx(cen+a*radii[2],shade(col,1.04),weight,(.5,1),surface)
  for i in range(n):self.f(bot,rows[0][(i+1)%n],rows[0][i]);self.f(top,rows[-1][i],rows[-1][(i+1)%n])
  self.connect(rows,n)
 def connect(self,rows,n):
  for a,b in zip(rows,rows[1:]):
   for i in range(n):self.f(a[i],a[(i+1)%n],b[(i+1)%n],b[i])
 def sweep(self,rings,n=16,surface=1,axis_mode='z',cap=True):
  # ring tuple: position, elliptical radii, color, per-ring normalized weights.
  rows=[];centers=[Vector(x[0]) for x in rings]
  for j,(p,r,c,g) in enumerate(rings):
   a=Vector((0,0,1)) if axis_mode=='z' else norm(centers[min(j+1,len(centers)-1)]-centers[max(0,j-1)])
   u,v=pair(a);rr=r if isinstance(r,tuple) else (r,r);row=[]
   for i in range(n):
    t=2*pi*i/n
    # small asymmetrical textile creases and material gradient; continuous at joints
    fold=1+(.018*sin(5*t+j*.77)+.010*cos(3*t-j*.56) if surface in (1,2) else .006*sin(3*t))
    vv=Vector(p)+u*(rr[0]*cos(t)*fold)+v*(rr[1]*sin(t)*fold)
    cv=shade(c,1+.041*cos(t*4+j*.65)+.025*sin(t*7))
    row.append(self.vtx(vv,cv,g,(i/n,j/max(1,len(rings)-1)),surface))
   rows.append(row)
  self.connect(rows,n)
  if cap:
   self.f(*reversed(rows[0]));self.f(*rows[-1])
 def ribbon(self,centers,widths,color,weight,n=6,surface=1):
  # thin shaped exterior strip, normal approximately outward front -Y.
  self.sweep([(p,(r*.45,r),color,weight) for p,r in zip(centers,widths)],n,surface,'tangent')
 def feather(self,p,q,width,color,g):
  a=Vector(p);b=Vector(q);d=b-a;t=norm(d);normal=Vector((0,-1,0));r=norm(t.cross(normal))
  # curved feather shaft, asymmetric vane contour and overlapping layers. Four rings of paired barbs.
  rows=[]
  for j,along in enumerate((0,.19,.42,.66,.87,1.)):
   c=a+d*along+normal*(width*.12*sin(pi*along))
   w=width*(.16 if j==0 else .05 if j==5 else sin(pi*along)**.65)
   # continuous convex front and rounded edge; colored rachis and natural gradient 
   row=[]
   for k in range(6):
    th=2*pi*k/6;qq=c+r*(w*cos(th))+normal*(max(width*.035,width*.12*sin(pi*along))*sin(th))
    co=shade(color,(.75+.22*along)*(1.11 if k in (1,2) else .96))
    row.append(self.vtx(qq,co,g,(k/6,along),3))
   rows.append(row)
  self.connect(rows,6);self.f(*reversed(rows[0]));self.f(*rows[-1])
 def face(self,center,scale,width,skin,child,female,var,sp):
  # One contiguous facial surface. Chin, jawline, cheekbones, brow, forehead; molded nose and sockets.
  z0=center[2];h=scale;cx=center[0];cy=center[1];rows=[]
  # z offset, lateral width, depth, longitudinal placement; smoothly shaped forehead and jaw
  jaw=.86 if adult_female(child,female) else .98
  profile=[(-.090,.010,.018,-.010),(-.084,.024,.027,-.011),(-.069,.037*jaw,.041,-.004),(-.052,.049*jaw,.051,0),(-.032,.057,.056,0),(-.012,.064,.061,.002),(.006,.065,.063,.003),(.022,.063,.062,.004),(.038,.062,.061,.006),(.055,.060,.057,.006),(.073,.051,.049,.005),(.085,.036,.034,.004),(.093,.019,.019,.002)]
  n=32
  if child:profile=[(z*1.03,x*1.09,d*1.04,y) for z,x,d,y in profile]
  for j,(zz,xx,yy,dy) in enumerate(profile):
   row=[]
   for i in range(n):
    t=2*pi*i/n;x=xx*h*width*cos(t);y=(dy+yy*sin(t))*h;z=z0+zz*h
    front=max(0,-sin(t))**2
    if front>.01:
     # cheek geometry blends with central nose bridge. Eyes sit inside subtly recessed sockets.
     nx=x/h;uz=zz
     eye_dx=abs(abs(nx)-.030*width)
     eye=exp(-((eye_dx/.014)**2+((uz-.020)/.016)**2))
     nostril=exp(-((nx/.012)**2+((uz+.007)/.016)**2))
     bridge=exp(-((nx/.011)**2+((uz-.014)/.036)**2))
     cheek=exp(-((eye_dx/.021)**2+((uz+.018)/.026)**2))
     y+=front*h*(.006*eye-.022*nostril-.010*bridge-.006*cheek)
     # diffuse skin tone pattern integrated in flesh rather than floating details
     red=exp(-((eye_dx/.027)**2+((uz+.012)/.022)**2))*.14*front
     c=mix(shade(skin,1+.03*sin(i*.74+j*.52)),shade((skin[0]*1.08,skin[1]*.90,skin[2]*.91),1),red)
     if sp==13:
      mark=exp(-((abs(nx)-.047*width)/.009)**2)*exp(-((uz+.029)/.025)**2)*(.5+.5*sin(uz*340))*.26
      c=mix(c,shade(skin,.48),mark)
     if sp==14:
      speck=.07*(.5+.5*cos(i*2.7+j*3.1))*(.35+.65*front);c=mix(c,shade(skin,.70),speck)
    else:c=shade(skin,.91+.09*(sin(t)+1)/2)
    row.append(self.vtx((cx+x,cy+y,z),c,'head',(i/n,j/(len(profile)-1)),0))
   rows.append(row)
  self.connect(rows,n);self.f(*reversed(rows[0]));self.f(*rows[-1])
 def mesh(self,name,material):
  me=bpy.data.meshes.new(name);me.from_pydata(self.v,[],self.faces)
  assert not me.validate(verbose=True),f'invalid source {name}'
  me.update();me.materials.append(material)
  color=me.color_attributes.new(name='Appearance',type='BYTE_COLOR',domain='POINT')
  for i,c in enumerate(self.colors):color.data[i].color=c
  me.color_attributes.active_color=color
  uv=me.uv_layers.new(name="SurfaceAtlas")
  for i,loop in enumerate(me.loops):uv.data[i].uv=self.uv[loop.vertex_index]
  for poly in me.polygons:poly.use_smooth=True
  ob=bpy.data.objects.new(name,me);bpy.context.collection.objects.link(ob)
  return ob

def adult_female(child,female):return female and not child

def atlas(name,normal=False):
 # Deterministic generated original physically subtle packed 256² atlas. No external texture content.
 s=256;im=bpy.data.images.new(name,width=s,height=s,alpha=False);pixels=[];r=random.Random(21531)
 if normal:im.colorspace_settings.name='Non-Color'
 # texture generation deliberately bounded; four tile categories as in UV code
 for y in range(s):
  for x in range(s):
   k=(x>=s//2)+2*(y>=s//2);u=x%(s//2);v=y%(s//2)
   if k==0:
    gx=.08*sin(u*.83)*sin(v*1.27);gy=.07*cos(u*.72+v*.83);tone=.95+.021*sin(u*.66+v*.94)+.018*r.random()
   elif k==1:
    gx=.29*cos(u*2.094)*sin(v*2.094);gy=.29*sin(u*2.094)*cos(v*2.094);tone=.84+.085*sin(u*2.094)*sin(v*2.094)+.025*r.random()
   elif k==2:
    gx=.16*sin(u*.72+v*1.01);gy=.14*cos(v*.88-u*.45);tone=.87+.042*sin(u*.73+v*.94)+.05*r.random()
   else:
    gx=.13*cos(u*1.9+v*.75);gy=.15*sin(v*1.6+u*.5);tone=.89+.053*sin(u*1.95+v*.75)+.03*r.random()
   if normal:
    n=norm(Vector((-gx,-gy,1.0)));pixels.extend((.5+.5*n.x,.5+.5*n.y,.5+.5*n.z,1))
   else:pixels.extend((tone,tone,tone,1))
 im.pixels.foreach_set(pixels);im.update()
 im.pack();assert im.packed_file, f'Image must be packed: {name}';return im

def material():
 mat=bpy.data.materials.new('CitizenSharedVertexPalette');mat.use_nodes=True
 nt=mat.node_tree;bs=nt.nodes.get('Principled BSDF');bs.inputs['Roughness'].default_value=.82
 vc=nt.nodes.new('ShaderNodeVertexColor');vc.layer_name='Appearance'
 tex=nt.nodes.new('ShaderNodeTexImage');tex.image=atlas('CitizenOriginalSurfaceAtlas')
 mul=nt.nodes.new('ShaderNodeMixRGB');mul.blend_type='MULTIPLY';mul.inputs[0].default_value=1
 nt.links.new(tex.outputs['Color'],mul.inputs[1]);nt.links.new(vc.outputs['Color'],mul.inputs[2]);nt.links.new(mul.outputs[0],bs.inputs['Base Color'])
 normal=nt.nodes.new('ShaderNodeTexImage');normal.image=atlas('CitizenOriginalMicroNormal',True);nm=nt.nodes.new('ShaderNodeNormalMap');nm.inputs['Strength'].default_value=.22
 nt.links.new(normal.outputs['Color'],nm.inputs['Color']);nt.links.new(nm.outputs[0],bs.inputs['Normal'])
 return mat
def body(sp,stage,sex,var,mat,id):
 name,ratio,frame,skin0,cloth0,boot0,accent0=SPEC[sp];child=stage=='child';female=sex=='female';af=adult_female(child,female)
 scale=1.73*ratio*(.965 if af else 1)*(1.035 if var==2 else .985)
 if child:scale*=.65*(.975 if female else 1.025)
 # Individual visual proportions; juvenile variation does not assign sex-specific biology.
 # Adults: shoulder/waist/hip silhouette and facial jaw shape, neutral fully clothed bodies.
 width=frame*(1.045 if var==2 else .95)
 zz=lambda v:v*scale
 ww=lambda v:v*scale*width
 rng=random.Random(sp*10000+(110 if child else 0)+(1 if female else 0)+var)
 skin=shade(skin0,.85 if var==1 else 1.1);cloth=shade(cloth0,.83 if var==1 else 1.15);accent=shade(accent0,.92 if var==1 else .79)
 boot=shade(boot0,.66);pants=shade(cloth0,.55 if var==1 else .78);hair=shade((.12,.09,.067) if var==1 else (.32,.25,.17))
 eye_c=shade((.26,.23,.16) if sp!=13 else (.67,.60,.31),.83 if var==1 else 1.03)
 pupil=shade((.045,.035,.025));lid=shade(skin,.66);lip=shade((skin[0]*.69,skin[1]*.53,skin[2]*.61))
 headz=.891 if child else .924;shoulder=.745 if child else .799;hip=.443 if child else .482;knee=.235 if child else .262;elbow=.555 if child else .598
 shw=.106 if child else (.108 if af else .127)
 hipw=.082 if child else (.107 if af else .098)
 waist=.078 if child else (.082 if af else .094)
 armx=.178 if child else (.180 if af else .203)
 handx=.206 if child else (.215 if af else .237)
 shinr=.034 if child else (.042 if sp==11 else .035)
 thighr=.043 if child else (.048 if af else .047)
 armr=.032 if child else (.034 if af else .040)
 if sp==11:armr*=1.20;shinr*=1.16;thighr*=1.16
 if sp==15:armr*=1.06
 deep=.058 if child else .069
 fsize=.048 if sp==12 else .069 if sp==11 else .054
 bones={}
 def b(n,a,e,parent=None):bones[n]=(a,e,parent)
 b('root',(0,0,0),(0,0,zz(.1)));b('pelvis',(0,0,zz(hip)),(0,0,zz(hip+.075)),'root');b('spine',(0,0,zz(hip+.075)),(0,0,zz(.66 if not child else .60)),'pelvis')
 b('chest',(0,0,zz(.66 if not child else .60)),(0,0,zz(shoulder)),'spine');b('neck',(0,0,zz(shoulder)),(0,0,zz(headz-(.069 if child else .061))),'chest');b('head',(0,0,zz(headz-(.069 if child else .061))),(0,0,zz(headz+(.089 if child else .078))),'neck')
 m=Model()
 # Tailored torso, sculpted shoulder line and cloth movement. The tunic incorporates the waist and pelvis as one continuous surface.
 torso_rings=[]
 for i,(zv,xr,yr,weight) in enumerate([
  (hip-.075,hipw+thighr*.66,deep+.020,'pelvis'),
  (hip-.045,hipw+thighr*.55,deep+.016,'pelvis'),
  (hip,hipw+.011,deep+.009,'pelvis'),
  (hip+.055,waist+.008,deep,blend('pelvis','spine',.30)),
  (hip+.09,waist,deep-.002,blend('pelvis','spine',.80)),
  ((hip+.09+shoulder)*.5,(waist+shw)*.52,deep+.006,'spine'),
  (shoulder-.072,shw*.94,deep+.011,blend('spine','chest',.60)),
  (shoulder-.031,shw,deep+.008,'chest'),
  (shoulder,shw*.96,deep-.002,'chest'),
  (shoulder+.023,.043,deep*.69,'chest')]):
  torso_rings.append(((0,0,zz(zv)),(ww(xr),zz(yr)),shade(cloth,1.0+.04*sin(i*.57)),weight))
 m.sweep(torso_rings,22,1)
 # belt width & intentional ease. Realistic seams and stitched trim with small localized geometry.
 belt_z=hip+.055;belt_w=waist+.014
 m.sweep([((0,0,zz(belt_z-.012)),(ww(belt_w),zz(deep+.005)),boot,'pelvis'),((0,0,zz(belt_z+.013)),(ww(belt_w*.99),zz(deep+.004)),boot,blend('pelvis','spine',.2))],18,2)
 m.ell((0,-zz(deep+.009),zz(belt_z)),(ww(.017),zz(.0055),zz(.012)),accent,'pelvis',12,4,2)
 # narrow center garment seam, offset from torso, subtle tone contrast
 if var==1:
  m.ribbon([(0,-zz(deep+.005),zz(belt_z+.017)),(0,-zz(deep+.010),zz(shoulder-.085)),(0,-zz(deep-.002),zz(shoulder-.016))],[zz(.0025)]*3,shade(cloth,1.22),'chest',6,1)
 else:
  # diagonally placed exterior trim above the belt, follows the shoulders without loose geometry
  m.ribbon([(ww(-shw*.75),-zz(deep+.002),zz(shoulder-.044)),(ww(-.012),-zz(deep+.011),zz(shoulder-.081)),(ww(shw*.55),-zz(deep+.005),zz(shoulder-.145))],[zz(.004),zz(.004),zz(.003)],accent,'chest',6,1)
 # Natural age-adjusted craniofacial proportions. Smaller adult head and contiguous cheek/nose structure.
 hs=scale*(.90 if child else .78);hw=width*(.95 if sp==11 else 1.0)
 HH=lambda v:hs*v
 X=lambda v:hs*hw*v
 Z=lambda v:zz(headz)+HH(v)
 m.sweep([((0,0,zz(shoulder+.008)),(X(.033),HH(.035)),skin,'neck'),((0,0,zz(shoulder+.048)),(X(.027),HH(.030)),skin,blend('neck','head',.25)),((0,-HH(.003),Z(-.066)),(X(.035),HH(.035)),skin,'head')],18,0)
 m.face((0,0,zz(headz)),hs,hw,skin,child,female,var,sp)
 # Eyes are shallow almond-shaped convex patches, not bulging spheres.
 eyex=.030*hw;eye_z=.020;eyew=.0161 if sp==13 else .014;eyeh=.0088 if sp==13 else .0063
 for sign in (-1,1):
  ex=sign*HH(eyex);ey=-HH(.0542 if child else .054)
  sclera=shade((.63,.61,.55),.93)
  ncols=12;rows=[]
  for j in range(5):
   fy=(j-2)/2;row=[]
   for i in range(ncols+1):
    fx=(i-ncols/2)/(ncols/2);arc=max(.003,1-fx*fx)**.62
    px=ex+HH(eyew*fx);pz=Z(eye_z+eyeh*fy*arc+.0008*fx)
    py=ey-HH(.0037*max(0.,1-fx*fx)*max(0.,1-fy*fy))
    rad=sqrt((eyew*fx)**2+(eyeh*fy*arc)**2)
    if rad<eyeh*.40:c=pupil
    elif rad<eyeh*.86:c=shade(eye_c,.88+rad/eyeh*.24)
    else:c=sclera
    row.append(m.vtx((px,py,pz),c,'head',(i/ncols,j/4),0))
   rows.append(row)
  for a,brow in zip(rows,rows[1:]):
   for j in range(ncols):m.f(a[j],a[j+1],brow[j+1],brow[j])
  # Fine eyelid contours follow eye surface and tinted brow structure.
  for top in (True,False):
   rr=[]
   for j in range(7):
    fx=(j-3)/3;arc=max(.003,1-fx*fx)**.62
    rr.append((ex+HH(eyew*fx),ey-HH(.0005),Z(eye_z+(1 if top else -1)*eyeh*arc+.0008*fx)))
   m.ribbon(rr,[HH(.0011 if top else .00065)]*7,lid,'head',5,0)
  rr=[(ex+HH(x),ey+HH(.0012),Z(eye_z+.0124+arc)) for x,arc in [(-eyew,-.001),(0,.002),(eyew,-.002)]]
  m.ribbon(rr,[HH(.0012),HH(.0018),HH(.0007)],shade(hair,.90),'head',6,0)
  if sp!=12:
   earx=sign*X(.0625 if not child else .069)
   m.ell((earx,HH(.005),Z(-.012)),(HH(.0105),HH(.017),HH(.024)),skin,'head',12,7,0)
   m.ell((earx+sign*HH(.004),-HH(.005),Z(-.012)),(HH(.004),HH(.009),HH(.012)),shade(skin,.72),'head',10,5,0)
  m.ell((sign*HH(.006),-HH(.082),Z(-.019)),(HH(.0025),HH(.0016),HH(.0016)),shade(skin,.57),'head',8,4,0)
 # Sculpted nose tip/alar wings sit inside the main facial mesh; the bridge is already molded in topology.
 m.ell((0,-HH(.070),Z(-.007)),(HH(.010),HH(.016),HH(.016)),shade(skin,1.01),'head',14,8,0)
 for sign in (-1,1):
  m.ell((sign*HH(.008),-HH(.072),Z(-.016)),(HH(.006),HH(.010),HH(.005)),skin,'head',10,5,0)
 # Small colored upper-lip arc and lower lip integrated near jaw surface, muted material tone.
 my=-HH(.060);mw=.020 if child else .022
 rr=[(HH(-mw),my+HH(.007),Z(-.049)),(HH(-mw*.48),my-HH(.002),Z(-.048)),(0,my-HH(.0027),Z(-.0487)),(HH(mw*.48),my-HH(.002),Z(-.048)),(HH(mw),my+HH(.007),Z(-.049))]
 m.ribbon(rr,[HH(.0005),HH(.0015),HH(.0010),HH(.0015),HH(.0005)],lip,'head',6,0)
 m.ell((0,my+HH(.002),Z(-.053)),(HH(.0145),HH(.0035),HH(.0033)),shade(skin,.88),'head',12,5,0)
 # Hair mesh with shaped asymmetric hairline and integrated strand flow (no detached locks).
 if sp not in (12,15):
  rows=[];n=32;hr=X(.0665 if not child else .0725)
  for j in range(8):
   frac=j/7;row=[]
   for i in range(n):
    t=2*pi*i/n;front=max(0,-sin(t));base=.025+.025*front
    base+=(.005*sin(3*t+.9) if var==2 else -.003*cos(4*t))*front
    ang=frac*pi*.485
    flow=t+(.19*frac if var==2 else .05*sin(t*2)*frac)
    ripple=1+(.034 if var==2 else .018)*sin(flow*10+frac*7)*sin(pi*frac)
    x=hr*cos(ang)*cos(t)*ripple;y=HH(.004)+HH(.065)*cos(ang)*sin(t)*ripple
    z=Z(base+(.100-base)*sin(ang)+(.007 if var==2 else 0)*front*sin(pi*frac)*sin(t+.8))
    col=shade(hair,.84+.115*(.5+.5*sin(flow*13+frac*4+var))+.045*frac)
    row.append(m.vtx((x,y,z),col,'head',(i/n,frac),2))
   rows.append(row)
  m.connect(rows,n);m.f(*rows[-1])
 # Smooth-padded connected limb rings, continuous across joints. Mixed skinning weights blend elbows/knees.
 for side,suf in [(-1,'L'),(1,'R')]:
  U='upper_arm.'+suf;F='forearm.'+suf;H='hand.'+suf;T='thigh.'+suf;S='shin.'+suf;B='foot.'+suf
  sh=Vector((side*ww(shw*.90),0,zz(shoulder-.024)));el=Vector((side*ww(armx),-zz(.005),zz(elbow)));wr=Vector((side*ww(handx),-zz(.009),zz(elbow-.132)))
  hp=Vector((side*ww(hipw*.52),0,zz(hip)));kn=Vector((side*ww(hipw*.60),-zz(.011),zz(knee)));an=Vector((side*ww(hipw*.62),0,zz(.077)))
  b(U,sh,el,'chest');b(F,el,wr,U);b(H,wr,wr+Vector((side*ww(.008),-zz(.003),-zz(.046))),F)
  b(T,hp,kn,'pelvis');b(S,kn,an,T);b(B,an,(an.x,-zz(.074),zz(.032)),S)
  arm=[]
  for p,r,g in [
    (sh+Vector((-side*ww(.026),0,zz(.010))),armr*.62,blend('chest',U,.42)),
    (sh.lerp(el,.065),armr*.93,blend('chest',U,.84)),(sh.lerp(el,.16),armr*1.04,U),(sh.lerp(el,.38),armr*.98,U),(sh.lerp(el,.68),armr*.91,U),
    (sh.lerp(el,.91),armr*.76,blend(U,F,.22)),
    (el,armr*.76,blend(U,F,.51)),(el.lerp(wr,.13),armr*.77,blend(U,F,.85)),
    (el.lerp(wr,.33),armr*.80,F),(el.lerp(wr,.68),armr*.68,F),
    (el.lerp(wr,.89),armr*.54,F),(wr,armr*.53,blend(F,H,.20))]:
   arm.append((p,(ww(r),zz(r*.89)),shade(cloth,1.02),g))
  m.sweep(arm,16,1,'tangent')
  # sleeve cuffs, narrow stitching, padded trim species-specific
  cuff=wr.lerp(el,.13);cuff_col=accent if sp in (11,15) else shade(cloth,.76)
  m.sweep([(cuff-Vector((0,0,zz(.010))),(ww(armr*.62),zz(armr*.57)),cuff_col,F),(cuff+Vector((0,0,zz(.012))),(ww(armr*.68),zz(armr*.63)),cuff_col,F)],14,2)
  # palm with thumb and four subtly individual coupled fingers. No disembodied ball hands.
  palm=wr+Vector((side*ww(.006),-zz(.004),-zz(.022)))
  hc=boot if sp==15 else skin
  m.ell(palm,(ww(.022 if not child else .019),zz(.016),zz(.027)),hc,H,16,8,2 if sp==15 else 0)
  for j in range(4):
   px=side*ww((j-1.5)*.008);p=palm+Vector((px,-zz(.003),-zz(.016)));q=p+Vector((side*ww(.002),-zz(.002+j*.001),-zz(.018-.002*abs(j-1))))
   m.sweep([(p,(zz(.005),zz(.005)),hc,H),(p.lerp(q,.56),(zz(.0047),zz(.0043)),hc,H),(q,(zz(.0031),zz(.003)),hc,H)],8,2 if sp==15 else 0,'tangent')
  m.ell(palm+Vector((-side*ww(.018),-zz(.010),-zz(.006))),(zz(.007),zz(.007),zz(.017)),hc,H,10,5,2 if sp==15 else 0,axis=(-side*.6,0,-1))
  leg=[]
  for p,r,g in [
   (hp+Vector((0,0,zz(.025))),thighr*.96,blend('pelvis',T,.25)),
   (hp.lerp(kn,.18),thighr*1.02,T),(hp.lerp(kn,.40),thighr*.95,T),(hp.lerp(kn,.68),thighr*.83,T),
   (hp.lerp(kn,.90),shinr*1.01,blend(T,S,.2)),(kn,shinr*.95,blend(T,S,.48)),
   (kn.lerp(an,.16),shinr*1.03,blend(T,S,.86)),(kn.lerp(an,.39),shinr*1.13,S),
   (kn.lerp(an,.68),shinr*.95,S),(kn.lerp(an,.88),shinr*.76,S),(an,shinr*.68,blend(S,B,.20))]:
   leg.append((p,(ww(r),zz(r*.89)),pants,g))
  m.sweep(leg,18,1,'tangent')
  # boot sole, curved forefoot and tapered opening, foot ground at 0.004m fraction.
  foot=[]
  for p,rx,ry,g in [
   ((an.x,-zz(.035),zz(.004)),fsize*.94,.085,B),
   ((an.x,-zz(.038),zz(.012)),fsize,.087,B),
   ((an.x,-zz(.040),zz(.024)),fsize*.96,.083,B),
   ((an.x,-zz(.027),zz(.039)),fsize*.83,.067,B),
   ((an.x,-zz(.004),zz(.061)),shinr*.84,.044,blend(B,S,.20)),
   ((an.x,0,zz(.086)),shinr*.77,.037,blend(B,S,.60)),
   ((an.x,0,zz(.106 if sp==11 else .090)),shinr*.81,.038,blend(B,S,.75))]:
   foot.append((p,(ww(rx),zz(ry)),boot,g))
  m.sweep(foot,18,2)
  # external sole line and insulated turnback collar.
  m.sweep([((an.x,-zz(.037),zz(.010)),(ww(fsize*1.001),zz(.089)),shade(boot,.65),B),((an.x,-zz(.039),zz(.018)),(ww(fsize),zz(.086)),shade(boot,.65),B)],16,2)
  if sp==11:
   m.sweep([((an.x,0,zz(.089)),(ww(shinr*.91),zz(.047)),accent,blend(B,S,.70)),((an.x,0,zz(.118)),(ww(shinr*.90),zz(.045)),accent,S)],16,2)
  if sp==12:
   # overlapping natural feather vanes. Forearm wing follows elbow/shoulder under the ordinary biped rig.
   lng=(.14 if child else .23)*(1 if var==1 else 1.12)
   for j in range(8):
    p=el.lerp(wr,(j+.10)/8)+Vector((side*ww(.015),zz(.012),0))
    q=p+Vector((side*zz(lng*(1-j*.045)),zz(.048+j*.004),-zz(.058+j*.010)))
    m.feather(p,q,zz(.020),shade(accent0,.73+j*.038),F)
   for j in range(5):
    p=sh.lerp(el,(j+.32)/5)+Vector((side*ww(.016),zz(.013),0))
    q=p+Vector((side*zz((.094 if child else .141)*(1-j*.025)),zz(.035),-zz(.042+j*.004)))
    m.feather(p,q,zz(.020),shade(cloth0,.84+j*.07),U)
   # smaller overlap coverts along the limb produce a continuous feather root rather than open blades.
   for j in range(4):
    p=el.lerp(wr,(j+.15)/4)+Vector((side*ww(.014),-zz(.013),0))
    q=p+Vector((side*zz(lng*.43),zz(.015),-zz(.033)))
    m.feather(p,q,zz(.013),shade(accent0,.69+j*.08),F)
  if sp==15:
   # contour pads blend into clothing, kept clear of knee articulation.
   m.ell((sh.x,-zz(.015),sh.z-zz(.014)),(ww(armr*1.19),zz(.049),zz(.046)),accent,U,14,6,2)
   m.ell((kn.x,-zz(.037),kn.z),(ww(shinr*.91),zz(.012),zz(.034)),accent,blend(T,S,.5),14,6,2)
 # Species-specific outer profile and texture detail without changing the original conceptual art.
 if sp==11:
  # Layered wool/fur cowl: broad turnback with textured matte surface, neck gap no skin exposure behind.
  m.sweep([((0,0,zz(shoulder-.058)),(ww(shw*.82),zz(deep+.014)),accent,'chest'),
    ((0,0,zz(shoulder-.030)),(ww(shw*.84),zz(deep+.015)),accent,'chest'),
    ((0,0,zz(shoulder+.018)),(ww(.080),zz(.063)),shade(accent,.97),'chest'),
    ((0,0,zz(shoulder+.040)),(ww(.052),zz(.043)),shade(accent,.87),'neck')],24,2)
 if sp in (11,13,15):
  # Sculpted hood back with open front, no cap covering facial geometry.
  rows=[];hood_color=cloth if sp!=15 else shade(boot0,.90)
  for j,(zp,xr,yr) in enumerate([(-.055,.067,.071),(-.019,.078,.073),(.024,.080,.075),(.062,.070,.066),(.085,.049,.046),(.105,.013,.014)]):
   row=[]
   for i in range(19):
    t=-.22*pi+i*(1.44*pi/18);x=X(xr)*cos(t);y=HH(.016+yr*sin(t));z=Z(zp)
    row.append(m.vtx((x,y,z),shade(hood_color,.91+.055*sin(i*1.2+j*.5)),'head',(i/18,j/5),1))
   rows.append(row)
  # open hood across face, flat backmost top; no closed visor implied
  for a,brow in zip(rows,rows[1:]):
   for i in range(18):m.f(a[i],a[i+1],brow[i+1],brow[i])
  # trimmed rim at two edges
  for edge in (0,18):
   pts=[Vector(m.v[ix[edge]]) for ix in rows]
   m.ribbon(pts,[HH(.0036)]*len(pts),shade(hood_color,.69),'head',8,2)
 if sp==12:
  # feather crest follows the head bone; juvenile has shorter feather contour
  for j in range(5):
   p=(X((j-2)*.016),HH(.015),Z(.076-j*.003));q=(X((j-2)*.021),HH(.055+var*.007),Z((.122 if child else .150)-abs(j-2)*.009))
   m.feather(p,q,HH(.011),shade(accent0,.70+j*.06),'head')
 if sp==13:
  m.sweep([((0,0,zz(shoulder-.030)),(ww(shw),zz(deep+.006)),shade(boot0,.81),'chest'),((0,0,zz(shoulder+.032)),(ww(.052),zz(.047)),shade(boot0,.81),'neck')],18,1)
 if sp==14:
  # benign botanical/fungal-inspired ornament with cap rim and gill shading, exactly the original motif.
  def cap(center,rx,ry,rh,col,g):
   cen=Vector(center);rr=[]
   for j,(s,zp) in enumerate([(0.08,-.004),(0.82,-.004),(1.,.002),(.95,.008),(.65,.016),(.10,.022)]):
    rr.append(((cen.x,cen.y,cen.z+zz(zp)),(rx*s,ry*s),shade(col,.67 if j==1 else .91+.04*j),g))
   m.sweep(rr,16,3)
  for s in (-1,1):
   for j in range(3):
    cx=s*ww(.072+j*.026);cy=zz(.013+j*.009);cz=zz(shoulder+.014+j*.010)
    col=shade(accent0,.79+.08*j)
    cap((cx,cy,cz),ww(.034+j*.004),zz(.026),zz(.021),col,'chest')
  for j in range(3):
   cx=X((j-1)*.037);cz=Z(.080+(j%2)*.018)
   cap((cx,HH(.014),cz),X(.028),HH(.027),HH(.024),shade(accent0,.82+j*.07),'head')
 if sp==15:
  # bounded pack and collar padding, practical surface trims. Not a vacuum suit or claimed functionality.
  m.ell((0,zz(.095),zz(.652 if not child else .588)),(ww(.060 if var==1 else .075),zz(.036),zz(.084)),shade(boot0,.83),'chest',18,9,2)
  m.sweep([((0,0,zz(shoulder+.004)),(ww(.063),zz(.053)),accent,'neck'),((0,0,zz(shoulder+.026)),(ww(.056),zz(.047)),accent,'neck')],18,2)
  m.ell((0,-zz(deep+.015),zz(shoulder-.082)),(ww(.021),zz(.006),zz(.021)),accent,'chest',12,5,2)
 # small exterior cloth hems with texture and color, prevent generic uniform recolor.
 m.sweep([((0,0,zz(hip-.073)),(ww(hipw+thighr*.66+.0015),zz(deep+.021)),shade(cloth,.73),'pelvis'),((0,0,zz(hip-.061)),(ww(hipw+thighr*.63+.0015),zz(deep+.020)),shade(cloth,.73),'pelvis')],22,1)
 ob=m.mesh(id+'__R0__mesh',mat);ob['asset_id']=id;ob['lod']=0;ob['species_id']=f'SPC-{sp:06d}';ob['life_stage']=stage;ob['sex']=sex;ob['variant']=var
 ob.data.calc_loop_triangles();tri=len(ob.data.loop_triangles)
 # Author explicit normalized weights, no full topology segmentation at knees/elbows.
 ar=bpy.data.armatures.new(id+'__skeleton');rig=bpy.data.objects.new(id,ar);bpy.context.collection.objects.link(rig)
 bpy.ops.object.select_all(action='DESELECT');rig.select_set(True);bpy.context.view_layer.objects.active=rig
 bpy.ops.object.mode_set(mode='EDIT')
 for key,(a,c,p) in bones.items():
  bn=ar.edit_bones.new(key);bn.head=a;bn.tail=c
  if p:bn.parent=ar.edit_bones[p]
 bpy.ops.object.mode_set(mode='OBJECT')
 for bn in bones:ob.vertex_groups.new(name=bn)
 blended=0
 for i,ws in enumerate(m.weights):
  assert abs(sum(ws.values())-1)<1e-6
  if len(ws)>1:blended+=1
  for g,val in ws.items():
   if val>1e-6:ob.vertex_groups[g].add([i],val,'REPLACE')
 ob.parent=rig;mod=ob.modifiers.new('Skin','ARMATURE');mod.object=rig;rig['asset_id']=id;rig['lod']=0
 # Runtime two always-exact clip IDs. Walk bends continuous elbow/knee rings smoothly.
 rig.animation_data_create()
 for label,walk in [('idle',False),('walk',True)]:
  action=bpy.data.actions.new(id+'__'+label);rig.animation_data.action=action
  for fno in [1,5,9,13,17,21,25]:
   phase=(fno-1)*2*pi/24;sw=sin(phase)
   for key,pb in rig.pose.bones.items():
    pb.rotation_mode='XYZ';r=(0,0,0)
    if walk:
     side=1 if key.endswith('.L') else -1
     if key.startswith('thigh'):r=(side*.32*sw,0,0)
     elif key.startswith('shin'):r=(max(0,-side*sw)*.32,0,0)
     elif key.startswith('foot'):r=(-max(0,side*sw)*.09,0,0)
     elif key.startswith('upper_arm'):r=(-side*.19*sw,0,0)
     elif key.startswith('forearm'):r=(side*.055*sw,0,0)
     elif key=='spine':r=(.018*cos(phase*2),0,.032*sw)
    elif key=='chest':r=(.020*sin(phase),0,0)
    elif key=='head':r=(.012*cos(phase),.036*sin(phase),0)
    pb.rotation_euler=r;pb.keyframe_insert(data_path='rotation_euler',frame=fno,group=key)
  rig.animation_data.action=None;track=rig.animation_data.nla_tracks.new();track.name=id+'__'+label;track.strips.new(label,1,action)
 bpy.context.scene.frame_set(1)
 return rig,ob,tri,blended
def decimate(ob,target):
 ob.data.calc_loop_triangles();count=len(ob.data.loop_triangles)
 if count<=target:return count
 bpy.ops.object.select_all(action='DESELECT');ob.select_set(True);bpy.context.view_layer.objects.active=ob
 md=ob.modifiers.new('Bounded runtime simplification','DECIMATE');md.ratio=target/count
 if len(ob.modifiers)>1:bpy.ops.object.modifier_move_up(modifier=md.name)
 bpy.ops.object.modifier_apply(modifier=md.name);ob.data.validate(verbose=False);assert not ob.data.validate(verbose=False)
 ob.data.calc_loop_triangles();return len(ob.data.loop_triangles)
def triangulate(ob):
 bpy.ops.object.select_all(action='DESELECT');ob.select_set(True);bpy.context.view_layer.objects.active=ob
 md=ob.modifiers.new('Export triangulation','TRIANGULATE')
 if len(ob.modifiers)>1:bpy.ops.object.modifier_move_up(modifier=md.name)
 bpy.ops.object.modifier_apply(modifier=md.name);ob.data.validate(verbose=False)
 assert not ob.data.validate(verbose=False)
 ob.data.calc_loop_triangles()
 return len(ob.data.loop_triangles)
def lod1(ob,id,species):
 cp=ob.copy();cp.data=ob.data.copy();bpy.context.collection.objects.link(cp)
 cp.parent=None;cp.location=(0,0,0);cp.rotation_euler=(0,0,0);cp.scale=(1,1,1);cp.name=id+'__R1';cp.data.name=id+'__R1__mesh';cp['lod']=1
 cp.modifiers.clear();cp.vertex_groups.clear()
 t=decimate(cp,720 if species in (12,14) else 600);t=triangulate(cp);return cp,t
def reset():
 bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
 for db in (bpy.data.meshes,bpy.data.armatures,bpy.data.materials,bpy.data.actions,bpy.data.images):
  for data in list(db):
   if data.name not in ('Render Result',) and (not data.users or db==bpy.data.materials):db.remove(data)
def main():
 rows=[]
 for sp in SPEC:
  reset();mat=material();objects=[];roots=[];sp_rows=[]
  for stage in ('adult','child'):
   for sex in ('male','female'):
    for var in (1,2):
     id=f'CIT-SPC-{sp:06d}-{stage}-{sex}-{var:02d}'
     r0,m0,t0,blended=body(sp,stage,sex,var,mat,id)
     if t0>9000:t0=decimate(m0,8800)
     t0=triangulate(m0)
     r1,t1=lod1(m0,id,sp)
     assert 4000<=t0<=10000,(id,t0);assert t1<=1000,(id,t1)
     h=max(v.co.z for v in m0.data.vertices);geometry=hashlib.sha256(str([(round(v.co.x,5),round(v.co.y,5),round(v.co.z,5)) for v in m0.data.vertices]).encode()).hexdigest()
     blended=sum(1 for v in m0.data.vertices if len(v.groups)>1)
     assert blended>70,(id,blended)
     row={'id':id,'species_id':f'SPC-{sp:06d}','species':SPEC[sp][0],'stage':stage,'sex':sex,'variant':var,'r0_node':r0.name,'r1_node':r1.name,'r0_mesh':m0.name,'r0_triangles':t0,'r1_triangles':t1,'materials':1,'bones':len(r0.data.bones),'animations':['idle','walk'],'clip_names':[id+'__idle',id+'__walk'],'material_names':[mat.name],'variation_tags':['close-wrapped' if var==1 else 'layered-outwear', ('insulated-cowl' if sp==11 else 'feather-crest' if sp==12 else 'light-shield' if sp==13 else 'symbiotic-mantle' if sp==14 else 'travel-padded')],'height_m':round(h,3),'geometry_sha256':geometry,'blend_weight_vertices':blended,'texture_atlas_size':256,'surface_revision':'v2'}
     sp_rows.append(row);objects.extend([r0,m0,r1]);roots.append((r0,r1))
  path=ROOT/'assets/runtime/citizens'/f'SPC-{sp:06d}_citizens.glb'
  bpy.ops.object.select_all(action='DESELECT')
  for o in objects:o.select_set(True)
  bpy.ops.export_scene.gltf(filepath=str(path),export_format='GLB',use_selection=True,export_animation_mode='NLA_TRACKS',export_animations=True,export_extras=True,export_materials='EXPORT',export_yup=True,export_texcoords=True,export_normals=True,export_tangents=True,export_vertex_color='ACTIVE',export_all_vertex_colors=False)
  for i,(r0,r1) in enumerate(roots):
   r0.location=((i%4-1.5)*(1.84 if sp==12 else 1.30),0,-(i//4)*2.25);r1.location=r0.location;r1.hide_set(True);r1.hide_render=True
  bpy.context.scene.frame_set(1)
  blendfile=ROOT/'assets/blender/citizens'/f'SPC-{sp:06d}_citizens.blend';bpy.context.preferences.filepaths.save_version=0;bpy.ops.wm.save_as_mainfile(filepath=str(blendfile),compress=True)
  for row in sp_rows:row.update({'runtime_path':str(path.relative_to(ROOT)),'source_path':str(blendfile.relative_to(ROOT)),'runtime_sha256':sha(path),'source_sha256':sha(blendfile)})
  rows.extend(sp_rows)
  print('CITIZEN_V2_PACK',sp,len(sp_rows),min(r['r0_triangles'] for r in sp_rows),max(r['r0_triangles'] for r in sp_rows),min(r['r1_triangles'] for r in sp_rows),max(r['r1_triangles'] for r in sp_rows),path.stat().st_size,flush=True)
 manifest=ROOT/'docs/assets/citizen_fictional_011_015_manifest.json';manifest.write_text(json.dumps({'schema':1,'asset_category':'character_visual_archetypes','stage_scope':['adult','child'],'species_ids':[f'SPC-{s:06d}' for s in SPEC],'models':rows},indent=2)+'\n')
 print('CITIZEN_V2_GENERATOR_OK',len(rows),len({r['geometry_sha256'] for r in rows}))
if __name__=='__main__':main()
