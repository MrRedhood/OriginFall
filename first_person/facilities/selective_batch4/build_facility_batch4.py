"""Original first-person functional facility candidates, no story buildings or ordinary homes."""
import os,sys,math
from pathlib import Path
arg=sys.argv[sys.argv.index("--")+1]
spec={"emergency":("BLD-000820_FP_PILOT","emergency_pilot",33.,25.),"college":("BLD-003031_FP_PILOT","college_pilot",21.,17.),"crop_lab":("BLD-000923_FP_PILOT","crop_lab_pilot",27.,22.)}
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
def sculpted_textile(name,verts,faces,z,m,uvs=None,thickness=0):
 mesh=bpy.data.meshes.new(name);mesh.from_pydata(verts,[],faces);mesh.update()
 ob=bpy.data.objects.new(name,mesh);zone(z).objects.link(ob);ob["zone"]=z;mesh.materials.append(MAT[m])
 if uvs:
  uv=mesh.uv_layers.new(name="UVMap")
  for poly in mesh.polygons:
   for li in poly.loop_indices:uv.data[li].uv=uvs[mesh.loops[li].vertex_index]
 for poly in mesh.polygons:poly.use_smooth=True
 if thickness:
  mod=ob.modifiers.new("Textile thickness","SOLIDIFY");mod.thickness=thickness
 return ob
def quilt(x,y,z):
 # Physical low-frequency folds and edge drape, not a floating rectangular slab.
 vs=[];uv=[];faces=[];nx=21;ny=25
 for j in range(ny):
  t=j/(ny-1)
  for i in range(nx):
   u=i/(nx-1);a=(u-.5)*1.075;b=(t-.5)*1.31
   edge=max(0,(abs(a)-.42)/.118);end=max(0,(abs(b)-.52)/.135)
   h=.635+.011*math.sin(a*27+b*9)+.004*math.sin(b*33-a*17)-.055*min(1,edge)-.040*min(1,end)
   vs.append((x+a,y+.33+b,h));uv.append((u*3,t*4))
 for j in range(ny-1):
  for i in range(nx-1):
   a=j*nx+i;faces.append((a,a+1,a+1+nx,a+nx))
 sculpted_textile("Draped woven cover",vs,faces,z,"blue",uv,.008)
def pillow(x,y,z):
 # Rounded, seam-like cushion silhouette with soft edges and subtle depressions.
 vs=[(x,y,.724)];uv=[(.5,1)];faces=[];N=28;R=12
 def sp(v,e):return math.copysign(abs(v)**e,v)
 for j in range(1,R):
  f=math.pi*j/R
  for i in range(N):
   a=math.tau*i/N
   r=math.sin(f)**.58
   vs.append((x+.36*r*sp(math.cos(a),.68),y+.205*r*sp(math.sin(a),.68),.666+.058*math.cos(f)+.008*math.sin(a*2)*math.sin(f)))
   uv.append((i/N,j/R))
 bottom=len(vs);vs.append((x,y,.608));uv.append((.5,0))
 for i in range(N):
  faces.append((0,1+i,1+(i+1)%N))
 for j in range(R-2):
  for i in range(N):
   a=1+j*N+i;b=1+j*N+(i+1)%N;faces.append((a,a+N,b+N,b))
 for i in range(N):faces.append((bottom,1+(R-2)*N+(i+1)%N,1+(R-2)*N+i))
 sculpted_textile("Soft shaped pillow",vs,faces,z,"linen",uv)
def folded_curtain(x,cy,z):
 # A continuous draped sheet with actual scallops and vertical folds.
 vs=[];uv=[];fs=[];NX=37;NY=13
 for j in range(NY):
  v=j/(NY-1)
  for i in range(NX):
   u=i/(NX-1); yy=cy+.20+(u-.5)*2.10
   xx=x+.042*math.sin(u*math.tau*9+.15*math.sin(v*math.pi))*(.88+.12*math.sin(v*math.pi))
   zz=.39+v*1.56+.023*math.sin(u*math.tau*9)*(1-v)
   vs.append((xx,yy,zz));uv.append((u*5,v*3))
 for j in range(NY-1):
  for i in range(NX-1):
   a=j*NX+i;fs.append((a,a+1,a+1+NX,a+NX))
 sculpted_textile("Pleated privacy fabric",vs,fs,z,"blue",uv,.004)
