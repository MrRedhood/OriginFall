import bpy,math,sys
from pathlib import Path
from mathutils import Vector
root=Path(__file__).resolve().parent
scene=bpy.context.scene
scene.render.engine="CYCLES";scene.cycles.samples=32;scene.cycles.use_denoising=False;scene.cycles.device="CPU"
scene.render.image_settings.file_format="PNG"
scene.render.resolution_percentage=100;scene.render.film_transparent=False
scene.world.color=(.10,.11,.14)
scene.world.use_nodes=True;scene.world.node_tree.nodes.get("Background").inputs[0].default_value=(.13,.17,.21,1);scene.world.node_tree.nodes.get("Background").inputs[1].default_value=.45
scene.view_settings.view_transform="AgX"
def aim(obj,target):obj.rotation_euler=(Vector(target)-obj.location).to_track_quat('-Z','Y').to_euler()
def area(label,loc,power,size,col,target):
 bpy.ops.object.light_add(type='AREA',location=loc);o=bpy.context.object;o.name=label;o.data.energy=power;o.data.shape='DISK';o.data.size=size;o.data.color=col;aim(o,target)
bpy.ops.mesh.primitive_plane_add(size=200,location=(0,0,-.012))
plane=bpy.context.object
m=bpy.data.materials.new("Studio");m.use_nodes=True;m.node_tree.nodes.get("Principled BSDF").inputs["Base Color"].default_value=(.035,.046,.06,1);m.node_tree.nodes.get("Principled BSDF").inputs["Roughness"].default_value=.88;plane.data.materials.append(m)
rig=next(o for o in scene.objects if o.type=='ARMATURE')
bpy.context.view_layer.update()
head=rig.matrix_world@rig.data.bones["head"].head_local
top=rig.matrix_world@rig.data.bones["head"].tail_local
h=top.z+.035
area("Key",(2,-4,h+1.8),260,2.0,(1,.91,.82),(0,0,h*.7))
area("Fill",(-2,-2,h+1),115,2.5,(.76,.86,1),(0,0,h*.7))
area("Rim",(1,1,h+1.8),300,1.8,(.70,.83,1),(0,0,h*.7))
bpy.ops.object.camera_add(location=(0,-5,h*.54));cam=bpy.context.object;scene.camera=cam;cam.data.type='ORTHO'
out=root/"renders";out.mkdir(exist_ok=True)
ident=Path(bpy.data.filepath).stem
for kind in ("full","face"):
 if kind=="full":
  cam.location=(.18,-4,h*.54);aim(cam,(0,0,h*.51));cam.data.ortho_scale=h*1.15
  scene.render.resolution_x=680;scene.render.resolution_y=850
 else:
  face=Vector((0,-.07,(head.z+top.z)/2))
  cam.location=(.07,-3,face.z);aim(cam,face);cam.data.ortho_scale=max(.27,(top.z-head.z)*2.00)
  scene.render.resolution_x=800;scene.render.resolution_y=800
 scene.render.filepath=str(out/(ident+"_"+kind+".png"));bpy.ops.render.render(write_still=True)
