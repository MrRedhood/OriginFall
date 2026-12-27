import bpy,math,json,os,random
from mathutils import Vector,Quaternion
from math import sin,cos,pi,sqrt
from array import array
import numpy as np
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
hqmat=natural_material('Natural fictional wetland close atlas',2048)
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
 B.ell((.61,0,hz+.035),(.085,.060,.050),base,'head',detail=-2)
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
  if B.lev>=1:B.ell((.64,s*.060,hz+.061),(.013,.006,.013),(.023,.018,.007),'head',detail=-4)
 B.sweep([(-.39,0,cz-.025),(-.51,0,cz-.06),(-.58,.018,.06)],[.045,.027,.004],base,'tail',sides=5 if B.lev<2 else 8)
def sail_lizard(B,base,accent):
 B.sweep([(-.32,0,.13),(-.17,0,.17),(.03,0,.19),(.22,0,.18),(.36,0,.17)],[.055,.096,.12,.10,.057],base,'body',flatten=.70,palette=lambda p:mix(base,accent,.38*sin(p[0]*39)**2))
 B.ell((.34,0,.18),(.145,.074,.062),base,'head',detail=-1)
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
  if B.lev>0:B.ell((.41,s*.080,.224),(.013,.006,.012),(.065,.033,.011),'head',detail=-4)
def pangolin(B,base,accent):
 # Curved body, fine tapered snout, thick armoured tail and distinct overlapping scales.
 B.sweep([(-.36,0,.17),(-.22,0,.28),(0,0,.32),(.22,0,.27),(.40,0,.19)],[.11,.19,.20,.15,.065],base,'body',flatten=.88)
 B.sweep([(.34,0,.21),(.44,0,.20),(.55,0,.14)],[.085,.060,.024],base,'head',sides=8 if B.lev<3 else 20,flatten=.75)
 B.sweep([(-.35,0,.18),(-.51,0,.15),(-.72,.04,.10),(-.89,.12,.055)],[.14,.10,.061,.008],base,'tail',flatten=.82)
 # Scales are real closed overlapping geometry at near and detailed source.
 nrows=[0,5,10,19][B.lev];ncols=[0,6,10,16][B.lev]
 for i in range(nrows):
  xx=.28-.65*i/max(1,nrows-1)
  def srf(x,a,off):
   rad=.20-.08*abs(x/.44);zc=.32-.13*abs(x/.44);return (x,(rad*.88+off)*sin(a),zc+(rad+off)*cos(a))
  for j in range(ncols):
   a=-1.28+2.56*j/max(1,ncols-1)+(.06 if i%2 else 0);da=.15 if B.lev<3 else .092
   # Each leaf overlaps its rear neighbour, hugging actual shell surface.
   pts=[srf(xx+.063,a-da,.004),srf(xx+.045,a-da*1.12,.009),srf(xx-.072,a,.011),srf(xx+.045,a+da*1.12,.009),srf(xx+.063,a+da,.004)]
   c=srf(xx+.005,a,.015);fs=[];verts=pts+[c,srf(xx+.005,a,.001)]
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
  if B.lev>=1:B.ell((.45,s*.052,.20),(.012,.005,.010),(.015,.012,.008),'head',detail=-5)
def mole(B,base,accent):
 B.sweep([(-.32,0,.16),(-.18,0,.22),(.02,0,.22),(.22,0,.20),(.34,0,.17)],[.08,.15,.17,.13,.075],base,'body',flatten=.88)
 B.sweep([(.26,0,.18),(.38,0,.17),(.50,0,.14)],[.10,.075,.028],base,'head',flatten=.78)
 B.ell((.51,0,.14),(.025,.031,.022),accent,'head',detail=-2)
 for s,side in [(-1,'L'),(1,'R')]:
  B.sweep([(.12,s*.11,.17),(.20,s*.23,.09),(.31,s*.27,.043)],[.074,.065,.035],accent,'wing_'+side,sides=7 if B.lev<3 else 14)
  B.ell((.31,s*.27,.042),(.095,.071,.026),accent,'wing_'+side,detail=-2)
  if B.lev>=1:
   for k in range(4 if B.lev<3 else 5):
    yy=s*.27+(k-1.5)*.027;B.sweep([(.36,yy,.046),(.42,yy,.026)],[.016,.003],(.54,.45,.34),'wing_'+side,sides=4)
  B.sweep([(-.22,s*.12,.12),(-.27,s*.19,.045)],[.057,.035],accent,'wing_'+side,sides=6)
  if B.lev>=1:B.ell((.37,s*.067,.202),(.006,.003,.006),(.012,.010,.008),'head',detail=-4)
 B.sweep([(-.29,0,.14),(-.39,.015,.095),(-.46,.04,.065)],[.037,.022,.004],accent,'tail',sides=6)
