"""Anatomically directed original plains zebra stripe pattern. Continuous warped body, neck,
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
 x,y,z=P.T;n=len(x)
 # Vertical ribcage stripes curve naturally toward ventral midline; wave angle differs by flank.
 bodyphase=6.15*y + .31*np.sin(3.8*z+1.6*y)+.26*np.sin(4.5*z-2.3*y)+.16*np.sin(10.3*z+8.4*y)+.26*np.cos(5.2*x)+.17*x
 b=stripe(bodyphase,.02+.09*np.sin(y*5.8+z*4))
 # Curved diagonal sweeps over rounded croup and hip, distinguish from vertical ribs.
 rumpPhase=3.8*y + 4.5*(z-1.10)+.7*np.sin((y-.58)*3.5)*np.cos((z-1.10)*4)+.16*np.sin(x*11)
 rump=stripe(rumpPhase,.03)
 rumpmask=smooth(.40,.82,y)*smooth(.66,1.02,z)
 b=b*(1-rumpmask)+rump*rumpmask
 # Neck wraps around triangular muscle by projected axial coordinate.
 neckphase=6.1*(-.66*y+.76*z)+.34*np.sin(x*9+z*3)+.21*np.sin(y*8-z*5)+.10*np.cos(x*16+z*11)
 neck=stripe(neckphase,.02+.08*np.sin(z*5))
 neckmask=smooth(-.42,-.78,y)*smooth(1.14,1.47,z)
 b=b*(1-neckmask)+neck*neckmask
 # Narrow horizontal limb bands across legs, lighter irregular distal markings.
 bands=9.3*z + .25*np.sin(y*14+x*8)+.09*np.cos(z*21+y*6)
 legstripe=stripe(bands,-.13)
 legmask=smooth(.97,.70,z)*smooth(.09,.17,np.abs(x))
 b=b*(1-legmask)+legstripe*legmask
 # Fine facial stripes converge toward muzzle and orbit along the skull.
 facephase=9.0*np.abs(x)+6.2*z+4.2*y+.42*np.sin(x*14+z*7)+.25*np.sin(y*14)
 face=stripe(facephase,-.05)
 facemask=smooth(-.99,-1.17,y)*smooth(1.48,1.64,z)
 b=b*(1-facemask)+face*facemask
 # Soft black dorsal stripe/black-white mane. No broad uniform artificial mask.
 maneY=np.interp(z,[1.43,1.60,1.80,1.97,2.08],[-.39,-.55,-.69,-.81,-.94])
 manemask=smooth(.10,.04,np.abs(y-maneY))*smooth(.09,.038,np.abs(x))*smooth(1.40,1.50,z)*smooth(2.15,2.07,z)
 b=b*(1-manemask*.28)+manemask*.28
 top=smooth(1.34,1.46,z)*smooth(.12,.025,np.abs(x))*smooth(-.4,-.15,y)*smooth(.92,.60,y)
 b=np.maximum(b,top*.8);b=smooth(-.09,.09,b)
 # Naturally different organic black/white pigment under short fur.
 grain=.024*np.sin(x*189+y*227+z*300)+.016*np.cos(x*233-z*197+y*105)
 white=np.broadcast_to(np.array([.59,.555,.49]),(n,3))
 black=np.broadcast_to(np.array([.007,.006,.005]),(n,3))
 col=mix(white,black,b)
 nose=smooth(-1.40,-1.57,y)*smooth(1.48,1.59,z)
 col=mix(col,(.045,.040,.036),nose)
 hoof=smooth(.155,.09,z)
 col=mix(col,(.037,.035,.032),hoof)
 tail=smooth(.92,1.07,y)*smooth(.69,.38,z)
 col=mix(col,(.012,.011,.010),tail)
 inner_ear=smooth(2.04,2.16,z)*smooth(.10,.16,np.abs(x))
 col=mix(col,(.13,.105,.086),inner_ear*.25)
 return np.column_stack([np.clip(col*(1+grain[:,None]),.004,.95),np.ones(n)])
for o in bpy.data.objects:
 if not o.name.startswith('FAU-000015_') or o.type!='MESH':continue
 v=np.empty(len(o.data.vertices)*3,dtype=np.float32);o.data.vertices.foreach_get('co',v);P=v.reshape(-1,3);C=colors(P)
 regions={g.index:g.name[len('_region_'):] for g in o.vertex_groups if g.name.startswith('_region_')}
 body=np.array([next((regions[g.group] for g in v.groups if g.group in regions),'body')=='body' for v in o.data.vertices])
 for poly in o.data.polygons:
  for li in poly.loop_indices:
   ix=o.data.loops[li].vertex_index
   if body[ix]:continue
   u,w=o.data.uv_layers.active.data[li].uv;tile=int(u>=.5)+2*int(w>=.5)
   C[ix]=[(.13,.11,.10,1),(.13,.095,.073,1),(.004,.003,.002,1),(.095,.048,.017,1)][tile]
 layer=o.data.color_attributes.new(name='ZebraCoat',type='FLOAT_COLOR',domain='POINT');layer.data.foreach_set('color',C.astype(np.float32).reshape(-1))
for mat in bpy.data.materials:
 if not mat.use_nodes or 'Zebra natural' not in mat.name:continue
 nt=mat.node_tree;bs=nt.nodes.get('Principled BSDF');nt.links.remove(bs.inputs['Base Color'].links[0]);v=nt.nodes.new('ShaderNodeVertexColor');v.layer_name='ZebraCoat';nt.links.new(v.outputs['Color'],bs.inputs['Base Color'])
bpy.ops.wm.save_as_mainfile(filepath=str(out/'Zebra_working.blend'),compress=True)
print('ZEBRA_COAT_OK',flush=True)
