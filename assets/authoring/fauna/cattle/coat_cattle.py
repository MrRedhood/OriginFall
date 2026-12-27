"""Original mature domestic draft cattle: near-black slate/brown hide, subtle dust and sparse hair,
dark weathered keratin horn boss and swept crescent horns.
"""
import bpy,math,sys,numpy as np
from pathlib import Path
out=Path(sys.argv[sys.argv.index('--')+1]);out.mkdir(parents=True,exist_ok=True)
def smooth(a,b,x):
 t=np.clip((x-a)/(b-a),0,1);return t*t*(3-2*t)
def mix(a,b,t):return np.asarray(a)*(1-t[:,None])+np.asarray(b)*t[:,None]
def colors(P):
 x,y,z=P.T;ax=np.abs(x);n=len(x)
 col=np.broadcast_to(np.array([.43,.25,.13]),(n,3)).copy()
 dorsal=smooth(1.34,1.82,z)*smooth(.36,.08,ax);col=mix(col,(.29,.17,.095),dorsal*.55)
 belly=smooth(1.27,.80,z)*smooth(.38,.10,ax);col=mix(col,(.70,.52,.31),belly*.70)
 # Irregular lighter patch across face and brisket, dewlap and sock markings.
 pale=smooth(.16,.035,ax)*smooth(-1.15,-1.31,y)*smooth(1.31,1.57,z);col=mix(col,(.78,.68,.52),pale)
 col=mix(col,(.66,.53,.35),smooth(.69,.30,z)*.48)
 nose=smooth(-1.54,-1.77,y);col=mix(col,(.094,.070,.054),nose)
 hx=[.16,.25,.36,.45,.52,.55,.56,.555,.54]
 # Horns bend vertically, distance to actual nearest sculpt points; pale keratin and dark tips.
 pts=np.array([[.16,-1.29,1.63],[.25,-1.27,1.70],[.36,-1.23,1.78],[.45,-1.20,1.86],[.52,-1.17,1.95],[.55,-1.14,2.04],[.56,-1.11,2.13],[.555,-1.09,2.21],[.54,-1.08,2.27]])
 rad=np.array([.082,.074,.062,.051,.039,.030,.022,.013,.004])

 Q=np.column_stack([ax,y,z]);nearest=np.full(n,1e3);along=np.zeros(n)
 for j in range(len(pts)-1):
  V=pts[j+1]-pts[j];t=np.clip(((Q-pts[j])*V).sum(axis=1)/(V*V).sum(),0,1);dist=np.linalg.norm(Q-(pts[j]+t[:,None]*V),axis=1);r=rad[j]*(1-t)+rad[j+1]*t;metric=dist/np.maximum(r,.005);im=metric<nearest;nearest=np.minimum(nearest,metric);along[im]=(j+t[im])/(len(pts)-1)
 horn=smooth(1.4,.7,nearest)*smooth(.17,.23,ax)
 keratin=mix((.72,.61,.43),(.12,.09,.065),smooth(.72,1.,along))

 keratin*=1+(.085*np.sin(along*145))[:,None];col=mix(col,keratin,horn)
 tail=smooth(1.10,1.26,y)*smooth(.87,.44,z);col=mix(col,(.034,.026,.022),tail)
 hoof=smooth(.155,.080,z);col=mix(col,(.045,.039,.035),hoof)
 grain=.042*np.sin(x*197+y*157+z*271)+.024*np.cos(x*139-y*323+z*97)
 return np.column_stack([np.clip(col*(1+grain[:,None]),.004,.92),np.ones(n)])
for o in bpy.data.objects:
 if not o.name.startswith('PAN-000026_') or o.type!='MESH':continue
 v=np.empty(len(o.data.vertices)*3,dtype=np.float32);o.data.vertices.foreach_get('co',v);P=v.reshape(-1,3);C=colors(P)
 regions={g.index:g.name[len('_region_'):] for g in o.vertex_groups if g.name.startswith('_region_')}
 body=np.array([next((regions[g.group] for g in v.groups if g.group in regions),'body')=='body' for v in o.data.vertices])
 for poly in o.data.polygons:
  for li in poly.loop_indices:
   ix=o.data.loops[li].vertex_index
   if body[ix]:continue
   u,w=o.data.uv_layers.active.data[li].uv;tile=int(u>=.5)+2*int(w>=.5)
   C[ix]=[(.033,.025,.020,1),(.052,.034,.024,1),(.004,.003,.002,1),(.056,.029,.009,1)][tile]
 layer=o.data.color_attributes.new(name='CattleCoat',type='FLOAT_COLOR',domain='POINT');layer.data.foreach_set('color',C.astype(np.float32).reshape(-1))
for mat in bpy.data.materials:
 if not mat.use_nodes or 'Cattle natural' not in mat.name:continue
 nt=mat.node_tree;bs=nt.nodes.get('Principled BSDF');nt.links.remove(bs.inputs['Base Color'].links[0]);v=nt.nodes.new('ShaderNodeVertexColor');v.layer_name='CattleCoat';nt.links.new(v.outputs['Color'],bs.inputs['Base Color'])
bpy.ops.wm.save_as_mainfile(filepath=str(out/'Cattle_working.blend'),compress=True)
print('CAPEBUFFALO_COAT_OK',flush=True)

