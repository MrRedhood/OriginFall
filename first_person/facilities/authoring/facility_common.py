"""Shared Blender art helpers for isolated first-person functional facilities.
Original city-builder exteriors remain untouched. Game art, not construction advice.
"""
import bpy, math, json, os
from pathlib import Path
from mathutils import Vector
from PIL import Image
import numpy as np
ROOT=Path(__file__).resolve().parent
OUT=ROOT/os.environ["FACILITY_FOLDER"]; OUT.mkdir(exist_ok=True)
TEX=OUT/"textures";TEX.mkdir(exist_ok=True)
ID=os.environ["FACILITY_ID"]
bpy.ops.object.select_all(action="SELECT");bpy.ops.object.delete(use_global=False)
rng=np.random.default_rng(39039+sum(map(ord,ID)))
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
def add_materials():
 MAT["timber"]=material("Natural structural timber",(.28,.15,.07),.73,pattern=((118,83,54),"wood"))
 MAT["barnwall"]=material("Weathered barn boards",(.37,.20,.09),.78,pattern=((123,81,52),"wood"))
 MAT["straw"]=material("Dry straw golden tan",(.45,.33,.12),.88,pattern=((168,131,66),"wood"))
 MAT["concrete"]=material("Sealed concrete",(.34,.36,.37),.72,pattern=((132,138,138),"concrete"))
 MAT["school_wall"]=material("Warm chalk-painted classroom walls",(.77,.72,.62),.88,pattern=((217,204,175),"plaster"))
 MAT["chalk"]=material("Green chalkboard",(.035,.15,.10),.85)
 MAT["paper"]=material("Paper and books",(.84,.78,.64),.76)
 MAT["rust"]=material("Terracotta painted metal",(.50,.18,.08),.63,.15)
 MAT["polyglass"]=material("Greenhouse transparent panels",(.65,.83,.78),.17)
 ps=MAT["polyglass"].node_tree.nodes.get("Principled BSDF");ps.inputs["Alpha"].default_value=.21;MAT["polyglass"].surface_render_method="DITHERED"
def beam(name,a,b,width,mat,z):
 a,b=Vector(a),Vector(b);o=box(name,(a+b)/2,(width,width,(b-a).length),mat,z,.006)
 o.rotation_euler=(b-a).to_track_quat('Z','Y').to_euler();return o
def roof_gable(name,half_x,half_y,eave,peak,z,mat="roof",glass=False):
 # Two real pitched panels, with actual beams beneath.
 for side in (-1,1):
  angle=math.atan2(peak-eave,half_x);length=math.hypot(half_x,peak-eave)
  obj=box(name,(side*half_x/2,0,(eave+peak)/2),(length+.15,2*half_y+.22,.09),mat,z,.01)
  obj.rotation_euler.y=side*angle
 for y in (-half_y,half_y):
  if not glass:
   mesh=bpy.data.meshes.new(name+" gable")
   mesh.from_pydata([(-half_x,y,eave),(half_x,y,eave),(0,y,peak)],[],[(0,1,2)]);mesh.update()
   ob=bpy.data.objects.new(name+" gable",mesh);zone(z).objects.link(ob);ob.data.materials.append(MAT[mat]);ob["zone"]=z
  for side in (-1,1):beam("Gable rafter",(0,y,peak),(side*half_x,y,eave),.09,"slate" if glass else "timber",z)
def deskchair(x,y,z,wood="wood",facing=1,chair=True):
 box("Desk worktop",(x,y,.76),(1.08,.60,.065),wood,z,.025,True)
 for dx in (-.45,.45):
  for dy in (-.23,.23):box("Desk leg",(x+dx,y+dy,.36),(.047,.047,.72),"slate",z,.006)
 if chair:
  cy=y+.58*facing
  box("Chair seat",(x,cy,.43),(.46,.42,.066),wood,z,.028,True)
  box("Chair back",(x,cy+.2*facing,.66),(.46,.06,.43),wood,z,.02)
  for dx in (-.18,.18):
   for dy in (-.15,.15):box("Chair leg",(x+dx,cy+dy,.2),(.038,.038,.40),"slate",z,.004)
