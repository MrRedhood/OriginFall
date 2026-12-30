"""Render actual authored wolf master or runtime asset; never claim render as a game benchmark."""
import bpy,sys
from pathlib import Path
from mathutils import Vector
scene=bpy.context.scene
name=Path(bpy.data.filepath).stem
if "--" in sys.argv:
 p=Path(sys.argv[sys.argv.index("--")+1]);name=p.stem
 bpy.ops.object.select_all(action="SELECT");bpy.ops.object.delete(use_global=False);bpy.ops.import_scene.gltf(filepath=str(p))
body=next(o for o in scene.objects if o.type=="MESH" and "FAU-000019_FP" in o.name)
for r in scene.objects:
 if r.type=="ARMATURE":r.data.pose_position="REST"
 if r.type=="MESH" and r!=body and "FUR" not in r.name and "RUFF" not in r.name:r.hide_render=True
body.hide_render=False;body.hide_set(False);body.hide_viewport=False
bpy.context.view_layer.update()
v=[body.matrix_world@x.co for x in body.data.vertices];lo=Vector(tuple(min(q[i] for q in v) for i in range(3)));hi=Vector(tuple(max(q[i] for q in v) for i in range(3)));c=(lo+hi)/2;s=max(hi-lo)
bpy.ops.mesh.primitive_plane_add(size=s*100,location=(0,0,lo.z-.005));p=bpy.context.object;m=bpy.data.materials.new("Neutral warm studio");m.use_nodes=True;m.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value=(.16,.18,.17,1);m.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value=.9;p.data.materials.append(m)
def aim(o,target):o.rotation_euler=(target-o.location).to_track_quat("-Z","Y").to_euler()
bpy.ops.object.camera_add();camera=bpy.context.object;camera.data.type="ORTHO";scene.camera=camera
for offset,power,size in [((1.6,-1.8,3),260,2.1),((-2,-1,2),100,2.3),((1,2,2),170,1.65)]:
 bpy.ops.object.light_add(type="AREA",location=c+Vector(offset)*s);l=bpy.context.object;l.data.energy=power*s*s;l.data.size=size*s;aim(l,c)
scene.world=scene.world or bpy.data.worlds.new("Studio");scene.world.use_nodes=True;bg=scene.world.node_tree.nodes["Background"];bg.inputs["Color"].default_value=(.64,.70,.81,1);bg.inputs["Strength"].default_value=.25
scene.render.engine="CYCLES";scene.cycles.samples=32;scene.cycles.use_denoising=False;scene.view_settings.view_transform="AgX";scene.view_settings.exposure=-.25
scene.render.resolution_x=900;scene.render.resolution_y=700;scene.render.resolution_percentage=100;scene.render.image_settings.file_format="PNG"
out=Path(__file__).resolve().parent/"previews";out.mkdir(exist_ok=True)
for label,target,direction,scale in [("Full",c,Vector((2.5,-2.8,.85)),1.34*s),("Face",Vector((0,-1.79,1.30)),Vector((2.4,-3.2,.6)),2.35)]:
 camera.location=target+direction*s;camera.data.ortho_scale=scale;aim(camera,target);scene.render.filepath=str(out/(name+"_"+label+".png"));bpy.ops.render.render(write_still=True)
