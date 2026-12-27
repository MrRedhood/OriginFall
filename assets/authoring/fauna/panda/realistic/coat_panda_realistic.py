"""Pigmentation from actual 3D anatomy, with tapered black shoulder saddle and asymmetrically angled eye patches."""
import bpy,math,sys
from pathlib import Path
out=Path(sys.argv[sys.argv.index('--')+1]);out.mkdir(parents=True,exist_ok=True);S=.85
def clamp(x):return min(1,max(0,x))
def mix(a,b,t):return tuple(x*(1-t)+y*t for x,y in zip(a,b))
def smooth(a,b,x):
 t=clamp((x-a)/(b-a));return t*t*(3-2*t)
for o in bpy.data.objects:
 if not o.name.startswith('FAU-000010_') or o.type!='MESH':continue
 regions={g.index:g.name[len('_region_'):] for g in o.vertex_groups if g.name.startswith('_region_')}
 layer=o.data.color_attributes.new(name='PandaCoat',type='FLOAT_COLOR',domain='POINT')
 for v,c in zip(o.data.vertices,layer.data):
  x,y,z=[a/S for a in v.co];rg=next((regions[g.group] for g in v.groups if g.group in regions),'body')
  if rg!='body':c.color=(.012,.010,.008,1);continue
  noise=.065*math.sin(y*119+x*185+2.3*math.sin(z*21+x*30))+.045*math.sin(y*201+x*287-z*54)+.027*math.sin(z*113+x*73)
  iv=(.69,.64,.53);blk=(.018,.015,.012)
  saddle=smooth(-.70,-.59,y)*smooth(-.105,-.235,y)
  belly=smooth(.55,.35,z)*smooth(.09,.20,abs(x))*smooth(-.70,-.50,y)
  hind=max(smooth(.13,.31,y)*smooth(.96,.68,z)*smooth(.10,.20,abs(x)),smooth(.10,.24,y)*smooth(.99,.86,z)*smooth(.20,.27,abs(x)))
  front=smooth(-.12,-.25,y)*smooth(-.80,-.66,y)*smooth(.90,.69,z)
  toes=smooth(.24,.135,z)*smooth(.09,.17,abs(x));limbs=max(belly,hind,front,toes)
  ear_distance=math.sqrt(((abs(x)-.239)/.090)**2+((y+.742)/.078)**2+((z-1.215)/.092)**2);ears=(1-smooth(.93,1.18,ear_distance))*smooth(1.11,1.15,z)
  # Angled oval patches taper towards cheek and stay separated at white nose bridge.
  xp=abs(x)-.158;zp=z-.981
  u=(xp+.45*zp)/(.081+.007*math.sin(z*70+x*25));w=(zp-.38*xp)/(.109+.011*math.sin(x*47+z*53))
  patch=(1-smooth(.62,1.16,math.sqrt(u*u+w*w)))*smooth(-.82,-.893,y)
  darkness=max(saddle,limbs,ears,patch)
  col=mix(iv,blk,darkness)
  cream=math.exp(-((y+1.015)/.14)**2-((z-.86)/.12)**2)*(1-darkness)*.13
  col=mix(col,(.56,.51,.41),cream)
  c.color=(*[max(.008,min(.87,a*(1+noise))) for a in col],1)
 for poly in o.data.polygons:
  for li in poly.loop_indices:
   ixv=o.data.loops[li].vertex_index;v=o.data.vertices[ixv];rg=next((regions[g.group] for g in v.groups if g.group in regions),'body')
   if rg=='body':continue
   u,w=o.data.uv_layers.active.data[li].uv;idx=int(u>=.5)+2*int(w>=.5)
   colors=[(.68,.63,.53),(.029,.022,.019),(.009,.008,.007),(.20,.102,.035)]
   layer.data[ixv].color=(*colors[idx],1)
for mat in bpy.data.materials:
 if not mat.use_nodes or 'Panda natural' not in mat.name:continue
 nt=mat.node_tree;bs=nt.nodes.get('Principled BSDF');nt.links.remove(bs.inputs['Base Color'].links[0]);v=nt.nodes.new('ShaderNodeVertexColor');v.layer_name='PandaCoat';nt.links.new(v.outputs['Color'],bs.inputs['Base Color'])
bpy.ops.wm.save_as_mainfile(filepath=str(out/'Giant_Panda_working.blend'),compress=True)
print('PANDA_COAT_OK',flush=True)

