"""Adult silverback short black-charcoal hair, naturally grey dorsal mantle and bare facial/hand skin."""
import bpy,math,sys
from pathlib import Path
out=Path(sys.argv[sys.argv.index('--')+1]);out.mkdir(parents=True,exist_ok=True)
def clamp(x):return min(1,max(0,x))
def mix(a,b,t):return tuple(x*(1-t)+y*t for x,y in zip(a,b))
def smooth(a,b,x):
 t=clamp((x-a)/(b-a));return t*t*(3-2*t)
for o in bpy.data.objects:
 if not o.name.startswith('FAU-000011_') or o.type!='MESH':continue
 regions={g.index:g.name[len('_region_'):] for g in o.vertex_groups if g.name.startswith('_region_')}
 layer=o.data.color_attributes.new(name='GorillaCoat',type='FLOAT_COLOR',domain='POINT')
 for v,c in zip(o.data.vertices,layer.data):
  x,y,z=v.co;rg=next((regions[g.group] for g in v.groups if g.group in regions),'body')
  if rg!='body':c.color=(.014,.011,.009,1);continue
  fine=.095*math.sin(y*147+x*197+2.1*math.sin(z*25+x*28))+.045*math.cos(y*203+x*309-z*75)+.028*math.sin(z*131+x*93)
  coarse=.035*math.sin(y*12+x*17+z*18)
  black=(.012,.011,.010);silver=(.17,.164,.15);skin=(.026,.020,.017)
  # Silver-saddle fading organically into lateral black sides; no dyed stripes.
  silverback=smooth(-.14,.17,y)*smooth(.81,1.15,z)*smooth(.44,.18,abs(x))
  silverback=max(silverback,.7*math.exp(-((y-.29)/.37)**2-((z-1.15)/.26)**2)*smooth(.44,.26,abs(x)))
  col=mix(black,silver,silverback)
  face=smooth(-.75,-.84,y)*smooth(1.63,1.54,z)*smooth(1.13,1.25,z)*smooth(.23,.18,abs(x))
  ears=math.exp(-((abs(x)-.208)/.067)**2-((y+.69)/.069)**2-((z-1.43)/.076)**2)
  forehands=smooth(.34,.19,z)*smooth(.34,.425,abs(x))*smooth(-.34,-.50,y)
  rearfeet=smooth(.26,.14,z)*smooth(.12,.21,y)
  chest=smooth(-.29,-.42,y)*smooth(.85,1.04,z)*smooth(1.48,1.32,z)*smooth(.4,.26,abs(x))*.25
  bare=max(face,ears*.78,forehands,rearfeet,chest)
  col=mix(col,skin,bare)
  # Restrained nose and lips reflect leathery dark charcoal.
  nose=math.exp(-((y+.941)/.05)**2-((z-1.41)/.066)**2-((x)/.101)**2)
  col=mix(col,(.012,.010,.009),nose*.75)
  wrinkle=(.004*math.sin(z*102+1.8*math.sin(x*38))+.002*math.cos(z*173+x*17))*face
  c.color=(*[max(.006,min(.40,a*(1+fine*(1-bare*.8)+coarse)+wrinkle)) for a in col],1)
 for poly in o.data.polygons:
  for li in poly.loop_indices:
   ix=o.data.loops[li].vertex_index;v=o.data.vertices[ix];rg=next((regions[g.group] for g in v.groups if g.group in regions),'body')
   if rg=='body':continue
   u,w=o.data.uv_layers.active.data[li].uv;tile=int(u>=.5)+2*int(w>=.5)
   colors=[(.014,.012,.011),(.024,.018,.015),(.004,.003,.002),(.090,.046,.019)]
   layer.data[ix].color=(*colors[tile],1)
for mat in bpy.data.materials:
 if not mat.use_nodes or 'Gorilla natural' not in mat.name:continue
 nt=mat.node_tree;bs=nt.nodes.get('Principled BSDF');nt.links.remove(bs.inputs['Base Color'].links[0]);v=nt.nodes.new('ShaderNodeVertexColor');v.layer_name='GorillaCoat';nt.links.new(v.outputs['Color'],bs.inputs['Base Color'])
bpy.ops.wm.save_as_mainfile(filepath=str(out/'Gorilla_working.blend'),compress=True)
print('GORILLA_COAT_OK',flush=True)

