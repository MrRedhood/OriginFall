"""Original anatomical cat rosette coat, deterministic but diverse open rings.
No external textures. Source colors baked from evaluated high-resolution mesh to low LOD.
"""
import bpy, math, sys
from pathlib import Path
out=Path(sys.argv[sys.argv.index('--')+1]);out.mkdir(parents=True,exist_ok=True)
S=.27
def clamp(x):return max(0,min(1,x))
def mix(a,b,t):return tuple(x*(1-t)+y*t for x,y in zip(a,b))
def smooth(a,b,x):
 t=clamp((x-a)/(b-a));return t*t*(3-2*t)
def rand(a,b,k=0):return math.sin(a*127.1+b*311.7+k*75.14)*43758.5453%1
def spots(u,v,cellu,cellv,seed,ring):
 # Search neighboring jittered centers; irregular angles and scale independent of mesh tessellation.
 iu,iv=math.floor(u/cellu),math.floor(v/cellv);best=999;theta=0;rr=0;rv=0
 for a in range(iu-1,iu+2):
  for b in range(iv-1,iv+2):
   cx=(a+.24+.52*rand(a,b,seed))*cellu;cy=(b+.23+.54*rand(a,b,seed+2))*cellv
   dx=(u-cx)/(cellu*(.27+.13*rand(a,b,seed+4)));dy=(v-cy)/(cellv*(.27+.10*rand(a,b,seed+6)))
   ang=math.atan2(dy,dx);d=math.hypot(dx,dy)*(1+.13*math.sin(3*ang+rand(a,b,seed+8)*6.28)+.10*math.sin(5*ang))
   if d<best:best=d;theta=ang;rr=rand(a,b,seed+9);rv=rand(a,b,seed+10)
 if ring:
  outer=1-smooth(.96,1.10,best);inner=smooth(.36,.49,best)
  broken=.48+.52*smooth(-.70,-.28,math.sin(theta*3+rr*6.28)+.30*math.sin(theta*5+rv*6.28))
  dark=outer*inner*broken;center=(1-smooth(.36,.50,best))*.65
  return dark,center
 return 1-smooth(.65,1.02,best),0
for o in bpy.data.objects:
 if not o.name.startswith('PAN-000050_') or o.type!='MESH':continue
 reg={g.index:g.name[len('_region_'):] for g in o.vertex_groups if g.name.startswith('_region_')}
 layer=o.data.color_attributes.new(name='LeopardCoat',type='FLOAT_COLOR',domain='POINT')
 for v,c in zip(o.data.vertices,layer.data):
  x,y,z=[n/S for n in v.co];region=next((reg[g.group] for g in v.groups if g.group in reg),'body')
  if region!='body':c.color=(.60,.38,.14,1);continue
  gold=(.38,.26,.16);white=(.64,.60,.49);dark=(.037,.026,.018);russet=(.28,.17,.105)
  belly=smooth(.72,.47,z)*smooth(.30,.08,abs(x)) if -.93<y<.98 else 0
  inner=clamp((.19-abs(x))/.085)*smooth(.54,.11,z) if abs(x)>.08 else 0
  throat=math.exp(-((y+.92)/.23)**2-((z-.73)/.16)**2)*smooth(.26,.01,abs(x))
  muzzle=math.exp(-((y+1.32)/.15)**2-((z-1.00)/.105)**2)
  eye=math.exp(-((abs(x)-.148)/.049)**2-((y+1.20)/.084)**2-((z-1.16)/.055)**2)
  pale=max(belly,inner*.66,throat,muzzle*.90,eye*.75)
  base=mix(gold,white,pale)
  # Continuous torso: longitudinal coordinate plus signed cylindrical circumferential coordinate.
  angle=math.atan2(x,(z-.83)*.96)
  u=y+.018*math.sin(angle*3+y*16);w=angle*.25
  # Domestic mackerel-tabby stripe field, never leopard rosettes.
  stripe=math.sin(45*y+8*angle+.9*math.sin(17*y+5*angle));m=(1-smooth(.20,.45,abs(stripe)))*.88;center=.14
  if z<.70 and abs(x)>.105: m=(1-smooth(.20,.44,abs(math.sin(z*43+y*5))))*.74
  if y<-.96 and z>.87:m=(1-smooth(.18,.42,abs(math.sin(62*y+23*abs(x)+8*z))))*(1-.86*muzzle)
  if y>.99:m=(1-smooth(.20,.42,abs(math.sin(38*y))))*.85
  col=mix(base,russet,center*(1-pale*.6));col=mix(col,dark,clamp(m))
  grain=.019*math.sin(x*151+math.sin(z*97))+.012*math.sin(y*131+z*49)
  c.color=(*[max(.006,min(.91,k*(1+grain))) for k in col],1)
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
    colors=[(.57,.29,.08),(.08,.056,.039),(.026,.020,.017),(.83,.76,.60)]
    c=colors[ix]
    if ix==3 and v.co.z/S>1.10 and v.co.y/S<-.98 and abs(v.co.x/S)>.1:c=(.62,.44,.13)
    layer.data[i].color=(*c,1)
for mat in bpy.data.materials:
 if not mat.use_nodes or 'Leopard natural' not in mat.name:continue
 nt=mat.node_tree;bs=nt.nodes.get('Principled BSDF');link=bs.inputs['Base Color'].links[0];nt.links.remove(link)
 v=nt.nodes.new('ShaderNodeVertexColor');v.layer_name='LeopardCoat';nt.links.new(v.outputs['Color'],bs.inputs['Base Color'])
bpy.ops.wm.save_as_mainfile(filepath=str(out/'DomesticCat_working.blend'),compress=True)
print('LEOPARD_COAT_OK')

