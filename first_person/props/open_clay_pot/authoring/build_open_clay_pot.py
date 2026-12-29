"""Adapt the exact CC0 scanned pot into the existing open cooking-pot visual."""
import bpy,bmesh,math,json,hashlib
from pathlib import Path
from mathutils import Vector
from PIL import Image
import numpy as np
root=Path(__file__).resolve().parent;out=root/'candidates'
for r in json.loads((root/'prop_source_manifest.json').read_text())['records']:
 p=root/'sources'/r['asset_id']/r['path'];assert p.stat().st_size==r['bytes'] and hashlib.sha256(p.read_bytes()).hexdigest()==r['sha256']
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
bpy.ops.import_scene.gltf(filepath=str(root/'sources/ceramic_pot/ceramic_pot_1k.gltf'))
o=next(o for o in bpy.context.scene.objects if o.type=='MESH');bm=bmesh.new();bm.from_mesh(o.data)
bmesh.ops.remove_doubles(bm,verts=list(bm.verts),dist=.000005)
zcut=.291
bmesh.ops.bisect_plane(bm,geom=list(bm.verts)+list(bm.edges)+list(bm.faces),dist=.000001,plane_co=(0,0,zcut),plane_no=(0,0,1),clear_outer=True,clear_inner=False)
border=[e for e in bm.edges if e.is_boundary and all(abs(v.co.z-zcut)<1e-5 for v in e.verts)]
assert len(border)>20
verts=set(v for e in border for v in e.verts);ring=sorted(verts,key=lambda v:math.atan2(v.co.y,v.co.x))
assert len(ring)==len(border)
# The body remains the scan. Weld a new folded rim and closed interior to the actual cut boundary.
N=len(ring);ang=[math.atan2(v.co.y,v.co.x) for v in ring]
material=o.data.materials[0];m=material.copy();m.name='Unglazed inner terracotta';o.data.materials.append(m)
uv=bm.loops.layers.uv.verify()
previous=ring
profiles=[(.296,.204),(.300,.197),(.297,.188),(.282,.181),(.246,.181),(.192,.204),(.116,.211),(.047,.177),(.037,.132)]
for j,(zz,rad) in enumerate(profiles):
 current=[bm.verts.new((rad*math.cos(a),rad*math.sin(a),zz+.00035*math.sin(7*a))) for a in ang]
 for i in range(N):
  k=(i+1)%N;f=bm.faces.new((previous[i],previous[k],current[k],current[i]));f.material_index=1;f.smooth=True
  for loop,(u,v) in zip(f.loops,((i/N,j/len(profiles)),((i+1)/N,j/len(profiles)),((i+1)/N,(j+1)/len(profiles)),(i/N,(j+1)/len(profiles)))):loop[uv].uv=(u*2,v)
 previous=current
