import bpy,bmesh,math,os,json
from mathutils import Vector,Quaternion
from math import sin,cos,pi,sqrt
from array import array
import numpy as np
OUT=os.path.dirname(os.path.abspath(__file__))
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
# All units are metres after S scale. Each species is an original silhouette,
# with biologically inspired contour changes and its own adult proportions.
# body x-axis points forward; z up. Not a recolor series.
specs=[
 # id name H body half-length,width,height,c_z,front,back, neck root + head center, skull,muzzle, leg girth, appendages
 ('PAN-000035','Aetherhorn grazer','grazer',1.10,(.67,.30,.30,.74),(.43,-.42),(.37,.92,.59,1.13),(.132,.108,.14),(.11,.10,.09),.090,(.47,.37,.25),(.20,.17,.13)),
 ('PAN-000036','Stonehoof bison','bison',1.50,(.69,.37,.35,.77),(.39,-.47),(.43,1.00,.73,.84),(.18,.16,.16),(.14,.13,.11),.105,(.25,.16,.09),(.095,.075,.055)),
 ('PAN-000037','Cloudstep antelope','antelope',1.26,(.53,.19,.22,.80),(.35,-.34),(.38,.94,.60,1.18),(.092,.065,.095),(.09,.060,.064),.049,(.52,.34,.18),(.29,.19,.105)),
 ('PAN-000038','Thundermane elk','elk',1.50,(.65,.25,.28,.79),(.43,-.44),(.42,.99,.63,1.21),(.12,.09,.13),(.13,.085,.095),.072,(.38,.22,.11),(.15,.11,.075)),
 ('PAN-000039','Mistmane yak','yak',1.27,(.69,.33,.34,.77),(.42,-.45),(.47,.92,.71,.95),(.16,.128,.145),(.12,.12,.095),.094,(.33,.31,.28),(.10,.10,.10)),
 ('PAN-000040','Rootsnout boar','boar',.80,(.67,.31,.30,.57),(.40,-.44),(.42,.66,.66,.57),(.16,.13,.14),(.17,.10,.10),.087,(.38,.24,.15),(.16,.095,.062)),
 ('PAN-000041','Bloomtail fox','fox',.52,(.59,.19,.22,.62),(.37,-.37),(.38,.74,.68,.86),(.12,.097,.12),(.16,.072,.070),.046,(.58,.26,.14),(.15,.09,.052)),
 ('PAN-000042','Frostwhisker hare','hare',.37,(.46,.24,.27,.46),(.23,-.28),(.25,.62,.42,.71),(.15,.105,.13),(.08,.07,.065),.06,(.66,.66,.62),(.33,.34,.36)),
]
# Shared physically grounded short guard-hair and horn texture with normal
# relief. Actual per-vertex species pigment remains distinct.
def natural_material(name,N):
 mat=bpy.data.materials.new(name);mat.use_nodes=True
 nd=mat.node_tree.nodes;lk=mat.node_tree.links;bs=nd.get('Principled BSDF');bs.inputs['Roughness'].default_value=.83;bs.inputs['Specular IOR Level'].default_value=.24
 U,V=np.meshgrid(np.arange(N)/N,np.arange(N)/N)
 hair=np.sin(U*2*pi*127+1.3*np.sin(V*2*pi*12)+.6*np.sin(V*2*pi*29+U*2*pi*7))
 detail=.045*hair+.028*np.sin(U*2*pi*211+1.7*np.sin(V*2*pi*17))+.021*np.cos(U*2*pi*83+V*2*pi*29)
 coarse=.049*np.sin(U*2*pi*19+2*np.sin(V*2*pi*6))*np.cos(V*2*pi*13+np.sin(U*2*pi*8))
 detail*=((U<.85)&(V<.85));coarse*=((U<.85)&(V<.85))
 C=np.clip(.86+detail+coarse,.55,1)
 RGB=np.ones((N,N,4),np.float32);RGB[:,:,:3]=C[:,:,None]
 gy,gx=np.gradient(detail);nv=np.stack((-gx*4.5,-gy*4.5,np.ones_like(gx)),axis=-1);nv/=np.linalg.norm(nv,axis=-1,keepdims=True);NR=np.ones_like(RGB);NR[:,:,:3]=nv*.5+.5
 def img(name,data,c):
  im=bpy.data.images.new(name,width=N,height=N,alpha=True);im.colorspace_settings.name=c;im.pixels.foreach_set(data.ravel());im.pack();return im
 tex=nd.new('ShaderNodeTexImage');tex.image=img(name+' albedo',RGB,'sRGB')
 vc=nd.new('ShaderNodeVertexColor');vc.layer_name='Tint';m=nd.new('ShaderNodeMixRGB');m.blend_type='MULTIPLY';m.inputs[0].default_value=1;lk.new(vc.outputs['Color'],m.inputs[1]);lk.new(tex.outputs['Color'],m.inputs[2]);lk.new(m.outputs['Color'],bs.inputs['Base Color'])
 nt=nd.new('ShaderNodeTexImage');nt.image=img(name+' normal',NR,'Non-Color');nm=nd.new('ShaderNodeNormalMap');nm.inputs['Strength'].default_value=.52;lk.new(nt.outputs['Color'],nm.inputs['Color']);lk.new(nm.outputs['Normal'],bs.inputs['Normal'])
 return mat,tex
