"""Original first-person functional facility candidates, no story buildings or ordinary homes."""
import os,sys,math
from pathlib import Path
arg=sys.argv[sys.argv.index("--")+1]
spec={"biomedical":("BLD-006756_FP_PILOT","biomedical_pilot",27.,22.),"boarding":("BLD-003026_FP_PILOT","boarding_pilot",23.,19.),"dairy":("PBL-000024_FP_PILOT","dairy_pilot",12.15,8.55),"orchard":("PBL-000110_FP_PILOT","orchard_pilot",9.05,7.05)}
ID,FOLDER,W,D=spec[arg];os.environ["FACILITY_ID"]=ID;os.environ["FACILITY_FOLDER"]=FOLDER
sys.path.insert(0,str(Path(__file__).resolve().parent))
from facility_common import *
add_materials()
MAT["composite"]=material("Clean white composite countertops",(.70,.72,.71),.38,.04)
def seat(name,x,y,z,mat="blue",facing=1):
 box(name+" upholstered seat",(x,y,.46),(.52,.52,.12),mat,z,.03,True)
 box(name+" back",(x,y+.24*facing,.78),(.52,.09,.55),mat,z,.02)
 for dx in (-.2,.2):
  for dy in (-.18,.18):box("Chair leg",(x+dx,y+dy,.21),(.045,.045,.42),"slate",z,.005)
def bed(x,y,z,medical=True):
 box("Bed plinth frame",(x,y,.27),(1.02,2.13,.18),"slate" if medical else "timber",z,.025,True)
 for signx in (-1,1):
  box("Bed side rail",(x+signx*.52,y,.43),(.06,2.08,.11),"white" if medical else "wood",z,.012)
 box("Mattress",(x,y,.51),(1.01,2.04,.20),"linen",z,.04,True)
 box("Blanket",(x,y+.33,.63),(1.02,1.20,.075),"blue" if medical else "teal",z,.026)
 box("Pillow",(x,y-.72,.66),(.72,.41,.13),"linen",z,.035)
 box("Headboard",(x,y-1.06,.60),(1.13,.08,.77),"white" if medical else "timber",z,.02,True)
 if medical:
  for xx in (x-.43,x+.43):
   for yy in (y-.82,y+.82):cyl("Bed caster",(xx,yy,.10),.055,.055,"black",z,12,rot=(math.pi/2,0,0))
def counter(x,y,w,d,z,label=None):
 box("Casework cabinet",(x,y,.44),(w,d,.86),"white",z,.013,True)
 box("Solid counter surface",(x,y,.90),(w+.09,d+.08,.075),("steel" if arg=="dairy" else "wood" if arg=="orchard" else "composite"),z,.018)
 for xx in np.arange(x-w/2+.28,x+w/2,.48):
  box("Drawer pull",(float(xx),y-d/2-.015,.72),(.22,.025,.032),"slate",z,.004)
 if label:sign("Cabinet label",label,(x,y-d/2-.018,.59),(math.pi/2,0,0),.07,z,"teal")
def display(x,y,z,base=.96):
 box("Screen foot",(x,y,base+.04),(.32,.27,.065),"slate",z,.005)
 box("Display stem",(x,y,base+.19),(.05,.06,.27),"slate",z,.004)
 box("Display monitor",(x,y,base+.44),(.48,.065,.30),"slate",z,.013)
 box("Screen glass",(x,y-.036,base+.44),(.43,.013,.25),"glass",z,.004)
 for i in range(4):box("Status line",(x-.10,y-.044,base+.50-i*.045),(.18-.023*i,.004,.012),"light",z)
def instrument(x,y,z):
 box("Inert laboratory instrument",(x,y,1.18),(.64,.52,.49),"white",z,.025)
 box("Instrument tinted door",(x,y-.267,1.18),(.49,.027,.32),"glass",z,.008)
 box("Instrument status strip",(x,y-.285,1.36),(.29,.012,.032),"teal",z,.004)
 for i in range(3):cyl("Instrument button",(x-.16+i*.08,y-.285,1.04),.018,.01,"slate",z,12,rot=(math.pi/2,0,0))
