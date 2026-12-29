"""Functional historic clinic, literacy school and farm polytunnel candidates.
Separate original visual IDs, source footprint, exterior/interior art only.
"""
import sys,os,math
from pathlib import Path
arg=sys.argv[sys.argv.index("--")+1]
SPEC={"herbal_clinic":("BLD-000811_FP_PILOT","herbal_clinic_pilot",22.,18.),
      "literacy_school":("BLD-000881_FP_PILOT","literacy_school_pilot",29.,23.),
      "polytunnel":("PBL-000109_FP_PILOT","polytunnel_pilot",7.3,4.4)}
ID,FOLDER,W,D=SPEC[arg];os.environ["FACILITY_ID"]=ID;os.environ["FACILITY_FOLDER"]=FOLDER
sys.path.insert(0,str(Path(__file__).resolve().parent))
from facility_common import *
add_materials()
MAT["warmbrick"]=material("Ancient earthen brick and mortar",(.48,.32,.20),.88,pattern=((163,116,81),"concrete"))
MAT["roofclay"]=material("Ancient fired clay roof tile",(.42,.19,.08),.78,pattern=((131,76,50),"tile"))
MAT["cream"]=material("School weathered cream plaster",(.76,.63,.46),.84,pattern=((201,168,125),"plaster"))
MAT["brick"]=material("Warm campus brick",(.49,.25,.17),.83,pattern=((145,85,66),"concrete"))
MAT["roofred"]=material("Red clay school roof",(.48,.22,.14),.79,pattern=((132,72,48),"tile"))
MAT["leafdark"]=material("Plant leaf shaded green",(.055,.18,.04),.82)
MAT["leaflight"]=material("Plant leaf spring green",(.18,.36,.055),.8)
MAT["ceramic"]=material("Earthenware pot",(.42,.18,.08),.88)
MAT["washedlinen"]=material("Cotton woven cot cloth",(.69,.64,.45),.88)
MAT["seed"]=material("Seeds and dried plant matter",(.25,.19,.075),.88)
def slab(name,x0,x1,y0,y1,z,mat="concrete",coll=True):
 return box(name,((x0+x1)/2,(y0+y1)/2,z/2),(x1-x0,y1-y0,z),mat,"Ground",coll=coll)
def original_textile():
 n=256;y,x=np.indices((n,n),dtype=np.float32);rng=np.random.default_rng(811)
 weave=np.sin(x*math.tau/5)*4+np.sin(y*math.tau/6)*3+np.sin(x*math.tau/5)*np.sin(y*math.tau/6)*2+rng.normal(0,1.25,(n,n))
 for key,palette in (("washedlinen",(174,164,135)),("linen",(214,207,185))):
  path=TEX/(key+"_woven.jpg");Image.fromarray(np.clip(np.array(palette)[None,None,:]+weave[:,:,None],0,255).astype(np.uint8)).save(path,quality=92,subsampling=0)
  nt=MAT[key].node_tree;t=nt.nodes.new("ShaderNodeTexImage");t.image=bpy.data.images.load(str(path));nt.links.new(t.outputs["Color"],nt.nodes.get("Principled BSDF").inputs["Base Color"])
def textile_mesh(name,vs,faces,uvs,material_key,z,thickness=0):
 mesh=bpy.data.meshes.new(name);mesh.from_pydata(vs,[],faces);mesh.update()
 o=bpy.data.objects.new(name,mesh);zone(z).objects.link(o);o["zone"]=z;mesh.materials.append(MAT[material_key])
 uv=mesh.uv_layers.new(name="UVMap")
 for poly in mesh.polygons:
  poly.use_smooth=True
  for li in poly.loop_indices:uv.data[li].uv=uvs[mesh.loops[li].vertex_index]
 if thickness:
  mod=o.modifiers.new("Woven cloth thickness","SOLIDIFY");mod.thickness=thickness
