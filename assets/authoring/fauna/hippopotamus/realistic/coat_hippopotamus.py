"""Original adult hippo skin: smooth slate/umber hide, warm rosy exposed folds, skin pores,
dark lips and visible mouth surfaces. No fleece or dense hair geometry."""
import bpy,math,sys,numpy as np
from pathlib import Path
out=Path(sys.argv[sys.argv.index('--')+1]);out.mkdir(parents=True,exist_ok=True)
def smooth(a,b,x):
 t=np.clip((x-a)/(b-a),0,1);return t*t*(3-2*t)
def mix(a,b,t):return np.asarray(a)*(1-t[:,None])+np.asarray(b)*t[:,None]
def colors(P):
 x,y,z=P.T;n=len(x);ax=np.abs(x)
 col=np.broadcast_to(np.array([.060,.055,.053]),(n,3)).copy()
 dorsal=smooth(1.02,1.60,z)*smooth(.58,.10,ax)
 col=mix(col,(.029,.031,.034),dorsal*.72)
 belly=smooth(.92,.51,z)*smooth(.57,.14,ax)
 col=mix(col,(.113,.076,.069),belly*.43)
 side=smooth(.26,.58,ax)*smooth(.48,.86,z)*smooth(1.45,1.05,z)
 col=mix(col,(.088,.065,.061),side*.25)
 # Hippos naturally have warmer pinkish hues around mouth, ears and eyelids.
 muzzle=smooth(-1.40,-1.94,y)*smooth(.68,.85,z)
 col=mix(col,(.092,.058,.050),muzzle*.54)
 eyearea=np.exp(-((ax-.28)/.13)**2-((y+1.32)/.18)**2-((z-1.25)/.14)**2)
 col=mix(col,(.045,.035,.035),eyearea*.65)
 ears=np.exp(-((ax-.30)/.09)**2-((y+1.00)/.10)**2-((z-1.34)/.11)**2)
 col=mix(col,(.111,.057,.053),ears*.60)
 nose=np.exp(-((ax-.23)/.15)**2-((y+2.03)/.17)**2-((z-1.05)/.10)**2)
 col=mix(col,(.057,.038,.034),nose*.65)
 # Skin folds and faint mottling, restrained and non-periodic.
 neck=smooth(-.65,-1.03,y)*smooth(1.41,.98,z)
 wrinkles=.036*np.sin(y*24+z*12+np.sin(ax*19))*neck+.018*np.sin(y*73+x*41+z*39)
 mottled=.026*np.sin(x*16+y*17-z*23)+.017*np.cos(x*39+y*53+z*37)
 fine=.013*np.sin(x*281+y*191+z*307)+.009*np.cos(x*353-z*271)
 toes=smooth(.13,.052,z);col=mix(col,(.102,.080,.069),toes*.68)
 return np.column_stack([np.clip(col*(1+wrinkles[:,None]+mottled[:,None]+fine[:,None]),.008,.7),np.ones(n)])
for o in bpy.data.objects:
 if not o.name.startswith('FAU-000018_') or o.type!='MESH':continue
 v=np.empty(len(o.data.vertices)*3,dtype=np.float32);o.data.vertices.foreach_get('co',v);P=v.reshape(-1,3);C=colors(P)
 regions={g.index:g.name[len('_region_'):] for g in o.vertex_groups if g.name.startswith('_region_')}
 labels=[next((regions[g.group] for g in v.groups if g.group in regions),'body') for v in o.data.vertices]
 for ix,rg in enumerate(labels):
  if rg=='jaw':
   t=.65*smooth(-1.4,-2.03,np.array([P[ix,1]]))[0];C[ix]=C[ix]*(1-t)+np.asarray([.095,.057,.050,1])*t
  elif rg=='mouth_upper':C[ix]=(.078,.025,.023,1)
  elif rg=='mouth_lower':C[ix]=(.21,.068,.063,1)
  elif rg.startswith('tooth'):C[ix]=(.66,.54,.36,1)
 for poly in o.data.polygons:
  for li in poly.loop_indices:
   ix=o.data.loops[li].vertex_index
   if labels[ix]!='head':continue
   u,w=o.data.uv_layers.active.data[li].uv;tile=int(u>=.5)+2*int(w>=.5)
   C[ix]=[(.12,.055,.046,1),(.20,.085,.069,1),(.008,.006,.005,1),(.11,.046,.025,1)][tile]
 layer=o.data.color_attributes.new(name='HippopotamusCoat',type='FLOAT_COLOR',domain='POINT');layer.data.foreach_set('color',C.astype(np.float32).reshape(-1))
for mat in bpy.data.materials:
 if not mat.use_nodes or 'Hippopotamus natural' not in mat.name:continue
 nt=mat.node_tree;bs=nt.nodes.get('Principled BSDF');bs.inputs['Roughness'].default_value=.69;nt.links.remove(bs.inputs['Base Color'].links[0]);v=nt.nodes.new('ShaderNodeVertexColor');v.layer_name='HippopotamusCoat';nt.links.new(v.outputs['Color'],bs.inputs['Base Color'])
bpy.ops.wm.save_as_mainfile(filepath=str(out/'Hippopotamus_working.blend'),compress=True)
print('HIPPOPOTAMUS_COAT_OK',flush=True)

