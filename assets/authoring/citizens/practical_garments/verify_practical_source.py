"""Real Blender source diagnostics on original and fitted woven garments."""
import bpy,sys,pathlib,json,hashlib,math,collections
from mathutils import Vector
from mathutils.bvhtree import BVHTree
args=sys.argv[sys.argv.index('--')+1:];base=pathlib.Path(args[0]);strict=True
sys.path.insert(0,str(pathlib.Path(__file__).resolve().parent));from garment_specs import SPECS,OUT,QA
R={r['id']:r for p in ['docs/assets/citizen_hominins_registry.json','docs/assets/citizen_human_elders_registry.json'] for r in json.loads((base/p).read_text())['records']}
checks=0
def ck(c,why):
 global checks
 assert c,why;checks+=1
def load(p,aid):
 bpy.ops.wm.open_mainfile(filepath=str(p));o=bpy.data.objects[aid+'__R0'];return o,o.parent
def component(me):
 valid=[p.index for p in me.polygons if p.material_index in (0,9)];refs=collections.defaultdict(list)
 for i in valid:
  for v in me.polygons[i].vertices:refs[v].append(i)
 comps=[];seen=set()
 for i in valid:
  if i in seen:continue
  st=[i];seen.add(i);c=[]
  while st:
   j=st.pop();c.append(j)
   for v in me.polygons[j].vertices:
    for q in refs[v]:
     if q not in seen:seen.add(q);st.append(q)
  comps.append(c)
 return set(max(comps,key=len))
def snapshot(o,indices=None):
 me=o.data
 if indices is None:indices=range(len(me.vertices))
 return [(tuple(me.vertices[i].co),tuple((g.group,float(g.weight)) for g in me.vertices[i].groups)) for i in indices]
def diagnostic(o,rig):
 me=o.data;rig.data.pose_position='REST';bpy.context.scene.frame_set(1);bpy.context.view_layer.update()
 comp=component(me);overlay={p.index for p in me.polygons if me.materials[p.material_index].name.endswith(('_practical_outer_close','_practical_bound_edge_close'))}
 edges={tuple(sorted((p.vertices[i],p.vertices[(i+1)%len(p.vertices)]))) for j in comp|overlay for p in [me.polygons[j]] for i in range(len(p.vertices))}
 rest={e:(me.vertices[e[0]].co-me.vertices[e[1]].co).length for e in edges}
 ck(len(comp)>650,'actual connected garment topology')
 if overlay:
  ck(len(overlay)>250 and sum(len(me.polygons[i].vertices)-2 for i in overlay)>=500,'real finite garment layer surface')
  incidence=collections.Counter(tuple(sorted((p.vertices[i],p.vertices[(i+1)%len(p.vertices)]))) for j in overlay for p in [me.polygons[j]] for i in range(len(p.vertices)))
  ck(max(incidence.values())<=2 and any(v==1 for v in incidence.values()),'actual connected exterior textile edge topology, no nonmanifold branches')
  adjacency=collections.defaultdict(list)
  for j in overlay:
   for v in me.polygons[j].vertices:adjacency[v].append(j)
  visited=set();queue=[next(iter(overlay))]
  while queue:
   j=queue.pop()
   if j in visited:continue
   visited.add(j)
   for vi in me.polygons[j].vertices:queue.extend(k for k in adjacency[vi] if k not in visited)
  ck(visited==overlay,'all actual garment panels and binding are connected')
 out=[];rig.data.pose_position='POSE'
 for clip,frame in [('walk',f) for f in range(1,26)]+[('idle',f) for f in (1,7,13,19,25)]:
  for t in rig.animation_data.nla_tracks:t.mute=t.name!=clip
  bpy.context.scene.frame_set(frame);bpy.context.view_layer.update();dep=bpy.context.evaluated_depsgraph_get();ev=o.evaluated_get(dep);m=ev.to_mesh();m.calc_loop_triangles()
  vs=[v.co.copy() for v in m.vertices];ck(all(math.isfinite(x) for v in vs for x in v),'finite animated coordinates')
  def tree(ids):
   tt=[tuple(t.vertices) for t in m.loop_triangles if t.polygon_index in ids]
   return BVHTree.FromPolygons(vs,tt,all_triangles=True),tt
  def self_contact(ids):
   tr,ts=tree(ids);sets=[set(t) for t in ts];return sum(1 for i,j in tr.overlap(tr) if i<j and not sets[i].intersection(sets[j]))
  base_contacts=self_contact(comp)
  pant={p.index for p in m.polygons if p.material_index==3}
  base_pant=len(tree(comp)[0].overlap(tree(pant)[0]))
  if overlay:
   layer_contacts=self_contact(overlay)
   others={p.index for p in m.polygons if p.index not in overlay}
   a,at=tree(overlay);b,bt=tree(others);pairs=a.overlap(b);layer_other=len(pairs)
   # Separate visible layers intersecting underlying tunic vs old external components.
   qt=[t.polygon_index for t in m.loop_triangles if t.polygon_index in others]
   materials=collections.Counter(m.materials[m.polygons[qt[j]].material_index].name for i,j in pairs)
  else:layer_contacts=layer_other=0;materials={}
  ratios=sorted((vs[a]-vs[b]).length/l for (a,b),l in rest.items() if l>.0015)
  out.append({'clip':clip,'frame':frame,'base_self':base_contacts,'base_trouser':base_pant,'layer_self':layer_contacts,'layer_other':layer_other,'layer_contact_materials':dict(materials),'edge_stretch_p99':ratios[int(.99*(len(ratios)-1))],'edge_stretch_max':max(ratios)})
  ev.to_mesh_clear()
 return out