def microscope(x,y,z):
 box("Microscope weighted base",(x,y,1.00),(.37,.28,.09),"slate",z,.012)
 beam("Microscope curved-arm visual",(x+.12,y+.07,1.04),(x+.12,y+.07,1.43),.085,"white",z)
 box("Optical stage",(x,y,1.18),(.25,.24,.035),"slate",z,.007)
 cyl("Lens housing",(x,y,1.37),.068,.21,"white",z,24,rot=(.37,0,0))
 cyl("Black eyecup",(x,y-.052,1.49),.047,.07,"black",z,18,rot=(.37,0,0))
 box("Inert glass slide",(x,y,1.21),(.14,.08,.016),"clear_glass",z)
def wall_panel(x,y,z,label,side):
 box("Wall-mounted reference frame",(x,y,1.62),(.055,.70,.88),"slate",z,.008)
 box("Wall-mounted reference card",(x+.035*side,y,1.62),(.01,.62,.78),"paper",z)
 sign("Reference card title",label,(x+.045*side,y,1.88),(math.pi/2,0,math.pi/2*side),.09,z,"teal")
 for i in range(4):box("Printed graphic line",(x+.045*side,y,1.70-i*.11),(.008,.43-.03*i,.022),"teal",z)
def doorsign(name,x,y,z,side):
 box("Room marker",(x,y,2.4),(.075,.95,.20),"teal",z,.008)
 sign("Room signage",name,(x+.044*side,y,2.4),(math.pi/2,0,math.pi/2*side),.105,z,"white")
def facade(W,D,entry_w,side_windows=True):
 x0=W/2-.22;y0=D/2-.22
 box("Foundation and paved apron",(0,0,.025),(W,D,.05),"concrete","Exterior")
 box("Ground floor surface",(0,0,.06),(W-.55,D-.50,.12),"floor","Ground",coll=True)
 for xa,xb in [(-x0,-entry_w/2),(entry_w/2,x0)]:
  n=max(1,int((xb-xa)/3.8));wins=[]
  for i in range(n):
   a=xa+(xb-xa)*i/n+.55;b=xa+(xb-xa)*(i+1)/n-.55
   if b-a>.6:wins.append((a,b))
  windowwall("Front facade","x",-y0,xa,xb,wins,"Exterior")
 doorwall("Public entry","x",-y0,-entry_w/2,entry_w/2,[(-entry_w/2+.10,entry_w/2-.10)],"Exterior",thick=.26,m="ext")
 for xx in (-x0,x0):
  n=max(1,int(D/4.3));wins=[(-y0+(2*y0)*i/n+.48,-y0+(2*y0)*(i+1)/n-.48) for i in range(n)] if side_windows else []
  windowwall("Lateral facade","y",xx,-y0,y0,wins,"Exterior")
 n=max(1,int(W/4.8));wins=[(-x0+2*x0*i/n+.55,-x0+2*x0*(i+1)/n-.55) for i in range(n)]
 windowwall("Back facade","x",y0,-x0,x0,wins,"Exterior")
 return x0,y0
def corridors(x0,y0,hall,sections):
 # Doorways have at least 1.25m clear width and separate wall collision bounds.
 for side in (-1,1):
  for i,(lo,hi) in enumerate(sections):
   c=(lo+hi)/2
   doorwall("Room corridor "+str(side)+" "+str(i),"y",side*hall,lo,hi,[(c-.80,c+.80)],"Ground")
   if i:
    xa,xb=(-x0+.12,-hall) if side<0 else (hall,x0-.12)
    segwall("Cross partition","x",lo,xa,xb,.08,3.05,.17,"wall","Ground")
