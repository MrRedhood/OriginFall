"""Adult silverback short black-charcoal hair, naturally grey dorsal mantle and bare facial/hand skin."""
import bpy,math,sys
from pathlib import Path
out=Path(sys.argv[sys.argv.index('--')+1]);out.mkdir(parents=True,exist_ok=True)
def clamp(x):return min(1,max(0,x))
def mix(a,b,t):return tuple(x*(1-t)+y*t for x,y in zip(a,b))
def smooth(a,b,x):
 t=clamp((x-a)/(b-a));return t*t*(3-2*t)
for o in bpy.data.objects:
 if not o.name.startswith('FAU-000012_') or o.type!='MESH':continue
 regions={g.index:g.name[len('_region_'):] for g in o.vertex_groups if g.name.startswith('_region_')}
 layer=o.data.color_attributes.new(name='ChimpanzeeCoat',type='FLOAT_COLOR',domain='POINT')
 for v,c in zip(o.data.vertices,layer.data):
  x,y,z=v.co;rg=next((regions[g.group] for g in v.groups if g.group in regions),'body')
  if rg!='body':c.color=(.014,.011,.009,1);continue
  fine=.15*math.sin(y*147+x*197+2.1*math.sin(z*25+x*28))+.075*math.cos(y*203+x*309-z*75)+.028*math.sin(z*131+x*93)
  coarse=.035*math.sin(y*12+x*17+z*18)
  black=(.011,.009,.007);skin=(.058,.040,.028)
  # Short black-brown hair, sparser brown cheek edges and pale matte face with mottled mature skin.
  face=smooth(-.67,-.746,y)*smooth(1.39,1.31,z)*smooth(1.01,1.07,z)*smooth(.18,.115,abs(x))
  ears=math.exp(-((abs(x)-.18)/.070)**2-((y+.61)/.065)**2-((z-1.22)/.07)**2)
  forehands=smooth(.24,.14,z)*smooth(.28,.35,abs(x))*smooth(-.30,-.44,y)
  rearfeet=smooth(.18,.09,z)*smooth(.12,.21,y)
  chest=.54*smooth(-.22,-.38,y)*smooth(.66,.82,z)*smooth(1.22,1.06,z)*smooth(.24,.09,abs(x))
  bare=max(face,ears*.95,forehands*.78,rearfeet*.76,chest)
  gray=.21*math.exp(-((y+.68)/.17)**2-((z-1.13)/.12)**2)*smooth(.09,.15,abs(x))
  col=mix(black,(.085,.070,.054),gray)
  col=mix(col,skin,bare)
  nose=math.exp(-((y+.875)/.052)**2-((z-1.177)/.047)**2-((x)/.066)**2)
  col=mix(col,(.028,.020,.015),nose*.68)
  wrinkle=(.006*math.sin(z*127+1.8*math.sin(x*54))+.003*math.cos(z*173+x*17))*face
  c.color=(*[max(.006,min(.38,a*(1+fine*(1-bare*.8)+coarse)+wrinkle)) for a in col],1)
 for poly in o.data.polygons:
  for li in poly.loop_indices:
   ix=o.data.loops[li].vertex_index;v=o.data.vertices[ix];rg=next((regions[g.group] for g in v.groups if g.group in regions),'body')
   if rg=='body':continue
   u,w=o.data.uv_layers.active.data[li].uv;tile=int(u>=.5)+2*int(w>=.5)
   colors=[(.014,.012,.011),(.055,.035,.023),(.004,.003,.002),(.15,.085,.022)]
   layer.data[ix].color=(*colors[tile],1)
for mat in bpy.data.materials:
 if not mat.use_nodes or 'Chimpanzee natural' not in mat.name:continue
 nt=mat.node_tree;bs=nt.nodes.get('Principled BSDF');nt.links.remove(bs.inputs['Base Color'].links[0]);v=nt.nodes.new('ShaderNodeVertexColor');v.layer_name='ChimpanzeeCoat';nt.links.new(v.outputs['Color'],bs.inputs['Base Color'])
bpy.ops.wm.save_as_mainfile(filepath=str(out/'Chimpanzee_working.blend'),compress=True)
print('CHIMPANZEE_COAT_OK',flush=True)

