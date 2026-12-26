"""Original tiger stripe pattern defined in anatomical coordinates; baked to LOD textures later.
Tigers are naturally unique, irregular stripe bifurcation and dorsal/ventral coat transition.
"""
import bpy, math, sys
from pathlib import Path
out=Path(sys.argv[sys.argv.index('--')+1]);out.mkdir(parents=True,exist_ok=True)
def clamp(x):return max(0,min(1,x))
def mix(a,b,t):return tuple(x*(1-t)+y*t for x,y in zip(a,b))
def smooth(a,b,x):
 t=clamp((x-a)/(b-a));return t*t*(3-2*t)
for o in bpy.data.objects:
 if not o.name.startswith('FAU-000004_') or o.type!='MESH':continue
 reg={g.index:g.name[len('_region_'):] for g in o.vertex_groups if g.name.startswith('_region_')}
 layer=o.data.color_attributes.new(name='TigerCoat',type='FLOAT_COLOR',domain='POINT')
 for v,c in zip(o.data.vertices,layer.data):
  x,y,z=v.co;region=next((reg[g.group] for g in v.groups if g.group in reg),'body')
  if region!='body':
   # Facial small geometry: sclera is not broadly exposed; iris warm amber,
   # nose/lip/whisker pores dark, ivory whiskers. Original atlas tile supplies color.
   idx=o.data.uv_layers.active
   # Use source object's material color classification from UV loop tile.
   col=(.60,.38,.14)
   # Per-vertex UV classification via cached loop mapping below when possible.
   c.color=(*col,1);continue
  orange=(.69,.215,.042);white=(.81,.75,.64);black=(.020,.015,.012)
  belly=smooth(.68,.46,z) if -.94<y<.95 else 0
  belly*=smooth(.33,.10,abs(x))
  # Light inner legs, throat, chin and eye-surround.
  inner=clamp((.20-abs(x))/.085)*smooth(.58,.10,z) if abs(x)>.09 else 0
  throat=math.exp(-((y+.89)/.25)**2-((z-.73)/.19)**2)*smooth(.27,.02,abs(x))
  muzzle=math.exp(-((y+1.305)/.145)**2-((z-1.00)/.115)**2)
  under=math.exp(-((y+1.14)/.22)**2-((z-.966)/.075)**2)
  eye=math.exp(-((abs(x)-.17)/.055)**2-((y+1.215)/.094)**2-((z-1.153)/.058)**2)
  cheek=math.exp(-((abs(x)-.204)/.087)**2-((y+1.15)/.14)**2-((z-1.04)/.065)**2)
  pale=max(belly,inner*.68,throat,muzzle*.86,under*.82,eye*.64,cheek*.54)
  col=mix(orange,white,pale)
  # Body stripes are irregular branching transverse forms, narrowing ventrally.
  bend=.070*math.sin(z*12+y*3.8)+.027*math.sin(z*25+y*8)+.032*math.sin(abs(x)*14+z*9)
  phase=(y+bend+(.055 if x<0 else 0))*22.8+.80*math.sin(z*6+y*2.5)
  s=abs(math.sin(phase))
  width=.51+.20*math.sin(y*13+z*6)+.09*math.sin(z*19-y*9)
  mask=1-smooth(width-.08,width+.10,s)
  # A few flanking secondary branches terminate before the belly.
  branch=abs(math.sin(phase+.88+.28*math.sin(z*17)))
  mask=max(mask,(1-smooth(.17,.28,branch))*smooth(.20,.46,math.sin(y*11.3+2.1))*smooth(.48,.75,z)*smooth(1.01,.88,z))
  mask*=smooth(.40,.74,z)*smooth(.06,.24,abs(x)) + smooth(.72,1.05,z)*smooth(.25,.05,abs(x))
  # The dorsal longitudinal stripe connects shoulder pattern; not uniform ring stripes.
  dorsal=math.exp(-(x/.045)**2)*smooth(.98,1.14,z)*smooth(.98,.74,abs(y))
  mask=max(mask,dorsal*.70)
  if z<.67 and abs(x)>.14 and -.95<y<1.03:
   p=z*41+1.8*math.sin(y*20)+.7*math.sin(abs(x)*25)
   mask=max(mask,(1-smooth(.38,.60,abs(math.sin(p))))*smooth(.10,.26,abs(x)))
  if y>.94:
   p=y*31+1.4*math.sin(z*11)+.55*math.sin(x*21)
   mask=1-smooth(.42,.63,abs(math.sin(p)))
   mask=max(mask,smooth(1.99,2.08,y))
  if y<-.97 and z>.86:
   # Cheek stripes arc from eyes toward the jaw, forehead stripes converge.
   f=abs(math.sin((z+.25*y+.08*math.sin(y*20)+.035*math.sin(x*28))*53))
   cheekstripe=(1-smooth(.32,.50,f))*smooth(.10,.19,abs(x))*smooth(-1.395,-1.25,y)
   forehead=abs(math.sin(x*39+.7*math.sin(y*22)+.3*math.sin(z*32)))
   foreheadstripe=(1-smooth(.26,.45,forehead))*smooth(1.10,1.22,z)*smooth(-1.30,-1.14,y)
   mask=max(cheekstripe,foreheadstripe)
   mask*=1-.86*muzzle
  col=mix(col,black,clamp(mask))
  grain=.019*math.sin(x*153+math.sin(z*91))+ .012*math.sin(y*137+z*49)
  c.color=(*[max(.006,min(.91,k*(1+grain))) for k in col],1)
 # Assign exact facial landmark colors by each vertex's atlas UV tile (near original geometry).
 uv=o.data.uv_layers.active
 if uv:
  seen=set()
  for poly in o.data.polygons:
   for li in poly.loop_indices:
    i=o.data.loops[li].vertex_index
    if i in seen:continue
    seen.add(i);v=o.data.vertices[i];region=next((reg[g.group] for g in v.groups if g.group in reg),'body')
    if region=='body':continue
    u,w=uv.data[li].uv;ix=int(u>=.5)+2*int(w>=.5)
    colors=[(.57,.27,.08),(.09,.064,.045),(.026,.020,.017),(.83,.76,.60)]
    c=colors[ix]
    if ix==3 and v.co.z>1.10 and v.co.y<-.98 and abs(v.co.x)>.1:c=(.64,.42,.085)
    layer.data[i].color=(*c,1)
for mat in bpy.data.materials:
 if not mat.use_nodes or 'Tiger natural' not in mat.name:continue
 nt=mat.node_tree;bs=nt.nodes.get('Principled BSDF');link=bs.inputs['Base Color'].links[0];nt.links.remove(link)
 v=nt.nodes.new('ShaderNodeVertexColor');v.layer_name='TigerCoat';nt.links.new(v.outputs['Color'],bs.inputs['Base Color'])
bpy.ops.wm.save_as_mainfile(filepath=str(out/'Bengal_Tiger_working.blend'),compress=True)
print('TIGER_COAT_OK')
