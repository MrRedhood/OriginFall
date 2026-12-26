import bpy,sys
from pathlib import Path
from mathutils import Vector
args=sys.argv[sys.argv.index('--')+1:];p=Path(args[0]).resolve();wanted=set(map(int,args[1:])) if len(args)>1 else set((42,43,44,45,46,49,50,52,53,54));bpy.ops.import_scene.gltf(filepath=str(p/'Vehicles_Civilian_Transition_005.glb'));scene=bpy.context.scene
for o in bpy.data.objects:
 if o.type=='MESH':o.hide_render=True
world=scene.world;world.use_nodes=True;world.node_tree.nodes['Background'].inputs[0].default_value=(.54,.65,.76,1);world.node_tree.nodes['Background'].inputs[1].default_value=.9
def aim(o,p):o.rotation_euler=(Vector(p)-o.location).to_track_quat('-Z','Y').to_euler()
bpy.ops.object.light_add(type='SUN');sun=bpy.context.object;sun.data.energy=2.4;sun.rotation_euler=(.45,-.5,-.65)
bpy.ops.object.camera_add();cam=bpy.context.object;scene.camera=cam;cam.data.type='ORTHO';scene.render.engine='CYCLES';scene.cycles.samples=16;scene.cycles.use_denoising=False;scene.render.resolution_percentage=100;scene.render.image_settings.file_format='PNG';scene.render.film_transparent=True;scene.view_settings.view_transform='AgX'
for i in sorted(wanted):
 aid=f'VEH-{i:06}';master=bpy.data.objects[aid+'_MASTER'];base=master.location;span=max(master.dimensions)
 for lod in ('R0','R1','used','damaged','maintenance'):
  o=bpy.data.objects[aid+'_'+lod+'.001'];o.location=base;o.hide_set(False);o.hide_render=False
  active_span=max(span,max(o.dimensions));center=sum((Vector(v) for v in o.bound_box),Vector())/8
  pt=base+center;cam.location=pt+Vector((active_span*.8,-active_span,active_span*.85));aim(cam,pt);cam.data.ortho_scale=max(.15,active_span*1.48)
  scene.render.resolution_x=420 if lod=='R0' else 320;scene.render.resolution_y=scene.render.resolution_x;scene.render.filepath=str(p/f'{aid}_{lod}_exported.png');bpy.ops.render.render(write_still=True)
  if lod=='R0':
   scene.render.resolution_x=128;scene.render.resolution_y=128;scene.render.filepath=str(p/f'{aid}_icon.png');bpy.ops.render.render(write_still=True)
   cam.location=pt+Vector((active_span*.95 if i in (42,43,44,45,49,50,52) else .01,-active_span*2,.75*active_span));aim(cam,pt);cam.data.ortho_scale=active_span*1.25;scene.render.filepath=str(p/f'{aid}_map.png');bpy.ops.render.render(write_still=True)
  o.hide_render=True;o.location=(0,0,0)
# Additional opposite side for loading hardware, cold-unit grille, appliances.
for i in sorted(wanted):
 aid=f'VEH-{i:06}';master=bpy.data.objects[aid+'_MASTER'];base=master.location;span=max(master.dimensions)
 o=bpy.data.objects[aid+'_R0.001'];o.location=base;o.hide_set(False);o.hide_render=False
 pt=base+sum((Vector(v) for v in o.bound_box),Vector())/8;cam.location=pt+Vector((-span*.85,span,span*.86));aim(cam,pt);cam.data.ortho_scale=max(.15,span*1.48)
 scene.render.resolution_x=360;scene.render.resolution_y=360;scene.render.filepath=str(p/f'{aid}_R0_reverse_exported.png');bpy.ops.render.render(write_still=True)
 o.hide_render=True;o.location=(0,0,0)
print('VEHICLE_EXPORTED_RENDER_OK')
