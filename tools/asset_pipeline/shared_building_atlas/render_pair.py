import bpy,sys
from pathlib import Path
from mathutils import Vector
p=Path(sys.argv[sys.argv.index('--')+1]).resolve()
out=Path(sys.argv[sys.argv.index('--')+2]).resolve();out.mkdir(parents=True,exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=str(p))
scene=bpy.context.scene
world=bpy.data.worlds.new('Preview');scene.world=world;world.use_nodes=True
world.node_tree.nodes['Background'].inputs[0].default_value=(.43,.55,.70,1);world.node_tree.nodes['Background'].inputs[1].default_value=.8
objs=[o for o in bpy.data.objects if o.type=='MESH' and o.name.endswith(('_R0','_R1','_R2'))]
assert len(objs)==30,(p,len(objs))
all_mesh=[o for o in bpy.data.objects if o.type=='MESH']
for o in all_mesh:o.hide_render=True
bpy.ops.object.light_add(type='SUN');sun=bpy.context.object;sun.data.energy=2.5;sun.rotation_euler=(.55,-.5,-.4)
bpy.ops.object.camera_add();cam=bpy.context.object;scene.camera=cam;cam.data.type='ORTHO'
scene.render.engine='CYCLES';scene.cycles.samples=4;scene.cycles.use_denoising=False;scene.cycles.seed=12345
scene.render.resolution_x=128;scene.render.resolution_y=128;scene.render.resolution_percentage=100
scene.render.image_settings.file_format='PNG';scene.view_settings.view_transform='AgX'
for obj in sorted(objs,key=lambda o:o.name):
 obj.hide_render=False
 corners=[obj.matrix_world@Vector(v) for v in obj.bound_box]
 mn=Vector(tuple(min(v[i] for v in corners) for i in range(3)));mx=Vector(tuple(max(v[i] for v in corners) for i in range(3)))
 center=(mn+mx)/2;span=max(mx-mn)
 cam.location=center+Vector((1.4,-1.8,1.3))*span
 cam.rotation_euler=(center-cam.location).to_track_quat('-Z','Y').to_euler();cam.data.ortho_scale=span*1.55
 scene.render.filepath=str(out/(obj.name+'.png'));bpy.ops.render.render(write_still=True);obj.hide_render=True
print('SHARED_VISUAL_CHECK',p,len(objs))
