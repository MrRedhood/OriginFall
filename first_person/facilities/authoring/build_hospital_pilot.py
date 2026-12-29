"""Experimental first-person hospital ground-floor pilot for existing PBL-000039.
The original city-builder exterior remains untouched. Game art, not construction advice.
"""
import bpy, math, json, os
from pathlib import Path
from mathutils import Vector
from PIL import Image
import numpy as np
ROOT=Path(__file__).resolve().parent
OUT=ROOT/"hospital_pilot"; OUT.mkdir(exist_ok=True)
TEX=OUT/"textures";TEX.mkdir(exist_ok=True)
ID="PBL-000039_FP_PILOT"
bpy.ops.object.select_all(action="SELECT");bpy.ops.object.delete(use_global=False)
rng=np.random.default_rng(39039)
COLL=[];PORTALS=[];rooms={}
def tex(name,base,style):
 p=TEX/(name+".png")
 if p.exists():return p
 n=512;y,x=np.indices((n,n));noise=rng.normal(0,2,(n,n))+np.sin(x*.081)*np.sin(y*.092)*2
 rgb=np.zeros((n,n,3),dtype=float);rgb[:]=base;rgb+=noise[:,:,None]
 if style=="tile":
  grout=(x%128<3)|(y%128<3);rgb[grout]=np.array(base)*.70
  rgb+=((x//128+y//128)%2*1.4)[:,:,None]
 elif style=="wood":
  grain=np.sin(x*.055+np.sin(y*.027)*.9)+np.sin(x*.22+np.sin(y*.045)*.3)
  rgb+=grain[:,:,None]*5;rgb[(x%128)<2]*=.72
 elif style=="concrete":
  rgb+=rng.normal(0,3,(n,n))[:,:,None];rgb[(x%256)<2]*=.88
 Image.fromarray(np.clip(rgb,0,255).astype(np.uint8)).save(p);return p
def material(name,c,rough=.6,metal=0,pattern=None):
 m=bpy.data.materials.new(name);m.use_nodes=True
 p=m.node_tree.nodes.get("Principled BSDF");p.inputs["Base Color"].default_value=(*c,1);p.inputs["Roughness"].default_value=rough;p.inputs["Metallic"].default_value=metal
 if pattern:
  color,style=pattern
  image=bpy.data.images.load(str(tex(name,color,style)),check_existing=True)
  t=m.node_tree.nodes.new("ShaderNodeTexImage");t.image=image;t.extension="REPEAT";m.node_tree.links.new(t.outputs["Color"],p.inputs["Base Color"])
 return m
MAT={
 "wall":material("Warm gypsum painted wall",(.78,.75,.69),.86,pattern=((213,218,212),"plaster")),
 "ext":material("Exterior mineral stucco",(.58,.60,.60),.84,pattern=((184,190,188),"concrete")),
 "floor":material("Hospital terrazzo tile",(.63,.64,.58),.4,pattern=((172,182,178),"tile")),
 "roof":material("Teal standing seam metal",(.055,.24,.25),.52,.27,pattern=((57,108,111),"concrete")),
 "slate":material("Anodized graphite metal",(.065,.095,.105),.35,.65),
 "white":material("Powder-coated white",(.78,.81,.79),.33,.15),
 "teal":material("Muted hospital teal",(.06,.28,.29),.5),
 "glass":material("Tinted glazing",(.045,.13,.17),.13,.32),
 "black":material("Dark rubber and screen",(.025,.037,.045),.42),
 "wood":material("Oak laminate",(.42,.25,.11),.52,pattern=((154,118,77),"wood")),
 "blue":material("Healthcare vinyl upholstery",(.09,.23,.35),.66),
 "linen":material("Clean textile and linen",(.83,.87,.85),.86),
 "green":material("Foliage",(.07,.28,.10),.79),
 "earth":material("Soil",(.16,.12,.075),.88),
 "red":material("Emergency red accent",(.52,.025,.025),.54),
 "ceiling":material("Acoustic white panels",(.74,.77,.75),.93,pattern=((209,215,210),"tile")),
 "light":material("Luminaire diffuser",(.9,.94,1),.36),
}
MAT["clear_glass"]=material("Ground floor translucent glazing",(.45,.61,.66),.14,.05)
g=MAT["clear_glass"].node_tree.nodes.get("Principled BSDF");g.inputs["Alpha"].default_value=.30
MAT["clear_glass"].surface_render_method="DITHERED"
p=MAT["light"].node_tree.nodes.get("Principled BSDF");p.inputs["Emission Color"].default_value=(.75,.86,1,1);p.inputs["Emission Strength"].default_value=1.7
def zone(name):
 c=bpy.data.collections.get(name)
 if not c:c=bpy.data.collections.new(name);bpy.context.scene.collection.children.link(c)
 return c
def move(o,z):
 c=zone(z)
 for old in list(o.users_collection):old.objects.unlink(o)
 c.objects.link(o);o["zone"]=z
 return o
def box(name,xyz,size,m,z,bevel=0,coll=False):
 # Build directly in local meters; avoid hundreds of context-dependent
 # operator calls and transform applications while retaining editable boxes.
 hx,hy,hz=(v/2 for v in size)
 verts=[(-hx,-hy,-hz),(hx,-hy,-hz),(hx,hy,-hz),(-hx,hy,-hz),(-hx,-hy,hz),(hx,-hy,hz),(hx,hy,hz),(-hx,hy,hz)]
 faces=[(3,2,1,0),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)]
 mesh=bpy.data.meshes.new(name);mesh.from_pydata(verts,[],faces);mesh.update();mesh.uv_layers.new(name="UVMap")
 o=bpy.data.objects.new(name,mesh);zone(z).objects.link(o);o.location=xyz;o["zone"]=z;o.data.materials.append(MAT[m])
 # Meter-scale box UVs are tiled on faces, preserving detail under close inspection.
 uv=o.data.uv_layers.active
 for poly in o.data.polygons:
  n=poly.normal;axis=max(range(3),key=lambda i:abs(n[i]));a,b=[i for i in range(3) if i!=axis]
  for li in poly.loop_indices:
   co=o.data.vertices[o.data.loops[li].vertex_index].co
   uv.data[li].uv=(co[a]*.85,co[b]*.85)
 if bevel:
  mod=o.modifiers.new("Edge chamfer","BEVEL");mod.width=bevel;mod.segments=2
  mod=o.modifiers.new("Weighted normals","WEIGHTED_NORMAL")
 if coll:
  COLL.append({"name":name,"zone":z,"center":list(xyz),"size":list(size)})
 return o
def cyl(name,xyz,r,depth,m,z,vertices=24,rot=(0,0,0),coll=False):
 bpy.ops.mesh.primitive_cylinder_add(vertices=vertices,radius=r,depth=depth,location=xyz,rotation=rot)
 o=bpy.context.object;o.name=name;o.data.materials.append(MAT[m]);move(o,z)
 for p in o.data.polygons:p.use_smooth=True
 if coll:COLL.append({"name":name,"zone":z,"center":list(xyz),"size":[r*2,r*2,depth]})
 return o
def sign(name,label,xyz,rot,size,z,material_name="teal"):
 c=bpy.data.curves.new(name,"FONT");c.body=label;c.size=size;c.extrude=.003;c.align_x="CENTER";c.align_y="CENTER"
 o=bpy.data.objects.new(name,c);zone(z).objects.link(o);o.location=xyz;o.rotation_euler=rot;o.data.materials.append(MAT[material_name]);o["zone"]=z
 return o
def segwall(name,axis,fixed,start,end,base,height,thick,m,z,coll=True):
 if end-start<=.001:return
 center=(start+end)*.5
 if axis=="x":box(name,(center,fixed,base+height/2),(end-start,thick,height),m,z,coll=coll)
 else:box(name,(fixed,center,base+height/2),(thick,end-start,height),m,z,coll=coll)
def doorwall(name,axis,fixed,start,end,gaps,z,base=0.08,height=3.05,thick=.18,m="wall"):
 cursor=start
 for i,(a,b) in enumerate(sorted(gaps)):
  segwall(name+"_Wall"+str(i),axis,fixed,cursor,a,base,height,thick,m,z)
  segwall(name+"_Lintel"+str(i),axis,fixed,a,b,2.23,height+base-2.23,thick,m,z)
  if axis=="x":
   for x in (a,b):box(name+"_Jamb",(x,fixed,1.15),(.07,thick+.07,2.23),"slate",z,.008)
   box(name+"_DoorHead",((a+b)/2,fixed,2.24),(b-a,.24,.07),"slate",z,.008)
   PORTALS.append({"name":name+str(i),"position":[(a+b)/2,fixed,.08],"width":b-a,"height":2.15})
  else:
   for y in (a,b):box(name+"_Jamb",(fixed,y,1.15),(thick+.07,.07,2.23),"slate",z,.008)
   box(name+"_DoorHead",(fixed,(a+b)/2,2.24),(.24,b-a,.07),"slate",z,.008)
   PORTALS.append({"name":name+str(i),"position":[fixed,(a+b)/2,.08],"width":b-a,"height":2.15})
  cursor=b
 segwall(name+"_WallEnd",axis,fixed,cursor,end,base,height,thick,m,z)
def windowwall(name,axis,fixed,start,end,windows,z,base=.08,height=3.05,thick=.27):
 cursor=start
 for i,(a,b) in enumerate(sorted(windows)):
  segwall(name+"_Solid",axis,fixed,cursor,a,base,height,thick,"ext",z)
  segwall(name+"_Sill",axis,fixed,a,b,base,.78,thick,"ext",z)
  segwall(name+"_Header",axis,fixed,a,b,base+2.36,height-2.36,thick,"ext",z)
  center=(a+b)*.5
  if axis=="x":
   box(name+"_Glass",(center,fixed,base+1.57),(b-a,.045,1.58),"clear_glass",z)
   for xx in (a,center,b):box(name+"_Mullion",(xx,fixed,base+1.57),(.052,.10,1.60),"slate",z,.004)
   for zz in (base+.78,base+2.36):box(name+"_Frame",(center,fixed,zz),(b-a,.10,.06),"slate",z,.004)
  else:
   box(name+"_Glass",(fixed,center,base+1.57),(.045,b-a,1.58),"clear_glass",z)
   for yy in (a,center,b):box(name+"_Mullion",(fixed,yy,base+1.57),(.10,.052,1.60),"slate",z,.004)
   for zz in (base+.78,base+2.36):box(name+"_Frame",(fixed,center,zz),(.10,b-a,.06),"slate",z,.004)
  cursor=b
 segwall(name+"_SolidEnd",axis,fixed,cursor,end,base,height,thick,"ext",z)
# Existing footprint 20 x 15 m. Old exterior was a solid LOD shell; derivative is hollow.
box("Paved apron",(0,0,.02),(20.25,15.4,.04),"ext","Exterior")
box("Ground floor terrazzo slab",(0,0,.05),(19.2,13.6,.10),"floor","Ground",coll=True)
# Front entry clear and real. Front-side windows separated from the door opening.
windowwall("FrontWestFacade","x",-6.9,-9.6,-1.65,[(-8.7,-6.9),(-5.4,-3.6)],"Exterior")
windowwall("FrontEastFacade","x",-6.9,1.65,9.6,[(2.9,4.7),(6.0,7.8)],"Exterior")
doorwall("Entrance","x",-6.9,-1.65,1.65,[(-1.4,1.4)],"Exterior",thick=.27,m="ext")
windowwall("WestFacade","y",-9.6,-6.9,6.9,[(-5.8,-4),(-2.6,-.8),(1.0,2.8),(4.2,6.0)],"Exterior")
windowwall("EastFacade","y",9.6,-6.9,6.9,[(-5.8,-4),(-2.6,-.8),(1.0,2.8),(4.2,6.0)],"Exterior")
windowwall("BackFacade","x",6.9,-9.6,9.6,[(-8.5,-6.7),(-5.1,-3.3),(2.7,4.5),(6.1,7.9)],"Exterior")
# Real hallway-to-room portal gaps and full height partitions.
for side in (-1,1):
 x=side*1.45;prefix="West" if side<0 else "East"
 doorwall(prefix+"CorridorPartitions","y",x,-6.75,6.75,[(-5.1,-3.7),(-.55,.85),(3.65,5.05)],"Ground")
 x1,x2=(-9.45,-1.5) if side<0 else (1.5,9.45)
 for y in (-1.7,2.15):
  segwall(prefix+"RoomSeparator","x",y,x1,x2,.08,3.05,.18,"wall","Ground")
# Six genuinely open examination/room doors, hinged into their rooms.
for side in (-1,1):
 for low in (-5.10,-.55,3.65):
  y=low+.10;x=side*(1.45+.57)
  box("Open healthcare room leaf",(x,y,1.16),(1.14,.065,2.14),"white","Ground",.018,True)
  box("Door protective kick plate",(x,y+.039,0.27),(1.04,.018,.28),"slate","Ground",.004)
  box("Door push plate",(x+side*.42,y+.050,1.07),(.09,.028,.24),"slate","Ground",.006)
  box("Door lever",(x+side*.43,y+.085,1.08),(.21,.05,.045),"slate","Ground",.008)
# Upper-level envelopes only, marked locked; no stacked pretend rooms.
for floor,x1,x2 in [(1,-9.6,9.6),(2,0.0,9.6)]:
 z0=3.18*floor
 box(f"Locked upper slab {floor}",((x1+x2)/2,0,z0-.06),(x2-x1,13.8,.12),"ceiling","UpperEnvelope")
 for y,side in [(-6.9,"Front"),(6.9,"Rear")]:
  # Continuous backing closes gaps between rainscreen facade panels.
  retreat=.12 if y<0 else -.12
  box("Continuous upper facade backing",((x1+x2)/2,y+retreat,z0+1.56),(x2-x1,.20,3.16),"ext","UpperEnvelope")
  for x in np.arange(x1+1.1,x2-0.7,2.05):
   box(f"Floor {floor} {side} architectural panel",(float(x),y,z0+1.45),(2.03,.24,3.02),"ext","UpperEnvelope")
   box("Exterior window glass",(float(x),y+(-.13 if y<0 else .13),z0+1.62),(1.45,.035,1.42),"glass","UpperEnvelope",.006)
   for dx in (-.72,0,.72):box("Glazing mullion",(float(x)+dx,y+(-.16 if y<0 else .16),z0+1.62),(.045,.085,1.52),"slate","UpperEnvelope")
 for x in (x1,x2):
  box("Upper side wall",(x,0,z0+1.56),(.24,13.8,3.16),"ext","UpperEnvelope")
  sign_x=-1 if x<0 else 1
  for y in (-5.6,-3.2,-.8,1.6,4.0):
   box("Side facade glazing",(x+sign_x*.127,y,z0+1.62),(.04,1.44,1.42),"glass","UpperEnvelope",.008)
   for dy in (-.73,0,.73):box("Side glazing mullion",(x+sign_x*.16,y+dy,z0+1.62),(.08,.045,1.52),"slate","UpperEnvelope")
   box("Side sill",(x+sign_x*.18,y,z0+.89),(.13,1.54,.085),"white","UpperEnvelope",.006)
 for y in (-6.96,6.96):
  box("Floor fascia",((x1+x2)/2,y,z0+.02),(x2-x1+.08,.14,.18),"roof","UpperEnvelope",.012)
# Asymmetrical teal roofs, parapet, ventilation and functional entrance canopy.
for x,sz,top in [(-4.8,9.6,6.28),(4.8,9.6,9.42)]:
 box("Seamed roof",(x,0,top),(sz+.25,14.0,.18),"roof","UpperEnvelope",.02)
 for yy in (-6.95,6.95):box("Roof parapet",(x,yy,top+.18),(sz+.25,.15,.36),"roof","UpperEnvelope",.01)
 for xx in np.arange(x-sz/2+.3,x+sz/2,.7):box("Roof seam",(float(xx),0,top+.11),(.018,13.9,.035),"slate","UpperEnvelope")
 for xx in (x-sz/2,x+sz/2):box("Roof side parapet",(xx,0,top+.17),(.15,13.95,.36),"roof","UpperEnvelope",.012)
 box("Rooftop air unit",(x+1.2,2.4,top+.47),(2.05,1.18,.77),"slate","UpperEnvelope",.035)
 box("Air unit cap",(x+1.2,2.4,top+.88),(2.20,1.30,.09),"white","UpperEnvelope",.018)
 for zz in np.linspace(top+.24,top+.70,7):
  box("Vent louver",(x+1.2,1.79,float(zz)),(1.84,.055,.045),"white","UpperEnvelope",.004)
 for yy in (-3.2,4.2):
  cyl("Rooftop service vent",(x-2.25,yy,top+.32),.18,.48,"slate","UpperEnvelope",28)
  cyl("Vent rain cap",(x-2.25,yy,top+.60),.23,.08,"white","UpperEnvelope",28)
box("Entrance canopy",(0,-7.34,2.62),(5.2,2.35,.18),"roof","Exterior",.03)
for x in (-2.35,2.35):box("Canopy support",(x,-8.18,1.27),(.18,.18,2.54),"slate","Exterior",.018,True)
box("Hospital sign backing",(0,-7.07,2.96),(5.0,.09,.40),"teal","Exterior",.025)
sign("Hospital exterior sign","ORIGINFALL  MEDICAL  CENTRE",(0,-7.125,2.96),(math.pi/2,0,0),.19,"Exterior","white")
# Real doorway remains open; panels slide alongside the opening.
for x in (-2.0,2.0):
 box("Retracted glazed entry panel",(x,-7.06,1.17),(1.02,.055,2.10),"glass","Exterior",.008)
 for dx in (-.53,.53):box("Entry door metal frame",(x+dx,-7.08,1.17),(.055,.09,2.18),"slate","Exterior",.006)
box("Entry door track",(0,-7.09,2.31),(5.22,.12,.12),"slate","Exterior",.015)
for side in (-1,1):
 x=side*9.6
 box("Rain downpipe",(x+side*.17,-6.64,4.6),(.085,.085,8.8 if side>0 else 5.8),"slate","Exterior",.008)
 box("Ground level facade base stripe",(x+side*.14,0,.24),(.07,13.7,.38),"slate","Exterior",.008)
# Actual interior room prop helpers, no clinical procedure simulation.
def bench(x,y,z):
 box("Waiting bench cushion",(x,y,.49),(2.1,.5,.12),"blue",z,.055,True)
 box("Waiting bench back",(x,y+.23,.79),(2.1,.11,.64),"blue",z,.04)
 for dx in (-.8,.8):box("Bench powder-coated leg",(x+dx,y,.23),(.08,.38,.42),"slate",z,.008)
def desk(x,y,z):
 box("Counter worktop",(x,y,.94),(2.45,.70,.08),"wood",z,.03)
 box("Reception counter front",(x,y+.22,.49),(2.35,.19,.89),"teal",z,.02,True)
 for dx in (-1.10,1.10):box("Desk support",(x+dx,y,.48),(.12,.6,.85),"white",z,.01)
 box("Monitor screen",(x-.65,y,1.22),(.47,.05,.31),"black",z,.015);box("Monitor stand",(x-.65,y,1.02),(.10,.10,.16),"slate",z,.01)
 box("Check-in keyboard",(x-.65,y-.18,1.0),(.40,.16,.025),"black",z,.005)
def cabinet(x,y,z,width=1.1):
 box("Storage cabinet",(x,y,.80),(width,.47,1.55),"white",z,.02,True)
 for zz in (.42,.9,1.35):box("Cabinet pull",(x,y-.245,zz),(.25,.028,.055),"slate",z,.008)
def bed(x,y,z):
 box("Bed base",(x,y,.45),(1.0,2.1,.12),"slate",z,.025,True)
 box("Mattress",(x,y,.59),(1.03,2.02,.18),"linen",z,.065)
 box("Blanket",(x,y-.38,.71),(1.01,1.07,.055),"blue",z,.035)
 box("Pillow",(x,y+.65,.76),(.76,.37,.12),"linen",z,.08)
 for yy in (-.9,.9):box("Bed head or foot rail",(x,y+yy,.78),(1.04,.09,.51),"white",z,.025)
 for xx in (-.39,.39):
  for yy in (-.72,.72):
   cyl("Bed wheel",(x+xx,y+yy,.14),.105,.065,"black",z,20,(0,math.pi/2,0))
 for xx in (-.47,.47):box("Bed side guard",(x+xx,y,.78),(.055,1.05,.18),"slate",z,.014)
def plant(x,y,z):
 cyl("Planter",(x,y,.20),.22,.39,"white",z,24)
 cyl("Soil",(x,y,.40),.195,.02,"earth",z,24)
 for i in range(7):
  a=i*math.tau/7;xx=x+.14*math.cos(a);yy=y+.14*math.sin(a)
  bpy.ops.mesh.primitive_uv_sphere_add(segments=12,ring_count=6,location=(xx,yy,.60+(i%3)*.05));o=bpy.context.object;o.name="Decorative foliage";o.scale=(.12,.065,.24);o.rotation_euler=(.35*math.sin(a),.35*math.cos(a),a);o.data.materials.append(MAT["green"]);move(o,z)
rooms={"Waiting":(-5.0,-4.4),"Triage":(5.0,-4.4),"Exam":(-5.0,.3),"Consult":(5.0,.3),"Ward":(-5.0,4.5),"Supply":(5.0,4.5)}
desk(-6.25,-3.15,"Waiting");bench(-6.9,-6.0,"Waiting");bench(-6.9,-1.95,"Waiting");plant(-9,-6.3,"Waiting")
desk(6.8,-2.75,"Triage");bed(8.0,-5.15,"Triage");cabinet(8.4,-2.05,"Triage")
bed(-7.5,.2,"Exam");cabinet(-8.65,1.65,"Exam");desk(-4.1,1.48,"Exam")
desk(6.35,1.35,"Consult");bench(6.8,-1.15,"Consult");cabinet(8.4,1.55,"Consult")
bed(-7.65,4.6,"Ward");bed(-8.0,5.9,"Ward");cabinet(-8.6,2.6,"Ward")
for x in (6.0,7.4,8.8):cabinet(x,6.15,"Supply",1.10)
# Corridor wayfinding, floor trim, ceiling, vents and limited fixtures.
for x,sgn in [(-1.46,1),(1.46,-1)]:
 for y,label in [(-4.4,"WAITING" if x<0 else "TRIAGE"),(.15,"EXAM" if x<0 else "CONSULT"),(4.35,"WARD" if x<0 else "SUPPLIES")]:
  sign("Room signage",label,(x+sgn*.13,y,2.48),(math.pi/2,0,math.pi/2*sgn),.13,"Ground","teal")
# Wall guards, directional stripe and baseboards following actual solid wall segments.
for x,sgn in [(-1.45,1),(1.45,-1)]:
 for a,b in [(-6.72,-5.10),(-3.70,-.55),(.85,3.65),(5.05,6.72)]:
  if b-a<.1:continue
  yy=(a+b)/2
  box("Corridor lower wall protection",(x+sgn*.102,yy,.52),(.025,b-a,.82),"teal","Ground",.005)
  box("Corridor wall rail cap",(x+sgn*.135,yy,.99),(.09,b-a,.085),"wood","Ground",.015)
  box("Corridor skirting",(x+sgn*.125,yy,.145),(.07,b-a,.12),"slate","Ground",.005)
# Wayfinding markers safely on floor and back wall, non-obstructing.
for x in (-1.18,1.18):box("Wayfinding floor stripe",(x,0,.102),(.045,13.25,.004),"teal","Ground")
box("Information board",(.0,6.72,1.68),(1.08,.055,.66),"teal","Ground",.025)
sign("Information board lettering","WARD  /  EXAMS",(0,6.685,1.69),(math.pi/2,0,0),.13,"Ground","white")
for side in (-1,1):
 x=side*1.32
 for y in (-3.30,1.25):
  box("Wall mounted sanitizer dispenser",(x,y,1.16),(.12,.17,.26),"white","Ground",.026)
  box("Dispenser nozzle shadow",(x-side*.065,y,1.055),(.025,.09,.04),"slate","Ground")
for yy in (-5,-2.5,0,2.5,5):
 box("Recessed corridor light",(0,yy,3.015),(.72,1.12,.045),"light","Ground")
 box("Fixture rim",(0,yy,3.047),(.80,1.20,.035),"slate","Ground",.006)
for name,(x,y) in rooms.items():
 box("Room ceiling panel luminaire",(x,y,3.015),(1.1,.55,.046),"light",name)
 box("Ceiling air vent",(x+1.35,y,3.015),(.45,.45,.055),"slate",name,.012)
# Ground ceiling is the locked second-floor slab. Actual floor access is limited to ground.
# AABB path verification for capsule-center at 1.1 m height (room-level pilot, no pretend stairs).
from collections import deque
step=.25;rad=.24
def blocked(x,y):
 if not (-9.3<x<9.3 and -7.0<y<6.65):return True
 for c in COLL:
  px,py,pz=c["center"];sx,sy,sz=c["size"]
  if pz+sz/2<.27 or pz-sz/2>1.65:continue
  if abs(x-px)<sx/2+rad and abs(y-py)<sy/2+rad:return True
 return False
def grid(p):return (round(p[0]/step),round(p[1]/step))
start=grid((0,-6.25));front=deque([start]);seen={start};assert not blocked(0,-6.25)
while front:
 a=front.popleft()
 for u,v in ((1,0),(-1,0),(0,1),(0,-1)):
  b=(a[0]+u,a[1]+v)
  if b not in seen and not blocked(b[0]*step,b[1]*step):seen.add(b);front.append(b)
reachable={k:grid(v) in seen for k,v in rooms.items()}
# Render/QA boundary: actual walkable ground floor only; verify all chosen centers.
assert all(reachable.values()),reachable
metadata={"parent_visual_id":"PBL-000039","first_person_variant_id":ID,"state":"ground-floor art pilot, not yet game integrated","existing_nominal_footprint_m":[20,15],"entry_m":[0,-6.25,.12],"accessible_floors":[0],"locked_upper_envelopes":[1,2],"rooms":rooms,"portals":PORTALS,"collision_aabbs":COLL,"ground_grid_reachable":reachable,"reachable_grid_cells":len(seen),"units":"Blender Z-up meters; GLB exported Y-up; explicit adapter needed"}
(OUT/"hospital_pilot_metadata.json").write_text(json.dumps(metadata,indent=2)+"\n")
# Save editable master, independent from all city-builder assets.
bpy.ops.file.pack_all();bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(OUT/(ID+".blend")),compress=True)
print("HOSPITAL_PILOT_MASTER",json.dumps({"rooms":len(rooms),"all_targets_reachable":all(reachable.values()),"portals":len(PORTALS),"static_collision_candidates":len(COLL),"objects":len(bpy.context.scene.objects)}),flush=True)