def upper_shell(W,D,levels,style="hospital"):
 # Upper floors deliberately closed: only selected functional ground rooms.
 box("Closed ceiling slab",(0,0,3.19),(W-.45,D-.45,.18),"ceiling","Roof")
 for l in range(levels):
  z=3.30+l*2.92;top=z+2.92
  # Distinct stepped footprint, solid envelope and actual facade divisions.
  w=W-.65-1.45*l;d=D-.62-1.1*l
  box("Upper slab "+str(l),(0,0,top),(w+.16,d+.16,.19),"roof","Roof",.018)
  for y in (-d/2,d/2):
   box("Upper solid wall",(0,y,z+1.43),(w,.22,2.86),"ext","Roof")
   for x in np.arange(-w/2+.8,w/2-.4,1.65):
    box("Upper glazed pane",(float(x),y+math.copysign(.126,y),z+1.44),(1.20,.036,1.64),"glass","Roof",.008)
    box("Vertical facade mullion",(float(x)-.62,y+math.copysign(.15,y),z+1.44),(.05,.07,1.75),"slate","Roof",.004)
   box("Horizontal sun shade",(0,y+math.copysign(.29,y),z+2.44),(w,.50,.09),"slate","Roof",.009)
  for x in (-w/2,w/2):
   box("Upper side wall",(x,0,z+1.43),(.22,d,2.86),"ext","Roof")
   for y in np.arange(-d/2+.95,d/2-.4,2.2):box("Side glazing",(x+math.copysign(.126,x),float(y),z+1.44),(.036,1.62,1.54),"glass","Roof",.006)
 for x in (-W*.29,W*.29):
  box("Roof HVAC housing",(x,D*.24,3.30+levels*2.92+.50),(1.65,1.35,.90),"slate","Roof",.025)
  for i in range(7):box("Vent fins",(x-.63+i*.21,D*.24-.70,3.30+levels*2.92+.52),(.09,.055,.64),"white","Roof",.004)
