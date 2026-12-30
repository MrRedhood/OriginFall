"""Actual studio renders from the saved Blender assets, not generated concept art."""
import bpy,sys,math
from pathlib import Path
from mathutils import Vector,Quaternion
base=Path(__file__).resolve().parent
out=base.parent/"authoring"/"reference_renders";out.mkdir(exist_ok=True)
scene=bpy.context.scene;rig=next(o for o in scene.objects if o.type=="ARMATURE")
skin=next(o for o in scene.objects if o.name.endswith("_Skin"))
# keep source idle pose; a subtle smile is a preview expression, not a baked identity change
if skin.data.shape_keys:skin.data.shape_keys.key_blocks["Smile"].value=.38
scene.render.engine="CYCLES";scene.cycles.samples=32;scene.cycles.use_denoising=False;scene.cycles.device="CPU"
scene.render.resolution_percentage=100;scene.render.film_transparent=False
scene.world.use_nodes=True;scene.world.node_tree.nodes.get("Background").inputs[0].default_value=(.23,.20,.18,1);scene.world.node_tree.nodes.get("Background").inputs[1].default_value=.42
scene.view_settings.view_transform="AgX"
def aim(o,p):o.rotation_euler=(Vector(p)-o.location).to_track_quat("-Z","Y").to_euler()
def light(name,loc,e,size,col,target):
 bpy.ops.object.light_add(type="AREA",location=loc);o=bpy.context.object;o.name=name;o.data.energy=e;o.data.size=size;o.data.color=col;aim(o,target)
bpy.ops.mesh.primitive_plane_add(size=200,location=(0,0,-.008));plane=bpy.context.object
m=bpy.data.materials.new("Warm neutral studio");m.use_nodes=True;p=m.node_tree.nodes.get("Principled BSDF");p.inputs["Base Color"].default_value=(.18,.145,.12,1);p.inputs["Roughness"].default_value=.9;plane.data.materials.append(m)
bpy.context.view_layer.update();head=rig.matrix_world@rig.data.bones["head"].head_local;top=rig.matrix_world@rig.data.bones["head"].tail_local;h=top.z+.075
light("Key",(2.0,-3.2,h+1.4),260,2,(1,.91,.84),(0,0,h*.68))
light("Fill",(-2.6,-2.2,h+.6),180,2.5,(.86,.92,1),(0,0,h*.65))
light("Hair rim",(-1,1.3,h+.9),170,1.8,(1,.83,.68),(0,0,h*.8))
bpy.ops.object.camera_add();cam=bpy.context.object;scene.camera=cam;cam.data.type="ORTHO"
id=Path(bpy.data.filepath).stem
for typ in ["full","face"]:
 if typ=="full":
  cam.location=(.23,-4,h*.55);aim(cam,(0,0,h*.50));cam.data.ortho_scale=h*1.09;scene.render.resolution_x=600;scene.render.resolution_y=900
 else:
  target=(0,-.045,(head.z+top.z)/2+.006);cam.location=(.12,-3,target[2]);aim(cam,target);cam.data.ortho_scale=max(.28,(top.z-head.z)*2.05);scene.render.resolution_x=650;scene.render.resolution_y=650
 scene.render.filepath=str(out/(id+"_"+typ+".png"));bpy.ops.render.render(write_still=True)
