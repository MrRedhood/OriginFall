"""Round-trip render actual exported GLB in the original source scene."""
import bpy,sys,json
from pathlib import Path
from mathutils import Vector
p=Path(sys.argv[sys.argv.index('--')+1]).resolve();g=next(p.glob('LOD_Optimization_*.glb'))
r=json.loads((p/'draft_manifest.json').read_text());scene=bpy.context.scene
for o in bpy.data.objects:
 if o.type=='MESH':o.hide_render=True
bpy.ops.import_scene.gltf(filepath=str(g))
for x in r:
 o=bpy.data.objects[x['optimized']];o.hide_render=True
world=scene.world;world.use_nodes=True;world.node_tree.nodes['Background'].inputs[0].default_value=(.43,.55,.70,1);world.node_tree.nodes['Background'].inputs[1].default_value=.8
def aim(o,p):o.rotation_euler=(Vector(p)-o.location).to_track_quat('-Z','Y').to_euler()
bpy.ops.object.light_add(type='SUN');sun=bpy.context.object;sun.data.energy=1.8;sun.rotation_euler=(.55,-.5,-.4)
bpy.ops.object.camera_add();cam=bpy.context.object;scene.camera=cam;cam.data.type='ORTHO'
scene.render.engine='CYCLES';scene.cycles.samples=10;scene.cycles.use_denoising=False;scene.render.resolution_x=320;scene.render.resolution_y=320;scene.render.resolution_percentage=100;scene.render.image_settings.file_format='PNG';scene.render.film_transparent=True;scene.view_settings.view_transform='AgX'
for x in r:
 src=bpy.data.objects[x['source']];o=bpy.data.objects[x['optimized']]
 o.hide_render=False;o.hide_set(False)
 for k,angle in enumerate([(12,-16,11),(-12,16,9)]):
  center=Vector((0,0,src.dimensions.z*.4));cam.location=center+Vector(angle);aim(cam,center);cam.data.ortho_scale=max(3,max(src.dimensions)*1.48)
  scene.render.filepath=str(p/f'{src.name}_{k}_exported.png');bpy.ops.render.render(write_still=True)
 o.hide_render=True
print('EXPORTED_RENDER_OK')
