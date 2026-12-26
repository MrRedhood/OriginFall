"""Independently painted natural red fox regional coat: rust guard hairs, cream throat,
dark lower legs and ears, neutral pale brush tip. No third-party textures."""
import bpy,math,sys
from pathlib import Path
out=Path(sys.argv[sys.argv.index('--')+1]);out.mkdir(parents=True,exist_ok=True)
S=.44
def clamp(x):return min(1,max(0,x))
def mix(a,b,t):return tuple(x*(1-t)+y*t for x,y in zip(a,b))
def smooth(a,b,x):
 t=clamp((x-a)/(b-a));return t*t*(3-2*t)
for o in bpy.data.objects:
 if not o.name.startswith('FAU-000007_') or o.type!='MESH':continue
 reg={g.index:g.name[len('_region_'):] for g in o.vertex_groups if g.name.startswith('_region_')}
 layer=o.data.color_attributes.new(name='FoxCoat',type='FLOAT_COLOR',domain='POINT')
 for v,c in zip(o.data.vertices,layer.data):
  x,y,z=[a/S for a in v.co];region=next((reg[g.group] for g in v.groups if g.group in reg),'body')
  if region!='body':c.color=(.41,.15,.04,1);continue
  rust=(.48,.16,.039);dark=(.023,.019,.016);pale=(.70,.65,.53);upper=(.28,.087,.023)
  belly=smooth(.72,.48,z)*smooth(.22,.08,abs(x)) if -.78<y<.77 else 0
  throat=math.exp(-((y+.87)/.24)**2-((z-.84)/.17)**2)*smooth(.19,.02,abs(x))
  muzzle=math.exp(-((y+1.30)/.18)**2-((z-.955)/.082)**2)
  face_side=math.exp(-((abs(x)-.115)/.06)**2-((y+1.07)/.15)**2-((z-1.01)/.085)**2)
  base=mix(rust,upper,smooth(.81,1.02,z)*.42*smooth(.22,.04,abs(x)))
  base=mix(base,pale,max(belly*.96,throat,face_side*.76,muzzle*.95))
  boots=smooth(.55,.29,z)*smooth(.065,.11,abs(x)) if -.79<y<.76 else 0
  nose_bridge=math.exp(-((y+1.38)/.10)**2-((z-1.04)/.052)**2)*.45
  col=mix(base,dark,max(boots,nose_bridge))
  if y>.77:
   col=mix(col,upper,.35*smooth(.79,1.28,y));col=mix(col,dark,.47*math.exp(-((y-1.56)/.22)**2));col=mix(col,pale,smooth(1.69,1.92,y))
  angle=math.atan2(x,z-.77)
  grain=.12*math.sin(angle*159+y*33+1.7*math.sin(y*14+z*9))+.075*math.sin(angle*241+y*24+math.sin(y*63))+.04*math.sin(x*223+z*179+y*47)
  var=.009*math.sin(y*41+z*29+math.sin(x*25))+.009*math.sin(x*49-z*47+math.sin(y*18))
  c.color=(*[max(.008,min(.93,u*(1+grain)+var)) for u in col],1)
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
    colors=[(.31,.084,.023),(.12,.075,.047),(.016,.013,.010),(.65,.36,.085)]
    color=colors[ix]
    if ix==0 and v.co.z/S>1.25:color=mix(color,(.025,.019,.015),smooth(1.27,1.42,v.co.z/S)*.85)
    layer.data[ixv].color=(*color,1)
for mat in bpy.data.materials:
 if not mat.use_nodes or 'Fox natural' not in mat.name:continue
 nt=mat.node_tree;bs=nt.nodes.get('Principled BSDF');nt.links.remove(bs.inputs['Base Color'].links[0]);v=nt.nodes.new('ShaderNodeVertexColor');v.layer_name='FoxCoat';nt.links.new(v.outputs['Color'],bs.inputs['Base Color'])
bpy.ops.wm.save_as_mainfile(filepath=str(out/'Red_Fox_working.blend'),compress=True)
print('FOX_COAT_OK')
