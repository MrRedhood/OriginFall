"""Reopen exact editable source; validate age-specific rigs, actual deformed vertices and sampled garment clearance."""
import bpy,math,json
from mathutils.bvhtree import BVHTree
from pathlib import Path
root=Path(__file__).resolve().parents[3];manifest=json.loads((root/'docs/assets/citizen_human_early_life_registry.json').read_text())
bpy.ops.wm.open_mainfile(filepath=str(root/'assets/blender/citizens/SPC-000001-early-life.blend'))
checks=0;deformed=0;max_stretch=0.;garment_samples=0;overlaps=0
def ck(ok,msg):
 global checks
 assert ok,msg
 checks+=1
for row in manifest['records']:
 rig=bpy.data.objects[row['rig_node']]
 infant=row['stage']=='infant'
 ck(rig.type=='ARMATURE' and len(rig.data.bones)==(6 if infant else 18),'actual age-specific rig')
 ck({t.name for t in rig.animation_data.nla_tracks}==set(row['clips']),'exact source clip names')
 if infant:
  ck(row['visual_dimensions_m'][1]>row['visual_dimensions_m'][2]*3.3,'actual supine geometry')
  ck('walk' not in row['clips'] and set(row['bones'])=={'root','pelvis','spine','chest','neck','head'},'resting infant rig only')
 else:
  ratio=(rig.data.bones['head'].tail_local.z-rig.data.bones['head'].head_local.z)/row['height_m']
  ck((.185<ratio<.23) if row['stage']=='young-child' else (.14<ratio<.18),'age-specific head/body ratio, not adult rescale')
  hip=rig.data.bones['thigh.L'].head_local.z/row['height_m']
  ck((.39<hip<.43) if row['stage']=='young-child' else (.44<hip<.47),'age-specific limb proportion')
 for k,name in enumerate(row['lod_nodes']):
  ob=bpy.data.objects[name];ob.hide_viewport=False
  ck(ob.parent==rig and ob.type=='MESH' and any(x.type=='ARMATURE' and x.object==rig for x in ob.modifiers),'actual skinned source role')
  ob.data.calc_loop_triangles();ck(len(ob.data.loop_triangles)==row['triangles'][k],'exact source triangles')
  ck(all(abs(sum(g.weight for g in v.groups)-1)<.008 for v in ob.data.vertices),'normalized source weights')
  ck(sum(len(v.groups)>1 for v in ob.data.vertices)==row['blended_weight_vertices'][k],'actual soft blended joints')
  ck(len(ob.data.uv_layers)==1,'actual UV')
  images={node.image for mat in ob.data.materials for node in mat.node_tree.nodes if node.type=='TEX_IMAGE'}
  ck(all(i.packed_file and tuple(i.size)==(128,128) and min(list(i.pixels[:8192])[2::4])>.8 for i in images),'actual packed original micro-normal pixels')
  sc=bpy.context.scene
  for tr in rig.animation_data.nla_tracks:tr.mute=tr.name!=('idle_rest_breathing' if infant else 'walk')
  def pose(frame):
   sc.frame_set(frame);bpy.context.view_layer.update();dep=bpy.context.evaluated_depsgraph_get();ev=ob.evaluated_get(dep);me=ev.to_mesh()
   vs=[v.co.copy() for v in me.vertices];ev.to_mesh_clear();return vs
  a=pose(1);b=pose(25 if infant else (10 if row['stage']=='young-child' else 8))
  ck(len(a)==len(b)==len(ob.data.vertices),'evaluated topology stable')
  ck(all(math.isfinite(x) for v in b for x in v),'finite evaluated mesh')
  moved=sum((x-y).length>.00012 for x,y in zip(a,b));ck(moved>10,'actual evaluated age-appropriate motion');deformed+=moved
  stretch=[]
  for edge in ob.data.edges:
   i,j=edge.vertices
   if len(ob.data.vertices[i].groups)<2 and len(ob.data.vertices[j].groups)<2:continue
   d0=(a[i]-a[j]).length;d1=(b[i]-b[j]).length
   if d0>.001:stretch.append(d1/d0)
  ck(bool(stretch) and max(stretch)<3.0 and min(stretch)>.1,'bounded joint deformation')
  max_stretch=max(max_stretch,max(stretch))
  if infant:
   ck(max(abs(b[i].z-a[i].z) for i in range(len(a)))<.012,'rest breathing bounded, no vertical displacement')
  elif k==0:
   frames=[1,10,19,28,37] if row['stage']=='young-child' else [1,8,15,22,29]
   for frame in frames:
    sc.frame_set(frame);bpy.context.view_layer.update();dep=bpy.context.evaluated_depsgraph_get();ev=ob.evaluated_get(dep);me=ev.to_mesh();vs=[v.co.copy() for v in me.vertices]
    h=max(v.z for v in vs);cloth=[tuple(f.vertices) for f in me.polygons if f.material_index in (0,9) and f.center.z>h*.28];pants=[tuple(f.vertices) for f in me.polygons if f.material_index==3 and f.center.z>h*.28]
    aa=BVHTree.FromPolygons(vs,cloth,all_triangles=False);bb=BVHTree.FromPolygons(vs,pants,all_triangles=False);count=len(aa.overlap(bb));ev.to_mesh_clear();garment_samples+=1;overlaps+=count
    ck(count==0,f'visible tunic/trouser clearance {row["id"]} frame={frame}, overlaps={count}')
  ob.hide_viewport=k==1
 print('EARLY_LIFE_SOURCE_ACTOR',row['id'],flush=True)
print('EARLY_LIFE_SOURCE_QA_OK',checks,'checks; moved vertices',deformed,'max sampled joint stretch',round(max_stretch,4),'garment poses',garment_samples,'intersections',overlaps,flush=True)
