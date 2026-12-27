"""Original refined OriginFall domestic bird replacement meshes. Retains PAN identity,
legacy idle_peck names/bone names; adds weighted reduced LODs and distinct motion.
Uses no downloaded artwork. Run with Blender 4.x --background --python ... -- IDs.
"""
import bpy, math, os, json, ast, hashlib, random, numpy as np
from pathlib import Path
from mathutils import Vector, Quaternion
from math import pi,sin,cos,sqrt,atan2,exp
from array import array
ROOT=Path(__file__).resolve().parent;BASE=ROOT.parent/'priority_animals';OUT=ROOT/'bird_work';OUT.mkdir(exist_ok=True)
CAT=[]
for b in ['birds001','birds002']:
 tree=ast.parse((BASE/b/'build_birds.py').read_text());CAT+=ast.literal_eval(next(n.value for n in tree.body if isinstance(n,ast.Assign) and any(isinstance(t,ast.Name) and t.id=='SPECS' for t in n.targets)))
def clamp(v,a=0,b=1):return max(a,min(b,v))
def smooth(v):v=clamp(v);return v*v*(3-2*v)
def lerp(a,b,t):return a+(b-a)*t
def rgb(a,b,t):return tuple(lerp(x,y,t) for x,y in zip(a,b))
def V(p): return Vector(p)
def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
JUV={'chick','poult','duckling','gosling','quailchick','keet','squab'}
WATER={'duck','drake','duckling','goose','gosling','muscovy'}
RATITE={'ostrich','emu'}
FLY={'duck','goose','quail','guinea','pigeon','drake','peahen','peacock','muscovy'}
TURKEY={'turkeyhen','turkeytom'}
PEA={'peacock','peahen'}
# Refined anatomical metrics: body axes/center, cranial endpoint, head axes,
# (hip x,z, hock x,z, ankle x,z), and bill length. Explicit species differences.
# All in existing per-species height units; no uniform rescale of shared body.
ANATOMY={
'hen':((.39,.225,.255,.55),(.41,.94),(.105,.088,.103),(.055,.52,-.035,.29,.082,.046),.105),
'rooster':((.34,.185,.255,.58),(.45,1.01),(.093,.074,.098),(.070,.56,-.015,.31,.086,.043),.11),
'chick':((.30,.23,.24,.47),(.30,.77),(.160,.143,.151),(.025,.47,-.035,.26,.065,.043),.090),
'turkeyhen':((.44,.27,.305,.52),(.40,1.00),(.093,.076,.096),(.065,.49,-.04,.24,.075,.04),.104),
'turkeytom':((.46,.32,.33,.54),(.41,.99),(.095,.08,.095),(.075,.51,-.045,.26,.081,.041),.10),
'poult':((.34,.235,.25,.49),(.34,.83),(.132,.11,.125),(.041,.48,-.035,.27,.064,.041),.094),
'duck':((.52,.27,.225,.35),(.47,.72),(.144,.112,.13),(-.10,.33,-.155,.18,-.075,.045),.26),
'drake':((.53,.26,.225,.36),(.48,.76),(.144,.107,.131),(-.10,.34,-.15,.18,-.07,.045),.25),
'duckling':((.40,.245,.225,.38),(.36,.75),(.178,.141,.158),(-.075,.36,-.12,.19,-.045,.041),.18),
'goose':((.47,.245,.25,.40),(.45,1.02),(.109,.085,.111),(-.08,.38,-.13,.21,-.055,.041),.165),
'gosling':((.41,.26,.25,.39),(.37,.84),(.151,.126,.144),(-.075,.37,-.12,.20,-.047,.041),.16),
'quail':((.43,.255,.29,.43),(.36,.71),(.125,.105,.118),(.036,.43,-.055,.23,.054,.046),.073),
'quailchick':((.335,.245,.244,.44),(.28,.73),(.158,.135,.146),(.031,.42,-.048,.23,.054,.046),.070),
'guinea':((.43,.26,.31,.54),(.36,.98),(.090,.070,.093),(.04,.52,-.075,.27,.060,.04),.095),
'keet':((.33,.223,.25,.45),(.30,.77),(.147,.120,.132),(.034,.44,-.04,.24,.06,.043),.085),
'pigeon':((.435,.235,.24,.48),(.37,.80),(.122,.104,.117),(.04,.47,-.055,.24,.057,.042),.073),
'squab':((.355,.241,.29,.40),(.31,.72),(.171,.14,.157),(.021,.40,-.035,.22,.055,.043),.093),
'peahen':((.41,.215,.235,.485),(.38,.94),(.084,.070,.091),(.045,.47,-.065,.25,.058,.04),.107),
'peacock':((.38,.205,.223,.44),(.36,.95),(.083,.067,.091),(.049,.45,-.079,.235,.066,.04),.107),
'ostrich':((.278,.177,.218,.58),(.24,1.00),(.057,.046,.055),(.03,.55,-.09,.29,.038,.031),.095),
'emu':((.31,.186,.225,.52),(.28,.99),(.070,.054,.072),(.035,.51,-.078,.265,.044,.035),.10),
'muscovy':((.52,.27,.245,.37),(.45,.75),(.151,.124,.14),(-.09,.35,-.145,.19,-.062,.045),.23),
}
# Saturated but physically plausible plumage palettes in linear colors.
PAL={
 'hen':((.33,.125,.035),(.26,.083,.024),(.08,.043,.017),(.49,.23,.064)),
 'rooster':((.37,.105,.023),(.07,.065,.038),(.012,.041,.025),(.60,.19,.035)),
 'chick':((.77,.53,.16),(.58,.36,.08),(.22,.12,.025),(.77,.53,.17)),
 'turkeyhen':((.18,.115,.065),(.29,.19,.11),(.05,.028,.019),(.37,.16,.14)),
 'turkeytom':((.09,.06,.034),(.29,.17,.077),(.035,.023,.016),(.27,.10,.095)),
 'poult':((.42,.27,.108),(.25,.14,.048),(.083,.036,.012),(.52,.34,.14)),
 'duck':((.31,.191,.086),(.29,.18,.071),(.061,.034,.014),(.25,.16,.068)),
 'drake':((.30,.32,.30),(.36,.38,.35),(.026,.037,.035),(.012,.16,.075)),
 'duckling':((.64,.43,.12),(.22,.14,.035),(.075,.039,.01),(.54,.36,.082)),
 'goose':((.56,.58,.56),(.39,.405,.39),(.19,.19,.18),(.61,.62,.59)),
 'gosling':((.50,.45,.20),(.36,.34,.15),(.17,.14,.049),(.58,.54,.26)),
 'quail':((.35,.205,.083),(.31,.17,.056),(.07,.035,.016),(.41,.24,.09)),
 'quailchick':((.56,.38,.105),(.36,.19,.044),(.085,.032,.011),(.58,.36,.084)),
 'guinea':((.085,.091,.09),(.12,.13,.12),(.024,.025,.025),(.18,.28,.34)),
 'keet':((.44,.30,.15),(.31,.17,.058),(.061,.027,.012),(.5,.32,.14)),
 'pigeon':((.27,.30,.35),(.37,.39,.42),(.035,.045,.06),(.19,.22,.24)),
 'squab':((.52,.34,.20),(.26,.23,.19),(.065,.063,.052),(.54,.34,.21)),
 'peahen':((.39,.30,.19),(.31,.25,.17),(.065,.094,.045),(.095,.21,.12)),
 'peacock':((.095,.17,.17),(.15,.19,.108),(.025,.077,.07),(.012,.10,.29)),
 'ostrich':((.035,.031,.027),(.79,.76,.67),(.10,.085,.064),(.43,.30,.25)),
 'emu':((.17,.135,.085),(.18,.14,.092),(.058,.04,.027),(.17,.215,.235)),
 'muscovy':((.052,.062,.047),(.73,.72,.65),(.026,.043,.025),(.07,.087,.066)),
}
# Tile IDs: 0 body,1 wing,2 tail,3 head/neck,4 skin,5 bill,6 sclera/pupil,
# 7 bare face,8 fan eyespot,9 down,10 dark feather,11 soft edge,12 feet etc.
def atlas(kind):
 size=512; ts=size//4; pix=array('f')
 for yy in range(size):
  for xx in range(size):
   tile=xx//ts+4*(yy//ts);u=(xx%ts+.5)/ts;v=(yy%ts+.5)/ts
   # Seam-safe individual staggered rounded coverts, shafts and directional barbs.
   row=int(v*18);fy=v*18-row;qx=u*17+.5*(row%2);col=int(qx);fx=qx-col-.5
   w=.47*max(.05,sin(pi*(.1+.86*fy)))**.65
   edge=exp(-((abs(fx)-w)/.056)**2);shaft=exp(-(fx/.026)**2)
   barb=.5+.5*sin(2*pi*(10*fy-2.7*abs(fx)+.12*sin(4*col+row)))
   noise=.5+.5*sin(199*u+311*v+sin(47*u-82*v))*sin(367*u-271*v)
   shade=.87+.045*sin(4.8*row+2.7*col)-.09*edge+.047*shaft+.035*barb+.035*noise
   c=(shade,shade,shade)
   if tile in (0,1,2,3,10,11):
    if kind=='guinea' and tile!=3:
     dot=exp(-((fx/.18)**2+((fy-.65)/.20)**2)*3.0);c=tuple(lerp(.66*shade,1.0,dot) for _ in range(3))
     # Dark vertex tint is blended with cream separately, baked pale dot uses RGB + brighter base.
     c=tuple(.25*shade+.75*dot for _ in range(3))
     if tile==0:
      neckfade=smooth((.33-u)/.11)*smooth((v-.66)/.11);c=tuple(lerp(a,.87+.07*noise,neckfade) for a in c)
    elif kind in TURKEY:
     stripe=smooth((sin(2*pi*(fy*1.9+.13*abs(fx)))+.2)*1.8);c=tuple(shade*(.68+.32*stripe) for _ in range(3))
    elif kind in {'hen','quail','duck','poult','keet','quailchick'}:
     dark=smooth((sin(2*pi*(fy+.48*abs(fx)))+.3)*1.3);c=tuple(shade*(.84+.15*dark)+.03*shaft for _ in range(3))
    elif kind=='emu':
     hair=.5+.5*sin(2*pi*(u*47+v*3)+3*sin(v*6+u*21));c=tuple(.43+.40*hair+.13*noise for _ in range(3))
    elif kind in {'ostrich','rooster','peacock'} and tile in (1,2,10):
     hair=.5+.5*sin(2*pi*(u*22+v*2.5)+sin(v*8+u*13));c=tuple(clamp(.66+.17*hair+.09*noise+.10*shaft) for _ in range(3))
   elif tile==9:
    fluff=.5+.5*sin(2*pi*(u*31+v*19)+4*sin(v*37+u*20+sin(u*41-v*33)));c=tuple(.84+.065*fluff+.055*noise for _ in range(3))
   elif tile in (4,7,12):
    scales=exp(-((fy-.11)/.05)**2);pores=.5+.5*sin(250*u+180*v)*sin(310*v-171*u)
    c=tuple(.63+.19*pores+.17*noise-.16*scales for _ in range(3))
   elif tile==5:c=tuple(.78+.15*noise+.06*sin(14*pi*v) for _ in range(3))
   elif tile==8:
    # Nested peacock ocellus: asymmetric oval field, bronze, emerald, blue, deep pupil.
    rho=sqrt(((u-.5)/.45)**2+((v-.79)/.115)**2)
    bands=[(1.0,(.22,.27,.05)),(.82,(.62,.41,.047)),(.68,(.10,.36,.17)),(.49,(.035,.21,.47)),(.27,(.009,.018,.08))]
    color=(.23,.36,.08)
    for rad,cc in bands:
     color=rgb(color,cc,smooth((rad-rho)/.065))
    c=tuple(clamp(a*(.80+.13*barb+.10*noise)) for a in color)
   else:c=(1,1,1)
   pix.extend((clamp(c[0]),clamp(c[1]),clamp(c[2]),1.))
 img=bpy.data.images.new('OriginFall '+kind+' feather and bare-skin atlas',width=size,height=size,alpha=False);img.pixels.foreach_set(pix);img.pack()
 return img
