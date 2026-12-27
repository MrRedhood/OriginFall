"""Original realistic real-wild-adult avian revision.
Continuous anatomically profiled head/neck/body, feathered closed wing/flight
coverts, species-specific beaks, feet and eye proportions. Retains original
canonical bind bases and all native action names for presenter compatibility.
"""
import bpy,bmesh,math,sys,json
from pathlib import Path
from mathutils import Vector
import numpy as np
from math import sin,cos,pi,sqrt
ROOT=Path(__file__).resolve().parent
SRC=Path(sys.argv[sys.argv.index('--')+1]).resolve()
bpy.ops.wm.open_mainfile(filepath=str(SRC));scene=bpy.context.scene;scene.unit_settings.system='METRIC'
rigs={x.name.split('_')[0]:x for x in bpy.data.objects if x.type=='ARMATURE'}
bind={a:{b.name:[list(x) for x in b.matrix_local] for b in r.data.bones} for a,r in rigs.items()}
tracks={a:[t.name for t in r.animation_data.nla_tracks] for a,r in rigs.items()}
for o in list(bpy.data.objects):
 if o.type=='MESH' and o.name.split('_')[0] in rigs:bpy.data.objects.remove(o,do_unlink=True)
 elif o.type in ('LIGHT','CAMERA'):bpy.data.objects.remove(o,do_unlink=True)
for C in (bpy.data.meshes,bpy.data.materials,bpy.data.images):
 for o in list(C):
  if o.users==0:C.remove(o)
# name,kind,adult height scale, body bx/by/bz/z, neck and skull center, head radii,
# dark plumage, pale plumage, wing tone, bill tone, leg tone, tail length.
SPECS=[
('FAU-000057','Vulture','vulture',.82,(.47,.285,.26,.54),(.31,.75,.47,1.00),(.105,.080,.106),(.10,.075,.052),(.44,.37,.26),(.075,.063,.048),(.35,.30,.19),(.40,.36,.27),.29),
('FAU-000058','Eagle','eagle',.77,(.46,.245,.273,.52),(.26,.68,.43,.80),(.144,.095,.100),(.095,.050,.022),(.80,.81,.77),(.070,.040,.020),(.71,.47,.060),(.67,.45,.09),.28),
('FAU-000059','Falcon','falcon',.46,(.40,.178,.21,.51),(.24,.65,.40,.77),(.117,.090,.099),(.15,.19,.23),(.64,.61,.50),(.105,.15,.18),(.23,.19,.10),(.62,.45,.10),.49),
('FAU-000060','Owl','owl',.47,(.28,.275,.33,.51),(.11,.77,.23,.90),(.18,.18,.175),(.30,.19,.11),(.73,.65,.48),(.23,.14,.082),(.25,.20,.125),(.36,.29,.19),.22),
('FAU-000061','Raven','raven',.53,(.43,.205,.25,.55),(.25,.73,.44,.96),(.137,.105,.113),(.021,.026,.032),(.075,.086,.105),(.020,.024,.030),(.018,.017,.016),(.048,.046,.041),.45),
('FAU-000063','Parrot','parrot',.39,(.29,.19,.28,.62),(.18,.81,.33,1.02),(.145,.115,.144),(.12,.34,.070),(.27,.51,.10),(.068,.23,.090),(.22,.16,.10),(.25,.23,.19),.54),
('FAU-000064','Toucan','toucan',.50,(.38,.20,.259,.51),(.28,.73,.43,.86),(.124,.11,.12),(.024,.029,.028),(.78,.79,.71),(.018,.020,.017),(.77,.43,.035),(.13,.19,.19),.26),
('FAU-000065','Hummingbird','hummingbird',.095,(.24,.125,.165,.29),(.19,.42,.28,.57),(.082,.074,.086),(.035,.27,.13),(.45,.47,.33),(.065,.14,.09),(.033,.029,.021),(.074,.071,.061),.30),
('FAU-000066','Woodpecker','woodpecker',.24,(.31,.17,.26,.60),(.22,.81,.40,1.01),(.105,.090,.109),(.034,.041,.045),(.72,.71,.62),(.065,.069,.060),(.21,.19,.15),(.16,.15,.13),.38),
('FAU-000067','Swan','swan',1.05,(.48,.27,.24,.39),(.35,.84,.40,1.17),(.105,.088,.110),(.75,.77,.73),(.87,.86,.80),(.65,.69,.65),(.75,.36,.047),(.045,.050,.044),.18),
('FAU-000070','Flamingo','flamingo',1.10,(.34,.18,.17,.68),(.25,1.02,.40,1.29),(.075,.064,.081),(.64,.34,.32),(.83,.60,.54),(.63,.26,.25),(.51,.33,.26),(.56,.25,.22),.13),
('FAU-000071','Pelican','pelican',1.03,(.46,.255,.25,.52),(.30,.85,.46,1.03),(.124,.097,.115),(.60,.62,.56),(.85,.83,.74),(.30,.31,.27),(.65,.42,.15),(.30,.30,.24),.23),
('FAU-000072','Seagull','seagull',.46,(.42,.20,.25,.55),(.25,.76,.43,.94),(.115,.092,.106),(.31,.36,.39),(.83,.83,.77),(.32,.36,.38),(.64,.45,.06),(.49,.36,.27),.26),
('FAU-000074','Penguin','penguin',.71,(.25,.215,.43,.49),(.07,.87,.15,1.03),(.114,.097,.115),(.018,.025,.030),(.78,.80,.75),(.030,.043,.045),(.44,.21,.045),(.070,.065,.059),.12),
]
assert set(rigs)=={s[0] for s in SPECS}
def clamp(x):return np.clip(x,0,1)
def sm(q):q=max(0,min(1,float(q)));return q*q*(3-2*q)
def smooth(a,b,x):
 t=clamp((x-a)/(b-a));return t*t*(3-2*t)
