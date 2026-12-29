"""Selective functional first-person facilities: ancient granary, technical
college and rural veterinary/ecology station. Existing visual IDs only."""
import os,sys,math
from pathlib import Path
arg=sys.argv[sys.argv.index("--")+1]
SPEC={"granary":("BLD-000027_FP_PILOT","granary_pilot",12.,8.716484),
      "tech_college":("PBL-000046_FP_PILOT","tech_college_pilot",18.3,14.3),
      "vet_station":("PBL-000062_FP_PILOT","vet_station_pilot",14.3,12.3)}
ID,FOLDER,W,D=SPEC[arg];os.environ["FACILITY_ID"]=ID;os.environ["FACILITY_FOLDER"]=FOLDER
sys.path.insert(0,str(Path(__file__).resolve().parent))
from facility_common import *
from PIL import ImageDraw
add_materials()
MAT["steel"]=material("Brushed equipment metal",(.42,.45,.46),.32,.75)
MAT["composite"]=material("Off-white laboratory composite",(.72,.74,.72),.46)
MAT["warmbrick"]=material("Ancient earthen brick and mortar",(.49,.31,.18),.87,pattern=((163,116,81),"concrete"))
MAT["roofclay"]=material("Ancient fired clay roof tile",(.41,.17,.075),.74,pattern=((131,76,50),"tile"))
MAT["stoneblock"]=material("Granary rough sandstone plinth",(.42,.37,.28),.82,pattern=((131,112,86),"concrete"))
MAT["burlap"]=material("Original coarse woven sack cloth",(.57,.41,.23),.94)
MAT["grain"]=material("Original dry grain surface",(.48,.33,.11),.89)
MAT["linen"]=material("Washable plain textile",(.83,.86,.80),.85)
def original_grain_textures():
 # Bounded original art maps, not photographs or quantities. Tiny ovoid
 # shapes and woven warp/weft support convincing close-range stock surfaces.
 n=512
 rng=np.random.default_rng(27027)
 img=Image.new("RGB",(n,n),(119,91,52));d=ImageDraw.Draw(img)
 for i in range(5200):
  x,y=(int(v) for v in rng.integers(-8,n+5,2));rx=int(rng.integers(2,6));ry=int(rng.integers(1,4))
  tone=int(rng.integers(-22,30));c=(max(0,min(255,170+tone)),max(0,min(255,128+tone)),max(0,min(255,61+tone)))
  d.ellipse((x-rx,y-ry,x+rx,y+ry),fill=c,outline=(108,78,43))
  if i%3==0:d.line((x-rx+1,y-ry+1,x+1,y-ry+1),fill=(203,165,100),width=1)
 p=TEX/"original_grain_albedo.jpg";img.save(p,quality=91,subsampling=0)
 Y,X=np.indices((n,n),dtype=np.float32)
 weave=np.sin(X*math.tau/5)*3.6+np.sin(Y*math.tau/6)*4.5+np.sin(X*math.tau/5)*np.sin(Y*math.tau/6)*2.5
 weave+=rng.normal(0,1.6,(n,n))
 rgb=np.clip(np.array([158,123,83])[None,None,:]+weave[:,:,None],0,255).astype(np.uint8)
 p2=TEX/"original_burlap_albedo.jpg";Image.fromarray(rgb).save(p2,quality=92,subsampling=0)
 for mat,path in [(MAT["grain"],p),(MAT["burlap"],p2)]:
  n=mat.node_tree.nodes.new("ShaderNodeTexImage");n.image=bpy.data.images.load(str(path),check_existing=True)
  mat.node_tree.links.new(n.outputs["Color"],mat.node_tree.nodes.get("Principled BSDF").inputs["Base Color"])
def panel_y(x,y,z,label):
 box("Partition reference board",(x,y,1.64),(.86,.060,.78),"slate",z,.008)
 box("Printed reference page",(x,y-.036,1.64),(.78,.013,.70),"paper",z)
 sign("Reference title",label,(x,y-.045,1.86),(math.pi/2,0,0),.08,z,"teal")
 for i in range(4):box("Reference graph line",(x,y-.046,1.68-i*.105),(.52-.047*i,.008,.018),"teal",z)
