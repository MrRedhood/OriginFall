"""Original-ID residential EXTERIORS for first person; no internal rooms or playable interior."""
import sys,os,math,json
from pathlib import Path
key=sys.argv[sys.argv.index("--")+1]
SPEC={"adobe":("BLD-001301",8.845,8.385,4.48),"alpine":("BLD-001351",5.89,6.35,6.64),"bamboo":("BLD-001281",6.60,7.62,5.201)}
pid,W,D,H=SPEC[key];os.environ["FACILITY_ID"]=pid+"_FP_EXT_MASTER";os.environ["FACILITY_FOLDER"]=key
sys.path.insert(0,str(Path(__file__).resolve().parent))
from facility_common import *
add_materials()
MAT["adobe"]=material("Desert adobe plaster",(.58,.36,.19),.91,pattern=((178,122,77),"plaster"))
MAT["lime"]=material("Weathered lime roof render",(.72,.67,.53),.87,pattern=((191,179,151),"plaster"))
MAT["granite"]=material("Granite exterior masonry",(.38,.38,.35),.84,pattern=((120,120,113),"concrete"))
MAT["roofclay"]=material("Red clay school roof",(.47,.23,.14),.78,pattern=((132,72,48),"tile"))
MAT["bamboo"]=material("Bamboo woven green exterior",(.22,.34,.13),.83,pattern=((91,117,60),"wood"))
MAT["bamboopole"]=material("Weathered bamboo culm",(.40,.40,.17),.77,pattern=((130,129,67),"wood"))
MAT["sand"]=material("Soil",(.38,.24,.12),.92,pattern=((148,118,70),"concrete"))
MAT["tealdoor"]=material("Desert teal painted wood",(.10,.32,.30),.66,pattern=((67,121,113),"wood"))
MAT["opaque"]=material("Opaque dark exterior glazing",(.022,.042,.040),.24,.05)
MAT["stonecap"]=material("Granary rough sandstone plinth",(.42,.37,.28),.83,pattern=((131,112,86),"concrete"))
MAT["terracotta"]=material("Ancient fired clay roof tile",(.40,.20,.10),.79,pattern=((131,76,50),"tile"))
# Material geometry is explicitly exterior. Piece tier 0 survives every LOD; 1,2
# are optional intermediate/near detail. Do not create hidden interior geometry.
def B(name,xyz,size,mat,detail=0,bevel=.01):
 o=box(name,xyz,size,mat,"Exterior",bevel,False);o["detail_tier"]=detail;return o
def C(name,xyz,r,depth,mat,detail=0,vertices=14,rot=(0,0,0)):
 o=cyl(name,xyz,r,depth,mat,"Exterior",vertices,rot=rot);o["detail_tier"]=detail;return o
def beamx(name,a,b,width,mat,detail=0):
 o=beam(name,a,b,width,mat,"Exterior");o["detail_tier"]=detail;return o
def facebox(name,center,width,height,depth,axis,sign,mat,detail=0,bevel=.008):
 # Surface normal points outside. Face dimensions are horizontal along wall and vertical.
 x,y,z=center;dims=(width,depth,height) if axis=="y" else (depth,width,height)
 return B(name,center,dims,mat,detail,bevel)
def onwall(xy,normal,offset):
 return (xy[0]+normal[0]*offset,xy[1]+normal[1]*offset)
def opening(x,y,z,width,height,axis,sign,frame,kind="window",shutters=False):
 # Closed glass or door panel, no modeled hidden room. Multi-part facade detail.
 normal=(0,sign) if axis=="y" else (sign,0)
 def part(n,along,dz,w,h,d,mat,t=0,off=.01):
  px,py=onwall((x,y),normal,off);px+=along if axis=="y" else 0;py+=along if axis=="x" else 0
  return facebox(n,(px,py,z+dz),w,h,d,axis,sign,mat,t)
 panel="opaque" if kind=="window" else frame
 part("Opaque window or closed door",(0),0,width,height,.072,panel,0,.045)
 part("Head frame",0,height/2+.038,width+.14,.095,.12,frame,0,.075)
 part("Sill or threshold",0,-height/2-.038,width+.16,.095,.15,"stonecap" if frame!="bamboopole" else "timber",0,.075)
 for side in (-1,1):part("Exterior vertical trim",side*(width/2+.036),0,.085,height+.13,.12,frame,0,.075)
 if kind=="window":
  part("Glazing central mullion",0,0,.042,height,.092,frame,1,.088)
  part("Glazing transverse mullion",0,.015,width,.044,.092,frame,1,.088)
  if shutters:
   for side in(-1,1):
    xx=side*(width/2+.30)
    part("Solid shutter leaf",xx,0,.47,height,.09,"timber",1,.095)
    for j in range(5):part("Weathered shutter board",xx,(j-2)*height/5,.46,.028,.022,"wood",2,.145)
 else:
  for k in range(6):part("Individual closed door plank",(-.42+k*.168)*width,0,.014,height-.05,.01,"timber",1,.087)
  part("Door horizontal crossbar",0,-height*.16,width-.07,.055,.035,"wood",1,.10)
  part("Closed door latch",width*.31,.02,.105,.040,.052,"slate",1,.12)
