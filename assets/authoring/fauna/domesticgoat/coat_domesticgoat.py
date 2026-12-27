"""Adult American mountain goat cream guard-hair coat, natural warm ivory dense short guard hair and darker
restrained nape ridge, muzzle, knee callosities and tail brush. No fleece-ball style."""
import bpy,math,sys,numpy as np
from pathlib import Path
out=Path(sys.argv[sys.argv.index('--')+1]);out.mkdir(parents=True,exist_ok=True)
def smooth(a,b,x):
 t=np.clip((x-a)/(b-a),0,1);return t*t*(3-2*t)
def mix(a,b,t):return np.asarray(a)*(1-t[:,None])+np.asarray(b)*t[:,None]
def hashgrid(g,salt):
 x=g[:,0].astype(np.int64);y=g[:,1].astype(np.int64);z=g[:,2].astype(np.int64)
 h=(x*73856093)^(y*19349663)^(z*83492791)^salt;h=(h^(h>>13))*1274126177;h=h^(h>>16)
 return (h&0xffffffff)/4294967296.
def noise3(P,scale,salt):
 Q=P/scale;G=np.floor(Q).astype(np.int64);f=Q-G;f=f*f*(3-2*f);out=np.zeros(len(P))
 for i in (0,1):
  for j in (0,1):
   for k in (0,1):
    w=(f[:,0] if i else 1-f[:,0])*(f[:,1] if j else 1-f[:,1])*(f[:,2] if k else 1-f[:,2])
    out+=w*hashgrid(G+[i,j,k],salt)
 return out
def colors(P):
 P=P/0.48;x,y,z=P.T;n=len(x);col=np.broadcast_to(np.array([.52,.39,.24]),(n,3)).copy()
 # Irregular white/tan domestic coat, distinctly different from wild white mountain goat.
 field=np.sin(y*4.6+z*5)+.55*np.cos(x*13-y*3)
 col=mix(col,(.76,.71,.60),smooth(.15,.70,field)*.92)
 face=smooth(-1.03,-1.49,y);col=mix(col,(.33,.23,.14),face*.76)
 col=mix(col,(.070,.052,.040),smooth(-1.49,-1.60,y))
 horn=smooth(1.73,1.96,z)*smooth(.072,.15,np.abs(x));col=mix(col,(.46,.40,.29),horn)
 col=mix(col,(.033,.029,.023),smooth(.145,.075,z))
 grain=.043*np.sin(x*197+y*157+z*271)+.024*np.cos(x*139-y*323+z*97)
 return np.column_stack([np.clip(col*(1+grain[:,None]),.004,.95),np.ones(n)])
for o in bpy.data.objects:
 if not o.name.startswith('PAN-000052_') or o.type!='MESH':continue
 v=np.empty(len(o.data.vertices)*3,dtype=np.float32);o.data.vertices.foreach_get('co',v);P=v.reshape(-1,3);C=colors(P)
 regions={g.index:g.name[len('_region_'):] for g in o.vertex_groups if g.name.startswith('_region_')}
 labels=[next((regions[g.group] for g in v.groups if g.group in regions),'body') for v in o.data.vertices]
 for poly in o.data.polygons:
  for li in poly.loop_indices:
   ix=o.data.loops[li].vertex_index
   if labels[ix]!='head':continue
   u,w=o.data.uv_layers.active.data[li].uv;tile=int(u>=.5)+2*int(w>=.5)
   C[ix]=[(.430,.396,.321,1),(.345,.310,.253,1),(.013,.011,.009,1),(.052,.027,.007,1)][tile]
 layer=o.data.color_attributes.new(name='DomesticGoatCoat',type='FLOAT_COLOR',domain='POINT');layer.data.foreach_set('color',C.astype(np.float32).reshape(-1))
for mat in bpy.data.materials:
 if not mat.use_nodes or 'DomesticGoat natural' not in mat.name:continue
 nt=mat.node_tree;bs=nt.nodes.get('Principled BSDF');bs.inputs['Roughness'].default_value=.86;nt.links.remove(bs.inputs['Base Color'].links[0]);v=nt.nodes.new('ShaderNodeVertexColor');v.layer_name='DomesticGoatCoat'
 atlas=next(n for n in nt.nodes if n.type=='TEX_IMAGE' and n.image and n.image.name.endswith('coat_atlas'));m=nt.nodes.new('ShaderNodeMixRGB');m.blend_type='MULTIPLY';m.inputs[0].default_value=.70;nt.links.new(v.outputs['Color'],m.inputs[1]);nt.links.new(atlas.outputs['Color'],m.inputs[2]);nt.links.new(m.outputs['Color'],bs.inputs['Base Color'])
bpy.ops.wm.save_as_mainfile(filepath=str(out/'DomesticGoat_working.blend'),compress=True)
print('MOUNTAINGOAT_COAT_OK',flush=True)