def cot_textile(x,y,z):
 nx,ny=21,27;vs=[];uv=[];faces=[]
 for j in range(ny):
  v=j/(ny-1);b=(v-.5)*1.48
  for i in range(nx):
   u=i/(nx-1);a=(u-.5)*1.10;edge=max(0,(abs(a)-.45)/.10);end=max(0,(abs(b)-.66)/.08)
   top=.719+.008*math.sin(a*23+b*12)+.003*math.sin(b*28-a*19)-.075*min(1,edge)-.035*min(1,end)
   vs.append((x+a,y-.13+b,top));uv.append((u*3,v*4))
 for j in range(ny-1):
  for i in range(nx-1):
   k=j*nx+i;faces.append((k,k+1,k+nx+1,k+nx))
 textile_mesh("Draped woven cover",vs,faces,uv,"washedlinen",z,.006)
 # Soft, rounded cushion with actual shallow depression and uneven seam.
 N,R=28,12;vs=[(x,y+.64,.829)];uv=[(.5,1)];faces=[]
 def sp(v,e):return math.copysign(abs(v)**e,v)
 for j in range(1,R):
  f=math.pi*j/R
  for i in range(N):
   a=math.tau*i/N;rr=math.sin(f)**.6
   vs.append((x+.37*rr*sp(math.cos(a),.7),y+.64+.22*rr*sp(math.sin(a),.7),.771+.058*math.cos(f)+.006*math.sin(2*a)*math.sin(f)));uv.append((i/N,j/R))
 bot=len(vs);vs.append((x,y+.64,.713));uv.append((.5,0))
 for i in range(N):faces.append((0,1+i,1+(i+1)%N))
 for j in range(R-2):
  for i in range(N):
   a=1+j*N+i;b=1+j*N+(i+1)%N;faces.append((a,a+N,b+N,b))
 for i in range(N):faces.append((bot,1+(R-2)*N+(i+1)%N,1+(R-2)*N+i))
 textile_mesh("Soft shaped pillow",vs,faces,uv,"linen",z)
def woodtable(x,y,z,w=1.65,d=.68,h=.79):
 box("Handcrafted plank table",(x,y,h),(w,d,.07),"timber",z,.012,True)
 for dx in (-w/2+.10,w/2-.10):
  for dy in (-d/2+.08,d/2-.08):box("Wooden table leg",(x+dx,y+dy,h*.47),(.07,.07,h-.08),"timber",z,.003)
def bench(x,y,z,w=1.6,depth=.42):
 box("Solid wooden bench seat",(x,y,.46),(w,depth,.075),"wood",z,.014,True)
 for dx in (-w/2+.12,w/2-.12):
  box("Bench end support",(x+dx,y,.23),(.10,depth*.85,.42),"timber",z,.006)
def leaf_textures():
 n=256;Y,X=np.indices((n,n),dtype=np.float32);rng=np.random.default_rng(100109)
 u=(X/(n-1)-.5)*2;t=Y/(n-1)
 # Original biological leaf surface: curved fibrous reticulate veins and low-frequency mottling.
 mid=np.exp(-(u/.025)**2)*23
 branches=np.exp(-((np.sin((t+.18*np.abs(u))*math.tau*8))/.10)**2)*np.exp(-np.abs(u)*3)*5
 mottled=np.sin(X*.07+Y*.05)*np.sin(Y*.10)*4+rng.normal(0,1.5,(n,n))
 for key,col in (("leafdark",(42,82,30)),("leaflight",(56,104,37))):
  p=TEX/(key+"_veins.jpg")
  rgb=np.clip(np.array(col)[None,None,:]+(mid+branches+mottled)[:,:,None],0,255).astype(np.uint8)
  Image.fromarray(rgb).save(p,quality=92,subsampling=0)
  nt=MAT[key].node_tree;node=nt.nodes.new("ShaderNodeTexImage");node.image=bpy.data.images.load(str(p));nt.links.new(node.outputs["Color"],nt.nodes.get("Principled BSDF").inputs["Base Color"])