def roof_panel(a,b,c,d,mat,detail=0):
 verts=[a,b,c,d];me=bpy.data.meshes.new("Pitched opaque roof surface");me.from_pydata(verts,[],[(0,1,2,3)]);me.update()
 o=bpy.data.objects.new("Pitched opaque roof surface",me);zone("Exterior").objects.link(o);o["zone"]="Exterior";o["detail_tier"]=detail;me.materials.append(MAT[mat])
 uv=me.uv_layers.new(name="UVMap")
 width=(Vector(b)-Vector(a)).length*.85;dep=(Vector(d)-Vector(a)).length*.85
 for l,co in zip(uv.data,((0,0),(width,0),(width,dep),(0,dep))):l.uv=co
 mod=o.modifiers.new("Solid roof sheet","SOLIDIFY");mod.thickness=.055
 return o
def gable_x(x0,x1,y0,y1,eave,peak,mat,wallmat):
 mid=(y0+y1)/2
 # Two closed-in-roof surfaces, ridge X direction.
 roof_panel((x0,y0,eave),(x1,y0,eave),(x1,mid,peak),(x0,mid,peak),mat)
 roof_panel((x1,y1,eave),(x0,y1,eave),(x0,mid,peak),(x1,mid,peak),mat)
 for x in(x0,x1):
  me=bpy.data.meshes.new("Sealed gable wall");me.from_pydata([(x,y0,eave),(x,y1,eave),(x,mid,peak)],[],[(0,1,2)]);me.update();ob=bpy.data.objects.new("Sealed gable wall",me);zone("Exterior").objects.link(ob);ob["zone"]="Exterior";ob["detail_tier"]=0;me.materials.append(MAT[wallmat]);uv=me.uv_layers.new(name="UVMap")
  for li,co in zip(uv.data,((0,0),((y1-y0)*.85,0),((y1-y0)*.425,(peak-eave)*.85))):li.uv=co
  m=ob.modifiers.new("Gable wall thickness","SOLIDIFY");m.thickness=.08
 for x in(x0,x1):
  beamx("Rake barge board",(x,y0,eave),(x,mid,peak),.11,"timber",0)
  beamx("Rake barge board",(x,mid,peak),(x,y1,eave),.11,"timber",0)
 beamx("Continuous tiled ridge",(x0,mid,peak+.035),(x1,mid,peak+.035),.095,mat,0)
 for y in(y0,y1):beamx("Eave fascia",(x0,y,eave),(x1,y,eave),.10,"timber",0)
 # Low-relief tile courses on the close geometry, laid on actual sloped plane.
 for side in(-1,1):
  endpoint=y0 if side<0 else y1
  for j in range(1,8):
   t=j/8;y=mid+(endpoint-mid)*t;z=peak+(eave-peak)*t
   beamx("Subtle raised tile course",(x0+.04,y,z+.028),(x1-.04,y,z+.028),.024,mat,2)
 for x in np.linspace(x0+.25,x1-.25,9):
  for y in(y0,y1):B("Exposed eave rafter end",(float(x),y*.99,eave-.105),(.085,.20,.11),"timber",1,.005)
