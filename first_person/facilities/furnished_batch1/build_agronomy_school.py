"""Functional close-view vocational agronomy school, preserving canonical visual ID."""
import sys,os,math,json
from pathlib import Path
os.environ["FACILITY_ID"]="BLD-000883_FP_PILOT";os.environ["FACILITY_FOLDER"]="agronomy_pilot"
sys.path.insert(0,str(Path(__file__).resolve().parent))
from facility_common import *
from scan_furnishing_helpers import place_scan,usage
add_materials()
MAT["ext"]=material("Warm campus brick",(.42,.25,.17),.8,pattern=((145,85,66),"concrete"))
MAT["wall"]=MAT["school_wall"];MAT["roof"]=material("Dark green instructional roof",(.09,.18,.15),.55,.18)
box("Campus pavement",(0,0,.02),(31,24,.04),"concrete","Exterior")
box("Academic floor slab",(0,0,.055),(30.45,23.45,.11),"concrete","Ground",coll=True)
for a,b in [(-15.15,-1.82),(1.82,15.15)]:
 windows=[(a+.85,a+3.4),(a+4.4,a+7.2),(b-3.6,b-.85)]
 windowwall("Front vocational wing","x",-11.7,a,b,windows,"Exterior")
doorwall("Student entrance","x",-11.7,-1.82,1.82,[(-1.62,1.62)],"Exterior",thick=.24,m="ext")
for side in (-1,1):
 windowwall("Workshop side facade","y",side*15.15,-11.7,11.7,[(-10.5,-7.6),(-5.9,-3.0),(-1.6,1.6),(3.0,5.9),(7.6,10.5)],"Exterior")
windowwall("Rear academic facade","x",11.7,-15.15,15.15,[(-13.6,-10.3),(-8.7,-5.7),(5.7,8.7),(10.3,13.6)],"Exterior")
for side in (-1,1):
 doorwall("Main student circulation","y",side*1.95,-11.52,11.52,[(-8.6,-6.6),(-1.0,1.0),(6.6,8.6)],"Ground")
 x1,x2=(-14.98,-2.07) if side<0 else (2.07,14.98)
 for y in (-4.0,4.0):segwall("Classroom divider","x",y,x1,x2,.08,3.05,.18,"wall","Ground")
box("Continuous ceiling",(0,0,3.16),(30.5,23.48,.13),"ceiling","Roof")
# Three separate architectural bays, two pitched wings and a raised central teaching hall.
for side in (-1,1):
 x0=side*8.65
 for s in (-1,1):
  a=6.65;rise=1.5;angle=math.atan2(rise,a)
  p=box("Workshop pitched roof panel",(x0+s*a/2,0,3.31+rise*.5),(math.hypot(a,rise)+.16,23.72,.16),"roof","Roof",.016)
  p.rotation_euler.y=s*angle
 for y in (-11.77,11.77):
  mesh=bpy.data.meshes.new("Workshop gable infill")
  mesh.from_pydata([(x0-6.65,y,3.31),(x0+6.65,y,3.31),(x0,y,4.81)],[],[(0,1,2)]);mesh.update();ob=bpy.data.objects.new("Workshop triangular gable",mesh);zone("Roof").objects.link(ob);ob["zone"]="Roof";ob.data.materials.append(MAT["roof"])
box("Central raised spine roof",(0,0,3.58),(4.15,23.78,.30),"roof","Roof",.03)
# Continuous eave closure, rainwater details and shallow facade relief.
for side in (-1,1):
 x=side*15.15
 box("Continuous exterior eave closure",(x,0,3.23),(.28,23.40,.22),"ext","Roof",.006)
 box("Dark rain gutter",(x+side*.13,0,3.32),(.14,23.52,.14),"slate","Roof",.012)
 for y in (-10.9,-3.9,3.9,10.9):
  cyl("Downpipe",(x+side*.18,y,1.68),.055,3.21,"slate","Exterior",12)
  box("Downpipe mounting clamp",(x+side*.15,y,1.3),(.075,.14,.06),"roof","Exterior",.005)
 for y in (-11.7,11.7):
  box("Continuous end eave closure",(side*8.57,y,3.22),(13.25,.25,.23),"ext","Roof",.008)
 for y in (-9.05,-4.45,0,4.45,9.05):
  box("External masonry sill",(x+side*.12,y,.87),(.24,3.10,.095),"white","Exterior",.008)
 for y in (-7.0,.0,7.0):
  box("Brick bay pilaster",(x+side*.075,y,1.65),(.18,.32,3.05),"ext","Exterior",.012)
 for y in (-5.0,5.0):
  box("Small roof vent curb",(side*8.6,y,4.83),(1.05,.76,.23),"roof","Roof",.016)
  box("Closed weather vent cowl",(side*8.6,y,5.03),(1.16,.86,.20),"slate","Roof",.018)