leaf_textures()
def leaves(x,y,z,zone_name,seed,scale=1.,n=7):
 # Eleven section curved blades with distinct lengths, cup, midrib and softly irregular margins.
 r=np.random.default_rng(seed);vv=[];fs=[];mi=[];uv=[];nx=5;ny=11
 for i in range(n):
  a=i*math.tau/n+float(r.uniform(-.25,.25));L=float(r.uniform(.14,.29))*scale;B=L*float(r.uniform(.24,.38))
  d=Vector((math.cos(a),math.sin(a),0));side=Vector((-math.sin(a),math.cos(a),0));c=Vector((x,y,z));k=len(vv);phase=float(r.uniform(0,math.tau))
  for j in range(ny):
   t=j/(ny-1);shape=max(.035,math.sin(math.pi*t)**.78);ll=L*t
   for kx in range(nx):
    u=2*kx/(nx-1)-1;bb=B*shape*u*(1+.065*math.sin(8*math.pi*t+phase)*abs(u))
    hh=L*(.29*math.sin(math.pi*t)+.32*t-.11*u*u*shape+.035*math.sin(4*math.pi*t+phase)*abs(u)*shape)
    vv.append(tuple(c+d*ll+side*bb+Vector((0,0,hh))));uv.append((kx/(nx-1),t))
  for j in range(ny-1):
   for kx in range(nx-1):
    q=k+j*nx+kx;fs.append((q,q+1,q+nx+1,q+nx));mi.append((i+seed)%2)
 obm=bpy.data.meshes.new("Veined curved leaf blades");obm.from_pydata(vv,[],fs);obm.update();ob=bpy.data.objects.new("True leaf blade clump",obm);zone(zone_name).objects.link(ob);ob["zone"]=zone_name
 obm.materials.append(MAT["leafdark"]);obm.materials.append(MAT["leaflight"])
 uvl=obm.uv_layers.new(name="UVMap")
 for p,v in zip(obm.polygons,mi):
  p.material_index=v;p.use_smooth=True
  for li in p.loop_indices:uvl.data[li].uv=uv[obm.loops[li].vertex_index]
def pot(x,y,z,zone_name,seed=1,r=.105):
 # Closed lathed earthen pot body, inset soil and plant blades.
 N=18;profiles=[(0,r*.62),(.025,r*.68),(.105,r),(.15,r*1.03),(.17,r*1.10),(.19,r*1.02),(.19,r*.83),(.145,r*.77)]
 verts=[];faces=[]
 for h,rr in profiles:
  for k in range(N):a=k*math.tau/N;verts.append((x+rr*math.cos(a),y+rr*math.sin(a),z+h))
 for j in range(len(profiles)-1):
  for k in range(N):faces.append((j*N+k,j*N+(k+1)%N,(j+1)*N+(k+1)%N,(j+1)*N+k))
 faces.append(tuple(reversed(range(N))))
 mesh=bpy.data.meshes.new("Lathed earthen vessel");mesh.from_pydata(verts,[],faces);mesh.update();o=bpy.data.objects.new("Earthen plant pot",mesh);zone(zone_name).objects.link(o);o["zone"]=zone_name;mesh.materials.append(MAT["ceramic"])
 for p in mesh.polygons:p.use_smooth=True
 cyl("Inset pot soil",(x,y,z+.149),r*.76,.018,"earth",zone_name,18)
 leaves(x,y,z+.16,zone_name,seed,scale=.62+.10*(seed%4),n=5+seed%5)
def hip_roof(x0,x1,y0,y1,eave,peak,mat,z="Roof"):
 # Four sloping surfaces with a short ridge parallel to the long axis.
 w=x1-x0;d=y1-y0;cx=(x0+x1)/2;cy=(y0+y1)/2
 # Long axis is Y; hip ends close the eave without wall geometry overlap.
 ridge=min(d*.36,max(.22,(d-w*.70)/2))
 vs=[(x0,y0,eave),(x1,y0,eave),(x1,y1,eave),(x0,y1,eave),(cx,cy-ridge,peak),(cx,cy+ridge,peak)]
 faces=[(0,1,4),(1,2,5,4),(2,3,5),(3,0,4,5)]
 mesh=bpy.data.meshes.new("Four-sided hip roof");mesh.from_pydata(vs,[],faces);mesh.update()
 uv=mesh.uv_layers.new(name="UVMap")
 for p in mesh.polygons:
  for li in p.loop_indices:
   c=mesh.vertices[mesh.loops[li].vertex_index].co;uv.data[li].uv=(c.x*.85,c.y*.85)
 o=bpy.data.objects.new("Hipped tile roof",mesh);zone(z).objects.link(o);o["zone"]=z;mesh.materials.append(MAT[mat])
 for a,b in ((0,4),(1,4),(2,5),(3,5),(4,5)):beam("Roof hip and ridge tile cap",vs[a],vs[b],.12,mat,z)
 for j in (0,1,2,3):beam("Solid fascia",vs[j],vs[(j+1)%4],.13,"timber",z)