def porch_gable(y0,y1,xh,eave,peak,mat):
 # A transverse front entry roof, genuinely different from the main roof.
 roof_panel((-xh,y0,eave),(-xh,y1,eave),(0,y1,peak),(0,y0,peak),mat)
 roof_panel((xh,y1,eave),(xh,y0,eave),(0,y0,peak),(0,y1,peak),mat)
 for y in(y0,y1):
  beamx("Entry gable brace",(-xh,y,eave),(0,y,peak),.085,"timber",0)
  beamx("Entry gable brace",(0,y,peak),(xh,y,eave),.085,"timber",0)
 beamx("Porch roof ridge",(0,y0,peak+.035),(0,y1,peak+.035),.083,mat,0)
 for side in(-1,1):
  for j in range(1,5):
   t=j/5;x=side*xh*t;z=peak+(eave-peak)*t
   beamx("Porch raised tile course",(x,y0+.03,z+.022),(x,y1-.03,z+.022),.020,mat,2)
def step(x,y,z,w,d,h,mat):B("Exterior entry step",(x,y,z),(w,d,h),mat,0,.012)
def adobe():
 xh=W/2-.14;yh=D/2-.15;front=-.65;back=yh-.045;househ=2.83
 B("Adobe courtyard ground slab",(0,0,.035),(W,D,.07),"sand",0,.008)
 B("Closed adobe building shell",(0,(front+back)/2,househ/2+.06),(2*xh,back-front,househ),"adobe",0,.04)
 B("Weathered stone footing",(0,(front+back)/2,.135),(2*xh+.08,back-front+.08,.20),"stonecap",0,.02)
 B("Lime rendered slab roof",(0,(front+back)/2,househ+.115),(2*xh+.10,back-front+.10,.13),"lime",0,.023)
 # Flat roof parapet and east lookout preserve original profile.
 for x in(-xh,xh):
  B("Adobe roof parapet",(x,(front+back)/2,3.075),(.16,back-front+.15,.27),"adobe",0,.015)
  B("Lime parapet coping",(x,(front+back)/2,3.215),(.24,back-front+.17,.055),"lime",1,.008)
 for y in(front,back):
  B("Adobe roof front/rear parapet",(0,y,3.075),(2*xh-.16,.16,.27),"adobe",0,.015)
  B("Lime parapet coping",(0,y,3.215),(2*xh-.24,.24,.055),"lime",1,.008)
 lx=2.47;ly=1.45;lw=2.57;ld=2.68
 B("Closed east lookout tower",(lx,ly,3.63),(lw,ld,1.12),"adobe",0,.028)
 B("Watch loft lime cap",(lx,ly,4.23),(lw+.16,ld+.16,.14),"lime",0,.012)
 for x in(lx-lw/2,lx+lw/2):B("Lookout edge coping",(x,ly,4.40),(.13,ld+.10,.15),"adobe",0,.012)
 opening(lx,ly-ld/2,3.65,.63,.49,"y",-1,"tealdoor")
 opening(0,front,1.08,1.07,1.96,"y",-1,"tealdoor","door")
 for x in(-2.62,2.62):opening(x,front,1.60,.81,.91,"y",-1,"tealdoor",shutters=False)
 for x in(-xh,xh):
  side=-1 if x<0 else 1
  for y in(.35,2.53):opening(x,y,1.57,.57,.79,"x",side,"tealdoor")
 for x in(-2.4,2.4):opening(x,back,1.60,.72,.74,"y",1,"tealdoor")
 for x in np.linspace(-xh+.3,xh-.3,12):
  C("Exposed timber viga",(float(x),front-.13,2.66),.068,.32,"timber",1,14,(math.pi/2,0,0))
  C("End grain cut viga",(float(x),front-.296,2.66),.052,.014,"wood",2,12,(math.pi/2,0,0))
 for x in(-xh+.32,xh-.32):
  B("Earthen buttress taper foot",(x,front-.03,.72),(.23,.34,1.30),"adobe",1,.028)
 # Exterior-only enclosed courtyard and pergola entry.
 for x in(-xh,xh):
  B("Adobe courtyard side wall",(x,(front-yh)/2,.60),(.19,yh+front,1.12),"adobe",0,.025)
  B("Courtyard side coping",(x,(front-yh)/2,1.17),(.28,yh+front+.08,.08),"lime",1,.012)
 for side in(-1,1):
  width=xh-.83
  B("Adobe courtyard front wall",(side*(.83+width/2-.048),-yh,.60),(width-.096,.20,1.12),"adobe",0,.025)
  B("Courtyard front coping",(side*(.83+width/2-.07),-yh,1.17),(width-.14,.28,.08),"lime",1,.010)
  B("Gate dressed post",(side*.92,-yh+.05,1.15),(.24,.30,2.23),"stonecap",0,.025)
 B("Gate oak lintel",(0,-yh+.05,2.28),(2.12,.24,.16),"timber",0,.02)
 for x in np.linspace(-.95,.95,8):B("Shaded entrance pergola slat",(float(x),-yh+.16,2.37),(.105,.52,.08),"tealdoor",1,.009)
 step(0,front-.21,.11,1.30,.43,.15,"stonecap")
 for x,y in ((-3.20,-2.65),(3.25,-2.65)):
  C("Exterior unglazed storage jar",(x,y,.30),.23,.52,"terracotta",1,18)
  C("Jar rim",(x,y,.57),.17,.055,"terracotta",2,18)
 # Roof rainwater spouts, exterior only and nonoperational.
 for x in(-2.1,2.1):B("Roof drainage scupper",(x,front-.11,3.03),(.18,.30,.10),"timber",1,.008)
