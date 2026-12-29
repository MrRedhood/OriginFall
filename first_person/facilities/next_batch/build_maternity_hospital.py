"""Original-ID general maternity healthcare facility visual pilot; no medical procedures."""
import sys,os,math
from pathlib import Path
os.environ["FACILITY_ID"]="BLD-003176_FP_PILOT";os.environ["FACILITY_FOLDER"]="maternity_pilot"
sys.path.insert(0,str(Path(__file__).resolve().parent))
from facility_common import *
add_materials()
MAT["ext"]=MAT["wall"];MAT["roof"]=material("Maternity centre silver roof",(.27,.31,.32),.57,.3)
MAT["warm"]=material("Maternity accent soft sage",(.23,.37,.28),.63)
box("Maternity centre entry paving",(0,0,.02),(23,17,.04),"concrete","Exterior")
box("Clinic ground-floor slab",(0,0,.065),(22.35,16.35,.13),"floor","Ground",coll=True)
# Long low contemporary hospital with an offset elevated clerestory; exterior large glazing.
for side,x1,x2 in [(-1,-11.15,-1.75),(1,1.75,11.15)]:
 windowwall("Front clinical wings","x",-8.15,x1,x2,[(x1+.72,x1+3.2),(x2-3.2,x2-.72)],"Exterior")
doorwall("Wide main entrance","x",-8.15,-1.75,1.75,[(-1.55,1.55)],"Exterior",thick=.24,m="ext")
for side in (-1,1):
 x=side*11.15
 windowwall("Long hospital lateral facade","y",x,-8.15,8.15,[(-7.2,-4.9),(-3.75,-1.4),(1.4,3.75),(4.9,7.2)],"Exterior")
windowwall("Rear privacy windows","x",8.15,-11.15,11.15,[(-9.9,-7.9),(-6.4,-4.4),(4.4,6.4),(7.9,9.9)],"Exterior")
# Six independent rooms with central circulation spine. All services are abstract.
for side in (-1,1):
 doorwall("Main circulation partition","y",side*1.65,-7.96,7.96,[(-6.4,-4.6),(-.9,.9),(4.6,6.4)],"Ground")
 a,b=(-10.96,-1.76) if side<0 else (1.76,10.96)
 for y in (-2.75,2.75):segwall("Private room divider","x",y,a,b,.1,3.05,.18,"wall","Ground")
box("Ceiling plane",(0,0,3.16),(22.4,16.38,.14),"ceiling","Roof")
box("Main broad roof",(0,0,3.37),(22.75,16.7,.29),"roof","Roof",.04)
# Raised narrow daylight clerestory, closed shell not a playable second floor.
box("Clerestory roof base",(0,1.4,3.68),(10.15,8.3,.27),"roof","Roof",.025)
for x in (-5.05,5.05):
 box("Clerestory side infill",(x,1.4,4.06),(.15,8.2,.66),"ext","Roof")
for y in (-2.68,5.48):
 box("Clerestory window band",(0,y,4.06),(10.1,.13,.64),"glass","Roof")
 for x in range(-4,5):box("Clerestory mullion",(x,y,4.06),(.055,.16,.65),"slate","Roof")
box("Clerestory cap",(0,1.4,4.49),(10.38,8.55,.20),"roof","Roof",.032)
# Weatherproof parapet coping, maintenance pads and realistic inactive rooftop
# equipment silhouettes. This is scenic geometry only; no HVAC simulation.
for y in (-8.10,8.10):
 box("Roof parapet",(0,y,3.61),(22.45,.16,.39),"ext","Roof",.012)
 box("Metal parapet coping",(0,y,3.84),(22.53,.22,.075),"roof","Roof",.008)
for x in (-11.05,11.05):
 box("Roof side parapet",(x,0,3.61),(.16,16.28,.39),"ext","Roof",.012)
 box("Side coping",(x,0,3.84),(.22,16.4,.075),"roof","Roof",.008)
for x,y in [(-8.2,4.9),(8.2,4.9)]:
 box("Mechanical service curb",(x,y,3.54),(2.3,1.6,.19),"concrete","Roof",.018)
 box("Closed rooftop ventilation housing",(x,y,3.98),(1.98,1.18,.68),"slate","Roof",.035)
 for i in range(7):
  box("Ventilation grille blade",(x-.81+i*.26,y-.606,3.98),(.075,.034,.46),"roof","Roof",.004)
 for dx in (-.77,.77):
  cyl("Capped exhaust detail",(x+dx,y+.15,4.41),.16,.20,"roof","Roof",18)