def mix(a,b,t):return np.asarray(a)*(1-np.asarray(t)[...,None])+np.asarray(b)*np.asarray(t)[...,None]
def atlas(n):
 tile=n//4;rgb=np.ones((n,n,4),np.float32);normal=np.empty_like(rgb);normal[:]=(.5,.5,1,1)
 U,V=np.meshgrid(np.linspace(0,1,tile,dtype=np.float32),np.linspace(0,1,tile,dtype=np.float32))
 for i,(aid,name,kind,H,body,nh,hr,dark,pale,wing,bill,leg,tail) in enumerate(SPECS):
  # Body U 0-.56 (rump to face along anatomical centerline), V angular.
  # Wing/feather U .58-.75, bill .77-.84, feet .86-.91, eye/swatches .93-.98.
  t=clamp(U/.56);dorsal=np.sin(2*pi*V);vent=smooth(-.12,-.78,dorsal)
  col=mix(dark,pale,vent*.78)
  if kind=='eagle':col=mix(col,(.84,.83,.77),smooth(.74,.84,t))
  elif kind=='vulture':
   col=mix(col,(.43,.39,.32),smooth(.78,.91,t))
   collar=np.exp(-((t-.75)/.045)**2);col=mix(col,(.56,.49,.38),collar*.67)
  elif kind=='falcon':
   bars=(.5+.5*np.sin(t*2*pi*21+2*np.sin(V*2*pi*8)))
   col=mix(col,(.095,.12,.14),vent*bars*.28)
   cheek=smooth(.82,.94,t)*smooth(.70,.99,np.abs(np.cos(2*pi*V)))*smooth(.32,-.28,dorsal)
   col=mix(col,(.045,.046,.048),cheek*.72)
  elif kind=='owl':
   fleck=np.sin(t*2*pi*29+np.sin(V*2*pi*11))*np.cos(V*2*pi*24+np.cos(t*2*pi*9))
   col=mix(col,pale,.18+.20*smooth(.1,.7,fleck))
   col=mix(col,(.67,.61,.48),smooth(.84,.96,t)*.45)
  elif kind=='raven':col=mix(col,(.058,.081,.106),.13+.10*np.sin(t*10+V*18)**2)
  elif kind=='toucan':col=mix(col,pale,smooth(.58,.80,t)*smooth(.18,-.42,dorsal)*.95)
  elif kind=='hummingbird':
   throat=smooth(.72,.84,t)*smooth(.10,-.55,dorsal)
   col=mix(col,(.37,.045,.035),throat*.88)
  elif kind=='woodpecker':
   col=mix(col,pale,smooth(.55,-.1,dorsal)*.67)
   col=mix(col,(.46,.035,.025),smooth(.87,.96,t)*smooth(.05,.80,dorsal))
   flecks=(np.cos(t*2*pi*17)*np.cos(V*2*pi*15)>.52)
   col=mix(col,pale,np.float32(flecks)*smooth(.05,.50,dorsal)*.45)
  elif kind in ('swan','pelican','seagull'):
   col=mix(col,pale,.70+.15*vent)
  elif kind=='flamingo':col=mix(col,(.87,.64,.58),.40+.25*vent)
  elif kind=='penguin':
   # In upright path, V dorsal sin corresponds back/forward depending tangent.
   # Front white chest, black back; clean softly edged boundary.
   white=smooth(-.08,-.38,dorsal)*smooth(.79,.66,t)
   col=mix(dark,pale,white)
   face=smooth(.88,.95,t)*smooth(-.15,-.55,dorsal)
   col=mix(col,(.78,.80,.75),face*.36)
  # Feather barb field: fine staggered coverts with realistic slight edge shadows.
  rows=V*22;ry=rows-np.floor(rows);fx=(U*39+.5*(np.floor(rows)%2))%1-.5
  width=.46*(np.sin(pi*(.13+.83*ry))**.7)
  outline=np.exp(-((np.abs(fx)-width)/.045)**2);shaft=np.exp(-(fx/.04)**2)
  barb=np.sin(2*pi*(ry*9-3*abs(fx)+.23*np.sin(np.floor(rows)*3+np.floor(U*92))))
  rel=.035*barb-.16*outline+.075*shaft + .085*(ry-.5)
  if kind=='vulture':rel*=1-smooth(.78,.90,t)*.80
  col=np.clip(col+rel[...,None],.004,.95)
  # Actual individual layered wing feather tiles. UV maps each blade from root to tip.
  feather=(U>=.58)&(U<.755)
  ft=clamp((U-.58)/.175);fv=V-.5;split=.045*np.cos(2*pi*(V*9-ft*25))-.12*np.exp(-((abs(fv)-.45)/.07)**2)+.10*np.exp(-(fv/.04)**2)
  fw=mix(wing,np.asarray(wing)*.34,smooth(.77,.99,ft)*.40)
  if kind in ('falcon','owl','woodpecker'):
   fw=mix(fw,pale,(.10+.28*(.5+.5*np.sin(ft*2*pi*(6 if kind=='falcon' else 5))))*(1-smooth(.46,.50,np.abs(fv))))
  if kind in ('seagull','flamingo','pelican'):
   fw=mix(fw,(.025,.029,.029),smooth(.56,.91,ft)*.75)
  if kind=='swan':fw=mix(fw,(.86,.85,.79),.35)
  fw=np.clip(fw+split[...,None]+(.006*np.exp(-(fv/.025)**2))[...,None],.004,.95)
  col=np.where(feather[...,None],fw,col)
  # Bill swatch axial position across U: tip dark for raptors/flamingo etc.
  bt=clamp((U-.77)/.07);bcol=np.broadcast_to(np.asarray(bill),col.shape).copy()
  if kind in ('falcon','flamingo','toucan','pelican'):
   bcol=mix(bcol,(.033,.025,.018),smooth(.65,.96,bt)*(.90 if kind!='pelican' else .22))
  if kind=='swan':bcol=mix(bcol,(.018,.022,.020),smooth(.25,.03,bt))
  if kind=='seagull':
   spot=np.exp(-((bt-.84)/.10)**2-((V-.28)/.14)**2);bcol=mix(bcol,(.58,.05,.025),spot*.9)
  col=np.where(((U>=.77)&(U<.845))[...,None],bcol,col)
  # Tarsus scales / bare feet, subtle relief.
  squama=.015*np.cos(V*2*pi*34+np.sin(U*2*pi*36))
  lcol=np.clip(np.asarray(leg)+squama[...,None],.004,.95)
  col=np.where(((U>=.855)&(U<.92))[...,None],lcol,col)
  col=np.where(((U>=.93)&(V<.45))[...,None],np.array((.008,.007,.005)),col)
  col=np.where(((U>=.93)&(V>=.45)&(V<.72))[...,None],np.array((.16,.10,.045)),col)
  col=np.where(((U>=.93)&(V>=.72))[...,None],np.array((.61,.52,.35)),col)
  # Normal from microfeather/scale relief, kept modest on tiny screens.
  rel=np.where(feather,split,rel);rel=np.where((U>=.77)&(U<.845),rel*.12,rel);rel=np.where((U>=.855)&(U<.92),squama,rel)
  gy,gx=np.gradient(rel);nv=np.stack((-gx*2.8,-gy*2.8,np.ones_like(gx)),axis=-1);nv/=np.linalg.norm(nv,axis=-1,keepdims=True)
  neutral=np.clip(.86+rel, .43,1.);row,co=divmod(i,4);rgb[row*tile:(row+1)*tile,co*tile:(co+1)*tile,:3]=neutral[...,None];normal[row*tile:(row+1)*tile,co*tile:(co+1)*tile,:3]=nv*.5+.5
 return rgb,normal
def mat(name,n):
 R,N=atlas(n);imgs=[]
 for suffix,data,cspace in [('albedo',R,'sRGB'),('normal',N,'Non-Color')]:
  im=bpy.data.images.new(name+'_'+suffix,n,n,alpha=True);im.colorspace_settings.name=cspace;im.pixels.foreach_set(data.reshape(-1));im.pack();imgs.append(im)
 m=bpy.data.materials.new(name);m.use_nodes=True;nd=m.node_tree.nodes;lk=m.node_tree.links;b=nd.get('Principled BSDF');b.inputs['Roughness'].default_value=.79;b.inputs['Specular IOR Level'].default_value=.28
 t=nd.new('ShaderNodeTexImage');t.image=imgs[0];vc=nd.new('ShaderNodeVertexColor');vc.layer_name='AnatomicalTint';mul=nd.new('ShaderNodeMixRGB');mul.blend_type='MULTIPLY';mul.inputs[0].default_value=1;lk.new(t.outputs['Color'],mul.inputs[1]);lk.new(vc.outputs['Color'],mul.inputs[2]);lk.new(mul.outputs['Color'],b.inputs['Base Color']);t=nd.new('ShaderNodeTexImage');t.image=imgs[1];nm=nd.new('ShaderNodeNormalMap');nm.inputs['Strength'].default_value=.65;lk.new(t.outputs['Color'],nm.inputs['Color']);lk.new(nm.outputs['Normal'],b.inputs['Normal'])
 return m
