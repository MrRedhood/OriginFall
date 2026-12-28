"""Actual Blender stock renders for icon, material review and mobile LOD comparison."""
import bpy,pathlib,json
from mathutils import Vector
root=pathlib.Path(__file__).resolve().parents[3];m=json.loads((root/'docs/assets/camp_fruit_nut_ration_manifest.json').read_text())
bpy.ops.wm.open_mainfile(filepath=str(root/m['source']));sc=bpy.context.scene;sc.render.engine='CYCLES';sc.cycles.samples=42;sc.cycles.use_denoising=False;sc.render.resolution_x=450;sc.render.resolution_y=450;sc.render.resolution_percentage=100;sc.render.film_transparent=True;sc.render.image_settings.file_format='PNG';sc.render.image_settings.color_mode='RGBA'
sc.world.use_nodes=True;sc.world.node_tree.nodes['Background'].inputs['Color'].default_value=(.32,.35,.40,1);sc.world.node_tree.nodes['Background'].inputs['Strength'].default_value=.53
sc.view_settings.view_transform='AgX';sc.view_settings.look='AgX - Medium High Contrast';sc.view_settings.exposure=.3
def aim(o,pt):o.rotation_euler=(Vector(pt)-o.location).to_track_quat('-Z','Y').to_euler()
bpy.ops.object.camera_add();c=bpy.context.object;c.data.type='ORTHO';c.data.ortho_scale=.54;sc.camera=c
for pos,e,size,col in [((-.45,-.58,.72),12,.48,(1,.95,.85)),((.55,-.30,.35),7,.50,(.83,.91,1)),((.3,.5,.55),9,.44,(1,.98,.92))]:
 bpy.ops.object.light_add(type='AREA');o=bpy.context.object;o.location=pos;aim(o,(0,0,.04));o.data.energy=e;o.data.size=size;o.data.color=col
for tier in ['R0','R1','R2']:
 name=m['lods'][tier]['mesh'];o=bpy.data.objects[name]
 for obj in sc.objects:
  if obj.type=='MESH':obj.hide_render=obj!=o
 o.hide_set(False);o.location=(0,0,0);bpy.context.view_layer.update()
 c.location=(.56,-.72,.72);aim(c,(0,0,.045));sc.render.filepath=str(root/'qa'/f'camp_ration_{tier}.png');bpy.ops.render.render(write_still=True)
 if tier=='R0':
  c.location=(0,0,1.0);c.rotation_euler=(0,0,0);sc.render.filepath=str(root/'qa'/'camp_ration_top.png');bpy.ops.render.render(write_still=True)
 print('RATION_RENDER_OK',tier,flush=True)
