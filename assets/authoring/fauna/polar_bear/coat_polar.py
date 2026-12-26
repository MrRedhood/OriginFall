"""Original regional coat coloring: rich brown shoulder mantle, darker legs,
natural warm muzzle and restrained directional guard-hair variation."""
import bpy,math,sys
from pathlib import Path
out=Path(sys.argv[sys.argv.index('--')+1]);out.mkdir(parents=True,exist_ok=True)
S=1.0
def clamp(x):return min(1,max(0,x))
def mix(a,b,t):return tuple(x*(1-t)+y*t for x,y in zip(a,b))
def smooth(a,b,x):
 t=clamp((x-a)/(b-a));return t*t*(3-2*t)
for o in bpy.data.objects:
 if not o.name.startswith('FAU-000009_') or o.type!='MESH':continue
 reg={g.index:g.name[len('_region_'):] for g in o.vertex_groups if g.name.startswith('_region_')}
 layer=o.data.color_attributes.new(name='PolarCoat',type='FLOAT_COLOR',domain='POINT')
 for v,c in zip(o.data.vertices,layer.data):
  x,y,z=[a/S for a in v.co];region=next((reg[g.group] for g in v.groups if g.group in reg),'body')
  if region!='body':c.color=(.17,.10,.052,1);continue
  body=(.40,.375,.285);dark=(.18,.15,.105);hump=(.49,.45,.35);face=(.54,.50,.385)
  shoulder=math.exp(-((y+.10)/.95)**2-((z-1.36)/.38)**2)
  base=mix(body,hump,.86*shoulder);base=mix(base,dark,.63*smooth(.78,.25,z))
  muzzle=math.exp(-((y+1.80)/.28)**2-((z-.97)/.16)**2)
  base=mix(base,face,muzzle*.93)
  # Restrained lighter silvered guard hairs in high dorsal coat; no fluffy cards.
  grizz=.035*math.sin(y*113+x*201+3*math.sin(z*24+math.sin(x*30)))+.041*math.sin(y*183+x*277-z*65+2*math.sin(x*65))+ .030*math.sin(x*49-z*83+math.sin(y*18))
  broad=.009*math.sin(y*11+z*15+math.sin(x*14))+.009*math.sin(z*31+x*34)
  c.color=(*[max(.012,min(.7,u*(1+grizz)+broad)) for u in base],1)
 uv=o.data.uv_layers.active
 if uv:
  seen=set()
  for poly in o.data.polygons:
   for li in poly.loop_indices:
    ixv=o.data.loops[li].vertex_index
    if ixv in seen:continue
    seen.add(ixv);v=o.data.vertices[ixv];region=next((reg[g.group] for g in v.groups if g.group in reg),'body')
    if region=='body':continue
    u,w=uv.data[li].uv;ix=int(u>=.5)+2*int(w>=.5)
    colors=[(.42,.39,.29),(.085,.062,.042),(.009,.008,.007),(.19,.10,.036)]
    layer.data[ixv].color=(*colors[ix],1)
for mat in bpy.data.materials:
 if not mat.use_nodes or 'Polar natural' not in mat.name:continue
 nt=mat.node_tree;bs=nt.nodes.get('Principled BSDF');nt.links.remove(bs.inputs['Base Color'].links[0]);v=nt.nodes.new('ShaderNodeVertexColor');v.layer_name='PolarCoat';nt.links.new(v.outputs['Color'],bs.inputs['Base Color'])
bpy.ops.wm.save_as_mainfile(filepath=str(out/'Polar_Bear_working.blend'),compress=True)
print('POLAR_COAT_OK')
