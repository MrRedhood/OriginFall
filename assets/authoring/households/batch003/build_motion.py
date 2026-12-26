"""Optional exterior art motions. No waste, flow, energy or service simulation."""
from pathlib import Path
import sys,math
src=Path(__file__).with_name('build_household.py').read_text().split('root=scene.collection;')[0]
exec(compile(src,'build_household.py','exec'),globals())
collection=bpy.data.collections.new('Optional household outdoor fixture motion');scene.collection.children.link(collection)
scene.render.fps=24;scene.frame_start=1;scene.frame_end=49
def meshbox(m,c,s,t):
 c=V(c);x,y,z=[w*.5 for w in s];p=[c+V(q) for q in ((-x,-y,-z),(x,-y,-z),(x,y,-z),(-x,y,-z),(-x,-y,z),(x,-y,z),(x,y,z),(-x,y,z))]
 for k in ((0,3,2,1),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)):m.face([p[j] for j in k],t)
def meshbeam(m,p,q,th,t):
 p,q=V(p),V(q);axis=(q-p).normalized();u=axis.cross(V((0,0,1)))
 if u.length<.1:u=axis.cross(V((0,1,0)))
 u.normalize();v=axis.cross(u);pts=[p+u*th/2*s+v*th/2*z for s,z in [(-1,-1),(1,-1),(1,1),(-1,1)]];end=[q+(x-p) for x in pts]
 for k in range(4):l=(k+1)%4;m.face([pts[k],pts[l],end[l],end[k]],t)
 m.face(list(reversed(pts)),t);m.face(end,t)
rigs=[]
for i in (2,4,7):
 n=DATA[i][0];aid=f'HUT-{n:06}';root=bpy.data.objects.new(aid+'_motion_root',None);collection.objects.link(root)
 b=create(i,'R0','clean',omit_moving=True).obj(aid+'_animated_base',collection,(0,0,0));b.parent=root
 W,H=DATA[i][3:5];m=Mesh(101087+i*211)
 if i==2:
  R=W*.45;h=H*.88;p=V((0,R*.81,h*.985))
  m.lathe((0,0,0),[(h*.965,R*1.01),(h*.992,R*1.045),(h*1.025,R*.96)],14,18,wobble=.01)
  m.tube([(-R*.24,0,h*1.022),(-R*.12,0,h*1.09),(R*.12,0,h*1.09),(R*.24,0,h*1.022)],[.021]*4,12,5)
  axis=0;angles=[0,-28,-28,0,0];title='Refuse_Lid_Visual_Cycle';name='moving_lid'
 elif i==4:
  X=W*.88;Y=W*.73;h=H*.80;z=.06;p=V((0,Y*.49,h+z))
  meshbox(m,(0,0,h+z),(X*1.045,Y*1.06,.073),5)
  meshbeam(m,(-X*.29,-Y*.21,h+z+.055),(X*.29,-Y*.21,h+z+.055),.055,6)
  axis=0;angles=[0,-32,-32,0,0];title='Compost_Lid_Visual_Cycle';name='moving_lid'
 else:
  X=W*.90;Y=W*.62;h=H*.76;z=.12;cy=-Y*.5-.023;cz=z+h*.5;R=h*.37;p=V((0,cy-.024,cz))
  # create in scene coordinates then convert to pivot-local
  for j in range(5):
   a=j*TAU/5;u=V((math.cos(a),0,math.sin(a)));v=V((-math.sin(a),0,math.cos(a)));m.face([p+u*R*.13-v*R*.08,p+u*R*.82-v*R*.11,p+u*R*.60+v*R*.16,p+u*R*.18+v*R*.06],12)
  axis=1;angles=[0,90,180,270,360];title='Window_Fan_Visual_Cycle';name='moving_rotor'
 m.v=[tuple(V(x)-p) for x in m.v];o=m.obj(aid+'_'+name,collection,p);o.parent=root;o.rotation_mode='XYZ'
 for frame,angle in zip([1,13,25,37,49],angles):
  o.rotation_euler[axis]=math.radians(angle);o.keyframe_insert(data_path='rotation_euler',frame=frame,index=axis)
 o.animation_data.action.name=title
 for fc in o.animation_data.action.fcurves:
  for kp in fc.keyframe_points:kp.interpolation='LINEAR'
 rigs.append((root,b,o))
scene.frame_set(1);bpy.ops.wm.save_as_mainfile(filepath=str(out/'Household_Waste_Vent_Motion_003.blend'),compress=True)
for ob in bpy.context.selected_objects:ob.select_set(False)
for rig in rigs:
 for ob in rig:ob.select_set(True)
bpy.context.view_layer.objects.active=rigs[0][0]
bpy.ops.export_scene.gltf(filepath=str(out/'Household_Waste_Vent_Motion_003.glb'),export_format='GLB',use_selection=True,export_apply=False,export_texcoords=True,export_normals=True,export_materials='EXPORT',export_animations=True,export_animation_mode='ACTIONS',export_yup=True,export_cameras=False)
world=scene.world;world.use_nodes=True;world.node_tree.nodes['Background'].inputs[0].default_value=(.54,.65,.76,1);world.node_tree.nodes['Background'].inputs[1].default_value=.9
def aim(o,p):o.rotation_euler=(V(p)-o.location).to_track_quat('-Z','Y').to_euler()
bpy.ops.object.light_add(type='SUN');sun=bpy.context.object;sun.data.energy=2.4;sun.rotation_euler=(.45,-.5,-.65)
bpy.ops.object.camera_add();cam=bpy.context.object;scene.camera=cam;cam.data.type='ORTHO';scene.render.engine='CYCLES';scene.cycles.samples=12;scene.cycles.use_denoising=False;scene.render.resolution_x=340;scene.render.resolution_y=340;scene.render.resolution_percentage=100;scene.render.image_settings.file_format='PNG';scene.render.film_transparent=True;scene.view_settings.view_transform='AgX'
for root,base,moving in rigs:
 for q in rigs:q[1].hide_render=True;q[2].hide_render=True
 base.hide_render=False;moving.hide_render=False
 if root.name.startswith('HUT-000101'):pt=V((0,0,.70));span=.90
 elif root.name.startswith('HUT-000108'):pt=V((0,0,.74));span=1.18
 else:pt=V((0,-.32,.34));span=.58
 cam.location=pt+V((span*.59,-span,span*.68));aim(cam,pt);cam.data.ortho_scale=span*1.28
 for frame in (1,13,25,37):
  scene.frame_set(frame);scene.render.filepath=str(out/f'{root.name}_{frame:02}.png');bpy.ops.render.render(write_still=True)
print('HOUSEHOLD_MOTION_EXPORTED')