def biomedical():
 x0,y0=facade(W,D,3.9);hall=1.90
 sections=[(-y0+.14,-3.62),(-3.62,3.65),(3.65,y0-.13)]
 corridors(x0,y0,hall,sections);upper_shell(W,D,2)
 # Advanced medical campus identity: two-storey central glazed atrium, framed
 # facade fins, parapet and mechanically legible rooftop plant.
 for x in (-3.15,-1.57,0,1.57,3.15):
  box("Atrium mullion",(x,-y0-.030,6.22),(.105,.14,5.72),"slate","Roof",.01)
 for l in range(2):
  for x in (-2.34,-.78,.78,2.34):
   box("Atrium blue glazing",(x,-y0-.045,4.72+l*2.88),(1.47,.06,2.70),"glass","Roof",.008)
  box("Atrium transom",(0,-y0-.095,3.3+l*2.88),(6.40,.11,.085),"white","Roof",.008)
 box("Atrium roof cornice",(0,-y0+.38,9.10),(6.8,1.02,.17),"roof","Roof",.02)
 for side in (-1,1):
  for x in (side*4.5,side*7.6,side*10.7):
   box("Vertical facade shading fin",(x,-y0-.045,6.15),(.105,.49,5.62),"slate","Roof",.009)
 for side in (-1,1):
  for y in (side*(D/2-1.18),):box("Roof parapet",(0,y,9.36),(W-3.45,.18,.54),"white","Roof",.02)
  box("Roof parapet side",(side*(W/2-1.58),0,9.36),(.19,D-2.4,.54),"white","Roof",.02)
 # Separate emergency access markings are scenery, no game service claims.
 box("Walkway teal strip",(0,-y0+.72,.128),(1.85,1.27,.013),"teal","Exterior")
 box("Cantilever entry canopy",(0,-y0+.05,2.79),(5.6,1.6,.18),"roof","Exterior",.025)
 box("Research hospital emblem",(0,-y0-.17,3.07),(5,.10,.36),"teal","Exterior",.015)
 sign("Facility sign","BIOMEDICAL RESEARCH HOSPITAL",(0,-y0-.235,3.07),(math.pi/2,0,0),.18,"Exterior","white")
 # Original layout: public-facing exam, reception; sterile sample/imaging rooms
 # separate from research & records. All scientific machinery is scenery.
 room_names=["OutpatientExam","SampleReception","ImagingSuite","ResearchLab","ClinicalObservation","RecordsAndStaff"]
 rooms={};cameras=[{"name":"Exterior","position":[36,-39,22],"target":[0,0,4.5]}]
 for side,names in [(-1,room_names[:3]),(1,room_names[3:])]:
  for i,(lo,hi) in enumerate(sections):
   z=names[i];cy=(lo+hi)/2;rooms[z]=(side*3.0,cy)
   doorsign(z.replace("And"," & "),side*(hall-.06),cy,z,-side)
   for y in (cy-1.45,cy+1.45):
    light_fixture(side*7.1,y,z)
   # Floor/room identifiers and skirting add close-range room differentiation.
   box("Room threshold marking",(side*(hall+.22),cy,.129),(.34,1.50,.012),"teal",z)
   for y in (lo+.12,hi-.12):
    box("Protective wall trim",(side*7.51,y,.22),(10.9,.05,.13),"slate",z)
   if z=="OutpatientExam":
    for x in (-10.8,-7.8):
     bed(x,cy,z);counter(x+.90,cy-1.0,.72,.60,z);display(x+.90,cy-1.0,z)
    counter(-12.48,cy-1.85,1.1,.57,z);display(-12.48,cy-1.85,z)
    seat("Exam visitor", -5.7,cy+1.6,z)
    # Freestanding privacy partition placed outside the verified route.
    box("Privacy screen base",(-11.7,cy+1.95,.15),(1.85,.48,.12),"slate",z,.012)
    for x in (-12.5,-10.9):box("Privacy screen frame",(x,cy+1.95,1.0),(.065,.065,1.72),"slate",z,.009)
    box("Washable privacy textile",(-11.7,cy+1.95,1.14),(1.64,.045,1.40),"blue",z,.012)
    wall_panel(-x0+.16,cy,z,"EXAMINATION",1)
   elif z=="SampleReception":
    for y in (cy-1.65,cy+1.60):counter(-10.4,y,3.7,.85,z,"Specimen intake");instrument(-11.3,y,z);instrument(-9.9,y,z)
    box("Circular sample transfer cabinet",(-12.2,cy,.91),(1.15,1.1,1.75),"white",z,.03,True)
   elif z=="ImagingSuite":
    box("Imaging platform",(-9.15,cy,.36),(4.7,1.25,.65),"white",z,.08,True)
    # Broad inert scanner shell, a true annular mesh, not an equipment design.
    bpy.ops.mesh.primitive_torus_add(major_segments=48,minor_segments=12,location=(-9.6,cy,1.30),rotation=(math.pi/2,0,0),major_radius=1.0,minor_radius=.19)
    o=bpy.context.object;o.name="Imaging scanner scenic ring";o.data.materials.append(MAT["white"]);move(o,z)
    box("Scanner support",(-9.6,cy,.61),(2.2,.64,1.22),"slate",z,.04,True)
    counter(-12.4,cy+1.8,1.4,.70,z);display(-12.4,cy+1.8,z)
   elif z=="ResearchLab":
    for y in (cy-1.5,cy+1.6):
     counter(9.2,y,4.6,1.0,z,"Research workbench")
     for xx in (7.7,10.5):instrument(xx,y,z)
     microscope(9.0,y,z)
     for xx in (7.5,10.2):seat("Lab stool",xx,y-.68 if y>cy else y+.68,z,"slate",1 if y>cy else -1)
    counter(12.35,cy,.72,2.20,z)
    wall_panel(x0-.16,cy,z,"RESEARCH", -1)
   elif z=="ClinicalObservation":
    for x in (7.3,10.6):
     bed(x,cy-.45,z);counter(x+.9,cy+1.0,.8,.60,z);display(x+.9,cy+1.0,z)
   else:
    for x in (7.2,8.8,10.4,12.0):shelf(x,hi-.50,z,width=1.18)
    deskchair(10.5,cy-1.05,z);deskchair(7.5,cy+1.1,z)
    plantpot(12.3,lo+.60,z)
   cameras.append({"name":z,"position":[side*3.1,cy-.02,1.62],"target":[side*10.,cy,1.25]})
 # corridor is continuous and clear; benches only inside rooms.
 for y in (-8,-5,-2,1,4,7,9):light_fixture(0,y,"Ground")
 rooms["PublicLobby"]=(0,-8.75)
 wall_panel(hall-.12,-8.95,"Ground","RECEPTION",-1)
 cameras.append({"name":"Cutaway","position":[0,0,34],"target":[0,0,0],"cutaway":True})
 finalize("BLD-006756",[W,D],[0,-y0+.55,.12],rooms,[-x0+.14,x0-.14,-y0+.11,y0-.11],cameras,[0],[1,2])
