"""Upgrade three existing functional facility IDs; original source silhouettes preserved.
Ground-level scenic art only; no story, medical or production simulation.
"""
import sys,os,math
from pathlib import Path
arg=sys.argv[sys.argv.index("--")+1]
SPEC={'orchard_care':('BLD-000049_FP_PILOT','orchard_care_pilot',4.9,3.78),'pediatrics':('BLD-000818_FP_PILOT','pediatrics_pilot',29.,24.),'carpentry_school':('BLD-000884_FP_PILOT','carpentry_school_pilot',31.,24.)}
ID,FOLDER,W,D=SPEC[arg];os.environ['FACILITY_ID']=ID;os.environ['FACILITY_FOLDER']=FOLDER
sys.path.insert(0,str(Path(__file__).resolve().parent))
from facility_common import *
add_materials()
MAT['roofclay']=material('Ancient fired clay roof tile',(.42,.19,.08),.78,pattern=((131,76,50),'tile'))
MAT['paleplaster']=material('School weathered cream plaster',(.76,.63,.46),.84,pattern=((201,168,125),'plaster'))
MAT['brick']=material('Warm campus brick',(.49,.25,.17),.83,pattern=((145,85,66),'concrete'))
MAT['apple']=material('Muted red orchard fruit',(.37,.055,.025),.56)
MAT['yellowfruit']=material('Harvested cider fruit',(.55,.37,.07),.64)
MAT['basket']=material('Natural reed basket',(.52,.34,.14),.84,pattern=((164,122,66),'wood'))
MAT['canvas']=material('Weathered woven canvas',(.63,.53,.31),.89,pattern=((176,152,104),'plaster'))
MAT['childblue']=material('Muted sky blue pediatric accents',(.21,.44,.53),.70)
MAT['childyellow']=material('Muted golden pediatric accents',(.75,.52,.15),.72)
MAT['rubber']=material('Matte rubber floor accent',(.17,.21,.22),.80)
def slab(name,x0,x1,y0,y1,z,mat='concrete'):
 return box(name,((x0+x1)/2,(y0+y1)/2,z/2),(x1-x0,y1-y0,z),mat,'Ground',coll=True)
def plane_mesh(name,vs,faces,mat,z):
 mesh=bpy.data.meshes.new(name);mesh.from_pydata(vs,[],faces);mesh.update();uv=mesh.uv_layers.new(name='UVMap')
 for p in mesh.polygons:
  for li in p.loop_indices:
   c=mesh.vertices[mesh.loops[li].vertex_index].co;uv.data[li].uv=(c.x*.85,c.y*.85)
 o=bpy.data.objects.new(name,mesh);zone(z).objects.link(o);o['zone']=z;mesh.materials.append(MAT[mat]);return o
def roof_hip(name,x0,x1,y0,y1,eave,peak,mat='roofclay'):
 # Ridge along X for original rectangular clinic and workshop.
 cx=(x0+x1)/2;cy=(y0+y1)/2;w=x1-x0;d=y1-y0;r=max(.25,(w-d*.75)/2)
 vs=[(x0,y0,eave),(x1,y0,eave),(x1,y1,eave),(x0,y1,eave),(cx-r,cy,peak),(cx+r,cy,peak)]
 plane_mesh(name,vs,[(0,1,5,4),(1,2,5),(2,3,4,5),(3,0,4)],mat,'Roof')
 for a,b in ((0,4),(1,5),(2,5),(3,4),(4,5)):beam('Tile ridge cap',vs[a],vs[b],.12,mat,'Roof')
 for i in range(4):beam('Eave fascia',vs[i],vs[(i+1)%4],.11,'timber','Roof')
def window_range(a,b,count=2):
 return [(a+(b-a)*i/count+.52,a+(b-a)*(i+1)/count-.52) for i in range(count) if (b-a)/count>1.6]
def wall_shell(name,x0,x1,y0,y1,doors,h=3.10,windows=2):
 # Front has independently selected opening; avoid window/door overlap.
 for a,b in ((x0,doors[0][0]-.14),(doors[-1][1]+.14,x1)):
  if b-a>1.6:windowwall(name+' front glazing','x',y0,a,b,window_range(a,b,max(1,round((b-a)/3.4))),'Exterior',height=h)
  elif b>a:segwall(name+' front return','x',y0,a,b,.08,h,.27,'ext','Exterior')
 doorwall(name+' entry','x',y0,doors[0][0]-.14,doors[-1][1]+.14,doors,'Exterior',height=h,thick=.27,m='ext')
 windowwall(name+' rear','x',y1,x0,x1,window_range(x0,x1,windows),'Exterior',height=h)
 for x in (x0,x1):windowwall(name+' end','y',x,y0,y1,window_range(y0,y1,max(1,round((y1-y0)/3.7))),'Exterior',height=h)
