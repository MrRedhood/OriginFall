"""Original inert profession equipment geometry, with independent local-origin LODs.
No device functionality or operational instructions. Blender 4.3+.
"""
import bpy, math, json, sys, pathlib, hashlib, random
from mathutils import Vector
from math import sin,cos,pi
ROOT=pathlib.Path(__file__).resolve().parents[3]
ROWS=json.loads((pathlib.Path(__file__).with_name('profession_equipment_queue.json')).read_text())
OUT=ROOT/'assets/runtime/machinery'
MAT={}
palette={
 'steel':((.35,.40,.44),.64,.35),'darksteel':((.095,.12,.14),.7,.47),
 'rubber':((.023,.032,.035),0,.74),'ivory':((.82,.84,.80),.03,.41),
 'plastic':((.35,.44,.47),.03,.46),'blue':((.055,.19,.32),.03,.52),
 'red':((.63,.05,.045),.08,.4),'gold':((.62,.39,.12),.64,.38),
 'glass':((.105,.24,.29),.38,.24),'screen':((.038,.075,.082),.08,.32),
 'paper':((.82,.78,.63),0,.8),'cloth':((.16,.27,.33),0,.88),
 'wood':((.39,.18,.07),0,.62),'lightwood':((.66,.36,.15),0,.6),
 'green':((.13,.35,.25),0,.65),'white':((.94,.91,.82),.01,.5),
}
tier=0
objs=[]
def material(k):
 if k in MAT:return MAT[k]
 c,m,r=palette[k]
 mat=bpy.data.materials.new(k);mat.diffuse_color=(*c,1);mat.use_nodes=True
 p=mat.node_tree.nodes.get('Principled BSDF');p.inputs['Base Color'].default_value=(*c,1);p.inputs['Metallic'].default_value=m;p.inputs['Roughness'].default_value=r
 MAT[k]=mat
 return mat
def finish(o,k,smooth=False):
 o.data.materials.append(material(k))
 if smooth:
  for p in o.data.polygons:p.use_smooth=True
 objs.append(o);return o
def box(p,d,k,bev=.025,rot=(0,0,0)):
 bpy.ops.mesh.primitive_cube_add(size=1,location=p,rotation=rot)
 o=bpy.context.object;o.dimensions=d;bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
 if tier==0 and bev:
  b=o.modifiers.new('Soft manufactured edges','BEVEL');b.width=min(bev,min(d)*.22);b.segments=2;bpy.ops.object.modifier_apply(modifier=b.name)
 return finish(o,k)
def ell(p,d,k):
 bpy.ops.mesh.primitive_uv_sphere_add(segments=16 if tier==0 else 8,ring_count=8 if tier==0 else 4,location=p)
 o=bpy.context.object;o.scale=tuple(v/2 for v in d);bpy.ops.object.transform_apply(location=False,rotation=False,scale=True);return finish(o,k,True)
def rod(a,b,r,k,r2=None):
 a,b=Vector(a),Vector(b);v=b-a
 bpy.ops.mesh.primitive_cone_add(vertices=16 if tier==0 else 8,radius1=r,radius2=r if r2 is None else r2,depth=v.length,location=(a+b)*.5)
 o=bpy.context.object;o.rotation_euler=v.to_track_quat('Z','Y').to_euler();return finish(o,k,True)
def tube(points,r,k):
 cu=bpy.data.curves.new('Rounded flexible form','CURVE');cu.dimensions='3D';cu.bevel_depth=r;cu.bevel_resolution=2 if tier==0 else 0;cu.resolution_u=4
 if tier==0 and len(points)<16 and points[0]!=points[-1] and len(points)>2:
  spl=cu.splines.new('BEZIER');spl.bezier_points.add(len(points)-1)
  for p,co in zip(spl.bezier_points,points):p.co=co;p.handle_left_type='AUTO';p.handle_right_type='AUTO'
 else:
  spl=cu.splines.new('POLY');spl.points.add(len(points)-1)
  for p,co in zip(spl.points,points):p.co=(*co,1)
 o=bpy.data.objects.new('Flexible curve',cu);bpy.context.collection.objects.link(o)
 bpy.ops.object.select_all(action='DESELECT');o.select_set(True);bpy.context.view_layer.objects.active=o;bpy.ops.object.convert(target='MESH');return finish(bpy.context.object,k,True)
