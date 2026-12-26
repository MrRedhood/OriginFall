"""Render exact GLB meshes in Blender after round-trip import, external art only."""
import bpy,sys
from pathlib import Path
from mathutils import Vector
p=Path(sys.argv[sys.argv.index('--')+1]).resolve();out=p/'preview'
for tier in ('mobile','HQ'):
 bpy.ops.wm.read_factory_settings(use_empty=True)
 bpy.ops.import_scene.gltf(filepath=str(p/f'Rabbit_{tier}.glb'))
 sc=bpy.context.scene
 for o in bpy.data.objects:
  if o.type=='ARMATURE':
   if o.animation_data:
    o.animation_data.action=None
    for tr in o.animation_data.nla_tracks:tr.mute=True
   for b in o.pose.bones:b.matrix_basis.identity()
 meshes=[o for o in bpy.data.objects if o.type=='MESH' and o.name.startswith('FAU-000031_')]
 world=bpy.data.worlds.new('Neutral');sc.world=world;world.use_nodes=True;world.node_tree.nodes['Background'].inputs[0].default_value=(.48,.57,.67,1);world.node_tree.nodes['Background'].inputs[1].default_value=.7
 def aim(o,p):o.rotation_euler=(Vector(p)-o.location).to_track_quat('-Z','Y').to_euler()
 for loc,energy,size in [((1.3,-1.7,2.4),185,1.3),((-1.2,.4,1.6),76,1.0)]:
  bpy.ops.object.light_add(type='AREA',location=loc);o=bpy.context.object;o.data.energy=energy;o.data.shape='DISK';o.data.size=size;aim(o,(0,-.03,.155))
 bpy.ops.object.camera_add(location=(6,-7,3.7));cam=bpy.context.object;sc.camera=cam;cam.data.type='ORTHO';cam.data.ortho_scale=.76;aim(cam,(0,-.03,.155))
 sc.render.engine='CYCLES';sc.cycles.samples=12;sc.cycles.use_denoising=False;sc.render.resolution_x=640;sc.render.resolution_y=534;sc.render.resolution_percentage=100;sc.render.film_transparent=True;sc.view_settings.view_transform='AgX'
 for mesh in meshes:
  for m in meshes:m.hide_render=m!=mesh
  sc.render.filepath=str(out/f'{mesh.name}_roundtrip.png');bpy.ops.render.render(write_still=True)
print('RABBIT_EXPORT_RENDER_OK')
