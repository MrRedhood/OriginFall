"""Render the actual packed scan master for inspection."""
import bpy,math,sys
from pathlib import Path
from mathutils import Vector
root=Path(__file__).resolve().parent; scene=bpy.context.scene
objs=[o for o in scene.objects if o.type=="MESH"]
verts=[o.matrix_world@v.co for o in objs for v in o.data.vertices]
lo=Vector(tuple(min(v[i] for v in verts) for i in range(3)));hi=Vector(tuple(max(v[i] for v in verts) for i in range(3)))
center=(lo+hi)/2;s=max(hi-lo)
bpy.ops.mesh.primitive_plane_add(size=s*200,location=(0,0,-.001*s))
plane=bpy.context.object;m=bpy.data.materials.new("Preview neutral studio");m.use_nodes=True;m.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value=(.16,.18,.2,1);m.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value=.92;plane.data.materials.append(m)
def aim(o,target):o.rotation_euler=(target-o.location).to_track_quat("-Z","Y").to_euler()
bpy.ops.object.camera_add(location=center+Vector((1.5,-2.6,1.65))*s)
camera=bpy.context.object;aim(camera,center);camera.data.type="ORTHO";camera.data.ortho_scale=1.60*s;scene.camera=camera
for name,offset,power,size in [("Key",(1.6,-1.8,3),550,2),("Fill",(-2,-1,2),220,2),("Rim",(1,2,2),360,1.7)]:
 bpy.ops.object.light_add(type="AREA",location=center+Vector(offset)*s);o=bpy.context.object;o.name=name;o.data.energy=power*s*s;o.data.shape="DISK";o.data.size=size*s;aim(o,center)
scene.world=scene.world or bpy.data.worlds.new("Studio");scene.world.use_nodes=True;scene.world.node_tree.nodes["Background"].inputs["Color"].default_value=(.55,.60,.70,1);scene.world.node_tree.nodes["Background"].inputs["Strength"].default_value=.3;scene.render.engine="CYCLES";scene.cycles.samples=32;scene.cycles.use_denoising=False
scene.render.resolution_x=650;scene.render.resolution_y=650;scene.render.resolution_percentage=100
scene.render.image_settings.file_format="PNG";scene.render.filepath=str(root/"candidates"/(Path(bpy.data.filepath).stem+".png"))
bpy.ops.render.render(write_still=True)
