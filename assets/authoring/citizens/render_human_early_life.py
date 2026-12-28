"""Actual Blender source visual review for early-life citizens, no generated concept art."""
import bpy,sys,json
from pathlib import Path
from mathutils import Vector
root=Path(__file__).resolve().parents[3];out=root/'qa'/'renders';out.mkdir(parents=True,exist_ok=True)
bpy.ops.wm.open_mainfile(filepath=str(root/'assets/blender/citizens/SPC-000001-early-life.blend'))
sc=bpy.context.scene;sc.render.engine='CYCLES';sc.cycles.samples=16;sc.cycles.use_denoising=False;sc.render.resolution_x=1000;sc.render.resolution_y=700;sc.render.resolution_percentage=100;sc.world.color=(.12,.13,.14)
rigs=[x for x in sc.objects if x.type=='ARMATURE']
# Neutral studio plane, not part of any exported mesh.
bpy.ops.mesh.primitive_plane_add(size=100,location=(0,0,-.005));ground=bpy.context.object
mat=bpy.data.materials.new('EarlyLife QA stage');mat.diffuse_color=(.13,.15,.17,1);ground.data.materials.append(mat)
bpy.ops.object.camera_add();cam=bpy.context.object;cam.data.type='ORTHO';sc.camera=cam
def aim(obj,target):obj.rotation_euler=(Vector(target)-obj.location).to_track_quat('-Z','Y').to_euler()
lights=[]
for p,e,size,c in [((-2,-4,5),205,3,(1,.94,.86)),((3,-3,2),135,3.5,(.86,.94,1)),((1,3,4),165,3,(1,.98,.93))]:
 bpy.ops.object.light_add(type='AREA');o=bpy.context.object;o.data.color=c;lights.append((o,p,e,size))
def show(stage,mode):
 selected=[r for r in rigs if '-'+stage+'-' in r.name]
 selected=sorted(selected,key=lambda r:(0 if '-male-' in r.name else 1,r.name))
 for r in rigs:
  for child in r.children:child.hide_render=r not in selected or not child.name.endswith('__R0')
  for track in r.animation_data.nla_tracks:track.mute=True
 if mode=='motion':
  chosen=[selected[0],selected[2]]
  for r in selected:
   if r not in chosen:
    for child in r.children:child.hide_render=True
  selected=chosen
  for r in selected:
   for track in r.animation_data.nla_tracks:track.mute=track.name!=('idle_rest_breathing' if stage=='infant' else 'walk')
  sc.frame_set(13 if stage=='infant' else 8)
 else:sc.frame_set(1)
 if stage=='infant':
  gap=.40;center=Vector((0,0,.09));cam.location=(.30,-1.7,3.8);ortho=1.90 if mode=='group' else 1.06
 elif stage=='young-child':
  gap=.56;center=Vector((0,0,.46));cam.location=(.35,-5,1.30);ortho=2.68 if mode=='group' else 1.58
 else:
  gap=.72;center=Vector((0,0,.76));cam.location=(.5,-5,1.75);ortho=3.44 if mode=='group' else 2.25
 for i,r in enumerate(selected):r.location=((i-(len(selected)-1)*.5)*gap,0,0)
 aim(cam,center);cam.data.ortho_scale=ortho
 for ob,p,e,size in lights:
  scale=.55 if stage=='infant' else 1.0 if stage=='young-child' else 1.25
  ob.location=center+Vector(p)*scale;ob.data.energy=e*scale*scale;ob.data.size=size*scale;aim(ob,center)
 sc.render.filepath=str(out/(stage+'_'+mode+'.png'));sc.render.image_settings.file_format='PNG';sc.render.film_transparent=False
 bpy.ops.render.render(write_still=True)
 print('EARLY_LIFE_RENDER_OK',stage,mode,flush=True)
def same_scale():
 chosen=[next(r for r in rigs if '-'+stage+'-male-01__RIG' in r.name) for stage in ('infant','young-child','adolescent')]
 for r in rigs:
  for child in r.children:child.hide_render=r not in chosen or not child.name.endswith('__R0')
  for track in r.animation_data.nla_tracks:track.mute=True
 for i,r in enumerate(chosen):r.location=((i-1)*.84,0,0)
 chosen[0].rotation_euler.z=1.57079632679
 sc.frame_set(1);center=Vector((0,0,.73));cam.location=(.24,-5,2.0);aim(cam,center);cam.data.ortho_scale=3.04
 for ob,p,e,size in lights:ob.location=center+Vector(p);ob.data.energy=e;ob.data.size=size;aim(ob,center)
 sc.render.filepath=str(out/'same_world_scale.png');bpy.ops.render.render(write_still=True)
args=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else []
if 'scale-only' not in args:
 for stage in ('infant','young-child','adolescent'):
  show(stage,'group');show(stage,'motion')
same_scale()