def owl(B,base,accent):
 B.ell((0,0,.42),(.24,.23,.32),base,'body',detail=1,palette=lambda p:mix(base,accent,.25 if p[0]>.06 else .08))
 B.ell((.015,0,.75),(.175,.203,.173),base,'head',detail=1)
 for s,side in [(-1,'L'),(1,'R')]:
  B.ell((.168,s*.090,.765),(.016,.094,.098),mix(base,accent,.64),'head',detail=-2,palette=lambda p:mix(accent,base,.24*sin(math.atan2(p[2]-.77,p[1]-s*.112)*18)**2))
  B.ell((.181,s*.090,.775),(.012,.034,.037),(.095,.072,.042),'head',detail=-4)
  B.ell((.191,s*.090,.775),(.006,.023,.026),(.013,.013,.009),'head',detail=-5)
  B.ell((-.06,s*.22,.48),(.17,.068,.27),base,'wing_'+side,detail=-3,palette=lambda p:mix(base,accent,.42*max(0,sin(p[2]*43+5*p[0]))))
  if B.lev>=2:
   for j in range(3 if B.lev==2 else 8):
    z=.35+j*.051;pts=[(-.03,s*.290,z+.04),(-.13,s*.303,z+.02),(-.25,s*.27,z-.03),(-.12,s*.295,z-.025),(-.14,s*.312,z+.01)];B.add(pts,[(0,1,4),(1,2,4),(2,3,4),(3,0,4),(0,3,2),(0,2,1)],accent,'wing_'+side)
  B.sweep([(.05,s*.11,.19),(.10,s*.12,.06)],[.030,.022],(.47,.35,.21),'wing_'+side,sides=5)
  if B.lev>=1:
   for k in (-1,0,1):B.sweep([(.10,s*.12,.06),(.18,s*.12+k*.035,.016)],[.014,.003],(.28,.22,.16),'wing_'+side,sides=4)
  if B.lev>=2:B.sweep([(-.01,s*.18,.88),(-.08,s*.20,1.00)],[.035,.004],base,'head',sides=5)
 B.sweep([(.19,0,.67),(.27,0,.65),(.27,0,.58)],[.047,.033,.004],(.59,.45,.25),'head',sides=6)
 B.membrane([(-.15,-.10,.30),(-.35,-.15,.18),(-.38,.12,.18),(-.15,.10,.30)],base,'tail')

def sm(x):x=max(0,min(1,x));return x*x*(3-2*x)
def limb_points(kind,sg,j):
 if kind=='terrapin':
  xx=.23 if j==0 else -.23;return [(xx,sg*.23,.10),(xx-.04,sg*.36,.11),(xx-.08,sg*.47,.07),(xx-.16,sg*.55,.05)]
 if kind=='tortoise':
  xx=.23 if j==0 else -.23;return [(xx,sg*.23,.19),(xx+.03,sg*.31,.13),(xx+.05,sg*.33,.055),(xx+.11,sg*.34,.018)]
 if kind=='sail':
  xx=.15 if j==0 else -.18;return [(xx,sg*.075,.15),(xx-.08,sg*.18,.075),(xx+.02,sg*.29,.025),(xx+.10,sg*.32,.016)]
 if kind=='pangolin':
  xx=.19 if j==0 else -.24;return [(xx,sg*.12,.21),(xx+.02,sg*.18,.10),(xx+.06,sg*.19,.045),(xx+.12,sg*.19,.018)]
 if kind=='mole':
  return [(.12,sg*.11,.17),(.20,sg*.23,.09),(.31,sg*.27,.043),(.42,sg*.27,.026)] if j==0 else [(-.22,sg*.10,.15),(-.24,sg*.145,.09),(-.27,sg*.19,.045),(-.20,sg*.2,.020)]
 raise ValueError(kind)