MOBILE=mat('Wild adult feather skin — Android atlas',1024);HQMAT=mat('Wild adult feather skin — optional close',2048)
def tileuv(i,u,v):
 row,col=divmod(i,4);m=.006;return ((col+m+u*(1-2*m))/4,(row+m+v*(1-2*m))/4)
def interp_path(P,steps):
 out=[]
 for j in range(len(P)-1):
  A=P[max(j-1,0)];B=P[j];C=P[j+1];D=P[min(j+2,len(P)-1)]
  for k in range(steps):
   t=k/steps;Q=[]
   for l in range(4):
    v=.5*(2*B[l]+(-A[l]+C[l])*t+(2*A[l]-5*B[l]+4*C[l]-D[l])*t*t+(-A[l]+3*B[l]-3*C[l]+D[l])*t*t*t)
    # keep width and radial height within cross-sectional envelope.
    Q.append(v if l<2 else max(.003,min(max(B[l],C[l]),max(min(B[l],C[l]),v))))
   out.append(tuple(Q))
 out.append(P[-1]);return out
def raw_tube(P,name='body'):
 Q=interp_path(P,7);n=64;v=[];f=[]
 for j,(x,z,wr,hr) in enumerate(Q):
  a=Q[max(j-1,0)];b=Q[min(j+1,len(Q)-1)];tangent=Vector((b[0]-a[0],0,b[1]-a[1])).normalized()
  up=Vector((-tangent.z,0,tangent.x))
  for k in range(n):
   th=2*pi*k/n;v.append(tuple(Vector((x,0,z))+Vector((0,wr*cos(th),0))+up*(hr*sin(th))))
 for j in range(len(Q)-1):
  for k in range(n):
   k1=(k+1)%n;f.append((j*n+k,j*n+k1,(j+1)*n+k1,(j+1)*n+k))
 f.append(tuple(reversed(range(n))));f.append(tuple(range((len(Q)-1)*n,len(Q)*n)))
 me=bpy.data.meshes.new(name);me.from_pydata(v,[],f);me.update();o=bpy.data.objects.new(name,me);scene.collection.objects.link(o);return o
def raw_ell(c,r,name):
 bpy.ops.mesh.primitive_uv_sphere_add(segments=56,ring_count=32,location=c)
 o=bpy.context.object;o.name=name;o.scale=r;bpy.ops.object.transform_apply(location=True,rotation=True,scale=True);return o
def create_union(spec):
 aid,name,kind,H,bd,nh,hr,*_=spec;bx,by,bz,z=bd;nx,nz,hx,hz=nh;rx,ry,rz=hr
 if kind=='penguin':
  trunk=raw_tube([(-.09,z-bz*.91,.055,.07),(-.10,z-bz*.60,by*.72,bz*.45),(-.08,z-.14,by*.98,bz*.50),(-.03,z+.09,by,bz*.59),(.025,z+.30,by*.63,bz*.30),(.067,nz-.05,ry*.85,rz*.65)],'upright streamlined torso')
 else:
  trunk=raw_tube([(-bx*1.03,z+.025,.019,.026),(-bx*.85,z+.012,by*.58,bz*.65),(-bx*.53,z,by*.91,bz*.96),(-bx*.11,z,by,bz),(.25*bx,z+.024,by*.95,bz*.95),(.61*bx,z+.06,by*.76,bz*.76),(.82*bx,z+.08,by*.45,bz*.51)],'continuous tapered ribcage')
 flesh=[trunk]
 if kind in ('swan','flamingo'):
  W=ry*(.57 if kind=='swan' else .43)
  path=[(.56*bx,z+.16,by*.39,bz*.53),(.71*bx,z+.24,W*1.42,W*1.38),(.31,z+.36,W*1.14,W*1.12),(nx-.11,nz-.18,W*.81,W*.88),(nx-.064,nz-.016,W*.88,W*.92),(hx-.065,hz-.08,W*1.20,W*1.15),(hx-.01,hz-.018,ry*.70,rz*.70)]
 elif kind=='vulture':
  path=[(.38*bx,z+.15,by*.48,bz*.57),(nx-.05,nz-.17,ry*.97,rz*1.21),(nx+.02,nz,ry*.56,rz*.64),(hx-.055,hz-.05,ry*.65,rz*.68),(hx-.012,hz-.012,ry*.83,rz*.79)]
 elif kind=='owl':
  path=[(.16*bx,z+.10,by*.68,bz*.69),(nx-.04,nz-.09,ry*.96,rz*.96),(hx-.04,hz-.04,ry*.98,rz*.92)]
 else:
  path=[(.34*bx,z+.13,by*.52,bz*.60),(nx-.04,nz-.125,ry*.95,rz*1.12),(hx-.075,hz-.076,ry*.88,rz*.91),(hx-.015,hz-.016,ry*.86,rz*.92)]
 flesh.append(raw_tube(path,'naturally curved neck'))
 # Body/neck/head overlap and are unified before any LOD reduction; no disjoint
 # intersecting bulges or black rings at chest/neck joins.
 flesh.append(raw_ell((hx,hz*0,hz),(rx,ry,rz),'skull volume'))
 # Above centers use actual lateral coordinate zero.
 if kind in ('eagle','falcon','owl','vulture','parrot','raven','woodpecker'):
  for sign in (-1,1):
   flesh.append(raw_ell((.015,sign*by*.50,z-bz*.53),(bx*.17,by*.28,bz*.43),'feathered upper shank'))
 bpy.ops.object.select_all(action='DESELECT')
 for o in flesh:o.select_set(True)
 bpy.context.view_layer.objects.active=trunk;bpy.ops.object.join();body=bpy.context.object
 body.name=aid+'_union_temp';body.data.remesh_voxel_size=.0085
 bpy.ops.object.voxel_remesh()
 m=body.modifiers.new('Natural anatomical smooth union','SMOOTH');m.factor=.56;m.iterations=6;bpy.ops.object.modifier_apply(modifier=m.name)
 m=body.modifiers.new('Source triangle topology','TRIANGULATE');bpy.ops.object.modifier_apply(modifier=m.name)
 return body