def marker(label,x,y,z,side):
 box("Door plate",(x,y,2.38),(.075,1.04,.21),"teal",z,.004)
 sign("Room marker",label,(x+.044*side,y,2.38),(math.pi/2,0,math.pi/2*side),.086,z,"white")
def facade(W,D,entry=3.0):
 x0=W/2-.22;y0=D/2-.22
 box("Ground plinth",(0,0,.025),(W,D,.05),"concrete","Exterior")
 box("Ground floor",(0,0,.06),(W-.45,D-.45,.12),"floor","Ground",coll=True)
 for xa,xb in [(-x0,-entry/2),(entry/2,x0)]:
  n=max(1,int((xb-xa)/3.4));wins=[]
  for i in range(n):
   a=xa+(xb-xa)*i/n+.45;b=xa+(xb-xa)*(i+1)/n-.45
   if b-a>.62:wins.append((a,b))
  windowwall("Front glazed exterior","x",-y0,xa,xb,wins,"Exterior")
 doorwall("Main entry","x",-y0,-entry/2,entry/2,[(-entry/2+.1,entry/2-.1)],"Exterior",thick=.26,m="ext")
 for x in (-x0,x0):
  n=max(1,int(D/3.8));wins=[(-y0+2*y0*i/n+.48,-y0+2*y0*(i+1)/n-.48) for i in range(n)]
  windowwall("Side exterior","y",x,-y0,y0,wins,"Exterior")
 n=max(1,int(W/4.0));wins=[(-x0+2*x0*i/n+.48,-x0+2*x0*(i+1)/n-.48) for i in range(n)]
 windowwall("Rear exterior","x",y0,-x0,x0,wins,"Exterior")
 return x0,y0
def partition_rooms(x0,y0,hall,rows):
 for side in (-1,1):
  for i,(lo,hi) in enumerate(rows):
   cy=(lo+hi)/2;doorwall("Room entrance","y",side*hall,lo,hi,[(cy-.72,cy+.72)],"Ground")
   if i:
    xa,xb=(-x0+.135,-hall) if side<0 else (hall,x0-.135)
    segwall("Opaque internal partition","x",lo,xa,xb,.08,3.05,.18,"wall","Ground")
   for a,b in ((lo+.14,cy-.83),(cy+.83,hi-.14)):
    if b>a:box("Ground corridor baseboard",(side*(hall-.12),(a+b)/2,.17),(.032,b-a,.10),"slate","Ground",.003)
def room_finish(parent,x0,y0,rooms,cams,hall,light=True):
 if light:
  for y in np.arange(-y0+1.2,y0-.6,2.5):light_fixture(0,float(y),"Ground")
 rooms["EntryAisle"]=(0,-y0+.84);cams.append({"name":"Cutaway","position":[0,0,max(W,D)*1.3],"target":[0,0,0],"cutaway":True})
 finalize(parent,[W,D],[0,-y0+.55,.12],rooms,[-x0+.14,x0-.14,-y0+.105,y0-.105],cams)
def counter(x,y,w,d,z,mat="composite"):
 box("Supported casework",(x,y,.52),(w,d,.88),"white",z,.012,True)
 box("Counter top",(x,y,.99),(w+.08,d+.08,.075),mat,z,.014)
 for xx in np.arange(x-w/2+.25,x+w/2,.47):box("Casework drawer pull",(float(xx),y-d/2-.016,.79),(.21,.030,.032),"slate",z,.004)
def sturdy_bench(x,y,z,w=2.2,depth=.78):
 box("Workshop worktop",(x,y,.95),(w,depth,.10),"wood",z,.02,True)
 for dx in (-w/2+.12,w/2-.12):
  for dy in (-depth/2+.11,depth/2-.11):box("Workshop bench leg",(x+dx,y+dy,.52),(.085,.085,.80),"slate",z,.005)
 box("Lower bench shelf",(x,y,.34),(w-.24,depth-.13,.065),"wood",z,.012)
 for dx in (-w/2+.17,w/2-.17):beam("Bench diagonal brace",(x+dx,y-depth/2+.08,.25),(x+dx,y+depth/2-.08,.83),.043,"slate",z)
