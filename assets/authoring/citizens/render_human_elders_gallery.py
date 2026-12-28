import bpy,sys
from mathutils import Vector
from pathlib import Path
args=sys.argv[sys.argv.index('--')+1:]
scene=bpy.context.scene
scene.render.engine='CYCLES';scene.cycles.samples=16;scene.cycles.use_denoising=False
scene.render.resolution_x=1200;scene.render.resolution_y=800;scene.render.resolution_percentage=100
scene.world.color=(.11,.11,.11)
scene.view_settings.exposure=-.45
# gallery arrangement spreads second row; both rows visible from elevated front
for rig in [x for x in scene.objects if x.type=='ARMATURE']:
    rig.location.y*=1.35
# solid floor
bpy.ops.mesh.primitive_plane_add(size=200,location=(2,1,-.006));ground=bpy.context.object
mat=bpy.data.materials.new('QA studio');mat.diffuse_color=(.14,.16,.19,1);ground.data.materials.append(mat)
center=Vector((1.875,0,.87))
bpy.ops.object.camera_add(location=(1.875,-7.2,3.6));cam=bpy.context.object;cam.rotation_euler=(center-cam.location).to_track_quat('-Z','Y').to_euler();cam.data.type='ORTHO';cam.data.ortho_scale=5.5;scene.camera=cam
for name,loc,energy,size in [('key',(-3,-4,7),1500,6),('fill',(7,-1,5),950,5),('rim',(2,7,6),1300,4)]:
    bpy.ops.object.light_add(type='AREA',location=loc);x=bpy.context.object;x.name=name;x.data.energy=energy;x.data.shape='DISK';x.data.size=size;x.rotation_euler=(center-x.location).to_track_quat('-Z','Y').to_euler()
scene.render.image_settings.file_format='PNG';scene.render.filepath=args[0];bpy.ops.render.render(write_still=True)