def bed(x,y,z,medical=True):
 box("Bed plinth frame",(x,y,.27),(1.02,2.13,.18),"slate" if medical else "timber",z,.025,True)
 for signx in (-1,1):
  box("Bed side rail",(x+signx*.52,y,.43),(.06,2.08,.11),"white" if medical else "wood",z,.012)
  if medical:
   for yy in (-.49,.49):box("Raised side rail upright",(x+signx*.54,y+yy,.64),(.045,.045,.34),"slate",z,.008)
   beam("Rounded side guard",(x+signx*.54,y-.49,.79),(x+signx*.54,y+.49,.79),.048,"white",z)
 box("Mattress",(x,y,.49),(1.01,2.04,.22),"linen",z,.045,True)
 quilt(x,y,z);pillow(x,y-.72,z)
 box("Headboard",(x,y-1.06,.60),(1.13,.08,.77),"white" if medical else "timber",z,.035,True)
 if medical:
  for xx in (x-.43,x+.43):
   for yy in (y-.82,y+.82):
    box("Bed caster bracket",(xx,yy,.155),(.06,.06,.13),"slate",z,.006)
    cyl("Bed caster",(xx,yy,.075),.075,.048,"black",z,16,rot=(math.pi/2,0,0))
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
def wall_panel_y(x,y,z,label):
 # Mount on the actual transverse opaque partition, never window glass.
 box("Partition reference frame",(x,y,1.62),(.70,.055,.88),"slate",z,.008)
 box("Partition reference card",(x,y-.035,1.62),(.62,.01,.78),"paper",z)
 sign("Reference card title",label,(x,y-.045,1.88),(math.pi/2,0,0),.075,z,"teal")
 for i in range(4):box("Printed reference line",(x,y-.045,1.70-i*.11),(.43-.035*i,.008,.022),"teal",z)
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

def door_trim_and_baseboards(x0,y0,hall,sections):
 for side in (-1,1):
  for lo,hi in sections:
   cy=(lo+hi)/2;span=hi-lo
   for a,b in ((lo+.13,cy-.9),(cy+.9,hi-.13)):
    if b-a>.08:box("Corridor baseboard",(side*(hall-.102),(a+b)/2,.17),(.032,b-a,.14),"slate","Ground",.003)
   box("Corrridor wall protection rail",(side*(hall-.12),lo+span*.19,.86),(.042,span*.25,.095),"teal","Ground",.009)
   box("Corrridor wall protection rail",(side*(hall-.12),hi-span*.19,.86),(.042,span*.25,.095),"teal","Ground",.009)
def plain_roof(w,d,mat="roof",height=3.35):
    box("Closed ceiling slab",(0,0,height-.19),(w-.2,d-.2,.18),"ceiling","Roof")
    box("Roof structural deck",(0,0,height),(w-.1,d-.1,.24),mat,"Roof",.025)
    # Raised standing seams and edge cap flashing across actual full roof.
    for xx in np.arange(-w/2+.75,w/2-.35,1.45):
        box("Standing roof seam",(float(xx),0,height+.134),(.034,d-.55,.027),"slate","Roof",.004)
    for yy in (-d/2+.20,d/2-.20):
        box("Roof perimeter flashing",(0,yy,height+.622),(w-.26,.22,.049),"slate","Roof",.006)
    for x in (-w/2+.22,w/2-.22):
        box("Roof side parapet",(x,0,height+.37),(.18,d-.3,.50),"ext","Roof",.015)
    for y in (-d/2+.22,d/2-.22):
        box("Roof end parapet",(0,y,height+.37),(w-.3,.18,.50),"ext","Roof",.015)
