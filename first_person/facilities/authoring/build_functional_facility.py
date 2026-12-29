"""Create distinct, selectively enterable facility derivatives for existing OriginFall IDs."""
import sys,os,math
from pathlib import Path
arg=sys.argv[sys.argv.index("--")+1] if "--" in sys.argv else "school"
ids={"school":("PBL-000045_FP_PILOT","school_pilot"),"university":("PBL-000047_FP_PILOT","university_pilot"),"barn":("PBL-000201_FP_PILOT","barn_pilot"),"greenhouse":("PBL-000108_FP_PILOT","greenhouse_pilot")}
os.environ["FACILITY_ID"],os.environ["FACILITY_FOLDER"]=ids[arg]
sys.path.insert(0,str(Path(__file__).resolve().parent))
from facility_common import *
add_materials()
def school():
 MAT["wall"]=MAT["school_wall"];MAT["ext"]=material("School weathered cream plaster",(.72,.54,.31),.84,pattern=((201,168,125),"plaster"))
 MAT["roof"]=material("Red clay school roof",(.38,.13,.06),.72,pattern=((132,72,48),"tile"))
 box("School yard paving",(0,0,.02),(11.3,10,.04),"concrete","Exterior")
 box("Wood parquet classrooms",(0,0,.055),(10.7,8.95,.11),"wood","Ground",coll=True)
 windowwall("School front west","x",-4.52,-5.4,-.95,[(-4.55,-2.75)],"Exterior")
 windowwall("School front east","x",-4.52,.95,5.4,[(2.15,4.0)],"Exterior")
 doorwall("School entry","x",-4.52,-.95,.95,[(-.85,.85)],"Exterior",thick=.25,m="ext")
 for x,s in [(-5.4,"West"),(5.4,"East")]:
  windowwall(s+" school windows","y",x,-4.52,4.52,[(-3.8,-1.7),(1.0,3.2)],"Exterior")
 windowwall("School rear windows","x",4.52,-5.4,5.4,[(-4.3,-2.5),(2.1,4.1)],"Exterior")
 for x,side in [(-.95,"W"),(.95,"E")]:
  doorwall(side+" classroom corridor","y",x,-4.35,4.35,[(-2.95,-1.60),(1.70,3.05)],"Ground")
  x1,x2=(-5.25,-1.0) if x<0 else (1.0,5.25);segwall("Room partition","x",0,x1,x2,.08,3.05,.16,"wall","Ground")
 box("Acoustic ceiling",(0,0,3.14),(10.7,9.05,.12),"ceiling","Roof",coll=False)
 roof_gable("School tiled gable roof",5.5,4.62,3.24,4.92,"Roof")
 for x in (-5.4,5.4):
  box("Roof rain gutter",(x,0,3.24),(.14,9.25,.12),"slate","Exterior",.015)
 for x in (-4.25,4.25):
  box("Window sill exterior",(x,-4.69,.88),(1.54,.18,.09),"white","Exterior",.008)
 box("School entry porch roof",(0,-4.94,2.57),(2.6,1.0,.16),"roof","Exterior",.018)
 for x in (-1.18,1.18):box("Porch support",(x,-5.28,1.25),(.14,.14,2.5),"timber","Exterior",.015)
 box("School sign panel",(0,-4.67,2.94),(3.6,.08,.34),"teal","Exterior",.025)
 sign("School sign","ORIGINFALL  PRIMARY  SCHOOL",(0,-4.72,2.94),(math.pi/2,0,0),.14,"Exterior","white")
 for side in (-1,1):
  zone_name="ClassroomWest" if side<0 else "ClassroomEast"
  # desks sit along outer half of each classroom, leave the door-side aisle clear.
  for xx in (side*3.05,side*4.42):
   for yy in (-3.6,-.95):
    deskchair(xx,yy,zone_name,facing=-1)
  board_y=-.12
  box("Chalkboard",(side*3.25,board_y,1.71),(2.65,.075,1.02),"chalk",zone_name,.014)
  box("Chalkboard rail",(side*3.25,board_y-.055,1.18),(2.66,.15,.055),"wood",zone_name,.009)
  sign("Lesson title","TODAY:  SCIENCE",(side*3.25,board_y-.05,1.83),(math.pi/2,0,0),.13,zone_name,"paper")
  box("Teacher desk",(side*4.60,-.45,.80),(1.08,.63,.08),"wood",zone_name,.03,True)
  light_fixture(side*3.15,-2.4,zone_name)
 for x in (-4.75,-3.4):shelf(x,4.12,"Library",width=1.10)
 deskchair(-3.75,.85,"Library")
 plantpot(-5.0,3.2,"Library")
 deskchair(4.0,3.7,"StaffOffice");shelf(4.6,.52,"StaffOffice",width=.95);plantpot(5.0,3.8,"StaffOffice")
 light_fixture(-3,2.25,"Library");light_fixture(3,2.25,"StaffOffice")
 for y in (-3,0,3):light_fixture(0,y,"Ground")
 rooms={"ClassroomWest":(-1.85,-2.20),"ClassroomEast":(1.85,-2.20),"Library":(-2.05,2.30),"StaffOffice":(2.05,2.30)}
 finalize("PBL-000045",[11.3,10],[0,-4.0,.12],rooms,[-5.15,5.15,-4.35,4.28],[{"name":"Exterior","position":[15,-17,9],"target":[0,0,2.0]},{"name":"Classroom","position":[-1.8,-2.25,1.60],"target":[-4.0,-.25,1.35]},{"name":"Cutaway","position":[0,0,17],"target":[0,0,0],"cutaway":True}])