def anatomically_weight(p,s):
 _,_,kind,H,bd,nh,hr,*_=s;bx,by,bz,z=bd;nx,nz,hx,hz=nh;rx,ry,rz=hr
 # Head retains full skin on upper skull; neck/chest transition smooth.
 d=((p.x-hx)/max(rx,.01))**2+((p.y)/max(ry,.01))**2+((p.z-hz)/max(rz,.01))**2
 head=sm((2.55-d)/1.65)*sm((p.z-(hz-rz*1.08))/(rz*.67))
 if kind=='owl':head=max(head,sm((p.z-(hz-rz*.80))/(rz*.58)))
 neck=sm((p.z-(z+bz*.28))/max(.15,(hz-z-bz*.28)*.65))*sm((p.x-bx*.05)/max(.12,bx*.65))
 neck=max(neck,head)
 return {'body':1-neck,'neck':neck*(1-head),'head':neck*head}
def append_union(B,body,s):
 temp=body.copy();temp.data=body.data.copy();scene.collection.objects.link(temp);bpy.context.view_layer.objects.active=temp;temp.select_set(True)
 target=[82,205,680,3600,10**9][B.lv]
 if len(temp.data.polygons)>target:
  m=temp.modifiers.new('Core silhouette budget','DECIMATE');m.ratio=target/len(temp.data.polygons)*.997;bpy.ops.object.modifier_apply(modifier=m.name)
 temp.data.calc_loop_triangles();off=len(B.v);pts=[v.co.copy() for v in temp.data.vertices];B.v.extend(tuple(p*B.S) for p in pts);B.w.extend(anatomically_weight(p,s) for p in pts)
 _,_,kind,H,bd,nh,hr,*_=s;bx,by,bz,z=bd;nx,nz,hx,hz=nh
 def uv(p):return (.02+.52*max(0,min(1,(p.x+bx)/(hx+hr[0]+bx))),math.atan2(p.z-z,p.y)%(2*pi)/(2*pi))
 for tri in temp.data.loop_triangles:
  vv=tuple(tri.vertices);B.tri(*(off+i for i in vv),[uv(pts[i]) for i in vv])
 bpy.data.objects.remove(temp,do_unlink=True)
def pigment(p,rigweights,slot,s):
 aid,name,kind,H,bd,nh,hr,dark,pale,wing,bill,leg,tail=s;bx,by,bz,z=bd;nx,nz,hx,hz=nh;rx,ry,rz=hr
 U,V=slot
 if U>=.93:
  return ((.008,.007,.005) if V<.45 else (.28,.16,.055) if V<.72 else (.66,.57,.39))
 if U>=.855:return tuple(leg)
 if U>=.77:
  t=sm((U-.77)/.07);col=np.asarray(bill)
  if kind in ('falcon','flamingo','toucan','pelican'):
   val=sm((t-.66)/.30)*(.9 if kind!='pelican' else .20);col=mix(col,(.028,.021,.016),val)
  if kind=='swan':col=mix(col,(.018,.022,.019),sm((.25-t)/.25))
  return tuple(col)
 if U>=.58:
  col=np.asarray(wing);t=sm((U-.58)/.175)
  if rigweights.get('tail',0)>.5 and kind=='eagle':col=np.asarray((.82,.81,.75))
  if kind in ('falcon','owl','woodpecker'):
   band=.12+.17*sin(t*2*pi*5)**2;col=mix(col,pale,band)
  if kind in ('seagull','flamingo','pelican'):col=mix(col,(.023,.027,.027),sm((t-.58)/.4)*.73)
  return tuple(col)
 hw=rigweights.get('head',0);nw=rigweights.get('neck',0)
 belly=sm((z+.02-p.z)/max(.12,bz*.9))*sm((p.x+bx*.35)/max(.12,bx*.82))
 col=np.asarray(dark)
 if kind=='eagle':col=mix(col,(.83,.82,.77),sm((hw+nw*.42-.35)/.43))
 elif kind=='vulture':
  col=mix(col,(.39,.36,.29),sm((nw+hw-.34)/.50))
  col=mix(col,(.53,.47,.35),sm((nw-.14)/.24)*sm((.66-nw)/.23)*.66)
 elif kind=='falcon':
  col=mix(col,pale,belly*.88)
  col=mix(col,(.10,.12,.14),belly*(.12+.22*sin(p.z*89+p.x*14)**2))
  if hw>.62 and abs(p.y)>.05:col=mix(col,(.06,.066,.073),sm((hz+.04-p.z)/.12)*.48)
 elif kind=='owl':
  col=mix(col,pale,.18+belly*.45+.10*sin(p.x*51+p.z*45)*cos(p.y*61))
 elif kind=='raven':
  col=mix(col,(.073,.093,.115),.14+.07*sin(p.z*51+p.x*14)**2)
 elif kind=='toucan':
  front=sm((p.x-.12)/.20)*sm((p.z-z+.08)/.24)*sm((hz+.08-p.z)/.18);col=mix(col,pale,front*.94)
 elif kind=='hummingbird':
  col=mix(col,pale,belly*.42);throat=sm((p.x-.17)/.12)*sm((hz-.015-p.z)/.10)*sm((p.z-z)/.14);col=mix(col,(.44,.045,.035),throat*.85)
 elif kind=='woodpecker':
  col=mix(col,pale,belly*.86);col=mix(col,(.49,.026,.017),hw*sm((p.z-hz+.025)/.07))
 elif kind in ('swan','pelican','seagull'):
  col=mix(col,pale,.75+.13*belly)
 elif kind=='flamingo':col=mix(col,(.87,.64,.58),.36+.23*belly)
 elif kind=='penguin':
  white=sm((p.x-.035)/.13)*sm((hz-.12-p.z)/.10)
  col=mix(col,pale,white)
 else:col=mix(col,pale,belly*.25)
 grain=.025*sin(p.x*157+p.y*117+p.z*189)+.012*cos(p.x*91-p.z*120)
 return tuple(np.clip(col+grain,.004,.95))