for x,y in [(-9.3,-6.5),(9.3,-6.5)]:
 box("Low roof vent curb",(x,y,3.57),(.70,.70,.25),"roof","Roof",.02)
 box("Vent weather hood",(x,y,3.79),(.85,.85,.18),"slate","Roof",.02)
# Distinct vertical accent pylons and sheltered drop-off without medical vehicle art.
for x in (-9.5,-5.6,5.6,9.5):box("Exterior sage panel",(x,-8.29,1.65),(.55,.16,3.10),"warm","Exterior",.018)
box("Drop-off canopy",(0,-8.88,2.77),(6.1,1.60,.18),"roof","Exterior",.025)
for x in (-2.86,2.86):box("Canopy support",(x,-9.40,1.37),(.16,.16,2.74),"slate","Exterior",.01,True)
sign("Centre fascia","MATERNITY & FAMILY HEALTH",(0,-8.38,3.04),(math.pi/2,0,0),.25,"Exterior","teal")
# Waiting lounge: comfortable seating, low tables, leafy decor.
for x in (-9.6,-7.8,-6.0):
 box("Waiting bench",(x,-7.35,.48),(1.40,.54,.17),"blue","Waiting",.04,True)
 box("Waiting back",(x,-7.6,.82),(1.40,.14,.61),"blue","Waiting",.035)
for x in (-9.3,-7.4):box("Waiting low table",(x,-5.97,.46),(.75,.60,.09),"wood","Waiting",.02,True)
plantpot(-10.2,-3.45,"Waiting")
# Consultation room: desk, chair and abstract neutral privacy furniture.
deskchair(7.8,-5.45,"Consultation");deskchair(9.8,-3.8,"Consultation",chair=False)
box("Closed records cabinet",(10.55,-7.1,.80),(.6,1.2,1.45),"white","Consultation",.015,True)
# Care rooms & empty bassinets represented as static scenery, no people or procedures.
def bed(x,y,z):
 box("Care bed plinth",(x,y,.34),(.94,2.05,.32),"slate",z,.035,True)
 box("Bed mattress",(x,y,.57),(1.0,2.08,.25),"linen",z,.075,True)
 box("Head pillow",(x,y+.69,.76),(.78,.52,.10),"linen",z,.045)
 box("Folded sage blanket",(x,y-.36,.72),(.91,1.15,.08),"warm",z,.032)
 box("Bed headboard",(x,y+1.08,.85),(1.10,.10,1.03),"white",z,.018)
 for sx in (-.55,.55):box("Bed side rail",(x+sx,y,.82),(.045,1.25,.12),"slate",z,.008)
for y in (-1.35,1.30):bed(-8.6,y,"Recovery")
for x in (5.95,8.7):
 # Empty bassinet scenic silhouettes and stand.
 box("Bassinet stand",(x,.16,.49),(.54,.94,.65),"white","FamilyCare",.04,True)
 box("Bassinet soft liner",(x,.16,.91),(.60,1.0,.22),"linen","FamilyCare",.06,True)
 for side in (-1,1):box("Raised bassinet rail",(x+side*.31,.16,1.14),(.055,1.05,.22),"white","FamilyCare",.02)
for x in (-9.2,-6.8,-4.6):shelf(x,7.54,"Staff",width=1.4)
deskchair(-7.0,4.78,"Staff")
for x in (4.6,6.7,8.8):box("Closed storage locker",(x,7.62,.92),(1.1,.55,1.72),"white","Supplies",.02,True)
box("Supply packing counter",(8.9,4.65,.60),(2.0,.70,1.12),"wood","Supplies",.025,True)
for name,x,y in [("Waiting",-6.8,-5.35),("Consultation",6.8,-5.35),("Recovery",-6.6,.0),("FamilyCare",6.6,.0),("Staff",-6.8,5.35),("Supplies",6.8,5.35)]:
 for dx in (-1.8,1.8):light_fixture(x+dx,y,name)
for y in (-6.6,-3.3,0,3.3,6.6):light_fixture(0,y,"Ground")
rooms={"Waiting":(-2.8,-5.5),"Consultation":(2.8,-5.5),"Recovery":(-2.75,0),"FamilyCare":(2.75,0),"Staff":(-2.8,5.5),"Supplies":(2.8,5.5)}
finalize("BLD-003176",[23,17],[0,-7.6,.15],rooms,[-10.94,10.94,-7.93,7.9],[{"name":"Exterior","position":[29,-32,15],"target":[0,0,2.5]},{"name":"Waiting","position":[-2.75,-5.5,1.65],"target":[-8,-7.3,1.3]},{"name":"Recovery","position":[-2.75,0,1.65],"target":[-8.6,1.0,1.15]},{"name":"Cutaway","position":[0,0,28],"target":[0,0,0],"cutaway":True}])