def feather_normals(kind):
 # Independent tangent-space height derivatives, not a luminance-to-normal
 # conversion (guinea dots and peacock pigment remain physically flat pigment).
 size=256;ts=size//4;y,x=np.mgrid[:size,:size];tile=x//ts+4*(y//ts);u=(x%ts+.5)/ts;v=(y%ts+.5)/ts
 row=np.floor(v*13);fy=v*13-row;qx=u*13+.5*(row%2);fx=qx-np.floor(qx)-.5
 width=.47*np.maximum(.05,np.sin(pi*(.1+.86*fy)))**.65
 edge=np.exp(-((np.abs(fx)-width)/.074)**2);shaft=np.exp(-(fx/.058)**2);barb=.5+.5*np.sin(2*pi*(6*fy-2.2*abs(fx)))
 H=np.zeros_like(u);feather=np.isin(tile,[0,1,2,3,8,10,11]);H[feather]=(.55*(1-edge)+.22*shaft+.05*barb)[feather]
 bare=np.isin(tile,[4,7,12]);H[bare]=(.1*np.sin(u*88+v*17)*np.sin(v*78+u*23)+.15*np.cos(2*pi*fy))[bare]
 down=tile==9;H[down]=(.10*np.sin(u*110+v*71+2*np.sin(v*41))+.06*np.cos(v*111-u*93))[down]
 neutral=(tile==6)|(tile==5);H[neutral]=0
 # Keep atlas tile borders neutral; no derivative leakage into another material.
 margin=np.clip(np.minimum.reduce([u,v,1-u,1-v])/.07,0,1);H*=margin
 gy,gx=np.gradient(H);nx=-gx*.36;ny=-gy*.36;nz=np.ones_like(nx);norm=np.sqrt(nx*nx+ny*ny+nz*nz)
 rgba=np.stack([.5+.5*nx/norm,.5+.5*ny/norm,.5+.5*nz/norm,np.ones_like(nx)],axis=-1).astype(np.float32)
 im=bpy.data.images.new('OriginFall '+kind+' feather relief normal 256',width=size,height=size,alpha=False);im.colorspace_settings.name='Non-Color';im.pixels.foreach_set(rgba.reshape(-1));im.pack();return im
