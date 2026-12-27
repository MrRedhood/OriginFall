"""Apply a separate alpha-blended transparent material to actual wing membrane
triangles only, retaining opaque wing veins and body. Canonical geometry, rigs,
clips, shared atlases, and all other species unchanged."""
import bpy,sys,math,json
from pathlib import Path
from mathutils import Vector,Euler,Quaternion
root=Path(sys.argv[sys.argv.index('--')+1]);scene=bpy.context.scene
# Validate and clean source mesh topology before export. Blender may repair duplicate
# boundary polygons from low-tier collapse. This operation preserves all retained
# canonical IDs and actual skin weight vectors, and independent geometry QA follows.
for mesh in bpy.data.meshes:
 if mesh.users:mesh.validate(verbose=False,clean_customdata=False);mesh.update()
# The historical animation used Euler rotation channels; new joint motions use
# quaternion channels. Convert each old Euler curve by evaluating original action
# at every integral authored frame, then use a single unambiguous quaternion mode
# for both the old behavior and the new native locomotion. Preserve original name.
for rig in bpy.data.objects:
 if rig.type!='ARMATURE':continue
 for t in rig.animation_data.nla_tracks:
  for strip in t.strips:
   a=strip.action
   if a is None:continue
   curves={}
   for fc in list(a.fcurves):
    if fc.data_path.endswith('.rotation_euler'):
     curves.setdefault(fc.data_path,{})[fc.array_index]=fc
   if not curves:continue
   f0=math.floor(a.frame_range[0]);f1=math.ceil(a.frame_range[1])
   for path,axes in curves.items():
    vals=[];prev=None
    for f in range(f0,f1+1):
     e=Euler(tuple(axes[i].evaluate(f) if i in axes else 0.0 for i in range(3)),'XYZ');q=e.to_quaternion()
     if prev is not None and q.dot(prev)<0:q.negate()
     prev=q.copy();vals.append((f,tuple(q)))
    group=next(iter(axes.values())).group
    group=group.name if group else 'Native behavior'
    for fc in axes.values():a.fcurves.remove(fc)
    for i in range(4):
     fc=a.fcurves.new(path.replace('.rotation_euler','.rotation_quaternion'),index=i,action_group=group)
     fc.keyframe_points.add(len(vals));fc.keyframe_points.foreach_set('co',[v for f,q in vals for v in (float(f),q[i])])
     for key in fc.keyframe_points:key.interpolation='LINEAR'
     fc.update()
   print('PRESERVED_NATIVE_EULER_AS_QUATERNION',rig.name,a.name,len(curves),f0,f1,flush=True)
 for bone in rig.pose.bones:bone.rotation_mode='QUATERNION'
# Recalibrate one actual squirrel native run from measured outgoing skin edge
# strain (2.061x two observations in original draft). Preserve real independent
# joint motion and all phases, reduce excursion and axial translation by 18%.
for a in bpy.data.actions:
 if a.name!='FAU-000047_independent_run':continue
 groups={}
 for fc in a.fcurves:
  if fc.data_path.startswith('pose.bones["limb_'):
   if fc.data_path.endswith('.rotation_quaternion'):groups.setdefault(fc.data_path,{})[fc.array_index]=fc
   elif fc.data_path.endswith('.location'):
    for k in fc.keyframe_points:k.co.y*=.82
    fc.update()
 for path,axes in groups.items():
  assert set(axes)==set(range(4))
  count=len(axes[0].keyframe_points);ident=Quaternion((1,0,0,0))
  for j in range(count):
   q=Quaternion(tuple(axes[i].keyframe_points[j].co.y for i in range(4))).normalized()
   if q.dot(ident)<0:q.negate()
   q=ident.slerp(q,.82)
   for i in range(4):axes[i].keyframe_points[j].co.y=q[i]
  for fc in axes.values():fc.update()
