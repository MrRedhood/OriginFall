"""Actual matched before/after Blender renders of existing clothed models."""
import bpy,sys,pathlib,json
from mathutils import Vector
args=sys.argv[sys.argv.index('--')+1:];base=pathlib.Path(args[0]);mode=args[1] if len(args)>1 else 'final';selected=set(args[2:])
sys.path.insert(0,str(pathlib.Path(__file__).resolve().parent));from garment_specs import SPECS,OUT,QA
R={r['id']:r for r in json.loads((base/'world_generation/game/data/citizen_visual_registry.json').read_text())['archetypes']}
def aim(o,t):o.rotation_euler=(Vector(t)-o.location).to_track_quat('-Z','Y').to_euler()
def studio(h):
 s=bpy.context.scene;s.render.engine='CYCLES';s.cycles.samples=12 if mode=='draft' else 18;s.cycles.use_denoising=False
 s.render.image_settings.file_format='JPEG';s.render.image_settings.quality=96;s.render.image_settings.color_mode='RGB';s.render.film_transparent=False;s.render.resolution_percentage=100
 s.world.use_nodes=True;s.world.node_tree.nodes['Background'].inputs['Color'].default_value=(.25,.29,.35,1);s.world.node_tree.nodes['Background'].inputs['Strength'].default_value=.62
 s.view_settings.view_transform='AgX';s.view_settings.look='AgX - Medium High Contrast';s.view_settings.exposure=.16
 bpy.ops.mesh.primitive_plane_add(size=h*100,location=(0,0,0));f=bpy.data.materials.new('QA neutral floor');f.use_nodes=True;f.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value=(.14,.17,.20,1);f.node_tree.nodes['Principled BSDF'].inputs['Roughness'].default_value=.88;bpy.context.object.data.materials.append(f)
 for xyz,e,col,size in [((-.65,-1.8,1.8),78,(1,.94,.86),1.1),((1.5,-.9,1.4),44,(.88,.95,1),1.3),((.5,1.5,1.65),48,(1,.98,.94),1.0)]:
  bpy.ops.object.light_add(type='AREA');o=bpy.context.object;o.location=Vector((xyz[0]*h,xyz[1]*h,xyz[2]*h));aim(o,(0,0,.64*h));o.data.energy=e*h*h;o.data.size=h*size;o.data.color=col
 bpy.ops.object.camera_add();cam=bpy.context.object;cam.data.type='ORTHO';s.camera=cam
 return s,cam
output=QA/('renders_draft' if mode=='draft' else 'renders_final');output.mkdir(exist_ok=True,parents=True)
for suffix in SPECS:
 if selected and suffix not in selected:continue
 aid='CIT-SPC-000001-'+suffix;r=R[aid];h=float(r['height_m'])
 for tier in ('before','after'):
  if mode=='draft' and tier=='before':continue
  bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
  path=base/r['lods']['R0']['repo_path'] if tier=='before' else OUT/r['lods']['R0']['repo_path']
  bpy.ops.import_scene.gltf(filepath=str(path));mesh=bpy.data.objects[r['lods']['R0']['visible_mesh']]
  rig=None
  for o in list(bpy.context.scene.objects):
   if o.type=='MESH' and o!=mesh:bpy.data.objects.remove(o,do_unlink=True)
   elif o.type=='ARMATURE':
    rig=o
    if o.animation_data:o.animation_data.action=None
    o.data.pose_position='REST'
  s,cam=studio(h)
  views=['front'] if mode=='draft' else ['front','threequarter','rear','walk']
  for view in views:
   if view=='walk':
    assert rig is not None and rig.animation_data
    tracks=[t for t in rig.animation_data.nla_tracks if t.name=='walk'];assert len(tracks)==1
    for track in rig.animation_data.nla_tracks:track.mute=track.name!='walk'
    rig.data.pose_position='POSE';s.render.fps=24;s.frame_set(7);bpy.context.view_layer.update()
    bone=rig.pose.bones['thigh.L'];assert abs(bone.rotation_quaternion.angle)>0.001
    print('PRACTICAL_WALK_RENDER_POSE',suffix,tier,bone.rotation_quaternion.angle,flush=True)
   target=Vector((0,0,h*.54));cam.location=target+Vector((.18,-2.9,.07) if view=='front' else (2.1,-2.3,.14) if view in ('threequarter','walk') else (1.1,2.7,.12))*h;cam.data.ortho_scale=h*1.16;s.render.resolution_x=460 if mode=='draft' else 620;s.render.resolution_y=600 if mode=='draft' else 800
   aim(cam,target);s.render.filepath=str(output/f'{suffix}_{tier}_{view}.jpg');bpy.ops.render.render(write_still=True);print('PRACTICAL_RENDER',suffix,tier,view,flush=True)