def skin_existing(obj,B,ao,kind,S):
 groups={b.name:obj.vertex_groups.new(name=b.name) for b in ao.data.bones}
 for i,role in enumerate(B.w):
  q=obj.data.vertices[i].co/S;W={role:1}
  if kind!='owl' and role.startswith('wing_'):
   side=role[-1];sg=-1 if side=='L' else 1
   j=0 if q.x>-.02 else 1;P=[v(p) for p in limb_points(kind,sg,j)]
   prefix=('front' if j==0 else 'hind')+'_'+side;names=[prefix+'_upper',prefix+'_lower',prefix+'_foot']
   distances=[]
   for k in range(3):
    A,C=P[k],P[k+1];vec=C-A;t=max(0,min(1,(q-A).dot(vec)/vec.length_squared));distances.append(((q-(A+vec*t)).length,k,t))
   ds=sorted(distances);d,k,t=ds[0];d2,k2,t2=ds[1]
   blend=math.exp(-max(0,d2-d)/.045);amount=sm((abs(q.y)-abs(P[0].y)+.022)/.075)
   W={'body':1-amount,names[k]:amount/(1+blend),names[k2]:amount*blend/(1+blend)}
  if kind=='owl' and role=='head':
   # Preserve head identity; actual skull joint has anatomically centered pivot.
   W={'skull':sm((q.z-.49)/.15),'body':1-sm((q.z-.49)/.15)}
  if kind=='owl' and role.startswith('wing_'):
   W={role:.12,'shoulder_'+role[-1]:.88}
  W={k:t for k,t in W.items() if t>1e-6};tot=sum(W.values());assert tot>0
  for k,t in W.items():groups[k].add([i],t/tot,'REPLACE')
 mod=obj.modifiers.new('Natural anatomical articulation','ARMATURE');mod.object=ao;obj.parent=ao