def alpine():
 xh=W/2-.13;back=D/2-.14;front=-1.62;bodyh=3.45
 B("Granite plinth foundation",(0,(front+back)/2,.15),(2*xh+.08,back-front+.08,.30),"granite",0,.018)
 B("Closed weathered stone cottage",(0,(front+back)/2,bodyh/2+.18),(2*xh,back-front,bodyh),"granite",0,.025)
 B("Basal drainage plinth course",(0,(front+back)/2,.35),(2*xh+.07,back-front+.07,.17),"granite",0,.012)
 roof_y0=front-.22;roof_y1=back+.08;gable_x(-W/2+.02,W/2-.02,roof_y0,roof_y1,3.60,6.11,"roofclay","granite")
 # Chimney, original side position and true exterior cap.
 B("Stone chimney stack",(1.55,1.33,5.87),(.59,.64,1.34),"granite",0,.025)
 B("Capped chimney flashing",(1.55,1.33,6.55),(.77,.81,.16),"granite",0,.018)
 B("Dark chimney top recess",(1.55,1.33,6.636),(.32,.34,.005),"slate",1,.002)
 for x in(-xh,xh):
  for y in(front,back):
   for j in range(5):B("Dressed granite corner quoin",(x,y,.60+j*.56),(.18,.19,.28),"granite",2,.012)
 opening(0,front,1.16,.96,1.94,"y",-1,"timber","door")
 for x in(-1.83,1.83):opening(x,front,1.72,.76,.88,"y",-1,"timber",shutters=True)
 for x in(-xh,xh):
  side=-1 if x<0 else 1
  for y in(-.55,1.62):opening(x,y,1.80,.69,.86,"x",side,"timber",shutters=True)
  # Small gable ventilation slit, dark opaque surface.
  opening(x,(front+back)/2,4.22,.43,.50,"x",side,"timber")
 for x in(-1.45,1.45):opening(x,back,1.74,.72,.89,"y",1,"timber")
 py0=-D/2+.12;py1=front+.06
 porch_gable(py0,py1,1.15,2.41,3.08,"roofclay")
 for x in(-1.01,1.01):
  B("Porch timber support",(x,py0+.12,1.22),(.15,.15,2.44),"timber",0,.011)
  B("Porch stone post shoe",(x,py0+.12,.09),(.26,.26,.18),"granite",1,.008)
 step(0,front-.28,.095,1.25,.56,.18,"granite")
 step(0,front-.12,.22,1.14,.31,.17,"granite")
 # Close-view roof edge/gutter geometry. No interior furnishings.
 for x in(-2.35,2.35):
  C("Exterior rain gutter downpipe",(x,front-.17,1.78),.036,3.1,"slate",1,12)
  B("Drain pipe retaining collar",(x,front-.15,1.14),(.10,.08,.037),"slate",2,.004)