def bench_stool(x,y,z):
 box("Stool round seat",(x,y,.57),(.42,.42,.09),"blue",z,.065,True)
 for dx in (-.15,.15):
  for dy in (-.15,.15):box("Stool support leg",(x+dx,y+dy,.31),(.042,.042,.43),"slate",z,.005)
def notebook(x,y,z):
 box("Book cloth cover",(x,y,.811),(.22,.31,.024),"teal",z,.004)
 box("Page block",(x,y,.826),(.21,.29,.017),"paper",z,.003)
 box("Top cover",(x,y,.839),(.22,.31,.009),"blue",z,.003)
 box("Pencil",(x+.17,y,.80),(.015,.145,.015),"wood",z,.003)
def monitor(x,y,z,base=.99):
 box("Monitor stand",(x,y,base+.04),(.31,.28,.06),"slate",z,.005)
 box("Monitor riser",(x,y,base+.19),(.055,.065,.29),"slate",z,.005)
 box("Monitor panel",(x,y,base+.42),(.47,.071,.31),"slate",z,.015)
 box("Display glass",(x,y-.040,base+.42),(.43,.012,.27),"glass",z,.005)
 for i in range(4):box("Display status line",(x-.07,y-.047,base+.49-i*.042),(.21-i*.031,.004,.012),"light",z)
def roof_rafters(w,d,eave,peak,mat="timber"):
 for yy in np.arange(-d/2+.5,d/2-.4,1.75):
  beam("Interior roof rafter",(-w/2,float(yy),eave),(0,float(yy),peak),.095,mat,"Roof")
  beam("Interior roof rafter",(0,float(yy),peak),(w/2,float(yy),eave),.095,mat,"Roof")
  beam("Roof tie beam",(-w/2,float(yy),eave),(w/2,float(yy),eave),.105,mat,"Roof")
def metal_roof(w,d,eave,peak,mat="roof"):
 roof_gable("Pitched standing seam roof",w/2,d/2,eave,peak,"Roof",mat=mat)
 for yy in np.arange(-d/2+.5,d/2-.3,1.25):
  for signx in (-1,1):
   # Lower ribs embed into sheet top, with endpoints inside eaves.
   beam("Standing seam rib",(signx*.03,float(yy),peak+.048),(signx*(w/2-.09),float(yy),eave+.048),.033,"slate","Roof")
 cyl("Continuous metal roof ridge cap",(0,0,peak+.044),.066,d+.10,"roof","Roof",24,rot=(math.pi/2,0,0))
 roof_rafters(w,d,eave-.12,peak-.13,"slate")
def grain_bin(x,y,z):
 box("Raised granary bin base",(x,y,.19),(1.66,1.19,.14),"timber",z,.012,True)
 for dx in (-.77,.77):
  box("Bin long side plank",(x+dx,y,.53),(.08,1.16,.67),"barnwall",z,.009)
 for dy in (-.55,.55):
  box("Bin end plank",(x,y+dy,.53),(1.61,.075,.67),"barnwall",z,.009)
 for dx in (-.72,.72):
  for dy in (-.49,.49):box("Sturdy bin corner post",(x+dx,y+dy,.48),(.11,.11,.74),"timber",z,.008)
 for dy in (-.52,.52):box("Bin edge cap",(x,y+dy,.872),(1.65,.09,.055),"wood",z,.009)
 for dx in (-.75,.75):box("Bin long edge cap",(x+dx,y,.872),(.09,.942,.055),"wood",z,.009)
 box("Dry grain layer",(x,y,.79),(1.43,.97,.035),"grain",z,.01)