class Bird:
 def __init__(self,j,S,lvl,kind):self.i=j;self.S=S;self.lv=lvl;self.kind=kind;self.v=[];self.f=[];self.uv=[];self.w=[]
 def point(self,p,w):self.v.append(tuple(Vector(p)*self.S));self.w.append(w);return len(self.v)-1
 def tri(self,a,b,c,uv):self.f.append((a,b,c));self.uv.append([tileuv(self.i,*x) for x in uv])
 def uvnorm(self,i):return Vector(self.v[i])/self.S
 def tube(self,P,role,slot='body',sides=None,steps=None,body_profile=False):
  n=sides or [7,10,16,32,56][self.lv];step=steps or [1,1,2,5,9][self.lv];Q=interp_path(P,step)
  rows=[]
  def weights(t,p):
   if body_profile:
    # The preserved body/neck/head roll bases correspond to original animal
    # proportions. Smooth axial gradients replace the previous hard skin joins.
    neck=sm((t-.49)/.20);head=sm((t-.78)/.17)
    return {'body':1-neck,'neck':neck*(1-head),'head':neck*head}
   return {role:1}
  def UV(t,k):
   u0,u1={'body':(0,.56),'feather':(.58,.75),'bill':(.77,.84),'foot':(.857,.916),'dark':(.94,.945),'iris':(.95,.96)}[slot]
   return (u0+(u1-u0)*t,k/n if slot not in ('dark','iris') else .25 if slot=='dark' else .58)
  for j,(x,z,wr,hr) in enumerate(Q):
   a=Q[max(j-1,0)];b=Q[min(j+1,len(Q)-1)];tangent=Vector((b[0]-a[0],0,b[1]-a[1])).normalized()
   # transverse Y, cross-section perpendicular upward in sagittal plane.
   up=Vector((-tangent.z,0,tangent.x));t=j/(len(Q)-1);row=[]
   for k in range(n):
    ang=2*pi*k/n;p=Vector((x,0,z))+Vector((0,wr*cos(ang),0))+up*(hr*sin(ang))
    row.append(self.point(p,weights(t,p)))
   rows.append(row)
  for j in range(len(rows)-1):
   t=j/(len(rows)-1);tt=(j+1)/(len(rows)-1)
   for k in range(n):
    k1=(k+1)%n;a,b,c,d=rows[j][k],rows[j][k1],rows[j+1][k1],rows[j+1][k]
    self.tri(a,b,c,[UV(t,k),UV(t,k+1),UV(tt,k+1)]);self.tri(a,c,d,[UV(t,k),UV(tt,k+1),UV(tt,k)])
  for j,rev in [(0,True),(len(rows)-1,False)]:
   x,z,_,_=Q[j];t=j/(len(rows)-1);mid=self.point((x,0,z),weights(t,(x,0,z)))
   for k in range(n):
    a,b=rows[j][k],rows[j][(k+1)%n];f=(mid,b,a) if rev else (mid,a,b);self.tri(*f,[UV(t,k+.5),UV(t,k),UV(t,k+1)])
 def blade(self,root,tip,width,depth,role,slot='feather',bend=0.0):
  # Curved closed tapered feather as anatomically layered rachis/vanes.
  R,T=Vector(root),Vector(tip);axis=(T-R).normalized();waxis=axis.cross(Vector((0,1,0))).normalized()
  if waxis.length<.1:waxis=axis.cross(Vector((0,0,1))).normalized()
  normal=axis.cross(waxis).normalized()
  steps=[3,4,7,12,20][self.lv];cross=[4,5,7,10,16][self.lv];rows=[]
  def uv(t,k):
   if slot=='feather':return (.58+.172*t,k/cross)
   if slot=='foot':return (.86+.052*t,k/cross)
   return (.15+.2*t,k/cross)
  for j in range(steps+1):
   t=j/steps;C=R.lerp(T,t)+normal*bend*sin(pi*t)
   taper=max(.025,(sin(pi*(.10+.88*t))**.80)*(1-.18*t))
   one=[]
   for k in range(cross):
    a=2*pi*k/cross;p=C+waxis*(width*taper*cos(a))+normal*(depth*taper*sin(a))
    if role.startswith('wing_'):
     w=sm(t*3+.18);weights={'body':1-w,role:w}
    else:weights={role:1}
    one.append(self.point(p,weights))
   rows.append(one)
  for j in range(steps):
   for k in range(cross):
    k1=(k+1)%cross;a,b,c,d=rows[j][k],rows[j][k1],rows[j+1][k1],rows[j+1][k]
    self.tri(a,b,c,[uv(j/steps,k),uv(j/steps,k+1),uv((j+1)/steps,k+1)]);self.tri(a,c,d,[uv(j/steps,k),uv((j+1)/steps,k+1),uv((j+1)/steps,k)])
  for j,P in [(0,R),(steps,T)]:
   m=self.point(P,{role:1})
   for k in range(cross):self.tri(m,rows[j][k],rows[j][(k+1)%cross],[uv(j/steps,k+.5),uv(j/steps,k),uv(j/steps,k+1)])
 def slimtube(self,pts,radii,role,slot='foot',sides=None):
  n=sides or [5,7,9,16,26][self.lv];pts=[Vector(p) for p in pts];rows=[]
  def uv(t,k):
   if slot=='bill':return(.77+.07*t,k/n)
   if slot=='dark':return(.94,.23)
   return (.856+.063*t,k/n)
  for j,(p,r) in enumerate(zip(pts,radii)):
   d=(pts[min(j+1,len(pts)-1)]-pts[max(j-1,0)]).normalized();a=d.cross(Vector((0,1,0))).normalized()
   if a.length<.1:a=d.cross(Vector((0,0,1))).normalized()
   b=d.cross(a).normalized();row=[]
   for k in range(n):
    th=2*pi*k/n;row.append(self.point(p+a*r*cos(th)+b*r*sin(th),{role:1}))
   rows.append(row)
  for j in range(len(pts)-1):
   for k in range(n):
    k1=(k+1)%n;a,b,c,d=rows[j][k],rows[j][k1],rows[j+1][k1],rows[j+1][k]
    self.tri(a,b,c,[uv(j/(len(pts)-1),k),uv(j/(len(pts)-1),k+1),uv((j+1)/(len(pts)-1),k+1)]);self.tri(a,c,d,[uv(j/(len(pts)-1),k),uv((j+1)/(len(pts)-1),k+1),uv((j+1)/(len(pts)-1),k)])
  for j in (0,len(pts)-1):
   m=self.point(pts[j],{role:1})
   for k in range(n):self.tri(m,rows[j][k],rows[j][(k+1)%n],[uv(j/(len(pts)-1),k+.5),uv(j/(len(pts)-1),k),uv(j/(len(pts)-1),k+1)])
 def ell(self,c,r,role,slot='body',normal=None,sides=None,rings=None,uvbody=.52):
  n=sides or [6,8,12,20,32][self.lv];m=rings or [4,5,7,12,20][self.lv];c=Vector(c);Q=Vector((0,0,1)).rotation_difference(Vector(normal).normalized()) if normal else None
  def uv(j,k):return (.94,.25) if slot=='dark' else (.97,.58) if slot=='iris' else (.95,.84) if slot=='face' else (.60+.13*j/max(1,m),k/max(1,n)) if slot=='feather' else (uvbody,j/max(1,m))
  def pos(a):return c+(Q@Vector(a) if Q else Vector(a))
  top=self.point(pos((0,0,r[2])),{role:1});rows=[]
  for j in range(1,m):
   t=pi*j/m;rows.append([self.point(pos((r[0]*sin(t)*cos(2*pi*k/n),r[1]*sin(t)*sin(2*pi*k/n),r[2]*cos(t))),{role:1}) for k in range(n)])
  bot=self.point(pos((0,0,-r[2])),{role:1})
  for k in range(n):
   k1=(k+1)%n;self.tri(top,rows[0][k],rows[0][k1],[uv(0,k),uv(1,k),uv(1,k+1)])
   for j in range(len(rows)-1):
    a,b,c,d=rows[j][k],rows[j][k1],rows[j+1][k1],rows[j+1][k];self.tri(a,b,c,[uv(j+1,k),uv(j+1,k+1),uv(j+2,k+1)]);self.tri(a,c,d,[uv(j+1,k),uv(j+2,k+1),uv(j+2,k)])
   self.tri(bot,rows[-1][k1],rows[-1][k],[uv(m,k),uv(m-1,k+1),uv(m-1,k)])
 def patch(self,outline,role,slot='foot',thickness=.012):
  # Smooth closed planar webbed foot or facial cover with a shallow curvature.
  pp=[Vector(v) for v in outline];c=sum(pp,Vector())/len(pp);normal=Vector((0,0,0))
  for k in range(len(pp)):normal+=(pp[k]-c).cross(pp[(k+1)%len(pp)]-c)
  normal.normalize();rim=[self.point(p,{role:1}) for p in pp]
  u=(.88,.5) if slot=='foot' else (.95,.84)
  for sign in (1,-1):
   mid=self.point(c+normal*sign*thickness,{role:1})
   for k in range(len(rim)):self.tri(rim[k],rim[(k+1)%len(rim)],mid,[u,u,u])
 def finish(self,aid,tier,rig,mat):
  faces=[];uv=[]
  for f,arr in zip(self.f,self.uv):
   a,b,c=[Vector(self.v[i]) for i in f]
   if (b-a).cross(c-a).length_squared>1e-20:faces.append(f);uv.append(arr)
  me=bpy.data.meshes.new(aid+'_'+tier+'_mesh');me.from_pydata(self.v,[],faces);me.update()
  layer=me.uv_layers.new(name='FeatherAtlasUV')
  for p,arr in zip(me.polygons,uv):
   p.use_smooth=True
   for i,q in zip(p.loop_indices,arr):layer.data[i].uv=q
  tint=me.color_attributes.new(name='AnatomicalTint',type='FLOAT_COLOR',domain='POINT');me.color_attributes.active_color=tint
  sl=[None]*len(me.vertices);row,col=divmod(self.i,4);margin=.006
  for poly in me.polygons:
   for li in poly.loop_indices:
    vi=me.loops[li].vertex_index
    if sl[vi] is None:
     u,v=layer.data[li].uv;sl[vi]=((u*4-col-margin)/(1-2*margin),(v*4-row-margin)/(1-2*margin))
  for j,p in enumerate(me.vertices):
   c=pigment(Vector(p.co)/self.S,self.w[j],sl[j] if sl[j] is not None else (.2,.5),SPECS[self.i]);tint.data[j].color=tuple((float(x)**1.50 for x in c))+(1,)
  bm=bmesh.new();bm.from_mesh(me);bmesh.ops.recalc_face_normals(bm,faces=bm.faces);bm.to_mesh(me);bm.free()
  ob=bpy.data.objects.new(aid+'_'+tier,me);scene.collection.objects.link(ob);me.materials.append(mat)
  ob['primary_id']=aid;ob['lod']=tier;ob['anatomical_revision']='Real adult avian exterior v2'
  if tier in ('R0','HQ'):
   vg={b.name:ob.vertex_groups.new(name=b.name) for b in rig.data.bones}
   for j,w in enumerate(self.w):
    w={k:max(0,v) for k,v in w.items() if k in vg and v>1e-6};total=sum(w.values());assert total
    for k,v in w.items():vg[k].add([j],v/total,'REPLACE')
   mod=ob.modifiers.new('Preserved adult native rig','ARMATURE');mod.object=rig;ob.parent=rig
  return ob
