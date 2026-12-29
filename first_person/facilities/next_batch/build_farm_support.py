"""Two original-ID functional farm support building variants; no simulated inventory."""
import os,sys,math
from pathlib import Path
kind=sys.argv[sys.argv.index("--")+1]
ids={"seed_shop":("PBL-000074","seed_shop_pilot"),"hay_barn":("BLD-000058","hay_barn_pilot")}
parent,folder=ids[kind]
os.environ["FACILITY_ID"]=parent+"_FP_PILOT";os.environ["FACILITY_FOLDER"]=folder
sys.path.insert(0,str(Path(__file__).resolve().parent))
from facility_common import *
add_materials()
def rack(x,y,z,span=1.1):
 # Loaded shelves preserve a cleared human-size aisle. Sacks and boxes are scenery.
 box("Rack plinth",(x,y,.1),(span,.42,.12),"wood",z,.01,True)
 for dx in (-span*.5,span*.5):box("Rack upright",(x+dx,y,.92),(.055,.43,1.72),"timber",z,.005,True)
 for level in (.28,.70,1.12,1.58):
  box("Rack shelf",(x,y,level),(span,.42,.048),"wood",z,.005)
  for i in range(4):
   dx=(i-1.5)*span*.21
   box("Seed storage paper carton",(x+dx,y,level+.125),(span*.16,.27,.20),["paper","rust","teal","paper"][i],z,.018)
def seed_shop():
 MAT["ext"]=MAT["school_wall"];MAT["roof"]=material("Seed shop standing seam roof",(.12,.21,.18),.64,.18)
 box("Shop paving",(0,0,.025),(7,5.9,.05),"concrete","Exterior")
 box("Shop timber flooring",(0,0,.065),(6.75,5.65,.13),"wood","Ground",coll=True)
 for a,b in [(-3.38,-.85),(.85,3.38)]:
  windowwall("Shopfront display wall","x",-2.82,a,b,[(a+.25,b-.25)],"Exterior")
 doorwall("Shop entrance","x",-2.82,-.85,.85,[(-.75,.75)],"Exterior",thick=.21,m="ext")
 for side in (-1,1):windowwall("Shop side windows","y",side*3.38,-2.82,2.82,[(-2.0,-.9)],"Exterior")
 segwall("Store rear wall","x",2.82,-3.38,3.38,.06,3.0,.23,"ext","Exterior")
 doorwall("Stockroom partition","x",.62,-3.23,3.23,[(-.72,.72)],"Ground")
 box("Shop ceiling",(0,0,3.12),(6.76,5.7,.12),"ceiling","Roof")
 # Low monopitch roof gives the shop a different profile from barns and dwellings.
 r=box("Single pitch roof",(0,0,3.51),(7.38,6.06,.13),"roof","Roof",.018);r.rotation_euler.x=.105
 # Seal the upper wall envelope underneath the sloped roof. The two ends
 # are constant height; the side panels use a continuous trapezoid rather
 # than leaving a visible gap. UVs preserve meter-scale photographic detail.
 eave_low=3.51-2.82*math.tan(.105)+.035
 eave_high=3.51+2.82*math.tan(.105)+.035
 for y,top in [(-2.82,eave_low),(2.82,eave_high)]:
  box("Upper end wall closure",(0,y,(3.01+top)/2),(7.0,.25,top-3.01),"ext","Roof")
 for side in (-1,1):
  x=side*3.51
  mesh=bpy.data.meshes.new("Continuous upper wall closure")
  mesh.from_pydata([(x,-2.82,3.01),(x,2.82,3.01),(x,2.82,eave_high),(x,-2.82,eave_low)],[],[(0,1,2,3) if side>0 else (3,2,1,0)])
  mesh.update();uv=mesh.uv_layers.new(name="UVMap")
  for poly in mesh.polygons:
   for idx in poly.loop_indices:
    co=mesh.vertices[mesh.loops[idx].vertex_index].co;uv.data[idx].uv=(co.y*.85,co.z*.85)
  ob=bpy.data.objects.new("Sloped roof side closure",mesh);zone("Roof").objects.link(ob);ob.data.materials.append(MAT["ext"]);ob["zone"]="Roof"
  fascia=box("Roof fascia",(side*3.54,0,3.51),(.10,6.04,.16),"roof","Roof",.013);fascia.rotation_euler.x=.105
  for yy in (-2.58,2.58):box("Corner timber cladding",(side*3.37,yy,1.57),(.12,.21,3.04),"timber","Exterior",.014)
 box("Entry shade",(0,-3.12,2.54),(2.12,.86,.10),"roof","Exterior",.015)
 sign("Seed supply sign","SEEDS & FARM SUPPLIES",(0,-2.97,2.93),(math.pi/2,0,0),.18,"Exterior","teal")
 for x in (-2.63,2.63):
  for y in (-1.70,-.53):rack(x,y,"Sales",1.10)
 box("Sales counter",(2.15,.08,.60),(1.3,.65,1.05),"timber","Sales",.035,True)
 box("Counter worktop",(2.15,.08,1.16),(1.38,.72,.075),"wood","Sales",.018)
 for x in (-2.4,-1.05,1.05,2.4):rack(x,2.40,"Stock",1.15)
 for x in (-2.44,2.44):
  box("Canvas grain sack",(x,1.11,.30),(.57,.69,.47),"straw","Stock",.09,True)
  box("Sack folded tie",(x,1.11,.56),(.20,.23,.055),"paper","Stock",.012)
 for y in (-1.65,.0,1.85):light_fixture(0,y,"Ground")
 finalize(parent,[7,5.9],[0,-2.35,.15],{"Sales":(0,-1.45),"Stock":(0,1.55)},[-3.13,3.13,-2.60,2.58],[{"name":"Exterior","position":[10,-11,7],"target":[0,0,1.6]},{"name":"Sales","position":[0,-2.30,1.65],"target":[2.4,.0,1.25]},{"name":"Stock","position":[0,1.25,1.65],"target":[2.4,2.4,1.1]},{"name":"Cutaway","position":[0,0,12],"target":[0,0,0],"cutaway":True}])