def university():
 MAT["ext"]=material("Warm campus brick",(.40,.21,.14),.81,pattern=((145,85,66),"concrete"))
 MAT["wall"]=material("Off-white university plaster",(.78,.77,.71),.82,pattern=((211,209,198),"plaster"))
 MAT["roof"]=material("Campus dark copper roof",(.20,.125,.09),.53,.3)
 box("Campus approach",(0,0,.02),(20,16,.04),"concrete","Exterior")
 box("Academic ground floor",(0,0,.055),(19.45,15.4,.11),"floor","Ground",coll=True)
 for side,x1,x2 in [(-1,-9.7,-1.65),(1,1.65,9.7)]:
  windowwall("Campus front wing","x",-7.6,x1,x2,[(x1+.75,x1+2.65),(x2-2.55,x2-.65)],"Exterior")
 doorwall("Campus lobby entrance","x",-7.6,-1.65,1.65,[(-1.5,1.5)],"Exterior",thick=.26,m="ext")
 windowwall("University rear","x",7.6,-9.7,9.7,[(-8.2,-6.0),(-4.3,-2.1),(2.1,4.3),(6.0,8.2)],"Exterior")
 for side in (-1,1):
  windowwall("Academic lateral facade","y",side*9.7,-7.6,7.6,[(-6.6,-4.5),(-2.8,-.7),(1.4,3.5),(5.0,7.0)],"Exterior")
  doorwall("Academic corridor rooms","y",side*1.55,-7.4,7.4,[(-5.25,-3.55),(3.3,5.0)],"Ground")
  x1,x2=(-9.55,-1.65) if side<0 else (1.65,9.55);segwall("Academic cross wall","x",.0,x1,x2,.08,3.05,.18,"wall","Ground")
 box("Academic upper closed slab",(0,0,3.16),(19.5,15.25,.15),"ceiling","Roof")
 # Low/high campus volumes; locked upper envelope only.
 for x1,x2,top in [(-9.7,-2.0,5.95),(-2.0,2.0,7.45),(2.0,9.7,5.95)]:
  height=top-3.18
  for y in (-7.6,7.6):box("Upper campus brick wall",((x1+x2)/2,y,3.18+height/2),(x2-x1,.24,height),"ext","Roof")
  for x in (x1,x2):box("Upper campus side",(x,0,3.18+height/2),(.24,15.2,height),"ext","Roof")
  box("Copper campus roof",((x1+x2)/2,0,top),(x2-x1+.15,15.35,.18),"roof","Roof",.02)
  for x in np.arange(x1+.9,x2-.5,1.8):
   for y in (-7.75,7.75):
    box("Academic glazing",(float(x),y,4.52),(1.2,.04,1.34),"glass","Roof",.01)
    for dx in (-.61,0,.61):box("Window vertical frame",(float(x)+dx,y,4.52),(.045,.08,1.45),"slate","Roof")
 box("Academic portal canopy",(0,-7.8,2.75),(4.6,1.4,.16),"roof","Exterior",.025)
 sign("University sign","ORIGINFALL  UNIVERSITY",(0,-7.78,3.05),(math.pi/2,0,0),.23,"Exterior","white")
 # Lecture room with actual rows and central/side aisles.
 for x in (-7.8,-6.0,-4.2):
  for y in (-5.65,-3.75,-1.8):deskchair(x,y,"LectureHall",facing=-1)
 box("Lectern",(-7.7,-.72,.65),(.65,.53,1.15),"wood","LectureHall",.025,True)
 box("Presentation board",(-5.9,-.12,1.72),(4.0,.09,1.45),"chalk","LectureHall",.015)
 for y in (-5.2,-2.6):light_fixture(-5.8,y,"LectureHall")
 for x in (5.4,7.8):
  for y in (-6.1,-2.4):deskchair(x,y,"Library")
 for x in (4.1,5.6,7.1,8.6):shelf(x,-.3,"Library",width=1.13)
 plantpot(9.0,-6.7,"Library")
 light_fixture(5.5,-4,"Library")
 for x in (-7.7,-5.6):
  for y in (2.0,5.4):deskchair(x,y,"Seminar")
 box("Seminar board",(-6.5,7.42,1.68),(3.0,.08,1.20),"white","Seminar")
 light_fixture(-5.6,4.5,"Seminar")
 for x in (5.2,7.7):
  box("Laboratory teaching workbench",(x,4.3,.91),(1.8,1.1,.09),"white","TeachingLab",.028,True)
  for dx in (-.75,.75):box("Bench legs",(x+dx,4.3,.46),(.10,.93,.85),"slate","TeachingLab",.01)
  # Inert scenic microscopy and sample trays, no chemistry or hazardous procedure.
  box("Instrument housing",(x+.4,4.3,1.12),(.32,.25,.32),"slate","TeachingLab",.025)
  cyl("Instrument eyepiece",(x+.4,4.3,1.33),.045,.12,"black","TeachingLab",18)
 for x in (4.3,6.2,8.1):shelf(x,7.1,"TeachingLab",width=1.25)
 light_fixture(6.5,4.2,"TeachingLab")
 for y in (-5,-2,1,4,6):light_fixture(0,y,"Ground")
 rooms={"LectureHall":(-2.65,-4.3),"Library":(2.65,-4.3),"Seminar":(-2.65,4.1),"TeachingLab":(2.65,4.1)}
 finalize("PBL-000047",[20,16],[0,-7.0,.12],rooms,[-9.35,9.35,-7.35,7.25],[{"name":"Exterior","position":[26,-27,14],"target":[0,0,3.2]},{"name":"LectureHall","position":[-2.65,-4.3,1.65],"target":[-7,-.25,1.25]},{"name":"Library","position":[2.65,-4.3,1.65],"target":[8.4,-1.0,1.25]},{"name":"Cutaway","position":[0,0,25],"target":[0,0,0],"cutaway":True}],[0],[1,2])
