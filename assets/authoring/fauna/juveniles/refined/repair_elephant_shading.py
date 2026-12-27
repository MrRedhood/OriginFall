import bpy,sys,json,numpy as np
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parent))
from repair_domestic import render
for p0 in sys.argv[sys.argv.index('--')+1:]:
 p=Path(p0);bpy.ops.wm.open_mainfile(filepath=str(p));d=json.loads(p.with_name('manifest.json').read_text());meshes=[o for o in bpy.data.objects if o.type=='MESH'];r0=next(o for o in meshes if o.name.endswith('_R0'));hq=next(o for o in meshes if o.name.endswith('_HQ'))
 for ob in meshes:
  mat=ob.data.materials[0];bs=next(n for n in mat.node_tree.nodes if n.type=='BSDF_PRINCIPLED')
  for l in list(bs.inputs['Normal'].links):mat.node_tree.links.remove(l)
  n=next(n for n in mat.node_tree.nodes if n.type=='TEX_IMAGE' and n.image.colorspace_settings.name!='Non-Color');im=n.image;w,h=im.size[:];a=np.empty(w*h*4,np.float32);im.pixels.foreach_get(a);a=a.reshape(h,w,4)
  # Increase near-zero inherited atlas seam patches, preserving genuine eye atlas using geometry-aware UV only.
  uv=ob.data.uv_layers.active.data;ob.data.calc_loop_triangles();rng=np.random.default_rng(102)
  grain=rng.normal(0,.009,(h,w)).astype(np.float32)
  mask=np.zeros((h,w),bool)
  sh=max(v.co.z for v in ob.data.vertices)
  for t in ob.data.loop_triangles:
   xyz=np.array([ob.data.vertices[i].co[:] for i in t.vertices]);q=xyz.mean(axis=0)
   # Protect tiny eyes while fill entire main flank and ear hides.
   if q[1]<-.08 and abs(q[0])>.008 and q[2]>sh*.67 and q[1]<-.32:continue
   tx=np.array([[uv[i].uv.x*(w-1),uv[i].uv.y*(h-1)] for i in t.loops]);lo=np.maximum(0,np.floor(tx.min(axis=0)).astype(int));hi=np.minimum([w-1,h-1],np.ceil(tx.max(axis=0)).astype(int));xx,yy=np.meshgrid(np.arange(lo[0],hi[0]+1),np.arange(lo[1],hi[1]+1));u=tx[1]-tx[0];v=tx[2]-tx[0];den=u[0]*v[1]-u[1]*v[0]
   if abs(den)<1e-6:continue
   b=((xx-tx[0,0])*v[1]-(yy-tx[0,1])*v[0])/den;c=(u[0]*(yy-tx[0,1])-u[1]*(xx-tx[0,0]))/den;inside=(b>=-.015)&(c>=-.015)&(b+c<=1.015);mask[yy[inside],xx[inside]]=True
  # Restore continuous natural skin in low-value UV seams, including black inherited patches.
  dark=mask&(a[:,:,:3].mean(2)<.11);a[dark,:3]=np.array([.22,.205,.18])+grain[dark,None]
  n.image.pixels.foreach_set(a.ravel());n.image.update();n.image.pack()
 render(hq,meshes,p.with_name('after_HQ.png'));render(r0,meshes,p.with_name('after_R0.png'));render(r0,meshes,p.with_name('front_R0.png'),(1,-1.8,.40))
 for o in meshes:o.hide_set(o!=r0);o.hide_render=o!=r0
 bpy.ops.file.pack_all();bpy.ops.wm.save_as_mainfile(filepath=str(p),compress=True);d['shading_seam_repair']=True;p.with_name('manifest.json').write_text(json.dumps(d,indent=2))