class Builder:
 def __init__(self,H):self.H=H;self.v=[];self.f=[];self.col=[];self.w=[];self.uv=[]
 def add(self,vs,faces,cols,weights,uv):
  off=len(self.v);self.v.extend([V(p)*self.H for p in vs]);self.f.extend([tuple(off+i for i in f) for f in faces]);self.col.extend(cols);self.w.extend(weights);self.uv.extend(uv)
 def uv_at(self,t,u,v):return ((t%4+.015+.97*clamp(u))/4,(t//4+.015+.97*clamp(v))/4)
 def ell(self,c,s,color,bone,tile,n=10,m=6,rot=0,pattern=None):
  verts=[];colors=[];weights=[];uv=[];faces=[]
  for j in range(m+1):
   t=pi*j/m
   for i in range(1 if j in (0,m) else n):
    a=2*pi*i/n;x=s[0]*sin(t)*cos(a);y=s[1]*sin(t)*sin(a);z=s[2]*cos(t)
    p=V((c[0]+x*cos(rot)+z*sin(rot),c[1]+y,c[2]-x*sin(rot)+z*cos(rot)))
    verts.append(p); col=pattern(p,color) if pattern else color
    colors.append(tuple(col)+(1,));weights.append({bone:1.});uv.append(self.uv_at(tile,i/n,j/m))
  for i in range(n):
   k=(i+1)%n;faces.append((0,1+i,1+k))
   for j in range(m-2):
    a=1+j*n+i;b=1+j*n+k;c0=a+n;d=b+n;faces.extend([(a,c0,d),(a,d,b)])
   faces.append((len(verts)-1,1+(m-2)*n+k,1+(m-2)*n+i))
  self.add(verts,faces,colors,weights,uv)
 def sweep(self,points,radii,color,bone,tile,n=7,flat=1., weights=None):
  vs=[];faces=[];cs=[];ww=[];uv=[]
  for j,p in enumerate(points):
   p=V(p);d=(V(points[min(j+1,len(points)-1)])-V(points[max(j-1,0)])).normalized();a=d.cross(V((0,1,0)))
   if a.length<.02:a=d.cross(V((0,0,1)))
   a.normalize();b=d.cross(a).normalized()
   for i in range(n):
    t=2*pi*i/n;vs.append(p+radii[j]*(cos(t)*a+sin(t)*b*flat));cs.append(tuple(color)+(1,));ww.append(weights[j] if weights else {bone:1.});uv.append(self.uv_at(tile,i/n,j/max(1,len(points)-1)))
  for j in range(len(points)-1):
   for i in range(n):
    a=j*n+i;b=j*n+(i+1)%n;c=a+n;d=b+n;faces.extend([(a,c,d),(a,d,b)])
  for start,rev in [(0,True),((len(points)-1)*n,False)]:
   q=0 if rev else len(points)-1;k=len(vs);vs.append(V(points[q]));cs.append(tuple(color)+(1,));ww.append(weights[q] if weights else {bone:1.});uv.append(self.uv_at(tile,.5,q/max(1,len(points)-1)))
   for i in range(n):
    a=start+i;b=start+(i+1)%n;faces.append((k,b,a) if rev else (k,a,b))
  self.add(vs,faces,cs,ww,uv)
 def leaf(self,root,tip,width,normal,color,bone,tile,curve=0.,segments=4,eye=False):
  # Round tapered pennaceous blade with a central raised rachis, curved instead
  # of a cone or spike. Three points across each visible surface per ring.
  r,t=V(root),V(tip);N=V(normal).normalized();axis=(t-r).normalized();side=N.cross(axis).normalized();vs=[];fs=[];cs=[];ww=[];uv=[]
  n=segments; thick=.004
  for j in range(n+1):
   f=j/n;center=r.lerp(t,f)+N*(curve*sin(pi*f));w=width*(.13+.87*max(.01,sin(pi*f))**.65)*(1-.20*f)
   if eye:w=width*(.10+.90*max(.01,sin(pi*(f**1.7)))**.42)
   for q in (-1,0,1):
    pos=center+side*w*q-N*thick*abs(q);vs.append(pos);cs.append(tuple(color)+(1,));ww.append({bone:1.});uv.append(self.uv_at(tile,(q+1)/2,f))
  # Shared crest and bevel perimeter, double-sided material supplies underside; no degenerate faces.
  for j in range(n):
   for i in range(2):
    a=j*3+i;b=a+1;c=a+3;d=c+1;fs.extend([(a,c,d),(a,d,b)])
  self.add(vs,fs,cs,ww,uv)
 def finish(self,name,mat,arm=None):
  me=bpy.data.meshes.new(name+'_mesh'); me.from_pydata(self.v,[],self.f);me.update()
  # Recalculate closed surface face orientation, open feathers intentionally double-sided.
  import bmesh
  bm=bmesh.new();bm.from_mesh(me);bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces));bm.to_mesh(me);bm.free()
  ca=me.color_attributes.new(name='AnimalTint',type='BYTE_COLOR',domain='POINT')
  for a,c in zip(ca.data,self.col):a.color=c
  me.color_attributes.active_color=ca
  uv=me.uv_layers.new(name='FeatherAtlas')
  # Use one atlas tile per triangle; never interpolate UVs through other tile
  # pigment regions. Core triangles at head/bare-skin boundary use majority tile.
  from collections import Counter
  for poly in me.polygons:
   data=[self.uv[me.loops[i].vertex_index] for i in poly.loop_indices]
   tiles=[(int(u*4),int(v*4)) for u,v in data];tx,ty=Counter(tiles).most_common(1)[0][0]
   local=[(u*4-a,v*4-b) for (u,v),(a,b) in zip(data,tiles)]
   for li,(u,v) in zip(poly.loop_indices,local):uv.data[li].uv=((tx+clamp(u,.015,.985))/4,(ty+clamp(v,.015,.985))/4)
  for p in me.polygons:p.use_smooth=True
  o=bpy.data.objects.new(name,me);bpy.context.collection.objects.link(o);o.data.materials.append(mat)
  if arm:
   for bone in arm.data.bones:
    g=o.vertex_groups.new(name=bone.name)
    for i,w in enumerate(self.w):
     if bone.name in w and w[bone.name]>.00001:g.add([i],w[bone.name],'REPLACE')
   mod=o.modifiers.new('Weighted avian articulation','ARMATURE');mod.object=arm;o.parent=arm
  return o

def anatomy(kind):
 body,head,hr,leg,bill=ANATOMY[kind];bx,by,bz,z=body;hx,hz=head;rx,ry,rz=hr
 # Curved neck centerline connects continuous breast to skull. Ratites have
 # long skinny necks, waterfowl S necks, quail tucked head, immature short necks.
 if kind=='goose':p=[(.20,z+.03),(.29,z+.15),(.23,z+.32),(.24,z+.47),(.33,hz-.10),(hx-.04,hz-.035)]
 elif kind in RATITE:p=[(.14,z+.04),(.20,z+.15),(.15,z+.24),(.15,z+.32),(.19,hz-.08),(hx-.02,hz-.02)]
 elif kind in PEA:p=[(.21,z+.02),(.28,z+.13),(.23,z+.27),(.24,z+.39),(.29,hz-.10),(hx-.025,hz-.025)]
 elif kind in WATER:p=[(.23,z+.005),(.36,z+.08),(.37,z+.18),(.35,hz-.13),(hx-.055,hz-.035)]
 elif kind in TURKEY or kind=='guinea':p=[(.23,z+.06),(.30,z+.15),(.29,z+.29),(.32,hz-.115),(hx-.04,hz-.027)]
 else:p=[(.16,z+.03),(.26,z+.11),(hx-.12,hz-.14),(hx-.035,hz-.035)]
 narrow=.065 if kind in RATITE else .085 if kind in PEA else .094 if kind in TURKEY or kind=='guinea' else ry*.94
 rays=[max(narrow*1.4,by*.72),max(narrow*1.27,by*.48)]+[narrow]*(len(p)-3)+[max(narrow*.83,ry*.7)]
 return body,head,hr,leg,bill,[(x,0,zz) for x,zz in p],rays
def clear():
 bpy.ops.object.mode_set(mode='OBJECT') if bpy.context.object and bpy.context.object.mode!='OBJECT' else None
 bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
 # Reset all unused data between individual independently editable source exports.
 for seq in [bpy.data.meshes,bpy.data.armatures,bpy.data.materials,bpy.data.images,bpy.data.actions,bpy.data.cameras,bpy.data.lights]:
  for item in list(seq):
   if item.users==0:seq.remove(item)
def material(kind):
 mat=bpy.data.materials.new('OriginFall '+kind+' plumage');mat.use_nodes=True;mat.use_backface_culling=False
 nt=mat.node_tree;p=nt.nodes.get('Principled BSDF');p.inputs['Roughness'].default_value=.78
 vertex=nt.nodes.new('ShaderNodeVertexColor');vertex.layer_name='AnimalTint';tx=nt.nodes.new('ShaderNodeTexImage');tx.image=atlas(kind);tx.label='Packed original species plumage atlas'
 mix=nt.nodes.new('ShaderNodeMixRGB');mix.blend_type='MULTIPLY';mix.inputs[0].default_value=1
 nt.links.new(vertex.outputs['Color'],mix.inputs[1]);nt.links.new(tx.outputs['Color'],mix.inputs[2]);nt.links.new(mix.outputs[0],p.inputs['Base Color'])
 nmtex=nt.nodes.new('ShaderNodeTexImage');nmtex.image=feather_normals(kind);nmtex.label='Packed fine feather/skin tangent relief';nm=nt.nodes.new('ShaderNodeNormalMap');nm.inputs['Strength'].default_value=.48;nt.links.new(nmtex.outputs[0],nm.inputs['Color']);nt.links.new(nm.outputs['Normal'],p.inputs['Normal'])
 return mat,tx,p