def bamboo():
 xh=W/2-.10;back=D/2-.10;front=-1.27;deckfront=-2.76;deckh=.47
 B("Raised bamboo house deck",(0,(deckfront+back)/2,deckh),(W-.09,back-deckfront,.15),"wood",0,.016)
 for x in(-xh+.24,0,xh-.24):
  for y in(deckfront+.34,.28,back-.36):
   B("Raised timber support pier",(x,y,.205),(.18,.19,.41),"timber",0,.01)
 B("Closed bamboo exterior shell",(0,(front+back)/2,1.91),(2*xh-.16,back-front,2.73),"bamboo",0,.025)
 # Green weathered culms and darker internode joints reinforce original vertical cladding.
 for side in(-1,1):
  x=side*(xh-.07)
  for j,y in enumerate(np.linspace(front+.08,back-.08,20)):
   r=.039+.008*(j%3);C("Vertical exterior bamboo culm",(x,float(y),1.87),r,2.58,"bamboopole",1,12)
   for zz in np.arange(.79+(j%2)*.12,2.99,.46):C("Subtle bamboo internode",(x,float(y),float(zz)),r+.003,.028,"timber",2,10)
  for zz in(.77,2.77):B("Horizontal bamboo binding rail",(x,0.5*(front+back),zz),(.08,back-front,.11),"timber",1,.008)
 for j,x in enumerate(np.linspace(-xh+.16,xh-.16,15)):
  C("Back exterior bamboo culm",(float(x),back+.015,1.86),.043,2.56,"bamboopole",1,12)
  if abs(x)>.80:C("Front exterior bamboo trim culm",(float(x),front-.015,1.87),.041,2.59,"bamboopole",1,12)
 for x in(-xh+.09,xh-.09):
  for y in(front,back):B("Main bound timber corner pier",(x,y,1.84),(.14,.14,2.69),"timber",0,.012)
 gable_x(-W/2+.025,W/2-.025,front-.20,back+.06,3.20,5.12,"roofclay","bamboo")
 opening(0,front,1.49,.89,1.89,"y",-1,"timber","door")
 for x in(-1.87,1.87):opening(x,front,1.92,.58,.72,"y",-1,"bamboopole")
 for x in(-xh+.08,xh-.08):
  opening(x,1.25,1.78,.60,.76,"x",-1 if x<0 else 1,"timber",shutters=True)
 # Cross-gabled entry porch with exterior rails and original access stairs.
 py0=deckfront-.03;py1=front+.06;porch_gable(py0,py1,2.68,2.65,3.28,"roofclay")
 for x in(-2.55,2.55):B("Porch post",(x,deckfront+.12,1.54),(.145,.145,2.12),"timber",0,.009)
 for side in(-1,1):
  x=side*(xh-.09)
  for y in(deckfront+.20,front-.08):B("Porch railing post",(x,y,.94),(.105,.105,.82),"timber",0,.008)
  B("Side handrail",(x,(deckfront+front)/2,1.28),(.12,front-deckfront,.09),"wood",0,.009)
  B("Side lower rail",(x,(deckfront+front)/2,.78),(.075,front-deckfront,.075),"timber",1,.007)
  for x2 in np.linspace(side*.75,side*(xh-.1),5):B("Porch front vertical post",(float(x2),deckfront+.08,.94),(.07,.07,.72),"timber",1,.005)
  B("Front handrail",(side*(xh+.65)/2,deckfront+.08,1.28),(xh-.68,.105,.095),"wood",0,.008)
 # Stairs to raised porch, four exterior treads fit the source bounding depth.
 for i in range(4):
  y=-D/2+.19+i*.26;h=.115*(i+1)
  step(0,y,h/2,1.13,.30,h,"wood")
# Save packed exterior-only master. Actual meter bounds are checked later.
{"adobe":adobe,"alpine":alpine,"bamboo":bamboo}[key]()
bpy.ops.file.pack_all();bpy.context.preferences.filepaths.save_version=0
dest=OUT/(pid+"_FP_EXT_MASTER.blend");bpy.ops.wm.save_as_mainfile(filepath=str(dest),compress=True)
(OUT/"house_metadata.json").write_text(json.dumps({"parent_visual_id":pid,"variant":pid+"_FP_EXT_MASTER","existing_nominal_width_depth_height_m":[W,D,H],"exterior_only":True,"interior_rooms":0,"source_objects":len(bpy.context.scene.objects),"detail_tiers":{"0":"silhouette","1":"near and mid","2":"near only"}},indent=2)+"\n")
print("EXTERIOR_MASTER",pid,len(bpy.context.scene.objects),dest.stat().st_size,flush=True)
