"""Run inside Blender on an authored .blend. Validate connected close-tier tunic and sleeve topology."""
import bpy,collections
checks=0
def ck(x,msg):
 global checks
 assert x,msg
 checks+=1
count=0
for ob in bpy.context.scene.objects:
 if ob.type!='MESH' or not ob.name.endswith('__R0'):continue
 count+=1;mesh=ob.data
 # Connected garment components using common original mesh vertices.
 eligible=[i for i,p in enumerate(mesh.polygons) if p.material_index in (0,9)]
 refs=collections.defaultdict(list)
 for i in eligible:
  for v in mesh.polygons[i].vertices:refs[v].append(i)
 seen=set();components=[]
 for i in eligible:
  if i in seen:continue
  st=[i];seen.add(i);comp=[]
  while st:
   j=st.pop();comp.append(j)
   for v in mesh.polygons[j].vertices:
    for h in refs[v]:
     if h not in seen:seen.add(h);st.append(h)
  components.append(comp)
 comp=max(components,key=len);verts=set(v for j in comp for v in mesh.polygons[j].vertices)
 # The tunic and sleeves form one shared-edge surface; garment reaches both arms and waist.
 ck(len(comp)>650,ob.name+' main garment component')
 gs=[ob.vertex_groups[g].name for v in verts for g in [z.group for z in mesh.vertices[v].groups if z.weight>.6]]
 for side in ['.L','.R']:
  ck('forearm'+side in gs,ob.name+' sleeve connected '+side)
 ck('pelvis' in gs,ob.name+' pelvis connected')
 edges=collections.Counter(tuple(sorted((p.vertices[i],p.vertices[(i+1)%len(p.vertices)]))) for j in comp for p in [mesh.polygons[j]] for i in range(len(p.vertices)))
 ck(max(edges.values())<=2,ob.name+' no nonmanifold garment branch edges')
 # UV and actual packed source texture nodes.
 ck(bool(mesh.uv_layers.get('UVMap')),ob.name+' UV')
 for idx in (0,1,4):
  ck(any(n.type=='TEX_IMAGE' and n.image and n.image.packed_file for n in mesh.materials[idx].node_tree.nodes),ob.name+' packed texture')
print('CLOSE_TOPOLOGY_QA',count,checks,'checks pass')
assert count>0
