"""Matched actual Blender renders of canonical livestock R0 and optional R0C."""
import bpy,sys,pathlib,json
from mathutils import Vector
ROOT=pathlib.Path(__file__).resolve().parents[4]
a=sys.argv[sys.argv.index('--')+1:];baseline=pathlib.Path(a[0]);mode=a[1] if len(a)>1 else 'draft';tieronly=a[2] if len(a)>2 else None;selected=a[3] if len(a)>3 else None
IDS={'PAN-000023':'Horse','FAU-000001':'African_Elephant','FAU-000004':'Bengal_Tiger'}
reg=json.loads((baseline/'world_generation/game/data/animal_animation_bindings.json').read_text())['animals']
out=ROOT/'qa/renders';out.mkdir(parents=True,exist_ok=True)
def aim(o,p):o.rotation_euler=(p-o.location).to_track_quat('-Z','Y').to_euler()
def bounds(o):
 p=[o.matrix_world@Vector(v) for v in o.bound_box];return Vector(tuple(min(v[i] for v in p) for i in range(3))),Vector(tuple(max(v[i] for v in p) for i in range(3)))
for aid,sp in IDS.items():
 if selected and aid!=selected:continue
 r=reg[aid];lohi=None
 # Always determine matched framing from original bind mesh before importing close.
 for tier in ['before','candidate' if tieronly=='candidate' else 'after']:
  bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
  path=baseline/r['repository_path'] if tier=='before' else (ROOT/'qa'/f'{aid}_candidate.glb' if tier=='candidate' else ROOT/'assets/runtime/fauna/close'/f'{sp}_close.glb')
  if not path.exists():continue
  bpy.ops.import_scene.gltf(filepath=str(path));mesh=bpy.data.objects[aid+('_R0' if tier=='before' else '_R0C')]
  for ob in list(bpy.context.scene.objects):
   if ob.type=='MESH' and ob!=mesh:bpy.data.objects.remove(ob,do_unlink=True)
   elif ob.type=='ARMATURE':
    if ob.animation_data:ob.animation_data.action=None
    ob.data.pose_position='REST'
  bpy.context.view_layer.update()
  if lohi is None:lohi=bounds(mesh)
  if tieronly and tieronly not in (tier,'both'):continue
  lo,hi=lohi;scale=max(hi-lo);target=(lo+hi)*.5;print('LARGE_ANIMAL_RENDER_BOUNDS',aid,tuple(lo),tuple(hi),flush=True)
  sc=bpy.context.scene;sc.render.engine='CYCLES';sc.cycles.samples=12 if mode=='draft' else 20 if mode=='head' else 28;sc.cycles.use_denoising=False
  sc.render.resolution_x=550 if mode=='draft' else 700 if mode=='head' else 800;sc.render.resolution_y=420 if mode=='draft' else 540 if mode=='head' else 610;sc.render.resolution_percentage=100
  sc.render.image_settings.file_format='PNG';sc.render.image_settings.color_mode='RGB';sc.render.film_transparent=False
  sc.world.use_nodes=True;bg=sc.world.node_tree.nodes['Background'];bg.inputs['Color'].default_value=(.25,.29,.35,1);bg.inputs['Strength'].default_value=.65
  sc.view_settings.view_transform='AgX';sc.view_settings.look='AgX - Medium High Contrast';sc.view_settings.exposure=.25
  bpy.ops.mesh.primitive_plane_add(size=scale*200,location=(0,0,lo.z-.006*scale));floor=bpy.context.object
  mat=bpy.data.materials.new('QA neutral floor');mat.use_nodes=True;bs=mat.node_tree.nodes['Principled BSDF'];bs.inputs['Base Color'].default_value=(.18,.195,.21,1);bs.inputs['Roughness'].default_value=.94;floor.data.materials.append(mat)
  for xyz,e,size,col in [((-.75,-1.65,2.0),90,1.5,(1,.97,.91)),((1.5,-.8,1.25),55,1.6,(.86,.93,1)),((.5,1.8,1.8),60,1.1,(1,.98,.95))]:
   bpy.ops.object.light_add(type='AREA');o=bpy.context.object;o.location=target+Vector(xyz)*scale;aim(o,target);o.data.energy=e*scale*scale;o.data.size=scale*size;o.data.color=col
  bpy.ops.object.camera_add();cam=bpy.context.object;cam.data.type='ORTHO';sc.camera=cam
  views=[('threequarter',(1.72,-2.15,.83),target,scale*1.40),('side',(2.7,-.13,.38),target,scale*1.30)]
  if mode!='draft':
   hpt={'PAN-000023':Vector((0,-1.23,1.92)),'FAU-000001':Vector((0,-2.13,2.43)),'FAU-000004':Vector((0,-1.10,1.04))}[aid]
   ort={'PAN-000023':1.5,'FAU-000001':4.0,'FAU-000004':1.18}[aid];views.append(('head',(1.65,-2.2,.4),hpt,ort))
   if mode=='head':views=views[-1:]
  for view,ori,pt,ortho in views:
   cam.location=pt+Vector(ori)*scale*2;aim(cam,pt);cam.data.ortho_scale=ortho;sc.render.filepath=str(out/f'{aid}_{tier}_{view}.png');bpy.ops.render.render(write_still=True)
   print('LARGE_ANIMAL_RENDER_PASS',aid,tier,view,flush=True)
