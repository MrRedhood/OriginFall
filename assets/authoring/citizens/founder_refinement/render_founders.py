"""Actual imported founder R0 before/after comparisons; neutral nonsexual body/portrait frames."""
import bpy,pathlib,json,sys
from mathutils import Vector
root=pathlib.Path(__file__).resolve().parents[4];args=sys.argv[sys.argv.index('--')+1:];base=pathlib.Path(args[0]);tier=args[1] if len(args)>1 else 'before';mode=args[2] if len(args)>2 else 'draft';selected=args[3] if len(args)>3 else None
reg=json.loads((base/'world_generation/game/data/citizen_visual_registry.json').read_text());rows={r['id']:r for r in reg['archetypes']}
out=root/'qa/renders';out.mkdir(parents=True,exist_ok=True)
def aim(o,t):o.rotation_euler=(Vector(t)-o.location).to_track_quat('-Z','Y').to_euler()
for name,aid in reg['founder_bindings'].items():
 if selected and name!=selected:continue
 bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
 r=rows[aid];path=root/'qa'/f'{name}_candidate.glb' if tier=='candidate' else (base if tier=='before' else root)/r['lods']['R0']['repo_path'];bpy.ops.import_scene.gltf(filepath=str(path))
 ob=bpy.data.objects[r['lods']['R0']['visible_mesh']]
 for o in list(bpy.context.scene.objects):
  if o.type=='MESH' and o!=ob:bpy.data.objects.remove(o,do_unlink=True)
  elif o.type=='ARMATURE':
   if o.animation_data:o.animation_data.action=None
   o.data.pose_position='REST'
 h=float(r['height_m']);sc=bpy.context.scene;sc.render.engine='CYCLES';sc.cycles.samples=12 if mode in ('draft','silhouette','profile_draft') else 24;sc.cycles.use_denoising=False
 sc.render.image_settings.file_format='PNG';sc.render.image_settings.color_mode='RGB';sc.render.film_transparent=False;sc.render.resolution_percentage=100
 sc.world.use_nodes=True;sc.world.node_tree.nodes['Background'].inputs['Color'].default_value=(.24,.28,.35,1);sc.world.node_tree.nodes['Background'].inputs['Strength'].default_value=.55
 sc.view_settings.view_transform='AgX';sc.view_settings.look='AgX - Medium High Contrast';sc.view_settings.exposure=.0
 bpy.ops.mesh.primitive_plane_add(size=h*100,location=(0,0,0));floor=bpy.context.object;f=bpy.data.materials.new('QA neutral floor');f.use_nodes=True;f.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value=(.14,.17,.20,1);f.node_tree.nodes['Principled BSDF'].inputs['Roughness'].default_value=.88;floor.data.materials.append(f)
 for xyz,e,col,size in [((-.65,-1.8,1.8),68,(1,.94,.86),1.1),((1.5,-.9,1.4),38,(.88,.95,1),1.3),((.5,1.5,1.65),44,(1,.98,.94),1.0)]:
  bpy.ops.object.light_add(type='AREA');o=bpy.context.object;o.location=Vector((xyz[0]*h,xyz[1]*h,xyz[2]*h));aim(o,(0,0,.64*h));o.data.energy=e*h*h;o.data.size=h*size;o.data.color=col
 bpy.ops.object.camera_add();cam=bpy.context.object;cam.data.type='ORTHO';sc.camera=cam
 for view in (['profile'] if mode=='profile_draft' else ['profile','back'] if mode=='silhouette' else ['face','profile'] if mode=='portrait' else ['body','face']+(['profile'] if mode=='full' else [])):
  if view=='body':
   target=Vector((0,0,h*.51));cam.location=target+Vector((.58,-2.9,.22))*h;cam.data.ortho_scale=h*1.16;sc.render.resolution_x=430 if mode=='draft' else 560;sc.render.resolution_y=600 if mode=='draft' else 780
  elif view=='face':
   target=Vector((0,-.01*h,h*.92));cam.location=target+Vector((.14,-2.75,.12))*h;cam.data.ortho_scale=h*.24;sc.render.resolution_x=480 if mode=='draft' else 700;sc.render.resolution_y=480 if mode=='draft' else 700
  else:
   target=Vector((0,0,h*.92));cam.location=target+Vector((2.1,-1.25,.1) if view=='profile' else (.8,2.75,.1))*h;cam.data.ortho_scale=h*.24;sc.render.resolution_x=480 if mode in ('silhouette','profile_draft') else 700;sc.render.resolution_y=sc.render.resolution_x
  aim(cam,target);sc.render.filepath=str(out/f'{name}_{tier}_{view}.png');bpy.ops.render.render(write_still=True)
  print('FOUNDER_RENDER_OK',name,tier,view,flush=True)
