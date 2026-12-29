import bpy,math
from mathutils import Vector
from pathlib import Path
root=Path(__file__).resolve().parent/"hospital_pilot"
scene=bpy.context.scene
scene.render.engine="CYCLES";scene.cycles.samples=28;scene.cycles.use_denoising=True
scene.view_settings.view_transform="AgX";scene.render.image_settings.file_format="PNG";scene.render.resolution_percentage=100
scene.world.use_nodes=True;bg=scene.world.node_tree.nodes["Background"];bg.inputs[0].default_value=(.44,.52,.61,1);bg.inputs[1].default_value=.38
def aim(obj,point):obj.rotation_euler=(Vector(point)-obj.location).to_track_quat('-Z','Y').to_euler()
def area(name,loc,target,power,size,color=(1,.95,.85)):
 bpy.ops.object.light_add(type='AREA',location=loc);o=bpy.context.object;o.name=name;o.data.energy=power;o.data.size=size;o.data.color=color;aim(o,target);return o
bpy.ops.mesh.primitive_plane_add(size=200,location=(0,0,-.025));ground=bpy.context.object
m=bpy.data.materials.new("Exterior preview ground");m.use_nodes=True;m.node_tree.nodes.get("Principled BSDF").inputs["Base Color"].default_value=(.16,.22,.17,1);m.node_tree.nodes.get("Principled BSDF").inputs["Roughness"].default_value=.92;ground.data.materials.append(m)
bpy.ops.object.light_add(type="SUN",location=(10,-18,30));sun=bpy.context.object;sun.data.energy=2.5;sun.data.angle=.14;aim(sun,(0,0,0))
area("Soft exterior key",(0,-17,15),(0,0,4),1800,10)
# Actual fixture lights only for the offline presentation; future runtime baked lighting.
for yy in (-5,-2.5,0,2.5,5):area("Corridor fixture",(0,yy,2.94),(0,yy,0),120,.65,(.83,.91,1))
for x in (-5,5):
 for y in (-4.4,.3,4.5):area("Room fixture",(x,y,2.94),(x,y,0),180,1.1,(.92,.96,1))
bpy.ops.object.camera_add(location=(24,-28,19));cam=bpy.context.object;scene.camera=cam
scene.render.resolution_x=1024;scene.render.resolution_y=768
cam.data.lens=45;aim(cam,(0,0,3.5))
scene.render.filepath=str(root/"Hospital_Exterior.png");bpy.ops.render.render(write_still=True)
# First-person camera at plausible eye height. Actual rendered rooms, not painted concept art.
cam.location=(0,-6.08,1.65);cam.data.lens=24;aim(cam,(0,6.5,1.62))
scene.render.filepath=str(root/"Hospital_Corridor_FirstPerson.png");bpy.ops.render.render(write_still=True)
cam.location=(-2.1,-4.5,1.65);cam.data.lens=24;aim(cam,(-7.3,-3.8,1.28))
scene.render.filepath=str(root/"Hospital_Reception_FirstPerson.png");bpy.ops.render.render(write_still=True)
# Cutaway preview of actually modeled ground rooms.
for o in bpy.data.objects:
 if o.get("zone")=="UpperEnvelope" or "ceiling" in o.name.lower() or "fixture" in o.name.lower():o.hide_render=True
cam.location=(0,0,26);cam.data.type="ORTHO";cam.data.ortho_scale=23;aim(cam,(0,0,0))
scene.render.filepath=str(root/"Hospital_Ground_Cutaway.png");bpy.ops.render.render(write_still=True)
print("HOSPITAL_PILOT_RENDERS 4",flush=True)
