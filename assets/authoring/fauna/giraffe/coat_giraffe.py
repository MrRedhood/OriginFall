"""Original natural giraffe reticulated irregular russet-brown coat and pale lower limbs.
Three-dimensional deterministic warped Voronoi generated in physical coordinates, not a repeated decal.
"""
import bpy,math,sys,numpy as np
from pathlib import Path
out=Path(sys.argv[sys.argv.index('--')+1]);out.mkdir(parents=True,exist_ok=True)
def smooth(a,b,x):
 t=np.clip((x-a)/(b-a),0,1);return t*t*(3-2*t)
def hashgrid(g,salt):
 x=g[:,0].astype(np.int64);y=g[:,1].astype(np.int64);z=g[:,2].astype(np.int64)
 h=(x*73856093)^(y*19349663)^(z*83492791)^salt
 h=(h^(h>>13))*1274126177;h=h^(h>>16)
 return (h&0xffffffff)/4294967296.
def mix(a,b,t):
 return np.asarray(a)*(1-t[:,None])+np.asarray(b)*t[:,None]
def colors(P):
 x,y,z=P.T;n=len(x)
 Q=P/.315;Q+=np.column_stack([.16*np.sin(4.5*y+3.1*z),.17*np.sin(5*x+2.6*z),.18*np.sin(3.8*x+5.2*y)])
 G=np.floor(Q).astype(np.int64);d1=np.full(n,1e9);d2=d1.copy();seed=np.zeros(n)
 for i in (-1,0,1):
  for j in (-1,0,1):
   for k in (-1,0,1):
    c=G+[i,j,k];r=np.column_stack([hashgrid(c,319),hashgrid(c,1919),hashgrid(c,9127)])
    d=np.sum((c+.12+.76*r-Q)**2,axis=1);prior=d1.copy();better=d<d1;d1=np.minimum(d1,d);d2=np.where(better,prior,np.minimum(d2,d));seed=np.where(better,hashgrid(c,532213),seed)
 # Thick soft irregular cream reticulation lines with natural subsurface variation.
 patch=smooth(.052,.098,np.sqrt(d2)-np.sqrt(d1))
 fade=smooth(.50,1.48,z)*smooth(4.98,4.58,z)
 # lower muzzle smoothly tawny, darker hooves and tail tassel.
 patch*=fade
 grain=.03*np.sin(177*x+219*y+91*z)+.018*np.cos(149*x-103*y+267*z)
 cream=np.array([.53,.395,.232])
 ochre=np.array([.170,.043,.012])*(.76+.49*seed[:,None])
 col=mix(cream,ochre,patch)
 lower=smooth(1.28,.47,z)
 col=mix(col,(.48,.365,.245),lower*.68)
 ventral=smooth(2.55,2.07,z)*smooth(.39,.07,np.abs(x))*smooth(-.95,-.70,y)*smooth(1.17,.89,y)
 col=mix(col,(.58,.42,.265),ventral*.34)
 # Dark narrow mane behind the neck (physically behind each neck center) and black tips.
 center=np.interp(z,[2.7,3.06,3.43,3.82,4.17,4.48],[-.26,-.46,-.58,-.67,-.76,-.84])
 mane=smooth(.09,.02,np.abs(y-center))*smooth(.10,.043,np.abs(x))*smooth(2.66,2.88,z)*smooth(4.54,4.37,z)
 col=mix(col,(.10,.042,.020),mane)
 face=smooth(-1.31,-1.57,y)*smooth(4.37,4.48,z)
 col=mix(col,(.30,.175,.078),face)
 nose=smooth(-1.54,-1.63,y)*smooth(4.40,4.49,z)*smooth(4.66,4.53,z)
 col=mix(col,(.105,.066,.045),nose)
 tips=smooth(4.98,5.065,z)
 col=mix(col,(.10,.046,.020),tips)
 hoof=smooth(.16,.09,z)
 col=mix(col,(.064,.052,.043),hoof)
 tassel=smooth(1.22,1.36,y)*smooth(1.03,.70,z)
 col=mix(col,(.065,.035,.021),tassel)
 ears=smooth(.20,.39,np.abs(x))*smooth(4.65,4.77,z)
 col=mix(col,(.43,.29,.16),ears*.4)
 return np.column_stack([np.clip(col*(1+grain[:,None]),.006,.9),np.ones(n)])
for o in bpy.data.objects:
 if not o.name.startswith('FAU-000014_') or o.type!='MESH':continue
 v=np.empty(len(o.data.vertices)*3,dtype=np.float32);o.data.vertices.foreach_get('co',v);P=v.reshape(-1,3)
 C=colors(P)
 regions={g.index:g.name[len('_region_'):] for g in o.vertex_groups if g.name.startswith('_region_')}
 body=np.array([next((regions[g.group] for g in v.groups if g.group in regions),'body')=='body' for v in o.data.vertices])
 uv=o.data.uv_layers.active.data
 for poly in o.data.polygons:
  for li in poly.loop_indices:
   ix=o.data.loops[li].vertex_index
   if body[ix]:continue
   u,w=uv[li].uv;tile=int(u>=.5)+2*int(w>=.5)
   C[ix]=[(.13,.07,.035,1),(.23,.128,.068,1),(.005,.004,.003,1),(.105,.050,.018,1)][tile]
 layer=o.data.color_attributes.new(name='GiraffeCoat',type='FLOAT_COLOR',domain='POINT');layer.data.foreach_set('color',C.astype(np.float32).reshape(-1))
for mat in bpy.data.materials:
 if not mat.use_nodes or 'Giraffe natural' not in mat.name:continue
 nt=mat.node_tree;bs=nt.nodes.get('Principled BSDF');nt.links.remove(bs.inputs['Base Color'].links[0]);v=nt.nodes.new('ShaderNodeVertexColor');v.layer_name='GiraffeCoat';nt.links.new(v.outputs['Color'],bs.inputs['Base Color'])
bpy.ops.wm.save_as_mainfile(filepath=str(out/'Giraffe_working.blend'),compress=True)
print('GIRAFFE_COAT_OK',flush=True)