def bench(x,y,z,w=1.35,depth=.40,h=.44,mat='wood'):
 box('Bench seat',(x,y,h),(w,depth,.075),mat,z,.013,True)
 for dx in (-w/2+.12,w/2-.12):box('Bench support',(x+dx,y,h*.48),(.09,depth*.82,h-.05),'timber',z,.007)
def table(x,y,z,w=1.6,d=.72,h=.86,mat='wood'):
 box('Worktop',(x,y,h),(w,d,.09),mat,z,.016,True)
 for dx in (-w/2+.13,w/2-.13):
  for dy in (-d/2+.11,d/2-.11):box('Solid worktop leg',(x+dx,y+dy,h/2),(.075,.075,h-.08),'timber',z,.005)
  beam('Table cross bracing',(x+dx,y-d/2+.11,.30),(x+dx,y+d/2-.11,.30),.055,'timber',z)
def crate(x,y,z,zone_name,fruit=False):
 w=.62;d=.42;h=.25
 box('Wooden crate base',(x,y,z+.03),(w,d,.055),'barnwall',zone_name,.005)
 for side in (-1,1):
  for iz in range(3):
   box('Slatted crate sides',(x+side*(w/2-.02),y,z+.07+iz*.075),(.035,d,.065),'wood',zone_name,.003)
   box('Slatted crate ends',(x,y+side*(d/2-.017),z+.07+iz*.075),(w,.035,.065),'wood',zone_name,.003)
 if fruit:
  for i in range(5):
   for j in range(3):
    px=x-.24+i*.12+float(rng.uniform(-.016,.016));py=y-.12+j*.12+float(rng.uniform(-.012,.012))
    bpy.ops.mesh.primitive_uv_sphere_add(segments=12,ring_count=8,radius=.056,location=(px,py,z+.12+float(rng.uniform(0,.035))))
    ob=bpy.context.object;ob.name='Harvest fruit';ob.scale=(1.,.94,1.02);ob.data.materials.append(MAT['apple' if (i+j)%3 else 'yellowfruit']);move(ob,zone_name)
    for f in ob.data.polygons:f.use_smooth=True
    cyl('Fruit stem',(px,py,ob.location.z+.058),.006,.024,'timber',zone_name,8)
def basket_round(x,y,z,zone_name,fruit=False):
 # Tapered open vessel with separated rolled rim, actual weave ribs and
 # a dark bottom; source baskets stay recognizably round.
 N=32;r=.24;h=.36;vs=[];faces=[]
 for rr,zz in ((r*.72,z+.025),(r,z+h),(r-.022,z+h),(r*.68,z+.045)):
  for i in range(N):
   a=math.tau*i/N;vs.append((x+rr*math.cos(a),y+rr*math.sin(a),zz))
 for j in range(3):
  for i in range(N):faces.append((j*N+i,j*N+(i+1)%N,(j+1)*N+(i+1)%N,(j+1)*N+i))
 faces.append(tuple(reversed(range(3*N,4*N))))
 plane_mesh('Open tapered woven basket',vs,faces,'basket',zone_name)
 # Continuous four-sided woven reed rings replace hundreds of bevelled
 # short beam objects; identical visual silhouette at much lower mesh cost.
 vv=[];ff=[];K=4
 for j in range(8):
  rr=r*(.72+.28*j/7);zz=z+.035+h*j/8;k=len(vv)
  for i in range(N):
   a=math.tau*i/N
   for hidx in range(K):
    phi=math.tau*hidx/K;rad=rr+.008*math.cos(phi)
    vv.append((x+rad*math.cos(a),y+rad*math.sin(a),zz+.008*math.sin(phi)+.0025*math.sin(a*8+j)))
  for i in range(N):
   for hidx in range(K):
    ff.append((k+i*K+hidx,k+((i+1)%N)*K+hidx,k+((i+1)%N)*K+(hidx+1)%K,k+i*K+(hidx+1)%K))
 plane_mesh('Continuous low-cost reed rings',vv,ff,'basket',zone_name)
 for i in range(16):
  a=i*math.tau/16;beam('Upright basket rib',(x+r*.72*math.cos(a),y+r*.72*math.sin(a),z+.028),(x+r*math.cos(a),y+r*math.sin(a),z+h),.015,'canvas',zone_name)
 if fruit:
  for i in range(7):
   a=i*math.tau/7
   bpy.ops.mesh.primitive_uv_sphere_add(segments=12,ring_count=8,radius=.068,location=(x+.12*math.cos(a),y+.12*math.sin(a),z+.305))
   ob=bpy.context.object;ob.name='Harvested orchard apple';ob.data.materials.append(MAT['apple' if i%2 else 'yellowfruit']);move(ob,zone_name)
   for face in ob.data.polygons:face.use_smooth=True
 COLL.append(dict(name='Round orchard basket',zone=zone_name,center=[x,y,z+h/2],size=[r*2,r*2,h]))