def create_rig(aid,H,kind):
 body,(hx,hz),hr,(hipx,hipz,hox,hoz,ax,az),_,neck,_=anatomy(kind);bx,by,bz,z=body;rx,ry,rz=hr
 arm=bpy.data.armatures.new(aid+'_skeleton');o=bpy.data.objects.new(aid+'_rig',arm);bpy.context.collection.objects.link(o);o.show_in_front=True;bpy.context.view_layer.objects.active=o;o.select_set(True);bpy.ops.object.mode_set(mode='EDIT')
 def bone(n,h,t,p=None):
  b=arm.edit_bones.new(n);b.head=V(h)*H;b.tail=V(t)*H
  if p:b.parent=arm.edit_bones[p]
 bone('body',(0,0,z-.10),(.13,0,z+.10))
 bone('neck',neck[0],neck[-2],'body');bone('head',neck[-2],(hx+.06,0,hz),'neck');bone('tail',(-bx*.65,0,z+.055),(-bx-.19,0,z+.13),'body')
 if kind in {'turkeytom','peacock'}:
  # 13 individually articulated train/rectrix feathers retain original tail
  # parent; display fans open, natural locomotion folds train aft.
  fan_h=.69 if kind=='turkeytom' else .85;fan_w=fan_h if kind=='peacock' else .66
  tc=(-bx*.73,0,z+.055)
  for j in range(13):
   a=-1.20+2.40*j/12;bone(f'fan_{j:02d}',tc,(-bx-.12-.045*cos(a),fan_w*sin(a),z+fan_h*cos(a)),'tail')
 for s,side in [(-1,'L'),(1,'R')]:
  y=s*by*.57
  bone('wing_'+side,(bx*.42,s*by*.63,z+.12),(-bx*.65,s*by,z+.02),'body')
  bone('leg_'+side,(hipx,y,hipz),(hox,y,hoz),'body')
  bone('foot_'+side,(hox,y,hoz),(ax,y,az),'leg_'+side)
  bone('toe_'+side,(ax,y,az),(ax+.12,y,.016),'foot_'+side)
 bpy.ops.object.mode_set(mode='OBJECT');o.select_set(False)
 return o

def core_color(kind,p,body,head,hr):
 bx,by,bz,z=body;hx,hz=head;rx,ry,rz=hr; x,y,zz=p
 base,wcol,dark,neck=PAL[kind];headt=smooth((zz-z-bz*.38)/max(.09,hz-z-bz*.38))*smooth((x-.065)/.24)
 c=rgb(base,neck,headt);tile=3 if headt>.48 else 0
 # Real pigment patch placements in anatomically recognizable regions.
 if kind=='drake':
  c=rgb(base,(.21,.072,.031),smooth((x-.06)/.27)*(1-headt));c=rgb(c,neck,smooth((zz-.47)/.10)*smooth((x-.18)/.14));c=rgb(c,(.92,.89,.80),exp(-((zz-.515)/.018)**2)*smooth((x-.23)/.06))
 if kind=='duckling':
  c=rgb((.81,.58,.19),dark,smooth((zz-z-.11)/.10)*smooth((.25-x)/.16));stripe=exp(-((zz-(hz+.013))/.027)**2)*smooth((x-hx+.15)/.07);c=rgb(c,dark,.85*stripe)
 if kind in {'chick','quailchick','keet','poult','gosling'}:
  if kind!='chick':c=rgb(c,dark,smooth((zz-z-.10)/.15)*(.30+.45*smooth((abs(y)-by*.1)/by*.7)))
  tile=9
 if kind=='guinea':
  c=rgb((.68,.72,.70),neck,headt);tile=0
 if kind=='pigeon':
  n=smooth((zz-z-.14)/.10)*(1-smooth((zz-hz+.07)/.11));iris=rgb((.045,.20,.15),(.20,.065,.17),smooth((x-.25)/.19));c=rgb(c,iris,n*.95)
 if kind in PEA:
  if kind=='peacock':c=rgb(c,(.025,.19,.54),headt*.88)
  else:c=rgb(c,(.62,.56,.43),smooth((x-.12)/.19)*(1-headt)*.65)
 if kind in RATITE or kind in TURKEY or kind=='guinea':
  bare=smooth((zz-z-bz*.65)/.12)*smooth((x-.10)/.16);c=rgb(c,neck,bare);tile=0 if kind=='guinea' else (7 if bare>.48 else 0)
 if kind=='muscovy':c=rgb(c,(.64,.65,.60),exp(-((x-.14)/.18)**2)*exp(-((zz-z-.17)/.10)**2)*.55)
 # Mild underside/dorsal shading; actual feather relief is full texture, not geometry noise.
 shade=.86+.11*smooth((zz-z)/bz)+.07*sin(13*x+8*zz)
 return tuple(clamp(a*shade) for a in c),tile

def build_core(B,H,kind,mat,tier):
 body,head,hr,legs,bill,neck,rays=anatomy(kind);bx,by,bz,z=body;hx,hz=head;rx,ry,rz=hr
 core=Builder(H)
 # Two anatomically overlapping masses: sculpted breast and rump. Continuous
 # voxel union ensures no separate ball seams at breast, neck and head.
 core.ell((-.035,0,z),(bx*.93,by,bz),(.5,.5,.5),'body',0,n=30,m=18,rot=.05 if kind in WATER else -.08)
 core.ell((bx*.31,0,z-.015),(bx*.55,by*.87,bz*.89),(.5,.5,.5),'body',0,n=24,m=14,rot=-.16)
 core.sweep(neck,rays,(.5,.5,.5),'neck',0,n=24,flat=.92)
 core.ell((hx-.006,0,hz-.012),(rx,ry,rz),(.5,.5,.5),'head',0,n=26,m=18,rot=-.12)
 tmp=core.finish('TEMP_anatomical_union',mat);bpy.context.view_layer.objects.active=tmp
 rem=tmp.modifiers.new('Continuous breast/neck/head union','REMESH');rem.mode='VOXEL';rem.voxel_size=H*.012
 bpy.ops.object.modifier_apply(modifier=rem.name)
 sm=tmp.modifiers.new('Smooth biologic contours','SMOOTH');sm.factor=.70;sm.iterations=7;bpy.ops.object.modifier_apply(modifier=sm.name)
 tri=tmp.modifiers.new('Triangulate','TRIANGULATE');bpy.ops.object.modifier_apply(modifier=tri.name)
 target={0:94,1:204,2:580}[tier];dec=tmp.modifiers.new('Measured body triangle budget','DECIMATE');dec.ratio=min(1,target/max(1,len(tmp.data.polygons)));bpy.ops.object.modifier_apply(modifier=dec.name)
 vs=[v.co/H for v in tmp.data.vertices];faces=[tuple(p.vertices) for p in tmp.data.polygons];colors=[];uv=[];weights=[]
 for p in vs:
  c,tile=core_color(kind,p,body,head,hr);colors.append(c+(1.,));x,y,zz=p
  # Smoothly blend neck joints as a function of headward progression; a rigid
  # body/neck boundary would tear or kink during pecking and drinking.
  wn=smooth((zz-z-bz*.34)/max(.055,(hz-z)*.37))*smooth((x-.055)/.18)
  wh=smooth((zz-(hz-rz*1.35))/max(.04,rz*.75))*smooth((x-(hx-rx*1.3))/max(.035,rx*.62))
  wh*=wn;weights.append({'body':1-wn,'neck':wn-wh,'head':wh})
  # Lateral anatomical projection avoids repeating a single UV on broad surface.
  # U progresses head-tail and V along torso height; use separate head tile.
  u=.5-x/(max(bx,hx+rx)*2.18);v=(zz-.015)/max(.20,hz+rz+.10)+abs(y)*.07
  uv.append(B.uv_at(tile,u,v))
 B.add(vs,faces,colors,weights,uv);bpy.data.objects.remove(tmp,do_unlink=True)