mat,tx=natural_material('Fictional grazer natural guardhair Android',1024)
hqmat,hqtx=natural_material('Fictional grazer natural guardhair optional close',2048)
def v(p):return Vector(p)
def mix(a,b,t):return tuple(a[i]*(1-t)+b[i]*t for i in range(3))
def cl(x):return max(0,min(1,x))
def sm(x):t=cl(x);return t*t*(3-2*t)
class B:
 def __init__(self,S,level):self.S=S;self.level=level;self.n=[5,7,10,22][level];self.verts=[];self.faces=[];self.cols=[];self.w=[];self.fur=[]
 def add(self,ps,fs,col,role='body',pattern=None,fur=True):
  off=len(self.verts);self.verts.extend(tuple(v(q)*self.S) for q in ps);self.faces.extend(tuple(off+i for i in f) for f in fs)
  for i,q in enumerate(ps):
   c=pattern(q) if pattern else col;k=.97+.08*sin(29*q[0]+17*q[2]+i*.29);self.cols.append(tuple(cl(a*k) for a in c)+(1,))
  self.w.extend([role]*len(ps));self.fur.extend([fur]*len(ps))
 def ell(self,c,r,col,role='body',detail=0,pattern=None,fur=True,rot=0):
  n=max(5,self.n+detail);m=max(3,[3,4,7,13][self.level]+detail//2);ps=[(0,0,r[2])];fs=[]
  for j in range(1,m):
   t=pi*j/m
   for i in range(n):
    p=2*pi*i/n;ps.append((r[0]*sin(t)*cos(p),r[1]*sin(t)*sin(p),r[2]*cos(t)))
  end=len(ps);ps.append((0,0,-r[2]))
  for i in range(n):
   k=(i+1)%n;fs.append((0,1+i,1+k))
   for j in range(m-2):
    a=1+j*n+i;b=1+j*n+k;fs.extend([(a,a+n,b+n),(a,b+n,b)])
   fs.append((end,1+(m-2)*n+k,1+(m-2)*n+i))
  co=cos(rot);si=sin(rot);ps=[(c[0]+x*co+z*si,c[1]+y,c[2]-x*si+z*co) for x,y,z in ps]
  self.add(ps,fs,col,role,pattern,fur)
 def sweep(self,pts,rs,col,role='body',sides=None,pattern=None,fur=True,ridge=0,steps=1):
  if steps>1:
   pp=[];rr=[]
   for j in range(len(pts)-1):
    a,b=v(pts[j]),v(pts[j+1]);pre=v(pts[max(0,j-1)]);post=v(pts[min(len(pts)-1,j+2)])
    for k in range(steps):
     t=k/steps;pp.append(.5*((2*a)+(-pre+b)*t+(2*pre-5*a+4*b-post)*t*t+(-pre+3*a-3*b+post)*t*t*t))
     r1=rs[j] if isinstance(rs[j],tuple) else (rs[j],rs[j]);r2=rs[j+1] if isinstance(rs[j+1],tuple) else (rs[j+1],rs[j+1]);rr.append(tuple(r1[h]*(1-t)+r2[h]*t for h in (0,1)))
   pp.append(v(pts[-1]));r0=rs[-1] if isinstance(rs[-1],tuple) else (rs[-1],rs[-1]);rr.append(r0);pts,rs=pp,rr
  n=sides or self.n;ps=[];fs=[]
  for j,p in enumerate(pts):
   P=v(p);axis=(v(pts[min(j+1,len(pts)-1)])-v(pts[max(0,j-1)])).normalized();a=axis.cross(Vector((0,1,0)))
   if a.length<.01:a=axis.cross(Vector((0,0,1)))
   a.normalize();b=axis.cross(a).normalized();r1,r2=rs[j] if isinstance(rs[j],tuple) else (rs[j],rs[j])
   for i in range(n):
    t=2*pi*i/n;wav=1+ridge*sin(j*2.3+5*t);ps.append(P+a*cos(t)*r1*wav+b*sin(t)*r2*wav)
  for j in range(len(pts)-1):
   for i in range(n):
    a=j*n+i;b=j*n+(i+1)%n;fs.extend([(a,b,a+n),(b,b+n,a+n)])
  for j,rev in [(0,True),(len(pts)-1,False)]:
   z=len(ps);ps.append(v(pts[j]))
   for i in range(n):
    a=j*n+i;b=j*n+(i+1)%n;fs.append((z,b,a) if rev else (z,a,b))
  self.add(ps,fs,col,role,pattern,fur)
 def finish(self,name):
  fs=[f for f in self.faces if (v(self.verts[f[1]])-v(self.verts[f[0]])).cross(v(self.verts[f[2]])-v(self.verts[f[0]])).length_squared>1e-19]
  me=bpy.data.meshes.new(name+'_mesh');me.from_pydata(self.verts,[],fs);me.update()
  bm=bmesh.new();bm.from_mesh(me);bmesh.ops.recalc_face_normals(bm,faces=bm.faces);bm.to_mesh(me);bm.free()
  ca=me.color_attributes.new(name='Tint',type='BYTE_COLOR',domain='POINT');me.color_attributes.active_color=ca
  for a,c in zip(ca.data,self.cols):a.color=c
  uv=me.uv_layers.new(name='HairUV')
  for pp in me.polygons:
   pp.use_smooth=True
   for li in pp.loop_indices:
    i=me.loops[li].vertex_index;q=me.vertices[i].co/self.S
    uv.data[li].uv=(cl(.43+q.x*.22+abs(q.y)*.09),cl(.05+q.z*.56)) if self.fur[i] else (.94,.94)
  o=bpy.data.objects.new(name,me);bpy.context.collection.objects.link(o);o.data.materials.append(mat)
  return o
def core_sculpt(spec):
 id,name,kind,S,bd,legs,nh,skull,mu,girth,col,dark=spec;bx,by,bz,z=bd;fx,hx=legs;nx,nz,headx,headz=nh
 Bc=B(S,3)
 # Ribcage cross-sections, distinct shoulder/croup slope and deep belly.
 shoulder=1.52 if kind=='bison' else 1.14 if kind in ('elk','yak') else 1.
 rear=.77 if kind=='bison' else .87 if kind=='boar' else 1.15 if kind=='hare' else 1.02
 pts=[(-bx,0,z-.035),(-bx*.78,0,z),(hx,0,z+.015),(-.07,0,z),(fx,0,z+.03),(bx*.83,0,z+.04),(bx,0,z-.005)]
 rs=[(.05,.05),(bz*.72,by*.72),(bz*rear,by*.92),(bz,by),(bz*shoulder,by*1.03),(bz*.65,by*.65),(.04,.04)]
 Bc.sweep(pts,rs,col,sides=44,steps=4)
 if kind=='bison':Bc.ell((fx-.06,0,z+bz*.88),(bx*.34,by*.85,bz*.65),dark,detail=8)
 if kind=='yak':Bc.ell((fx-.10,0,z+bz*.55),(bx*.34,by*.82,bz*.45),dark,detail=6)
 # Neck is a meaningful continuous wedge, not a cylinder between balls.
 nroot=(fx-.04,0,z+.07);hpos=(headx,0,headz)
 w=skull[1]
 Bc.sweep([nroot,(nx-.06,0,(z+nz)*.5),(nx,0,nz),(headx-.035,0,headz-.04)],[(bz*.78,by*.75),(bz*.56,by*.53),(skull[2]*1.07,w*1.3),(skull[2]*.72,w*.93)],col,sides=40,steps=4)
 Bc.ell(hpos,(skull[0]*.96,skull[1]*.91,skull[2]*.90),col,detail=10,rot=-.12 if kind in ('bison','boar') else .05)
 for sg in (-1,1):
  Bc.ell((headx+skull[0]*.30,sg*skull[1]*.57,headz-skull[2]*.27),(skull[0]*.58,skull[1]*.43,skull[2]*.39),col,detail=5)
 # Sculpt muzzle and jaw differently by family: broad grazer, rooting boar, fox wedge, hare compact.
 mx=headx+skull[0]*.68
 mz=headz-skull[2]*.24
 Bc.sweep([(headx+.02,0,headz-.015),(mx,0,mz),(mx+mu[0]*.68,0,mz-.012)],[(skull[2]*.70,w*.84),(mu[2],mu[1]),(mu[2]*.68,mu[1]*.70)],col,sides=28,steps=4)
 Bc.ell((mx+mu[0]*.62,0,mz-.01),mu,col,detail=6,rot=.14)
 # Four legs in anatomically bent stance; hare has strongly muscular folded hindlegs.
 for s in (-1,1):
  for j,x in enumerate((fx,hx)):
   y=s*by*.75
   if kind=='hare':
    jointz=.18 if j==0 else .22;topz=z+.05;footx=x+.15 if j==0 else x+.03
    Bc.ell((x-.045 if j else x,y*.83,z*.85),(.16 if j else .07,girth*1.7,.19 if j else .10),col,detail=4)
    pts=[(x,y,topz),(x+(.03 if j else -.04),y,jointz),(footx,y,.06),(footx+.06,y,.045)]
   else:
    jointz=z*.45 if j else z*.56;topz=z+.035;footx=x+.05 if j else x-.035
    Bc.ell((x-.045 if j else x,y*.80,z*.88),(girth*1.7,girth*1.48,bz*.88),col,detail=5)
    pts=[(x,y,topz),(x+(.11 if j else -.03),y*.98,z*.72),(x+(-.06 if j else -.015),y,jointz),(footx,y,.14),(footx+.03,y,.060)]
   rr=[girth*1.25,girth*.83,girth*.58,girth*.62] if kind=='hare' else [girth*1.35,girth*1.06,girth*.75,girth*.48,girth*.60]
   Bc.sweep(pts,rr,col,sides=20,steps=4)
   # independently integrated cloven feet/padded toes: broad Stonehoof for terrain.
   if kind in ('fox','hare'):
    Bc.ell((footx+.025,y,.057),(girth*1.25,girth*.90,.048),col,detail=4)
   else:
    for toe in [-1,1]:Bc.ell((footx+.027,y+toe*girth*.25,.052),(girth*.82,girth*.38,.048),col,detail=4)
 # Original sculpted flowing shoulder mantle for shaggy-cold yak and storm elk.
 if kind in ('yak','elk'):
  for s in (-1,1):
   for j in range(9 if kind=='yak' else 5):
    x=(-.43+j*.11 if kind=='yak' else .21+j*.061);zz=z+.05*(1+sin(j*.9));y=s*by*.88
    Bc.sweep([(x,y,zz),(x-.025,y*1.13,zz-.17),(x-.045,y*1.10,zz-.34-.035*sin(j*1.5))],[.066,.056,.007],col,sides=18,steps=4)
 if kind=='boar':
  # Rootsnout's low dorsal bristle crest, muscular but shorter than wild boar.
  Bc.sweep([(-.46,0,z+.18),(-.16,0,z+bz),(.16,0,z+bz+.067),(.44,0,z+bz+.04)],[.017,.048,.064,.021],dark,sides=20,steps=5,ridge=.06)
 obj=Bc.finish(id+'_core_sculpt');bpy.context.view_layer.objects.active=obj
 rem=obj.modifiers.new('Anatomical union','REMESH');rem.mode='VOXEL';rem.voxel_size=S*.0105;bpy.ops.object.modifier_apply(modifier=rem.name)
 smod=obj.modifiers.new('Smooth natural contours','SMOOTH');smod.factor=.66;smod.iterations=5;bpy.ops.object.modifier_apply(modifier=smod.name)
 tri=obj.modifiers.new('Triangle source','TRIANGULATE');bpy.ops.object.modifier_apply(modifier=tri.name)
 return obj
def tier(spec,core,level,tname):
 id,name,kind,S,bd,legs,nh,skull,mu,girth,col,dark=spec;bx,by,bz,z=bd;fx,hx=legs;nx,nz,headx,headz=nh
 Bm=B(S,level);tmp=core.copy();tmp.data=core.data.copy();bpy.context.collection.objects.link(tmp);bpy.context.view_layer.objects.active=tmp
 dec=tmp.modifiers.new('Measured silhouette-preserving budget','DECIMATE');dec.ratio=min(1,[90,235,820,16500][level]/max(1,len(tmp.data.polygons)));bpy.ops.object.modifier_apply(modifier=dec.name)
 vs=[co.co/S for co in tmp.data.vertices];fs=[tuple(p.vertices) for p in tmp.data.polygons];Bm.verts=[tuple(co*S) for co in vs];Bm.faces=fs
 for co in vs:
  xx,yy,zz=co
  belly=sm((z-.03-zz)/(bz+.05));base=mix(col,mix(col,(.74,.67,.51),.55),belly*.52)
  if kind=='fox':base=mix(base,(.86,.75,.54),belly*.68);base=mix(base,dark,sm((.42-zz)/.28)*.8)
  if kind in ('bison','elk'):base=mix(base,dark,sm((xx-.04)/.45)*sm((zz-z+.20)/.32)*.61)
  if kind=='yak':base=mix(base,dark,sm((z+.12-zz)/.42)*.37)
  if kind=='hare':base=mix(base,dark,.18*sm((zz-z)/.25))
  if kind=='boar':base=mix(base,dark,.48*sm((zz-z-.10)/.22))
  if zz<.11:base=mix(base,(.08,.07,.052),.88)
  if xx>headx+skull[0]*.64 and zz<headz:base=mix(base,dark,.58)
  grain=.66+.08*sin(xx*73+zz*97)+.075*cos(yy*43-zz*84)+.10*sin(xx*9+zz*12)
  Bm.cols.append(tuple(cl(c*grain) for c in base)+(1,))
  # Core weights are smooth between torso/head in final skin, body on far tiers.
  Bm.w.append('core');Bm.fur.append(zz>.105)
 bpy.data.objects.remove(tmp,do_unlink=True)
 # Adult ears: longer on hare, triangular fox, broad grazer, rounded bison.
 for s,side in [(-1,'L'),(1,'R')]:
  root=(headx-skull[0]*.45,s*skull[1]*.76,headz+skull[2]*.61)
  length=.31 if kind=='hare' else .19 if kind=='fox' else .12 if kind=='bison' else .15
  if kind=='hare':
   pts=[root,(root[0]-.035,s*(skull[1]+.04),root[2]+length*.60),(root[0]-.08,s*(skull[1]+.055),root[2]+length)]
  else:pts=[root,(root[0]-.025,s*(skull[1]+length*.45),root[2]+length*.42),(root[0]-.07,s*(skull[1]+length*.75),root[2]+length*.73)]
  Bm.sweep(pts,[.04,.045 if kind!='hare' else .053,.006],col,'head',sides=5 if level<3 else 16,steps=1 if level<3 else 3)
  if level>=2:
   ex=(headx+skull[0]*.27,s*skull[1]*.87,headz+skull[2]*.16)
   Bm.ell(ex,(.018,.007,.015),dark,'head',detail=-5,fur=False)
   Bm.ell((ex[0]+.009,ex[1]+s*.010,ex[2]),(.010,.004,.010),(.039,.023,.009),'head',detail=-6,fur=False)
   if level==3:Bm.ell((ex[0]+.014,ex[1]+s*.015,ex[2]+.007),(.0025,.0015,.0025),(.62,.57,.48),'head',detail=-10,fur=False)
 # Distinct horns, antlers and root structures are geometry rather than palette morph.
  hornroot=(headx-skull[0]*.40,s*skull[1]*.66,headz+skull[2]*.72)
  horncol=(.54,.47,.31) if kind not in ('bison','yak') else (.37,.32,.24)
  if kind in ('grazer','bison','antelope','elk','yak'):
   if kind=='grazer':
    # Heavy spiralled outward horns reduce collision risk in herd; fictional design.
    pts=[hornroot,(hornroot[0]-.05,s*.20,hornroot[2]+.08),(hornroot[0]-.17,s*.29,hornroot[2]+.12),(hornroot[0]-.27,s*.32,hornroot[2]+.07),(hornroot[0]-.27,s*.33,hornroot[2]-.035),(hornroot[0]-.18,s*.36,hornroot[2]-.09)]
    rr=[.064,.058,.045,.030,.020,.005]
   elif kind=='bison':
    pts=[hornroot,(hornroot[0]-.035,s*.24,hornroot[2]-.025),(hornroot[0]-.07,s*.39,hornroot[2]+.02),(hornroot[0]-.10,s*.40,hornroot[2]+.19)];rr=[.071,.057,.04,.004]
   elif kind=='antelope':
    pts=[hornroot,(hornroot[0]-.065,s*.105,hornroot[2]+.12),(hornroot[0]-.13,s*.13,hornroot[2]+.24),(hornroot[0]-.14,s*.13,hornroot[2]+.40)];rr=[.032,.024,.018,.003]
   elif kind=='yak':
    pts=[hornroot,(hornroot[0]-.055,s*.25,hornroot[2]+.02),(hornroot[0]-.13,s*.40,hornroot[2]+.07),(hornroot[0]-.18,s*.48,hornroot[2]+.20),(hornroot[0]-.16,s*.49,hornroot[2]+.33)];rr=[.055,.048,.034,.022,.004]
   else:
    pts=[hornroot,(hornroot[0]-.07,s*.17,hornroot[2]+.18),(hornroot[0]-.19,s*.28,hornroot[2]+.35),(hornroot[0]-.27,s*.42,hornroot[2]+.51)];rr=[.044,.036,.027,.006]
   Bm.sweep(pts,rr,horncol,'head',sides=4 if level<2 else 6 if level==2 else 18,fur=False,ridge=.063,steps=1 if level<2 else 2 if level==2 else 4)
   if kind=='elk' and level>0:
    for k in [2] if level==1 else [1,2,3]:
     p0=pts[k];tip=(p0[0]+.11+(k*.015),p0[1]+s*.06,p0[2]+.15+.04*k)
     Bm.sweep([p0,((p0[0]+tip[0])*.50,(p0[1]+tip[1])*.50,(p0[2]+tip[2])*.50),tip],[.026,.016,.004],horncol,'head',sides=4 if level<2 else 5 if level==2 else 12,fur=False)
  if kind=='boar' and level>0:
   root=(headx+skull[0]*.7,s*mu[1]*.91,headz-skull[2]*.50)
   Bm.sweep([root,(root[0]+.055,s*(mu[1]+.05),root[2]-.035),(root[0]+.075,s*(mu[1]+.065),root[2]+.045)],[.026,.018,.003],(.64,.55,.35),'head',sides=6,fur=False,steps=2 if level>1 else 1)
  if kind in ('fox','hare') and level==3:
   for k in range(4):
    xx=headx+skull[0];yy=s*mu[1]*.8;zz=headz-skull[2]*.2+k*.008
    Bm.sweep([(xx,yy,zz),(xx+.09,s*(abs(yy)+.11),zz+(.015*k-.02))],[.0025,.0005],(.64,.60,.54),'head',sides=5,fur=False)
 # Nasal pad: short black paired nostrils sit on real muzzle geometry.
 if level>1:
  Bm.ell((headx+skull[0]*.68+mu[0]*1.43,0,headz-skull[2]*.24),(.017,mu[1]*.48,.023),dark,'head',detail=-6,fur=False)
 # Tail silhouette: fox enlarged flared seed-carrying brush, yak hanging hair, grazer compact.
 t0=(-bx*.91,0,z+.08)
 if kind=='fox':
  pts=[t0,(-bx-.15,0,z+.02),(-bx-.38,0,z-.07),(-bx-.56,.02,z-.13),(-bx-.68,.03,z-.12)]
  rr=[.05,.095,.13,.112,.009]
  Bm.sweep(pts,rr,col,'tail',sides=5 if level<2 else 8 if level==2 else 22,steps=1 if level<2 else 2 if level==2 else 5,pattern=lambda p:mix(col,(.74,.57,.36),sm((-bx-.41-p[0])/.25)))
  if level>=2:
   for j in range(3 if level==2 else 5):Bm.sweep([(-bx-.42,.035*(j-2),z-.12),(-bx-.61,.075*(j-2),z-.11),(-bx-.73,.09*(j-2),z-.09)],[.038,.031,.004],mix(col,(.74,.57,.36),.48),'tail',sides=5)
 elif kind=='hare':Bm.ell((-bx-.045,0,z+.02),(.09,.072,.08),mix(col,(.85,.82,.71),.6),'tail',detail=-2)
 elif kind=='boar':Bm.sweep([t0,(-bx-.08,0,z+.11),(-bx-.15,.04,z+.17),(-bx-.12,.08,z+.22)],[.035,.025,.018,.004],dark,'tail',sides=6)
 elif kind=='yak':Bm.sweep([t0,(-bx-.09,0,z-.04),(-bx-.11,0,z-.28),(-bx-.12,0,.22)],[.06,.09,.10,.016],dark,'tail',sides=5 if level<2 else 8 if level==2 else 18,steps=2 if level==2 else 4 if level==3 else 1)
 else:Bm.sweep([t0,(-bx-.075,0,z-.10),(-bx-.11,0,z-.24),(-bx-.13,0,z-.34)],[.045,.031,.023,.006],dark,'tail',sides=4 if level<2 else 6 if level==2 else 16,steps=1 if level<3 else 4)
 ob=Bm.finish(id+'_'+tname);ob['primary_id']=id;ob['asset_name']=name;ob['lod']=tname
 return ob,Bm
def skin_existing(spec,ob,Bm,ao):
 id,name,kind,S,bd,legs,nh,skull,mu,girth,col,dark=spec;bx,by,bz,z=bd;fx,hx=legs;nx,nz,headx,headz=nh
 groups={b.name:ob.vertex_groups.new(name=b.name) for b in ao.data.bones}
 for i,role in enumerate(Bm.w):
  co=ob.data.vertices[i].co/S;x,y,zz=co
  if role!='core':groups[role].add([i],1,'REPLACE');continue
  w={}
  # Continuous smooth blend from chest into neck and head, with actual
  # high head features rigid to skull. Limb influence gated in lower half.
  head=sm((x-(headx-skull[0]*.85))/(skull[0]*1.3))
  neck=sm((x-(fx-.03))/.27)*sm((zz-z+.035)/.30)*(1-head)
  body=max(0,1-head-neck)
  w={'body':body,'neck':neck,'head':head}
  if zz<z*.87 and abs(y)>by*.35:
   pre='front' if x>0 else 'hind';side='L' if y<0 else 'R';xleg=fx if pre=='front' else hx
   leg=sm((z*.85-zz)/(z*.38))*sm((abs(y)-by*.28)/(by*.40))*sm((.29-abs(x-xleg))/.17)
   lo=sm((z*.46-zz)/(z*.32))
   for k in w:w[k]*=(1-leg)
   toe=sm((.19-zz)/.14)
   w[pre+'_'+side]=leg*(1-lo);w[pre+'_lower_'+side]=leg*lo*(1-toe);w[pre+'_foot_'+side]=leg*lo*toe
  w=dict(sorted(((k,g) for k,g in w.items() if g>1e-5),key=lambda x:-x[1])[:4]);total=sum(w.values())
  for k,g in w.items():groups[k].add([i],g/total,'REPLACE')
 mod=ob.modifiers.new('Smooth fauna skin','ARMATURE');mod.object=ao;ob.parent=ao
def create_rig(spec,ob,Bm):
 id,name,kind,S,bd,legs,nh,skull,mu,girth,col,dark=spec;bx,by,bz,z=bd;fx,hx=legs;nx,nz,headx,headz=nh
 arm=bpy.data.armatures.new(id+'_skeleton');ao=bpy.data.objects.new(id+'_rig',arm);bpy.context.collection.objects.link(ao);bpy.context.view_layer.objects.active=ao;ao.select_set(True);bpy.ops.object.mode_set(mode='EDIT')
 def bone(n,h,t,p=None):
  b=arm.edit_bones.new(n);b.head=v(h)*S;b.tail=v(t)*S
  if p:b.parent=arm.edit_bones[p]
 bone('body',(-.25,0,z),(.25,0,z))
 bone('neck',(.27,0,z+.05),(nx,0,nz),'body');bone('head',(nx,0,nz),(headx+skull[0]*.45,0,headz),'neck')
 bone('tail',(-bx*.91,0,z+.08),(-bx-.16,0,z-.07),'body')
 for s,side in [(-1,'L'),(1,'R')]:
  for pre,x in [('front',fx),('hind',hx)]:
   y=s*by*.75;knee=(x+(-.025 if pre=='front' else -.06),y,z*.45);foot=(x+.03,y,.08)
   bone(pre+'_'+side,(x,y,z+.03),knee,'body');bone(pre+'_lower_'+side,knee,foot,pre+'_'+side)
   bone(pre+'_foot_'+side,foot,(foot[0]+.085,y,.055),pre+'_lower_'+side)
 bpy.ops.object.mode_set(mode='OBJECT');ao.select_set(False)
 skin_existing(spec,ob,Bm,ao)
 # Authored bounded idle/head turn/tail gesture clips. No terrain locomotion claim.
 for clip in ('idle','attention','tail_sway'):
  for f,t in [(1,0),(16,1),(32,0)]:
   for name in ('neck','head','tail'):
    pb=ao.pose.bones[name];pb.rotation_mode='XYZ'
    if clip=='idle':rot=(0,.05*t,0) if name=='neck' else (0,.035*t,0) if name=='head' else (0,0,.07*t)
    elif clip=='attention':rot=(0,-.08*t,0) if name=='neck' else (0,.09*t,0) if name=='head' else (0,0,0)
    else:rot=(0,0,.15*t) if name=='tail' else (0,0,0)
    pb.rotation_euler=rot;pb.keyframe_insert('rotation_euler',frame=f)
  ac=ao.animation_data.action;ac.name=id+'_'+clip;tr=ao.animation_data.nla_tracks.new();tr.name=ac.name;tr.strips.new(ac.name,1,ac);tr.mute=True;ao.animation_data.action=None
 # Actual independently articulated gait. Historical gesture clips retain exact
 # names and old joint rest matrices; foot joints are additive.
 def angle_wrap(x):
  while x>pi:x-=2*pi
  while x<-pi:x+=2*pi
  return x
 def solve(pre,side,phase,step,lift):
  u=ao.pose.bones[pre+'_'+side];l=ao.pose.bones[pre+'_lower_'+side];foot=ao.pose.bones[pre+'_foot_'+side]
  A=u.bone.head_local;B=u.bone.tail_local;C=l.bone.tail_local
  x=B.x-A.x;z=B.z-A.z;xx=C.x-B.x;zz=C.z-B.z
  L1=math.hypot(x,z);L2=math.hypot(xx,zz)
  r1=math.atan2(z,x);r2=math.atan2(zz,xx);restbend=angle_wrap(r2-r1)
  X=C.x-A.x+S*step*cos(phase);Z=C.z-A.z+S*lift*max(0,sin(phase))
  dis=max(1e-7,math.hypot(X,Z));clamped=max(abs(L1-L2)+S*.008,min(L1+L2-S*.006,dis));X*=clamped/dis;Z*=clamped/dis
  bend=(1 if restbend>=0 else -1)*math.acos(max(-1,min(1,(clamped*clamped-L1*L1-L2*L2)/(2*L1*L2))))
  shoulder=math.atan2(Z,X)-math.atan2(L2*sin(bend),L1+L2*cos(bend));a=angle_wrap(shoulder-r1);bb=angle_wrap(bend-restbend)
  for bone,angle in ((u,-a),(l,-bb),(foot,a+bb)):
   axis=bone.bone.matrix_local.to_3x3().inverted()@Vector((0,1,0));bone.rotation_mode='XYZ';bone.rotation_euler=Quaternion(axis.normalized(),angle).to_euler('XYZ')
  return (u,l,foot)
 for action_label,duration,step,lift in (('walk',48,.040,.022),('run',32,.065,.038)):
  for tr in ao.animation_data.nla_tracks:tr.mute=True
  ac=bpy.data.actions.new(id+'_independent_'+action_label);ao.animation_data.action=ac
  for f in range(1,duration+2,4):
   cyc=2*pi*(f-1)/duration
   for k in ao.pose.bones:k.matrix_basis.identity()
   for side,j in (('L',0),('R',1)):
    for pre,p in (('front',0),('hind',1)):
     phase=cyc+(j*pi+p*.5*pi if action_label=='walk' else (j+p)*pi)
     if kind=='hare':phase=cyc+j*.18+(0 if p else pi*.75)
     bones=solve(pre,side,phase,step*(1.2 if kind=='hare' else 1),lift*(1.35 if kind=='hare' else 1))
     for bone in bones:bone.keyframe_insert('rotation_euler',frame=f,group=bone.name)
   for bn,angle in [('neck',.035*sin(cyc)),('tail',.07*sin(cyc+.4))]:
    k=ao.pose.bones[bn];k.rotation_euler=(0,angle,0);k.keyframe_insert('rotation_euler',frame=f)
  tr=ao.animation_data.nla_tracks.new();tr.name=ac.name;tr.strips.new(ac.name,1,ac);tr.mute=True;ao.animation_data.action=None
 for k in ao.pose.bones:k.matrix_basis.identity()
 for tr in ao.animation_data.nla_tracks:tr.mute=True
 bpy.context.scene.frame_set(1);return ao
scene=bpy.context.scene;scene.render.engine='CYCLES';scene.cycles.samples=16;scene.cycles.use_denoising=False;scene.render.resolution_x=460;scene.render.resolution_y=460;scene.render.resolution_percentage=100;scene.render.image_settings.file_format='PNG';scene.render.film_transparent=True
scene.world.use_nodes=True;scene.world.node_tree.nodes.get('Background').inputs['Color'].default_value=(.63,.66,.73,1);scene.world.node_tree.nodes.get('Background').inputs['Strength'].default_value=.65;scene.view_settings.view_transform='AgX'
bpy.ops.object.light_add(type='AREA');key=bpy.context.object;bpy.ops.object.light_add(type='AREA');rim=bpy.context.object
bpy.ops.object.camera_add();cam=bpy.context.object;cam.data.type='ORTHO';scene.camera=cam
groups={};rigs={};rows=[];UPGRADES={}
for spec in specs:
 id,name,kind,S,*_=spec;core=core_sculpt(spec);groups[id]={}
 for level,t in [(3,'MASTER'),(2,'R0'),(3,'HQ'),(1,'R1'),(0,'R2')]:
  ob,bdata=tier(spec,core,level,t);groups[id][t]=ob
  if t in ('HQ','MASTER'):ob.data.materials[0]=hqmat
  if t=='R0':rigs[id]=create_rig(spec,ob,bdata)
  if t=='HQ':
   skin_existing(spec,ob,bdata,rigs[id])
   bpy.context.view_layer.objects.active=ob;ob.select_set(True)
   mod=ob.modifiers.new('Optional close Android scalable LOD','DECIMATE');mod.ratio=min(1,8460/max(1,len(ob.data.polygons)));ob.modifiers.move(len(ob.modifiers)-1,0);bpy.ops.object.modifier_apply(modifier=mod.name)
   for vtx in ob.data.vertices:
    w=sorted([(g.group,g.weight) for g in vtx.groups if g.weight>1e-6],key=lambda x:-x[1])[:4];tot=sum(x[1] for x in w);assert tot>0
    for g in list(vtx.groups):ob.vertex_groups[g.group].remove([vtx.index])
    for j,w0 in w:ob.vertex_groups[j].add([vtx.index],w0/tot,'REPLACE')
   ob.data.update();ob.select_set(False)
  ob.data.validate(verbose=False,clean_customdata=False);ob.data.update()
 UPGRADES[id]={'added_bones':[n for n in [b.name for b in rigs[id].data.bones] if '_foot_' in n],'native_clips':[id+'_independent_walk',id+'_independent_run'],'action_mapping':{'walk':id+'_independent_walk','run':id+'_independent_run','flee':id+'_independent_run'}}
 bpy.data.objects.remove(core,do_unlink=True)
 rows.append({'id':id,'name':name,'kind':kind,'scale':S,'triangles':{t:len(o.data.polygons) for t,o in groups[id].items()},'bones':len(rigs[id].data.bones),'clips':5,'native_clips':[tr.name for tr in rigs[id].animation_data.nla_tracks],'limits':'Anatomically independent native walk/run/escape gait plus prior gestures; no terrain IK or gameplay.'})
from pathlib import Path
preview=Path(OUT)/'preview';preview.mkdir(exist_ok=True)
for spec in specs:
 id,name,kind,S,*_=spec
 target=Vector((0,0,.59*S))
 for la,lo,en,sz in [(key,(2*S,-3*S,3.5*S),185*S*S,2.4*S),(rim,(-1.7*S,2*S,2.5*S),135*S*S,2*S)]:
  la.location=lo;la.data.energy=en;la.data.size=sz;la.rotation_euler=(target-la.location).to_track_quat('-Z','Y').to_euler()
 cam.location=(2.4*S,-4*S,2.2*S);cam.rotation_euler=(target-cam.location).to_track_quat('-Z','Y').to_euler();cam.data.ortho_scale=3.05*S if kind=='elk' else 2.55*S if kind in ('fox','yak','bison') else 2.35*S
 for tier_name in ('HQ','R0','R1'):
  for aid,g in groups.items():
   for t,o in g.items():o.hide_render=not(aid==id and t==tier_name)
  scene.render.filepath=str(preview/(id+'_'+tier_name+'.png'));bpy.ops.render.render(write_still=True)
for g in groups.values():
 for t,o in g.items():o.hide_render=t!='R0';o.hide_set(t!='R0')
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT,'Priority_Fictional_Grazers_001.blend'),compress=True)
def export(tiers,file):
 bpy.ops.object.select_all(action='DESELECT')
 for id,g in groups.items():
  for t,o in g.items():
   if t in tiers:o.hide_set(False);o.select_set(True)
  rigs[id].select_set(True)
  for tr in rigs[id].animation_data.nla_tracks:tr.mute=False
 bpy.ops.export_scene.gltf(filepath=os.path.join(OUT,file),export_format='GLB',use_selection=True,export_extras=True,export_vertex_color='ACTIVE',export_animation_mode='NLA_TRACKS',export_animations=True)
export(('R0','R1','R2'),'Priority_Fictional_Grazers_001.glb')
export(('HQ',),'Priority_Fictional_Grazers_001_HQ.glb')
json.dump({'primary_count':len(rows),'blender':bpy.app.version_string,'assets':rows,'added_gait_joints_and_native_actions':UPGRADES},open(os.path.join(OUT,'manifest.json'),'w'),indent=2)
print('FICTIONAL_GRAZER_REALISTIC_COMPLETE',len(rows))