def station_sign(label,y,width=6,mat="teal"):
    box("Facility identity panel",(0,y-.205,2.91),(width,.10,.37),mat,"Exterior",.02)
    sign("Facility identity",label,(0,y-.262,2.92),(math.pi/2,0,0),.20,"Exterior","white")
def threshold(side,hall,y,zone_id):
    box("Door threshold",(side*(hall+.25),y,.132),(.34,1.48,.012),"teal",zone_id)
def common_finish(parent,rooms,cameras,x0,y0,upper=()):
    for y in np.arange(-y0+1.,y0-.7,2.8):light_fixture(0,float(y),"Ground")
    rooms["CentralHall"]=(0,-y0+1.0)
    cameras.append({"name":"Cutaway","position":[0,0,max(W,D)*1.25],"target":[0,0,0],"cutaway":True})
    finalize(parent,[W,D],[0,-y0+.55,.12],rooms,[-x0+.14,x0-.14,-y0+.11,y0-.11],cameras,[0],list(upper))
def medical_cart(x,y,z):
    box("Mobile care cart base",(x,y,.14),(.56,.48,.09),"slate",z,.01)
    box("Mobile storage case",(x,y,.51),(.56,.48,.63),"white",z,.018,True)
    box("Cart work surface",(x,y,.88),(.64,.56,.065),"slate",z,.01)
    for xx in (-.20,.20):
        for yy in (-.17,.17):cyl("Care cart wheel",(x+xx,y+yy,.07),.075,.045,"black",z,12,rot=(math.pi/2,0,0))
    for zz in (.35,.52,.69):
        box("Cart drawer face",(x,y-.247,zz),(.49,.025,.14),"teal",z,.006)
        box("Drawer handle",(x,y-.269,zz),(.23,.025,.025),"white",z,.004)