def shell(B,kind,mat,tier):
 body,head,hr,legs,bill_len,neck,rays=anatomy(kind);bx,by,bz,z=body;hx,hz=head;rx,ry,rz=hr;hipx,hipz,hox,hoz,ax,az=legs
 base,wing,dark,neckcol=PAL[kind];legcol=(.42,.225,.077) if kind not in RATITE else (.25,.20,.17)
 if kind in WATER:legcol=(.67,.29,.065) if kind not in {'goose','gosling'} else (.55,.25,.064)
 if kind in {'pigeon','squab'}:legcol=(.47,.15,.135)
 if kind in {'guinea','emu'}:legcol=(.24,.25,.24)
 billcol=(.64,.40,.12) if kind not in RATITE else (.37,.29,.23)
 if kind in WATER:billcol=(.78,.43,.077) if kind not in {'muscovy','duckling','gosling'} else (.53,.26,.13)
 if kind in {'pigeon','squab','quail','quailchick','peahen','peacock'}:billcol=(.36,.24,.14)
 bare=(.49,.055,.038)
 if kind=='guinea':wing=(.75,.76,.72)
 for s,side in [(-1,'L'),(1,'R')]:
  # Tucked wing follows flank; tapered primaries lay in aligned, overlapping
  # layers instead of a round disk with disconnected spikes.
  yc=s*by*.82;bone='wing_'+side
  if tier>0:
   B.ell((-.07,yc,z+.035),(bx*.73,by*.31,bz*.68),wing,bone,1,n=11 if tier==2 else 7,m=5 if tier==2 else 3,rot=-.16,
         pattern=(lambda p,c:rgb(c,dark,.68*max(exp(-((p.x+bx*.20)/.035)**2),exp(-((p.x-bx*.03)/.03)**2)))) if kind=='pigeon' else None)
  count=6 if tier==2 else 2 if tier==1 else 1
  if kind in JUV:count=3 if tier==2 else 1
  for j in range(count):
   f=j/max(1,count-1);root=(bx*.17-.10*f,yc+s*by*.23,z+bz*(.38-.60*f));tip=(-bx*(.97+.12*f),yc+s*by*(.09-.025*f),z+bz*(.04-.45*f))
   c=rgb(wing,dark,.48 if f>.40 and kind!='ostrich' else .18)
   if kind=='drake' and (j==1 or j==2):c=(.04,.11,.42)
   if kind=='duck' and (j==1 or j==2):c=(.045,.09,.22)
   if kind=='ostrich':c=(.78,.75,.66)
   if kind=='muscovy':c=(.66,.67,.62) if j<3 else dark
   B.leaf(root,tip,(bz*.18 if tier==2 else bz*.24), (0,s,.15),c,bone,1,curve=by*.035,segments=3 if tier==2 else 2)
  # Feathery thigh, flexed hock, actual metatarsal and separate toes. The
  # three leg bones correspond to upper limb, tarsus and plantar digits.
  y=s*by*.57;hip=(hipx,y,hipz);hock=(hox,y,hoz);ank=(ax,y,az)
  rad=(.031 if kind not in RATITE else .026);rad*=.90 if kind in WATER else 1.
  if tier>0 and kind not in WATER:
   B.ell((lerp(hipx,hox,.28),y,lerp(hipz,hoz,.28)),(.072 if kind not in RATITE else .052,.06 if kind not in RATITE else .046,.115 if kind not in RATITE else .088),base,'leg_'+side,0,n=7 if tier==2 else 5,m=3)
  B.sweep([hip,hock],[rad*1.4,rad],legcol,'leg_'+side,12,n=6 if tier==2 else 4)
  B.sweep([hock,ank],[rad,rad*.72],legcol,'foot_'+side,12,n=6 if tier==2 else 4)
  toe_len=.14 if kind not in RATITE else .13
  if kind in WATER:
   toes=[(ax+.10,y-.058,.019),(ax+.16,y,.017),(ax+.105,y+.058,.019)]
   # Anatomically plausible three splayed digits with continuous webbing.
   B.leaf((ax,y,.028),(ax+.144,y,.018),.078,(0,0,1),legcol,'toe_'+side,12,segments=3 if tier==2 else 2)
   if tier==2:
    for t in toes:B.sweep([ank,t],[rad*.42,rad*.16],legcol,'toe_'+side,12,n=4)
  else:
   toes=[(-.042,.77),(0,1),(.041,.85)] if kind!='ostrich' else [(-.026,.72),(.014,1)]
   if tier==0:toes=[(0,.90)]
   elif tier==1:toes=[(-.023,.75),(.023,.92)]
   for j,(spread,factor) in enumerate(toes):
    t=(ax+toe_len*factor,y+spread,.019);mid=(ax+toe_len*.53*factor,y+spread*.45,.024)
    B.sweep([ank,mid,t] if tier==2 else [ank,t],[rad*.50,rad*.32,rad*.14] if tier==2 else [rad*.46,rad*.13],legcol,'toe_'+side,12,n=4 if tier==2 else 3)
    if tier==2:B.sweep([t,(t[0]+.017,t[1],.011)],[rad*.19,.0018],(.18,.14,.10),'toe_'+side,5,n=3)
   if tier==2 and kind not in RATITE:
    B.sweep([ank,(ax-.055,y+s*.023,.018)],[rad*.42,rad*.14],legcol,'toe_'+side,12,n=4)
  # Recessed darker eye surround, restrained iris, black cornea and small glint.
  eye=(hx+rx*.20,s*ry*.81,hz+rz*.19);er=min(.024,rz*.18 if kind not in JUV else rz*.16)
  if tier>=1:
   B.ell((eye[0],eye[1],eye[2]),(er*1.28,er*.54,er*1.24),(.15,.092,.037) if kind not in {'pigeon','rooster'} else (.59,.19,.045),'head',6,n=7 if tier==2 else 5,m=3)
   B.ell((eye[0]+er*.14,eye[1]+s*er*.52,eye[2]),(er*.81,er*.48,er*.80),(.006,.006,.005),'head',6,n=7 if tier==2 else 5,m=3)
   if tier==2:B.ell((eye[0]+er*.15,eye[1]+s*er*.88,eye[2]+er*.36),(er*.22,er*.17,er*.22),(.93,.92,.82),'head',6,n=5,m=3)
 # Species-specific bills, mandible line and nostrils. Waterfowl flattened
 # shovel, goose shorter taper and more triangular section, granivore short.
 start=(hx+rx*.73,0,hz-rz*.18);end=(start[0]+bill_len,0,start[2]-.022)
 wd=ry*.66 if kind in WATER else ry*.47;flat=2.2 if kind in WATER else 1.10
 if kind in {'goose','gosling'}:flat=1.45
 B.sweep([start,(start[0]+bill_len*.38,0,start[2]+.005),(start[0]+bill_len*.82,0,end[2]),end] if tier==2 else [start,(start[0]+bill_len*.65,0,end[2]),end], [wd/flat,wd*(1.03 if kind in WATER else .63)/flat,wd*(.94 if kind in WATER else .26)/flat,wd*.62/flat if kind in WATER and kind not in {'goose','gosling'} else .0025] if tier==2 else [wd/flat,wd*(.80 if kind in WATER else .45)/flat,wd*.44/flat if kind in WATER else .003],billcol,'head',5,n=7 if tier==2 else 5,flat=flat)
 if tier==2:
  for s in [-1,1]:
   npos=(start[0]+bill_len*.27,s*wd*.86,start[2]+wd*.12)
   B.ell(npos,(max(.008,bill_len*.065),.0035,.005),(.15,.085,.018),'head',6,n=5,m=3)
 # Continuous scalloped comb and bilateral wattles; no disjoint spikes.
 if kind in ('hen','rooster') and tier>0:
  h=.078 if kind=='rooster' else .047;scallops=5 if kind=='rooster' else 4;rows=2*scallops+1 if tier==2 else 7
  vs=[];faces=[];cs=[];ww=[];uv=[]
  # Single continuous serrated comb flesh, thicker at base, naturally narrow crest.
  for j in range(rows):
   f=j/(rows-1);x=hx-rx*.80+f*rx*1.48;basez=hz+rz*.70+rz*.14*sin(pi*f)
   top=basez+h*(.32+.68*abs(sin(pi*scallops*f)))*(.62+.38*sin(pi*f))
   for y,zz in [(-.019,basez),(.019,basez),(-.004,top),(.004,top)]:
    vs.append((x,y,zz));cs.append(bare+(1,));ww.append({'head':1.});uv.append(B.uv_at(7,f,(zz-basez)/max(.002,top-basez)))
  for j in range(rows-1):
   a=j*4;b=a+4
   for k,l in [(0,1),(1,3),(3,2),(2,0)]:faces.extend([(a+k,b+k,b+l),(a+k,b+l,a+l)])
  faces.extend([(0,2,3),(0,3,1),(len(vs)-4,len(vs)-3,len(vs)-1),(len(vs)-4,len(vs)-1,len(vs)-2)])
  B.add(vs,faces,cs,ww,uv)
  for s in [-1,1]:B.ell((hx+rx*.40,s*ry*.33,hz-rz*.77),(.033,.021,.056 if kind=='rooster' else .036),bare,'head',7,n=7 if tier==2 else 5,m=3)
 elif kind in TURKEY and tier>0:
  B.ell((hx+rx*.18,0,hz-rz*.78),(.050,.034,.063),bare,'head',7,n=8 if tier==2 else 5,m=4 if tier==2 else 3)
  if kind=='turkeytom':
   B.sweep([(hx+rx*.47,0,hz+rz*.36),(hx+rx*.94,0,hz-rz*.59),(hx+rx*1.2,0,hz-rz)], [.019,.017,.005],(.46,.07,.05),'head',7,n=5)
 elif kind=='guinea' and tier>0:
  B.sweep([(hx-rx*.25,0,hz+rz*.62),(hx-rx*.35,0,hz+rz+.072)],[.038,.004],(.30,.18,.095),'head',7,n=6)
  for s in [-1,1]:B.ell((hx+rx*.32,s*ry*.39,hz-rz*.68),(.037,.019,.036),bare,'head',7,n=6,m=3)
 elif kind in PEA and tier>0:
  for j in range(5 if tier==2 else 3):
   a=(j-(2 if tier==2 else 1))*.021;root=(hx-rx*.25,0,hz+rz*.75);tip=(hx-rx*.72,a,hz+rz+.095-.012*abs(a/.02))
   B.sweep([root,tip],[.004,.0025],neckcol,'head',3,n=3)
   B.leaf(V(tip)-V((0,0,.02)),V(tip)+V((-.009,0,.018)),.011,(1,0,0),neckcol,'head',3,segments=2)
 elif kind=='muscovy' and tier>0:
  for s in [-1,1]:
   for j in range(4 if tier==2 else 2):
    xx=hx+rx*(.30+.19*j);zz=hz-rz*(.25-.16*j);yy=s*ry*(.84-.085*j)
    B.ell((xx,yy,zz),(.028,.012,.027),bare,'head',7,n=6 if tier==2 else 5,m=3)
 if kind in ('pigeon','squab') and tier>0:B.ell((start[0]+.008,0,start[2]+.016),(.026,.029,.017),(.61,.54,.47),'head',7,n=7 if tier==2 else 5,m=3)
 # Articulated species tails; peacock fan ocelli are actual per-feather UV
 # field (not floating colored diamonds), turkey bands and rounded ends.
 tc=V((-bx*.73,0,z+.055))
 if kind in {'turkeytom','peacock'}:
  count=13 if tier==2 else 7 if tier==1 else 4
  fan_h=.69 if kind=='turkeytom' else .85;fan_w=.66 if kind=='turkeytom' else .85
  for j in range(count):
   a=-1.20+2.40*j/(count-1);tip=V((-bx-.12-.045*cos(a),fan_w*sin(a),z+fan_h*cos(a)))
   B.leaf(tc,tip,(.092 if kind=='peacock' else .085)*(13/count), (1,0,-.10),(1,1,1) if kind=='peacock' else rgb(wing,dark,.2+.16*(j%2)),f'fan_{round(j*12/(count-1)):02d}',8 if kind=='peacock' else 2,curve=-.035,segments=6 if tier==2 else 3,eye=True)
 elif kind=='rooster':
  count=5 if tier==2 else 3 if tier==1 else 2
  # Multiple naturally hanging sickle-feather vanes, not single pointed spike.
  for j in range(count):
   a=(j-(count-1)/2)*.045;start=tc;mid=V((-bx-.20,a*.7,z+.36-.03*abs(j-(count-1)/2)));tip=V((-bx-.43,a*1.3,z+.22-.045*abs(j-(count-1)/2)))
   B.leaf(start,mid,.045,(0,1,0),rgb(dark,(.035,.12,.055),.35),'tail',2,curve=.018,segments=3 if tier==2 else 2)
   B.leaf(mid,tip,.040,(0,1,0),rgb(dark,(.025,.105,.065),.36),'tail',2,curve=.05,segments=4 if tier==2 else 2)
 else:
  count=(5 if tier==2 else 3 if tier==1 else 2) if kind not in JUV else (3 if tier==2 else 2)
  lengths={'hen':(.23,.22),'turkeyhen':(.30,.07),'duck':(.19,.035),'drake':(.19,.07),'goose':(.17,.035),'pigeon':(.29,.028),'peahen':(.31,.03),'ostrich':(.15,.05),'emu':(.095,.05),'muscovy':(.22,.03)}
  ln,rise=lengths.get(kind,(.10,.034))
  for j in range(count):
   a=(j-(count-1)/2)*by*.17;tip=V((-bx-ln*(1-.08*abs(j-(count-1)/2)),a,z+rise));B.leaf(tc,tip,by*(.25 if kind=='hen' else .19),(0,1,.3) if kind=='hen' else (0,0,1),rgb(dark,wing,.22 if kind not in {'ostrich','emu'} else .68),'tail',2,curve=.015,segments=3 if tier==2 else 2)
  if kind=='drake' and tier>=1:B.sweep([tc,(-bx-.075,0,z+.12),(-bx-.155,0,z+.155),(-bx-.19,0,z+.115)], [.026,.025,.018,.003],dark,'tail',2,n=5)