def barn():
 MAT["ext"]=MAT["barnwall"];MAT["wall"]=MAT["timber"];MAT["roof"]=material("Weathered galvanized farm roof",(.31,.32,.29),.67,.45)
 box("Farmyard base",(0,0,.02),(12.2,9.6,.04),"earth","Exterior")
 box("Barn concrete feed aisle",(0,0,.055),(11.7,9.05,.11),"concrete","Ground",coll=True)
 # Timber boarding on three sides, open double entrance.
 doorwall("Barn front entrance","x",-4.5,-5.8,5.8,[(-1.5,1.5)],"Exterior",thick=.20,m="barnwall")
 windowwall("Barn rear ventilation","x",4.5,-5.8,5.8,[(-4.8,-3.2),(3.2,4.8)],"Exterior",height=3.05,thick=.20)
 for x in (-5.8,5.8):
  windowwall("Barn side ventilation","y",x,-4.5,4.5,[(-3.7,-2.0),(-.8,.8),(2.0,3.7)],"Exterior",height=3.05,thick=.20)
  for y in np.linspace(-4.25,4.25,6):box("Exposed timber post",(x,y,1.60),(.18,.18,3.15),"timber","Exterior",.018)
 roof_gable("Corrugated barn roof",5.9,4.6,3.22,4.70,"Roof","roof")
 for yy in (-4.3,-1.4,1.4,4.3):
  beam("Timber tie beam",(-5.65,yy,3.17),(5.65,yy,3.17),.18,"timber","Roof")
  for side in (-1,1):beam("Rafter",(0,yy,4.62),(side*5.65,yy,3.17),.13,"timber","Roof")
 # Feed lane 2.8 m wide, accessible livestock stalls at side openings.
 for side in (-1,1):
  n="WestStalls" if side<0 else "EastStalls"
  for y in (-2.45,.5,3.0):
   box("Stall bedding",(side*4.15,y,.13),(2.65,1.7,.14),"straw",n,.035)
   box("Feed trough",(side*3.1,y,.48),(.62,1.4,.62),"timber",n,.055,True)
   box("Trough inner shadow",(side*3.1,y,.80),(.39,1.15,.035),"earth",n,.02)
  for y in (-3.65,-.95,1.8,4.3):
   for x in (side*1.70,side*5.40):box("Stall fence post",(x,y,.85),(.13,.13,1.6),"timber",n,.012,True)
   for zz in (.5,1.1):box("Stall partition rail",(side*3.55,y,zz),(3.75,.10,.12),"timber",n,.012,True)
  # Open front gates leave each pen approachable; gate rails visible beside them.
  for y in (-3.30,-.60,2.15):
   box("Open stall gate rail",(side*1.73,y,.78),(.1,.67,.11),"timber",n,.008)
 # Farm props: hoses, buckets, hay stock and watering point.
 for x in (-4.8,-3.65):
  for y in (3.75,):
   box("Baled hay",(x,y,.55),(1.03,.70,.80),"straw","Storage",.045,True)
   for dx in (-.26,.26):box("Hay binding",(x+dx,y,.965),(.035,.72,.025),"slate","Storage",.003)
 cyl("Water bucket",(5.1,3.9,.32),.29,.48,"slate","EastStalls",24,coll=True)
 cyl("Water tank trough",(5.1,3.9,.57),.25,.02,"glass","EastStalls",24)
 for yy in (-3.2,0,3.2):box("Barn lamp",(0,yy,3.0),(.45,.30,.07),"light","Ground",.015)
 sign("Farm plaque","CATTLE BARN",(0,-4.66,2.72),(math.pi/2,0,0),.24,"Exterior","white")
 rooms={"FeedLane":(0,0),"WestStalls":(-2.15,-2.4),"EastStalls":(2.15,-2.4),"StorageAccess":(-2.2,3.2)}
 finalize("PBL-000201",[12.2,9.6],[0,-4.15,.12],rooms,[-5.55,5.55,-4.35,4.2],[{"name":"Exterior","position":[17,-18,10],"target":[0,0,2.0]},{"name":"FeedLane","position":[0,-4.0,1.65],"target":[0,3.2,1.1]},{"name":"Cutaway","position":[0,0,18],"target":[0,0,0],"cutaway":True}])