report=[]
for suffix,spec in SPECS.items():
 aid='CIT-SPC-000001-'+suffix;r=R[aid];ck(hashlib.sha256((base/r['source']).read_bytes()).hexdigest()==spec['baseline_source_sha256'],aid+' pinned historical source');old,rig=load(base/r['source'],aid)
 bones=[(b.name,tuple(b.head_local),tuple(b.tail_local)) for b in rig.data.bones]
 low=snapshot(bpy.data.objects[aid+'__R1'])
 orig_comp=component(old.data);modified=set(v for j in orig_comp for v in old.data.polygons[j].vertices)
 keep=[i for i in range(len(old.data.vertices)) if i not in modified];untouched=snapshot(old,keep)
 before=diagnostic(old,rig);new,rig=load(OUT/'assets/blender/citizens/overrides'/f'{aid}_PRACTICAL_WOVEN.blend',aid)
 ck([(b.name,tuple(b.head_local),tuple(b.tail_local)) for b in rig.data.bones]==bones,aid+' exact source rig')
 ck(snapshot(bpy.data.objects[aid+'__R1'])==low,aid+' unchanged source R1')
 ck(snapshot(new,keep)==untouched,aid+' exact all old non-tunic source vertices and skin influences')
 row=next(x for x in json.loads((OUT/'docs/assets/practical_garment_manifest.json').read_text())['records'] if x['id']==aid)
 packed={}
 for mat in new.data.materials:
  if mat.name not in row['practical_garment_materials']:continue
  for kind,nm in [('albedo','Woven albedo'),('normal','Woven relief')]:
   im=mat.node_tree.nodes[nm].image
   ck(im is not None and im.packed_file and tuple(im.size)==(256,256),aid+' actual editable packed woven map')
   packed[kind]=hashlib.sha256(im.packed_file.data).hexdigest()
 ck(packed=={x['kind']:x['sha256'] for x in row['practical_garment_maps']},aid+' exact authored packed weave texture bytes')

 post=diagnostic(new,rig)
 for pose in post:
  if strict:ck(pose['base_self']==pose['base_trouser']==pose['layer_self']==pose['layer_other']==0,f'{aid} intersection {pose}')
 report.append({'id':aid,'before':before,'after':post})
 for k in ('base_self','base_trouser','layer_self','layer_other'):
  print('PRACTICAL_SOURCE_CONTACT',aid,k,'before',sum(x[k] for x in before),'after',sum(x[k] for x in post),'max',max(x[k] for x in post),flush=True)
 print('PRACTICAL_EDGE_STRETCH',aid,max(x['edge_stretch_max'] for x in post),flush=True)
 if any(p['layer_other'] for p in post):
  mat=collections.Counter()
  for p in post:mat.update(p['layer_contact_materials'])
  print('PRACTICAL_LAYER_CONTACT_MATS',aid,dict(mat),flush=True)
(QA/'practical_source_report.json').write_text(json.dumps({'checks':checks,'strict':strict,'records':report},indent=2)+'\n')
print('PRACTICAL_SOURCE_QA',checks,'checks',flush=True)