def opaque_wall(label,axis,fixed,start,end,base=.08,height=3.05,mat="ext"):
 segwall(label,axis,fixed,start,end,base,height,.27,mat,"Exterior")
def windows_for(a,b):
 n=max(1,int((b-a)/3.2));result=[]
 for i in range(n):
  l=a+(b-a)*i/n+.48;r=a+(b-a)*(i+1)/n-.48
  if r-l>.55:result.append((l,r))
 return result
def wing_layout(parent,school=False):
 # Two genuinely perpendicular wings and a planted/usable open courtyard.
 x0=-W/2+.20;x1=W/2-.20;y0=-D/2+.20;y1=D/2-.20
 seam=-.5 if not school else -1.0
 rear_y=1.65 if not school else 1.2
 c=(x0+seam)/2;hall=1.18 if not school else 1.55;height=3.25 if not school else 3.65
 roofmat="roofred" if school else "roofclay"
 # Center courtyard ground; two separate enclosed floor slabs and open path.
 slab("Courtyard sandstone foundation datum",-W/2,W/2,-D/2,D/2,.055,"concrete",True)
 slab("Front/main wing floor",x0,seam,y0,y1,.12,"floor",True)
 slab("Transverse rear wing floor",seam,x1,rear_y,y1,.12,"floor",True)
 # Outer envelope of L, uninterrupted rear join.
 for a,b in ((x0,c-1.04),(c+1.04,seam)):
  wins=windows_for(a,b)
  if school:
   # Keep the teaching-board wall opaque, with a narrow end window for daylight.
   wins=[(a+.46,a+1.40)] if b<c else [(b-1.40,b-.46)]
  windowwall("Front wing window","x",y0,a,b,wins,"Exterior",height=height)
 if school:
  # The recessed civic portico preserves the exact footprint while creating depth.
  ey=y0+.78
  doorwall("Recessed school entry","x",ey,c-1.04,c+1.04,[(c-.91,c+.91)],"Exterior",height=height,thick=.27,m="ext")
  for xx in (c-1.04,c+1.04):segwall("Portico return wall","y",xx,y0,ey,.08,height,.20,"ext","Exterior")
  box("School entablature signboard",(c,y0+.10,2.93),(2.14,.22,.31),"cream","Exterior",.014)
  sign("School entry lettering","LITERACY SCHOOL",(c,y0-.02,2.93),(math.pi/2,0,0),.117,"Exterior","slate")
 else:
  doorwall("Public entry","x",y0,c-1.04,c+1.04,[(c-.94,c+.94)],"Exterior",height=height,thick=.27,m="ext")
 windowwall("Long outer wall","y",x0,y0,y1,windows_for(y0,y1),"Exterior",height=height)
 windowwall("Continuous rear wall","x",y1,x0,x1,windows_for(x0,x1),"Exterior",height=height)
 windowwall("Rear exterior end","y",x1,rear_y,y1,windows_for(rear_y,y1),"Exterior",height=height)
 # Courtyard-facing walls, with separate genuine outdoor door.
 doorwall("Courtyard passage","y",seam,y0,rear_y,[((y0+rear_y)/2-.8,(y0+rear_y)/2+.8)],"Exterior",height=height,thick=.27,m="ext")
 courtyard_entry=(seam+x1)/2
 for a,b in ((seam,courtyard_entry-.85),(courtyard_entry+.85,x1)):
  windowwall("Courtyard-facing windows","x",rear_y,a,b,windows_for(a,b),"Exterior",height=height)
 doorwall("Courtyard wing door","x",rear_y,courtyard_entry-.85,courtyard_entry+.85,[(courtyard_entry-.76,courtyard_entry+.76)],"Exterior",height=height,thick=.27,m="ext")
 # Main wing corridor and three pairs of rooms.
 cuts=[y0,y0+(y1-y0)/3,y0+2*(y1-y0)/3,y1]
 for side in (-1,1):
  xx=c+side*hall
  for i in range(3):
   lo,hi=cuts[i:i+2];mid=(lo+hi)/2
   doorwall("Wing internal doorway","y",xx,lo,hi,[(mid-.81,mid+.81)],"Ground",height=height)
   if i:
    a,b=(x0+.15,xx) if side<0 else (xx,seam-.08)
    segwall("Wing room partition","x",lo,a,b,.12,height,.18,"wall","Ground")
 # Rear wing room division leaves an actual open passage from the last main room.
 rear_split=seam+(x1-seam)*.56
 doorwall("Transverse passage","y",rear_split,rear_y,y1,[(rear_y+1.0,rear_y+2.6)],"Ground",height=height)
 # Upper space is roof/ceiling, not an advertised inaccessible gameplay floor.
 box("Main wing ceiling",((x0+seam)/2,(y0+y1)/2,height+.105),(seam-x0,y1-y0,.12),"ceiling","Roof")
 box("Rear wing ceiling",((seam+x1)/2,(rear_y+y1)/2,height+.105),(x1-seam,y1-rear_y,.12),"ceiling","Roof")
 hip_roof(x0-.16,seam,y0-.16,y1+.12,height+.19,height+(1.68 if school else 1.18),roofmat)
 hip_roof(seam+.018,x1+.16,rear_y-.12,y1+.12,height+.19,height+(1.55 if school else 1.12),roofmat)
 # Covered portico and planted courtyard.
 pw=2.96 if school else 2.4
 for x in (c-pw/2+.14,c+pw/2-.14):
  box("Portico dressed pier",(x,y0-.10,1.48),(.26,.26,2.95),"ext","Exterior",.015)
 box("Portico canopy",(c,y0-.14,height-.12),(pw,.39,.12),"cream" if school else roofmat,"Exterior")
 if school:
  # Distinct dressed stone trim and courtyard reading pergola, not a scaled clinic.
  for xa,xb in ((x0,c-1.10),(c+1.10,seam)):
   box("Front white cornice",((xa+xb)/2,y0-.15,height-.05),(xb-xa,.18,.22),"cream","Exterior",.005)
  box("Courtyard wing cornice",((seam+x1)/2,rear_y-.15,height-.05),(x1-seam,.18,.22),"cream","Exterior",.004)
  for yy in np.linspace(y0+.9,y1-.9,6):box("Stone facade pilaster",(x0-.11,float(yy),1.70),(.20,.26,3.34),"cream","Exterior",.008)
  px=seam+7.0;py=y0+5.9
  for dx in(-1.65,1.65):
   for dy in(-.95,.95):box("Courtyard pergola upright",(px+dx,py+dy,1.23),(.14,.14,2.40),"timber","Courtyard",.009,True)
  for dy in(-1.05,1.05):box("Pergola support beam",(px,py+dy,2.48),(3.62,.14,.14),"timber","Courtyard",.006)
  for dx in np.linspace(-1.65,1.65,8):box("Open shade pergola rafter",(px+float(dx),py,2.58),(.10,2.33,.10),"timber","Courtyard",.006)
  bench(px,py+.62,"Courtyard",2.4)
 else:
  for yy in (y0+3.2,y0+5.0):
   box("Long raised herbal courtyard bed",(x1-1.60,yy,.20),(1.5,1.15,.36),"timber","Courtyard",.018,True)
   box("Planting bed soil",(x1-1.60,yy,.39),(1.30,.95,.05),"earth","Courtyard")
   for j in range(5):leaves(x1-2.1+j*.25,yy,.42,"Courtyard",j+120,scale=.7+j*.08)
 for xx in (seam+1.6,x1-1.6):
  box("Courtyard raised herb/flower bed",(xx,y0+1.2,.18),(1.25,1.0,.30),"timber","Courtyard",.025,True)
  box("Courtyard inset cultivated soil",(xx,y0+1.2,.35),(1.05,.80,.05),"earth","Courtyard")
  for k in range(5):leaves(xx-.42+k*.21,y0+1.2,.38,"Courtyard",k+1,scale=.9)
 bench(seam+2.3,rear_y-.9,"Courtyard")
 room_centers=[]
 for i in range(3):
  lo,hi=cuts[i:i+2];room_centers.extend([((x0+c-hall)/2,(lo+hi)/2),((c+hall+seam)/2,(lo+hi)/2)])
 return x0,x1,y0,y1,seam,rear_y,c,hall,cuts,room_centers,rear_split,courtyard_entry