def emergency():
    x0,y0=facade(W,D,4.8);hall=2.2
    sections=[(-y0+.14,-4.2),(-4.2,4.0),(4.0,y0-.14)]
    corridors(x0,y0,hall,sections);door_trim_and_baseboards(x0,y0,hall,sections);plain_roof(W,D)
    # Broad single-level healthcare building: two canopies, large glass
    # waiting-hall facade, red wayfinding accents rather than tower glass.
    for x in (-12,-7,7,12):
        box("Exterior shadow lattice",(x,-y0-.07,1.76),(.17,.40,2.55),"slate","Exterior",.009)
    box("Patient drop-off canopy",(0,-y0+.1,2.78),(9.8,2.10,.22),"roof","Exterior",.03)
    for x in (-4.35,4.35):
        box("Canopy pier",(x,-y0-.59,1.37),(.24,.26,2.74),"white","Exterior",.015)
    station_sign("EMERGENCY CARE CLINIC", -y0,7.6,"red")
    for xx in (-3.7,-2.2,2.2,3.7):
        box("Canopy support rib",(xx,-y0+.1,2.63),(.10,1.89,.12),"slate","Exterior",.008)
    for xx in (-5.1,5.1):
        cyl("Drop-off protection bollard",(xx,-y0+.62,.48),.085,.96,"red","Exterior",18)
        cyl("Bollard reflective band",(xx,-y0+.62,.72),.088,.12,"white","Exterior",18)
    for xx in (-13.5,-8.9,8.9,13.5):
        box("Exterior stone sill trim",(xx,-y0-.12,.89),(3.6,.30,.09),"concrete","Exterior",.010)
    for x in (-14.5,14.5):
        box("Facade red accent panel",(x,-y0-.09,2.81),(2.55,.08,.24),"red","Exterior",.005)
    for x in (-12,12):
        box("Roof ventilation enclosure",(x,4,3.85),(4.8,3.0,.82),"slate","Roof",.035)
        for i in range(8):box("Roof enclosure slat",(x-1.87+i*.52,2.45,3.83),(.10,.075,.61),"white","Roof",.005)
    rooms={};cams=[{"name":"Exterior","position":[43,-46,18],"target":[0,0,1.6]}]
    for side,labels in [(-1,["Triage","Observation","StaffAndSupplies"]),(1,["Reception","TreatmentBay","Consultation"])]:
        for i,(lo,hi) in enumerate(sections):
            z=labels[i];cy=(lo+hi)/2;rooms[z]=(side*3.25,cy);doorsign(z,side*(hall-.06),cy,z,-side);threshold(side,hall,cy,z)
            for y in (cy-1.75,cy+1.75):light_fixture(side*8.6,y,z)
            if z=="Reception":
                counter(8.2,cy+1.90,5.6,.90,z,"Reception");display(7.15,cy+1.90,z);display(9.8,cy+1.90,z)
                for x in (6.5,7.35,8.2,9.05,9.9,10.75):
                    seat("Waiting visitor",x,cy-2.3,z,"blue",-1)
                box("Wayfinding panel",(14.6,cy,.9),(1.8,.1,1.5),"white",z,.025,True)
                sign("Clinic directions","RECEPTION / WAITING",(14.6,cy-.063,1.33),(math.pi/2,0,0),.12,z,"teal")
            elif z in ("Triage","Observation","TreatmentBay"):
                for idx,x in enumerate((side*7.0,side*10.5,side*13.9)):
                    bed(x,cy,z);medical_cart(x+side*.8,cy-1.1,z);counter(x,cy+2.5,.86,.58,z)
                    if idx!=2:
                        # Privacy partitions parallel to bed length; keep the entrance clear.
                        xx=x+side*1.6
                        box("Privacy partition foot",(xx,cy+0.2,.14),(.42,2.35,.13),"slate",z,.008)
                        for yy in (-.92,1.32):box("Privacy partition upright",(xx,cy+yy,1.04),(.055,.055,1.94),"slate",z,.008)
                        beam("Privacy frame top rail",(xx,cy-.92,1.98),(xx,cy+1.32,1.98),.049,"slate",z)
                        folded_curtain(xx,cy,z)
                counter(side*14.7,lo+.65,2.0,.68,z)
                for idx,x in enumerate((side*7.0,side*10.5,side*13.9)):
                    # Monitor and bedside drawer remain separate; no panel
                    # crosses the screen or floats without support.
                    display(x,cy+2.5,z,.96)
                    box("Bed headboard ID card",(x,cy-1.106,.82),(.18,.024,.075),"teal",z,.004)
                wall_panel_y(side*3.55,hi-.14,z,z.replace("Bay"," BAY").upper())
            elif z=="StaffAndSupplies":
                for x in (-14.3,-12.6,-10.9,-9.2):shelf(x,hi-.46,z,width=1.22)
                for x in (-13.2,-9.1):deskchair(x,cy-1.5,z)
                counter(-7.2,cy+1.85,2.2,.63,z,"Supplies")
            else:
                deskchair(8.2,cy-1.6,z);seat("Consultation visitor",10.0,cy-1.6,z)
                for x in (12.1,14.0):bed(x,cy+.55,z);medical_cart(x+.70,cy-.55,z)
                counter(11.3,hi-.7,4.8,.62,z,"Casework")
            cams.append({"name":z,"position":[side*3.45,cy-1.24,1.66],"target":[side*10.1,cy+.65,1.20]})
    common_finish("BLD-000820",rooms,cams,x0,y0)

def notebook(x,y,z,angle=0):
 # Covered notebook, page block and small contrasting pencil with safe props.
 cover=box("Textbook cloth cover",(x,y,.810),(.235,.315,.030),"teal",z,.004)
 cover.rotation_euler.z=angle
 pages=box("Textbook fine paper block",(x,y,.829),(.215,.293,.021),"paper",z,.003);pages.rotation_euler.z=angle
 top=box("Textbook top cover",(x,y,.844),(.235,.315,.010),"blue",z,.003);top.rotation_euler.z=angle
 spine=box("Book binding",(x-.112*math.cos(angle),y-.112*math.sin(angle),.831),(.019,.320,.043),"slate",z,.004);spine.rotation_euler.z=angle
 po=box("Wood pencil",(x+.19,y+.04,.806),(.017,.155,.017),"wood",z,.003);po.rotation_euler.z=angle+.32
