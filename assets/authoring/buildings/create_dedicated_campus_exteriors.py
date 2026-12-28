"""15 original compact campus visual replacements; exact inherited gameplay dimensions.
All geometry is nonfunctional exterior-only fictional strategy-game art.
Blender 4.3+: blender -b -t 2 -P this.py -- /absolute/repo/root
"""
import bpy,math,json,sys,random,hashlib
from pathlib import Path
from mathutils import Vector,Euler
from math import sin,cos,pi,sqrt
ROOT=Path(sys.argv[sys.argv.index('--')+1])
ROWS=json.loads((ROOT/'docs/assets/dedicated_campus_exteriors_dimensions.json').read_text())['records']
PACK='Dedicated_Campuses_001.glb';SOURCE='Dedicated_Campuses_001.blend'
ROLE={'near':'R0','complete':'R1','far':'R2','construction':'frame','damaged':'damaged'}
P={
 'lightstone':(.58,.51,.39),'stone':(.42,.40,.35),'darkstone':(.20,.23,.23),'mortar':(.30,.28,.24),
 'plaster':(.74,.70,.58),'sandstone':(.66,.48,.29),'wood':(.32,.20,.105),'lightwood':(.46,.34,.20),'darkwood':(.17,.125,.075),
 'slate':(.16,.22,.26),'blueslate':(.19,.275,.36),'terracotta':(.52,.24,.13),'roofgreen':(.18,.31,.22),'roofred':(.34,.14,.11),'thatch':(.39,.31,.17),
 'bronze':(.51,.32,.16),'patina':(.24,.40,.34),'steel':(.29,.35,.37),'gold':(.62,.45,.20),
 'glass':(.18,.40,.45),'windowdark':(.09,.13,.14),'amber':(.51,.35,.16),'teal':(.15,.39,.36),'violet':(.25,.22,.42),
 'leaf':(.19,.33,.14),'leaflight':(.32,.43,.18),'soil':(.21,.16,.10),'water':(.12,.35,.42),'brick':(.48,.29,.19),
 'linen':(.73,.66,.46),'rubble':(.30,.28,.24),'emblemblue':(.17,.34,.53),
}
SURF={'stone':0,'brick':1,'plaster':2,'wood':3,'slate':4,'tile':5,'metal':6,'glass':7,'leaf':8,'water':9,'soil':10,'linen':11,'smooth':12,'thatch':13,'carved':14,'gravel':15}
def c(name,fac=1.):
 a=P[name] if isinstance(name,str) else name
 return tuple(max(.008,min(.95,x*fac)) for x in a[:3])+(1.,)