for x in (-1.97,1.97):box("Spine roof edge",(x,0,3.8),(.18,23.6,.20),"slate","Roof",.012)
box("Tall shaded main entry",(0,-12.1,2.73),(5.35,1.53,.18),"roof","Exterior",.024)
for x in (-2.47,2.47):box("Entry canopy post",(x,-12.42,1.36),(.19,.19,2.72),"slate","Exterior",.014,True)
sign("Main agronomy sign","AGRONOMY TECHNICAL SCHOOL",(0,-11.86,3.02),(math.pi/2,0,0),.25,"Exterior","white")
# Classroom: actual CC0 photographed desks and chairs. Keep teacher and door aisles.
for x in (-12.2,-8.5,-4.85):
 for y in (-10.1,-7.7):
  place_scan("SUPPORT-SCHOOL-DESK",x,y,.12,"Classroom")
  place_scan("SUPPORT-SCHOOL-CHAIR",x-.42,y-.81,.12,"Classroom",0.0)
  place_scan("SUPPORT-SCHOOL-CHAIR",x+.42,y-.81,.12,"Classroom",0.0)
box("Teacher board",(-9.0,-4.13,1.88),(6.8,.10,1.2),"chalk","Classroom",.015)
sign("Lesson title","SOIL  •  WATER  •  CULTIVATION",(-9.0,-4.22,1.93),(math.pi/2,0,0),.18,"Classroom","white")
# Crop-science teaching laboratory, inert benches and sample containers.
for x in (5.0,8.5,12.1):
 for y in (-9.9,-6.5):
  box("Soil science workbench",(x,y,.88),(2.35,.95,.10),"white","SoilLab",.025,True)
  for dx in (-1.0,1.0):box("Bench support",(x+dx,y,.45),(.10,.8,.85),"slate","SoilLab",.012)
  for dx in (-.7,0,.7):
   cyl("Inert soil sample container",(x+dx,y,.99),.12,.12,"earth","SoilLab",16)
for x in (6.2,10.0,13.4):place_scan("SUPPORT-BOOKCASE",x,-4.5,.12,"SoilLab")
# Study room and seed archive: real worn wood cabinets.
for x in (-12.9,-10.4,-7.9,-5.4):place_scan("SUPPORT-BOOKCASE",x,3.28,.12,"Study")
for x in (-11,-6.9):place_scan("SUPPORT-SCHOOL-DESK",x,-.35,.12,"Study");place_scan("SUPPORT-SCHOOL-CHAIR",x,-1.18,.12,"Study")
# Practical farm training: irrigation-model benches and plant boxes; no invented inventory.
for x in (5.3,8.3,11.3):
 for y in (-1.7,1.8):
  place_scan("SUPPORT-PLANTER",x,y,.12,"Cultivation")
  box("Scenic soil bed",(x,y,.55),(.77,.31,.035),"earth","Cultivation",.012)
  for dx in (-.20,0,.20):
   for angle in np.linspace(0,math.tau,7,endpoint=False):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=10,ring_count=6,location=(x+dx+.075*math.cos(angle),y+.075*math.sin(angle),.64))
    leaf=bpy.context.object;leaf.name="Young teaching plant leaf";leaf.scale=(.055,.022,.11);leaf.rotation_euler=(.9*math.sin(angle),.9*math.cos(angle),angle);leaf.data.materials.append(MAT["green"]);move(leaf,"Cultivation")
for x in (6.3,10.8):place_scan("SUPPORT-WATERING-CAN",x,3.1,.12,"Cultivation")
for x in (-12.4,-9.0,-5.4):place_scan("SUPPORT-BOOKCASE",x,10.62,.12,"SeedArchive")
for x in (-11.5,-7.2):place_scan("SUPPORT-SCHOOL-DESK",x,7.3,.12,"SeedArchive")
for y in (5.8,9.7):
 for x in (6.2,11.0):
  box("Large teaching workbench",(x,y,.88),(2.8,1.0,.11),"wood","Workshop",.025,True)
  for dx in (-1.15,1.15):box("Heavy bench legs",(x+dx,y,.42),(.13,.85,.80),"timber","Workshop",.010)
 for x in (4.9,9.1):place_scan("SUPPORT-WATERING-CAN",x,y,.12,"Workshop")
for side,x in [(-1,-9),(1,9)]:
 for y in (-8.2,0,8.2):
  for dx in (-2.8,2.8):light_fixture(x+dx,y,"Ground")
for y in (-10,-6,-2,2,6,10):light_fixture(0,y,"Ground")
rooms={"Classroom":(-3.25,-7.5),"SoilLab":(3.25,-7.5),"Study":(-3.25,0),"Cultivation":(3.25,0),"SeedArchive":(-3.25,7.5),"Workshop":(3.25,7.5)}
finalize("BLD-000883",[31,24],[0,-11.1,.12],rooms,[-14.90,14.90,-11.4,11.4],[{"name":"Exterior","position":[39,-44,20],"target":[0,0,2.6]},{"name":"Classroom","position":[-3.25,-7.5,1.65],"target":[-10,-6.6,1.15]},{"name":"Cultivation","position":[3.25,0,1.65],"target":[10,1.55,.8]},{"name":"Cutaway","position":[0,0,36],"target":[0,0,0],"cutaway":True}])
(OUT/"furnishing_receipt.json").write_text(json.dumps(usage,indent=2)+"\n")
