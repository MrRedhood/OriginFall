"""Actual R0/effect frames including exact existing physical-anchor visual compositions."""
import bpy,pathlib,json,math
from mathutils import Vector
root=pathlib.Path(__file__).resolve().parents[3];m=json.loads((root/'docs/assets/magic_visuals_manifest.json').read_text())
out=root/'qa/renders';out.mkdir(parents=True,exist_ok=True)
bpy.ops.wm.open_mainfile(filepath=str(root/'assets/blender/magic/OriginFall_Magic_Visuals.blend'));sc=bpy.context.scene
anchors={}
for r in m['records']:
 if 'verified_reuse' not in r:continue
 v=r['verified_reuse'];q=root/v['pack']
 if not q.exists():q=root/'qa'/({'PRS-000104':'crystal','PMC-000116':'tools','APE-000026':'rack'}[v['id']]+'.glb')
 old=set(bpy.data.objects);bpy.ops.import_scene.gltf(filepath=str(q));new=set(bpy.data.objects)-old
 name=v['lod_nodes']['R0'][0];chosen=[o for o in new if o.name==name];assert len(chosen)==1,name
 o=chosen[0];o.parent=None;o.matrix_world.identity();o.hide_set(False)
 for other in new:
  if other!=o:bpy.data.objects.remove(other,do_unlink=True)
 anchors[r['queue_id']]=o
sc.render.engine='CYCLES';sc.cycles.samples=20;sc.cycles.use_denoising=False;sc.render.resolution_x=320;sc.render.resolution_y=320;sc.render.resolution_percentage=100
sc.render.film_transparent=True;sc.render.image_settings.file_format='PNG';sc.render.image_settings.color_mode='RGBA';sc.world.color=(.11,.11,.11)
def aim(ob,target):ob.rotation_euler=(Vector(target)-ob.location).to_track_quat('-Z','Y').to_euler()
bpy.ops.object.camera_add();cam=bpy.context.object;cam.data.type='ORTHO';sc.camera=cam
lights=[]
for pos,e,size,col in [((-.9,-1.5,1.9),28,1.2,(1.0,.94,.84)),((1.5,-1.4,1.0),12,1.5,(.78,.87,1.0)),((.6,1.4,1.7),15,1.0,(1.0,.97,.89))]:
 bpy.ops.object.light_add(type='AREA');ob=bpy.context.object;ob.data.color=col;lights.append((ob,pos,e,size))
for r in m['records']:
 e=r['effect'];ob=bpy.data.objects[e['root']];ob.location=(0,0,0);ob.scale=(e['scale_relative_to_anchor'],)*3
 objs=list(ob.children)
 if r['queue_id'] in anchors:objs.append(anchors[r['queue_id']])
 if 'primary' in r:
  o=bpy.data.objects[r['primary']['lod_nodes']['R0'][0]];o.location=(0,0,0);objs.append(o)
 for obj in sc.objects:
  if obj.type=='MESH':obj.hide_render=obj not in objs
 for o in objs:o.hide_set(False)
 # Calculate a fixed comparison framing over all sampled frames.
 points=[]
 for f in (1,13,25,37,49):
  sc.frame_set(f);bpy.context.view_layer.update()
  for o in objs:points.extend([o.matrix_world@Vector(v) for v in o.bound_box])
 lo=Vector(tuple(min(v[i] for v in points) for i in range(3)));hi=Vector(tuple(max(v[i] for v in points) for i in range(3)))
 target=(lo+hi)*.5;scale=max(hi-lo)
 cam.location=target+Vector((1.18,-1.95,1.42))*scale*2;aim(cam,target);cam.data.ortho_scale=scale*1.48
 for l,pos,en,sz in lights:l.location=target+Vector(pos)*scale;l.data.energy=en*scale*scale;l.data.size=sz*scale;aim(l,target)
 for f in (13,37):
  sc.frame_set(f)
  sc.render.filepath=str(out/(r['queue_id']+'_'+str(f)+'.png'));bpy.ops.render.render(write_still=True);print('MAGIC_RENDER_PASS',r['queue_id'],f,flush=True)
 if 'primary' in r:
  for o in ob.children:o.hide_render=True
  sc.render.filepath=str(out/'PMC-000256.png');bpy.ops.render.render(write_still=True)
