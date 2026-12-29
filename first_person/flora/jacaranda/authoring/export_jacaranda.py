"""Bounded runtime foliage variants from the verified master, with alpha-cutout cards."""
import bpy,bmesh,json,sys,struct,math
import numpy as np
from pathlib import Path
from mathutils import Vector
root=Path(__file__).resolve().parent;sys.path.insert(0,str(root))
from optimize_flora_textures import clamp_textures
tier=sys.argv[sys.argv.index('--')+1]
caps={'R0':(14000,10000,52000,1024),'R1':(3800,2400,18000,512)}
branch_cap,trunk_cap,total_cap,texture_cap=caps[tier]
clamp_textures(root/'candidates',texture_cap)
def active(o):
 bpy.ops.object.select_all(action='DESELECT');o.select_set(True);bpy.context.view_layer.objects.active=o
for o in list(bpy.context.scene.objects):
 if o.type!='MESH':bpy.data.objects.remove(o,do_unlink=True);continue
 if o.name.startswith('Panicle_Cards_Group'):
  group=int(o.name[-1])
  if (tier=='R1' and group>1):bpy.data.objects.remove(o,do_unlink=True);continue
  if tier=='R0':continue
  # Rebuild the paired cross-cards directly to preserve precise UVs and prevent
  # decimation from turning cutout surfaces into single tilted triangles.
  vertices=[];faces=[];source=o.data
  for c in range(len(source.polygons)//2):
   if tier=='R1' and group==1 and c%2:continue
   pair=[source.polygons[c*2+i] for i in (0,1)]
   pos=[source.vertices[i].co.copy() for f in pair for i in f.vertices]
   center=sum(pos,Vector())/8
   scale=1.35
   for j in range(2):
    k=len(vertices);vertices.extend([tuple(center+(v-center)*scale) for v in pos[4*j:4*j+4]]);faces.append((k,k+1,k+2,k+3))
  mesh=bpy.data.meshes.new(o.data.name+'_reduced');mesh.from_pydata(vertices,[],faces);mesh.update()
  uv=mesh.uv_layers.new(name='UVMap');uv.data.foreach_set('uv',np.tile(np.array([0,0,1,0,1,1,0,1],np.float32),len(faces)))
  mesh.materials.append(source.materials[0]);o.data=mesh;o['cluster_count']=len(faces)//2
  continue
 active(o);m=o.data;m.calc_loop_triangles()
 # Material slots retained after source separation; actual first polygon identifies trunk vs branch.
 label=m.materials[m.polygons[0].material_index].name
 limit=trunk_cap if 'trunk' in label else branch_cap
 # glTF vertices duplicate at texture seams; weld coincident geometry while keeping
 # per-loop UV coordinates. Detached microscopic twigs are not retained at a distance.
 bm=bmesh.new();bm.from_mesh(o.data);bmesh.ops.remove_doubles(bm,verts=list(bm.verts),dist=0.00001)
 if 'branches' in label:
  visited=set();components=[]
  for vert in bm.verts:
   if vert in visited:continue
   stack=[vert];visited.add(vert);component=[]
   while stack:
    v=stack.pop();component.append(v)
    for e in v.link_edges:
     nxt=e.other_vert(v)
     if nxt not in visited:visited.add(nxt);stack.append(nxt)
   components.append(component)
  components.sort(key=len,reverse=True)
  floor={'R0':16,'R1':60}[tier]
  removed=[v for i,comp in enumerate(components) if len(comp)<floor for v in comp]
  if removed:bmesh.ops.delete(bm,geom=removed,context='VERTS')
  print('WOOD_COMPONENTS',tier,len(components),'largest',len(components[0]),'removed',len(removed),flush=True)
 bm.to_mesh(o.data);bm.free();o.data.update();o.data.calc_loop_triangles();m=o.data
 d=o.modifiers.new('Distance-based woody geometry','DECIMATE');d.ratio=min(1,limit*.94/len(m.loop_triangles));bpy.ops.object.modifier_apply(modifier=d.name)
 bm=bmesh.new();bm.from_mesh(o.data);bmesh.ops.triangulate(bm,faces=list(bm.faces))
 tiny=[f for f in bm.faces if f.calc_area()<1e-10]
 if tiny:bmesh.ops.delete(bm,geom=tiny,context='FACES_ONLY')
 loose=[v for v in bm.verts if not v.link_faces]
 if loose:bmesh.ops.delete(bm,geom=loose,context='VERTS')
 bm.to_mesh(o.data);bm.free();o.data.update()
 o.data.calc_loop_triangles();print('LOD_WOOD',tier,label,limit,len(o.data.loop_triangles),flush=True)
 o.name='Jacaranda_'+('Trunk' if 'trunk' in label else 'Branches')+'_'+tier
meshes=[o for o in bpy.context.scene.objects if o.type=='MESH']
for o in meshes:o.data.calc_loop_triangles()
tri=sum(len(o.data.loop_triangles) for o in meshes)
print('TRIANGLES_BEFORE_CAP',tier,[(o.name,len(o.data.loop_triangles)) for o in meshes],flush=True)
assert 0<tri<=total_cap,(tier,tri,total_cap)
# Make base exactly GLB Y=0 without altering shared horizontal footprint.
base=min((o.matrix_world@v.co).z for o in meshes for v in o.data.vertices)
for o in meshes:o.location.z-=base;o['tier']=tier
bpy.context.view_layer.update()
path=root/'candidates'/('PLT-000201_FP_FLOWERING_'+tier+'.glb')
bpy.ops.export_scene.gltf(filepath=str(path),export_format='GLB',export_extras=True,export_yup=True,export_animations=False)
b=path.read_bytes();n,t=struct.unpack_from('<II',b,12);assert t==0x4e4f534a
j=json.loads(b[20:20+n]);tail=b[20+n:];count=0
for mat in j.get('materials',[]):
 if 'Jacaranda panicle atlas' in mat.get('name',''):
  mat['alphaMode']='MASK';mat['alphaCutoff']=.38;mat['doubleSided']=True;count+=1
assert count==1
h=json.dumps(j,separators=(',',':')).encode();h+=b' '*((-len(h))%4)
path.write_bytes(struct.pack('<4sII',b'glTF',2,20+len(h)+len(tail))+struct.pack('<II',len(h),0x4e4f534a)+h+tail)
r={'id':'PLT-000201','tier':tier,'triangles':tri,'cap':total_cap,'texture_cap':texture_cap,'clusters':sum(o.get('cluster_count',0) for o in meshes),'bytes':path.stat().st_size}
path.with_suffix('.json').write_text(json.dumps(r,indent=2)+'\n');print('JACARANDA_GLB',r,flush=True)