def anatomy(B,s):
 aid,name,kind,H,bd,nh,hr,dark,pale,wing,bill,leg,tail= s
 bx,by,bz,z=bd;nx,nz,hx,hz=nh;rx,ry,rz=hr
 append_union(B,UNIONS[aid],s)
 # Realistic folded wings teardrop coverts and elongated primary feather stack.
 for sg,side in ((-1,'L'),(1,'R')):
  yc=sg*by*.79
  if kind=='penguin':
   B.blade((.055,yc,z+.23),(-.17,sg*(by+.045),z-.30),.10,.027,'wing_'+side,bend=.018)
  else:
   # Root feathered shoulder volume tapers toward wrist at body flank.
   root=(.29*bx,yc,z+.14*bz);tip=(-.87*bx,yc*1.01,z-.49*bz)
   B.ell((-.075,yc,z+.028),(bx*.79,by*.17,bz*.53),'wing_'+side,'feather',sides=[8,10,16,28,48][B.lv],rings=[5,6,10,16,28][B.lv])
   # Individual primaries overlap and align with folded wrist; not square blocks.
   n=[2,4,7,15,26][B.lv]
   extension=1.02 if kind in ('falcon','raven','woodpecker') else .92
   for i in range(n):
    t=i/max(1,n-1);root=(bx*(.15-.23*t),sg*by*.98,z+bz*(.43-.65*t));tip=(-bx*(extension+.025*t),sg*(by*.98-.010*t),z+bz*(.08-.62*t))
    B.blade(root,tip,bz*(.11 if n<7 else .067),.0028 if B.lv<3 else .0019,'wing_'+side,bend=.008)
   if B.lv>=3:
    # overlapping smaller scapular/greater coverts layered naturally over primary roots.
    for i in range(9 if B.lv==3 else 19):
     t=i/(8 if B.lv==3 else 18)
     root=(bx*(.43-.60*t),sg*by*1.02,z+bz*(.50-.22*t))
     tip=(bx*(.07-.76*t),sg*by*1.03,z+bz*(.25-.46*t))
     B.blade(root,tip,bz*.065,.0024,'wing_'+side,bend=.006)
 # Tail base and pointed, individually overlapping tail feathers.
 nt=[2,3,5,9,14][B.lv];ttz=z+bz*.11
 for i in range(nt):
  f=(i-(nt-1)/2)/max(1,(nt-1)/2);root=(-bx*.84,.023*f,ttz)
  end=(-bx-tail*(1-.15*abs(f) if kind=='raven' else 1-.05*abs(f)),by*.42*f,ttz+(.05 if kind=='swan' else -.035 if kind in ('parrot','woodpecker') else .008))
  B.blade(root,end,max(.018,by*.16),.004,'tail',bend=.008)
 # Distinct posture: raptor tarsi/claws, webbed birds' foot pads, long flamingo.
 for sg,side in ((-1,'L'),(1,'R')):
  lx=.025 if kind not in ('swan','penguin','flamingo','pelican','seagull') else -.065
  y=sg*by*.51
  if kind=='penguin':knee=(lx-.02,y,.105);ank=(lx+.015,y,.06);toe=(lx+.09,y,.024);rad=.027
  elif kind=='swan':knee=(lx-.03,y,.17);ank=(lx+.015,y,.083);toe=(lx+.075,y,.022);rad=.027
  elif kind=='hummingbird':knee=(lx-.015,y,.14);ank=(lx+.009,y,.066);toe=(lx+.034,y,.033);rad=.018
  elif kind=='flamingo':
   knee=(lx-.023,y,z-bz*.62);ank=(lx-.115,y,.30);toe=(lx+.028,y,.025);rad=.018
  else:knee=(lx-.02,y,z-bz*.60);ank=(lx+.026,y,max(.10,z-bz-.14));toe=(lx+.061,y,.034);rad=.027 if kind in ('eagle','vulture') else .023
  B.slimtube([knee,ank,toe],[rad*1.10,rad*.79,rad*.67],'leg_'+side,'foot')
  web=kind in ('penguin','swan','pelican','seagull','flamingo')
  if web:
   reach=.14 if kind not in ('flamingo','penguin') else .11
   B.patch([toe,(toe[0]+reach*.78,y-.07,.018),(toe[0]+reach,y,.016),(toe[0]+reach*.78,y+.07,.018)],'foot_'+side,'foot',.006)
   if B.lv>=2:
    for j in (-1,0,1):B.slimtube([toe,(toe[0]+reach*.7,y+j*.032,.023),(toe[0]+reach,y+j*.055,.018)],[rad*.37,rad*.25,.004],'foot_'+side,'foot',sides=5)
  else:
   reach=.125 if kind not in ('hummingbird','parrot') else .081
   fingers=[(-.045,1),(.005,1),(.044,1)] if kind not in ('parrot','woodpecker') else [(-.035,1),(.028,1),(-.027,-1),(.03,-1)]
   if B.lv<=1:fingers=fingers[::2]
   for off,dir in fingers:
    p1=(toe[0]+dir*reach*.55,y+off*.55,.031);p2=(toe[0]+dir*reach,y+off,.021)
    B.slimtube([toe,p1,p2],[rad*.38,rad*.30,.005],'foot_'+side,'foot',sides=5 if B.lv<3 else 10)
    if B.lv>=2 and kind in ('eagle','falcon','owl','vulture'):
     B.slimtube([p2,(p2[0]+dir*.025,p2[1],.025),(p2[0]+dir*.030,p2[1],.009)],[.009,.006,.0015],'foot_'+side,'dark',sides=5)
   if kind not in ('parrot','woodpecker') and B.lv>=2:B.slimtube([toe,(toe[0]-.055,y+.02,.025),(toe[0]-.09,y+.025,.015)],[rad*.33,.008,.002],'foot_'+side,'foot',sides=5)
 # Head eye geometry sized from actual globe, integrated facial features.
 if kind=='owl':
  # Flush frontal facial disc, conforming to skull ellipsoid.
  for sg in (-1,1):
   cy=sg*ry*.45;cz=hz+.008
   def surface(y,z):
    q=max(.025,1-(y/ry)**2-((z-hz)/rz)**2)
    return Vector((hx+rx*sqrt(q)+.0025,y,z))
   c=surface(cy,cz);mid=B.point(c,{'head':1})
   n=16 if B.lv>=2 else 9;rim=[]
   for j in range(n):
    a=2*pi*j/n;y=cy+ry*.51*cos(a);zz=cz+rz*.59*sin(a)
    rim.append(B.point(surface(y,zz),{'head':1}))
   for j in range(n):B.tri(mid,rim[j],rim[(j+1)%n],[(.95,.84)]*3)
   B.ell(c+Vector((.003,0,.008)),(.026,.028,.005),'head','iris',normal=(1,sg*.10,0),sides=12 if B.lv>=2 else 6,rings=7)
   B.ell(c+Vector((.007,0,.008)),(.016,.017,.003),'head','dark',normal=(1,sg*.10,0),sides=10 if B.lv>=2 else 6,rings=6)
 else:
  for sg in (-1,1):
   ex=hx+rx*.30;ey=sg*ry*.88;ez=hz+rz*.17;normal=Vector((.33,sg*.94,.05))
   er=.026 if kind in ('eagle','falcon','vulture') else .017 if kind in ('raven','parrot','toucan','woodpecker') else .012 if kind in ('hummingbird','flamingo') else .015
   B.ell((ex,ey,ez),(er*1.05,er*.86,.007),'head','iris',normal=normal,sides=12 if B.lv>=2 else 7,rings=7)
   if B.lv>=1:B.ell(Vector((ex,ey,ez))+normal*.004,(er*.65,er*.64,.004),'head','dark',normal=normal,sides=10 if B.lv>=2 else 6,rings=6)
 # Beak: closed smooth profile upper/lower anatomy, species-specific.
 x=hx+rx*.83;zz=hz-rz*.16
 if kind in ('eagle','falcon','vulture','parrot','owl'):
  ln=.100 if kind=='eagle' else .100 if kind=='vulture' else .108 if kind=='parrot' else .040 if kind=='owl' else .078
  w=.034 if kind in ('eagle','vulture') else .043 if kind=='parrot' else .022 if kind=='owl' else .027
  P=[(x-.018,zz,w*.65,w*.70),(x+ln*.25,zz+.010,w,w*.89),(x+ln*.65,zz+.005,w*.83,w*.83),(x+ln,zz-.025,w*.51,w*.60),(x+ln*.91,zz-w*.96,w*.20,w*.18),(x+ln*.79,zz-w*1.18,.003,.004)]
  B.tube(P,'head','bill',sides=[7,9,14,26,42][B.lv])
  if B.lv>=2:B.tube([(x+.00,zz-w*.66,w*.58,w*.38),(x+ln*.47,zz-w*.70,w*.43,w*.38),(x+ln*.76,zz-w*.82,.005,.006)],'head','bill',sides=10)
 elif kind=='toucan':
  B.tube([(x-.025,zz,.047,.055),(x+.05,zz+.035,.068,.109),(x+.17,zz+.047,.080,.123),(x+.32,zz+.026,.063,.085),(x+.43,zz-.012,.035,.041),(x+.48,zz-.035,.005,.009)],'head','bill',sides=[8,10,16,30,48][B.lv])
  if B.lv>=2:B.tube([(x-.006,zz-.061,.040,.026),(x+.20,zz-.056,.055,.024),(x+.43,zz-.04,.019,.011)],'head','bill',sides=10)
 elif kind=='hummingbird':
  B.tube([(x-.018,zz,.016,.017),(x+.075,zz,.012,.012),(x+.24,zz-.006,.009,.009),(x+.36,zz-.017,.0025,.0025)],'head','bill',sides=[6,8,12,18,26][B.lv])
 elif kind=='flamingo':
  B.tube([(x-.018,zz,.039,.040),(x+.07,zz-.012,.052,.052),(x+.12,zz-.044,.052,.053),(x+.135,zz-.100,.042,.043),(x+.12,zz-.16,.020,.022),(x+.097,zz-.18,.004,.006)],'head','bill',sides=[7,9,14,26,38][B.lv])
 elif kind=='pelican':
  B.tube([(x-.015,zz,.038,.042),(x+.06,zz+.008,.055,.039),(x+.21,zz+.004,.062,.033),(x+.40,zz-.011,.050,.018),(x+.46,zz-.028,.008,.006)],'head','bill',sides=[8,10,14,30,46][B.lv])
  B.tube([(x-.006,zz-.035,.04,.035),(x+.10,zz-.090,.069,.064),(x+.26,zz-.081,.060,.049),(x+.42,zz-.041,.036,.013),(x+.455,zz-.029,.007,.007)],'head','bill',sides=[7,10,14,25,42][B.lv])
 elif kind=='swan':
  B.tube([(x-.015,zz,.035,.035),(x+.06,zz-.012,.056,.033),(x+.15,zz-.020,.056,.025),(x+.24,zz-.024,.041,.016),(x+.26,zz-.026,.007,.004)],'head','bill',sides=[8,10,14,24,36][B.lv])
  if B.lv>=2:B.ell((x-.012,0,zz+.035),(.044,.047,.028),'head','dark')
 else:
  ln=.22 if kind in ('raven','woodpecker') else .17 if kind in ('seagull','penguin') else .14;w=.042 if kind=='raven' else .027 if kind=='woodpecker' else .035
  B.tube([(x-.016,zz,w*.73,w*.75),(x+.045,zz+.006,w,w*.81),(x+ln*.62,zz-.005,w*.72,w*.60),(x+ln,zz-.025,.005,.005)],'head','bill',sides=[7,10,14,24,34][B.lv])

