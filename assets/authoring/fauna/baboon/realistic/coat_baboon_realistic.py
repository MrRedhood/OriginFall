"""Adult olive baboon naturally grizzled olive-brown guard hair and dark bare face."""
import bpy,math,sys
from mathutils import Vector, noise
from pathlib import Path
out=Path(sys.argv[sys.argv.index('--')+1]);out.mkdir(parents=True,exist_ok=True)
def clamp(x):return min(1,max(0,x))
def mix(a,b,t):return tuple(x*(1-t)+y*t for x,y in zip(a,b))
def smooth(a,b,x):
 t=clamp((x-a)/(b-a));return t*t*(3-2*t)
for o in bpy.data.objects:
 if not o.name.startswith('FAU-000013_') or o.type!='MESH':continue
 regions={g.index:g.name[len('_region_'):] for g in o.vertex_groups if g.name.startswith('_region_')}
 layer=o.data.color_attributes.new(name='BaboonCoat',type='FLOAT_COLOR',domain='POINT')
 for v,c in zip(o.data.vertices,layer.data):
  x,y,z=v.co;rg=next((regions[g.group] for g in v.groups if g.group in regions),'body')
  if rg!='body':c.color=(.014,.011,.009,1);continue
  fine=.13*noise.noise(Vector((x*181,y*197,z*53)),noise_basis="PERLIN_ORIGINAL")+.07*noise.noise(Vector((x*380,y*347,z*160)),noise_basis="PERLIN_NEW")
  coarse=.14*noise.noise(Vector((x*19,y*17,z*24)),noise_basis="PERLIN_ORIGINAL")
  # Olive-brown guard hair, darker dorsal stripe and darker bare elongated muzzle.
  dorsal=smooth(.58,.81,z)*smooth(.22,.07,abs(x))
  belly=smooth(.55,.38,z)*smooth(.20,.08,abs(x))*smooth(-.34,-.17,y)
  mantle=.55*math.exp(-((y+.30)/.19)**2-((z-.76)/.21)**2)
  col=mix((.106,.091,.055),(.054,.047,.033),dorsal)
  col=mix(col,(.15,.119,.077),belly);col=mix(col,(.10,.085,.055),mantle)
  face=smooth(-.57,-.68,y)*smooth(.97,.91,z)
  ears=math.exp(-((abs(x)-.127)/.048)**2-((y+.50)/.05)**2-((z-.86)/.055)**2)
  forehands=smooth(.14,.065,z)*smooth(-.29,-.37,y)
  rearfeet=smooth(.13,.06,z)*smooth(.15,.22,y)
  bare=max(face,ears*.84,forehands*.83,rearfeet*.78)
  col=mix(col,(.035,.027,.022),bare)
  nose=math.exp(-((y+.90)/.041)**2-((z-.761)/.036)**2-((x)/.063)**2)
  col=mix(col,(.015,.012,.011),nose*.84)
  rump=math.exp(-((abs(x)-.08)/.058)**2-((y-.465)/.048)**2-((z-.57)/.085)**2)
  col=mix(col,(.16,.068,.055),rump*.90)
  wrinkle=(.004*math.sin(z*137+1.7*math.sin(x*58))+.002*math.cos(z*183+x*17))*face
  c.color=(*[max(.008,min(.42,a*(1+fine*(1-bare*.8)+coarse)+wrinkle)) for a in col],1)
 for poly in o.data.polygons:
  for li in poly.loop_indices:
   ix=o.data.loops[li].vertex_index;v=o.data.vertices[ix];rg=next((regions[g.group] for g in v.groups if g.group in regions),'body')
   if rg=='body':continue
   u,w=o.data.uv_layers.active.data[li].uv;tile=int(u>=.5)+2*int(w>=.5)
   colors=[(.014,.012,.011),(.055,.033,.025),(.004,.003,.002),(.13,.075,.020)]
   layer.data[ix].color=(*colors[tile],1)
for mat in bpy.data.materials:
 if not mat.use_nodes or 'Baboon natural' not in mat.name:continue
 nt=mat.node_tree;bs=nt.nodes.get('Principled BSDF');nt.links.remove(bs.inputs['Base Color'].links[0]);v=nt.nodes.new('ShaderNodeVertexColor');v.layer_name='BaboonCoat';nt.links.new(v.outputs['Color'],bs.inputs['Base Color'])
bpy.ops.wm.save_as_mainfile(filepath=str(out/'Baboon_working.blend'),compress=True)
print('BABOON_COAT_OK',flush=True)