def wall_clock(x,y,z,m="slate"):
 # Real circular face and simple metal surround, fixed decorative hands.
 cyl("Wall clock rim",(x,y,2.36),.21,.055,m,z,32,rot=(math.pi/2,0,0))
 cyl("Clock ivory dial",(x,y-.033,2.36),.182,.013,"paper",z,32,rot=(math.pi/2,0,0))
 for a in np.linspace(0,math.tau,12,endpoint=False):
  beam("Clock index",(x+.153*math.sin(a),y-.044,2.36+.153*math.cos(a)),(x+.172*math.sin(a),y-.044,2.36+.172*math.cos(a)),.009,"slate",z)
 beam("Clock minute hand",(x,y-.052,2.36),(x+.069,y-.052,2.48),.014,"slate",z)
 beam("Clock hour hand",(x,y-.053,2.36),(x-.082,y-.053,2.32),.017,"slate",z)
def college():
    MAT["wall"]=MAT["school_wall"];MAT["ext"]=material("Off-white university plaster",(.74,.72,.67),.84,pattern=((211,209,198),"plaster"))
    x0,y0=facade(W,D,3.5);hall=1.55
    sections=[(-y0+.14,-2.85),(-2.85,2.85),(2.85,y0-.14)]
    corridors(x0,y0,hall,sections);door_trim_and_baseboards(x0,y0,hall,sections)
    # Contemporary collegiate architecture, brick side piers, timber louvers,
    # and stepped entry roof different from the boarding-school gable.
    plain_roof(W,D,"roof",3.36)
    brick=material("Warm campus brick",(.40,.21,.14),.81,pattern=((145,85,66),"concrete"));MAT["campusbrick"]=brick
    for x in (-8.55,-5.0,5.0,8.55):
        box("Campus vertical brick pier",(x,-y0-.08,1.62),(.37,.22,3.1),"campusbrick","Exterior",.012)
    box("Entrance projecting lintel",(0,-y0+.19,3.26),(6.4,1.55,.24),"timber","Exterior",.025)
    station_sign("TEACHER TRAINING COLLEGE",-y0,6.3)
    for x in (-2.55,2.55):
        box("Entrance timber pillar",(x,-y0-.43,1.50),(.23,.23,3.0),"timber","Exterior",.012)
    for side in (-1,1):
        for i in range(12):
            xx=side*(3.1+i*.55)
            box("External timber shade louver",(xx,-y0-.17,2.68),(.09,.31,.55),"timber","Exterior",.007)
    # Compact raised entry hall and asymmetric reading-wing skylight.
    box("High clerestory hall envelope",(0,-4.5,3.97),(6.45,5.90,1.32),"ext","Roof",.025)
    for xx in (-2.32,-.78,.78,2.32):box("Upper entry glazed panel",(xx,-7.46,4.00),(1.42,.052,.78),"glass","Roof",.012)
    for xx in (-3.0,-1.55,0,1.55,3.0):box("Upper entrance mullion",(xx,-7.50,4.),(.09,.12,.95),"slate","Roof",.007)
    box("Clerestory roof cap",(0,-4.5,4.69),(6.75,6.15,.13),"roof","Roof",.02)
    for x in (-7.0,7.0):
        box("Raised masonry sill band",(x,-y0-.055,.37),(5.58,.12,.32),"campusbrick","Exterior",.006)
    box("Reading wing raised skylight",(5.2,2.8,3.68),(5.5,3.5,.45),"glass","Roof",.018)
    for i in range(5):box("Skylight frame",(3.0+i*1.10,2.8,3.94),(.09,3.55,.07),"slate","Roof")
    rooms={};cams=[{"name":"Exterior","position":[29,-33,14],"target":[0,0,1.9]}]
    for side,labels in [(-1,["LectureStudio","PracticeClassroom","LearningLibrary"]),(1,["TeachingLab","SeminarStudio","FacultyOffice"])]:
        for i,(lo,hi) in enumerate(sections):
            z=labels[i];cy=(lo+hi)/2;rooms[z]=(side*2.6,cy);doorsign(z,side*(hall-.06),cy,z,-side);threshold(side,hall,cy,z)
            for y in (cy-1.2,cy+1.2):light_fixture(side*6.3,y,z)
            if z in ("LectureStudio","PracticeClassroom","TeachingLab"):
                for x in (side*5.0,side*6.75,side*8.5):
                    for y in (cy-1.35,cy+.45):
                        deskchair(x,y,z,facing=-1)
                        if z!="TeachingLab":notebook(x-.12,y,z,angle=.08*math.sin(x+y))
                box("Writing board",(side*7.15,hi-.12,1.65),(4.65,.07,1.18),"chalk",z,.014)
                sign("Classroom study text","TEACHING PRACTICE",(side*7.15,hi-.18,1.78),(math.pi/2,0,0),.17,z,"paper")
                box("Blackboard chalk ledge",(side*7.15,hi-.19,1.03),(4.55,.12,.036),"wood",z,.005)
                for j in range(3):box("Chalk",(side*7.1+j*.19,hi-.22,1.062),(.115,.024,.027),"paper",z,.004)
                wall_clock(side*4.10,hi-.13,z)
                wall_panel_y(side*3.55,hi-.14,z,"CLASS TIMETABLE")
                if z=="TeachingLab":
                    for x in (side*5.0,side*6.75,side*8.5):display(x,cy+.45,z,.77)
                else:counter(side*9.3,hi-.78,1.35,.60,z,"Teaching materials")
            elif z=="LearningLibrary":
                for x in (-9.3,-7.8,-6.3,-4.8):shelf(x,hi-.49,z,width=1.22)
                for x in (-8.3,-6.4):deskchair(x,cy-1.05,z);notebook(x-.12,cy-1.05,z,.12)
            elif z=="SeminarStudio":
                box("Seminar conference table",(7.45,cy,.76),(3.5,1.25,.075),"wood",z,.028,True)
                for x in (6.1,7.1,8.1,9.1):
                    for yy in (-.96,.96):seat("Seminar chair",x,cy+yy,z,"blue",1 if yy>0 else -1)
                shelf(9.45,hi-.5,z,width=1.0)
            else:
                for x in (5.7,8.2):deskchair(x,cy-1.05,z);notebook(x-.12,cy-1.05,z,.15)
                for x in (6.2,8.0,9.3):shelf(x,hi-.50,z,width=1.08)
            cams.append({"name":z,"position":[side*2.75,cy,1.62],"target":[side*7.6,cy,1.17]})
    common_finish("BLD-003031",rooms,cams,x0,y0)

