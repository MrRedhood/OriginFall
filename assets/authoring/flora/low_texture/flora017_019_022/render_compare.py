import bpy,sys,json
from pathlib import Path
from mathutils import Vector
args=sys.argv[sys.argv.index('--')+1:]
glb=Path(args[0]);out=Path(args[1]);ids=json.loads(Path(args[2]).read_text());out.mkdir(parents=True,exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=str(glb))
scene=bpy.context.scene
for mat in bpy.data.materials:
 if mat.use_nodes:
  bs=next((n for n in mat.node_tree.nodes if n.type=='BSDF_PRINCIPLED'),None)
  if bs is None:continue
  alpha=bs.inputs['Alpha'];links=list(alpha.links)
  if links and ('Cutout' in mat.name or 'Spray' in mat.name):
   src=links[0].from_socket;nt=mat.node_tree
   for link in links:nt.links.remove(link)
   node=nt.nodes.new('ShaderNodeMath');node.operation='GREATER_THAN';node.inputs[1].default_value=.42;nt.links.new(src,node.inputs[0]);nt.links.new(node.outputs[0],alpha)
meshes={o.name:o for o in bpy.data.objects if o.type=='MESH'}
for o in meshes.values():o.hide_render=True
scene.world=bpy.data.worlds.new('QA sky');scene.world.use_nodes=True;scene.world.node_tree.nodes['Background'].inputs[0].default_value=(.54,.66,.78,1);scene.world.node_tree.nodes['Background'].inputs[1].default_value=.85
bpy.ops.object.light_add(type='SUN');sun=bpy.context.object;sun.data.energy=2;sun.rotation_euler=(.45,-.5,-.65)
bpy.ops.object.camera_add();cam=bpy.context.object;scene.camera=cam;cam.data.type='ORTHO';scene.render.engine='CYCLES';scene.cycles.samples=4;scene.cycles.transparent_max_bounces=96;scene.cycles.use_denoising=False;scene.render.resolution_x=160;scene.render.resolution_y=160;scene.render.resolution_percentage=100;scene.render.image_settings.file_format='PNG';scene.render.film_transparent=True;scene.view_settings.view_transform='AgX'
def bounds(o):
 vs=[o.matrix_world@Vector(v) for v in o.bound_box]
 lo=Vector([min(v[i] for v in vs) for i in range(3)]);hi=Vector([max(v[i] for v in vs) for i in range(3)]);return lo,hi
for aid in ids:
 base=meshes[aid+'_R0'];lo,hi=bounds(base);center=(lo+hi)/2;span=max(hi-lo);cam.data.ortho_scale=max(.1,span*1.55)
 cam.location=center+Vector((span*.8,-span,span*.7));cam.rotation_euler=(center-cam.location).to_track_quat('-Z','Y').to_euler()
 for name in ('R0','R1','R2'):
  ob=meshes[aid+'_'+name];ob.hide_render=False;scene.render.filepath=str(out/f'{aid}_{name}.png');bpy.ops.render.render(write_still=True);ob.hide_render=True
print('ACTUAL_SHADED_GLTF_QA_OK',len(ids)*3)
