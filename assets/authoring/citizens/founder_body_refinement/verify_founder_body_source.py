"""Actual source reopening, exact untouched face, and clothed source pose integrity."""
import bpy,sys,pathlib,json,hashlib,math,collections
from mathutils import Vector
from mathutils.bvhtree import BVHTree
ROOT=pathlib.Path(__file__).resolve().parents[4];base=pathlib.Path(sys.argv[sys.argv.index('--')+1])
m=json.loads((ROOT/'docs/assets/founder_body_refinement_manifest.json').read_text());checks=0
def ck(x,msg):
 global checks
 assert x,msg
 checks+=1
def load(path,aid):
 bpy.ops.wm.open_mainfile(filepath=str(path));ob=bpy.data.objects[aid+'__R0'];rig=next(o for o in bpy.context.scene.objects if o.type=='ARMATURE');return ob,rig
def head_snapshot(ob):
 me=ob.data;uv=me.uv_layers.active;polys=[p for p in me.polygons if p.material_index==11]
 verts={i:tuple(me.vertices[i].co) for p in polys for i in p.vertices}
 coords={i:tuple(uv.data[i].uv) for p in polys for i in p.loop_indices}
 weights={i:tuple((g.group,float(g.weight)) for g in me.vertices[i].groups) for i in verts}
 tex={n.image.name:hashlib.sha256(n.image.packed_file.data).hexdigest() for n in me.materials[11].node_tree.nodes if n.type=='TEX_IMAGE'}
 return verts,coords,weights,tex
def component(me):
 valid=[p.index for p in me.polygons if p.material_index in (0,9)];refs=collections.defaultdict(list)
 for i in valid:
  for v in me.polygons[i].vertices:refs[v].append(i)
 comps=[];seen=set()
 for i in valid:
  if i in seen:continue
  st=[i];seen.add(i);c=[]
  while st:
   k=st.pop();c.append(k)
   for v in me.polygons[k].vertices:
    for q in refs[v]:
     if q not in seen:seen.add(q);st.append(q)
  comps.append(c)
 return set(max(comps,key=len))
def pose_diagnostics(ob,rig):
 rig.data.pose_position='REST';scene=bpy.context.scene;scene.frame_set(1);bpy.context.view_layer.update()
 me=ob.data;comp=component(me);edges={tuple(sorted((p.vertices[i],p.vertices[(i+1)%len(p.vertices)]))) for j in comp for p in [me.polygons[j]] for i in range(len(p.vertices))}
 rest={e:(me.vertices[e[0]].co-me.vertices[e[1]].co).length for e in edges}
 ck(len(comp)>650,'connected major garment')
 ck(len(edges)>1000,'large connected garment edge network')
 rig.data.pose_position='POSE';out=[]
 samples=[('walk',frame) for frame in range(1,26)]+[('idle',frame) for frame in (1,7,13,19,25)]
 for clip,frame in samples:
  for t in rig.animation_data.nla_tracks:t.mute=t.name!=clip
  scene.frame_set(frame);bpy.context.view_layer.update();dep=bpy.context.evaluated_depsgraph_get();ev=ob.evaluated_get(dep);mesh=ev.to_mesh();mesh.calc_loop_triangles()
  vs=[v.co.copy() for v in mesh.vertices];ck(all(math.isfinite(x) for v in vs for x in v),'finite eval poses')
  tris=[tuple(tr.vertices) for tr in mesh.loop_triangles if tr.polygon_index in comp]
  tree=BVHTree.FromPolygons(vs,tris,all_triangles=True)
  sets=[set(tr) for tr in tris]
  inter=sum(1 for i,j in tree.overlap(tree) if i<j and not sets[i].intersection(sets[j]))
  h=max(v.z for v in vs)
  cloth=[tuple(p.vertices) for p in mesh.polygons if p.material_index in (0,9) and p.center.z>h*.28]
  pants=[tuple(p.vertices) for p in mesh.polygons if p.material_index==3 and p.center.z>h*.28]
  tc=BVHTree.FromPolygons(vs,cloth,all_triangles=False);tp=BVHTree.FromPolygons(vs,pants,all_triangles=False)
  clothpants=len(tc.overlap(tp))
  ratios=sorted((vs[a]-vs[b]).length/l for (a,b),l in rest.items() if l>.0015)
  ck(bool(ratios),'valid edge diagnostic')
  p99=ratios[int(.99*(len(ratios)-1))];peak=max(ratios)
  out.append({'clip':clip,'frame':frame,'nonadjacent_garment_triangle_overlaps':inter,'tunic_trouser_overlaps':clothpants,'edge_stretch_p99':p99,'edge_stretch_max':peak})
  ev.to_mesh_clear()
 return out
report=[]
for row in m['records']:
 aid=row['id'];before,rig=load(base/row['baseline_face_source'],aid);h=head_snapshot(before)
 bones=[(b.name,tuple(b.head_local),tuple(b.tail_local)) for b in rig.data.bones];pre=pose_diagnostics(before,rig)
 after,rig=load(ROOT/row['source'],aid);ck(head_snapshot(after)==h,aid+' exact source face geometry UV weights and packed maps')
 ck([(b.name,tuple(b.head_local),tuple(b.tail_local)) for b in rig.data.bones]==bones,aid+' exact source rig')
 ck(len(after.data.materials)==12,aid+' unchanged source material slots')
 tex={}
 for idx in (0,3,9):
  mat=after.data.materials[idx];ck(mat.name in row['body_cloth_materials'],aid+' new close textile')
  for kind,node in [('albedo','Woven albedo'),('normal','Woven relief')]:
   im=mat.node_tree.nodes[node].image;ck(im is not None and im.packed_file and tuple(im.size)==(256,256),aid+' editable packed woven map')
   tex[kind]=hashlib.sha256(im.packed_file.data).hexdigest()
 ck(tex=={v['kind']:v['sha256'] for v in row['body_cloth_maps']},aid+' exact packed new map SHA')
 post=pose_diagnostics(after,rig)
 # No new non-adjacent triangle overlap in connected tunic relative to
 # source face-pass model at representative native walk frames.
 for a,b in zip(pre,post):
  ck(b['nonadjacent_garment_triangle_overlaps']==0,f"{aid} garment self overlap {a} -> {b}")
  ck(b['tunic_trouser_overlaps']==0,f"{aid} tunic/trouser overlap {a} -> {b}")
  ck(b['edge_stretch_p99']<=max(a['edge_stretch_p99']*1.12,1.40),aid+' p99 connected edge stretch')
  ck(b['edge_stretch_max']<=max(a['edge_stretch_max']*1.18,2.4),aid+' max connected edge stretch')
 report.append({'id':aid,'baseline':pre,'refined':post});print('BODY_SOURCE_POSE',aid,'baseline overlaps',sum(v['nonadjacent_garment_triangle_overlaps'] for v in pre),'final overlaps',sum(v['nonadjacent_garment_triangle_overlaps'] for v in post),'tunic/trouser',sum(v['tunic_trouser_overlaps'] for v in post),'poses',len(post),'max_edge_ratio',max(v['edge_stretch_max'] for v in post),flush=True)
(ROOT/'qa/body_source_pose_report.json').write_text(json.dumps({'checks':checks,'records':report},indent=2)+'\n')
print('BODY_SOURCE_POSE_QA',checks,'checks',flush=True)
