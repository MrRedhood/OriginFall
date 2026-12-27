import bpy as b,sys,json,itertools
from pathlib import Path
from mathutils import Vector
p=Path(b.data.filepath).parent
records=json.loads((p/'manifest.json').read_text())['records']
s=b.context.scene
objects=[o for o in b.data.objects if o.type=='MESH']
masters=[o for o in objects if o.name.endswith('_MASTER')]
assert len(masters)==10 and len(objects)==70
assert all(i.packed_file for i in b.data.images if i.type=='IMAGE' and i.source=='FILE')
for o,t in itertools.combinations(masters,2):
 assert any(abs(o.location[i]-t.location[i])>max(o.dimensions[i],t.dimensions[i]) for i in range(2))
for o in objects:o.hide_render=True;o.hide_set(False)
s.world.use_nodes=True
bg=s.world.node_tree.nodes['Background'];bg.inputs[0].default_value=(.54,.64,.78,1);bg.inputs[1].default_value=.81
b.ops.mesh.primitive_plane_add(size=400,location=(0,0,-.01));ground=b.context.object
mat=b.data.materials.new('Preview only');mat.diffuse_color=(.16,.19,.185,1);ground.data.materials.append(mat)
b.ops.object.light_add(type='SUN');sun=b.context.object;sun.data.energy=2.85;sun.data.angle=.09;sun.rotation_euler=(.63,-.45,.68)
b.ops.object.camera_add();cam=b.context.object;s.camera=cam;cam.data.type='ORTHO'
cam.location=(72,-96,66);cam.rotation_euler=(-cam.location).to_track_quat('-Z','Y').to_euler()
s.render.engine='CYCLES';s.cycles.use_denoising=False;s.cycles.max_bounces=1;s.render.image_settings.compression=8;s.render.use_persistent_data=True
s.render.resolution_percentage=100;s.render.image_settings.file_format='PNG';s.render.image_settings.color_mode='RGBA'
s.view_settings.view_transform='AgX'
cam.data.ortho_scale=50
right=Vector((.8,.6,0));far=Vector((-.6,.8,0))
for part in ['MASTER','R0','R1','R2','frame','damaged','ruined','map']:
 icon=part=='map';ground.hide_render=icon;s.render.film_transparent=icon
 size=128 if icon else 320 if part in ('MASTER','R0') else 180
 s.render.resolution_x=size*5;s.render.resolution_y=size*2;s.cycles.samples=3 if part=='MASTER' else 2 if part in ('R0','map') else 1
 shown=[]
 for i,r in enumerate(records):
  o=b.data.objects[r['id']+'_'+('R0' if icon else part)]
  master=b.data.objects[r['id']+'_MASTER']
  # Fit the projected bounds, preserving uniform scale and proportions across tiers.
  bb=[Vector(x) for x in master.bound_box]
  uv=[(v.dot(right),v.dot(far)*.481919+v.z*.876216) for v in bb]
  lo,bt=map(min,zip(*uv));hi,top=map(max,zip(*uv))
  factor=8.5/max(hi-lo,top-bt)
  o.scale=(factor,)*3
  o.location=right*((i%5-2)*10-(hi+lo)*.5*factor)+far*(((.5-i//5)*10-(top+bt)*.5*factor)/.481919)
  o.hide_render=False;shown.append(o)
 s.render.filepath=str(p/(part+'.png'));b.ops.render.render(write_still=True)
 for o in shown:o.hide_render=True
print('PASS GALLERY 10')
