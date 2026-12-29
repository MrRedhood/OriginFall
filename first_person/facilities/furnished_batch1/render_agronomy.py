import bpy,math,json
from mathutils import Vector
from pathlib import Path
root=Path(bpy.data.filepath).parent
meta=json.loads((root/"facility_metadata.json").read_text())
scene=bpy.context.scene
scene.render.engine="CYCLES";scene.cycles.samples=24;scene.cycles.use_denoising=True
scene.view_settings.view_transform="AgX";scene.render.image_settings.file_format="PNG";scene.render.resolution_percentage=100
scene.world.use_nodes=True;bg=scene.world.node_tree.nodes["Background"];bg.inputs[0].default_value=(.44,.51,.61,1);bg.inputs[1].default_value=.45
def aim(obj,point):obj.rotation_euler=(Vector(point)-obj.location).to_track_quat('-Z','Y').to_euler()
def area(name,loc,target,power,size,color=(1,.95,.85)):
 bpy.ops.object.light_add(type='AREA',location=loc);o=bpy.context.object;o.name=name;o.data.energy=power;o.data.size=size;o.data.color=color;aim(o,target)
bpy.ops.mesh.primitive_plane_add(size=200,location=(0,0,-.025));ground=bpy.context.object
m=bpy.data.materials.new("Exterior preview ground");m.use_nodes=True;m.node_tree.nodes.get("Principled BSDF").inputs["Base Color"].default_value=(.14,.20,.14,1);m.node_tree.nodes.get("Principled BSDF").inputs["Roughness"].default_value=.92;ground.data.materials.append(m)
bpy.ops.object.light_add(type="SUN",location=(10,-18,30));sun=bpy.context.object;sun.data.energy=2.2;sun.data.angle=.14;aim(sun,(0,0,0))
area("Soft exterior fill",(0,-14,15),(0,0,2.5),1200,8)
for name,pt in meta["rooms"].items():
 side=-1 if pt[0]<0 else 1
 for offset,yoff in ((1.8,-1.8),(5.5,1.8),(9.0,0)):
  x=pt[0]+side*offset;y=pt[1]+yoff
  area("Interior preview fill "+name,(x,y,2.95),(x,y,0),390,2.7,(.93,.97,1))
for y in (-2.0,0,2.0):area("Corridor preview light",(0,y,2.91),(0,y,0),50,.6,(.86,.94,1))
bpy.ops.object.camera_add();cam=bpy.context.object;scene.camera=cam
scene.render.resolution_x=960;scene.render.resolution_y=720
for c in meta["camera_presets"]:
 cam.location=c["position"];aim(cam,c["target"]);cam.data.type="PERSP";cam.data.lens=38 if c["name"]=="Exterior" else 24
 if c.get("cutaway"):
  for o in bpy.data.objects:
   if o.get("zone") in ("Roof","UpperEnvelope") or "fixture" in o.name.lower() or "ceiling light" in o.name.lower() or "ceiling air vent" in o.name.lower():o.hide_render=True
  cam.data.type="ORTHO";cam.data.ortho_scale=max(meta["existing_nominal_footprint_m"])*1.16
 scene.render.filepath=str(root/(c["name"]+".png"));bpy.ops.render.render(write_still=True)
print("FACILITY_RENDERS",meta["first_person_variant_id"],len(meta["camera_presets"]),flush=True)