def normalize_weights(o):
 for v in o.data.vertices:
  total=sum(g.weight for g in v.groups)
  if total<1.e-6:o.vertex_groups['body'].add([v.index],1,'REPLACE')
  elif abs(total-1)>1e-5:
   for g in list(v.groups):o.vertex_groups[g.group].add([v.index],g.weight/total,'REPLACE')
def make_lods(aid,H,kind,mat,rig):
 result={}
 for tier,name,cap in [(2,'R0',1490),(1,'R1',490),(0,'R2',196)]:
  B=Builder(H);build_core(B,H,kind,mat,tier);shell(B,kind,mat,tier);o=B.finish(aid+'_'+name,mat,rig)
  o['primary_id']=aid;o['lod']=name;o['source']='OriginFall original refined domestic bird'
  if len(o.data.polygons)>cap:
   bpy.context.view_layer.objects.active=o;d=o.modifiers.new('Triangle budget','DECIMATE');d.ratio=cap/len(o.data.polygons);bpy.ops.object.modifier_move_up(modifier=d.name);bpy.ops.object.modifier_apply(modifier=d.name)
  o.data.validate(verbose=False,clean_customdata=False);o.data.update();normalize_weights(o);assert not o.data.validate(verbose=False,clean_customdata=False);result[name]=o
 return result
def rot_world(rig,bn,axis,angle):
 bone=rig.data.bones[bn];local=bone.matrix_local.to_quaternion().inverted()@V(axis);rig.pose.bones[bn].rotation_quaternion=Quaternion(local,angle)
def wing_pose(rig,side,s,yaw,flap):
 bn='wing_'+side;rest=rig.data.bones[bn].matrix_local.to_quaternion();q=Quaternion((1,0,0),s*flap)@Quaternion((0,0,1),-s*yaw);rig.pose.bones[bn].rotation_quaternion=rest.inverted()@q@rest

def pose_reset(rig):
 for pb in rig.pose.bones:pb.rotation_mode='QUATERNION';pb.rotation_quaternion=Quaternion();pb.location=(0,0,0);pb.scale=(1,1,1)