def active(o):bpy.ops.object.select_all(action='DESELECT');o.hide_set(False);o.select_set(True);bpy.context.view_layer.objects.active=o
def decimate(ob,target):
 if len(ob.data.polygons)<=target:return
 active(ob);mod=ob.modifiers.new('Measured silhouette preserving Android LOD','DECIMATE');mod.ratio=target/len(ob.data.polygons)*.994;ob.modifiers.move(len(ob.modifiers)-1,0);bpy.ops.object.modifier_apply(modifier=mod.name);ob.data.calc_loop_triangles()
 if ob.vertex_groups:
  for v in ob.data.vertices:
   w=sorted([(g.group,g.weight) for g in v.groups if g.weight>1e-5],key=lambda x:-x[1])[:4];total=sum(x[1] for x in w);assert total>0
   for group in list(v.groups):ob.vertex_groups[group.group].remove([v.index])
   for idx,val in w:ob.vertex_groups[idx].add([v.index],val/total,'REPLACE')
 for p in ob.data.polygons:p.use_smooth=True
UNIONS={s[0]:create_union(s) for s in SPECS}
groups={};manifest=[]
for j,s in enumerate(SPECS):
 aid,name,kind,H,*_=s;rig=rigs[aid];groups[aid]={}
 for lv,tier in [(4,'MASTER'),(3,'HQ'),(2,'R0'),(1,'R1'),(0,'R2')]:
  B=Bird(j,H,lv,kind);anatomy(B,s);o=B.finish(aid,tier,rig,HQMAT if tier in ('MASTER','HQ') else MOBILE)
  if tier=='HQ':decimate(o,8500)
  if tier=='R0':decimate(o,1500)
  if tier=='R1':decimate(o,460)
  if tier=='R2':decimate(o,184)
  o.data.calc_loop_triangles();groups[aid][tier]=o;print('AVIAN_REALISTIC_LOD',aid,tier,len(o.data.loop_triangles),flush=True)
 manifest.append({'id':aid,'name':name,'profile':kind,'adult_scale_m':H,'triangles':{t:len(o.data.loop_triangles) for t,o in groups[aid].items()},'rig':rig.name,'bones':len(rig.data.bones),'native_clips':tracks[aid],'geometry_detail':'Continuous sculpted axial torso/neck/head; tapered overlapping individually modeled wing coverts and tail feathers, real beak proportions, feet and subtle embedded eyes; species-specific natural color atlas.'})