def boarding():
 MAT["wall"]=MAT["school_wall"];MAT["ext"]=material("Warm campus brick",(.40,.21,.14),.81,pattern=((145,85,66),"concrete"));x0,y0=facade(W,D,3.45);hall=1.65
 sections=[(-y0+.1,-3.15),(-3.15,3.15),(3.15,y0-.1)]
 corridors(x0,y0,hall,sections)
 # Distinct warm-clad residential education building, still a functional school.
 MAT["roof"]=material("School dark copper roof",(.12,.19,.18),.55,.20)
 upper_shell(W,D,1)
 # Warm traditional education architecture, unlike the biomedical flat roof.
 MAT["roof"]=material("Red clay school roof",(.38,.13,.06),.72,pattern=((132,72,48),"tile"))
 roof_gable("Boarding school tiled roof",W/2-.42,D/2-.40,6.25,8.08,"Roof")
 for x in (-7.0,7.0):
  box("Campus brick chimney",(x,D*.16,7.39),(.63,.58,1.73),"ext","Roof",.02)
  box("Chimney coping",(x,D*.16,8.28),(.76,.71,.12),"white","Roof",.012)
 for x in (-7.4,0,7.4):
  box("Stone window sill",(x,-y0-.07,3.20),(2.2,.19,.09),"white","Exterior",.01)
 for side in (-1,1):
  box("Front doorway pilaster",(side*1.82,-y0-.08,1.46),(.25,.23,2.85),"white","Exterior",.012)
 
 box("Boarding school porch",(0,-y0+.04,2.67),(5.3,1.42,.17),"roof","Exterior",.022)
 sign("School sign","ORIGINFALL BOARDING SCHOOL",(0,-y0-.15,3.13),(math.pi/2,0,0),.22,"Exterior","white")
 for x in (-2.3,2.3):box("Porch column",(x,-y0-.53,1.3),(.14,.14,2.64),"timber","Exterior",.012)
 rooms={};cameras=[{"name":"Exterior","position":[30,-34,15],"target":[0,0,3.3]}]
 for side,names in [(-1,["Classroom","StudyLibrary","DormitoryWest"]),(1,["DiningHall","StaffCare","DormitoryEast"])]:
  for i,(lo,hi) in enumerate(sections):
   z=names[i];cy=(lo+hi)/2;rooms[z]=(side*2.7,cy)
   doorsign(z,side*(hall-.06),cy,z,-side)
   for y in (cy-1.4,cy+1.4):light_fixture(side*6.0,y,z)
   if z=="Classroom":
    for x in (-9.0,-7.3,-5.5):
     for y in (cy-1.5,cy+.5):deskchair(x,y,z,facing=-1)
    box("Class teaching board",(-7.6,hi-.11,1.61),(4.4,.10,1.12),"chalk",z,.014)
    sign("Class lesson","HISTORY  •  GEOGRAPHY",( -7.6,hi-.17,1.75),(math.pi/2,0,0),.18,z,"paper")
   elif z=="StudyLibrary":
    for x in (-9.6,-8.05,-6.5,-4.95):shelf(x,hi-.46,z,width=1.32)
    for x in (-8.8,-6.7):deskchair(x,cy-1.22,z)
   elif z.startswith("Dormitory"):
    # Non-story dormitory spaces, normal beds and lockers; no personal scenes.
    for y in (cy-1.35,cy+1.35):
     for x in (side*7.2,side*9.15):bed(x,y,z,medical=False)
    for y in (lo+.4,hi-.4):counter(side*10.3,y,.78,.68,z,"Locker")
   elif z=="DiningHall":
    for y in (cy-1.52,cy+1.5):
     for x in (6.3,8.7):
      box("Dining table",(x,y,.76),(1.75,.91,.075),"wood",z,.02,True)
      for dx in (-.56,.56):
       for dy in (-.69,.69):seat("Dining chair",x+dx,y+dy,z,"wood",1 if dy>0 else -1)
    counter(10.0,lo+.6,1.45,.75,z,"Meal service")
   else:
    deskchair(8.6,cy-1.35,z);shelf(10.0,hi-.47,z,width=1.20);bed(10.0,cy+.2,z);plantpot(10.5,lo+.4,z)
   cameras.append({"name":z,"position":[side*2.85,cy,1.63],"target":[side*8.4,cy,1.25]})
 for y in (-7,-4,-1,2,5,8):light_fixture(0,y,"Ground")
 rooms["EntryHall"]=(0,-y0+.8);cameras.append({"name":"Cutaway","position":[0,0,30],"target":[0,0,0],"cutaway":True})
 finalize("BLD-003026",[W,D],[0,-y0+.55,.12],rooms,[-x0+.14,x0-.14,-y0+.11,y0-.11],cameras,[0],[1])