def local_rot(rig,bn,rotation):rig.pose.bones[bn].rotation_quaternion=rotation

def set_hock(rig,side,target):
 # Exactly solve two rest-segment lengths in the sagittal plane. The knee/hock
 # remains backward; toe rotation compensates parent segments to remain level.
 leg='leg_'+side;foot='foot_'+side;toe='toe_'+side
 l=rig.data.bones[leg];f=rig.data.bones[foot];t=rig.data.bones[toe]
 hip=l.head_local;old_h=f.head_local;old_ank=t.head_local
 la=(old_h-hip).length;lb=(old_ank-old_h).length
 dest=V((target[0],hip.y,target[1]));delta=dest-hip;d=delta.length
 d=clamp(d,abs(la-lb)+1e-5,la+lb-1e-5);direction=delta.normalized();anchor=hip+direction*d
 along=(la*la-lb*lb+d*d)/(2*d);height=sqrt(max(0.,la*la-along*along));perp=V((direction.z,0,-direction.x));h=hip+direction*along+perp*height
 # Both desired global rotations transform each rest vector. Relative foot
 # rotation removes leg global rotation so the solved lower limb actually lands.
 q1=(old_h-hip).rotation_difference(h-hip);q2=(old_ank-old_h).rotation_difference(anchor-h)
 a=l.matrix_local.to_quaternion();b=f.matrix_local.to_quaternion();c=t.matrix_local.to_quaternion()
 local_rot(rig,leg,a.inverted()@q1@a);local_rot(rig,foot,b.inverted()@q1.inverted()@q2@b);local_rot(rig,toe,c.inverted()@q2.inverted()@c)
def actions(aid,rig,H,kind):
 rig.animation_data_create();sc=bpy.context.scene;sc.render.fps=30
 names=['idle_peck','idle','walk','run','drink','peck','rest','rise','alert','preen','flap','attack','hurt','death']
 if kind in WATER:names+=['swim','dabble']
 if kind in FLY:names+=['fly']
 if kind in {'turkeytom','peacock'}:names+=['display']
 for name in names:
  action=bpy.data.actions.new(aid+'_'+name if name=='idle_peck' else name);rig.animation_data.action=action
  # Legacy clip had exact 1,15,30 local neck/head Euler 0,-.14,0;
  # preserve original named motion while others use anatomical world-axis transforms.
  frames=[1,15,30] if name=='idle_peck' else list(range(1,32,3))
  for frame in frames:
   pose_reset(rig);u=(frame-1)/(frames[-1]-1);p=2*pi*u;f=sin(pi*u)**2
   if name=='idle_peck':
    bend=-.14 if frame==15 else 0;local_rot(rig,'neck',Quaternion((0,1,0),bend));local_rot(rig,'head',Quaternion((0,1,0),bend*.5))
   elif name in {'walk','run'}:
    strength=.12 if name=='walk' else .19
    for side,phase in [('L',p),('R',p+pi)]:
     t=rig.data.bones['toe_'+side].head_local;lift=max(0.,sin(phase))*(.070 if name=='walk' else .115)*H;x=cos(phase)*strength*H
     set_hock(rig,side,(t.x+x,t.z+lift))
    rot_world(rig,'neck',(0,1,0),.060*sin(p*2));rot_world(rig,'head',(0,1,0),-.04*sin(p*2));rot_world(rig,'tail',(0,1,0),.045*sin(p))
   elif name in {'drink','peck','dabble'}:
    angle=(.82 if kind in WATER else .68 if kind in RATITE else .88)*f
    rot_world(rig,'neck',(0,1,0),angle);rot_world(rig,'head',(0,1,0),(.34 if name!='drink' else -.20)*f);rot_world(rig,'tail',(0,1,0),-.105*f)
   elif name in {'rest','rise','death'}:
    amount=(f if name=='rest' else (1-u) if name=='rise' else u)
    # Crouch at hocks while body lowers, not a rigid body sinking through floor.
    rise=.10*H*amount;body=rig.data.bones['body'];rig.pose.bones['body'].location=body.matrix_local.to_quaternion().inverted()@V((0,0,-rise))
    for side in ['L','R']:
     t=rig.data.bones['toe_'+side].head_local;set_hock(rig,side,(t.x-.035*H*amount,t.z+rise))
    rot_world(rig,'neck',(0,1,0),.34*amount);rot_world(rig,'head',(0,1,0),-.10*amount)
    if name=='death':rot_world(rig,'body',(1,0,0),1.13*amount)
   elif name=='alert':rot_world(rig,'neck',(0,1,0),-.17*f);rot_world(rig,'head',(0,0,1),.18*sin(p));rot_world(rig,'tail',(0,1,0),-.08*f)
   elif name=='preen':rot_world(rig,'neck',(0,0,1),.62*f);rot_world(rig,'head',(0,0,1),.54*f);q=rig.pose.bones['head'].rotation_quaternion.copy();rot_world(rig,'head',(0,1,0),.28*f);rig.pose.bones['head'].rotation_quaternion=q@rig.pose.bones['head'].rotation_quaternion
   elif name=='flap':
    for side,s in [('L',-1),('R',1)]:wing_pose(rig,side,s,1.10*f,(.40+.45*sin(3*p))*f)
    rot_world(rig,'neck',(0,1,0),-.09*f);rot_world(rig,'tail',(0,1,0),.13*sin(p)*f)
   elif name=='fly':
    # Actual articulated outward swept-wing pose and two wingstrokes; in-place
    # visual flight only, world renderer owns trajectory and height.
    for side,s in [('L',-1),('R',1)]:
     wing_pose(rig,side,s,1.38+.10*sin(p*2),.70*sin(p*2))
     rot_world(rig,'leg_'+side,(0,1,0),-.38);rot_world(rig,'foot_'+side,(0,1,0),.72);rot_world(rig,'toe_'+side,(0,1,0),.28)
    rot_world(rig,'neck',(0,1,0),-.10+.065*sin(p*2));rot_world(rig,'tail',(0,1,0),.06*sin(p*2))
   elif name=='attack':
    # Short defensive gesture only; ratites raise one foot, other species
    # lunge/peck or threaten with an outward wing flick.
    if kind in RATITE:
     toe=rig.data.bones['toe_L'].head_local;set_hock(rig,'L',(toe.x+.17*H*f,toe.z+.12*H*f));rot_world(rig,'neck',(0,1,0),.15*f)
    else:
     rot_world(rig,'neck',(0,1,0),.52*f);rot_world(rig,'head',(0,1,0),.28*f)
     for side,s in [('L',-1),('R',1)]:wing_pose(rig,side,s,.25*f,.19*f)
    rot_world(rig,'tail',(0,1,0),-.10*f)
   elif name=='hurt':rot_world(rig,'neck',(0,1,0),-.19*f);rot_world(rig,'head',(0,0,1),.32*sin(p));rot_world(rig,'tail',(0,1,0),-.16*f)
   elif name=='swim':
    for side,phase in [('L',p),('R',p+pi)]:
     rot_world(rig,'leg_'+side,(0,1,0),.22*sin(phase));rot_world(rig,'foot_'+side,(0,1,0),.34*sin(phase-.70));rot_world(rig,'toe_'+side,(0,1,0),.22*sin(phase-.95))
    rot_world(rig,'neck',(0,1,0),.045*sin(2*p));rot_world(rig,'tail',(0,1,0),.055*sin(p))
   elif name=='display':
    rot_world(rig,'tail',(0,1,0),-.25*f);rot_world(rig,'neck',(0,1,0),-.11*f)
    for side,s in [('L',-1),('R',1)]:rot_world(rig,'wing_'+side,(1,0,0),s*.12*f)
   else:
    rot_world(rig,'neck',(0,1,0),.025*sin(p));rot_world(rig,'head',(0,0,1),.064*sin(p));rot_world(rig,'tail',(0,1,0),.037*sin(p))
   if kind in {'turkeytom','peacock'} and name!='idle_peck':
    fold=1-f if name=='display' else .72 if name=='attack' else 1.
    for j in range(13):
     a=-1.20+2.40*j/12;rot_world(rig,f'fan_{j:02d}',(1,0,0),a*.88*fold)
    # Tilt the now folded train backward toward body axis, retain locomotion
    # tail gesture as a local additive rotation. No open fan during flight.
    q=rig.pose.bones['tail'].rotation_quaternion.copy();rot_world(rig,'tail',(0,1,0),-1.05*fold);rig.pose.bones['tail'].rotation_quaternion=q@rig.pose.bones['tail'].rotation_quaternion
   if name in {'rest','rise','death'}:
    bpy.context.view_layer.update();mesh=next(x for x in rig.children if x.name.endswith('_R0'));ev=mesh.evaluated_get(bpy.context.evaluated_depsgraph_get());em=ev.to_mesh();minz=min((ev.matrix_world@v.co).z for v in em.vertices);ev.to_mesh_clear()
    # Correct only penetration, never imply a simulated collision solve.
    if minz<.008*H:rig.pose.bones['body'].location+=rig.data.bones['body'].matrix_local.to_quaternion().inverted()@V((0,0,.008*H-minz))
   for pb in rig.pose.bones:
    pb.keyframe_insert('rotation_quaternion',frame=frame);pb.keyframe_insert('location',frame=frame)
  rig.animation_data.action=None;track=rig.animation_data.nla_tracks.new();track.name=action.name;track.strips.new(action.name,1,action);track.mute=False
 pose_reset(rig);sc.frame_set(1)
 return [aid+'_idle_peck']+names[1:]