def grain_sack(x,y,z,seed):
 # Closed, irregular cloth bag with gathered collar, real profile rings and
 # UV weave, supported on the floor. Original master geometry remains intact.
 N=28;profiles=[(.12,.16,.15),(.17,.21,.19),(.29,.25,.205),(.44,.255,.215),(.59,.21,.18),(.69,.135,.12),(.73,.09,.085),(.77,.09,.083),(.80,.066,.061)]
 vv=[];uv=[];fs=[]
 for j,(height,rx,ry) in enumerate(profiles):
  for i in range(N):
   a=math.tau*i/N;noise=1+.055*math.sin(a*5+seed+j*.9)+.035*math.cos(a*8-j*.7)
   vv.append((x+rx*math.cos(a)*noise,y+ry*math.sin(a)*noise,height+.008*math.sin(a*4+seed)*(j>3)))
   uv.append((i/N*3,j/(len(profiles)-1)*3))
 for j in range(len(profiles)-1):
  for i in range(N):
   a=j*N+i;b=j*N+(i+1)%N;fs.append((a,b,b+N,a+N))
 fs.append(tuple(reversed(range(N))));fs.append(tuple(range((len(profiles)-1)*N,len(profiles)*N)))
 me=bpy.data.meshes.new("Rounded grain sack");me.from_pydata(vv,[],fs);me.update();uvl=me.uv_layers.new(name="UVMap")
 for p in me.polygons:
  p.use_smooth=True
  for li in p.loop_indices:uvl.data[li].uv=uv[me.loops[li].vertex_index]
 ob=bpy.data.objects.new("Rounded grain sack",me);zone(z).objects.link(ob);ob["zone"]=z;me.materials.append(MAT["burlap"])
 bpy.ops.mesh.primitive_torus_add(major_segments=20,minor_segments=6,major_radius=.080,minor_radius=.009,location=(x,y,.755))
 tie=bpy.context.object;tie.name="Twisted cord closure";tie.data.materials.append(MAT["timber"]);move(tie,z)
 COLL.append({"name":"Grain sack collision","zone":z,"center":[x,y,.46],"size":[.52,.45,.69]})
