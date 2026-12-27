"""Exact imported GLB review with common camera for juvenile world-scale anatomy."""
import bpy,sys
from pathlib import Path
from mathutils import Vector
d=Path(sys.argv[sys.argv.index('--')+1]);old=Path(sys.argv[sys.argv.index('--')+2]);out=d/'preview'
for label,path in [('original',old),('revised',d)]:
 for tier in ('mobile','HQ'):
  bpy.ops.wm.read_factory_settings(use_empty=True)
  bpy.ops.import_scene.gltf(filepath=str(path/f'JuvenileBoar_{tier}.glb'))
  sc=bpy.context.scene
  for o in bpy.data.objects:
   if o.type=='ARMATURE':
    if o.animation_data:
     o.animation_data.action=None
     for tr in o.animation_data.nla_tracks:tr.mute=True
    for b in o.pose.bones:b.matrix_basis.identity()
  meshes=[o for o in bpy.data.objects if o.type=='MESH' and o.name.startswith('PAN-000054_')]
  world=bpy.data.worlds.new('Neutral');sc.world=world;world.use_nodes=True
  world.node_tree.nodes['Background'].inputs[0].default_value=(.48,.57,.67,1);world.node_tree.nodes['Background'].inputs[1].default_value=.7
  def aim(o,p):o.rotation_euler=(Vector(p)-o.location).to_track_quat('-Z','Y').to_euler()
  target=(0,0,.235)
  for loc,energy,size in [((2,-3,3),400,2.4),((-2,1,2),200,1.6)]:
   bpy.ops.object.light_add(type='AREA',location=loc);o=bpy.context.object;o.data.energy=energy;o.data.shape='DISK';o.data.size=size;aim(o,target)
  bpy.ops.object.camera_add(location=(2.2,-2.7,1.35));cam=bpy.context.object;sc.camera=cam;cam.data.type='ORTHO';cam.data.ortho_scale=1.02;aim(cam,target)
  sc.render.engine='CYCLES';sc.cycles.samples=32;sc.cycles.use_denoising=False;sc.render.resolution_x=720;sc.render.resolution_y=540;sc.render.resolution_percentage=100;sc.render.film_transparent=True;sc.view_settings.view_transform='AgX'
  for mesh in meshes:
   for m in meshes:m.hide_render=m!=mesh
   sc.render.filepath=str(out/f'{label}_{mesh.name}.png');bpy.ops.render.render(write_still=True)
print('JUVENILEBOAR_EXACT_ROUNDTRIP_COMPARISON_OK')