def set_rest(rig):
 for t in rig.animation_data.nla_tracks:t.mute=True
 rig.animation_data.action=None;pose_reset(rig);bpy.context.scene.frame_set(1);bpy.context.view_layer.update()
def render(o,rig,where,view='side',action=None):
 sc=bpy.context.scene;set_rest(rig)
 if action:
  tr=next(t for t in rig.animation_data.nla_tracks if t.name==action);tr.mute=False;sc.frame_set(16 if action=='display' else 9);bpy.context.view_layer.update()
 for x in sc.objects:
  if x.type=='MESH':x.hide_render=x!=o;x.hide_set(x!=o)
 ev=o.evaluated_get(bpy.context.evaluated_depsgraph_get());me=ev.to_mesh();pts=[ev.matrix_world@v.co for v in me.vertices];ev.to_mesh_clear();lo=V(tuple(min(v[i] for v in pts) for i in range(3)));hi=V(tuple(max(v[i] for v in pts) for i in range(3)));center=(lo+hi)/2;span=max(hi-lo)
 sc.world.use_nodes=True;sc.world.node_tree.nodes.get('Background').inputs[0].default_value=(.54,.61,.70,1);sc.world.node_tree.nodes.get('Background').inputs[1].default_value=.65;sc.view_settings.view_transform='AgX'
 cam=bpy.data.objects.get('QA_Camera')
 if not cam:
  cd=bpy.data.cameras.new('QA_Camera');cam=bpy.data.objects.new('QA_Camera',cd);bpy.context.collection.objects.link(cam);cd.type='ORTHO';sc.camera=cam
 cam.location=center+V((1.75,-3.60,1.25) if view=='side' else (3.5,-2.2,1.25))*span;cam.rotation_euler=(center-cam.location).to_track_quat('-Z','Y').to_euler();cam.data.ortho_scale=span*1.20
 if o.name.startswith(('PAN-000005','PAN-000019')):
  # Auto-fit actual projected fan envelope, so broad display is not cropped.
  basis=cam.rotation_euler.to_matrix();inverse=basis.transposed();projected=[inverse@(p-center) for p in pts];xmin=min(q.x for q in projected);xmax=max(q.x for q in projected);ymin=min(q.y for q in projected);ymax=max(q.y for q in projected);cam.data.ortho_scale=max(xmax-xmin,ymax-ymin)*1.15;cam.location+=basis@V(((xmin+xmax)/2,(ymin+ymax)/2,0))
 for name,offset,power in [('QA_Key',(2,-3,4),190),('QA_Fill',(-2,1.6,2.2),135)]:
  light=bpy.data.objects.get(name)
  if not light:d=bpy.data.lights.new(name,'AREA');light=bpy.data.objects.new(name,d);bpy.context.collection.objects.link(light)
  light.location=center+V(offset)*span;light.rotation_euler=(center-light.location).to_track_quat('-Z','Y').to_euler();light.data.energy=power*span**2;light.data.size=span*2.0
 sc.render.engine='CYCLES';sc.cycles.samples=14;sc.cycles.use_denoising=False;sc.render.resolution_x=520;sc.render.resolution_y=520;sc.render.resolution_percentage=100;sc.render.image_settings.file_format='PNG';sc.render.film_transparent=True;sc.render.filepath=str(where);bpy.ops.render.render(write_still=True)
 set_rest(rig)

def build_one(i):
 clear();spec=CAT[i-1];name,kind,H,*_=spec;aid=f'PAN-{i:06d}';d=OUT/aid;d.mkdir(exist_ok=True);mat,tx,p=material(kind);rig=create_rig(aid,H,kind);meshes=make_lods(aid,H,kind,mat,rig);clips=actions(aid,rig,H,kind)
 rig['asset_id']=aid;rig['original_species']=name;rig['motion_scope']='Species-specific articulated in-place gait and local behaviors. Not flight or physical locomotion.'
 # QA actual initial, facial/front and gait frames; don't retain camera/light in source.
 render(meshes['R0'],rig,d/'R0.png');render(meshes['R0'],rig,d/'front.png',view='front');render(meshes['R0'],rig,d/'walk.png',action='walk');
 if kind in FLY:render(meshes['R0'],rig,d/'fly.png',action='fly')
 if kind in {'turkeytom','peacock'}:render(meshes['R0'],rig,d/'folded_train.png',action='walk')
 render(meshes['R1'],rig,d/'R1.png')
 for ob in list(bpy.context.scene.objects):
  if ob.name.startswith('QA_'):bpy.data.objects.remove(ob,do_unlink=True)
 for ob in meshes.values():ob.hide_render=False;ob.hide_set(ob!=meshes['R0'])
 # Keep all tracks stored but muted so authoring opens in clean bind pose.
 bpy.context.preferences.filepaths.save_version=0;src=d/(aid+'_REFINED_EDITABLE.blend');bpy.ops.wm.save_as_mainfile(filepath=str(src),compress=True)
 for o in meshes.values():o.hide_set(False)
 bpy.ops.object.select_all(action='DESELECT');rig.select_set(True)
 for o in meshes.values():o.select_set(True)
 for track in rig.animation_data.nla_tracks:track.mute=False
 # GLTF runtime multiplies texture by COLOR_0; Blender authoring preview uses MixRGB.
 mat.node_tree.links.new(tx.outputs[0],p.inputs['Base Color'])
 glb=d/(aid+'_Refined_mobile.glb');bpy.ops.export_scene.gltf(filepath=str(glb),export_format='GLB',use_selection=True,export_extras=True,export_animations=True,export_animation_mode='NLA_TRACKS',export_vertex_color='ACTIVE',export_all_vertex_colors=False,export_nla_strips=True)
 old=BASE/('birds001' if i<=12 else 'birds002')/('Priority_Birds_001.glb' if i<=12 else 'Priority_Birds_002.glb')
 report={'id':aid,'name':name,'kind':kind,'life_stage':'juvenile' if kind in JUV else 'adult','original_runtime_path':str(old),'original_runtime_sha256':sha(old),'source':str(src),'source_sha256':sha(src),'runtime':str(glb),'runtime_sha256':sha(glb),'lods':{k:len(o.data.polygons) for k,o in meshes.items()},'bones':[b.name for b in rig.data.bones],'clips':clips,'scope':'Original authored species morphology, packed plumage atlas, articulated 3 skinned mobile LODs. In-place animation, no physical-device benchmark.'}
 (d/'authoring.json').write_text(json.dumps(report,indent=2));print('REFINED_BIRD_COMPLETE',aid,report['lods'],len(clips),flush=True)
if __name__=='__main__':
 import sys
 args=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else []
 for i in [int(a) for a in args] if args else range(1,23):build_one(i)