def sink_cabinet(x,y,z):
 box('Clinical storage base',(x,y,.46),(1.36,.59,.80),'white',z,.022,True)
 for dx in(-.38,.38):
  box('Cabinet door',(x+dx,y-.311,.45),(.61,.036,.68),'white',z,.012)
  box('Brushed cabinet handle',(x+dx,y-.344,.60),(.19,.045,.037),'slate',z,.006)
 # Actual recessed basin with separate rim and bottom.
 box('Countertop basin rim',(x-.55,y,.92),(.25,.64,.08),'slate',z,.012)
 box('Countertop basin rim',(x+.55,y,.92),(.25,.64,.08),'slate',z,.012)
 for yy in(-.26,.26):box('Countertop basin rim',(x,y+yy,.92),(.85,.13,.08),'slate',z,.012)
 box('Recessed basin bottom',(x,y,.84),(.81,.37,.035),'white',z,.011)
 cyl('Faucet base',(x,y+.235,.99),.035,.15,'slate',z,16)
 beam('Curved faucet stem',(x,y+.235,1.06),(x,y+.18,1.18),.036,'slate',z)
 beam('Faucet spout',(x,y+.18,1.18),(x,y+.025,1.17),.036,'slate',z)
 cyl('Recessed drain',(x,y,.865),.033,.014,'slate',z,16)
 box('Soap dispenser',(x+.34,y+.17,1.10),(.13,.12,.24),'childblue',z,.018)
def drawer_unit(x,y,z):
 box('Medical drawer cabinet',(x,y,.47),(.85,.48,.87),'white',z,.018,True)
 for i in range(3):
  zz=.22+i*.24
  box('Drawer front',(x,y-.252,zz),(.79,.045,.215),'white',z,.008)
  box('Drawer handle',(x,y-.284,zz+.03),(.19,.037,.036),'slate',z,.005)
def wall_art(x,y,z,label,zone_name):
 box('Framed education illustration',(x,y,z),(1.55,.055,.98),'wood',zone_name,.018)
 box('Cream illustration inset',(x,y-.034,z),(1.42,.025,.85),'linen',zone_name,.009)
 for i,mat in enumerate(('childblue','childyellow','green','teal')):
  cyl('Colorful circular wall artwork',(x-.49+i*.33,y-.055,z+.12),.11,.018,mat,zone_name,20,rot=(math.pi/2,0,0))
 sign('Child-friendly room sign',label,(x,y-.056,z-.236),(math.pi/2,0,0),.115,zone_name,'slate')
def carpentry_tools(x,y,z):
 # Inert hand-work props: wooden mallet, small clamp silhouette,
 # joints samples and bench apron. No functional machinery.
 beam('Mallet shaped handle',(x-.68,y-.15,.96),(x-.35,y-.09,.96),.052,'timber',z)
 beam('Mallet wooden head',(x-.38,y-.26,.98),(x-.38,y+.05,.98),.088,'wood',z)
 box('Workbench apron',(x,y-.40,.75),(1.92,.075,.22),'barnwall',z,.008)
 for dx in(-.78,.75):box('Bench vise timber jaw',(x+dx,y-.36,.97),(.14,.22,.15),'timber',z,.013)
 beam('Bench clamp rail',(x+.61,y-.36,.94),(x+.90,y-.36,.94),.045,'slate',z)
 for j in range(3):
  box('Joinery sample',(x-.11+j*.23,y+.26,.985),(.18,.12,.11),'wood',z,.006)
  box('Joinery sample inset',(x-.11+j*.23,y+.26,1.035),(.07,.12,.025),'barnwall',z,.003)
