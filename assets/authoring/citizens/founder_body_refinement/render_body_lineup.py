"""Actual five founders at unchanged real-metre heights on a shared studio floor."""
import bpy,sys,pathlib,json
from mathutils import Vector
ROOT=pathlib.Path(__file__).resolve().parents[4];base=pathlib.Path(sys.argv[sys.argv.index('--')+1])
reg=json.loads((base/'world_generation/game/data/citizen_visual_registry.json').read_text());R={r['id']:r for r in reg['archetypes']}
NAMES=['om','mira','ananya','kavya','ishita']
def aim(o,t):o.rotation_euler=(Vector(t)-o.location).to_track_quat('-Z','Y').to_euler()
for tier in ('before','after'):
 bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
 for i,name in enumerate(NAMES):
  aid=reg['founder_bindings'][name];r=R[aid];prior=set(bpy.context.scene.objects)
  bpy.ops.import_scene.gltf(filepath=str((base if tier=='before' else ROOT)/r['lods']['R0']['repo_path']))
  obs=set(bpy.context.scene.objects)-prior;mesh=next(o for o in obs if o.type=='MESH' and o.name==r['lods']['R0']['visible_mesh'])
  roots=[o for o in obs if o.parent is None and not (o.type=='MESH' and o!=mesh)]
  for o in list(obs):
   if o.type=='MESH' and o!=mesh:bpy.data.objects.remove(o,do_unlink=True)
   elif o.type=='ARMATURE':
    if o.animation_data:o.animation_data.action=None
    o.data.pose_position='REST'
  for o in roots:o.location.x+=(i-2)*.89
 sc=bpy.context.scene;sc.render.engine='CYCLES';sc.cycles.samples=14;sc.cycles.use_denoising=False;sc.render.resolution_x=1280;sc.render.resolution_y=690;sc.render.resolution_percentage=100
 sc.render.image_settings.file_format='PNG';sc.render.image_settings.color_mode='RGB';sc.world.use_nodes=True
 sc.world.node_tree.nodes['Background'].inputs['Color'].default_value=(.25,.29,.35,1);sc.world.node_tree.nodes['Background'].inputs['Strength'].default_value=.60
 sc.view_settings.view_transform='AgX';sc.view_settings.look='AgX - Medium High Contrast';sc.view_settings.exposure=.12
 bpy.ops.mesh.primitive_plane_add(size=200,location=(0,0,0));floor=bpy.context.object;mat=bpy.data.materials.new('QA neutral floor');mat.use_nodes=True;mat.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value=(.14,.17,.20,1);mat.node_tree.nodes['Principled BSDF'].inputs['Roughness'].default_value=.88;floor.data.materials.append(mat)
 for xyz,e,col,size in [((-1.4,-4.0,4.3),400,(1,.94,.86),4),((4.2,-1.9,4.0),280,(.88,.95,1),4),((1.6,3.6,4.4),360,(1,.98,.94),3.8)]:
  bpy.ops.object.light_add(type='AREA');o=bpy.context.object;o.location=xyz;aim(o,(0,0,.9));o.data.energy=e;o.data.size=size;o.data.color=col
 bpy.ops.object.camera_add();cam=bpy.context.object;cam.data.type='ORTHO';cam.data.ortho_scale=4.72;sc.camera=cam
 for view,loc in [('front',(0,-9,1.65)),('threequarter',(2.8,-9,1.85))]:
  cam.location=Vector(loc);aim(cam,(0,0,.88));sc.render.filepath=str(ROOT/'qa/renders'/f'lineup_{tier}_{view}.png');bpy.ops.render.render(write_still=True);print('BODY_LINEUP_OK',tier,view,flush=True)