f=bm.faces.new(tuple(reversed(previous)));f.material_index=1
for loop in f.loops:loop[uv].uv=(.5+loop.vert.co.x/.35,.5+loop.vert.co.y/.35)
bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces));assert not [e for e in bm.edges if not e.is_manifold],len([e for e in bm.edges if not e.is_manifold])
bm.to_mesh(o.data);bm.free();o.data.update()
# Original catalog is open reddish terracotta with two handles and a darkened foot.
# Preserve the photographed wear and clay grain; recolor the glaze without removing the source normal map.
p=root/'sources/ceramic_pot/textures/ceramic_pot_diff_1k.jpg';a=np.asarray(Image.open(p).convert('RGB'),np.float32)
lum=a@np.array([.2126,.7152,.0722],np.float32);median=float(np.median(lum))
# Convert glaze chroma to the original warm clay family (preserve wear/dark foot).
light=np.clip((lum/median)**.95,.15,1.38)
col=np.clip(light[:,:,None]*np.array([165,95,66],np.float32)[None,None,:],0,255).astype(np.uint8)
tex=out/'clay_recolored_diffuse.jpg';Image.fromarray(col).save(tex,quality=95,subsampling=0)
nt=material.node_tree;bs=next(n for n in nt.nodes if n.type=='BSDF_PRINCIPLED')
for link in list(bs.inputs['Base Color'].links):nt.links.remove(link)
node=nt.nodes.new('ShaderNodeTexImage');node.image=bpy.data.images.load(str(tex),check_existing=True);nt.links.new(node.outputs['Color'],bs.inputs['Base Color']);bs.inputs['Specular IOR Level'].default_value=.22
# Newly modeled interior needs new UV-compatible maps rather than the scanned atlas.
n=512;Y,X=np.indices((n,n),dtype=np.float32);rng=np.random.default_rng(5)
height=np.sin(Y*.21+np.sin(X*.017)*.28)*.6+np.sin(X*.028)*np.sin(Y*.039)*1.1+rng.normal(0,.32,(n,n))
inner=np.clip(np.array([155,87,59])[None,None,:]+height[:,:,None]*5,0,255).astype(np.uint8)
diff=out/'inner_clay_diffuse.jpg';Image.fromarray(inner).save(diff,quality=93,subsampling=0)
dy,dx=np.gradient(height);normal=np.stack((-dx*.06,-dy*.06,np.ones_like(height)),axis=-1);normal/=np.linalg.norm(normal,axis=-1,keepdims=True)
normalp=out/'inner_clay_normal.png';Image.fromarray(np.clip(normal*127.5+127.5,0,255).astype(np.uint8)).save(normalp,optimize=True)
nt=m.node_tree;nt.nodes.clear();bs=nt.nodes.new('ShaderNodeBsdfPrincipled');bs.inputs['Roughness'].default_value=.83;bs.inputs['Specular IOR Level'].default_value=.18
outnode=nt.nodes.new('ShaderNodeOutputMaterial');nt.links.new(bs.outputs['BSDF'],outnode.inputs['Surface'])
im=nt.nodes.new('ShaderNodeTexImage');im.image=bpy.data.images.load(str(diff));nt.links.new(im.outputs['Color'],bs.inputs['Base Color'])
nm=nt.nodes.new('ShaderNodeTexImage');nm.name='Inner clay normal';nm.image=bpy.data.images.load(str(normalp));nm.image.colorspace_settings.name='Non-Color';normalnode=nt.nodes.new('ShaderNodeNormalMap');normalnode.inputs['Strength'].default_value=.38;nt.links.new(nm.outputs['Color'],normalnode.inputs['Color']);nt.links.new(normalnode.outputs['Normal'],bs.inputs['Normal'])
# Set real size to the original footprint, keeping source handles and the open rim.
bb=np.array([v.co[:] for v in o.data.vertices]);lo=bb.min(0);hi=bb.max(0)
for v in o.data.vertices:
 v.co.x=(v.co.x-(lo[0]+hi[0])/2)*(.46482745/(hi[0]-lo[0]))
 v.co.y=(v.co.y-(lo[1]+hi[1])/2)*(.43/(hi[1]-lo[1]))
 v.co.z=(v.co.z-lo[2])*(.414/(hi[2]-lo[2]))
o.name='FOD-000005_FP_OPEN_MASTER';o['canonical_visual_id']='FOD-000005';o['open_cavity']=True
for p in o.data.polygons:p.use_smooth=True
for mat in (material,m):
 for node in list(mat.node_tree.nodes):
  if node.type=='TEX_IMAGE' and not any(s.is_linked for s in node.outputs):mat.node_tree.nodes.remove(node)
bpy.ops.file.pack_all();bpy.context.preferences.filepaths.save_version=0;bpy.ops.wm.save_as_mainfile(filepath=str(out/'FOD-000005_FP_OPEN_MASTER.blend'))
o.data.calc_loop_triangles();print('OPEN_CLAY_POT',len(o.data.loop_triangles),N,'cavity connected and manifold',flush=True)