def clinic():
 MAT["ext"]=MAT["warmbrick"];MAT["wall"]=MAT["cream"];MAT["floor"]=MAT["timber"];MAT["ceiling"]=MAT["timber"];original_textile()
 # Small shutters use wood rather than modern reflective office windows.
 MAT["clear_glass"]=MAT["timber"]
 x0,x1,y0,y1,seam,ry,c,hall,cuts,centers,split,ce=wing_layout("BLD-000811")
 names=["Consultation","Waiting","RestWard","HerbPreparation","HerbArchive","Observation"]
 rooms={}
 for i,(x,y) in enumerate(centers):
  z=names[i];side=-1 if i%2==0 else 1
  wallx=x0+.85 if side<0 else seam-.85
  rooms[z]=(x,y+.85)
  if z in ("Consultation","Observation","RestWard"):
   # Real cot geometry, supporting sides and a privacy screen; no medical claims.
   bx=wallx;by=y-.70
   box("Cot wooden platform",(bx,by,.53),(1.06,1.95,.12),"timber",z,.018,True)
   box("Cot plain textile mattress",(bx,by,.64),(1.02,1.88,.13),"washedlinen",z,.030)
   cot_textile(bx,by,z)
   for dx in(-.43,.43):
    for dy in(-.78,.78):box("Bed support leg",(bx+dx,by+dy,.28),(.09,.09,.50),"timber",z,.004)
   woodtable(x,y-1.7,z,1.1,.55);cyl("Earthen wash bowl",(x,y-1.7,.86),.18,.11,"ceramic",z,24)
  elif z=="Waiting":
   bench(x,y-1.5,z,2.0);bench(wallx,y+.7,z,1.3);pot(x,y-1.5,.50,z,30)
  else:
   woodtable(x,y-1.35,z,2.0,.71)
   for k in range(4):pot(x-.76+k*.34,y-1.34,.84,z,k+50,r=.073+.013*(k%3))
   cyl("Stone mortar bowl exterior",(x+.65,y-1.34,.89),.15,.12,"earth",z,24)
   beam("Wooden pestle handle",(x+.55,y-1.36,.92),(x+.73,y-1.28,1.10),.042,"timber",z)
   shelf(wallx,y+.55,z,depth=.40,width=1.45)
   for k in range(4):
    cyl("Lidded ceramic storage jar",(x-.6+k*.4,y-2.15,.23),.13,.40,"ceramic",z,20,coll=True)
 # Rear wing: learning and preparation spaces with unobstructed route.
 rx=(seam+split)/2;rx2=(split+x1)/2;mid=(ry+y1)/2
 for xx,n in ((rx,"HerbalGardenWorkshop"),(rx2,"SupplyRoom")):
  rooms[n]=(xx,mid+.85)
  woodtable(xx,mid-1.1,n,2.0,.75)
  for k in range(5):pot(xx-.75+k*.35,mid-1.1,.84,n,80+k)
  shelf(xx+.8,y1-.60,n,width=1.45)
 rooms["PlantedCourtyard"]=(seam+2.2,y0+3.1);rooms["EntryAisle"]=(c,y0+.70)
 cams=[{"name":"Exterior","position":[27,-30,20],"target":[0,0,1.8]},
       {"name":"Consultation","position":[centers[0][0],centers[0][1]+1.95,1.6],"target":[x0+.9,centers[0][1]-.7,.78]},
       {"name":"HerbPreparation","position":[centers[3][0],centers[3][1]+1.8,1.6],"target":[centers[3][0],centers[3][1]-1.35,.95]},
       {"name":"Cutaway","position":[0,0,32],"target":[0,0,0],"cutaway":True}]
 finalize("BLD-000811",[W,D],[c,y0+.7,.12],rooms,[x0+.14,x1-.14,y0+.1,y1-.1],cams)
