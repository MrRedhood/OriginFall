"""Transfer original adult pig rest rig and 15 exact animation actions to clean re-sculpted mesh.
Nearest high-quality weighted source triangle interpolation; no new rest pose or synthetic clip.
"""
import bpy,sys,json,hashlib,numpy as np
from pathlib import Path
from mathutils import Vector
from mathutils.bvhtree import BVHTree
ROOT=Path(__file__).resolve().parents[1];sys.path.insert(0,str(ROOT));from refine_mammals import render,rest,tracks,sha
D=ROOT/'pig_rebuild';out=D/'final';out.mkdir(exist_ok=True);aid='PAN-000053';src=ROOT.parent/'priority_animals/pig/rigged/Pig_rigged.blend';old_glb=src.parent/'Pig_mobile.glb';baked=D/'baked/Pig_baked.blend'
bpy.ops.wm.open_mainfile(filepath=str(src));rig=next(o for o in bpy.context.scene.objects if o.type=='ARMATURE');rest(rig);hq=bpy.data.objects[aid+'_HQ'];original_actions=[t.name for t in tracks(rig)];original_bones=[b.name for b in rig.data.bones]
for tier in ['R0','R1']:
 old=bpy.data.objects[aid+'_'+tier];render(old,rig,out/(tier+'_before.png'));old.name=aid+'_'+tier+'_ORIGINAL_UNUSED'
# BVH in original bind/object coordinates with original high-detail weights.
hq.data.calc_loop_triangles();pts=[v.co.copy() for v in hq.data.vertices];tris=[tuple(t.vertices) for t in hq.data.loop_triangles];bvh=BVHTree.FromPolygons(pts,tris,all_triangles=True);groups={g.index:g.name for g in hq.vertex_groups}
with bpy.data.libraries.load(str(baked),link=False) as (source,target):target.objects=[aid+'_R0',aid+'_R1']
new={};reports={}
for obj in target.objects:
 assert obj is not None;name=obj.name;tier='R0' if name.startswith(aid+'_R0') else 'R1';obj.name=aid+'_'+tier;bpy.context.collection.objects.link(obj);obj.hide_set(False);obj.hide_render=False
 # Remove sculpt-only region groups after using their UV landmarks inherent in new texture.
 for g in list(obj.vertex_groups):obj.vertex_groups.remove(g)
 for bn in original_bones:obj.vertex_groups.new(name=bn)
 distances=[]
 for v in obj.data.vertices:
  q,no,idx,dist=bvh.find_nearest(v.co);assert idx is not None;distances.append(float(dist));a,b,c=[pts[i] for i in tris[idx]];u=b-a;w=c-a;r=q-a;den=u.dot(u)*w.dot(w)-u.dot(w)**2
  if abs(den)<1e-15:bary=[1.,0.,0.]
  else:
   vv=(r.dot(u)*w.dot(w)-r.dot(w)*u.dot(w))/den;ww=(r.dot(w)*u.dot(u)-r.dot(u)*u.dot(w))/den;bary=[1-vv-ww,vv,ww]
  combined={}
  for vi,f in zip(tris[idx],bary):
   for g in hq.data.vertices[vi].groups:
    bn=groups[g.group];combined[bn]=combined.get(bn,0.)+max(0.,f)*g.weight
  best=sorted(combined.items(),key=lambda x:-x[1])[:4];total=sum(w for _,w in best);assert total>0
  for bn,w in best:
   if w>0:obj.vertex_groups[bn].add([v.index],w/total,'REPLACE')
 obj.parent=rig;mod=obj.modifiers.new('Transferred original anatomical rest rig','ARMATURE');mod.object=rig
 before=[len(obj.data.vertices),len(obj.data.edges),len(obj.data.polygons)];fixed=obj.data.validate(verbose=False,clean_customdata=False);obj.data.update();assert not obj.data.validate(verbose=False,clean_customdata=False);obj.data.calc_loop_triangles();tri=len(obj.data.loop_triangles)
 assert tri<=(1500 if tier=='R0' else 500),(tier,tri)
 assert max(distances)<.12,(tier,max(distances));reports[tier]={'triangles':tri,'vertices':len(obj.data.vertices),'nearest_original_HQ_surface_m':{'mean':float(np.mean(distances)),'max':max(distances),'p95':float(np.quantile(distances,.95))},'preexisting_invalid_polygon_cleanup':{'required':fixed,'before_counts':before,'after_counts':[len(obj.data.vertices),len(obj.data.edges),len(obj.data.polygons)]}}
 new[tier]=obj;render(obj,rig,out/(tier+'_after.png'))
render(new['R0'],rig,out/'walk_after.png',pose='walk')
for obj in list(bpy.context.scene.objects):
 if obj not in [rig,*new.values()]:bpy.data.objects.remove(obj,do_unlink=True)
for _ in range(4):
 for seq in [bpy.data.meshes,bpy.data.materials,bpy.data.images]:
  for item in list(seq):
   if item.users==0:seq.remove(item)
for tier,obj in new.items():obj.hide_set(tier!='R0');obj.hide_render=False
rig['refinement']='Clean original domestic pig re-sculpt: remove inherited wild-boar ridge, preserve exact original rest skeleton and every action; nearest original HQ source skin transfer';rig['source_scope']='Android editable R0/R1; original full master retained independently'
rest(rig);bpy.context.preferences.filepaths.save_version=0;blend=out/'Pig_REFINED_MOBILE_EDITABLE.blend';bpy.ops.wm.save_as_mainfile(filepath=str(blend),compress=True)
bpy.ops.object.select_all(action='DESELECT')
for obj in [rig,*new.values()]:obj.hide_set(False);obj.select_set(True)
for tr in tracks(rig):tr.mute=False
glb=out/'Pig_Refined_mobile.glb';bpy.ops.export_scene.gltf(filepath=str(glb),use_selection=True,export_format='GLB',export_animations=True,export_animation_mode='NLA_TRACKS',export_extras=True)
record={'id':aid,'name':'Pig','kind':'pig','new_mesh_from_original_sculpt':True,'original_source_sha256':sha(src),'original_runtime_sha256':sha(old_glb),'original_runtime_path':str(old_glb),'source':str(blend),'source_sha256':sha(blend),'runtime':str(glb),'runtime_sha256':sha(glb),'lods':reports,'bones':original_bones,'clips':original_actions,'scope':'New clean re-sculpt from the actual original domestic pig, removing ridge geometry and rebaking original new color/normal; exact old rest skeleton and 15 old actions. Skin transferred from original HQ triangles with bounded nearest distance, new topology, not identical original weights. No device benchmark.'}
(out/'authoring.json').write_text(json.dumps(record,indent=2));print('CLEAN_PIG_REBUILD',reports,flush=True)
