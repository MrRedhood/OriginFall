"""Adult blue wildebeest, naturally slate tawny-brown coat, darker shoulder bars, dark forehead,
coarse black mane/beard/tail, distinct keratin horns and cloven hooves.
"""
import bpy,math,sys,numpy as np
from pathlib import Path
out=Path(sys.argv[sys.argv.index('--')+1]);out.mkdir(parents=True,exist_ok=True)
def smooth(a,b,x):
 t=np.clip((x-a)/(b-a),0,1);return t*t*(3-2*t)
def mix(a,b,t):return np.asarray(a)*(1-t[:,None])+np.asarray(b)*t[:,None]
def colors(P):
 x,y,z=P.T;n=len(x);ax=np.abs(x)
 dorsal=smooth(1.18,1.63,z)*smooth(.40,.07,ax)
 ventral=smooth(1.18,.85,z)*smooth(.30,.06,ax)
 # Dimensioned body coat: subtly blue-grey neck and shoulders, brownish slate flank.
 col=np.broadcast_to(np.array([.145,.138,.120]),(n,3)).copy()
 col=mix(col,(.068,.068,.062),dorsal*.78)
 col=mix(col,(.19,.175,.152),ventral*.64)
 shoulder=smooth(-.10,-.61,y)*smooth(1.10,1.45,z)
 col=mix(col,(.112,.111,.104),shoulder*.68)
 # Wildebeest shoulder and flank vertical shadow bars, not zebra-like markings.
 wave=np.sin((6.0*y+.31*np.sin(z*7)+.19*np.cos(ax*10)+.12*np.sin(y*18+z*14))*2*np.pi)
 bar=smooth(.30,.83,wave)*smooth(-1.08,-.70,y)*smooth(.55,.13,y)*smooth(.95,1.20,z)*smooth(.06,.19,ax)
 col=mix(col,(.068,.059,.048),bar*.42)
 face=smooth(-1.05,-1.31,y)*smooth(1.65,1.48,z);forehead=smooth(-1.03,-1.19,y)*smooth(1.38,1.58,z)*smooth(.19,.10,ax)
 col=mix(col,(.026,.024,.022),np.maximum(face,forehead))
 nose=smooth(-1.42,-1.62,y)*smooth(1.03,1.13,z);col=mix(col,(.033,.029,.027),nose)
 # Beard extends below mandible and back into neck; black coarse pigmented tuft.
 beard=smooth(-1.43,-1.25,y)*smooth(-.95,-1.13,y)*smooth(1.30,1.13,z)*smooth(.23,.13,ax)
 col=mix(col,(.016,.014,.012),beard)
 mane=smooth(1.54,1.72,z)*smooth(.19,.07,ax)*smooth(-1.17,-1.04,y)*smooth(-.25,-.43,y)
 col=mix(col,(.019,.017,.014),mane)
 # Horn surface follows independently sculpted curved centerline; color based on distance.
 hx=[.10,.19,.29,.40,.50,.56,.585,.60,.62]
 hy=np.interp(ax,hx,[-1.14,-1.12,-1.09,-1.055,-1.0,-.96,-.93,-.91,-.90])
 hz=np.interp(ax,hx,[1.60,1.61,1.57,1.515,1.525,1.59,1.68,1.79,1.80])
 hr=np.interp(ax,hx,[.105,.095,.080,.062,.047,.036,.022,.009,.006]);dist=np.sqrt((y-hy)**2+(z-hz)**2)
 horn=smooth(.075,.15,ax)*smooth(hr*1.45,hr*.72,dist)*smooth(1.39,1.51,z)
 horn=np.maximum(horn,smooth(.43,.48,ax)*smooth(1.40,1.51,z))
 keratin=mix((.075,.064,.052),(.018,.014,.012),smooth(.32,.60,ax))
 rib=.065*np.sin(ax*143)*smooth(.45,.16,ax)
 keratin*=1+rib[:,None];col=mix(col,keratin,horn)
 tail=smooth(.91,1.055,y)*smooth(.96,.57,z);col=mix(col,(.018,.015,.013),tail)
 hoof=smooth(.155,.080,z);col=mix(col,(.045,.039,.035),hoof)
 lower=smooth(.72,.27,z);col=mix(col,(.132,.119,.099),lower*.45)
 # Small spatial mottling and directionally varied hair glint (not repeated wide striping).
 grain=.035*np.sin(x*201+y*163+z*287)+.021*np.cos(x*137-y*331+z*88)+.014*np.sin(x*311-z*269)
 return np.column_stack([np.clip(col*(1+grain[:,None]),.005,.85),np.ones(n)])
for o in bpy.data.objects:
 if not o.name.startswith('FAU-000016_') or o.type!='MESH':continue
 v=np.empty(len(o.data.vertices)*3,dtype=np.float32);o.data.vertices.foreach_get('co',v);P=v.reshape(-1,3);C=colors(P)
 regions={g.index:g.name[len('_region_'):] for g in o.vertex_groups if g.name.startswith('_region_')}
 body=np.array([next((regions[g.group] for g in v.groups if g.group in regions),'body')=='body' for v in o.data.vertices])
 for poly in o.data.polygons:
  for li in poly.loop_indices:
   ix=o.data.loops[li].vertex_index
   if body[ix]:continue
   u,w=o.data.uv_layers.active.data[li].uv;tile=int(u>=.5)+2*int(w>=.5)
   C[ix]=[(.06,.045,.032,1),(.10,.075,.057,1),(.005,.004,.003,1),(.105,.048,.016,1)][tile]
 layer=o.data.color_attributes.new(name='WildebeestCoat',type='FLOAT_COLOR',domain='POINT');layer.data.foreach_set('color',C.astype(np.float32).reshape(-1))
for mat in bpy.data.materials:
 if not mat.use_nodes or 'Wildebeest natural' not in mat.name:continue
 nt=mat.node_tree;bs=nt.nodes.get('Principled BSDF');nt.links.remove(bs.inputs['Base Color'].links[0]);v=nt.nodes.new('ShaderNodeVertexColor');v.layer_name='WildebeestCoat';nt.links.new(v.outputs['Color'],bs.inputs['Base Color'])
bpy.ops.wm.save_as_mainfile(filepath=str(out/'Wildebeest_working.blend'),compress=True)
print('WILDEBEEST_COAT_OK',flush=True)