def loop(center,rx,ry,r,k,plane='xy',n=None):
 n=n or (24 if tier==0 else 12);x,y,z=center
 def p(t):
  a,b=rx*cos(t),ry*sin(t)
  return (x+a,y+b,z) if plane=='xy' else (x+a,y,z+b) if plane=='xz' else (x,y+a,z+b)
 return tube([p(2*pi*i/n) for i in range(n+1)],r,k)
def feet(w,d,h=.35):
 for x in (-w/2,w/2):
  for y in (-d/2,d/2):rod((x,y,.04),(x,y,h),.025,'steel')
def wheels(w,d,z=.075,r=.075):
 for x in (-w/2,w/2):
  for y in (-d/2,d/2):rod((x-.02,y,z),(x+.02,y,z),r,'rubber')
def panel(x,y,z,w,h):
 box((x,y,z),(w,.022,h),'darksteel',.012);box((x,y-.014,z),(w*.85,.009,h*.74),'screen',.006)
 if tier==0:
  for j in range(3):box((x-w*.24+j*w*.2,y-.02,z-h*.05),(w*.09,.003,h*.035),'green',0)
def buttons(x,y,z,n,step=.05):
 for j in range(n if tier==0 else max(1,n//2)):box((x+j*step,y,z),(.022,.012,.018),'ivory',.003)
def build(i):
 # Ground-contact convention Z=0; geometric visual only, no internal components.
 if i==1:
  tube([(0,.04,.016),(-.14,-.04,.015),(-.20,-.12,.015),(-.06,-.20,.015),(.13,-.15,.015),(.20,-.03,.015),(.12,.16,.016)],.009,'rubber')
  for x in [-.17,.17]:
   tube([(0,.04,.016),(x*.72,.075,.018),(x,.15,.018),(x*.80,.22,.027),(x*.42,.25,.03)],.008,'steel');ell((x*.42,.25,.03),(.025,.019,.024),'rubber')
  rod((.12,.16,.007),(.12,.16,.026),.035,'steel');rod((.12,.16,.026),(.12,.16,.032),.026,'darksteel')
 elif i==2:
  loop((-.04,0,.055),.11,.08,.036,'cloth','xy');box((-.03,-.10,.04),(.14,.05,.078),'blue')
  tube([(.07,.04,.05),(.16,.12,.018),(.22,.08,.02),(.2,-.04,.018)],.008,'rubber')
  ell((.22,-.08,.044),(.063,.10,.07),'rubber');rod((.14,.10,.02),(.14,.10,.047),.034,'steel');rod((.14,.10,.047),(.14,.10,.05),.028,'ivory')
 elif i==3:
  box((0,0,.13),(.48,.28,.24),'ivory',.035);box((0,-.154,.15),(.4,.025,.16),'darksteel')
  panel(-.08,-.174,.17,.20,.12);buttons(.045,-.182,.13,3,.045)
  tube([(-.14,.08,.25),(-.14,.08,.34),(.14,.08,.34),(.14,.08,.25)],.018,'darksteel')
  for x in [-.12,.13]:box((x,.09,.27),(.10,.10,.045),'blue')
 elif i==4:
  feet(.48,1.65,.71);box((0,0,.67),(.59,1.85,.10),'darksteel')
  box((0,-.35,.79),(.64,1.13,.14),'blue');box((0,.58,.84),(.62,.66,.14),'blue',.04,rot=(.15,0,0))
  box((0,.72,.93),(.47,.26,.08),'ivory')
  box((0,-.43,.40),(.40,.8,.08),'ivory')
 elif i==5:
  box((0,0,.10),(.70,1.05,.18),'ivory');rod((0,0,.18),(0,0,.55),.24,'steel')
  box((0,-.12,.62),(.52,.82,.18),'blue',.06,rot=(-.12,0,0));box((0,.38,.94),(.49,.17,.76),'blue',.06,rot=(-.48,0,0))
  ell((0,.59,1.29),(.29,.18,.19),'blue')
  for x in [-.31,.31]:rod((x,-.16,.65),(x,-.16,.85),.032,'steel');box((x,-.12,.88),(.10,.39,.07),'blue')
  tube([(.36,.25,.18),(.63,.25,.42),(.63,.30,1.59),(.24,.33,1.76)],.038,'ivory');ell((.24,.33,1.76),(.32,.22,.09),'ivory')
 elif i==6:
  box((0,0,.16),(.49,.55,.22),'ivory');wheels(.43,.43)
  box((0,0,.51),(.29,.38,.73),'plastic');box((0,-.04,.94),(.55,.44,.14),'ivory')
  box((0,-.16,1.03),(.47,.23,.04),'darksteel',.015,rot=(.15,0,0));buttons(-.13,-.28,1.04,6)
  rod((0,.02,1.0),(0,.13,1.20),.045,'steel');panel(0,.12,1.37,.47,.31);box((.30,.03,.84),(.08,.16,.13),'blue')
 elif i==7:
  box((0,0,.66),(.52,.50,1.2),'ivory',.045);wheels(.44,.43);panel(0,-.26,1.17,.41,.23)
  box((-.13,-.27,.73),(.16,.025,.37),'blue');rod((.11,-.285,.54),(.11,-.285,.94),.055,'glass');box((0,-.28,.34),(.42,.03,.18),'plastic')
  tube([(.16,-.26,.96),(.28,-.36,.85),(.31,-.35,.48),(.11,-.30,.43)],.016,'blue')
 elif i==8:
  for x in [-.065,.065]:
   loop((x,0,.06),.052,.049,.007,'darksteel','xz');loop((x,-.014,.06),.040,.038,.003,'gold','xz')
   rod((x,-.015,.115),(x,-.015,.137),.005,'steel');ell((x,-.015,.14),(.020,.014,.018),'darksteel')
  tube([(-.013,0,.069),(0,0,.09),(.013,0,.069)],.006,'steel')
  for t in [-1,1]:tube([(t*.115,0,.07),(t*.13,.09,.065),(t*.12,.13,.04)],.005,'darksteel')
 elif i==9:
  for t in [-1,1]:
   box((t*.34,0,.05),(.16,2.1,.09),'darksteel')
   for y in [-.80,.80]:rod((t*.34,y,.09),(t*.34,y,.92),.038,'steel')
   rod((t*.34,-.98,.94),(t*.34,.98,.94),.038,'wood')
  box((0,0,.06),(.52,2.12,.035),'rubber')
 elif i==10:
  box((0,.03,.07),(.43,.30,.13),'ivory');box((0,-.11,.13),(.37,.06,.06),'darksteel');panel(-.08,-.143,.13,.16,.055);buttons(.03,-.15,.125,4,.045)
  tube([(-.20,-.04,.02),(-.26,-.16,.02),(-.20,-.24,.02),(-.08,-.22,.02)],.006,'rubber')
  tube([(-.08,-.23,.045),(-.09,-.29,.08),(-.05,-.34,.10),(.035,-.34,.10),(.07,-.29,.08),(.06,-.23,.045)],.012,'darksteel')
  for x in [-.08,.06]:ell((x,-.23,.044),(.055,.075,.067),'rubber')
 elif i==11:
  box((0,.10,.13),(1.25,.65,.24),'ivory')
  loop((0,.13,1.04),.56,.76,.14,'ivory','xz',32 if tier==0 else 12);loop((0,-.02,1.04),.54,.74,.033,'plastic','xz')
  box((0,-.58,.53),(.58,1.6,.12),'ivory');box((0,-.66,.61),(.52,1.45,.065),'blue');box((0,-.65,.26),(.39,.72,.39),'darksteel')
 elif i==12:
  box((0,0,.035),(.25,.33,.07),'ivory');tube([(.0,.115,.06),(.0,.13,.26),(.0,.065,.34),(.0,-.015,.34)],.04,'ivory')
  rod((0,-.015,.26),(0,.02,.36),.035,'darksteel');rod((0,.02,.36),(0,.09,.43),.027,'darksteel');rod((0,.09,.43),(0,.11,.45),.035,'rubber')
  box((0,-.035,.16),(.18,.17,.021),'darksteel');box((0,-.035,.175),(.095,.04,.008),'glass')
  for x in [-.045,.045]:rod((x,.08,.21),(x*1.4,.08,.21),.037,'rubber')
  rod((0,-.018,.18),(0,-.018,.253),.020,'steel')
 elif i==13:
  box((0,0,.14),(.42,.42,.28),'ivory',.065);rod((0,0,.275),(0,0,.304),.17,'plastic');rod((0,0,.304),(0,0,.321),.143,'darksteel')
  box((0,-.211,.14),(.34,.02,.11),'darksteel');panel(-.075,-.225,.145,.14,.07);buttons(.045,-.23,.138,4,.037)
 elif i==14:
  box((0,.075,.28),(.47,.075,.50),'red');rod((0,-.14,.27),(0,.035,.27),.20,'red')
  for j in range(3 if tier==0 else 1):loop((0,-.16+j*.038,.27),.155,.155,.015,'rubber','xz')
  rod((0,-.17,.27),(0,-.19,.27),.075,'steel');tube([(.15,-.14,.19),(.25,-.17,.07),(.34,-.17,.07)],.015,'rubber')
 elif i==15:
  rod((0,0,.035),(0,0,.45),.091,'red');ell((0,0,.45),(.182,.182,.12),'red');rod((0,0,.49),(0,0,.53),.029,'steel')
  box((0,-.013,.55),(.145,.04,.03),'darksteel');tube([(.027,0,.51),(.13,.0,.47),(.15,.0,.32),(.13,0,.27)],.012,'rubber');box((0,-.092,.27),(.10,.01,.15),'ivory')
 elif i in (16,17):
  for j in range(3):
   a=2*pi*j/3; x,y=.42*cos(a),.42*sin(a);rod((x,y,.015),(0,0,1.12),.025,'gold' if i==16 else 'lightwood');rod((x,y,.015),(x*.80,y*.80,.25),.026,'darksteel')
  rod((0,0,1.1),(0,0,1.15),.12,'darksteel')
  if i==16:
   rod((0,0,1.15),(0,0,1.23),.075,'green');box((0,0,1.34),(.23,.2,.22),'green');rod((0,-.18,1.40),(0,.17,1.40),.060,'darksteel');rod((0,-.19,1.4),(0,-.17,1.4),.052,'glass');panel(0,-.105,1.29,.13,.065)
  else:rod((0,0,1.15),(0,0,1.18),.065,'steel')
 elif i==18:
  for x in [-.60,.60]:rod((x,-.16,.015),(x,.0,1.85),.034,'wood');rod((x,.43,.015),(x,.05,1.30),.027,'wood')
  box((0,0,1.30),(1.5,.065,.88),'wood');box((0,-.041,1.30),(1.43,.025,.81),'green');box((0,-.10,.86),(1.40,.12,.052),'wood');box((-.4,-.12,.90),(.09,.025,.022),'white')
 elif i==19:
  rod((-.12,-.12,.035),(.18,.17,.035),.020,'wood',.016);rod((-.20,.02,.039),(-.06,-.12,.039),.047,'wood')
  rod((-.201,.021,.039),(-.186,.006,.039),.054,'gold');rod((-.075,-.105,.039),(-.06,-.12,.039),.054,'gold')
  rod((.13,-.09,.005),(.13,-.09,.043),.074,'wood')
 elif i==20:
  box((0,0,.071),(.40,.37,.14),'ivory');box((0,-.001,.085),(.35,.38,.07),'darksteel');box((0,.08,.20),(.33,.21,.16),'plastic')
  panel(0,-.04,.22,.25,.10);box((0,-.11,.16),(.31,.17,.055),'ivory',.02,rot=(.16,0,0))
  for j in range(3 if tier==0 else 1):
   for k in range(5 if tier==0 else 3):box((-.115+k*.055,-.17+j*.035,.20),(.036,.024,.013),'darksteel',.002)
  box((.08,.09,.295),(.07,.05,.05),'paper')
 elif i==21:
  box((0,0,.025),(.22,.18,.048),'darksteel');rod((0,.015,.045),(0,.015,.19),.025,'plastic')
  box((0,-.025,.21),(.09,.18,.11),'darksteel',.03,rot=(.2,0,0));box((0,-.108,.208),(.064,.024,.07),'glass');rod((0,-.067,.085),(0,-.065,.165),.027,'rubber')
 elif i==22:
  box((0,0,.045),(.37,.37,.085),'darksteel');box((0,0,.096),(.34,.34,.025),'steel')
  box((0,-.21,.07),(.29,.10,.08),'ivory');panel(0,-.265,.078,.14,.040)
 elif i==23:
  ell((0,0,.215),(.50,.27,.43),'cloth');box((0,0,.08),(.40,.235,.16),'cloth',.07);box((0,-.105,.31),(.43,.075,.17),'blue',.022)
  for x in [-.13,.13]:box((x,-.15,.26),(.042,.021,.20),'wood');box((x,-.166,.22),(.062,.014,.035),'gold')
  tube([(-.20,0,.24),(-.30,0,.44),(-.16,0,.57),(.15,0,.57),(.29,0,.44),(.20,0,.24)],.017,'cloth')
 elif i==24:
  rod((0,0,.006),(0,0,.04),.13,'darksteel')
  rod((0,0,.04),(.0,0,.39),.014,'steel');rod((0,0,.39),(0,-.09,.46),.025,'darksteel');ell((0,-.12,.48),(.092,.13,.12),'steel')
  if tier==0:
   for y in [-.15,-.12,-.09]:loop((0,y,.48),.042,.052,.0025,'darksteel','xz',14)
 elif i==25:
  box((0,0,.075),(.61,.43,.15),'darksteel',.03);box((0,.12,.16),(.56,.16,.035),'plastic')
  for j in range(8 if tier==0 else 4):
   x=-.24+j*.067*(1 if tier==0 else 2)
   box((x,-.055,.159),(.006,.19,.008),'rubber',0);box((x,-.077+(j%3)*.045,.18),(.038,.04,.016),'ivory')
   for y in [.08,.13,.18]:rod((x,y,.18),(x,y,.195),.013,'red' if y==.18 else 'steel')
 elif i==26:
  for j in range(3):
   a=2*pi*j/3;rod((.42*cos(a),.42*sin(a),.018),(0,0,1.06),.028,'steel')
  rod((0,0,1.04),(0,0,1.17),.065,'darksteel');rod((0,-.34,1.05),(0,.53,1.66),.10,'ivory');rod((0,.46,1.61),(0,.59,1.70),.118,'darksteel');rod((0,.59,1.7),(0,.596,1.704),.097,'glass')
  rod((0,-.45,1.00),(0,-.34,1.05),.037,'darksteel')
 elif i==27:
  ell((0,0,1.12),(.82,.82,1.12),'ivory');rod((0,0,.50),(0,0,.59),.058,'plastic')
  tube([(0,0,.52),(.012,0,.27),(0,0,.11)],.008,'cloth');box((0,0,.065),(.14,.11,.12),'paper');box((0,0,.135),(.19,.16,.035),'blue')
 elif i==28:
  rod((-.13,0,.033),(.045,0,.033),.029,'blue');rod((.045,0,.033),(.15,0,.033),.015,'steel');rod((.15,0,.033),(.19,0,.033),.008,'darksteel',.002)
  tube([(-.13,0,.033),(-.25,.04,.015),(-.25,.15,.015),(-.17,.21,.015),(-.08,.18,.015)],.006,'rubber')
 elif i==29:
  box((0,.025,.145),(.42,.27,.28),'ivory',.025);box((0,-.12,.145),(.39,.021,.24),'darksteel');panel(-.075,-.138,.153,.21,.19)
  for x in [.063,.132]:
   for z in [.08,.15,.215]:rod((x,-.149,z),(x,-.176,z),.021,'plastic')
  box((0,.08,.29),(.25,.065,.035),'darksteel')
 elif i==30:
  box((0,0,.12),(.6,.54,.23),'wood');rod((0,0,.24),(0,0,.53),.10,'steel');rod((0,0,.53),(0,0,.59),.26,'steel')
  loop((0,0,.60),.24,.24,.012,'darksteel');rod((0,0,.59),(0,0,.78),.095,'lightwood',.15);rod((0,0,.78),(0,0,.80),.15,'wood')
  box((.35,-.1,.05),(.20,.16,.08),'darksteel')
 elif i==31:
  for x in [-.34,.34]:
   loop((x,.17,.31),.30,.30,.035,'rubber','yz');loop((x,.17,.31),.27,.27,.012,'steel','yz')
   if tier==0:
    for j in range(8):
     a=j*pi/4;rod((x,.17,.31),(x,.17+.27*cos(a),.31+.27*sin(a)),.005,'steel')
   loop((x,-.35,.095),.09,.09,.018,'rubber','yz')
   tube([(x,-.35,.12),(x,-.13,.47),(x,.17,.48),(x,.31,.95)],.022,'steel')
   rod((x,-.08,.72),(x,.28,.72),.025,'darksteel')
  box((0,0,.52),(.55,.49,.065),'blue');box((0,.25,.77),(.53,.065,.45),'cloth');box((0,-.38,.14),(.37,.20,.05),'darksteel')
 elif i==32:
  box((0,0,.25),(.30,.25,.34),'darksteel',.035);rod((0,-.23,.27),(0,-.12,.27),.09,'darksteel');rod((0,-.24,.27),(0,-.23,.27),.077,'glass')
  for y in [-.12,.12]:rod((-.095,y,.47),(.095,y,.47),.125,'darksteel')
  rod((.16,.02,.34),(.23,.02,.34),.045,'steel')
  box((0,0,.075),(.24,.23,.035),'steel')
 elif i==33:
  pts=[(-.08,-.19),(-.11,-.11),(-.08,-.05),(-.06,0),(-.08,.06),(-.07,.13),(-.04,.16),(.04,.16),(.07,.13),(.08,.06),(.06,0),(.08,-.05),(.11,-.11),(.08,-.19),(0,-.22)]
  n=len(pts);verts=[(x,y,z) for z in [.02,.055] for x,y in pts];faces=[tuple(reversed(range(n))),tuple(range(n,2*n))]+[(j,(j+1)%n,(j+1)%n+n,j+n) for j in range(n)]
  me=bpy.data.meshes.new('Carved violin body');me.from_pydata(verts,[],faces);o=bpy.data.objects.new('Carved violin body',me);bpy.context.collection.objects.link(o);finish(o,'lightwood')
  box((0,.20,.06),(.04,.17,.04),'wood');box((0,.15,.083),(.036,.30,.016),'darksteel')
  ell((0,.29,.06),(.048,.05,.04),'wood');box((0,-.065,.072),(.065,.014,.027),'lightwood');box((0,-.15,.063),(.04,.08,.02),'darksteel')
  if tier==0:
   for x in [-.010,-.004,.004,.01]:rod((x,-.14,.083),(x,.25,.083),.001,'steel')
   for x in [-.045,.045]:tube([(x,-.09,.056),(x*.85,-.04,.056),(x,.015,.056)],.004,'darksteel')
  rod((.16,-.25,.013),(.16,.29,.013),.009,'wood',.004)
 elif i==34:
  feet(1.20,.59,.71);box((0,0,.73),(1.35,.70,.075),'darksteel')
  for x in [-.34,.34]:rod((x,.15,.77),(x,.15,.91),.032,'steel');panel(x,.15,1.12,.59,.39)
  box((-.23,-.13,.795),(.48,.24,.04),'plastic');box((.38,-.12,.82),(.25,.23,.09),'darksteel')
  for j in range(5 if tier==0 else 2):box((.29+j*.034,-.16,.88),(.023,.025,.016),'ivory')
 elif i==36:
  wheels(.55,1.42,.11,.105)
  for x in [-.27,.27]:
   rod((x,-.68,.15),(x,.53,.68),.025,'steel');rod((x,.68,.15),(x,-.53,.68),.025,'steel')
   rod((x,-.97,.71),(x,.96,.71),.029,'steel')
  box((0,0,.70),(.57,1.79,.06),'darksteel');box((0,-.19,.78),(.56,1.38,.12),'blue');box((0,.68,.845),(.54,.37,.12),'blue',.03,rot=(.24,0,0))
  for x in [-.32,.32]:tube([(x,-.4,.72),(x,-.4,.98),(x,.31,.98),(x,.31,.72)],.02,'steel')
 else:raise ValueError(i)
def merge(name):
 bpy.ops.object.select_all(action='DESELECT')
 for o in objs:o.select_set(True)
 bpy.context.view_layer.objects.active=objs[0];bpy.ops.object.join();o=bpy.context.object
 bpy.ops.object.transform_apply(location=False,rotation=True,scale=True)
 bpy.context.scene.cursor.location=(0,0,0);bpy.ops.object.origin_set(type='ORIGIN_CURSOR')
 # Move bottom to exactly ground. Every mesh origin is independently placeable.
 zmin=min((o.matrix_world@v.co).z for v in o.data.vertices)
 for v in o.data.vertices:v.co.z-=zmin
 o.name=name;o.data.name=name;o.location=(0,0,0)
 o.data.calc_loop_triangles()
 return o,len(o.data.loop_triangles)
def main():
 global tier,objs
 bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
 records=[]
 todo=[r for r in ROWS if r['disposition']=='new']
 for batch in range(0,len(todo),7):
  pack=todo[batch:batch+7];group=f'Profession_Equipment_{batch//7+1:02d}'
  pack_objs=[]
  for row in pack:
   i=int(row['queue_id'][-3:]);r=dict(row);r['pack']='assets/runtime/machinery/'+group+'.glb';r['source']='assets/blender/machinery/Profession_Equipment.blend';r['lod_nodes']={};r['triangles']={};r['materials']={}
   for tier in [0,1]:
    objs=[];build(i);label='R'+str(tier);o,n=merge(row['id']+'_'+label)
    r['lod_nodes'][label]=[o.name];r['triangles'][label]=n;r['materials'][label]=sorted({m.name for m in o.data.materials})
    assert n<=(6000 if tier==0 else 1800),(o.name,n);pack_objs.append(o)
    if tier==0:
     r['dimensions_m']=[round(v,5) for v in o.dimensions]
    o['asset_id']=row['id'];o['visual_only']=True
   records.append(r)
  bpy.ops.object.select_all(action='DESELECT')
  for o in pack_objs:o.select_set(True)
  bpy.ops.export_scene.gltf(filepath=str(ROOT/pack[0].get('pack','assets/runtime/machinery/'+group+'.glb')),export_format='GLB',use_selection=True,export_apply=True)
  # Authoring gallery layout after export, exact exported roots at identity.
  for j,o in enumerate(pack_objs):
   row=(batch+j//2);o.location=(row%7*2.5,row//7*3.4,0);o.hide_render=(j%2==1);o.hide_set(j%2==1)
  print('EXPORTED',group,flush=True)
 bpy.ops.wm.save_as_mainfile(filepath=str(ROOT/'assets/blender/machinery/Profession_Equipment.blend'))
 (ROOT/'docs/assets/profession_equipment_manifest.json').write_text(json.dumps({'schema':1,'records':records},indent=2)+'\n')
if __name__=='__main__':main()
