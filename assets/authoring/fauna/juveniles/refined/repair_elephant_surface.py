"""Remove visible inherited flank crease and high-contrast atlas block on elephant calf."""
import bpy,sys,json,numpy as np
from pathlib import Path
from mathutils import Vector
from bpy_extras.object_utils import world_to_camera_view
sys.path.insert(0,str(Path(__file__).resolve().parent))
from repair_domestic import render,getbounds
from repair_wild import natural_coat
for path0 in sys.argv[sys.argv.index('--')+1:]:
 p=Path(path0);bpy.ops.wm.open_mainfile(filepath=str(p));d=json.loads(p.with_name('manifest.json').read_text());rig=bpy.data.objects[d['id']+'_RIG'];meshlist=[o for o in bpy.data.objects if o.type=='MESH']
 for tr in rig.animation_data.nla_tracks:tr.mute=True
 rig.animation_data.action=None
 for b in rig.pose.bones:b.matrix_basis.identity()
 bpy.context.scene.frame_set(1)
 sh=rig.data.bones['frontLUpper'].head_local.z;head=rig.data.bones['head'].head_local
 results={}
 for mesh in meshlist:
  mesh.hide_set(False);mesh.hide_render=False;coords=[v.co.copy() for v in mesh.data.vertices];lo=Vector([min(v[i] for v in coords) for i in range(3)]);hi=Vector([max(v[i] for v in coords) for i in range(3)]);center=(lo+hi)/2;size=max(hi-lo)
  bpy.ops.object.camera_add();cam=bpy.context.object;cam.data.type='ORTHO';cam.location=center+Vector((1,-.70,.35))*size*3;cam.rotation_euler=(center-cam.location).to_track_quat('-Z','Y').to_euler();cam.data.ortho_scale=size*1.23;bpy.context.scene.render.resolution_x=480;bpy.context.scene.render.resolution_y=480;bpy.context.scene.render.resolution_percentage=100;bpy.context.view_layer.update()
  seed=set()
  for i,v in enumerate(coords):
   screen=world_to_camera_view(bpy.context.scene,cam,mesh.matrix_world@v)
   if .47<screen.x<.65 and .61<screen.y<.69 and v.x>0 and v.z>hi.z*.70:seed.add(i)
  adj=[set() for _ in coords]
  for e in mesh.data.edges:a,b=e.vertices;adj[a].add(b);adj[b].add(a)
  zone=set(seed)
  for _ in range(2):zone.update(k for i in tuple(zone) for k in adj[i] if coords[k].x>0 and coords[k].z>hi.z*.65)
  q=np.array([v[:] for v in coords],dtype=np.float32)
  for it in range(8):
   nxt=q.copy()
   for i in zone:
    if not adj[i]:continue
    avg=q[list(adj[i])].mean(axis=0);f=.52 if i in seed else .25;nxt[i]=q[i]*(1-f)+avg*f
   q=nxt
  for i in zone:mesh.data.vertices[i].co=q[i]
  mesh.data.update();bpy.data.objects.remove(cam,do_unlink=True)
  natural_coat(mesh,'elephant',d['adult_id'],sh,head)
  results[mesh.name]={'local_flank_vertices':len(zone),'seed':len(seed)}
 r0=next(o for o in meshlist if o.name.endswith('_R0'));hq=next(o for o in meshlist if o.name.endswith('_HQ'))
 render(r0,meshlist,p.with_name('after_R0.png'));render(hq,meshlist,p.with_name('after_HQ.png'));render(r0,meshlist,p.with_name('front_R0.png'),(1,-1.8,.40))
 for o in meshlist:o.hide_set(o!=r0);o.hide_render=o!=r0
 bpy.ops.file.pack_all();bpy.ops.wm.save_as_mainfile(filepath=str(p),compress=True)
 d['elephant_flank_repair']=results
 # Skin geometry changed; force full new measured repair and re-export.
 if 'skin_repair' in d:d['prior_skin_repair']=d.pop('skin_repair')
 p.with_name('manifest.json').write_text(json.dumps(d,indent=2));print('FLANK_REPAIRED',d['id'],results,flush=True)
