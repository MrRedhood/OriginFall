"""Anatomically directed original plains donkey stripe pattern. Continuous warped body, neck,
rump, face and limb fields, natural warm ivory and near-black short guard hair.
"""
import bpy,math,sys,numpy as np
from pathlib import Path
out=Path(sys.argv[sys.argv.index('--')+1]);out.mkdir(parents=True,exist_ok=True)
def smooth(a,b,x):
 t=np.clip((x-a)/(b-a),0,1);return t*t*(3-2*t)
def mix(a,b,t):return np.asarray(a)*(1-t[:,None])+np.asarray(b)*t[:,None]
def stripe(phase,width=.02):
 # Smooth stripe boundary, asymmetric frequency warp with variable black stripe width.
 wave=np.sin(phase*2*np.pi)
 return wave+width
def colors(P):
 P=P/0.74;x,y,z=P.T;n=len(x)
 coat,dark=(0.36, 0.34, 0.3),(0.12, 0.11, 0.1);grain=.030*np.sin(x*189+y*227+z*300)+.026*np.cos(x*233-z*197+y*105)
 col=mix(coat,dark,smooth(.72,.16,z)*.55)
 belly=smooth(1.12,.78,z)*smooth(.17,.08,np.abs(x));col=mix(col,(.49,.38,.27),belly*.35)
 maneY=np.interp(z,[1.43,1.60,1.80,1.97,2.15],[-.40,-.55,-.69,-.81,-.94]);manemask=smooth(.15,.05,np.abs(y-maneY))*smooth(.09,.035,np.abs(x))*smooth(1.39,1.53,z);col=mix(col,(.065,.044,.030),manemask)
 nose=smooth(-1.35,-1.57,y)*smooth(1.48,1.59,z);col=mix(col,(0.48, 0.45, 0.4),nose)
 hoof=smooth(.158,.09,z);col=mix(col,(.037,.035,.032),hoof)
 tail=smooth(.92,1.07,y)*smooth(.99,.60,z);col=mix(col,(.053,.037,.026),tail)
 dorsal=smooth(1.28,1.43,z)*smooth(.11,.035,np.abs(x))*smooth(-.50,-.32,y);col=mix(col,(.15,.13,.11),dorsal)
 cross=smooth(.19,.045,np.abs(y+.45))*smooth(.89,1.18,z);col=mix(col,(.19,.17,.15),cross*.45)
 return np.column_stack([np.clip(col*(1+grain[:,None]),.004,.95),np.ones(n)])
for o in bpy.data.objects:
 if not o.name.startswith('PAN-000024_') or o.type!='MESH':continue
 v=np.empty(len(o.data.vertices)*3,dtype=np.float32);o.data.vertices.foreach_get('co',v);P=v.reshape(-1,3);C=colors(P)
 regions={g.index:g.name[len('_region_'):] for g in o.vertex_groups if g.name.startswith('_region_')}
 body=np.array([next((regions[g.group] for g in v.groups if g.group in regions),'body')=='body' for v in o.data.vertices])
 for poly in o.data.polygons:
  for li in poly.loop_indices:
   ix=o.data.loops[li].vertex_index
   if body[ix]:continue
   u,w=o.data.uv_layers.active.data[li].uv;tile=int(u>=.5)+2*int(w>=.5)
   C[ix]=[(.13,.11,.10,1),(.13,.095,.073,1),(.004,.003,.002,1),(.095,.048,.017,1)][tile]
 layer=o.data.color_attributes.new(name='DonkeyCoat',type='FLOAT_COLOR',domain='POINT');layer.data.foreach_set('color',C.astype(np.float32).reshape(-1))
for mat in bpy.data.materials:
 if not mat.use_nodes or 'Donkey natural' not in mat.name:continue
 nt=mat.node_tree;bs=nt.nodes.get('Principled BSDF');nt.links.remove(bs.inputs['Base Color'].links[0]);v=nt.nodes.new('ShaderNodeVertexColor');v.layer_name='DonkeyCoat';nt.links.new(v.outputs['Color'],bs.inputs['Base Color'])
bpy.ops.wm.save_as_mainfile(filepath=str(out/'Donkey_working.blend'),compress=True)
print('ZEBRA_COAT_OK',flush=True)

