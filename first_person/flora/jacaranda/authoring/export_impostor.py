"""Three-view far-only cutout geometry from true R0 model renders."""
import bpy,sys,math,json,struct
from PIL import Image
import numpy as np
from pathlib import Path
root=Path(__file__).resolve().parent
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
w,h=26.4,20.625
for i in range(3):
 src=root/'candidates'/f'impostor_view{i}.png';p=root/'candidates'/f'impostor_texture{i}.png'
 im=Image.open(src).convert('RGBA')
 # Remove double-lighting washout, keeping a muted lavender palette consistent with
 # the actual near mesh. Alpha and trunk hue stay intact.
 arr=np.asarray(im,dtype=np.float32)/255
 color=arr[:,:,:3];purple=(color[:,:,2]>color[:,:,0]*1.03)&(color[:,:,2]>color[:,:,1]*1.05)
 color[purple]*=np.array([.88,.79,.94]);color[~purple]*=.92
 im=Image.fromarray(np.clip(arr*255+.5,0,255).astype(np.uint8),'RGBA');im.thumbnail((256,256),Image.Resampling.LANCZOS);im.save(p,optimize=True)
 angle=math.pi*i/3;ux=math.cos(angle);uy=math.sin(angle)
 verts=[(-ux*w/2,-uy*w/2,0),(ux*w/2,uy*w/2,0),(ux*w/2,uy*w/2,h),(-ux*w/2,-uy*w/2,h)]
 m=bpy.data.meshes.new('Far canopy view '+str(i));m.from_pydata(verts,[],[(0,1,2,3)]);m.update()
 u=m.uv_layers.new(name='UVMap')
 for loop,coord in zip(u.data,((0,0),(1,0),(1,1),(0,1))):loop.uv=coord
 o=bpy.data.objects.new('Jacaranda distant impostor '+str(i),m);bpy.context.collection.objects.link(o);o['canonical_visual_id']='PLT-000201';o['tier']='R2';o['far_only']=True
 mat=bpy.data.materials.new('Jacaranda far impostor '+str(i));mat.use_nodes=True;mat.surface_render_method='DITHERED';mat.use_backface_culling=False
 n=mat.node_tree.nodes;l=mat.node_tree.links;bs=n.get('Principled BSDF');bs.inputs['Roughness'].default_value=1;bs.inputs['Specular IOR Level'].default_value=0
 t=n.new('ShaderNodeTexImage');t.image=bpy.data.images.load(str(p));t.image.pack();l.new(t.outputs['Color'],bs.inputs['Base Color']);l.new(t.outputs['Alpha'],bs.inputs['Alpha']);m.materials.append(mat)
out=root/'candidates/PLT-000201_FP_FLOWERING_R2.glb'
bpy.ops.export_scene.gltf(filepath=str(out),export_format='GLB',export_extras=True,export_yup=True,export_animations=False)
b=out.read_bytes();n,t=struct.unpack_from('<II',b,12);assert t==0x4e4f534a
j=json.loads(b[20:20+n]);tail=b[20+n:]
for mat in j['materials']:mat.update(alphaMode='MASK',alphaCutoff=.38,doubleSided=True)
header=json.dumps(j,separators=(',',':')).encode();header+=b' '*((-len(header))%4)
out.write_bytes(struct.pack('<4sII',b'glTF',2,20+len(header)+len(tail))+struct.pack('<II',len(header),0x4e4f534a)+header+tail)
out.with_suffix('.json').write_text(json.dumps({'id':'PLT-000201','tier':'R2','triangles':6,'cap':12,'texture_cap':256,'clusters':0,'impostor_views':3,'far_only':True,'bytes':out.stat().st_size},indent=2)+'\n')
print('FAR_ONLY_IMPOSTOR',out.stat().st_size,flush=True)