def granary():
 original_grain_textures()
 MAT["ext"]=MAT["warmbrick"];MAT["wall"]=MAT["warmbrick"];MAT["floor"]=MAT["timber"];MAT["roof"]=MAT["roofclay"]
 x0=W/2-.22;y0=D/2-.22
 box("Sandstone plinth slab",(0,0,.035),(W,D,.07),"stoneblock","Exterior")
 box("Timber plank floor",(0,0,.06),(W-.44,D-.44,.12),"floor","Ground",coll=True)
 # Bronze Age community store: timber reinforced clay-masonry walls and
 # genuine raised vent apertures, no electric fittings or glass curtain wall.
 doorwall("Granary public door","x",-y0,-x0,x0,[(-1.02,1.02)],"Exterior",thick=.32,m="ext")
 segwall("Solid masonry rear wall","x",y0,-x0,x0,.08,3.05,.32,"ext","Exterior")
 for side in (-1,1):segwall("Solid clay brick side wall","y",side*x0,-y0,y0,.08,3.05,.32,"ext","Exterior")
 for side in (-1,1):
  for y in np.arange(-y0+.30,y0-.10,1.35):
   box("Masonry base course",(side*(x0+.165),float(y),.30),(.085,1.25,.38),"stoneblock","Exterior",.013)
  for y in (-y0+.19,0,y0-.19):
   box("Timber side wall pilaster",(side*(x0-.12),y,1.60),(.18,.19,3.08),"timber","Exterior",.012)
 for x in (-x0+.35,-3.0,3.0,x0-.35):
  box("Granary facade timber reinforcement",(x,-y0-.11,1.59),(.18,.19,2.9),"timber","Exterior",.01)
 box("Heavy lintel above open gate",(0,-y0-.08,2.42),(2.50,.35,.26),"timber","Exterior",.025)
 for side in (-1,1):
  box("Open timber door leaf parked against facade",(side*1.58,-y0-.12,1.13),(1.0,.10,2.11),"barnwall","Exterior",.016)
  for zz in (.35,1.08,1.87):box("Gate cross brace",(side*1.58,-y0-.19,zz),(.94,.08,.12),"timber","Exterior",.009)
 # Raised timber vent grilles inset against the masonry (scenic, not
 # falsely advertising a second walkable entrance).
 for x in (-3.75,3.75):
  box("Recessed dark vent",(x,-y0-.18,2.48),(.80,.10,.50),"black","Exterior",.006)
  for i in range(5):box("Timber vent slat",(x-.30+i*.15,-y0-.245,2.48),(.075,.065,.47),"timber","Exterior",.004)
 roof_gable("Ancient pitched clay roof",W/2-.04,D/2-.04,3.18,4.56,"Roof",mat="roof")
 cyl("Continuous clay ridge cap",(0,0,4.57),.087,D+.10,"roof", "Roof",24,rot=(math.pi/2,0,0))
 # Small roof tile overlap strips and exposed interior tie-beams.
 for s in (-1,1):
  slope=math.atan2(1.38,W/2)
  for xx in np.arange(.42,W/2-.17,.53):
   z=4.56-(xx/(W/2))*1.38+.063
   rib=box("Clay tile course edge",(s*xx,0,z),(.054,D-.03,.034),"rust","Roof",.004);rib.rotation_euler.y=s*slope
 roof_rafters(W-.48,D-.48,3.02,4.35,"timber")
 for yy in (-2.65,0,2.65):
  for sgn in (-1,1):box("Interior timber structural post",(sgn*4.75,yy,1.49),(.18,.18,2.77),"timber","Ground",.012,True)
 for y in (-2.15,.0,2.15):
  grain_bin(-3.15,y,"WestStorage");grain_bin(3.15,y,"EastStorage")
 for i,(x,y) in enumerate([(-4.82,-2.2),(-4.82,-1.45),(-4.82,1.40),(-4.82,2.19),(4.82,-2.15),(4.82,2.12),(-3.65,-3.25),(3.65,3.24)]):
  grain_sack(x,y,"ReserveStock",i+1)
 for side in (-1,1):
  box("Loading stool bench",(side*2.20,-3.15,.56),(1.05,.45,.11),"wood","Loading",.016,True)
  for xx in (-.42,.42):
   for yy in (-.16,.16):box("Loading bench leg",(side*2.2+xx,-3.15+yy,.315),(.08,.08,.44),"timber","Loading",.006)
 sign("Community granary entry marker","COMMUNITY GRANARY",(0,-y0-.27,2.47),(math.pi/2,0,0),.14,"Exterior","paper")
 rooms={"WestLoading":(-1.40,-2.2),"EastLoading":(1.40,-2.2),"WestStorage":(-1.42,1.85),"EastStorage":(1.42,1.85),"ReserveAisle":(0,2.8)}
 cams=[{"name":"Exterior","position":[17,-18,11],"target":[0,0,2.]},{"name":"StorageAisle","position":[0,-2.30,1.65],"target":[-2.75,1.0,.9]},{"name":"Loading","position":[0,-3.2,1.63],"target":[3.25,-.85,.82]}]
 room_finish("BLD-000027",x0,y0,rooms,cams,1.45,False)

