"""Replace sparse preview flowers with an actual rendered flower-panicle atlas.
Anchors are sampled from original leaf surface and snapped to nearby woody growth.
"""
import bpy,json,math,numpy as np
from mathutils import Vector,kdtree
from pathlib import Path
root=Path(__file__).resolve().parent
wood=[o for o in bpy.context.scene.objects if o.type=='MESH' and 'Flowering panicles' not in o.data.name]
assert len(wood)==2
for o in list(bpy.context.scene.objects):
 if o not in wood:bpy.data.objects.remove(o,do_unlink=True)
base=root/'sources/jacaranda_tree';g=json.loads((base/'jacaranda_tree_1k.gltf').read_text())
def positions(i):
 a=g['accessors'][i];v=g['bufferViews'][a['bufferView']];b=np.memmap(base/'jacaranda_tree.bin',dtype='<f4',mode='r',offset=v['byteOffset']+a.get('byteOffset',0),shape=(a['count'],3))
 return np.column_stack((b[:,0],-b[:,2],b[:,1]))
branch=positions(0);leaf=positions(12)
# Exact original branch positions, avoid arbitrarily floating cards away from the source wood.
rng=np.random.default_rng(201);grid=np.floor(leaf/.235).astype(np.int32);_,ix=np.unique(grid,axis=0,return_index=True)
points=leaf[ix];kdt=kdtree.KDTree(len(branch))
for i,v in enumerate(branch):kdt.insert(v,i)
kdt.balance()
anchors=[]
for v in points:
 q,i,d=kdt.find(v)
 if .04<d<.48 and v[2]>5.0:anchors.append((v*.64+np.array(q)*.36,d))
rng.shuffle(anchors)
# Retain actual high-canopy spatial distribution; exact lower tiers subset by deterministic ordering.
anchors=anchors[:6500]
assert len(anchors)>2500
offset=wood[0].location.copy();print('PANICLE_ANCHORS',len(anchors),'offset',tuple(offset),flush=True)
# Existing authoring mesh positions already have a shared local offset.
mat=bpy.data.materials.new('Rendered original Jacaranda panicle atlas');mat.use_nodes=True
mat.surface_render_method='DITHERED';mat.use_backface_culling=False
nodes=mat.node_tree.nodes;links=mat.node_tree.links
p=nodes.get('Principled BSDF');p.inputs['Roughness'].default_value=.92;p.inputs['Specular IOR Level'].default_value=.15
tex=nodes.new('ShaderNodeTexImage');tex.image=bpy.data.images.load(str(root/'candidates/jacaranda_panicle_atlas.png'));tex.image.pack();links.new(tex.outputs['Color'],p.inputs['Base Color']);links.new(tex.outputs['Alpha'],p.inputs['Alpha'])
# Two intersecting cards per cluster, rotated and slightly varied for natural silhouette.
def cards(name,start,end):
 verts=[];faces=[]
 for i,(pos,d) in enumerate(anchors[start:end],start):
  v=Vector(pos)+offset;size=float(rng.uniform(.34,.57));a=float(rng.uniform(0,math.tau));tilt=float(rng.uniform(-.28,.28))
  z=Vector((tilt*math.cos(a),tilt*math.sin(a),1)).normalized()
  for t in (a,a+math.pi/2):
   u=Vector((math.cos(t),math.sin(t),0));center=v-z*.06;idx=len(verts)
   verts.extend([tuple(center-u*size/2-z*size/2),tuple(center+u*size/2-z*size/2),tuple(center+u*size/2+z*size/2),tuple(center-u*size/2+z*size/2)]);faces.append((idx,idx+1,idx+2,idx+3))
 m=bpy.data.meshes.new(name);m.from_pydata(verts,[],faces);m.update();uv=m.uv_layers.new(name='UVMap')
 uv.data.foreach_set('uv',np.tile(np.array([0,0,1,0,1,1,0,1],np.float32),len(faces)))
 o=bpy.data.objects.new(name,m);bpy.context.collection.objects.link(o);m.materials.append(mat);o['canonical_visual_id']='PLT-000201';o['cluster_count']=end-start
 return o
# Groups ordered for exact consistent nested LODs.
n=len(anchors);cuts=[0,min(950,n),min(2800,n),n]
for i in range(3):
 if cuts[i]<cuts[i+1]:cards('Panicle_Cards_Group'+str(i),cuts[i],cuts[i+1])
bpy.ops.file.pack_all();out=root/'candidates/PLT-000201_FP_FLOWERING_MASTER.blend'
bpy.ops.wm.save_as_mainfile(filepath=str(out));print('DENSE_PANICLE_MASTER',out.stat().st_size,'clusters',n,flush=True)
