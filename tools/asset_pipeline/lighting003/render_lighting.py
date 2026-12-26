import bpy,sys,json
from pathlib import Path
from mathutils import Vector
p=Path(sys.argv[sys.argv.index('--')+1]).resolve();bpy.ops.import_scene.gltf(filepath=str(p/'Lighting_Industrial_003.glb'));scene=bpy.context.scene
for o in bpy.data.objects:
 if o.type=='MESH':o.hide_render=True
world=scene.world;world.use_nodes=True;world.node_tree.nodes['Background'].inputs[0].default_value=(.54,.65,.76,1)
def aim(o,p):o.rotation_euler=(Vector(p)-o.location).to_track_quat('-Z','Y').to_euler()
bpy.ops.object.light_add(type='SUN');sun=bpy.context.object;sun.rotation_euler=(.45,-.5,-.65)
bpy.ops.object.camera_add();cam=bpy.context.object;scene.camera=cam;cam.data.type='ORTHO';scene.render.engine='CYCLES';scene.cycles.samples=12;scene.cycles.use_denoising=False;scene.render.resolution_percentage=100;scene.render.image_settings.file_format='PNG';scene.render.film_transparent=True;scene.view_settings.view_transform='AgX'
# No bounce or night ambient. Emission must remain visible in imported materials without illuminating terrain.
scene.cycles.diffuse_bounces=0;scene.cycles.glossy_bounces=0
for r in json.loads((p/'manifest.json').read_text())['records']:
 aid=r['id'];master=bpy.data.objects[aid+'_MASTER'];span=max(master.dimensions);pt=Vector((0,0,master.dimensions.z*.47));cam.location=pt+Vector((span*.8,-span,span*.68));aim(cam,pt);cam.data.ortho_scale=max(.12,span*1.4)
 for label in r['nodes']:
  if label=='MASTER':continue
  o=bpy.data.objects[aid+'_'+label+'.001'];o.hide_set(False);o.hide_render=False
  for mode in ('night','day'):
   if mode=='night' and label=='R1_off':continue
   if mode=='day' and label.startswith('R2_'):continue
   world.node_tree.nodes['Background'].inputs[1].default_value=.8 if mode=='day' else 0;sun.data.energy=2.5 if mode=='day' else 0
   scene.render.resolution_x=280;scene.render.resolution_y=280;scene.render.filepath=str(p/f'{aid}_{label}_{mode}.png');bpy.ops.render.render(write_still=True)
  o.hide_render=True
print('LIGHTING_RENDER_OK')