for ob in UNIONS.values():bpy.data.objects.remove(ob,do_unlink=True)
assert bind=={a:{b.name:[list(x) for x in b.matrix_local] for b in r.data.bones} for a,r in rigs.items()}
assert tracks=={a:[t.name for t in r.animation_data.nla_tracks] for a,r in rigs.items()}
bpy.ops.wm.save_as_mainfile(filepath=str(ROOT/'avian_geometry_checkpoint.blend'),compress=True)
scene.render.engine='CYCLES';scene.cycles.samples=20;scene.cycles.use_denoising=False;scene.world.use_nodes=True;scene.world.node_tree.nodes.get('Background').inputs['Color'].default_value=(.52,.56,.58,1);scene.world.node_tree.nodes.get('Background').inputs['Strength'].default_value=.58
scene.view_settings.view_transform='AgX';scene.render.resolution_x=560;scene.render.resolution_y=560;scene.render.resolution_percentage=100;scene.render.image_settings.file_format='PNG';scene.render.film_transparent=True
bpy.ops.object.light_add(type='AREA');key=bpy.context.object;bpy.ops.object.light_add(type='AREA');fill=bpy.context.object;bpy.ops.object.light_add(type='AREA');rim=bpy.context.object
bpy.ops.object.camera_add();cam=bpy.context.object;cam.data.type='ORTHO';scene.camera=cam
for rig in rigs.values():
 for tr in rig.animation_data.nla_tracks:tr.mute=True
 rig.animation_data.action=None
 for p in rig.pose.bones:p.matrix_basis.identity()
scene.frame_set(1);R=ROOT/'preview';R.mkdir(exist_ok=True)
for aid,name,kind,H,*_ in SPECS:
 for tier in ('HQ','R0','R1'):
  for other,g in groups.items():
   for tn,o in g.items():o.hide_render=not(other==aid and tn==tier)
  target=Vector((-.04*H,0,(.70 if kind in ('swan','flamingo') else .49 if kind=='hummingbird' else .57)*H))
  loc=Vector(((2.4 if kind=='owl' else 1.25)*H,-3.0*H,1.55*H))
  cam.location=loc;cam.rotation_euler=(target-loc).to_track_quat('-Z','Y').to_euler();cam.data.ortho_scale=(1.82 if kind in ('swan','flamingo','pelican','toucan') else 1.55)*H;cam.data.clip_start=H*.001;cam.data.clip_end=H*50
  for lamp,pos,energy,size in[(key,(1.3,-2.1,2.8),132,1.8),(fill,(-.6,-1.2,.9),38,1.5),(rim,(-1.2,1.5,2.1),108,1.3)]:
   lamp.location=Vector(pos)*H;lamp.data.energy=energy*H*H;lamp.data.size=size*H;lamp.rotation_euler=(target-lamp.location).to_track_quat('-Z','Y').to_euler()
  scene.render.filepath=str(R/f'{aid}_{tier}.png');bpy.ops.render.render(write_still=True)
for a,g in groups.items():
 for t,o in g.items():o.hide_render=(t!='R0');o.hide_set(t!='R0')
for rig in rigs.values():
 for t in rig.animation_data.nla_tracks:t.mute=False
scene.frame_set(1)
bpy.ops.wm.save_as_mainfile(filepath=str(ROOT/'Wildlife_Avian_001.blend'),compress=True)
def export(tiers,file):
 bpy.ops.object.select_all(action='DESELECT')
 for a,g in groups.items():
  for tier,o in g.items():
   if tier in tiers:o.hide_set(False);o.select_set(True)
  rigs[a].hide_set(False);rigs[a].select_set(True)
 bpy.ops.export_scene.gltf(filepath=str(ROOT/file),export_format='GLB',use_selection=True,export_extras=True,export_animations=True,export_animation_mode='NLA_TRACKS',export_vertex_color='ACTIVE')
export({'R0','R1','R2'},'Wildlife_Avian_001.glb');export({'HQ'},'Wildlife_Avian_001_HQ.glb')
(ROOT/'manifest.json').write_text(json.dumps({'blender':bpy.app.version_string,'primary_count':len(manifest),'canonical_ids_unchanged':True,'canonical_rig_rest_and_native_tracks_unchanged':True,'assets':manifest},indent=2));print('AVIAN_REALISTIC_REBUILD_COMPLETE',len(manifest),flush=True)