def rig(id,obj,B,kind,S):
 arm=bpy.data.armatures.new(id+'_skeleton');ao=bpy.data.objects.new(id+'_rig',arm);bpy.context.collection.objects.link(ao);bpy.context.view_layer.objects.active=ao;ao.select_set(True);bpy.ops.object.mode_set(mode='EDIT')
 def bone(n,h,t,p=None):
  b=arm.edit_bones.new(n);b.head=v(h)*S;b.tail=v(t)*S
  if p:b.parent=arm.edit_bones[p]
 bone('body',(0,0,.10),(.15,0,.15))
 bone('head',(.15,0,.15),(.32,0,.18),'body');bone('tail',(-.15,0,.13),(-.48,0,.1),'body')
 for sg,side in [(-1,'L'),(1,'R')]:bone('wing_'+side,(0,sg*.05,.15),(0,sg*.25,.18),'body')
 if kind=='owl':
  bone('skull',(0,0,.57),(.04,0,.81),'head')
  for sg,side in ((-1,'L'),(1,'R')):bone('shoulder_'+side,(.04,sg*.18,.59),(-.16,sg*.28,.38),'wing_'+side)
 else:
  for sg,side in ((-1,'L'),(1,'R')):
   for j,pre in ((0,'front'),(1,'hind')):
    P=limb_points(kind,sg,j);k=pre+'_'+side
    bone(k+'_upper',P[0],P[1],'wing_'+side);bone(k+'_lower',P[1],P[2],k+'_upper');bone(k+'_foot',P[2],P[3],k+'_lower')
 bpy.ops.object.mode_set(mode='OBJECT');ao.select_set(False)
 skin_existing(obj,B,ao,kind,S)
 # Exact previous native gesture identity and data.
 for f,t in [(1,0),(12,.32),(24,0)]:
  for name in (('wing_L','wing_R','head','tail') if kind=='owl' else ('head','tail')):
   pb=ao.pose.bones[name];pb.rotation_mode='XYZ';pb.rotation_euler=(0,t*.18,0) if name=='head' else (t*.18*(1 if name!='wing_R' else -1),0,0) if name!='tail' else (0,0,t*.3);pb.keyframe_insert('rotation_euler',frame=f)
 ac=ao.animation_data.action;ac.name=id+'_behavior';tr=ao.animation_data.nla_tracks.new();tr.name=id+'_behavior';tr.strips.new(id+'_behavior',1,ac);tr.mute=True;ao.animation_data.action=None
 actions={}
 if kind=='owl':
  # Anatomical skull motion; old low head pivot no longer used for peck.
  actionspec=[('eat','peck',24),('drink','drink',32),('fly','wing_flight',24),('flee','launch',20)]
  for action,label,duration in actionspec:
   ac=bpy.data.actions.new(id+'_'+label);ao.animation_data.action=ac
   for f in range(1,duration+2,3 if duration%3==0 else 2):
    cyc=(f-1)/duration*2*pi
    for b in ao.pose.bones:b.matrix_basis.identity()
    if action in ('eat','drink'):
     b=ao.pose.bones['skull'];axis=b.bone.matrix_local.to_3x3().inverted()@Vector((0,1,0));b.rotation_euler=Quaternion(axis.normalized(),.22*sin(cyc/2)**2).to_euler('XYZ');b.keyframe_insert('rotation_euler',frame=f)
    else:
     for sg,side in ((-1,'L'),(1,'R')):
      b=ao.pose.bones['shoulder_'+side];axis=b.bone.matrix_local.to_3x3().inverted()@Vector((1,0,0));b.rotation_euler=Quaternion(axis.normalized(),sg*(.38+.45*sin(cyc))).to_euler('XYZ');b.keyframe_insert('rotation_euler',frame=f)
   tr=ao.animation_data.nla_tracks.new();tr.name=ac.name;tr.strips.new(ac.name,1,ac);tr.mute=True;ao.animation_data.action=None;actions[action]=ac.name
 else:
  # Actually articulate independent limbs with 3D two-link IK geometry;
  # sagittal-like foot trajectory is projected into each natural limb plane.
  def solve(P,prefix,phase,step,lift):
   A,B,C=map(lambda p:v(p)*S,P[:3]);u=ao.pose.bones[prefix+'_upper'];l=ao.pose.bones[prefix+'_lower'];foot=ao.pose.bones[prefix+'_foot']
   line=(C-A);axis=(B-A).cross(C-B)
   if axis.length<1e-7:axis=Vector((0,1,0))
   axis.normalize();base=line.normalized();perp=axis.cross(base).normalized()
   # true displaced ankle target, bounded to valid link lengths
   desired=C+Vector((step*S*cos(phase),0,lift*S*max(0,sin(phase))))
   D=desired-A;d=max(1e-7,D.length);L1=(B-A).length;L2=(C-B).length
   d2=max(abs(L1-L2)+S*.003,min(L1+L2-S*.004,d));D.normalize();Q=A+D*d2
   pole=B-A;pole-=D*pole.dot(D)
   if pole.length<1e-6:pole=perp
   pole.normalize()
   along=(L1*L1-L2*L2+d2*d2)/(2*d2);height=sqrt(max(0,L1*L1-along*along));newB=A+D*along+pole*height
   q1=(B-A).normalized().rotation_difference((newB-A).normalized());q2=(C-B).normalized().rotation_difference((Q-newB).normalized())
   U=u.bone.matrix_local.to_quaternion();L=l.bone.matrix_local.to_quaternion();F=foot.bone.matrix_local.to_quaternion()
   ru=U.inverted()@q1@U;rl=L.inverted()@q1.inverted()@q2@L;rf=F.inverted()@q2.inverted()@F
   for bone,q in ((u,ru),(l,rl),(foot,rf)):bone.rotation_euler=q.to_euler('XYZ')
   return (u,l,foot)
  entries=[('walk',48,.026,.016),('run',32,.044,.025)]
  if kind=='terrapin':entries.append(('swim',42,.050,.037))
  for action,duration,step,lift in entries:
   ac=bpy.data.actions.new(id+'_independent_'+action);ao.animation_data.action=ac
   for f in range(1,duration+2,3 if duration%3==0 else 2):
    cyc=(f-1)/duration*2*pi
    for b in ao.pose.bones:b.matrix_basis.identity()
    for sg,side in ((-1,'L'),(1,'R')):
     for j,pre in ((0,'front'),(1,'hind')):
      phase=cyc+(0 if sg<0 else pi)+j*(pi*.5 if action=='walk' else pi)
      if action=='swim':phase=cyc+(0 if sg<0 else pi)+j*.3
      for bone in solve(limb_points(kind,sg,j),pre+'_'+side,phase,step,lift):bone.keyframe_insert('rotation_euler',frame=f,group=bone.name)
   tr=ao.animation_data.nla_tracks.new();tr.name=ac.name;tr.strips.new(ac.name,1,ac);tr.mute=True;ao.animation_data.action=None;actions[action]=ac.name
  actions['flee']=actions['run']
 for b in ao.pose.bones:b.matrix_basis.identity()
 bpy.context.scene.frame_set(1)
 return ao,actions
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
 groups[id]={}
 for level,tier in [(3,'MASTER'),(2,'R0'),(3,'HQ'),(1,'R1'),(0,'R2')]:
  b=B(S,level)
  if kind in ('terrapin','tortoise'):shell(b,kind,base,accent)
  else:{'sail':sail_lizard,'pangolin':pangolin,'mole':mole,'owl':owl}[kind](b,base,accent)
  ob=b.finish(id,name,tier);groups[id][tier]=ob
  if tier in ('HQ','MASTER'):ob.data.materials[0]=hqmat
  if tier=='R0':rigs[id],actions=rig(id,ob,b,kind,S);UPGRADES[id]={'added_bones':[x.name for x in rigs[id].data.bones if x.name not in ('body','head','tail','wing_L','wing_R')],'native_clips':sorted(set(actions.values())),'action_mapping':actions}
  if tier=='HQ':skin_existing(ob,b,rigs[id],kind,S)
  if tier!='MASTER':decimate(ob,{'HQ':8500,'R0':1500,'R1':460,'R2':184}[tier])
  ob.data.calc_loop_triangles();print('WETLAND_LOD',id,tier,len(ob.data.loop_triangles),flush=True)
 rows.append({'id':id,'name':name,'kind':kind,'scale':S,'triangles':{t:len(o.data.loop_triangles) for t,o in groups[id].items()},'native_clips':[tr.name for tr in rigs[id].animation_data.nla_tracks]})
