"""Bake actual original R0 foliage into three neutral orthographic far-view sprites.
Source .blend remains editable; this is visual LOD only, no game runtime code.
"""
import bpy,sys,json
from pathlib import Path
from mathutils import Vector
p=Path(sys.argv[sys.argv.index('--')+1]).resolve();p.mkdir(parents=True,exist_ok=True)
scene=bpy.context.scene
# Capture neutral material color rather than baking directional sun or opaque-card
# self-shadow a second time into distant impostors.
for mat in bpy.data.materials:
 if not mat.use_nodes or 'OriginFall Flora' not in mat.name:continue
 nt=mat.node_tree;tex=next((n for n in nt.nodes if n.type=='TEX_IMAGE'),None)
 if tex is None:continue
 output=nt.nodes.get('Material Output');em=nt.nodes.new('ShaderNodeEmission');em.inputs['Strength'].default_value=.78;nt.links.new(tex.outputs['Color'],em.inputs['Color'])
 if 'Cutout' in mat.name:
  transparent=nt.nodes.new('ShaderNodeBsdfTransparent');mix=nt.nodes.new('ShaderNodeMixShader');threshold=nt.nodes.new('ShaderNodeMath');threshold.operation='GREATER_THAN';threshold.inputs[1].default_value=.42;nt.links.new(tex.outputs['Alpha'],threshold.inputs[0]);nt.links.new(threshold.outputs[0],mix.inputs[0]);nt.links.new(transparent.outputs[0],mix.inputs[1]);nt.links.new(em.outputs[0],mix.inputs[2]);nt.links.new(mix.outputs[0],output.inputs['Surface'])
 else:nt.links.new(em.outputs[0],output.inputs['Surface'])
for o in bpy.data.objects:
 if o.type=='MESH':o.hide_render=True
world=scene.world;world.use_nodes=True;world.node_tree.nodes['Background'].inputs[0].default_value=(.74,.79,.83,1);world.node_tree.nodes['Background'].inputs[1].default_value=1.25
def aim(o,t):o.rotation_euler=(Vector(t)-o.location).to_track_quat('-Z','Y').to_euler()
bpy.ops.object.camera_add();cam=bpy.context.object;scene.camera=cam;cam.data.type='ORTHO';scene.render.engine='CYCLES';scene.cycles.samples=32;scene.cycles.transparent_max_bounces=128;scene.cycles.use_denoising=False;scene.render.resolution_x=128;scene.render.resolution_y=128;scene.render.resolution_percentage=100;scene.render.image_settings.file_format='PNG';scene.render.film_transparent=True;scene.view_settings.view_transform='Standard'
meta=[]
for i in [157, 158, 159, 161, 162, 163, 165, 166, 168, 169]:
 aid=f'PLT-{i:06}';o=bpy.data.objects[aid+'_R0'];o.hide_render=False;o.hide_set(False);o.location=(0,0,0)
 scene.render.resolution_x=512 if i>=157 else 128; scene.render.resolution_y=512 if i>=157 else 128
 # precise projected square with known world reference and centered ground pivot
 pts=[o.matrix_world@Vector(c) for c in o.bound_box];lo=[min(x[k] for x in pts) for k in range(3)];hi=[max(x[k] for x in pts) for k in range(3)]
 center=Vector(((lo[0]+hi[0])/2,(lo[1]+hi[1])/2,(lo[2]+hi[2])/2));span=max(hi[k]-lo[k] for k in range(3))*1.16;cam.data.ortho_scale=span
 for j,eye in enumerate([(0,-1,0),(1,0,0),(0,0,1)]):
  # Front: right +X, up +Z. Right view: right +Y, up +Z.
  # Top: explicit rotation gives right +X and up +Y (verified UV orientation).
  cam.location=center+Vector(eye)*max(5,span*4)
  if j==2:cam.rotation_euler=(0,0,0)
  else:aim(cam,center)
  scene.render.filepath=str(p/f'{aid}_{j}.png');bpy.ops.render.render(write_still=True)
 meta.append({'id':aid,'center':list(center),'span':span,'height':hi[2]-lo[2],'bounds_min':lo,'bounds_max':hi})
 o.hide_render=True
(p/'capture_metadata.json').write_text(json.dumps(meta,indent=2))
print('BAKE_FAR_OK')
