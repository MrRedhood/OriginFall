"""Adult Bactrian camel summer coat, original natural sandy-tawny short guard hair and darker
longer throat mane, muzzle, knee callosities and tail brush. No woolly fleece style."""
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
 x,y,z=P.T;n=len(x);ax=np.abs(x)
 broad=noise3(P,.32,1357);mid=noise3(P,.095,536);fine=noise3(P,.022,957)
 col=np.broadcast_to(np.array([.155,.094,.046]),(n,3)).copy()
 dorsal=smooth(1.70,2.52,z)*smooth(.42,.12,ax)
 col=mix(col,(.055,.029,.011),dorsal*.78)
 ventral=smooth(1.66,1.22,z)*smooth(.38,.09,ax)
 col=mix(col,(.226,.144,.072),ventral*.56)
 # Sun-faded lighter outer flank and dusty lower legs; mottling is natural coat variation.
 sun=np.clip((broad-.25)*1.3,0,.65)*smooth(.22,.44,ax)*smooth(1.23,1.72,z)
 col=mix(col,(.252,.168,.084),sun*.65)
 lower=smooth(1.05,.27,z)
 col=mix(col,(.206,.145,.075),lower*.42)
 # Longer darker natural throat mane and shaded front chest/neck edges.
 mane=np.exp(-((y+1.24)/.44)**2)*smooth(2.22,1.61,z)*smooth(.36,.12,ax)
 col=mix(col,(.026,.013,.006),mane*.99)
 nape=smooth(1.88,2.44,z)*smooth(-1.91,-1.62,y)*smooth(-1.10,-1.42,y)*smooth(.19,.055,ax)
 col=mix(col,(.073,.040,.017),nape*.65)
 # Head/face darker near nostrils/lips; eyes subtly outlined, not cartoon markings.
 face=smooth(-1.82,-2.17,y)*smooth(2.54,2.27,z)
 col=mix(col,(.060,.039,.021),face*.74)
 nose=smooth(-2.12,-2.23,y)
 col=mix(col,(.038,.027,.020),nose*.77)
 eye=np.exp(-((ax-.13)/.060)**2-((y+1.74)/.12)**2-((z-2.49)/.065)**2)
 col=mix(col,(.059,.035,.021),eye*.60)
 ears=smooth(2.55,2.75,z)*smooth(.105,.18,ax);col=mix(col,(.101,.063,.036),ears*.5)
 # Front knee oval callosity, chest contact callus, broad foot pads.
 knee=np.exp(-((ax-.283)/.062)**2-((y+.885)/.055)**2-((z-.779)/.092)**2)
 col=mix(col,(.071,.047,.027),knee*.73)
 chestpad=np.exp(-((x)/.20)**2-((y+.63)/.26)**2-((z-1.31)/.10)**2)
 col=mix(col,(.095,.059,.031),chestpad*.43)
 pad=smooth(.16,.065,z);col=mix(col,(.060,.042,.028),pad*.67)
 tail=smooth(1.20,1.38,y)*smooth(.96,.65,z);col=mix(col,(.044,.027,.016),tail)
 grain=.36*(broad-.5)+.23*(mid-.5)+.15*(fine-.5)+.018*np.sin(x*200+y*160+z*87)+.010*np.cos(x*270-z*121)
 return np.column_stack([np.clip(col*(1+grain[:,None]),.006,.68),np.ones(n)])
for o in bpy.data.objects:
 if not o.name.startswith('FAU-000020_') or o.type!='MESH':continue
 v=np.empty(len(o.data.vertices)*3,dtype=np.float32);o.data.vertices.foreach_get('co',v);P=v.reshape(-1,3);C=colors(P)
 regions={g.index:g.name[len('_region_'):] for g in o.vertex_groups if g.name.startswith('_region_')}
 labels=[next((regions[g.group] for g in v.groups if g.group in regions),'body') for v in o.data.vertices]
 for poly in o.data.polygons:
  for li in poly.loop_indices:
   ix=o.data.loops[li].vertex_index
   if labels[ix]!='head':continue
   u,w=o.data.uv_layers.active.data[li].uv;tile=int(u>=.5)+2*int(w>=.5)
   C[ix]=[(.10,.057,.031,1),(.13,.075,.045,1),(.005,.003,.002,1),(.012,.006,.003,1)][tile]
 layer=o.data.color_attributes.new(name='CamelCoat',type='FLOAT_COLOR',domain='POINT');layer.data.foreach_set('color',C.astype(np.float32).reshape(-1))
for mat in bpy.data.materials:
 if not mat.use_nodes or 'Camel natural' not in mat.name:continue
 nt=mat.node_tree;bs=nt.nodes.get('Principled BSDF');bs.inputs['Roughness'].default_value=.86;nt.links.remove(bs.inputs['Base Color'].links[0]);v=nt.nodes.new('ShaderNodeVertexColor');v.layer_name='CamelCoat'
 atlas=next(n for n in nt.nodes if n.type=='TEX_IMAGE' and n.image and n.image.name.endswith('coat_atlas'));m=nt.nodes.new('ShaderNodeMixRGB');m.blend_type='MULTIPLY';m.inputs[0].default_value=.70;nt.links.new(v.outputs['Color'],m.inputs[1]);nt.links.new(atlas.outputs['Color'],m.inputs[2]);nt.links.new(m.outputs['Color'],bs.inputs['Base Color'])
bpy.ops.wm.save_as_mainfile(filepath=str(out/'Camel_working.blend'),compress=True)
print('CAMEL_COAT_OK',flush=True)