def tree_guard(x,y,z):
 cyl('Planter soil',(x,y,z+.07),.30,.10,'earth','Exterior',16)
 for i in range(7):
  a=i*math.tau/7
  dx,dy=.29*math.cos(a),.29*math.sin(a)
  beam('Planter border stake',(x+dx,y+dy,z),(x+dx,y+dy,z+.15),.07,'wood','Exterior')
 for i in range(9):
  a=i*math.tau/9
  beam('Herb stem',(x,y,z+.10),(x+.22*math.cos(a),y+.22*math.sin(a),z+.28),.027,'green','Exterior')
def orchard():
 # Original low open four-post rectangular orchard lean-to. Under-roof
 # work area is open-sided (not a fabricated enclosed dwelling).
 slab('Packed dry-earth work pad',-2.45,2.45,-1.89,1.89,.055,'earth')
 for x in (-2.26,2.26):
  for y in (-1.68,1.68):
   h=2.125 if y<0 else 1.77
   box('Hand-hewn orchard post',(x,y,h/2),(.145,.145,h),'timber','Exterior',.012,True)
   box('Stone foot pad',(x,y,.065),(.26,.26,.13),'concrete','Exterior',.014)
   beam('Diagonal pegged brace',(x,y,h-.60),(x-.43*np.sign(x),y,h-.12),.082,'timber','Exterior')
 for x in (-2.24,-1.10,0,1.10,2.24):
  beam('Sloping roof rafter',(x,-1.75,2.09),(x,1.75,1.73),.09,'timber','Roof')
 # Separate pale timber roof boards with thin seams and edge bands.
 for i in range(21):
  x=-2.33+i*.233
  o=box('Weathered roof plank',(x,0,1.955),(.228,3.77,.055),'barnwall','Roof',.004);o.rotation_euler.x=math.atan2(-.36,3.77)
 for x in (-2.38,2.38):beam('Roof outer fascia',(x,-1.88,2.12),(x,1.88,1.76),.065,'timber','Roof')
 # Short woven windbreak at back, actual reeds and horizontal cord rails.
 for i in range(47): 
  x=-2.18+i*.095
  cyl('Rear woven reed screen',(x,1.67,.80),.031,1.37,'canvas','Exterior',8)
 for z in (.20,.45,.75,1.05,1.38):beam('Reed screen horizontal lacing',(-2.23,1.65,z),(2.23,1.65,z),.027,'basket','Exterior')
 COLL.append(dict(name='Rear reed windbreak',zone='Exterior',center=[0,1.67,.8],size=[4.5,.08,1.37]))
 table(-1.52,.45,'Sorting',1.15,.64,.78)
 crate(-1.58,.45,.84,'Sorting',True)
 table(1.48,.55,'Packing',1.12,.66,.78)
 crate(1.52,.54,.84,'Packing',False)
 basket_round(1.65,-.72,.06,'Packing',True)
 basket_round(-1.66,-.76,.06,'Sorting',False)
 PORTALS.append({'name':'Open orchard work shelter','position':[0,-1.68,.055],'width':2.0,'height':2.04})
 cams=[{'name':'Exterior','position':[7,-8,4.6],'target':[0,0,1]}, {'name':'Sorting','position':[.2,-1.45,1.53],'target':[-1.55,.45,.78]}, {'name':'Packing','position':[-.3,-1.45,1.55],'target':[1.50,.55,.7]}, {'name':'Cutaway','position':[0,0,8],'target':[0,0,0],'cutaway':True}]
 finalize('BLD-000049',[W,D],[0,-1.36,.055],{'SortingAccess':(-.55,.15),'PackingAccess':(.55,.40),'CenterAisle':(0,.95)},[-2.34,2.34,-1.68,1.55],cams)
def exam_cot(x,y,z):
 box('Examination couch frame',(x,y,.63),(1.0,1.88,.13),'white',z,.045,True)
 for dx in(-.40,.40):
  for dy in(-.72,.72):box('Couch leg',(x+dx,y+dy,.29),(.07,.07,.52),'slate',z,.008)
 box('Vinyl examination cushion',(x,y,.78),(.96,1.83,.20),'blue',z,.075)
 box('Padded headrest',(x,y+.63,.93),(.68,.42,.10),'linen',z,.043)