preview=Path(OUT)/'preview';preview.mkdir(exist_ok=True)
for id,name,kind,S,*_ in specs:
 target=Vector((0,0,(.50 if kind=='owl' else .20)*S));cam.location=(1.8*S,-3*S,1.8*S);cam.rotation_euler=(target-cam.location).to_track_quat('-Z','Y').to_euler();cam.data.ortho_scale=(1.7 if kind=='owl' else 1.8)*S
 for la,lo,en,sz in [(key,(2*S,-3*S,3.5*S),185*S*S,2.4*S),(rim,(-1.7*S,2*S,2.5*S),135*S*S,2*S)]:
  la.location=lo;la.data.energy=en;la.data.size=sz;la.rotation_euler=(target-la.location).to_track_quat('-Z','Y').to_euler()
 for tier in ('HQ','R0','R1'):
  for a,g in groups.items():
   for t,o in g.items():o.hide_render=not(a==id and t==tier)
  scene.render.filepath=str(preview/(id+'_'+tier+'.png'));bpy.ops.render.render(write_still=True)
for a,g in groups.items():
 for t,o in g.items():o.hide_render=t!='R0';o.hide_set(t!='R0')
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT,'Priority_Wetland_001.blend'),compress=True)
def export(tiers,file):
 bpy.ops.object.select_all(action='DESELECT')
 for id,g in groups.items():
  for t,o in g.items():
   if t in tiers:o.hide_set(False);o.select_set(True)
  rigs[id].select_set(True)
  for tr in rigs[id].animation_data.nla_tracks:tr.mute=False
 bpy.ops.export_scene.gltf(filepath=os.path.join(OUT,file),export_format='GLB',use_selection=True,export_extras=True,export_vertex_color='ACTIVE',export_animation_mode='NLA_TRACKS',export_animations=True)
export(('R0','R1','R2'),'Priority_Wetland_001.glb')
export(('HQ',),'Priority_Wetland_001_HQ.glb')
json.dump({'primary_count':len(rows),'blender':bpy.app.version_string,'assets':rows,'added_gait_joints_and_native_actions':UPGRADES},open(os.path.join(OUT,'manifest.json'),'w'),indent=2)
print('FICTIONAL_WETLAND_REALISTIC_COMPLETE',len(rows))
