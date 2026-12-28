"""Blender close-tier refinement of exact three existing animated wildlife meshes.
Original R0/R1 and source clips are not edited; candidate mesh only is exported for graft.
"""
import bpy,json,pathlib,math,sys,bmesh
from mathutils import Vector
root=pathlib.Path(__file__).resolve().parents[4]
baseline=pathlib.Path(sys.argv[sys.argv.index('--')+1])
ids=['FAU-000029','FAU-000030','FAU-000031']
registry=json.loads((baseline/'world_generation/game/data/animal_animation_bindings.json').read_text())['animals']
def G(x,c,w):return math.exp(-((x-c)/w)**2)
for aid in ids:
 bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
 r=registry[aid];bpy.ops.import_scene.gltf(filepath=str(baseline/r['repository_path']))
 o=bpy.data.objects[r['mesh']];rig=next(x for x in bpy.context.scene.objects if x.type=='ARMATURE')
 # Retain actual imported action data on the editable rig; clear only active
 # action while editing bind-space geometry. Candidate export does not touch clips.
 old_act=rig.animation_data.action if rig.animation_data else None
 if rig.animation_data:rig.animation_data.action=None
 rig.data.pose_position='REST'
 c=o.copy();c.data=o.data.copy();bpy.context.collection.objects.link(c);c.name=aid+'_R0C';c.data.name=c.name
 bpy.ops.object.select_all(action='DESELECT');c.select_set(True);bpy.context.view_layer.objects.active=c
 # Merge coincident UV-seam vertices while preserving loop UV chart values.
 # Existing mobile mesh skin groups are interpolated by Blender subdivision.
 bpy.ops.object.mode_set(mode='EDIT');bpy.ops.mesh.select_all(action='SELECT');bpy.ops.mesh.remove_doubles(threshold=.000002);bpy.ops.object.mode_set(mode='OBJECT')
 mod=c.modifiers.new('Anatomical subdivision','SUBSURF');mod.subdivision_type='CATMULL_CLARK';mod.levels=1;mod.render_levels=1;mod.uv_smooth='PRESERVE_BOUNDARIES'
 # Move before skinning to refine bind geometry.
 while list(c.modifiers).index(mod)>0:bpy.ops.object.modifier_move_up(modifier=mod.name)
 bpy.ops.object.modifier_apply(modifier=mod.name)
 # Gentle species-specific sculpt passes, not universal rescaling. Retain paws,
 # ears and antlers at existing rig pivots. World local coords x width, y length,z up.
 # Import coordinates are already the canonical metre coordinate frame.
 for v in c.data.vertices:
  x,y,z=v.co
  if aid=='FAU-000029':
   # Heavier shoulder and neck crest, subtle flank and cheek definition.
   w=G(y,-.24,.36)*G(z,.67,.20);v.co.x=x*(1+.075*w);v.co.z=z+.028*G(y,-.30,.30)*G(z,.84,.12)-.012*G(y,.48,.23)*G(z,.77,.15)
   v.co.x*=1-.045*G(y,-.78,.20)*G(z,.36,.13)
  elif aid=='FAU-000030':
   # Soft shoulder/chest musculature and flank taper; leave antlers/hooves unchanged.
   v.co.x=x*(1+.055*G(y,-.32,.23)*G(z,1.05,.23)-.035*G(y,.10,.30)*G(z,1.18,.25))
   v.co.z=z+.014*G(y,-.25,.25)*G(z,1.36,.12)
  elif aid=='FAU-000031':
   # Rounded hock and cheek, slightly clearer shoulder transition. Preserve ear tips.
   v.co.x=x*(1+.055*G(y,.10,.08)*G(z,.15,.055)+.045*G(y,-.17,.06)*G(z,.15,.040))
   v.co.z=z+.0045*G(y,-.11,.07)*G(z,.21,.035)
 for p in c.data.polygons:p.use_smooth=True
 c.data.update();c.data.calc_loop_triangles()
 # Four skin influences per vertex are enforced by glTF exporter.
 print('REFINED',aid,'tris',len(c.data.loop_triangles),'matrix',c.matrix_world,flush=True)
 assert 1800<len(c.data.loop_triangles)<=10000
 # Remove other imported meshes from source only after clone is complete.
 for ob in list(bpy.context.scene.objects):
  if ob.type=='MESH' and ob!=c:bpy.data.objects.remove(ob,do_unlink=True)
 bpy.ops.object.select_all(action='DESELECT');c.select_set(True);rig.select_set(True);bpy.context.view_layer.objects.active=c
 bpy.ops.export_scene.gltf(filepath=str(root/'qa'/f'{aid}_candidate.glb'),export_format='GLB',use_selection=True,export_animations=False,export_skins=True,export_all_influences=False,export_apply=False)
 rig.data.pose_position='POSE'
 if old_act is not None:
  rig.animation_data_create();rig.animation_data.action=old_act
 # Keep original imported actions available in editable source; final runtime
 # animation chunks are preserved bit-for-bit from the existing mobile GLB.
 bpy.ops.file.pack_all()
 bpy.ops.wm.save_as_mainfile(filepath=str(root/'qa'/f'{aid}_CLOSE_REFINED.blend'))
