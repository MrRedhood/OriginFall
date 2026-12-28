"""Render actual imported regular R0 and close-only R0C GLBs with matched camera/light."""
import bpy,sys,pathlib,json,math
from mathutils import Vector
ROOT=pathlib.Path(__file__).resolve().parents[4]
args=sys.argv[sys.argv.index('--')+1:];baseline=pathlib.Path(args[0]);mode=args[1] if len(args)>1 else 'full'
m=json.loads((ROOT/'docs/assets/early_wildlife_close_coat_manifest.json').read_text())
out=ROOT/'qa'/'renders';out.mkdir(exist_ok=True)
def aim(o,p):o.rotation_euler=(p-o.location).to_track_quat('-Z','Y').to_euler()
def bounds(o):
 p=[o.matrix_world@Vector(v) for v in o.bound_box]
 return Vector(tuple(min(v[i] for v in p) for i in range(3))),Vector(tuple(max(v[i] for v in p) for i in range(3)))
for r in m['records']:
 # Use baseline R0 bounding box for identical framing of both meshes.
 lohi=None
 for tier in ['before','after']:
  bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
  p=baseline/r['original_repository_path'] if tier=='before' else ROOT/r['repository_path']
  bpy.ops.import_scene.gltf(filepath=str(p))
  name=r['id']+('_R0' if tier=='before' else '_R0C');mesh=bpy.data.objects[name]
  for ob in list(bpy.context.scene.objects):
   if ob.type=='MESH' and ob!=mesh:bpy.data.objects.remove(ob,do_unlink=True)
   elif ob.type=='ARMATURE':
    if ob.animation_data:ob.animation_data.action=None
    ob.data.pose_position='REST'
  bpy.context.view_layer.update()
  if lohi is None:lohi=bounds(mesh)
  lo,hi=lohi;scale=max(hi-lo);target=(lo+hi)*.5
  print('RENDER_SCALE',r['id'],tier,tuple(lo),tuple(hi),flush=True)
  sc=bpy.context.scene;sc.render.engine='CYCLES';sc.cycles.samples=14 if mode=='draft' else 56;sc.cycles.use_denoising=False
  sc.render.resolution_x=510 if mode=='draft' else 800;sc.render.resolution_y=390 if mode=='draft' else 600;sc.render.resolution_percentage=100
  sc.render.image_settings.file_format='PNG';sc.render.image_settings.color_mode='RGB';sc.render.film_transparent=False
  sc.world.use_nodes=True;bg=sc.world.node_tree.nodes.get('Background');bg.inputs['Color'].default_value=(.25,.29,.35,1);bg.inputs['Strength'].default_value=.58
  sc.view_settings.view_transform='AgX';sc.view_settings.look='AgX - Medium High Contrast';sc.view_settings.exposure=.45
  # Stable neutral matte stage, same world scale for before/after.
  bpy.ops.mesh.primitive_plane_add(size=scale*200,location=(0,0,lo.z-.008*scale))
  floor=bpy.context.object;floor.name='QA neutral floor'
  mat=bpy.data.materials.new('QA floor');mat.use_nodes=True;pbs=mat.node_tree.nodes['Principled BSDF'];pbs.inputs['Base Color'].default_value=(.18,.195,.21,1);pbs.inputs['Roughness'].default_value=.93;floor.data.materials.append(mat)
  bpy.ops.object.camera_add();cam=bpy.context.object;cam.data.type='ORTHO';sc.camera=cam
  lights=[]
  for xyz,e,size,col in [((-.75,-1.65,2.0),82,1.5,(1,.97,.91)),((1.5,-.8,1.25),45,1.6,(.86,.93,1)),((.5,1.8,1.8),58,1.1,(1,.98,.95))]:
   bpy.ops.object.light_add(type='AREA');o=bpy.context.object;o.location=target+Vector(xyz)*scale;aim(o,target);o.data.energy=e*scale*scale;o.data.size=scale*size;o.data.color=col;lights.append(o)
  views=[('threequarter',(1.72,-2.15,.85),target,scale*1.43)]
  if mode!='draft':
   views.append(('side',(2.7,-.13,.47),target,scale*1.35))
   # Actual morphology-specific head/forequarter crop, same camera for both LODs.
   if r['id']=='FAU-000029':pt=Vector((0,-.72,.56));ort=.72
   elif r['id']=='FAU-000030':pt=Vector((0,-.83,1.52));ort=.78
   else:pt=Vector((0,-.19,.22));ort=.27
   views.append(('head',(1.8,-2.2,.67),pt,ort))
  for view,orientation,point,ortho in views:
   cam.location=point+Vector(orientation)*scale*2;aim(cam,point);cam.data.ortho_scale=ortho
   sc.render.filepath=str(out/(r['id']+'_'+tier+'_'+view+'.png'))
   bpy.ops.render.render(write_still=True)
   print('CLOSE_RENDER_PASS',r['id'],tier,view,flush=True)