def hay_barn():
 MAT["ext"]=MAT["barnwall"];MAT["wall"]=MAT["barnwall"];MAT["roof"]=material("Weathered hay shed roof shingles",(.18,.14,.08),.82,pattern=((118,83,54),"wood"))
 box("Raised dry yard",(0,0,.025),(10,7.69,.05),"earth","Exterior")
 box("Raised hay storage planks",(0,0,.055),(9.76,7.42,.11),"timber","Ground",coll=True)
 for x in (-4.9,4.9):
  segwall("Barn half wooden wall","y",x,-3.7,3.7,.2,1.9,.18,"ext","Exterior")
  for y in (-3.7,-1.3,1.3,3.7):box("Structural post",(x,y,1.86),(.20,.22,3.34),"timber","Exterior",.018,True)
 for y in (-3.7,3.7):
  for a,b in [(-4.9,-1.45),(1.45,4.9)]:
   segwall("Barn end siding","x",y,a,b,.20,2.8,.18,"ext","Exterior")
  box("Wide aisle lintel",(0,y,3.08),(2.9,.20,.44),"timber","Exterior",.018)
  PORTALS.append({"name":"HayBarnWideEntry","position":[0,y,.2],"width":2.9,"height":2.85})
 roof_gable("Large hay barn roof",4.98,3.83,3.45,5.4,"Roof","roof")
 for y in (-3.67,-1.84,0,1.84,3.67):
  for side in (-1,1):beam("Visible timber roof brace",(side*4.87,y,3.45),(0,y,5.38),.14,"timber","Roof")
  beam("Tie beam",(-4.87,y,3.48),(4.87,y,3.48),.14,"timber","Roof")
 # Rectangular tied straw stacks, leaving 2.5m clear hauling lane.
 for side in (-1,1):
  for y in (-2.55,-.95,.72,2.36):
   for height in (.53,1.16):
    x=side*3.43
    box("Dry tied hay bale",(x,y,height),(1.45,1.05,.62),"straw","HayWest" if side<0 else "HayEast",.07,True)
    for dx in (-.40,.40):box("Bale twine",(x+dx,y,height+.322),(.032,1.09,.026),"slate","HayWest" if side<0 else "HayEast",.003)
 # Dry ventilation louvers above solid panels.
 for side in (-1,1):
  for zz in (2.25,2.65,3.05):box("Open air louver",(side*4.90,0,zz),(.12,7.3,.09),"timber","Exterior",.012)
 for y in (-2.6,0,2.6):box("Overhead lantern housing",(0,y,3.33),(.18,.18,.25),"timber","Ground",.022)
 finalize(parent,[10,7.694356],[0,-3.15,.12],{"HaulLane":(0,0),"HayWestAccess":(-1.85,0),"HayEastAccess":(1.85,0),"RearLoading":(0,2.8)},[-4.64,4.64,-3.48,3.48],[{"name":"Exterior","position":[15,-17,10],"target":[0,0,2.5]},{"name":"HaulLane","position":[0,-3.05,1.65],"target":[-2.3,1.65,1.45]},{"name":"Cutaway","position":[0,0,16],"target":[0,0,0],"cutaway":True}])
{"seed_shop":seed_shop,"hay_barn":hay_barn}[kind]()