def crop_lab():
    MAT["ext"]=material("Off-white university plaster",(.74,.72,.67),.84,pattern=((211,209,198),"plaster"))
    MAT["roof"]=material("Agricultural sage enamel roof",(.19,.31,.19),.56,.20)
    MAT["seedcase"]=material("Natural seed tray fiber",(.29,.18,.082),.88)
    MAT["leaf"]=material("Crop foliage",(.12,.31,.06),.74)
    x0,y0=facade(W,D,3.8);hall=1.9
    sections=[(-y0+.14,-3.5),(-3.5,3.5),(3.5,y0-.14)];corridors(x0,y0,hall,sections);door_trim_and_baseboards(x0,y0,hall,sections)
    # Low research building with a distinctive twin sawtooth daylight roof.
    box("Closed ceiling slab",(0,0,3.19),(W-.45,D-.45,.18),"ceiling","Roof")
    for side in (-1,1):
        xx=side*W/4
        roof=box("Sawtooth sloping roof",(xx,0,3.77),(math.hypot(W/2,1.1),D-.16,.13),"roof","Roof",.015)
        roof.rotation_euler.y=math.atan2(1.1,W/2)
        for yy in np.arange(-D/2+.65,D/2-.45,1.65):
            beam("Sawtooth roof standing seam",(xx-W/4+.05,float(yy),4.395),(xx+W/4-.05,float(yy),3.30),.028,"slate","Roof")
        box("Low roof eave gutter",(xx+W/4-.075,0,3.30),(.10,D-.18,.10),"slate","Roof",.006)
        box("Daylight clerestory",(xx-W/4+.17,0,3.75),(.10,D-.55,1.08),"glass","Roof",.01)
        for yy in np.arange(-y0+.5,y0-.3,1.8):box("Clerestory mullion",(xx-W/4+.05,float(yy),3.76),(.18,.06,1.09),"slate","Roof",.005)
        # Closed triangular end panels, model as simple continuous triangles.
        for yy in (-y0,y0):
            mesh=bpy.data.meshes.new("Agricultural clerestory end")
            mesh.from_pydata([(xx-W/4,yy,3.20),(xx+W/4,yy,3.20),(xx-W/4,yy,4.31)],[],[(0,1,2)])
            mesh.update();ob=bpy.data.objects.new("Closed clerestory end",mesh);ob.data.materials.append(MAT["roof"]);zone("Roof").objects.link(ob);ob["zone"]="Roof"
    box("Field lab entrance canopy",(0,-y0+.08,2.76),(5.5,1.45,.17),"roof","Exterior",.025);station_sign("CROP SELECTION RESEARCH LAB",-y0,7.0)
    for side in (-1,1):
        for yy in (-D*.29,0,D*.29):
            box("Exterior roof drain pipe",(side*(x0+.15),yy,1.74),(.105,.105,3.40),"slate","Exterior",.009)
        box("Field laboratory sill band",(side*8.8,-y0-.085,.37),(6.5,.16,.28),"concrete","Exterior",.009)
    for xx in (-2.25,2.25):
        box("Field lab entry canopy post",(xx,-y0-.38,1.29),(.16,.16,2.58),"slate","Exterior",.01)
    for side in (-1,1):
        for xx in (side*5.1,side*9.2,side*11.7):box("Sage structural cladding fin",(xx,-y0-.12,1.82),(.13,.36,2.57),"roof","Exterior",.007)
    rooms={};cams=[{"name":"Exterior","position":[36,-40,18],"target":[0,0,2.1]}]
    def raised_tray(x,y,z):
        box("Supported crop experiment bench",(x,y,.78),(2.20,.92,.11),"wood",z,.012,True)
        for dx in (-.94,.94):
            for dy in (-.35,.35):box("Bench steel leg",(x+dx,y+dy,.39),(.07,.07,.78),"slate",z,.006)
        box("Seed tray base",(x,y,.88),(2.04,.76,.09),"seedcase",z,.009)
        box("Seed tray growing substrate",(x,y,.929),(1.96,.69,.03),"earth",z)
        for k in range(8):
            for j in range(3):
                xx=x-.84+k*.235;yy=y-.23+j*.23;h=.17+.09*(.5+.5*math.sin(k*2.2+j*1.7+x*.9+y*.7))
                beam("Crop stem",(xx,yy,.947),(xx,yy,.947+h),.010,"green",z)
                for base_angle in (.4,2.5,4.6):
                    angle=base_angle+.27*math.sin(xx*19+yy*7+base_angle)
                    leaf_length=.080+.026*(.5+.5*math.sin(xx*11+base_angle))
                    tip=(xx+leaf_length*math.cos(angle),yy+leaf_length*math.sin(angle),.947+h+.04)
                    stem=(xx,yy,.947+h*.64)
                    p=Vector(stem);b=Vector(tip);axis=b-p;normal=Vector((-math.sin(angle),math.cos(angle),0))
                    v=[tuple(p)]
                    for t in (.30,.68):
                        mid=p+axis*t+Vector((0,0,.018*math.sin(math.pi*t)))
                        width=(.020+.007*math.sin(xx*23+angle))*math.sin(math.pi*t)**.72
                        v.extend((tuple(mid-normal*width-Vector((0,0,.006))),tuple(mid),tuple(mid+normal*width-Vector((0,0,.006)))))
                    v.append(tuple(b+Vector((0,0,.007))))
                    faces=[(0,1,2),(0,2,3),(1,4,5,2),(2,5,6,3),(4,7,5),(5,7,6)]
                    mesh=bpy.data.meshes.new("Tapered crop leaf");mesh.from_pydata(v,[],faces);mesh.update();o=bpy.data.objects.new("Tapered crop leaf",mesh);o.data.materials.append(MAT["leaf"]);o["zone"]=z;zone(z).objects.link(o)
                    for poly in mesh.polygons:poly.use_smooth=True
        for dx in (-.86,0,.86):
            box("Small crop label stake",(x+dx,y-.30,1.07),(.018,.018,.25),"white",z)
            box("Crop label",(x+dx,y-.31,1.20),(.12,.023,.085),"paper",z,.002)
    for side,labels in [(-1,["SeedArchive","GerminationLab","SoilStudy"]),(1,["PlantTrialRoom","ObservationLab","ResearchOffice"])]:
        for i,(lo,hi) in enumerate(sections):
            z=labels[i];cy=(lo+hi)/2;rooms[z]=(side*3.,cy);doorsign(z,side*(hall-.06),cy,z,-side);threshold(side,hall,cy,z)
            for y in (cy-1.55,cy+1.55):light_fixture(side*7.4,y,z)
            if z in ("GerminationLab","PlantTrialRoom"):
                for x in (side*6.8,side*10.0):
                    for y in (cy-1.45,cy+1.45):raised_tray(x,y,z)
                counter(side*12.15,cy-1.8,.85,1.7,z,"Trial records")
                wall_panel_y(side*3.55,hi-.14,z,"TRIAL OBSERVATIONS")
                box("Trial room wash tray",(side*12.15,cy-1.8,.96),(.60,.80,.13),"slate",z,.025)
                beam("Wash tray faucet visual",(side*12.15,cy-1.45,1.04),(side*12.15,cy-1.45,1.31),.048,"white",z)
            elif z=="SeedArchive":
                for x in (-12.0,-10.5,-9.0,-7.5):
                    counter(x,hi-.62,1.3,.81,z,"Reference stock")
                    for j in range(4):
                        cyl("Labeled sealed seed jar",(x-.42+j*.28,hi-.62,1.09),.102,.30,"clear_glass",z,16)
                        cyl("Seed jar lid",(x-.42+j*.28,hi-.62,1.25),.105,.038,"slate",z,16)
                for x in (-10.4,-7.7):shelf(x,cy-1.7,z,width=1.3)
            elif z in ("SoilStudy","ObservationLab"):
                for y in (cy-1.5,cy+1.5):
                    counter(side*9.0,y,4.3,.92,z,"Observation table");microscope(side*8.1,y,z);instrument(side*10.4,y,z)
                    for x in (side*8.,side*10.):seat("Research stool",x,y-.7,z,"slate",-1)
                counter(side*12.25,cy,.72,1.9,z,"Samples")
            else:
                for x in (6.8,9.0,11.3):deskchair(x,cy-1.18,z)
                for x in (6.0,7.8,9.6,11.4):shelf(x,hi-.45,z,width=1.3)
            cams.append({"name":z,"position":[side*3.2,cy,1.65],"target":[side*9.2,cy,1.18]})
    common_finish("BLD-000923",rooms,cams,x0,y0)

{"emergency":emergency,"college":college,"crop_lab":crop_lab}[arg]()