def shelf(x,y,z,depth=.36,width=1.1):
 box("Cabinet plinth",(x,y,.12),(width,depth,.12),"wood",z,.01,True)
 for dx in (-width/2,width/2):box("Bookcase side",(x+dx,y,.86),(.045,depth,1.6),"wood",z,.005,True)
 for zz in (.3,.67,1.04,1.4,1.65):box("Bookcase shelf",(x,y,zz),(width,depth,.04),"wood",z,.003)
 for yy in (.3,.67,1.04,1.4):
  for i in range(7):
   xx=x-width*.42+i*width*.118
   box("Book",(xx,y-.01,yy+.13),(.07,depth*.75,.26),["paper","teal","blue","rust"][i%4],z,.002)
def plantpot(x,y,z):
 cyl("Ceramic planter",(x,y,.15),.15,.30,"earth",z,18)
 for angle in np.linspace(0,math.tau,6,endpoint=False):
  bpy.ops.mesh.primitive_uv_sphere_add(segments=12,ring_count=8,location=(x+.13*math.cos(angle),y+.13*math.sin(angle),.47))
  o=bpy.context.object;o.name="Potted leaf";o.scale=(.10,.045,.20);o.rotation_euler=(.9*math.sin(angle),.9*math.cos(angle),angle);o.data.materials.append(MAT["green"]);move(o,z)
def light_fixture(x,y,z,height=3.01):
 box("White fixture frame",(x,y,height+.025),(1.03,.48,.05),"slate",z,.01)
 box("Ceiling light diffuser",(x,y,height),(1.0,.45,.045),"light",z)
def finalize(parent_id,footprint,entry,rooms,bounds,cameras,floors=[0],locked=[]):
 from collections import deque
 step=.25;rad=.24
 xlo,xhi,ylo,yhi=bounds
 def blocked(x,y):
  if not (xlo<x<xhi and ylo<y<yhi):return True
  for c in COLL:
   px,py,pz=c["center"];sx,sy,sz=c["size"]
   if pz+sz/2<.27 or pz-sz/2>1.65:continue
   if abs(x-px)<sx/2+rad and abs(y-py)<sy/2+rad:return True
  return False
 def grid(p):return (round(p[0]/step),round(p[1]/step))
 start=grid(entry);q=deque([start]);seen={start};assert not blocked(*entry[:2]),"entry obstructed"
 while q:
  a=q.popleft()
  for u,v in ((1,0),(-1,0),(0,1),(0,-1)):
   b=(a[0]+u,a[1]+v)
   if b not in seen and not blocked(b[0]*step,b[1]*step):seen.add(b);q.append(b)
 reachable={k:grid(v) in seen for k,v in rooms.items()}
 assert all(reachable.values()),reachable
 meta={"parent_visual_id":parent_id,"first_person_variant_id":ID,"state":"functional art pilot, not game integrated","existing_nominal_footprint_m":footprint,"entry_m":entry,"accessible_floors":floors,"locked_upper_envelopes":locked,"rooms":rooms,"portals":PORTALS,"collision_aabbs":COLL,"ground_grid_reachable":reachable,"reachable_grid_cells":len(seen),"walkable_bounds_xy":bounds,"camera_presets":cameras,"units":"Blender Z-up meters; GLB exported Y-up"}
 (OUT/"facility_metadata.json").write_text(json.dumps(meta,indent=2)+"\n")
 bpy.ops.file.pack_all();bpy.context.preferences.filepaths.save_version=0
 bpy.ops.wm.save_as_mainfile(filepath=str(OUT/(ID+".blend")),compress=True)
 print("FACILITY_MASTER",json.dumps({"id":ID,"rooms":len(rooms),"reachable":all(reachable.values()),"portals":len(PORTALS),"colliders":len(COLL),"objects":len(bpy.context.scene.objects)}),flush=True)
