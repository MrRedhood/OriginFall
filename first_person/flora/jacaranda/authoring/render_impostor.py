"""Bake actual R0 model from three horizontal directions for distant-only impostors."""
import bpy,math,sys
from pathlib import Path
from mathutils import Vector
root=Path(__file__).resolve().parent
bpy.ops.object.select_all(action="SELECT");bpy.ops.object.delete(use_global=False)
bpy.ops.import_scene.gltf(filepath=str(root/'candidates/PLT-000201_FP_FLOWERING_R0.glb'))
scene=bpy.context.scene
def aim(o,target):o.rotation_euler=(Vector(target)-o.location).to_track_quat('-Z','Y').to_euler()
for xyz,power,size in [((16,-18,30),125000,20),((-20,-10,20),50000,20),((10,20,20),70000,17)]:
 bpy.ops.object.light_add(type='AREA',location=xyz);l=bpy.context.object;l.data.energy=power;l.data.size=size;aim(l,(0,0,10))
scene.world.use_nodes=True;scene.world.node_tree.nodes['Background'].inputs['Color'].default_value=(.55,.60,.70,1);scene.world.node_tree.nodes['Background'].inputs['Strength'].default_value=.3
scene.render.engine='CYCLES';scene.cycles.samples=24;scene.cycles.use_denoising=True;scene.render.film_transparent=True
scene.view_settings.exposure=-.35
scene.render.resolution_x=512;scene.render.resolution_y=400;scene.render.resolution_percentage=100;scene.render.image_settings.file_format='PNG';scene.render.image_settings.color_mode='RGBA'
bpy.ops.object.camera_add();cam=bpy.context.object;cam.data.type='ORTHO';cam.data.ortho_scale=26.4;scene.camera=cam
for i in range(3):
 angle=math.pi*i/3;cam.location=Vector((math.sin(angle)*45,-math.cos(angle)*45,10.3125));aim(cam,(0,0,10.3125))
 scene.render.filepath=str(root/'candidates'/('impostor_view%d.png'%i));bpy.ops.render.render(write_still=True)