def dairy():
 MAT["steel"]=material("Satin stainless dairy vessel",(.68,.71,.73),.29,.88)
 MAT["rubber"]=material("Black sanitary seals",(.024,.027,.027),.83)
 x0,y0=facade(W,D,2.4);hall=1.20
 # Single main sanitary work hall and two clearly separated storage/service rooms.
 doorwall("Wash room division","y",-hall,-y0+.12,y0-.13,[(-2.65,-1.15),(1.10,2.58)],"Ground")
 doorwall("Processing room division","y",hall,-y0+.12,y0-.13,[(-1.0,.65)],"Ground")
 segwall("Wash/storage partition","x",0,-x0+.12,-hall,.08,3.05,.16,"wall","Ground")
 box("Closed industrial ceiling",(0,0,3.14),(W-.45,D-.45,.13),"ceiling","Roof")
 MAT["roof"]=material("Dairy corrugated metal",(.37,.42,.42),.54,.25);roof_gable("Dairy plant gable",x0+.06,y0+.06,3.25,4.55,"Roof")
 box("Dairy sign panel",(0,-y0-.14,2.86),(3.5,.09,.31),"teal","Exterior",.016);sign("Dairy sign","DAIRY PROCESSING",(0,-y0-.19,2.86),(math.pi/2,0,0),.16,"Exterior","white")
 for x in (-x0+.28,x0-.28):box("Rain gutter",(x,0,3.23),(.13,D-.35,.10),"slate","Exterior",.008)
 for y in (-2.45,.8,2.65):
  # Inert stainless tanks, pipes and filling equipment for visual role only.
  cyl("Milk tank",(4.15,y,1.08),.66,1.77,"steel","ProcessHall",48,coll=True)
  for zz in (.27,1.89):cyl("Weld seam collar",(4.15,y,zz),.665,.036,"steel","ProcessHall",48)
  cyl("Gasket band",(4.15,y,1.965),.651,.028,"rubber","ProcessHall",48)
  cyl("Tank top dome",(4.15,y,2.01),.61,.14,"steel","ProcessHall",48)
  cyl("Inspection cap",(4.15,y,2.15),.16,.13,"white","ProcessHall",20)
  box("Tank instrument box",(3.44,y,1.43),(.15,.23,.27),"slate","ProcessHall",.012)
  cyl("Scenic gauge dial",(3.350,y,1.48),.072,.024,"white","ProcessHall",24,rot=(0,math.pi/2,0))
  cyl("Gauge bezel",(3.326,y,1.48),.080,.015,"slate","ProcessHall",24,rot=(0,math.pi/2,0))
  box("Control indicator",(3.34,y,1.36),(.016,.085,.025),"light","ProcessHall")
  beam("Short service pipe",(3.51,y,.47),(3.20,y,.47),.07,"steel","ProcessHall")
  cyl("Scenic coupling", (3.24,y,.47),.078,.08,"slate","ProcessHall",20,rot=(0,math.pi/2,0))
  sign("Tank identifier","MILK",(3.385,y+.12,1.22),(math.pi/2,0,-math.pi/2),.10,"ProcessHall","slate")
  for dx in (-.43,.43):
   for dy in (-.43,.43):box("Tank foot",(4.15+dx,y+dy,.15),(.11,.11,.30),"slate","ProcessHall",.008)
  beam("Scenic overhead supply line",(4.15,y,2.45),(3.1,y,2.45),.08,"slate","ProcessHall")
 beam("Scenic ceiling line",(3.1,-2.45,2.45),(3.1,2.65,2.45),.085,"slate","ProcessHall")
 counter(2.6,-2.6,1.6,.68,"ProcessHall","Bottling bench")
 for i in range(5):cyl("Empty capped reusable bottle",(2.0+i*.23,-2.6,1.10),.075,.30,"clear_glass","ProcessHall",16)
 for x in (-4.90,-3.45):counter(x,-2.95,1.14,.70,"WashRoom","Wash bench")
 box("Sink basin",(-4.75,-2.94,.95),(.63,.48,.13),"slate","WashRoom",.02)
 beam("Scenic faucet",(-4.75,-2.71,.97),(-4.75,-2.71,1.30),.055,"white","WashRoom")
 for x in (-4.85,-3.40):shelf(x,3.55,"ColdStore",width=1.05)
 for y in (.8,1.6):box("Reusable milk crate",(-5.10,y,.35),(.76,.60,.58),"timber","ColdStore",.02,True)
 for x,y,z in [(0,-2,"Ground"),(0,2,"Ground"),(3.8,-1.3,"ProcessHall"),(3.9,1.9,"ProcessHall"),(-3.5,-2.1,"WashRoom"),(-3.4,2.1,"ColdStore")]:light_fixture(x,y,z)
 for y in (-2.8,0,2.5):
  for i in range(6):box("Inset floor drain",(2.18+i*.046,y,.125),(.026,.29,.012),"slate","Ground")
 rooms={"ProcessHall":(2.05,-.15),"WashRoom":(-2.10,-1.8),"ColdStore":(-2.05,1.85),"EntryHall":(0,-2.9)}
 finalize("PBL-000024",[W,D],[0,-y0+.5,.12],rooms,[-x0+.15,x0-.15,-y0+.13,y0-.13],[{"name":"Exterior","position":[17,-18,10],"target":[0,0,2.0]},{"name":"ProcessHall","position":[2.10,-2.3,1.68],"target":[4.05,1.3,1.25]},{"name":"WashRoom","position":[-2.1,-1.8,1.6],"target":[-4.65,-2.95,1.0]},{"name":"Cutaway","position":[0,0,16],"target":[0,0,0],"cutaway":True}])
