"""Actual Blender renders of exact separate R0/R1/R2 stock meshes."""
import bpy,json,sys
from pathlib import Path
from mathutils import Vector
sys.path.insert(0,str(Path(__file__).resolve().parent));from botanical_seed_specs import OUT,QA,SPECS
manifest=json.loads((OUT/'docs/assets/botanical_seed_stocks_manifest.json').read_text())
output=QA/'renders';output.mkdir(parents=True,exist_ok=True)
def aim(o,t):o.rotation_euler=(Vector(t)-o.location).to_track_quat('-Z','Y').to_euler()
def bounds(o):
 q=[o.matrix_world@Vector(x) for x in o.bound_box]
 return Vector(tuple(min(x[i] for x in q) for i in range(3))),Vector(tuple(max(x[i] for x in q) for i in range(3)))
for r in manifest['records']:
 aid=r['id'];lohi=None
 for label,tier in [('R0','R0'),('R1','R1'),('R2','R2'),('top','R0')]:
  bpy.ops.wm.read_factory_settings(use_empty=True)
  bpy.ops.import_scene.gltf(filepath=str(OUT/r['pack']))
  mesh=bpy.data.objects[r['lods'][tier]['mesh']]
  for obj in list(bpy.context.scene.objects):
   if obj.type=='MESH' and obj!=mesh:bpy.data.objects.remove(obj,do_unlink=True)
  bpy.context.view_layer.update()
  if lohi is None:lohi=bounds(mesh)
  lo,hi=lohi;scale=max(hi-lo);target=(lo+hi)*.5
  sc=bpy.context.scene;sc.world=bpy.data.worlds.new('Neutral QA light');sc.world.use_nodes=True;sc.world.node_tree.nodes['Background'].inputs['Color'].default_value=(.28,.29,.31,1);sc.world.node_tree.nodes['Background'].inputs['Strength'].default_value=.7
  sc.render.engine='CYCLES';sc.cycles.samples=22;sc.cycles.use_denoising=False
  sc.render.image_settings.file_format='PNG';sc.render.image_settings.color_mode='RGBA';sc.render.image_settings.compression=20;sc.render.film_transparent=True;sc.render.resolution_x=sc.render.resolution_y=540;sc.render.resolution_percentage=100
  sc.view_settings.view_transform='AgX';sc.view_settings.look='AgX - Medium High Contrast';sc.view_settings.exposure=.15
  for xyz,e,col,size in [((-.65,-1.3,2.5),80,(1,.95,.86),1.35),((1.5,-.5,1.7),45,(.87,.94,1),1.4),((.35,1.6,2.1),52,(1,.98,.94),1.1)]:
   bpy.ops.object.light_add(type='AREA');o=bpy.context.object;o.location=target+Vector(xyz)*scale;aim(o,target);o.data.energy=e*scale*scale;o.data.size=size*scale;o.data.color=col
  bpy.ops.object.camera_add();cam=bpy.context.object;cam.data.type='ORTHO';sc.camera=cam
  cam.location=target+Vector((.03,-.06,3.3) if label=='top' else (1.65,-2.15,2.15))*scale
  aim(cam,target);cam.data.ortho_scale=1.40*scale
  sc.render.filepath=str(output/f'{aid}_{label}.png');bpy.ops.render.render(write_still=True);print('BOTANICAL_SEED_RENDER',aid,label,flush=True)