def school():
 MAT["ext"]=MAT["brick"];MAT["wall"]=MAT["school_wall"];MAT["floor"]=MAT["wood"]
 x0,x1,y0,y1,seam,ry,c,hall,cuts,centers,split,ce=wing_layout("BLD-000881",True)
 names=["ReadingClassroom","WritingClassroom","BeginnerHall","TeacherOffice","ScriptArchive","GroupStudy"]
 rooms={}
 for i,(x,y) in enumerate(centers):
  z=names[i];rooms[z]=(x,y+.92)
  if i in (0,1,2,5):
   for yy in (y-1.55,y-.10):
    for xx in (x-1.25,x+1.25):deskchair(xx,yy,z)
   board_y=cuts[i//2]+.24
   box("Writing and reading chalk board",(x,board_y,1.67),(2.6,.085,1.15),"chalk",z,.008)
   box("Chalkboard wood frame",(x,board_y+.06,1.10),(2.72,.12,.11),"timber",z,.005)
   for dx in(-1.20,1.20):
    box("Chalkboard vertical support",(x+dx,board_y+.025,.86),(.07,.075,1.72),"timber",z,.004)
   for dx in(-1.30,1.30):box("Chalkboard edge frame",(x+dx,board_y,1.67),(.055,.075,1.19),"timber",z,.003)
   box("Chalkboard upper frame",(x,board_y,2.265),(2.72,.075,.055),"timber",z,.003)
   # Original book objects varied in muted classroom colors.
   for k in range(3):box("Cloth-bound primer",(x-1.25+k*.11,y-1.55,.81),(.09,.18,.027),["paper","teal","rust"][k],z,.003)
  else:
   woodtable(x,y-1.4,z,1.7,.75)
   shelf(x,y+2.35,z,width=2.10)
   bench(x-1.34,y+.10,z,1.2)
 for xx,n in (((seam+split)/2,"LibraryReadingRoom"),((split+x1)/2,"AssemblyLearningHall")):
  mid=(ry+y1)/2;rooms[n]=(xx,mid+.80)
  for j in(-1.6,.2):
   deskchair(xx-1.2,mid+j,n);deskchair(xx+1.2,mid+j,n)
  shelf(xx,y1-.65,n,width=2.65)
 rooms["OpenLearningCourtyard"]=(seam+4.25,y0+3.2);rooms["EntryAisle"]=(c,y0+.70)
 cams=[{"name":"Exterior","position":[35,-38,25],"target":[0,0,2.0]},
  {"name":"ReadingClassroom","position":[centers[0][0],centers[0][1]+2.55,1.62],"target":[centers[0][0],centers[0][1]-2.5,1.25]},
  {"name":"LibraryReadingRoom","position":[(seam+split)/2,ry+2.1,1.62],"target":[(seam+split)/2,y1-.74,1.2]},
  {"name":"Cutaway","position":[0,0,40],"target":[0,0,0],"cutaway":True}]
 finalize("BLD-000881",[W,D],[c,y0+.7,.12],rooms,[x0+.14,x1-.14,y0+.1,y1-.1],cams)
def polytunnel():
 MAT["floor"]=MAT["earth"];MAT["ext"]=MAT["polyglass"]
 p=MAT["polyglass"].node_tree.nodes.get("Principled BSDF");p.inputs["Base Color"].default_value=(.73,.79,.75,1);p.inputs["Alpha"].default_value=.31;p.inputs["Roughness"].default_value=.32
 xh=W/2-.10;yh=D/2-.10;h=2.85
 # Walkable compact hoop house with weathered steel hoops and translucent film.
 slab("Cultivated ground",-W/2,W/2,-D/2,D/2,.055,"earth",True)
 slab("Central compacted soil aisle",-.86,.86,-yh,yh,.085,"concrete",True)
 N=26;profile=[(xh*math.cos(math.pi*i/N),.18+(h-.18)*math.sin(math.pi*i/N)) for i in range(N+1)]
 for y in np.linspace(-yh,yh,5):
  for i in range(N):
   a,b=profile[i:i+2];beam("Galvanized arched hoop",(a[0],float(y),a[1]),(b[0],float(y),b[1]),.060,"slate","Roof")
 for i in range(0,N+1,4):
  xx,zz=profile[i];beam("Longitudinal hoop brace",(xx,-yh,zz),(xx,yh,zz),.045,"slate","Roof")
 # A contiguous thin curved film skin; no solid opaque overhead cube.
 vv=[];fs=[]
 for y in(-yh,yh):
  for xx,zz in profile:vv.append((xx,y,zz+.042))
 for i in range(N):fs.append((i,i+1,i+N+2,i+N+1))
 mesh=bpy.data.meshes.new("Curved greenhouse film");mesh.from_pydata(vv,[],fs);mesh.update();o=bpy.data.objects.new("Translucent stretched polytunnel film",mesh);zone("Roof").objects.link(o);o["zone"]="Roof";mesh.materials.append(MAT["polyglass"])
 for p in mesh.polygons:p.use_smooth=True
 for side in(-1,1):
  box("Anchored base rail",(side*xh,0,.15),(.11,D-.12,.18),"timber","Exterior",.015,True)
 # Front and rear transparent film end panel shaped to the arch, open in front.
 for y in(-yh,yh):
  top=[(x,y,z) for x,z in profile]
  for i in range(N):
   a,b=profile[i:i+2]
   if y<0 and min(a[0],b[0])<.75 and max(a[0],b[0])>-.75:
    # Header above an actual 1.5m wide, 2.05m high passage.
    bottom=2.05
   else:bottom=.05
   if min(a[1],b[1])<=bottom:continue
   v=[(a[0],y,bottom),(b[0],y,bottom),(b[0],y,b[1]),(a[0],y,a[1])]
   m=bpy.data.meshes.new("Film closure panel");m.from_pydata(v,[],[(0,1,2,3)]);m.update();ob=bpy.data.objects.new("Film end closure",m);zone("Exterior").objects.link(ob);ob["zone"]="Exterior";m.materials.append(MAT["polyglass"])
  for x in(-.80,.80):
   box("End door frame upright",(x,y,1.07),(.075,.075,2.14),"slate","Exterior",.006,True)
  box("End doorway header",(0,y,2.12),(1.68,.08,.09),"slate","Exterior",.008)
 for x in(-2.05,2.05):
  side=-1 if x<0 else 1
  # Bed ends leave front and rear aisle clearance; no inaccessible crop plots.
  box("Raised timber crop bed",(x,0,.22),(1.82,2.54,.39),"timber","CropBeds",.02,True)
  box("Aerated garden soil",(x,0,.44),(1.65,2.35,.08),"earth","CropBeds",.01)
  for ix in range(3):
   for iy in range(6):
    leaves(x-.57+ix*.57,-.93+iy*.37,.49,"CropBeds",201+ix*11+iy+(100 if side>0 else 0),scale=1.1,n=9)
  # Irrigation lines and simple non-operational watering fixture.
  for dx in(-.54,0,.54):
   beam("Drip line",(x+dx,-1.05,.50),(x+dx,1.05,.50),.025,"black","CropBeds")
 for x in(-1.25,1.25):
  box("Seedling staging shelf",(x,1.77,.70),(.70,.42,.06),"wood","Staging",.018,True)
  for dx in(-.27,.27):
   box("Staging shelf leg",(x+dx,1.77,.35),(.053,.35,.66),"slate","Staging")
  for j in range(3):pot(x-.22+j*.22,1.77,.76,"Staging",70+j,r=.08)
 # Explicit film collision bounds and the actual front opening. End panels are
 # transparent art, but cannot be walked through anywhere except the open doorway.
 PORTALS.append({"name":"Polytunnel front opening","position":[0,-yh,.055],"width":1.52,"height":2.05})
 for side in (-1,1):
  width=xh-.80;COLL.append({"name":"Front film wall","zone":"Exterior","center":[side*(.80+width/2),-yh,.80],"size":[width,.045,1.60]})
  COLL.append({"name":"Low curved side film barrier","zone":"Exterior","center":[side*(xh-.14),0,.67],"size":[.045,D-.18,1.34]})
 COLL.append({"name":"Rear closed film wall","zone":"Exterior","center":[0,yh,.85],"size":[2*xh,.045,1.70]})
 # Central aisle stays clear; viewing positions do not claim crop operation.
 rooms={"EntryAisle":(0,-1.55),"WestBedViewing":(-.5,-.45),"EastBedViewing":(.5,.45),"RearStagingAisle":(0,1.55)}
 cams=[{"name":"Exterior","position":[9,-10,6],"target":[0,0,1.2]},
 {"name":"CropBeds","position":[0,-1.5,1.55],"target":[-1.95,.25,.83]},
 {"name":"Staging","position":[0,.1,1.45],"target":[1.22,1.77,.81]},
 {"name":"Cutaway","position":[0,0,10],"target":[0,0,0],"cutaway":True}]
 finalize("PBL-000109",[W,D],[0,-1.55,.085],rooms,[-xh+.12,xh-.12,-yh+.10,yh-.10],cams)
{"herbal_clinic":clinic,"literacy_school":school,"polytunnel":polytunnel}[arg]()