def tech_college():
 MAT["ext"]=material("Technical institute warm brick",(.42,.22,.15),.84,pattern=((148,83,65),"concrete"))
 MAT["wall"]=MAT["school_wall"]
 x0,y0=facade(W,D,3.15);hall=1.40;rows=[(-y0+.13,0),(0,y0-.13)]
 partition_rooms(x0,y0,hall,rows)
 # A compact vocational workshop with two asymmetrical clerestory volumes,
 # steel frame, brick facade and service roll-up shutter. Single floor.
 box("Ground ceiling",(0,0,3.19),(W-.5,D-.5,.18),"ceiling","Roof")
 for side in (-1,1):
  hw=W/4-.15;xx=side*(W/4-.07);ang=math.atan2(1.1,hw*2)
  b=box("Sloped technical hall roof",(xx,0,3.76),(math.hypot(hw*2,1.1),D-.04,.13),"roof","Roof",.013);b.rotation_euler.y=ang
  box("Clerestory window band",(xx-hw+.05,0,3.78),(.075,D-.40,1.01),"glass","Roof",.009)
  for yy in np.arange(-y0+.25,y0-.2,1.4):box("Clerestory mullion",(xx-hw,float(yy),3.78),(.12,.055,1.06),"slate","Roof",.004)
  for yy in np.arange(-D/2+.50,D/2-.3,1.35):beam("Workshop roof seam",(xx-hw+.04,float(yy),4.37),(xx+hw-.04,float(yy),3.27),.03,"slate","Roof")
  for yy in (-y0,y0):
   mesh=bpy.data.meshes.new("Closed clerestory gable");mesh.from_pydata([(xx-hw,yy,3.2),(xx+hw,yy,3.2),(xx-hw,yy,4.30)],[],[(0,1,2)]);mesh.update();ob=bpy.data.objects.new("Closed clerestory gable",mesh);zone("Roof").objects.link(ob);ob["zone"]="Roof";mesh.materials.append(MAT["ext"])
 for xx in (-6.6,-3.2,3.2,6.6):
  box("Thermal facade steel fin",(xx,-y0-.10,1.70),(.13,.37,2.6),"slate","Exterior",.01)
 box("Entry steel canopy",(0,-y0+.05,2.78),(5.5,1.55,.18),"roof","Exterior",.02)
 box("College identity board",(0,-y0-.18,2.99),(5.2,.09,.32),"teal","Exterior",.01)
 sign("Technical College sign","TECHNICAL COLLEGE",(0,-y0-.232,2.99),(math.pi/2,0,0),.18,"Exterior","white")
 for xx in (-2.35,2.35):box("Steel entrance support",(xx,-y0-.40,1.34),(.13,.15,2.70),"slate","Exterior",.009)
 # Closed decorative service shutter, not a fake operational vehicle path.
 x=x0+.12;yy=2.9
 box("Service shutter frame",(x,yy,1.57),(.13,2.4,2.44),"slate","Exterior",.015)
 for j in range(13):box("Service shutter horizontal slat",(x+.09,yy,.52+j*.16),(.06,2.23,.135),"steel","Exterior",.005)
 rooms={};cams=[{"name":"Exterior","position":[26,-28,14],"target":[0,0,2.]}]
 for side,labels in [(-1,["AppliedClassroom","LearningResources"]),(1,["MechanicalWorkshop","EquipmentStudy"])]:
  for i,(lo,hi) in enumerate(rows):
   z=labels[i];cy=(lo+hi)/2;rooms[z]=(side*2.45,cy);marker(z,side*(hall-.06),cy,z,-side)
   for y in (cy-1.36,cy+1.36):light_fixture(side*5.4,y,z)
   if z=="AppliedClassroom":
    for x in (-7.0,-5.0,-3.3):
     for y in (cy-1.25,cy+.65):
      deskchair(x,y,z,facing=-1);notebook(x-.12,y,z)
    box("Instruction board",(-5.75,hi-.15,1.70),(4.7,.08,1.18),"chalk",z,.012)
    box("Board tray",(-5.75,hi-.21,1.08),(4.4,.105,.04),"wood",z,.006)
    sign("Lesson visual","PRACTICE  •  DESIGN",(-5.75,hi-.205,1.83),(math.pi/2,0,0),.13,z,"paper")
    panel_y(-2.86,hi-.14,z,"CLASS SCHEDULE")
   elif z=="LearningResources":
    for x in (-7.6,-6.15,-4.7):shelf(x,hi-.49,z,width=1.11)
    for x in (-7.0,-5.1):deskchair(x,cy-1.16,z);notebook(x-.1,cy-1.16,z)
    counter(-7.9,lo+.75,1.2,.70,z);monitor(-7.9,lo+.75,z)
   elif z=="MechanicalWorkshop":
    for x in (5.0,7.65):
     for yy in (cy-1.4,cy+1.4):
      sturdy_bench(x,yy,z,w=1.95)
      # A recognizable inert bench vise with support, screw and metal jaws.
      box("Vise mounting plate",(x-.56,yy-.03,1.04),(.47,.35,.065),"slate",z,.012)
      box("Vise body",(x-.56,yy-.03,1.22),(.30,.26,.32),"steel",z,.04)
      for dx in (-.16,.16):box("Vise jaw",(x-.56+dx,yy-.03,1.39),(.10,.28,.10),"slate",z,.007)
      cyl("Vise screw cap",(x-.56,yy-.18,1.20),.042,.09,"slate",z,16,rot=(math.pi/2,0,0))
      beam("Vise handle",(x-.68,yy-.24,1.20),(x-.44,yy-.24,1.20),.026,"steel",z)
      box("Scenic hand-tool tray",(x+.42,yy+.02,1.022),(.44,.30,.045),"slate",z,.008)
      # Distinct inert training props add visual specificity without any
      # manufacturing procedure or functional weapon design.
      if yy<cy:
       for dx in (-.09,.065):
        box("Short steel measuring ruler",(x+.40+dx,yy+.025,1.059),(.035,.21,.012),"steel",z,.002)
       cyl("Screwdriver molded handle",(x+.53,yy-.062,1.081),.030,.10,"blue",z,16,rot=(math.pi/2,0,0))
       beam("Screwdriver shaft",(x+.53,yy-.012,1.081),(x+.53,yy+.105,1.081),.015,"steel",z)
      else:
       box("Small notebook case",(x+.42,yy+.02,1.073),(.31,.20,.065),"paper",z,.008)
       box("Bound notebook cover",(x+.42,yy+.02,1.113),(.32,.211,.013),"teal",z,.004)
      bench_stool(x,yy-.70,z)
    panel_y(3.0,hi-.14,z,"WORKSHOP NOTICE")
    # Mounted visual toolboard is on the actual opaque partition.
    box("Workshop wall toolboard",(6.20,hi-.14,1.71),(2.7,.065,.80),"wood",z,.012)
    for xx in (5.1,5.55,6.0,6.45,6.90,7.30):
     box("Inert hanging steel tool handle",(xx,hi-.183,1.70),(.068,.034,.28),"steel",z,.009)
     box("Toolboard supporting peg",(xx,hi-.195,1.89),(.069,.042,.037),"slate",z,.004)
    box("Toolboard lower channel",(6.20,hi-.19,1.31),(2.66,.14,.065),"slate",z,.006)
   else:
    for x in (5.0,7.3):
     sturdy_bench(x,cy-1.2,z,w=1.95);monitor(x,cy-1.2,z,base=1.0);bench_stool(x,cy-.48,z)
    # Inert educational measuring equipment cabinet and reference stock.
    counter(6.7,cy+1.55,3.15,.83,z)
    for x in (5.6,6.7,7.8):
     box("Instrument case",(x,cy+1.55,1.21),(.68,.48,.40),"white",z,.025)
     box("Instrument screen",(x,cy+1.29,1.22),(.48,.024,.25),"glass",z,.007)
   cams.append({"name":z,"position":[side*2.60,cy-.25,1.62],"target":[side*6.55,cy+.15,1.20]})
 room_finish("PBL-000046",x0,y0,rooms,cams,hall)