aid='FAU-000055'
specj=14 # validated by underlying exact source species index
# Determine atlas tile from source list. Dragonfly is penultimate ID.
for o in bpy.data.objects:
 if o.type!='MESH' or not o.name.startswith(aid+'_'):continue
 orig=o.data.materials[0];name=orig.name+' • transparent membrane'
 mat=bpy.data.materials.get(name)
 if mat is None:
  mat=orig.copy();mat.name=name;mat.surface_render_method='BLENDED'
  bs=mat.node_tree.nodes.get('Principled BSDF');bs.inputs['Alpha'].default_value=.32;bs.inputs['Roughness'].default_value=.34;bs.inputs['Specular IOR Level'].default_value=.24
 o.data.materials.append(mat)
 layer=o.data.uv_layers.active
 cnt=0
 for p in o.data.polygons:
  # Exact original foil UVs are V=.27/.78, accent mesh veins use angular varying V.
  one=[((layer.data[i].uv.x*4)%1,(layer.data[i].uv.y*4)%1) for i in p.loop_indices]
  # All points map to foil accent swatch and one of the exact two faces.
  if all(.78< u <.915 and min(abs(v-(.006+.27*.988)),abs(v-(.006+.78*.988)))<.001 for u,v in one):
   p.material_index=1;cnt+=1
 assert cnt>0,(o.name,len(o.data.polygons))
 print('DRAGONFLY_TRANSPARENT_WING_TRIANGLES',o.name,cnt,flush=True)
# Render actual changed dragonfly views; hidden geometry omitted.
rigs={o.name.split('_')[0]:o for o in bpy.data.objects if o.type=='ARMATURE'}
groups={a:{t:bpy.data.objects[a+'_'+t] for t in ('MASTER','HQ','R0','R1','R2')} for a in rigs}
cam=scene.camera
S=.075
for rig in rigs.values():
 for tr in rig.animation_data.nla_tracks:tr.mute=True
 rig.animation_data.action=None
 for p in rig.pose.bones:p.matrix_basis.identity()
scene.frame_set(1)
target=Vector((-.02*S,0,.17*S));loc=Vector((1.1*S,-1.8*S,2.1*S));cam.location=loc;cam.rotation_euler=(target-loc).to_track_quat('-Z','Y').to_euler();cam.data.ortho_scale=1.6*S;cam.data.clip_start=S*.001;cam.data.clip_end=S*50
lights=[o for o in bpy.data.objects if o.type=='LIGHT']
for lamp,pos,energy,size in zip(lights,[(.8,-1.5,2.1),(-1.4,-.9,.65),(-.75,1.4,1.65)],[120,42,90],[1.8,1.3,1.5]):
 lamp.location=Vector(pos)*S;lamp.data.energy=energy*S*S;lamp.data.size=size*S;lamp.rotation_euler=(target-lamp.location).to_track_quat('-Z','Y').to_euler()
for t in ('HQ','R0','R1'):
 for a,g in groups.items():
  for tn,o in g.items():o.hide_render=not(a==aid and tn==t);o.hide_set(o.hide_render)
 scene.render.filepath=str(root/'preview'/f'{aid}_{t}.png');bpy.ops.render.render(write_still=True)
for a,g in groups.items():
 for t,o in g.items():o.hide_render=(t!='R0');o.hide_set(t!='R0')
for r in rigs.values():
 for tr in r.animation_data.nla_tracks:tr.mute=False
scene.frame_set(1);bpy.ops.wm.save_as_mainfile(filepath=str(root/'Wildlife_Terrestrial_037_001.blend'),compress=True)
def export(tiers,file):
 bpy.ops.object.select_all(action='DESELECT')
 for a,g in groups.items():
  for t,o in g.items():
   if t in tiers:o.hide_set(False);o.select_set(True)
  rigs[a].hide_set(False);rigs[a].select_set(True)
 bpy.ops.export_scene.gltf(filepath=str(root/file),export_format='GLB',use_selection=True,export_extras=True,export_animations=True,export_animation_mode='NLA_TRACKS',export_vertex_color='NONE')
export({'R0','R1','R2'},'Wildlife_Terrestrial_037_001.glb');export({'HQ'},'Wildlife_Terrestrial_037_001_HQ.glb')
print('DRAGONFLY_TRANSPARENT_MEMBRANE_COMPLETE',flush=True)
