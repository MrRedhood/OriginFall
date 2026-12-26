"""Actual round-trip exported foliage GLB and icon preview; no game-side code."""
import bpy,sys,json
from pathlib import Path
from mathutils import Vector
p=Path(sys.argv[sys.argv.index('--')+1]).resolve()
bpy.ops.import_scene.gltf(filepath=str(p/'Fictional_Biome_Flora_027.glb'))
scene=bpy.context.scene
# The exported GLB alpha mode is MASK; actual import can represent that using
# continuous alpha in Blender. Reapply exact .42 binary mask for visual QA only.
for mat in bpy.data.materials:
 if 'Cutout' in mat.name and mat.use_nodes:
  bs=next(n for n in mat.node_tree.nodes if n.type=='BSDF_PRINCIPLED')
  alpha=bs.inputs['Alpha'];links=list(alpha.links)
  if links:
   src=links[0].from_socket;nt=mat.node_tree
   for link in links:nt.links.remove(link)
   compare=nt.nodes.new('ShaderNodeMath');compare.operation='GREATER_THAN';compare.inputs[1].default_value=.42
   nt.links.new(src,compare.inputs[0]);nt.links.new(compare.outputs[0],alpha)

for o in bpy.data.objects:
 if o.type=='MESH':o.hide_render=True
world=scene.world;world.use_nodes=True;world.node_tree.nodes['Background'].inputs[0].default_value=(.54,.66,.78,1);world.node_tree.nodes['Background'].inputs[1].default_value=.85
def aim(o,p):o.rotation_euler=(Vector(p)-o.location).to_track_quat('-Z','Y').to_euler()
bpy.ops.object.light_add(type='SUN');sun=bpy.context.object;sun.data.energy=2;sun.rotation_euler=(.45,-.5,-.65)
bpy.ops.object.camera_add();cam=bpy.context.object;scene.camera=cam;cam.data.type='ORTHO';scene.render.engine='CYCLES';scene.cycles.samples=16;scene.cycles.transparent_max_bounces=128;scene.cycles.use_denoising=False;scene.render.resolution_x=320;scene.render.resolution_y=320;scene.render.resolution_percentage=100;scene.render.image_settings.file_format='PNG';scene.render.film_transparent=True;scene.view_settings.view_transform='AgX'
# Original Blender source already contains objects with same names; imported copies
# receive .001 suffix. Inspect actual imported objects (not source geometry).
for i in [283,284,285,286,287,288,289,290,291,292,293]:
 aid=f'PLT-{i:06}';master=bpy.data.objects[aid+'_MASTER'];base=master.location;span=max(master.dimensions)
 for label in ['R0','R1','R2','seedling','harvested','dead']:
  ob=bpy.data.objects.get(aid+'_'+label+'.001')
  assert ob is not None,(aid,label)
  ob.location=base;ob.hide_set(False);ob.hide_render=False
  pt=base+Vector((0,0,master.dimensions.z*.49));cam.location=pt+Vector((span*.75,-span,span*(.90 if i in (285,286,288,290,291,293) else .48)));aim(cam,pt);cam.data.ortho_scale=max(.35,span*1.35)
  scene.render.resolution_x=320 if label=='R0' else 256;scene.render.resolution_y=scene.render.resolution_x;scene.cycles.samples=10 if label=='R0' else 6
  scene.render.filepath=str(p/f'{aid}_{label}_exported.png');bpy.ops.render.render(write_still=True)
  if label=='R0':
   scene.render.resolution_x=128;scene.render.resolution_y=128;scene.cycles.samples=8
   scene.render.filepath=str(p/f'{aid}_map.png');bpy.ops.render.render(write_still=True)
  ob.hide_render=True;ob.location=(0,0,0)
# Actual imported GLB dark comparison: no ambient light or Sun energy.
# Mature Glowfern should render faintly; reference Ironroot shares same
# alpha/emission material but samples a black emission atlas region.
world.node_tree.nodes['Background'].inputs[1].default_value=0
sun.data.energy=0
scene.render.resolution_x=320;scene.render.resolution_y=320;scene.cycles.samples=16
for i in (286,283):
 aid=f'PLT-{i:06}';master=bpy.data.objects[aid+'_MASTER'];base=master.location;span=max(master.dimensions)
 ob=bpy.data.objects.get(aid+'_R0.001');ob.location=base;ob.hide_set(False);ob.hide_render=False
 pt=base+Vector((0,0,master.dimensions.z*.49));cam.location=pt+Vector((span*.75,-span,span*.70));aim(cam,pt);cam.data.ortho_scale=max(.35,span*1.35)
 scene.render.filepath=str(p/f'{aid}_dark_exported.png');bpy.ops.render.render(write_still=True)
 ob.hide_render=True;ob.location=(0,0,0)
print('FLORA_EXPORTED_RENDER_OK')