def shade(a,fac):return tuple(max(.005,min(.99,x*fac)) for x in a[:3])+(1.,)
def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
# One PBR atlas (512x512, 4×4 tile regions) shared by every role and exterior.
def atlas(name,normal=False):
 s=512;t=s//4;im=bpy.data.images.new(name,width=s,height=s,alpha=False)
 if normal:im.colorspace_settings.name='Non-Color'
 rng=random.Random(92677);pixels=[]
 def wave(u,v,k):
  # height field, amplitude relative and stylized at physical scale. Entirely original.
  if k in (0,1,14):
   row=int(v//(16 if k==1 else 21));xx=(u+(row%2)*(18 if k==1 else 24))%(36 if k==1 else 48);yy=v%(16 if k==1 else 21)
   joint=min(xx,36-xx if k==1 else 48-xx,yy,16-yy if k==1 else 21-yy)
   return .32*min(1,max(0,joint/2.2))+.025*sin(u*.41+v*.77)+.022*cos(v*.53-u*.14)
  if k==2:return .036*sin(u*.83)*cos(v*.66)+.022*sin(u*.37+v*.52)
  if k==3:return .10*sin(u*.19+sin(v*.15)*.82)+.018*sin(u*2.34+v*.08)+.018*cos(v*.34)
  if k in (4,5):return .20*min(1,min(v%18,18-v%18)/2.5)+.037*sin(u*.2+v*.14)
  if k==6:return .015*sin(u*2.1)+.012*cos(v*.13)
  if k==7:return .008*sin(u*.19+v*.18)
  if k==8:return .04*sin(u*.6+v*.4)+.03*cos(v*.9-u*.3)
  if k==9:return .028*sin(u*.13+v*.22)+.026*cos(v*.25-u*.17)
  if k in (10,15):return .05*sin(u*1.1+v*1.6)+.04*cos(v*1.2-u*.85)
  if k==11:return .05*sin(u*2.1)*sin(v*2.1)
  if k==13:return .10*sin(u*.91+sin(v*.17))+.07*cos(u*1.72+v*.1)
  return .018*sin(u*.4+v*.8)
 for y in range(s):
  for x in range(s):
   k=(x//t)+4*(y//t);u=x%t;v=y%t;hh=wave(u,v,k)
   if normal:
    sx=(wave(u+1,v,k)-wave(u-1,v,k))*.85;sy=(wave(u,v+1,k)-wave(u,v-1,k))*.85
    n=Vector((-sx,-sy,1.)).normalized();pixels.extend((.5+.5*n.x,.5+.5*n.y,.5+.5*n.z,1))
   else:
    factor=max(.55,min(1.,.84+hh*.26+.045*(rng.random()-.5)))
    if k==7:factor=.93+.022*cos(u*.035+v*.02)
    if k==6:factor=.87+.025*sin(u*.83)+.014*rng.random()
    pixels.extend((factor,factor,factor,1))
 im.pixels.foreach_set(pixels);im.update();im.pack();assert im.packed_file
 return im
def make_material():
 mat=bpy.data.materials.new('CampusExterior_PBR');mat.use_nodes=True;ns=mat.node_tree.nodes;ls=mat.node_tree.links
 p=ns.get('Principled BSDF');p.inputs['Roughness'].default_value=.76
 vertex=ns.new('ShaderNodeVertexColor');vertex.layer_name='CampusPalette'
 texture=ns.new('ShaderNodeTexImage');texture.image=atlas('CampusOriginalAlbedo')
 mul=ns.new('ShaderNodeMixRGB');mul.blend_type='MULTIPLY';mul.inputs[0].default_value=1.;ls.new(texture.outputs['Color'],mul.inputs[1]);ls.new(vertex.outputs['Color'],mul.inputs[2]);ls.new(mul.outputs[0],p.inputs['Base Color'])
 normal=ns.new('ShaderNodeTexImage');normal.image=atlas('CampusOriginalNormal',True);nm=ns.new('ShaderNodeNormalMap');nm.inputs['Strength'].default_value=.34;ls.new(normal.outputs['Color'],nm.inputs['Color']);ls.new(nm.outputs[0],p.inputs['Normal'])
 return mat

class Mesh:
 def __init__(self,lod=0,damaged=False):
  self.v=[];self.f=[];self.col=[];self.uv=[];self.detail=lod;self.damaged=damaged
 def face(self,pts,col,surf='stone',coords=None,smooth=False):
  # Per-face vertices and UVs preserve flat architectural edges and independent tile mapping.
  k=SURF[surf];ox=(k%4)*.25+.009;oy=(k//4)*.25+.009;sz=.232
  if coords is None:
   if len(pts)==4:coords=[(0,0),(1,0),(1,1),(0,1)]
   else:coords=[(.5+.45*cos(2*pi*j/len(pts)),.5+.45*sin(2*pi*j/len(pts))) for j in range(len(pts))]
  a=[]
  for j,p in enumerate(pts):
   a.append(len(self.v));self.v.append(tuple(p));self.col.append(tuple(col));self.uv.append((ox+coords[j][0]*sz,oy+coords[j][1]*sz))
  self.f.append((tuple(a),smooth))
 def polygon(self,poly,z0,z1,col,surf='stone',top=None):
  # polygon CCW in ground plane
  a=[(x,y,z0) for x,y in poly];b=[(x,y,z1) for x,y in poly]
  self.face(a[::-1],shade(col,.78),surf);self.face(b,top or shade(col,1.05),surf)
  for i in range(len(a)):
   j=(i+1)%len(a);self.face([a[i],a[j],b[j],b[i]],shade(col,.92+.04*(i%3)),surf)
 def box(self,x,y,z,w,d,h,col,surf='stone',yaw=0):
  if min(w,d,h)<=.0005:return
  poly=[]
  for xx,yy in ((-w/2,-d/2),(w/2,-d/2),(w/2,d/2),(-w/2,d/2)):
   poly.append((x+cos(yaw)*xx-sin(yaw)*yy,y+sin(yaw)*xx+cos(yaw)*yy))
  self.polygon(poly,z,z+h,col,surf)
 def cylinder(self,x,y,z,h,r,col,surf='stone',n=14,r_top=None):
  rt=r if r_top is None else r_top
  a=[(x+r*cos(2*pi*j/n),y+r*sin(2*pi*j/n),z) for j in range(n)]
  b=[(x+rt*cos(2*pi*j/n),y+rt*sin(2*pi*j/n),z+h) for j in range(n)]
  self.face(a[::-1],shade(col,.79),surf);self.face(b,shade(col,1.03),surf)
  for i in range(n):
   j=(i+1)%n;self.face([a[i],a[j],b[j],b[i]],shade(col,.91+.045*(i%3)),surf,smooth=n>=12)
 def roof_dome(self,x,y,z,r,h,col,surf='metal',n=18,rings=6,cone=False):
  rows=[]
  for j in range(rings+1):
   f=j/rings
   rad=r*(1-f*.97) if cone else r*max(.025,cos(f*pi/2))
   zz=z+h*(f if cone else sin(f*pi/2))
   rows.append([(x+rad*cos(2*pi*k/n),y+rad*sin(2*pi*k/n),zz) for k in range(n)])
  self.face(rows[0][::-1],shade(col,.8),surf);self.face(rows[-1],shade(col,1.08),surf)
  for j,(a,b) in enumerate(zip(rows,rows[1:])):
   for i in range(n):
    k=(i+1)%n;self.face([a[i],a[k],b[k],b[i]],shade(col,.96+.035*((i+j)%4)),surf,smooth=n>=12)
 def frustum(self,x,y,z,w,d,h,tw,td,col,surf='slate'):
  a=[(x-w/2,y-d/2,z),(x+w/2,y-d/2,z),(x+w/2,y+d/2,z),(x-w/2,y+d/2,z)]
  b=[(x-tw/2,y-td/2,z+h),(x+tw/2,y-td/2,z+h),(x+tw/2,y+td/2,z+h),(x-tw/2,y+td/2,z+h)]
  self.face(a[::-1],shade(col,.8),surf);self.face(b,shade(col,1.07),surf)
  for k in range(4):
   i=(k+1)%4;self.face([a[k],a[i],b[i],b[k]],shade(col,.91+.035*k),surf)
 def beam(self,a,b,r,col,surf='wood',n=6,r2=None):
  a=Vector(a);b=Vector(b);ax=(b-a).normalized()
  u=Vector((0,0,1));u=u-ax*u.dot(ax)
  if u.length<.1:u=Vector((1,0,0))-ax*ax.x
  u.normalize();v=ax.cross(u);rr=r if r2 is None else r2
  p=[a+r*(cos(2*pi*i/n)*u+sin(2*pi*i/n)*v) for i in range(n)]
  q=[b+rr*(cos(2*pi*i/n)*u+sin(2*pi*i/n)*v) for i in range(n)]
  self.face(p[::-1],shade(col,.8),surf);self.face(q,shade(col,1.06),surf)
  for i in range(n):
   j=(i+1)%n;self.face([p[i],p[j],q[j],q[i]],shade(col,.91+.04*(i%3)),surf)
 def ring(self,x,y,z,r,w,col,surf='metal',n=18,minor_segments=5,rot=(0,0,0)):
  # purely decorative ring, not a functional mechanism
  R=Euler(rot).to_matrix();cen=Vector((x,y,z));rows=[]
  for i in range(n):
   a=2*pi*i/n;row=[]
   for j in range(minor_segments):
    b=2*pi*j/minor_segments;p=Vector(((r+w*cos(b))*cos(a),(r+w*cos(b))*sin(a),w*sin(b)));row.append(cen+R@p)
   rows.append(row)
  for i in range(n):
   a=rows[i];b=rows[(i+1)%n]
   for j in range(minor_segments):
    k=(j+1)%minor_segments;self.face([a[j],b[j],b[k],a[k]],shade(col,.93+.045*(j%3)),surf,smooth=True)
 def roof_gable(self,x,y,z,w,d,h,col,surf='slate',turn=False,tiles=True,gable=None):
  # ridge runs lengthwise on y; turn swaps axes.
  def p(xx,yy,zz):
   return (x+yy,y+xx,zz) if turn else (x+xx,y+yy,zz)
  a=p(-w/2,-d/2,z);b=p(w/2,-d/2,z);cc=p(w/2,d/2,z);dd=p(-w/2,d/2,z);e=p(0,-d/2,z+h);f=p(0,d/2,z+h)
  # ensure winding if mirrored
  polys=[([a,dd,cc,b],shade(col,.8)),([a,b,e],gable or shade(col,.9)),([dd,f,cc],gable or shade(col,.92)),([a,e,f,dd],shade(col,1.04)),([b,cc,f,e],shade(col,.94))]
  for pts,co in polys:self.face(pts[::-1] if turn else pts,co,surf)
  self.beam(e,f,max(.015,w*.016),shade(col,.87),surf,6)
  if self.detail==0 and tiles:
   # individual staggered roof courses with real geometry and subtle weathered colors
   nx=max(4,min(9,round(w*1.8)));ny=max(4,min(14,round(d*2.2)))
   for side in (-1,1):
    for ix in range(nx):
     lo=(ix+.025)/nx;hi=(ix+.965)/nx
     for iy in range(ny):
      y0=-d/2+(iy+.024+(ix%2)*.06)*d/ny;y1=min(d/2,-d/2+(iy+.94+(ix%2)*.06)*d/ny)
      if y1<=y0:continue
      x0=side*w/2*lo;x1=side*w/2*hi
      z0=z+h*(1-lo)+.014;z1=z+h*(1-hi)+.014
      pts=[p(x0,y0,z0),p(x1,y0,z1),p(x1,y1,z1),p(x0,y1,z0)]
      if (side<0) ^ turn:pts.reverse()
      self.face(pts,shade(col,.87+.12*((ix*17+iy*13)%7)/6),surf)
 def panel(self,side,edge,offset,z,w,h,col,surf='wood',shape='rect',depth=.025):
  # Vertical façade panel, opaque. Edge is the exterior wall coordinate.
  if shape=='arch':
   r=w/2;spring=h-min(r,h*.44);poly=[(-w/2,0),(w/2,0),(w/2,spring)]
   poly.extend((r*cos(j*pi/8),spring+r*sin(j*pi/8)) for j in range(1,8))
   poly.append((-w/2,spring))
  else:poly=[(-w/2,0),(w/2,0),(w/2,h),(-w/2,h)]
  # points ordered on façade: right x, up z, normal out front.
  def point(u,v,outer):
   e=edge+outer*depth
   if side=='front':return (offset+u,-e,z+v)
   if side=='back':return (-offset-u,e,z+v)
   if side=='left':return (-e,-offset-u,z+v)
   return (e,offset+u,z+v)
  a=[point(u,v,0) for u,v in poly];b=[point(u,v,1) for u,v in poly]
  self.face(a[::-1],shade(col,.78),surf);self.face(b,col,surf)
  for j in range(len(a)):
   k=(j+1)%len(a);self.face([a[j],a[k],b[k],b[j]],shade(col,.86),surf)
 def window(self,side,edge,off,z,w,h,trim='lightstone',glass='glass',arch=False):
  geom='arch' if arch else 'rect'
  self.panel(side,edge,off,z,w,h,c(trim,.83),'stone' if trim not in ('wood','darkwood','lightwood') else 'wood',geom,.024)
  inset=max(.018,min(w,h)*.12)
  self.panel(side,edge+.024,off,z+inset,w-2*inset,h-2*inset,c(glass),'glass',geom,.010)
  if self.detail<=1:
   self.panel(side,edge+.035,off,z+inset,w*.055,h*.72,c(trim,.78),'wood','rect',.010)
   if self.detail==0:self.panel(side,edge+.036,off,z+h*.49,w*.79,h*.035,c(trim,.80),'wood','rect',.011)
  if self.detail==0:self.panel(side,edge+.02,off,z-.028,w*1.13,.037,c(trim,1.06),'stone','rect',.055)
 def door(self,side,edge,off,z,w,h,trim='lightstone',wood='darkwood',arch=False):
  geom='arch' if arch else 'rect';self.panel(side,edge,off,z,w*1.12,h*1.04,c(trim),'stone',geom,.037)
  self.panel(side,edge+.039,off,z+.025,w*.92,h*.92,c(wood),'wood',geom,.012)
  if self.detail<=1:
   for q in (-.25,.25):self.panel(side,edge+.052,off+w*q,z+.03,w*.024,h*.82,c(wood,.65),'wood','rect',.013)
   self.panel(side,edge+.053,off+w*.20,z+h*.46,w*.055,h*.045,c('bronze'),'metal','rect',.028)
  if self.detail==0:self.panel(side,edge+.05,off,z+h*.16,w*.80,h*.042,c(wood,.79),'wood','rect',.01)
 def courses(self,x,y,z,w,d,h,col,surf='stone'):
  if self.detail!=0:return
  # scattered face stones, seam courses, contrasting quoins; exterior relief only
  levels=max(3,min(8,int(h/.22)))
  for j in range(1,levels):
   zz=z+j*h/levels
   self.box(x,y-d/2-.006,zz,w*.99,.018,.012,shade(col,.70),surf)
   self.box(x+w/2+.006,y,zz,.018,d*.99,.012,shade(col,.73),surf)
   self.box(x,y+d/2+.006,zz,w*.99,.018,.012,shade(col,.73),surf)
   self.box(x-w/2-.006,y,zz,.018,d*.99,.012,shade(col,.73),surf)
  for j in range(levels):
   zz=z+j*h/levels+.04
   for sign in (-1,1):
    ox=x+sign*(w/2-.09);self.box(ox,y-d/2-.012,zz,.13 if j%2 else .18,.028,h/levels*.64,shade(col,.95+.07*(j%3)),surf)
 def planter(self,x,y,z,w,d,h,leaf=True):
  self.box(x,y,z,w,d,h,c('lightstone',.85),'stone')
  self.box(x,y,z+h,w*.87,d*.87,.018,c('soil'),'soil')
  if leaf and self.detail<=1:
   n=max(3,min(10,int(w*7))) if self.detail==0 else 3
   for i in range(n):
    t=i*2.399;xx=x+.34*w*sin(t);yy=y+.32*d*cos(t);r=min(w,d)*(.17+.03*(i%3));zz=z+h+.018
    a=Vector((xx,yy,zz));b=a+Vector((r*cos(t),r*sin(t),r*.7));q=a+Vector((r*.21*cos(t+pi/2),r*.21*sin(t+pi/2),r*.2));q2=a-Vector((r*.21*cos(t+pi/2),r*.21*sin(t+pi/2),-r*.2))
    self.face([a,q,b,q2],c('leaflight' if i%3==0 else 'leaf',.86+.08*(i%3)),'leaf')
 def gem(self,x,y,z,r,h,col):
  n=8 if self.detail==0 else 6
  low=[(x+r*.65*cos(i*2*pi/n),y+r*.65*sin(i*2*pi/n),z) for i in range(n)]
  high=[(x+r*cos(i*2*pi/n),y+r*sin(i*2*pi/n),z+h*.42) for i in range(n)]
  top=(x,y,z+h);self.face(low[::-1],shade(col,.77),'glass')
  for i in range(n):
   j=(i+1)%n;self.face([low[i],low[j],high[j],high[i]],shade(col,.82+.055*(i%4)),'glass');self.face([high[i],high[j],top],shade(col,.89+.055*(i%4)),'glass')
 def finalize(self,name,mat):
  # explicit triangle mesh for normal maps and exact Godot imported triangle budgets.
  me=bpy.data.meshes.new(name);me.from_pydata(self.v,[],[x[0] for x in self.f])
  assert not me.validate(verbose=True),name;me.update();me.materials.append(mat)
  colors=me.color_attributes.new(name='CampusPalette',type='BYTE_COLOR',domain='POINT')
  for i,co in enumerate(self.col):colors.data[i].color=co
  me.color_attributes.active_color=colors;uv=me.uv_layers.new(name='CampusAtlas')
  for i,l in enumerate(me.loops):uv.data[i].uv=self.uv[l.vertex_index]
  for i,p in enumerate(me.polygons):p.use_smooth=self.f[i][1]
  ob=bpy.data.objects.new(name,me);bpy.context.collection.objects.link(ob)
  bpy.ops.object.select_all(action='DESELECT');ob.select_set(True);bpy.context.view_layer.objects.active=ob
  md=ob.modifiers.new('Export triangulation','TRIANGULATE');bpy.ops.object.modifier_apply(modifier=md.name)
  assert not ob.data.validate(verbose=True);ob.data.calc_loop_triangles();return ob,len(ob.data.loop_triangles)
class Campus:
 def __init__(self,row,lod,damaged=False):
  self.row=row;self.w=float(row['width_m']);self.d=float(row['depth_m']);self.s=min(self.w,self.d);self.m=Mesh(lod,damaged);self.lod=lod;self.damaged=damaged
  self.stone='lightstone';self.roof='blueslate';self.trim='stone'
 def C(self,color,fac=1):return c(color,fac*(.78 if self.damaged else 1))
 def plinth(self,color='stone',shape='rect',scale=.93):
  m=self.m;w=self.w*scale;d=self.d*scale;h=max(.09,self.s*.045)
  if shape=='round':
   m.cylinder(0,0,0,h,min(w,d)*.49,self.C(color),n=16 if self.lod==0 else 10)
   m.cylinder(0,0,h,h*.43,min(w,d)*.45,self.C(color,1.08),n=16 if self.lod==0 else 10)
  else:
   m.box(0,0,0,w,d,h,self.C(color),'stone')
   m.box(0,0,h,w*.96,d*.96,h*.42,self.C(color,1.09),'stone')
  return h*1.42
 def steps(self,edge,width,z,col='lightstone',offset=0):
  # compact exterior step approach within original site footprint.
  if self.lod>=2:return
  d=min(self.d*.07,.26);h=max(.035,z/2)
  # Slightly raised threshold over the pad; never coplanar with its top.
  self.m.box(offset,-edge-d*.58,max(0,z*.68),width,d*1.08,max(.028,z*.21),self.C(col),'stone')
  self.m.box(offset,-edge-d*.32,z+.004,width*.94,d*.66,max(.028,z*.13),self.C(col,1.04),'stone')
 def shell(self,z,w,d,h,wall='lightstone',surf='stone',x=0,y=0,trim=True,courses=True):
  m=self.m;co=self.C(wall)
  m.box(x,y,z,w,d,h,co,surf)
  if trim and self.lod<=1:
   m.box(x,y,z,w*1.025,d*1.025,max(.045,self.s*.022),self.C(wall,.85),surf)
   m.box(x,y,z+h-max(.055,self.s*.025),w*1.035,d*1.035,max(.055,self.s*.025),self.C(wall,1.10),surf)
  if courses:m.courses(x,y,z,w,d,h,co,surf)
 def gable(self,x,y,z,w,d,h,roof='slate',surf='slate',turn=False,wall='lightstone'):
  m=self.m
  m.roof_gable(x,y,z,d if turn else w,w if turn else d,h,self.C(roof),surf,turn,True,self.C(wall,.93))
  if self.lod<=1:
   # overhang fascia and a small weathered ridge finish
   if turn:
    for sign in (-1,1):m.box(x,y+sign*d*.5,z-.026,w,.035,.052,self.C(roof,.8),surf)
   else:
    for sign in (-1,1):m.box(x+sign*w*.5,y,z-.026,.035,d,.052,self.C(roof,.8),surf)
 def facade(self,w,d,z,h,wall='stone',trim='lightstone',glass='glass',arch=False,upper=False):
  m=self.m
  if self.lod>=2:return
  dw=max(.28,w*.24);dh=h*.70
  m.door('front',d/2,0,z,dw,dh,trim,'darkwood',arch)
  for sign in (-1,1):
   off=sign*w*.315
   m.window('front',d/2,off,z+h*.31,w*.17,h*.37,trim,glass,arch)
   m.window('left',w/2,sign*d*.23,z+h*.31,d*.23,h*.37,trim,glass,arch)
   m.window('right',w/2,sign*d*.23,z+h*.31,d*.23,h*.37,trim,glass,arch)
  m.window('back',d/2,0,z+h*.32,w*.30,h*.38,trim,glass,arch)
 def post(self,x,y,z,h,r=.07,style='stone'):
  m=self.m
  if style=='wood':
   m.box(x,y,z,r*2,r*2,h,self.C('darkwood'),'wood')
   if self.lod==0:m.box(x,y,z+h*.9,r*2.25,r*2.25,h*.10,self.C('lightwood'),'wood')
  else:
   m.cylinder(x,y,z,h,r,self.C('lightstone'),'stone',8 if self.lod<=1 else 6)
   if self.lod<=1:
    m.cylinder(x,y,z,r*.9,r*1.22,self.C('stone'),'stone',8)
    m.cylinder(x,y,z+h-r*.8,r*.8,r*1.20,self.C('lightstone',1.12),'stone',8)
 def pediment(self,x,y,z,w,d,h,color='lightstone'):
  self.m.roof_gable(x,y,z,w,d,h,self.C(color),'stone',False,False,self.C(color))
 def plaque(self,side,edge,offset,z,w,h,color='bronze'):
  self.m.panel(side,edge,offset,z,w,h,self.C(color),'metal','rect',.025)
 def chimney(self,x,y,z,w,h,style='brick'):
  m=self.m;m.box(x,y,z,w,w,h,self.C(style),'brick' if style=='brick' else 'stone')
  m.box(x,y,z+h-w*.12,w*1.22,w*1.22,w*.18,self.C(style,.86),'stone')
  if self.lod==0:
   for j in range(1,4):m.box(x,y-w/2-.005,z+j*h/4,w*.94,.015,.012,self.C(style,.68),'brick')
 def arcane_university(self):
  m=self.m;w=self.w;d=self.d;s=self.s;z=self.plinth('lightstone')
  bw=w*.74;bd=d*.72;h=s*.58
  self.shell(z,bw,bd,h,'lightstone','stone')
  self.facade(bw,bd,z,h,'lightstone','stone','glass',True)
  # imposing but footprint-scale central hall, steep blue slate roof with crossed front pediment
  self.gable(0,0,z+h,bw*1.12,bd*1.12,s*.27,'blueslate','slate',False,'lightstone')
  tx=-bw*.32;ty=bd*.29;tr=s*.103;th=s*.73
  m.cylinder(tx,ty,z,th,tr,self.C('stone'),'stone',14 if self.lod==0 else 8)
  m.cylinder(tx,ty,z+th-.06,.10,tr*1.10,self.C('lightstone'),'stone',14 if self.lod==0 else 8)
  m.roof_dome(tx,ty,z+th,tr*1.12,s*.23,self.C('blueslate'),'slate',12 if self.lod<=1 else 6,3 if self.lod<=1 else 1,True)
  if self.lod<=1:
   for x in (-bw*.42,bw*.42):self.post(x,-bd*.44,z,h*.63,s*.027,'stone')
   self.steps(bd/2,bw*.38,z)
   for x in (-bw*.25,0,bw*.25):m.window('front',bd/2,x,z+h*.74,bw*.13,h*.19,'stone','violet',True)
   m.gem(tx,ty,z+th+s*.22,tr*.19,s*.085,self.C('violet'))
 def observatory(self):
  m=self.m;s=self.s;z=self.plinth('darkstone','round',.94);r=s*.365;h=s*.77;n=20 if self.lod==0 else 12 if self.lod==1 else 8
  m.cylinder(0,0,z,h,r,self.C('lightstone'),'stone',n)
  m.cylinder(0,0,z+h*.13,s*.055,r*1.055,self.C('darkstone'),'stone',n)
  m.cylinder(0,0,z+h-s*.045,s*.055,r*1.055,self.C('patina'),'metal',n)
  m.roof_dome(0,0,z+h,r*1.06,s*.38,self.C('patina'),'metal',n,7 if self.lod==0 else 4 if self.lod==1 else 2)
  if self.lod<=1:
   m.door('front',r*.98,0,z,s*.27,h*.64,'stone','wood',True)
   for sign in (-1,1):m.window('front',r*.91,sign*r*.44,z+h*.51,s*.13,h*.24,'bronze','glass',True)
   self.steps(r,s*.44,z,'stone')
  if self.lod==0:
   for j in range(8):
    a=j*pi/4;m.beam((r*.84*cos(a),r*.84*sin(a),z+h*.15),(r*.86*cos(a),r*.86*sin(a),z+h*.86),s*.022,self.C('stone'),'stone',5)
  # decorative astronomical ring and small crystal, no functional mechanism.
  if self.lod<=1:
   m.ring(0,0,z+h+s*.38,s*.25,s*.025,self.C('bronze'),'metal',16 if self.lod==0 else 10,5,(pi/2.6,.25,0))
   m.gem(0,0,z+h+s*.32,s*.07,s*.19,self.C('violet'))
  else:m.cylinder(0,0,z+h+s*.38,s*.08,s*.08,self.C('bronze'),'metal',6)
 def infirmary(self):
  m=self.m;w=self.w;d=self.d;s=self.s;z=self.plinth('lightstone')
  bw=w*.74;bd=d*.63;h=s*.56
  self.shell(z,bw,bd,h,'plaster','plaster')
  self.facade(bw,bd,z,h,'plaster','lightstone','teal',False)
  self.gable(0,0,z+h,bw*1.12,bd*1.15,s*.26,'roofgreen','tile',True,'plaster')
  if self.lod<=1:
   # entrance canopy, external planters and low seating ledge, no interior.
   pw=bw*.45;py=-bd*.57
   m.frustum(0,py,z+h*.73,pw,bd*.27,s*.11,pw*.82,bd*.19,self.C('roofgreen'),'tile')
   for sign in (-1,1):self.post(sign*pw*.43,py-bd*.09,z,h*.75,s*.026,'wood')
   self.steps(bd/2,pw*.92,z,'lightstone')
   m.planter(-w*.29,-d*.39,z*.45,w*.15,d*.12,s*.07)
   m.planter(w*.29,-d*.39,z*.45,w*.15,d*.12,s*.07)
   self.plaque('front',bd/2,0,z+h*.80,bw*.25,h*.09,'teal')
  if self.lod==0:self.chimney(bw*.32,bd*.20,z+h*.96,s*.13,s*.33,'lightstone')
 def conservatory(self):
  m=self.m;w=self.w;d=self.d;s=self.s;z=self.plinth('lightstone',scale=.95)
  bw=w*.72;bd=d*.73;h=s*.53;co=self.C('glass',.97)
  # solid tinted glazing shell, opaque so no hidden interior rendering
  self.shell(z,bw,bd,h,'glass','glass',courses=False)
  self.gable(0,0,z+h,bw*1.07,bd*1.07,s*.34,'teal','glass',False,'glass')
  if self.lod<=1:
   n=5 if self.lod==0 else 3
   for side in (-1,1):
    for j in range(n):
     yy=-bd*.49+j*bd/(n-1)
     m.box(side*bw*.505,yy,z,s*.027,s*.027,h,self.C('patina'),'metal')
     m.beam((side*bw*.53,yy,z+h),(0,yy,z+h+s*.34),s*.012,self.C('patina'),'metal',5)
    m.box(side*bw*.505,0,z+h*.52,s*.025,bd,s*.025,self.C('patina'),'metal')
   for j in range(5 if self.lod==0 else 3):
    xx=-bw*.48+j*bw*.96/(4 if self.lod==0 else 2)
    m.box(xx,-bd*.505,z,s*.025,s*.025,h,self.C('patina'),'metal')
    m.box(xx,bd*.505,z,s*.025,s*.025,h,self.C('patina'),'metal')
   m.door('front',bd/2,0,z,bw*.30,h*.72,'patina','darkwood')
   self.steps(bd/2,bw*.34,z)
   for sign in (-1,1):m.planter(sign*w*.43,0,z*.45,w*.10,d*.67,s*.07)
   if self.lod==0:
    for yy in (-bd*.25,bd*.25):m.box(0,yy,z+h+s*.32,bw*.25,bd*.15,s*.025,self.C('patina'),'metal')
 def tidal_sanctum(self):
  m=self.m;s=self.s;z=self.plinth('lightstone','round',.96);r=s*.31;h=s*.48;n=18 if self.lod==0 else 12 if self.lod==1 else 8
  # circular closed shrine plus shallow exterior ornamental water basin on the same foundation.
  m.cylinder(0,0,z,h,r,self.C('lightstone'),'stone',n)
  m.cylinder(0,0,z+h-s*.055,s*.065,r*1.07,self.C('teal'),'tile',n)
  m.roof_dome(0,0,z+h,r*1.12,s*.30,self.C('teal'),'tile',n,6 if self.lod==0 else 3 if self.lod==1 else 1)
  if self.lod<=1:
   m.door('front',r*.99,0,z,s*.26,h*.76,'lightstone','darkwood',True)
   for side in (-1,1):
    a=pi*.38
    self.post(side*r*cos(a),-r*sin(a),z,h*.86,s*.035,'stone')
   self.steps(r,s*.40,z)
   # exterior blue stone water-shaped decorative crescents, no fluid/functional simulation claim
   for x in (-s*.28,s*.28):
    m.cylinder(x,-s*.31,z*.40,s*.055,s*.13,self.C('stone'),'stone',12 if self.lod==0 else 8)
    m.cylinder(x,-s*.31,z*.40+s*.055,s*.012,s*.102,self.C('water'),'water',12 if self.lod==0 else 8)
   m.gem(0,0,z+h+s*.30,s*.045,s*.13,self.C('glass'))
 def runic_forge(self):
  m=self.m;w=self.w;d=self.d;s=self.s;z=self.plinth('darkstone')
  bw=w*.77;bd=d*.72;h=s*.56
  self.shell(z,bw,bd,h,'darkstone','brick')
  self.facade(bw,bd,z,h,'darkstone','stone','amber',True)
  self.gable(0,0,z+h,bw*1.08,bd*1.10,s*.29,'roofred','tile',False,'darkstone')
  self.chimney(bw*.29,bd*.26,z+h*.82,s*.19,s*.67,'brick')
  if self.lod<=1:
   self.steps(bd/2,bw*.36,z,'stone')
   self.plaque('front',bd/2,0,z+h*.83,bw*.28,h*.10,'bronze')
   m.planter(-bw*.43,-d*.39,z*.3,w*.13,d*.14,s*.085,False)
   # exterior timber stack as appearance only; no work process or weapon.
   if self.lod==0:
    for i in range(4):m.box(bw*.43,-d*.39+(i%2)*d*.065,z*.45+(i//2)*s*.055,w*.14,d*.05,s*.05,self.C('wood',.8+.06*i),'wood')
 def ward_bastion(self):
  m=self.m;w=self.w;d=self.d;s=self.s;z=self.plinth('darkstone')
  bw=w*.76;bd=d*.68;h=s*.68
  self.shell(z,bw,bd,h,'stone','stone')
  m.frustum(0,0,z+h,bw*1.05,bd*1.05,s*.20,bw*.79,bd*.79,self.C('darkstone'),'stone')
  # sculpted parapet and architectural corner piers: symbolic protection station, no weapon mounts.
  if self.lod<=1:
   for x in (-bw*.43,bw*.43):
    for y in (-bd*.43,bd*.43):m.box(x,y,z,bw*.16,bd*.17,h*1.13,self.C('lightstone'),'stone')
   for x in [-bw*.38,0,bw*.38]:
    m.box(x,0,z+h+s*.19,bw*.14,bd*.79,s*.09,self.C('stone'),'stone')
   m.door('front',bd/2,0,z,bw*.37,h*.64,'lightstone','darkwood',True)
   self.steps(bd/2,bw*.44,z,'stone')
   self.plaque('front',bd/2,0,z+h*.81,bw*.32,h*.10,'emblemblue')
   m.gem(0,0,z+h+s*.27,s*.065,s*.15,self.C('emblemblue'))
 def spirit_sanctuary(self):
  m=self.m;w=self.w;d=self.d;s=self.s;z=self.plinth('lightstone')
  bw=w*.73;bd=d*.65;h=s*.62
  self.shell(z,bw,bd,h,'wood','wood',courses=False)
  # closed timber shrine with stepped roof eaves and ornamental ridge.
  m.frustum(0,0,z+h,bw*1.17,bd*1.22,s*.20,bw*.48,bd*.72,self.C('roofgreen'),'tile')
  m.frustum(0,0,z+h+s*.16,bw*.82,bd*.87,s*.19,bw*.10,bd*.35,self.C('roofgreen',1.08),'tile')
  if self.lod<=1:
   m.door('front',bd/2,0,z,bw*.40,h*.77,'lightwood','darkwood',True)
   for sign in (-1,1):
    self.post(sign*bw*.42,-bd*.51,z,h*.92,s*.033,'wood')
    m.window('front',bd/2,sign*bw*.34,z+h*.35,bw*.17,h*.31,'lightwood','amber',False)
   self.steps(bd/2,bw*.45,z)
   for x in (-w*.34,w*.34):
    m.cylinder(x,-d*.39,z*.42,s*.29,s*.075,self.C('lightstone'),'stone',8)
    m.frustum(x,-d*.39,z*.42+s*.29,s*.18,s*.18,s*.10,s*.07,s*.07,self.C('roofgreen'),'tile')
   m.gem(0,0,z+h+s*.35,s*.045,s*.11,self.C('teal'))
 def dispensary(self):
  m=self.m;w=self.w;d=self.d;s=self.s;z=self.plinth('lightstone')
  bw=w*.75;bd=d*.68;h=s*.59
  self.shell(z,bw,bd,h,'plaster','plaster')
  self.gable(0,0,z+h,bw*1.10,bd*1.14,s*.35,'terracotta','tile',False,'plaster')
  # bay window and timber-framed exterior recognizable as a compact apothecary.
  if self.lod<=1:
   m.door('front',bd/2,-bw*.26,z,bw*.25,h*.72,'darkwood','wood',True)
   m.box(bw*.19,-bd*.51,z+h*.22,bw*.42,s*.13,h*.41,self.C('lightwood'),'wood')
   m.window('front',bd*.51+s*.065,bw*.19,z+h*.25,bw*.37,h*.35,'darkwood','teal',False)
   for side in ('left','right'):
    for off in (-bd*.23,bd*.23):m.window(side,bw*.50,off,z+h*.27,bd*.26,h*.40,'darkwood','glass',False)
   self.steps(bd/2,bw*.30,z,'lightstone',-bw*.26)
   self.plaque('front',bd/2,0,z+h*.80,bw*.50,h*.09,'bronze')
   for x in (-bw*.47,bw*.47):m.box(x,-bd*.50,z,bw*.055,.055,h,self.C('darkwood'),'wood')
   if self.lod==0:
    m.beam((-bw*.46,-bd*.512,z+h*.73),(bw*.46,-bd*.512,z+h*.73),s*.025,self.C('darkwood'),'wood',6)
    for x in (-bw*.36,bw*.36):m.planter(x,-d*.39,z*.35,w*.11,d*.12,s*.06)
  self.chimney(bw*.33,bd*.27,z+h*.97,s*.13,s*.35,'brick')
 def magitech_institute(self):
  m=self.m;w=self.w;d=self.d;s=self.s;z=self.plinth('darkstone')
  bw=w*.74;bd=d*.72;h=s*.57
  self.shell(z,bw*.72,bd,h,'lightstone','stone',x=-bw*.12)
  self.shell(z,bw*.27,bd*.76,h*.74,'steel','metal',x=bw*.39,y=bd*.07,courses=False)
  # tiered flat laboratory roofs and a broad skylight panel.
  m.box(-bw*.12,0,z+h,bw*.77,bd*1.06,s*.08,self.C('steel'),'metal')
  m.box(bw*.39,bd*.07,z+h*.74,bw*.30,bd*.82,s*.065,self.C('patina'),'metal')
  m.frustum(-bw*.12,bd*.10,z+h+s*.08,bw*.43,bd*.48,s*.18,bw*.28,bd*.29,self.C('glass'),'glass')
  if self.lod<=1:
   m.door('front',bd/2,-bw*.13,z,bw*.24,h*.60,'steel','darkwood')
   for x in (-bw*.33,bw*.04):m.window('front',bd/2,x,z+h*.63,bw*.14,h*.23,'steel','teal')
   for y in (-bd*.25,0,bd*.25):m.window('left',bw*.48,y,z+h*.27,bd*.16,h*.36,'steel','glass')
   self.steps(bd/2,bw*.30,z,'stone',-bw*.13)
   self.plaque('front',bd/2,-bw*.13,z+h*.87,bw*.29,h*.07,'patina')
  # ornamental research symbol: abstract ring and gem are sculpture, not circuitry or device.
  if self.lod<=1:
   m.cylinder(bw*.39,bd*.07,z+h*.74+s*.06,s*.12,s*.16,self.C('steel'),'metal',12 if self.lod==0 else 8)
   m.ring(bw*.39,bd*.07,z+h*.74+s*.31,s*.16,s*.022,self.C('bronze'),'metal',16 if self.lod==0 else 10,5,(pi/2,0,.25))
   m.gem(bw*.39,bd*.07,z+h*.74+s*.21,s*.06,s*.17,self.C('teal'))
  if self.lod==0:
   for x in (-bw*.46,bw*.22):
    for y in (-bd*.46,bd*.46):m.box(x,y,z,s*.062,s*.062,h,self.C('steel'),'metal')
 def battle_academy(self):
  # educational hall exterior; deliberately no weapons, combat instruction or hardware.
  m=self.m;w=self.w;d=self.d;s=self.s;z=self.plinth('stone')
  bw=w*.72;bd=d*.62;h=s*.61
  self.shell(z,bw,bd,h,'lightstone','stone')
  self.gable(0,0,z+h,bw*1.12,bd*1.12,s*.27,'roofred','slate',False,'lightstone')
  if self.lod<=1:
   m.door('front',bd/2,0,z,bw*.40,h*.78,'darkstone','darkwood',True)
   for x in (-bw*.32,bw*.32):m.window('front',bd/2,x,z+h*.28,bw*.18,h*.45,'darkstone','amber',True)
   for side in ('left','right'):
    for y in (-bd*.20,bd*.20):m.window(side,bw/2,y,z+h*.25,bd*.24,h*.47,'darkstone','windowdark',True)
   self.steps(bd/2,bw*.49,z,'stone')
   self.plaque('front',bd/2,0,z+h*.87,bw*.30,h*.075,'roofred')
   # external paved forecourt and noncombat institution banner relief
   m.box(0,-d*.40,z*.3,bw*.80,d*.10,s*.022,self.C('stone',.89),'gravel')
   for sign in (-1,1):m.panel('front',bd/2,sign*bw*.42,z+h*.32,bw*.055,h*.43,self.C('roofred'),'linen','rect',.031)
 def rift_watchtower(self):
  m=self.m;s=self.s;z=self.plinth('darkstone','round',.94);r=s*.285;n=16 if self.lod==0 else 10 if self.lod==1 else 6
  h=s*1.20
  m.cylinder(0,0,z,h,r,self.C('darkstone'),'stone',n,r_top=r*.86)
  m.cylinder(0,0,z+h,s*.21,r*1.27,self.C('lightstone'),'stone',n)
  m.cylinder(0,0,z+h+s*.18,s*.055,r*1.35,self.C('steel'),'metal',n)
  m.roof_dome(0,0,z+h+s*.235,r*1.36,s*.29,self.C('slate'),'slate',n,4 if self.lod<=1 else 1,True)
  if self.lod<=1:
   m.door('front',r*.98,0,z,s*.23,s*.54,'stone','darkwood',True)
   self.steps(r,s*.36,z,'stone')
   for side in ('front','back','left','right'):
    m.window(side,r*1.18,0,z+h+s*.025,s*.18,s*.13,'steel','violet',False)
   m.ring(0,0,z+h+s*.57,s*.16,s*.018,self.C('bronze'),'metal',15 if self.lod==0 else 10,5,(pi/2,.12,0))
  if self.lod==0:
   for sign in (-1,1):
    m.box(sign*r*.86,0,z,r*.29,r*.30,h*.31,self.C('stone'),'stone')
    for yy in (-r*.20,r*.20):m.box(sign*r*.84,yy,z+h*.50,r*.08,r*.14,h*.36,self.C('lightstone',.88),'stone')
 def wildwood_lodge(self):
  m=self.m;w=self.w;d=self.d;s=self.s;z=self.plinth('stone')
  bw=w*.77;bd=d*.66;h=s*.58
  self.shell(z,bw,bd,h,'wood','wood',courses=False)
  self.gable(0,0,z+h,bw*1.08,bd*1.13,s*.34,'thatch','thatch',True,'wood')
  # projecting left-hand annex mass with a lower roof, covered exterior approach.
  aw=bw*.30;ad=bd*.49;ax=-bw*.29;ay=-bd*.60
  self.shell(z,aw,ad,h*.69,'lightwood','wood',ax,ay,courses=False)
  self.gable(ax,ay,z+h*.69,aw*1.13,ad*1.15,s*.16,'roofgreen','tile',False,'lightwood')
  self.chimney(bw*.34,bd*.24,z+h*.86,s*.16,s*.54,'stone')
  if self.lod<=1:
   m.door('front',bd/2,bw*.17,z,bw*.24,h*.75,'lightwood','darkwood',True)
   m.window('front',abs(ay)+ad/2,ax,z+h*.17,aw*.49,h*.30,'darkwood','amber',True)
   for sign in (-1,1):m.window('front',bd/2,sign*bw*.36,z+h*.28,bw*.18,h*.39,'darkwood','glass')
   for side in ('left','right'):
    for y in (-bd*.25,bd*.25):m.window(side,bw/2,y,z+h*.29,bd*.21,h*.38,'lightwood','amber')
   self.steps(bd/2,bw*.28,z,'stone',bw*.17)
   # external covered stoop supported by timber posts, forest planters.
   pw=bw*.38;py=-bd*.56
   m.frustum(bw*.17,py,z+h*.68,pw,bd*.24,s*.13,pw*.88,bd*.15,self.C('roofgreen'),'tile')
   for x in (bw*.17-pw*.43,bw*.17+pw*.43):self.post(x,py-bd*.08,z,h*.69,s*.028,'wood')
   for sign in (-1,1):m.planter(sign*w*.40,-d*.33,z*.35,w*.12,d*.20,s*.075)
  if self.lod==0:
   # visible log course detailing and cross-brace trim, exterior only.
   for j in range(1,7):
    zz=z+j*h/7
    m.box(0,-bd/2-.008,zz,bw*.99,.028,.018,self.C('darkwood',.88),'wood')
    m.box(bw/2+.008,0,zz,.028,bd*.99,.018,self.C('darkwood',.88),'wood')
    m.box(-bw/2-.008,0,zz,.028,bd*.99,.018,self.C('darkwood',.88),'wood')
 def solar_temple(self):
  m=self.m;w=self.w;d=self.d;s=self.s;z=self.plinth('sandstone',scale=.96)
  bw=w*.70;bd=d*.62;h=s*.64
  self.shell(z,bw,bd,h,'sandstone','stone')
  m.frustum(0,.06*d,z+h,bw*1.09,bd*1.20,s*.17,bw*.72,bd*.75,self.C('sandstone',1.08),'stone')
  m.frustum(0,.06*d,z+h+s*.16,bw*.75,bd*.77,s*.14,bw*.28,bd*.30,self.C('terracotta'),'tile')
  if self.lod<=1:
   # ceremonial portico is outside the closed shell.
   self.pediment(0,-bd*.57,z+h*.72,bw*.88,d*.21,s*.16,'sandstone')
   for x in (-bw*.36,-bw*.12,bw*.12,bw*.36):self.post(x,-bd*.63,z,h*.74,s*.031,'stone')
   m.door('front',bd/2,0,z,bw*.29,h*.70,'lightstone','darkwood',True)
   self.steps(bd/2,bw*.48,z,'sandstone')
   m.ring(0,.06*d,z+h+s*.40,s*.15,s*.019,self.C('gold'),'metal',20 if self.lod==0 else 12,5,(pi/2,0,0))
   m.cylinder(0,.06*d,z+h+s*.29,s*.11,s*.06,self.C('bronze'),'metal',8)
  else:m.cylinder(0,.06*d,z+h+s*.30,s*.12,s*.10,self.C('gold'),'metal',6)
 def science_university(self):
  m=self.m;w=self.w;d=self.d;s=self.s;z=self.plinth('stone')
  bw=w*.74;bd=d*.72;h=s*.61
  self.shell(z,bw,bd,h,'brick','brick')
  m.box(0,0,z+h,bw*1.07,bd*1.07,s*.07,self.C('darkstone'),'stone')
  # two-tier glazed observatory/skylight on a flat academic roof, architectural not technical.
  m.box(-bw*.22,bd*.06,z+h+s*.07,bw*.43,bd*.58,s*.19,self.C('steel'),'metal')
  m.frustum(-bw*.22,bd*.06,z+h+s*.26,bw*.43,bd*.58,s*.13,bw*.26,bd*.36,self.C('glass'),'glass')
  if self.lod<=1:
   m.door('front',bd/2,-bw*.23,z,bw*.25,h*.60,'lightstone','darkwood')
   m.window('front',bd/2,bw*.16,z+h*.20,bw*.34,h*.37,'lightstone','glass')
   for x in (-bw*.30,0,bw*.30):m.window('front',bd/2,x,z+h*.69,bw*.16,h*.19,'lightstone','glass')
   for side in ('left','right'):
    for y in (-bd*.24,bd*.24):m.window(side,bw/2,y,z+h*.27,bd*.23,h*.39,'lightstone','glass')
   self.steps(bd/2,bw*.28,z,'lightstone',-bw*.23)
   self.plaque('front',bd/2,bw*.03,z+h*.89,bw*.38,h*.075,'steel')
   if self.lod==0:
    for x in (-bw*.42,bw*.42):m.box(x,-bd/2-.012,z,bw*.07,.030,h,self.C('lightstone'),'stone')
  if self.lod<=1:m.cylinder(bw*.28,bd*.23,z+h+s*.07,s*.19,s*.07,self.C('steel'),'metal',10 if self.lod==0 else 6)

 def frame(self,index):
  m=self.m;s=self.s;w=self.w;d=self.d
  circ=index in (2,5,12);z=self.plinth('stone','round' if circ else 'rect',.93)
  h=s*(1.04 if index==12 else .68 if index in (1,2,10,15) else .54)
  if circ:
   n=8;rad=s*(.29 if index==12 else .34)
   for j in range(n):
    a=j*2*pi/n;b=(j+1)*2*pi/n;x=rad*cos(a);y=rad*sin(a)
    m.box(x,y,z,s*.055,s*.055,h,self.C('wood'),'wood')
    m.beam((x,y,z+h),(rad*cos(b),rad*sin(b),z+h),s*.022,self.C('darkwood'),'wood',5)
    if j%2==0:m.beam((x,y,z+h),(0,0,z+h+s*.19),s*.021,self.C('wood'),'wood',5)
   m.cylinder(0,0,z,s*.11,rad,self.C('stone'),'stone',8)
  else:
   bw=w*.74;bd=d*.68
   points=[(-bw/2,-bd/2),(bw/2,-bd/2),(bw/2,bd/2),(-bw/2,bd/2)]
   for i,(x,y) in enumerate(points):
    xx,yy=points[(i+1)%4]
    m.box(x,y,z,s*.055,s*.055,h,self.C('wood'),'wood')
    m.beam((x,y,z+h),(xx,yy,z+h),s*.024,self.C('darkwood'),'wood',4)
   # different roof-line elevation and front opening reflect each building's exterior profile.
   ridge=s*(.25 if index in (1,4,6,8,9,11,13) else .12)
   if index in (3,13):
    for j in (-1,0,1):
     x=j*bw*.48;m.beam((x,-bd/2,z+h),(x,0,z+h+ridge),s*.027,self.C('wood'),'wood',4);m.beam((x,0,z+h+ridge),(x,bd/2,z+h),s*.027,self.C('wood'),'wood',4)
    m.beam((-bw/2,0,z+h+ridge),(bw/2,0,z+h+ridge),s*.027,self.C('darkwood'),'wood',4)
   elif index in (10,15):
    m.box(-bw*.24,0,z+h,bw*.46,bd*.65,s*.043,self.C('wood'),'wood')
    for y in (-bd*.33,bd*.33):m.box(-bw*.24,y,z,s*.045,s*.045,h,self.C('wood'),'wood')
   else:
    for j in (-1,0,1):
     y=j*bd*.48
     for sign in (-1,1):m.beam((sign*bw/2,y,z+h),(0,y,z+h+ridge),s*.026,self.C('wood'),'wood',4)
    m.beam((0,-bd/2,z+h+ridge),(0,bd/2,z+h+ridge),s*.027,self.C('darkwood'),'wood',4)
   m.box(0,bd*.24,z,bw*.73,s*.11,s*.22,self.C('stone'),'stone')
   # exterior stack of inert building materials used only as progress visual.
   for j in range(3):m.box(bw*.28,-bd*.20,z+j*s*.035,bw*.25,s*.065,s*.031,self.C('wood',.87+j*.07),'wood')
 def add_damage(self,index):
  # Weathered exterior state, not a simulation of structural failure.
  m=self.m;s=self.s;rng=random.Random(910000+index);w=self.w;d=self.d
  for j in range(7):
   sign=-1 if j%2 else 1;x=sign*w*(.25+.16*rng.random());y=-d*(.35+.065*rng.random());h=s*(.028+.022*rng.random())
   m.box(x,y,.02,s*(.059+.022*rng.random()),s*(.045+.02*rng.random()),h,self.C('rubble',.84+.12*rng.random()),'stone',rng.random()*pi)
  # worn localized discoloration: exterior stone/plaster visual, no hidden damage physics.
 def build(self,index):
  if self.lod==3:self.frame(index);return self.m
  names=['arcane_university','observatory','infirmary','conservatory','tidal_sanctum','runic_forge','ward_bastion','spirit_sanctuary','dispensary','magitech_institute','battle_academy','rift_watchtower','wildwood_lodge','solar_temple','science_university']
  getattr(self,names[index-1])()
  if self.damaged:self.add_damage(index)
  return self.m
def reset():
 bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
 for db in (bpy.data.meshes,bpy.data.materials,bpy.data.images):
  for data in list(db):
   if data.name!='Render Result' and (not data.users or db==bpy.data.materials):db.remove(data)
def main():
 reset();mat=make_material();objects=[];records=[]
 trim_budgets={'R0':4200,'R1':1800,'R2':400,'frame':600,'damaged':1950}
 designs=['Cross-ridged slate hall and rear turret','Raised circular copper dome and ornamental ring','Low pale plaster clinic with green roof and planters','Opaque glazed framed conservatory','Circular turquoise shrine and exterior basins','Blackened masonry craft hall and chimney','Compact protective stone hall and crenellated sculpture','Stepped timber shrine with external lantern pillars','Timber bay-window dispensary and terracotta roof','Asymmetric tiered laboratory and abstract research ornament','Burgundy-roofed educational hall and institutional banner','Slender tapered watchtower and enclosed observation drum','Asymmetric timber lodge with annex and covered stoop','Warm sandstone portico and sun-disc ornament','Brick academic laboratory and glazed roof pavilion']
 for i,row in enumerate(ROWS,1):
  role_rows={}
  for suffix,lod,damaged in [('R0',0,False),('R1',1,False),('R2',2,False),('frame',3,False),('damaged',1,True)]:
   geom=Campus(row,lod,damaged).build(i);name=row['id']+'_'+suffix;ob,tri=geom.finalize(name,mat)
   ob['building_id']=row['id'];ob['role']=suffix;ob['exterior_only']=True
   pts=[tuple(v.co) for v in ob.data.vertices]
   assert pts and all(math.isfinite(t) for p in pts for t in p)
   mins=[min(p[j] for p in pts) for j in range(3)];maxs=[max(p[j] for p in pts) for j in range(3)]
   assert mins[0]>=-row['site_width_m']/2-.001 and maxs[0]<=row['site_width_m']/2+.001 and mins[1]>=-row['site_depth_m']/2-.001 and maxs[1]<=row['site_depth_m']/2+.001,(name,'outside site',mins,maxs,row)
   assert mins[2]>=-.001,name
   assert tri<=trim_budgets[suffix],(name,tri,'over role budget')
   digest=hashlib.sha256(str([(round(v.co.x,5),round(v.co.y,5),round(v.co.z,5)) for v in ob.data.vertices]+[tuple(p.vertices) for p in ob.data.polygons]).encode()).hexdigest()
   role_rows[suffix]={'node':name,'triangles':tri,'bounds_min_xyz_m':[round(t,4) for t in mins],'bounds_max_xyz_m':[round(t,4) for t in maxs],'geometry_sha256':digest}
   objects.append((i,suffix,ob))
  records.append({**row,'design':designs[i-1],'runtime_mesh_roles':role_rows,'material':'CampusExterior_PBR','atlas_dimensions':512,'asset_path':'assets/runtime/buildings/'+PACK,'source_path':'assets/blender/buildings/'+SOURCE})
  print('CAMPUS_MESHES',row['id'],{k:v['triangles'] for k,v in role_rows.items()},flush=True)
 path=ROOT/'assets/runtime/buildings'/PACK;bpy.ops.object.select_all(action='DESELECT')
 for _,_,o in objects:o.select_set(True)
 bpy.ops.export_scene.gltf(filepath=str(path),export_format='GLB',use_selection=True,export_materials='EXPORT',export_yup=True,export_texcoords=True,export_normals=True,export_tangents=True,export_extras=True,export_animations=False,export_vertex_color='ACTIVE',export_all_vertex_colors=False)
 for i,lod,ob in objects:
  ob.location=(((i-1)%5-2)*12,((i-1)//5-1)*10,0)
  if lod!='R0':ob.hide_set(True);ob.hide_render=True
 bpy.context.preferences.filepaths.save_version=0
 blend=ROOT/'assets/blender/buildings'/SOURCE;bpy.ops.wm.save_as_mainfile(filepath=str(blend),compress=True)
 manifest={'schema':1,'kind':'dedicated_campus_exterior_visuals','model_count':15,'required_mesh_count':75,'records':records,'runtime_sha256':sha(path),'runtime_bytes':path.stat().st_size,'source_sha256':sha(blend),'source_bytes':blend.stat().st_size,'material_names':[mat.name],'texture_dimensions':[512,512],'role_budgets':trim_budgets}
 (ROOT/'docs/assets/dedicated_campus_exteriors_manifest.json').write_text(json.dumps(manifest,indent=2)+'\n')
 print('CAMPUS_EXTERIORS_OK',len(records),len(objects),path.stat().st_size,flush=True)
if __name__=='__main__':main()