def orchard():
 MAT["claypot"]=material("Unglazed terracotta seedling pot",(.39,.18,.095),.84)
 MAT["youngleaf"]=material("Young orchard leaf green",(.095,.30,.055),.63)
 MAT["vein"]=material("Leaf midrib",(.14,.32,.075),.69)
 # Open working nursery structure: seedling tables, soil prep, irrigation
 # storage and shaded potting zone, not an enclosed story building.
 x0=W/2-.2;y0=D/2-.2
 box("Nursery floor and yard",(0,0,.025),(W,D,.05),"earth","Exterior")
 box("Central clean work path",(0,0,.06),(1.4,D-.35,.12),"concrete","Ground",coll=True)
 for x in (-x0,x0):
  for y in (-y0,0,y0):box("Timber post",(x,y,1.35),(.14,.14,2.7),"timber","Exterior",.012,True)
 for side in (-1,1):
  beam("Long eaves",(side*x0,-y0,2.70),(side*x0,y0,2.70),.13,"timber","Roof")
 for y in (-y0,0,y0):
  beam("Roof rafter",(-x0,y,2.70),(0,y,3.63),.10,"timber","Roof");beam("Roof rafter",(0,y,3.63),(x0,y,2.70),.10,"timber","Roof")
 for side in (-1,1):
  angle=math.atan2(.93,x0);length=math.hypot(.93,x0)
  roof=box("Nursery translucent canopy",(side*x0/2,0,3.165),(length,D-.12,.07),"polyglass","Roof",.004);roof.rotation_euler.y=side*angle
  for y in (-2.5,-1.2):
   box("Potting table",(side*2.60,y,.83),(2.05,.80,.11),"wood","Seedling"+str(side),.018,True)
   for dx in (-.86,.86):
    for dy in (-.31,.31):box("Nursery bench timber leg",(side*2.60+dx,y+dy,.42),(.09,.09,.83),"timber","Seedling"+str(side),.008,True)
   box("Nursery table stretcher",(side*2.60,y,.19),(1.70,.08,.09),"timber","Seedling"+str(side),.008)
   for dx in (-.8,.8):beam("Bench side brace",(side*2.60+dx,y-.3,.25),(side*2.60+dx,y+.3,.75),.045,"timber","Seedling"+str(side))
  for y in (-2.5,-1.2):
   for x in np.linspace(side*2.6-.75,side*2.6+.75,5):
    # Real pot frustum with narrow base, clay rim and visible dark soil.
    zname="Seedling"+str(side)
    bpy.ops.mesh.primitive_cone_add(vertices=24,radius1=.071,radius2=.102,depth=.24,location=(float(x),y,1.00))
    pot=bpy.context.object;pot.name="Terracotta nursery pot";pot.data.materials.append(MAT["claypot"]);move(pot,zname)
    bpy.ops.mesh.primitive_torus_add(major_segments=24,minor_segments=6,major_radius=.094,minor_radius=.010,location=(float(x),y,1.122))
    rim=bpy.context.object;rim.name="Rolled clay pot rim";rim.data.materials.append(MAT["claypot"]);move(rim,zname)
    cyl("Dark pot soil",(float(x),y,1.119),.086,.008,"earth",zname,24)
    for ang in (.25,2.35,4.45):
     stem=(float(x),y,1.12);tip=(float(x)+.085*math.cos(ang),y+.085*math.sin(ang),1.33)
     beam("Young sapling stem",stem,tip,.012,"green","Seedling"+str(side))
     # Curved pointed leaf blades, not faceted spheres. Midrib, tapered
     # side margins and vein geometry remain visible at inspection distance.
     p0=Vector(tip);axis=Vector((math.cos(ang),math.sin(ang),.29)).normalized()
     cross=Vector((-math.sin(ang),math.cos(ang),0)).normalized()
     length=.105+.013*math.sin(float(x)*21+ang);width=.035
     # Shared unique tip vertices, not three identical corner vertices.
     verts=[tuple(p0)]
     for j in range(1,6):
      t=j/6;mid=p0+axis*(length*t)+Vector((0,0,.018*math.sin(math.pi*t)))
      w=width*math.sin(math.pi*t)**.78
      for sw in (-1,0,1):verts.append(tuple(mid+cross*(w*sw)+Vector((0,0,-abs(sw)*.006*math.sin(math.pi*t)))))
     tip_i=len(verts);verts.append(tuple(p0+axis*length))
     faces=[(0,1,2),(0,2,3)]
     for j in range(4):
      for k in (0,1):a=1+j*3+k;faces.append((a,a+3,a+4,a+1))
     faces.extend([(13,tip_i,14),(14,tip_i,15)])
     mesh=bpy.data.meshes.new("Curved orchard leaf");mesh.from_pydata(verts,[],faces);mesh.update()
     leaf=bpy.data.objects.new("Curved pointed orchard leaf",mesh);zone(zname).objects.link(leaf);leaf["zone"]=zname;leaf.data.materials.append(MAT["youngleaf"])
     for poly in mesh.polygons:poly.use_smooth=True
     beam("Leaf midrib",p0,p0+axis*length+Vector((0,0,.0005)),.0015,"vein",zname)
  box("Shade slat",(side*x0,0,1.32),(.07,D-.25,.12),"timber","Exterior",.006)
 counter(-3.05,2.65,1.8,.86,"PottingBench","Potting tools")
 for x in (-3.53,-3.05,-2.57):cyl("Stack of clay pots",(x,2.65,1.18),.13,.43,"earth","PottingBench",16)
 cyl("Water barrel",(3.0,2.55,.59),.52,1.18,"rust","WaterStore",24,coll=True);cyl("Barrel lid",(3.0,2.55,1.2),.56,.08,"slate","WaterStore",24)
 box("Soil bin",(3.45,1.0,.37),(.70,.95,.69),"timber","WaterStore",.015,True);box("Soil surface",(3.45,1.0,.72),(.63,.87,.04),"earth","WaterStore")
 PORTALS.append({"name":"Open nursery work entrance","position":[0,-y0,.08],"width":1.40,"height":2.60})
 rooms={"SeedlingWest":(-1.15,-1.85),"SeedlingEast":(1.15,-1.85),"PottingBench":(-1.4,2.0),"WaterStore":(1.35,2.0),"CentralPath":(0,0)}
 finalize("PBL-000110",[W,D],[0,-y0+.25,.12],rooms,[-x0+.12,x0-.12,-y0+.06,y0-.06],[{"name":"Exterior","position":[13,-14,8],"target":[0,0,1.5]},{"name":"Seedlings","position":[-1.15,-1.85,1.62],"target":[-2.8,-2.15,1.10]},{"name":"PottingBench","position":[-1.4,2.0,1.6],"target":[-3,2.55,1.0]},{"name":"Cutaway","position":[0,0,12],"target":[0,0,0],"cutaway":True}])
{"biomedical":biomedical,"boarding":boarding,"dairy":dairy,"orchard":orchard}[arg]()
