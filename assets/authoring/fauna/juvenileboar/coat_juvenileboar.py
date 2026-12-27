"""Original dark brown and black Eurasian wild boar bristle coat, leathery nasal disc, restrained highlights and ivory tusks."""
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
 P=P/0.28;x,y,z=P.T;n=len(x);col=np.broadcast_to(np.array([.42,.25,.105]),(n,3)).copy()
 # Longitudinal camouflage juvenile stripes absent from mature wild boar.
 band=smooth(.20,.57,np.sin(z*30+1.2*np.sin(y*8)+3*np.abs(x)))*smooth(-1.08,-.73,y)*smooth(1.04,.74,y)
 col=mix(col,(.69,.52,.28),band*.80)
 col=mix(col,(.55,.37,.21),smooth(.80,.40,z)*.42)
 col=mix(col,(.19,.12,.075),smooth(-1.49,-1.79,y)*.70)
 col=mix(col,(.11,.085,.061),smooth(.15,.07,z))
 grain=.029*np.sin(x*139+y*197+z*271)+.022*np.cos(x*172-z*143+y*81)
 return np.column_stack([np.clip(col*(1+grain[:,None]),.003,.95),np.ones(n)])
for o in bpy.data.objects:
 if not o.name.startswith('PAN-000054_') or o.type!='MESH':continue
 v=np.empty(len(o.data.vertices)*3,dtype=np.float32);o.data.vertices.foreach_get('co',v);P=v.reshape(-1,3);C=colors(P)
 regions={g.index:g.name[len('_region_'):] for g in o.vertex_groups if g.name.startswith('_region_')}
 labels=[next((regions[g.group] for g in v.groups if g.group in regions),'body') for v in o.data.vertices]
 mask=np.asarray([a=='horn' for a in labels]);x,y,z=(P/.55).T
 if np.any(mask):
  root=smooth(.136,.27,np.abs(x));keratin=mix((.265,.193,.108),(.49,.408,.29),root*.87)
  tips=smooth(.74,.92,z);keratin=mix(keratin,(.59,.523,.41),tips*.73)
  q=P/.55;var=.13*(noise3(q,.027,24829)-.5)+.08*(noise3(q,.012,24830)-.5)
  C[mask,:3]=np.clip(keratin[mask]*(1+var[mask,None]),.012,.65)
 for poly in o.data.polygons:
  for li in poly.loop_indices:
   ix=o.data.loops[li].vertex_index
   if labels[ix]!='head':continue
   u,w=o.data.uv_layers.active.data[li].uv;tile=int(u>=.5)+2*int(w>=.5)
   C[ix]=[(.205,.145,.083,1),(.098,.061,.030,1),(.008,.006,.004,1),(.092,.049,.020,1)][tile]
 layer=o.data.color_attributes.new(name='JuvenileBoarCoat',type='FLOAT_COLOR',domain='POINT');layer.data.foreach_set('color',C.astype(np.float32).reshape(-1))
for mat in bpy.data.materials:
 if not mat.use_nodes or 'JuvenileBoar natural' not in mat.name:continue
 nt=mat.node_tree;bs=nt.nodes.get('Principled BSDF');bs.inputs['Roughness'].default_value=.86;nt.links.remove(bs.inputs['Base Color'].links[0]);v=nt.nodes.new('ShaderNodeVertexColor');v.layer_name='JuvenileBoarCoat'
 atlas=next(n for n in nt.nodes if n.type=='TEX_IMAGE' and n.image and n.image.name.endswith('coat_atlas'));m=nt.nodes.new('ShaderNodeMixRGB');m.blend_type='MULTIPLY';m.inputs[0].default_value=.70;nt.links.new(v.outputs['Color'],m.inputs[1]);nt.links.new(atlas.outputs['Color'],m.inputs[2]);nt.links.new(m.outputs['Color'],bs.inputs['Base Color'])
bpy.ops.wm.save_as_mainfile(filepath=str(out/'JuvenileBoar_working.blend'),compress=True)
print('WILDBOAR_COAT_OK',flush=True)

