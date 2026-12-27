"""Original regional grey-dog guard-hair coloration; no external texture."""
import bpy,math,sys
from pathlib import Path
out=Path(sys.argv[sys.argv.index('--')+1]);out.mkdir(parents=True,exist_ok=True)
S=.52
def clamp(x):return min(1,max(0,x))
def mix(a,b,t):return tuple(x*(1-t)+y*t for x,y in zip(a,b))
def smooth(a,b,x):
 t=clamp((x-a)/(b-a));return t*t*(3-2*t)
for o in bpy.data.objects:
 if not o.name.startswith('PAN-000049_') or o.type!='MESH':continue
 reg={g.index:g.name[len('_region_'):] for g in o.vertex_groups if g.name.startswith('_region_')}
 layer=o.data.color_attributes.new(name='WolfCoat',type='FLOAT_COLOR',domain='POINT')
 for v,c in zip(o.data.vertices,layer.data):
  x,y,z=[a/S for a in v.co];region=next((reg[g.group] for g in v.groups if g.group in reg),'body')
  if region!='body':c.color=(.31,.29,.25,1);continue
  grey=(.41,.205,.083);dark=(.105,.057,.030);pale=(.68,.59,.42);russet=(.50,.225,.07)
  # Light throat and underside, charcoal saddle and tail tip, ochre outer flanks.
  belly=smooth(.91,.65,z)*smooth(.32,.10,abs(x)) if -.90<y<.83 else 0
  legs=smooth(.70,.13,z)*smooth(.1,.17,abs(x)) if -.85<y<.8 else 0
  throat=math.exp(-((y+1.0)/.28)**2-((z-1.0)/.32)**2)*smooth(.22,.03,abs(x))
  muzzle=math.exp(-((y+1.48)/.23)**2-((z-1.125)/.077)**2)
  face_light=math.exp(-((abs(x)-.13)/.088)**2-((y+1.24)/.18)**2-((z-1.18)/.10)**2)
  light=max(belly,legs*.64,throat*.85,muzzle*.95,face_light*.72)
  saddle=smooth(.92,1.22,z)*smooth(.31,.07,abs(x))*smooth(-.93,-.58,y)*smooth(.92,.54,y)
  flank=smooth(.09,.25,abs(x))*math.exp(-((z-.94)/.27)**2)*smooth(-.94,-.64,y)*smooth(.85,.56,y)
  cap=math.exp(-((y+1.13)/.18)**2-((z-1.44)/.12)**2)*.65
  nose_bridge=math.exp(-((y+1.48)/.20)**2-((z-1.23)/.11)**2)*.5
  tail=smooth(.85,1.49,y)*.73
  col=mix(grey,russet,flank*.48);col=mix(col,pale,light);col=mix(col,dark,max(saddle*.42,cap*.50,nose_bridge*.65,tail*.35))
  # Directional coarse guard hairs over fine undercoat. No fluffy ball geometry.
  theta=math.atan2(x,z-.96)
  grain=.15*math.sin(theta*169+y*25+1.7*math.sin(y*11+z*5))+.09*math.sin(theta*239+y*35+math.sin(y*67)*.72)+.055*math.sin(x*237+z*142+y*39)
  variations=.014*math.sin(y*34+z*20+1.2*math.sin(x*33))+.013*math.sin(x*51-z*36+math.sin(y*27))
  c.color=(*[max(.012,min(.91,u*(1+grain)+variations)) for u in col],1)
 uv=o.data.uv_layers.active
 if uv:
  seen=set()
  for poly in o.data.polygons:
   for li in poly.loop_indices:
    idx=o.data.loops[li].vertex_index
    if idx in seen:continue
    seen.add(idx);v=o.data.vertices[idx];region=next((reg[g.group] for g in v.groups if g.group in reg),'body')
    if region=='body':continue
    u,w=uv.data[li].uv;ix=int(u>=.5)+2*int(w>=.5)
    colors=[(.18,.15,.12),(.07,.05,.037),(.012,.010,.009),(.59,.37,.075)]
    layer.data[idx].color=(*colors[ix],1)
for mat in bpy.data.materials:
 if not mat.use_nodes or 'Wolf natural' not in mat.name:continue
 nt=mat.node_tree;bs=nt.nodes.get('Principled BSDF');nt.links.remove(bs.inputs['Base Color'].links[0]);v=nt.nodes.new('ShaderNodeVertexColor');v.layer_name='WolfCoat';nt.links.new(v.outputs['Color'],bs.inputs['Base Color'])
bpy.ops.wm.save_as_mainfile(filepath=str(out/'DomesticDog_working.blend'),compress=True)
print('WOLF_COAT_OK')

