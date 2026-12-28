"""Actual original face-pass vs new body-pass models in neutral studio."""
import bpy,sys,pathlib,json
from mathutils import Vector
ROOT=pathlib.Path(__file__).resolve().parents[4]
args=sys.argv[sys.argv.index('--')+1:];base=pathlib.Path(args[0]);mode=args[1] if len(args)>1 else 'draft';selected=set(args[2:]);reg=json.loads((base/'world_generation/game/data/citizen_visual_registry.json').read_text());R={r['id']:r for r in reg['archetypes']}
out=ROOT/'qa/renders';out.mkdir(exist_ok=True,parents=True)
def aim(o,t):o.rotation_euler=(Vector(t)-o.location).to_track_quat('-Z','Y').to_euler()
def studio(h):
 sc=bpy.context.scene;sc.render.engine='CYCLES';sc.cycles.samples=12 if mode in ('draft','side_draft') else 18 if mode=='garment' else 24;sc.cycles.use_denoising=False
 sc.render.image_settings.file_format='PNG';sc.render.image_settings.color_mode='RGB';sc.render.film_transparent=False;sc.render.resolution_percentage=100
 sc.world.use_nodes=True;sc.world.node_tree.nodes['Background'].inputs['Color'].default_value=(.25,.29,.35,1);sc.world.node_tree.nodes['Background'].inputs['Strength'].default_value=.62
 sc.view_settings.view_transform='AgX';sc.view_settings.look='AgX - Medium High Contrast';sc.view_settings.exposure=.12
 bpy.ops.mesh.primitive_plane_add(size=h*100,location=(0,0,0));floor=bpy.context.object;f=bpy.data.materials.new('QA neutral floor');f.use_nodes=True;f.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value=(.14,.17,.20,1);f.node_tree.nodes['Principled BSDF'].inputs['Roughness'].default_value=.88;floor.data.materials.append(f)
 for xyz,e,col,size in [((-.65,-1.8,1.8),78,(1,.94,.86),1.1),((1.5,-.9,1.4),44,(.88,.95,1),1.3),((.5,1.5,1.65),48,(1,.98,.94),1.0)]:
  bpy.ops.object.light_add(type='AREA');o=bpy.context.object;o.location=Vector((xyz[0]*h,xyz[1]*h,xyz[2]*h));aim(o,(0,0,.64*h));o.data.energy=e*h*h;o.data.size=h*size;o.data.color=col
 bpy.ops.object.camera_add();cam=bpy.context.object;cam.data.type='ORTHO';sc.camera=cam
 return sc,cam
for name,aid in reg['founder_bindings'].items():
 if selected and name not in selected:continue
 r=R[aid];h=float(r['height_m'])
 for tier in ('before','after'):
  bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
  path=(base if tier=='before' else ROOT)/r['lods']['R0']['repo_path'];bpy.ops.import_scene.gltf(filepath=str(path));mesh=bpy.data.objects[r['lods']['R0']['visible_mesh']]
  for o in list(bpy.context.scene.objects):
   if o.type=='MESH' and o!=mesh:bpy.data.objects.remove(o,do_unlink=True)
   elif o.type=='ARMATURE':
    if o.animation_data:o.animation_data.action=None
    o.data.pose_position='REST'
  sc,cam=studio(h)
  views=['front'] if mode=='draft' else ['side'] if mode=='side_draft' else ['garment'] if mode=='garment' else ['front','side','garment']
  for view in views:
   if view in ('front','side'):
    target=Vector((0,0,h*.51));cam.location=target+Vector((.13,-2.9,.08) if view=='front' else (2.8,-.65,.08))*h;cam.data.ortho_scale=h*1.16;sc.render.resolution_x=430 if mode in ('draft','side_draft') else 520;sc.render.resolution_y=600 if mode in ('draft','side_draft') else 720
   else:
    # Clothing technical crop: face-to-hip including shoulder, elbow,
    # seams and woven textures; no exposed or sexualized framing.
    target=Vector((0,0,h*.655));cam.location=target+Vector((.62,-2.9,.13))*h;cam.data.ortho_scale=h*.57;sc.render.resolution_x=600;sc.render.resolution_y=720
   aim(cam,target);sc.render.filepath=str(out/f'{name}_{tier}_{view}.png');bpy.ops.render.render(write_still=True);print('BODY_RENDER_OK',name,tier,view,flush=True)