def greenhouse():
 box("Garden base",(0,0,.025),(8.5,5.9,.05),"earth","Exterior")
 box("Greenhouse aisle slab",(0,0,.065),(8.15,5.55,.13),"concrete","Ground",coll=True)
 # Actual translucent framed envelope; keep entrance open and reserve central aisle.
 for side in (-1,1):
  x=side*4.08
  for yy in np.arange(-2.68,2.8,1.10):
   box("Greenhouse upright",(x,float(yy),1.20),(.075,.075,2.40),"slate","Exterior",.008,True)
  box("Side glazing",(x,0,1.24),(.025,5.55,2.2),"polyglass","Exterior",coll=True)
  for zz in (.14,.80,1.55,2.4):box("Side mullion",(x,0,zz),(.07,5.55,.065),"slate","Exterior")
 for y in (-2.72,2.72):
  if y<0:
   for x1,x2 in [(-4.08,-.8),(.8,4.08)]:
    box("Front glazing side",((x1+x2)/2,y,1.25),(x2-x1,.025,2.2),"polyglass","Exterior",coll=True)
    for x in (x1,x2):box("Front entry frame",(x,y,1.20),(.075,.075,2.4),"slate","Exterior",.008)
   box("Door top transom",(0,y,2.27),(1.60,.075,.22),"slate","Exterior",.006)
   PORTALS.append({"name":"GreenhouseEntry","position":[0,y,.13],"width":1.60,"height":2.15})
  else:box("Rear greenhouse glazing",(0,y,1.25),(8.16,.025,2.20),"polyglass","Exterior",coll=True)
  for x in np.arange(-4.05,4.1,1.10):
   if y<0 and abs(x)<.8:continue
   box("Facade mullion",(float(x),y,1.20),(.075,.075,2.40),"slate","Exterior",.006)
 roof_gable("Glass greenhouse roof",4.10,2.76,2.42,3.55,"Roof","polyglass",True)
 for y in np.arange(-2.65,2.8,.92):
  for side in (-1,1):beam("Pitched greenhouse truss",(side*4.08,float(y),2.42),(0,float(y),3.55),.075,"slate","Roof")
 for side in (-1,1):
  for x in (side*2.40,):
   for y in (-1.35,1.35):
    z="WestBeds" if side<0 else "EastBeds"
    box("Raised bed planter",(x,y,.42),(2.45,1.80,.57),"timber",z,.035,True)
    box("Growing soil",(x,y,.73),(2.33,1.70,.05),"earth",z,.02)
    for dx in (-.82,-.40,.0,.40,.82):
     for dy in (-.52,0,.52):
      for i in range(7):
       theta=i*math.tau/7+dx*.7+dy
       length=.185+.04*math.sin(i*2.3+dx);width=.052+.015*math.cos(i+dy)
       verts=[(x+dx,y+dy,.77)];faces=[]
       # Curved lanceolate leaf with a raised midrib and gently bent tip.
       for j in range(1,7):
        t=j/7;r=t*length;w=width*math.sin(math.pi*t);zz=.77+.14*math.sin(math.pi*t*.75)
        for side2 in (-1,0,1):
         verts.append((x+dx+r*math.cos(theta)-side2*w*math.sin(theta),y+dy+r*math.sin(theta)+side2*w*math.cos(theta),zz+(.011 if side2==0 else -.008)))
       verts.append((x+dx+length*math.cos(theta),y+dy+length*math.sin(theta),.87))
       faces.extend([(0,1,2),(0,2,3)])
       for j in range(5):
        a=1+j*3;b=a+3;faces.extend([(a,b,b+1,a+1),(a+1,b+1,b+2,a+2)])
       a=16;faces.extend([(a,len(verts)-1,a+1),(a+1,len(verts)-1,a+2)])
       msh=bpy.data.meshes.new("Lanceolate leaf geometry");msh.from_pydata(verts,[],faces);msh.update()
       o=bpy.data.objects.new("Vegetable rosette leaf",msh);zone(z).objects.link(o);o.data.materials.append(MAT["green"]);o["zone"]=z
       for q in msh.polygons:q.use_smooth=True
    for dx in (-1.0,1.0):box("Irrigation drip line",(x+dx,y,.77),(.023,1.65,.021),"black",z,.003)
 for y in (-2.4,2.4):box("Central aisle threshold",(0,y,.14),(1.4,.07,.035),"slate","Ground",.004)
 sign("Greenhouse entry sign","CULTIVATION",(0,-2.79,2.40),(math.pi/2,0,0),.17,"Exterior","teal")
 rooms={"CentralAisle":(0,0),"WestBedAccess":(-.65,-1.0),"EastBedAccess":(.65,1.0),"RearAccess":(0,2.25)}
 finalize("PBL-000108",[8.5,5.9],[0,-2.45,.15],rooms,[-3.9,3.9,-2.58,2.58],[{"name":"Exterior","position":[12,-13,8],"target":[0,0,1.5]},{"name":"CultivationAisle","position":[0,-2.40,1.65],"target":[0,1.9,1.1]},{"name":"Cutaway","position":[0,0,12],"target":[0,0,0],"cutaway":True}])
{"school":school,"university":university,"barn":barn,"greenhouse":greenhouse}[arg]()