def pediatric():
 slab('Pediatric clinic courtyard',-W/2,W/2,-D/2,D/2,.055)
 x0,x1,y0,y1=-12.5,-.60,-1.7,7.25
 slab('Main clinical floor',x0,x1,y0,y1,.115,'floor')
 for k in ('ext','wall'):pass
 wall_shell('Pediatric clinic',x0,x1,y0,y1,[(-7.65,-5.65)],3.30,3)
 # Main circulation spine and separate assessment/exam rooms.
 for x in (-8.0,-5.3):doorwall('Clinical room access','y',x,y0+.13,y1-.13,[(-.35,1.25),(4.1,5.65)],'Ground',height=3.30)
 for a,b in ((x0+.13,-8.13),(-5.18,x1-.13)):
  segwall('Clinical room divider','x',2.45,a,b,.08,3.30,.18,'wall','Ground')
 box('Clinical ceiling',(-6.55,2.77,3.44),(11.92,9.0,.10),'ceiling','Roof')
 roof_hip('Original shape salmon tile roof',x0-.23,x1+.23,y0-.23,y1+.23,3.52,5.50)
 # Shaded approach, separate accessible ramp and entrance.
 box('Clinic covered entry',(-6.65,-2.86,2.85),(4.55,2.10,.18),'slate','Exterior',.02)
 for x in(-8.75,-4.55):box('Entry support',(x,-3.77,1.38),(.12,.12,2.76),'white','Exterior',.013,True)
 sign('Clinic name','PEDIATRIC CARE',(-6.65,-1.87,3.06),(math.pi/2,0,0),.24,'Exterior','teal')
 for x in(-10.9,-2.65):tree_guard(x,-4.8,.055)
 bench(-10.9,-.99,'Waiting',2.12,.46,.46,'childblue');bench(-10.9,.37,'Waiting',2.12,.46,.46,'wood')
 table(-10.81,1.62,'Waiting',1.18,.55,.55,'childyellow')
 for j in range(4):box('Play blocks',(-11.15+j*.22,1.60,.63),(.15,.15,.15),'childblue' if j%2 else 'childyellow','Waiting',.018)
 table(-10.9,5.91,'Consultation',1.72,.76,.82,'wood');deskchair(-11.03,4.0,'Consultation')
 for y in(3.35,6.36): shelf(-12.0,y,'Consultation',depth=.31,width=.69)
 for y in(-.28,4.70):exam_cot(-2.82,y,'Exam' if y<0 else 'Observation')
 for y in(1.65,6.35):sink_cabinet(-1.55,y,'Exam' if y<2 else 'Observation')
 drawer_unit(-1.48,-.88,'Exam');drawer_unit(-1.48,3.28,'Observation')
 wall_art(-10.80,2.30,1.76,'WELCOME','Waiting');wall_art(-2.95,2.30,1.75,'CARE','Exam')
 for x,y in((-10.2,.42),(-10.1,4.7),(-3.1,.42),(-3.1,4.7),(-6.6,1.8),(-6.6,5.4)):light_fixture(x,y,'Ground',height=3.27)
 # Source's separate octagonal annex: actual octagonal walls, open front
 # doorway, roof and connected exterior paved path to an educational/play area.
 cx,cy=7.0,2.35;r=4.03;N=8;verts=[(cx+r*math.cos(math.tau*(i+.5)/N),cy+r*math.sin(math.tau*(i+.5)/N)) for i in range(N)]
 plane_mesh('Octagonal annex floor',[(x,y,.115) for x,y in verts],[tuple(range(N))],'floor','Ground')
 for i in range(N):
  a=np.array(verts[i]);b=np.array(verts[(i+1)%N]);mid=(a+b)/2;L=np.linalg.norm(b-a);angle=math.atan2(float(b[1]-a[1]),float(b[0]-a[0]))
  if mid[1]<cy-r*.8: # south edge, clear 1.7m entry
   gap=1.8
   for s in (-1,1):
    t=.5+s*(.25+gap/(4*L));c=a+(b-a)*t
    ob=box('Annex entry side wall',(c[0],c[1],1.70),((L-gap)/2,.22,3.2),'ext','Exterior');ob.rotation_euler.z=angle
    COLL.append(dict(name='Annex entry side wall',zone='Exterior',center=[float(c[0]),float(c[1]),1.70],size=[(L-gap)/2,.22,3.2]))
   ob=box('Annex entry lintel',(mid[0],mid[1],2.77),(gap,.22,.96),'ext','Exterior');ob.rotation_euler.z=angle
   PORTALS.append(dict(name='Annex open doorway',position=[float(mid[0]),float(mid[1]),.115],width=gap,height=2.24))
  else:
   ob=box('Octagonal annex panel',(mid[0],mid[1],1.7),(L,.23,3.2),'ext','Exterior');ob.rotation_euler.z=angle
   # Small AABBs along the actual angled perimeter retain usable path clearance.
   for j in range(7):
    q=a+(b-a)*(j+.5)/7
    COLL.append(dict(name='Annex wall segment',zone='Exterior',center=[float(q[0]),float(q[1]),1.7],size=[abs(float(b[0]-a[0]))/7+.23,abs(float(b[1]-a[1]))/7+.23,3.2]))
 rv=[(cx+(x-cx)*1.055,cy+(y-cy)*1.055,3.39) for x,y in verts]
 top=[(cx+(x-cx)*.40,cy+(y-cy)*.40,4.90) for x,y in verts];vp=rv+top+[(cx,cy,5.70)]
 fs=[(i,(i+1)%N,(i+1)%N+N,i+N) for i in range(N)]+[(i+N,(i+1)%N+N,16) for i in range(N)]
 plane_mesh('Octagonal annex terracotta hipped roof',vp,fs,'roofclay','Roof')
 for i in range(N):beam('Annex roof segmented ridge',rv[i],top[i],.10,'roofclay','Roof')
 table(8.7,2.85,'PlayLearning',1.5,.72,.59,'childyellow')
 bench(5.0,4.88,'PlayLearning',1.54,.48,.46,'childblue')
 for j in range(5):box('Educational toy block',(8.20+j*.22,2.87,.69),(.17,.17,.15),'childblue' if j%2 else 'childyellow','PlayLearning',.016)
 tree_guard(7.9,-4.7,.055);tree_guard(5.8,-4.7,.055);light_fixture(7,2.4,'PlayLearning',height=3.19)
 cams=[{'name':'Exterior','position':[33,-43,27],'target':[0,0,2.1]},{'name':'Waiting','position':[-8.7,-.20,1.62],'target':[-11.0,1.0,.78]},{'name':'Exam','position':[-4.2,1.1,1.63],'target':[-2.72,-.28,.84]},{'name':'Cutaway','position':[0,0,40],'target':[0,0,0],'cutaway':True}]
 rooms={'MainHall':(-6.65,1.0),'Waiting':(-8.95,.5),'Consultation':(-8.85,5.2),'Exam':(-4.5,.7),'Observation':(-4.5,5.0),'AnnexEntry':(7.,-.70),'PlayLearning':(7.,2.7),'Courtyard':(0.,-3.6)}
 finalize('BLD-000818',[W,D],[-6.65,-2.15,.115],rooms,[-14.3,14.3,-11.8,11.8],cams)
