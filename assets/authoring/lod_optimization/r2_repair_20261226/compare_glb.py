import bpy,sys
from pathlib import Path
from mathutils import Vector
args=sys.argv[sys.argv.index('--')+1:]
orig,new,out=map(Path,args[:3]);names=args[3:]
def aim(o,p):o.rotation_euler=(Vector(p)-o.location).to_track_quat('-Z','Y').to_euler()
dims={}
for tag,g in [('before',orig),('after',new)]:
 bpy.ops.wm.read_factory_settings(use_empty=True);s=bpy.context.scene
 bpy.ops.import_scene.gltf(filepath=str(g.resolve()))
 for o in bpy.data.objects:
  if o.type=='MESH':o.hide_render=True
 w=bpy.data.worlds.new('QA sky');w.use_nodes=True;w.node_tree.nodes['Background'].inputs[0].default_value=(.43,.55,.70,1);w.node_tree.nodes['Background'].inputs[1].default_value=.8;s.world=w
 bpy.ops.object.light_add(type='SUN');sun=bpy.context.object;sun.data.energy=1.8;sun.rotation_euler=(.55,-.5,-.4)
 bpy.ops.object.camera_add();cam=bpy.context.object;s.camera=cam;cam.data.type='ORTHO'
 s.render.engine='CYCLES';s.cycles.samples=12;s.cycles.use_denoising=False
 s.render.resolution_x=320;s.render.resolution_y=320;s.render.resolution_percentage=100;s.render.image_settings.file_format='PNG';s.render.film_transparent=True;s.view_settings.view_transform='AgX'
 for n in names:
  o=bpy.data.objects[n];o.hide_render=False;o.hide_set(False)
  if tag=='before':dims[n]=(tuple(o.dimensions),tuple(o.location))
  dd,loc=dims[n];center=Vector((0,0,dd[2]*.4))+Vector(loc)
  for k,angle in enumerate([(12,-16,11),(-12,16,9)]):
   cam.location=center+Vector(angle);aim(cam,center);cam.data.ortho_scale=max(3,max(dd)*1.48);s.render.filepath=str(out.resolve()/f'{n}_{k}_{tag}.png');bpy.ops.render.render(write_still=True)
  o.hide_render=True
