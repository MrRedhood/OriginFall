"""Original mature Cape buffalo: near-black slate/brown hide, subtle dust and sparse hair,
dark weathered keratin horn boss and swept crescent horns.
"""
import bpy,math,sys,numpy as np
from pathlib import Path
out=Path(sys.argv[sys.argv.index('--')+1]);out.mkdir(parents=True,exist_ok=True)
def smooth(a,b,x):
 t=np.clip((x-a)/(b-a),0,1);return t*t*(3-2*t)
def mix(a,b,t):return np.asarray(a)*(1-t[:,None])+np.asarray(b)*t[:,None]
def colors(P):
 x,y,z=P.T;n=len(x);ax=np.abs(x)
 dorsal=smooth(1.24,1.82,z)*smooth(.45,.08,ax)
 ventral=smooth(1.25,.85,z)*smooth(.36,.09,ax)
 col=np.broadcast_to(np.array([.032,.027,.022]),(n,3)).copy()
 col=mix(col,(.016,.015,.014),dorsal*.82)
 col=mix(col,(.051,.042,.033),ventral*.55)
 shoulder=smooth(-.15,-.68,y)*smooth(1.10,1.52,z)
 col=mix(col,(.023,.020,.018),shoulder*.58)
 dust=smooth(.98,.18,z)*(.20+.18*np.sin(y*7+ax*11+z*5)+.12*np.cos(y*13-z*8))
 col=mix(col,(.095,.075,.052),np.clip(dust,0,.35))
 # Slightly sparse dark brown facial fur and textured dark leathery muzzle.
 face=smooth(-1.09,-1.48,y)*smooth(1.67,1.40,z)
 col=mix(col,(.040,.031,.025),face*.80)
 nose=smooth(-1.54,-1.77,y)*smooth(1.07,1.17,z)
 col=mix(col,(.015,.013,.012),nose)
 # Broad joined horn boss, bounded by actual sculpted forehead shape.
 boss=np.exp(-((ax/.315)**4+((y+1.315)/.175)**4+((z-1.65)/.128)**4))
 boss=np.maximum(boss,smooth(.06,.18,ax)*smooth(.37,.25,ax)*smooth(1.50,1.62,z)*smooth(-1.08,-1.22,y))
 hx=[.18,.31,.43,.56,.67,.75,.80,.815,.83]
 hy=np.interp(ax,hx,[-1.29,-1.27,-1.24,-1.20,-1.15,-1.11,-1.09,-1.075,-1.06])
 hz=np.interp(ax,hx,[1.63,1.62,1.55,1.45,1.40,1.44,1.52,1.63,1.75])
 hr=np.interp(ax,hx,[.139,.125,.104,.083,.065,.054,.041,.027,.009])
 dist=np.sqrt((y-hy)**2+(z-hz)**2)
 horn=smooth(.16,.21,ax)*smooth(hr*1.5,hr*.78,dist)
 horn=np.maximum(horn,smooth(.56,.61,ax)*smooth(1.28,1.39,z))
 keratin=mix((.068,.055,.043),(.022,.019,.016),smooth(.33,.83,ax))
 # Small weathered rings/striations on horn, matte irregular boss.
 ridge=.14*np.sin(ax*115+z*40)*smooth(.63,.20,ax)+.055*np.cos(y*83+z*117)
 keratin*=1+ridge[:,None]
 col=mix(col,keratin,np.maximum(horn,boss))
 tail=smooth(1.10,1.26,y)*smooth(.87,.44,z);col=mix(col,(.010,.009,.008),tail)
 hoof=smooth(.155,.080,z);col=mix(col,(.024,.021,.018),hoof)
 # Fine, low contrast hair and skin mottling, not fleece.
 grain=.038*np.sin(x*197+y*157+z*271)+.023*np.cos(x*139-y*323+z*97)+.015*np.sin(x*293-z*263)
 return np.column_stack([np.clip(col*(1+grain[:,None]),.004,.32),np.ones(n)])
for o in bpy.data.objects:
 if not o.name.startswith('FAU-000017_') or o.type!='MESH':continue
 v=np.empty(len(o.data.vertices)*3,dtype=np.float32);o.data.vertices.foreach_get('co',v);P=v.reshape(-1,3);C=colors(P)
 regions={g.index:g.name[len('_region_'):] for g in o.vertex_groups if g.name.startswith('_region_')}
 body=np.array([next((regions[g.group] for g in v.groups if g.group in regions),'body')=='body' for v in o.data.vertices])
 for poly in o.data.polygons:
  for li in poly.loop_indices:
   ix=o.data.loops[li].vertex_index
   if body[ix]:continue
   u,w=o.data.uv_layers.active.data[li].uv;tile=int(u>=.5)+2*int(w>=.5)
   C[ix]=[(.033,.025,.020,1),(.052,.034,.024,1),(.004,.003,.002,1),(.056,.029,.009,1)][tile]
 layer=o.data.color_attributes.new(name='CapeBuffaloCoat',type='FLOAT_COLOR',domain='POINT');layer.data.foreach_set('color',C.astype(np.float32).reshape(-1))
for mat in bpy.data.materials:
 if not mat.use_nodes or 'CapeBuffalo natural' not in mat.name:continue
 nt=mat.node_tree;bs=nt.nodes.get('Principled BSDF');nt.links.remove(bs.inputs['Base Color'].links[0]);v=nt.nodes.new('ShaderNodeVertexColor');v.layer_name='CapeBuffaloCoat';nt.links.new(v.outputs['Color'],bs.inputs['Base Color'])
bpy.ops.wm.save_as_mainfile(filepath=str(out/'CapeBuffalo_working.blend'),compress=True)
print('CAPEBUFFALO_COAT_OK',flush=True)