def carpentry():
 slab('Carpentry training yard',-W/2,W/2,-D/2,D/2,.055)
 x0,x1,y0,y1=-13.60,4.40,-2.8,6.60
 slab('Woodworking workshop slab',x0,x1,y0,y1,.115,'floor')
 MAT['ext']=MAT['barnwall'];MAT['wall']=MAT['school_wall']
 wall_shell('Timber training workshop',x0,x1,y0,y1,[(-6.4,-3.8)],3.55,5)
 # Distinct clapboard siding with raised clerestory, not a copied school facade.
 for x in (-13.78,4.58):
  for z in np.arange(.30,3.4,.32):
   box('Timber wall trim',(x,(y0+y1)/2,float(z)),(.06,y1-y0,.044),'timber','Exterior')
 for x in np.arange(x0+.26,x1,.72):
  if -6.54<x<-3.66:continue
  box('Vertical workshop front joinery',(float(x),y0-.15,2.75),(.028,.045,1.45),'timber','Exterior')
 # Main workshop pitched roof with daylight clerestory atop.
 roof_hip('Workshop hipped roof',x0-.24,x1+.24,y0-.24,y1+.24,3.84,4.64)
 for x in np.arange(-11.7,2.4,1.55):
  box('Clerestory glazing',(float(x),1.40,4.68),(1.27,.055,.62),'clear_glass','Roof',.008)
  box('Clerestory glazing',(float(x),2.45,4.68),(1.27,.055,.62),'clear_glass','Roof',.008)
  for yy in (1.40,2.45):box('Clerestory mullion',(float(x)-.68,yy,4.68),(.074,.10,.67),'timber','Roof')
 roof_hip('Raised long clerestory cap',-12.2,3.05,1.14,2.72,5.08,5.76)
 # Original front lean-to veranda.
 o=box('Workshop porch pitched canopy',(-5.9,-4.35,2.65),(13.40,2.9,.12),'roofclay','Exterior',.01);o.rotation_euler.x=.12
 for x in(-12.15,-8.0,-3.8,.35):box('Porch timber pillar',(x,-5.46,1.24),(.16,.16,2.48),'timber','Exterior',.018,True)
 sign('Carpentry school lettering','CARPENTRY SCHOOL',(-5.1,y0-.18,3.26),(math.pi/2,0,0),.24,'Exterior','white')
 # Practice benches, safely stored inert hand-tool silhouettes and wood pieces.
 for x in(-10.55,-7.45,-1.20,1.90):
  for y in(-.41,3.18):
   table(x,y,'Workshop',2.1,.84,.88,'wood')
   for d in(-.47,.31):box('Practice timber offcut',(x+d,y+.13,.99),(.61,.19,.12),'barnwall','Workshop',.008)
   box('Bench tool rack',(x+.65,y-.18,.98),(.38,.27,.14),'slate','Workshop',.009)
   carpentry_tools(x,y,'Workshop')
 for x in(-12.3,-9.5,-6.7,-3.9,-1.1,1.7):
  box('Workshop lumber rack',(x,6.02,.68),(1.70,.53,1.24),'timber','LumberStorage',.012,True)
  for j in range(4):box('Stored planks',(x,6.01,.31+j*.16),(1.55,.39,.10),'barnwall','LumberStorage',.004)
 for x,y in((-10.5,1.45),(-6.5,1.45),(-1.1,1.45),(2.0,1.45)):light_fixture(x,y,'Ground',height=3.55)
 # Right masonry classroom annex with independent entry, actual classroom.
 MAT['ext']=MAT['paleplaster'];ax0,ax1,ay0,ay1=4.75,13.80,-2.80,6.18
 slab('Classroom floor',ax0,ax1,ay0,ay1,.115,'floor')
 wall_shell('Masonry teaching annex',ax0,ax1,ay0,ay1,[(8.35,10.15)],3.60,3)
 box('Closed annex ceiling',((ax0+ax1)/2,(ay0+ay1)/2,3.73),(ax1-ax0,ay1-ay0,.13),'ceiling','Roof')
 roof_hip('Annex tiled roof',ax0-.15,ax1+.15,ay0-.15,ay1+.15,3.83,5.01)
 for x in(6.6,9.4,12.05):
  for y in(-.28,2.55):deskchair(x,y,'Classroom',facing=1)
 box('Teacher blackboard',(9.27,5.92,1.70),(4.3,.085,1.42),'chalk','Classroom',.015)
 table(9.30,4.67,'Classroom',1.60,.72,.84,'wood')
 shelf(12.80,5.2,'Classroom',width=.9)
 for x in(7.40,11.1):light_fixture(x,2.0,'Classroom',height=3.54)
 table(9.0,-6.2,'OutdoorDemonstration',2.10,.68,.84,'wood')
 for d in(-.55,.55):box('Outdoor sample plank',(9+d,-6.2,.97),(.63,.27,.14),'barnwall','OutdoorDemonstration',.008)
 cams=[{'name':'Exterior','position':[36,-44,28],'target':[0,0,2.3]},{'name':'Workshop','position':[-5.1,1.10,1.67],'target':[-10.4,3.15,.95]},{'name':'Classroom','position':[9.15,-1.65,1.62],'target':[9.4,4.5,1.28]},{'name':'Cutaway','position':[0,0,42],'target':[0,0,0],'cutaway':True}]
 rooms={'WorkshopAisle':(-5.1,1.2),'PracticeWest':(-10.55,1.2),'PracticeEast':(1.9,1.2),'LumberStorage':(-5.1,5.10),'ClassroomEntry':(9.25,-1.6),'ClassroomAisle':(8.0,1.3),'OutdoorDemonstration':(9.,-7.05)}
 finalize('BLD-000884',[W,D],[-5.1,-3.05,.115],rooms,[-15.3,15.3,-11.8,11.8],cams)
{'orchard_care':orchard,'pediatrics':pediatric,'carpentry_school':carpentry}[arg]()
