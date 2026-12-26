"""Adult white-rhino-like phenotype: coarse dusty grey-brown hide, physically sized irregular
skin mottling and dark fold creases. Weathered keratin horns with irregular ridges.
"""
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
 broad=noise3(P,.37,1357);mid=noise3(P,.105,536);fine=noise3(P,.026,957);pores=noise3(P,.012,733)
 col=np.broadcast_to(np.array([.086,.082,.076]),(n,3)).copy()
 dorsal=smooth(1.26,1.95,z)*smooth(.57,.12,ax)
 col=mix(col,(.048,.047,.044),dorsal*.60)
 ventral=smooth(1.23,.67,z)*smooth(.47,.08,ax)
 col=mix(col,(.115,.10,.085),ventral*.42)
 # Natural dried mud/dust deposits vary organically with outer flank and underside, not patterned stripes.
 dust=np.clip((broad-.33)*1.55,0,.66)*smooth(.43,.60,ax)*smooth(.65,1.14,z)
 col=mix(col,(.165,.143,.116),dust*.81)
 lowdust=np.clip((mid-.24)*1.35,0,.63)*smooth(.91,.22,z)
 col=mix(col,(.124,.108,.089),lowdust*.42)
 # Skin folds follow actual sculpted neck/shoulder wrinkles with subtle dark crease shadowing.
 neck=np.exp(-((y+.96)/.32)**2)*smooth(.24,.40,ax)*smooth(.57,.84,z)
 fold=neck*(.35*np.exp(-((y+.96+.11*(z-1.15))/.041)**2)+.23*np.exp(-((y+1.16+.14*(z-1.13))/.037)**2))
 flank=np.exp(-((y-.20)/.90)**2)*smooth(.31,.49,ax)*smooth(.62,.87,z)*smooth(1.87,1.64,z)
 fold+=flank*np.exp(-((y-.65+.10*(z-.95))/.065)**2)*.14
 col=mix(col,(.037,.034,.030),np.clip(fold,0,.55))
 # Darker worn facial skin and muzzle, slight pigment variation around small eyes/ears.
 face=smooth(-1.38,-2.13,y)*smooth(1.31,.88,z)
 col=mix(col,(.075,.065,.056),face*.42)
 nose=np.exp(-((ax-.12)/.15)**2-((y+2.28)/.18)**2-((z-.875)/.12)**2)
 col=mix(col,(.045,.038,.032),nose*.70)
 eye=np.exp(-((ax-.22)/.082)**2-((y+1.49)/.14)**2-((z-1.17)/.09)**2)
 col=mix(col,(.050,.047,.044),eye*.65)
 ears=smooth(1.36,1.68,z)*smooth(.12,.24,ax)*smooth(-1.62,-1.40,y)
 col=mix(col,(.052,.039,.033),ears*.64)
 # Horn masks follow the original nasal centerline, dark weathered root, lighter worn tip.
 for zs,ys,rs in [([1.04,1.18,1.34,1.51,1.68,1.79],[-1.98,-2.005,-1.975,-1.927,-1.86,-1.78],[.114,.104,.084,.061,.037,.008]),([1.25,1.37,1.48,1.58],[-1.63,-1.63,-1.60,-1.57],[.087,.072,.046,.008])]:
  hy=np.interp(z,zs,ys);hr=np.interp(z,zs,rs);dist=np.sqrt(x*x+(y-hy)**2)
  hm=smooth(zs[0]-.025,zs[0]+.06,z)*smooth(hr*1.52,hr*.77,dist)*smooth(zs[-1]+.035,zs[-1]+.005,z)
  worn=smooth(zs[0],zs[-1],z);horn=mix((.081,.068,.052),(.195,.160,.114),worn)
  stria=.095*np.sin(z*110+ax*80+mid*4)+.07*(fine-.5)
  horn*=1+stria[:,None];col=mix(col,horn,hm)
 tail=smooth(1.41,1.54,y)*smooth(.89,.68,z);col=mix(col,(.026,.023,.020),tail)
 hoof=smooth(.18,.070,z);col=mix(col,(.052,.044,.039),hoof*.82)
 # Multiscale non-repeating variation visible in HQ and baked R0, with restrained pore contrast.
 grain=.30*(broad-.5)+.21*(mid-.5)+.13*(fine-.5)+.075*(pores-.5)
 return np.column_stack([np.clip(col*(1+grain[:,None]),.008,.65),np.ones(n)])
for o in bpy.data.objects:
 if not o.name.startswith('FAU-000019_') or o.type!='MESH':continue
 v=np.empty(len(o.data.vertices)*3,dtype=np.float32);o.data.vertices.foreach_get('co',v);P=v.reshape(-1,3);C=colors(P)
 regions={g.index:g.name[len('_region_'):] for g in o.vertex_groups if g.name.startswith('_region_')}
 labels=[next((regions[g.group] for g in v.groups if g.group in regions),'body') for v in o.data.vertices]
 for poly in o.data.polygons:
  for li in poly.loop_indices:
   ix=o.data.loops[li].vertex_index
   if labels[ix]!='head':continue
   u,w=o.data.uv_layers.active.data[li].uv;tile=int(u>=.5)+2*int(w>=.5)
   C[ix]=[(.077,.054,.046,1),(.103,.063,.052,1),(.005,.004,.003,1),(.022,.014,.008,1)][tile]
 layer=o.data.color_attributes.new(name='RhinocerosCoat',type='FLOAT_COLOR',domain='POINT');layer.data.foreach_set('color',C.astype(np.float32).reshape(-1))
for mat in bpy.data.materials:
 if not mat.use_nodes or 'Rhinoceros natural' not in mat.name:continue
 nt=mat.node_tree;bs=nt.nodes.get('Principled BSDF');bs.inputs['Roughness'].default_value=.84;nt.links.remove(bs.inputs['Base Color'].links[0]);v=nt.nodes.new('ShaderNodeVertexColor');v.layer_name='RhinocerosCoat';atlas=next(n for n in nt.nodes if n.type=='TEX_IMAGE' and n.image and n.image.name.endswith('coat_atlas'));m=nt.nodes.new('ShaderNodeMixRGB');m.blend_type='MULTIPLY';m.inputs[0].default_value=.70;nt.links.new(v.outputs['Color'],m.inputs[1]);nt.links.new(atlas.outputs['Color'],m.inputs[2]);nt.links.new(m.outputs['Color'],bs.inputs['Base Color'])
bpy.ops.wm.save_as_mainfile(filepath=str(out/'Rhinoceros_working.blend'),compress=True)
print('RHINOCEROS_COAT_OK',flush=True)