def vet_station():
 MAT["ext"]=MAT["barnwall"];MAT["wall"]=MAT["school_wall"]
 MAT["roof"]=material("Rural forest-green roof",(.08,.21,.15),.61,.13)
 x0,y0=facade(W,D,2.60);hall=1.25;rows=[(-y0+.13,0),(0,y0-.13)]
 partition_rooms(x0,y0,hall,rows)
 box("Rural ceiling",(0,0,3.19),(W-.46,D-.46,.18),"ceiling","Roof")
 metal_roof(W-.05,D-.05,3.30,4.78)
 for xx in (-5.4,-2.95,2.95,5.4):
  box("Rural gable timber post",(xx,-y0-.11,1.61),(.17,.18,3.10),"timber","Exterior",.013)
 box("Covered entrance porch",(0,-y0+.07,2.74),(4.55,1.40,.17),"roof","Exterior",.021)
 for xx in (-1.98,1.98):box("Porch timber upright",(xx,-y0-.44,1.30),(.15,.17,2.61),"timber","Exterior",.012)
 box("Ecology station entrance sign",(0,-y0-.14,2.98),(4.55,.095,.37),"teal","Exterior",.01)
 sign("Station sign","VETERINARY & ECOLOGY STATION",(0,-y0-.197,2.98),(math.pi/2,0,0),.128,"Exterior","white")
 # Natural stone perimeter plinth and window surrounds distinguish field
 # research station from the modern medical/college architecture.
 for side in (-1,1):
  for y in np.arange(-y0+.39,y0-.2,1.00):box("Rural foundation stone",(side*(x0+.165),float(y),.26),(.10,.91,.34),"stoneblock","Exterior",.008)
 rooms={};cams=[{"name":"Exterior","position":[22,-24,13],"target":[0,0,2.15]}]
 for side,labels in [(-1,["AnimalExam","ObservationPen"]),(1,["EcologySampleRoom","FieldRecords"])]:
  for i,(lo,hi) in enumerate(rows):
   z=labels[i];cy=(lo+hi)/2;rooms[z]=(side*2.27,cy);marker(z,side*(hall-.06),cy,z,-side)
   for y in (cy-1.25,cy+1.25):light_fixture(side*4.5,y,z)
   if z=="AnimalExam":
    sturdy_bench(-4.85,cy,z,w=2.10,depth=.90)
    box("Padded examination top",(-4.85,cy,1.025),(2.00,.85,.10),"blue",z,.035)
    counter(-5.80,hi-.64,1.7,.76,z);monitor(-5.31,hi-.64,z)
    box("Inert veterinary wash basin",(-6.10,hi-.64,1.03),(.59,.53,.13),"steel",z,.031)
    box("Wash basin inset interior",(-6.10,hi-.64,1.096),(.49,.42,.006),"slate",z,.009)
    beam("Inert wash fixture",(-6.10,hi-.40,1.07),(-6.10,hi-.40,1.36),.047,"white",z)
    beam("Inert wash fixture spout",(-6.10,hi-.40,1.35),(-6.10,hi-.57,1.35),.038,"white",z)
    panel_y(-2.9,hi-.14,z,"ANIMAL OBSERVATION")
   elif z=="ObservationPen":
    # Access route stays outside a small animal pen; the player is not
    # promised animal gameplay or a lockable moving gate.
    px=-4.70;py=cy
    box("Dry pen bedding mat",(px,py,.16),(2.70,2.65,.075),"straw",z,.008)
    for x in (px-1.38,px+1.38):
     for y in (py-1.37,py+1.37):box("Pen corner steel support",(x,y,.72),(.10,.10,1.20),"slate",z,.011,True)
    for zz in (.48,.80,1.10):
     for y in (py-1.37,py+1.37):box("Pen horizontal gate rail",(px,y,zz),(2.76,.07,.07),"slate",z,.005,True)
     box("Pen side rail",(px-1.38,py,zz),(.07,2.74,.07),"slate",z,.005,True)
    # Near side has a 0.95m wide open access gate.
    for zz in (.48,.80,1.10):
     for yy in (py-.95,py+.95):box("Open pen side rail",(px+1.38,yy,zz),(.07,.80,.07),"slate",z,.005,True)
    box("Inert feed trough",(px-1.03,py+.64,.37),(.56,1.0,.42),"wood",z,.025,True)
    cyl("Water pan",(px-.7,py-.78,.226),.35,.16,"steel",z,24)
   elif z=="EcologySampleRoom":
    for y in (cy-1.30,cy+1.30):
     sturdy_bench(4.80,y,z,w=2.45,depth=.89)
     # Small specimen jars, capped and labeled; no actual dangerous contents.
     for i in range(5):
      xx=3.87+i*.42;cyl("Ecology clear specimen jar",(xx,y,1.18),.087,.34,"clear_glass",z,20)
      cyl("Jar cap",(xx,y,1.362),.090,.040,"slate",z,20)
      box("Scenic jar label",(xx,y-.09,1.19),(.09,.009,.11),"paper",z,.002)
    counter(5.8,hi-.60,1.65,.68,z);monitor(5.8,hi-.60,z)
    panel_y(2.7,hi-.13,z,"FIELD COLLECTIONS")
   else:
    for x in (4.2,6.0):deskchair(x,cy-1.2,z);notebook(x-.12,cy-1.2,z)
    for x in (3.6,4.9,6.0):shelf(x,hi-.47,z,width=.92)
   cams.append({"name":z,"position":[side*2.37,cy-.13,1.63],"target":[side*4.9,cy,1.18]})
 room_finish("PBL-000062",x0,y0,rooms,cams,hall)

{"granary":granary,"tech_college":tech_college,"vet_station":vet_station}[arg]()
