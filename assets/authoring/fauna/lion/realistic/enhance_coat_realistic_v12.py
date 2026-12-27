"""Regional natural coat shading for original lion sculpt; no geometry changes."""
import bpy,math,sys
from pathlib import Path
out=Path(sys.argv[sys.argv.index('--')+1]);out.mkdir(parents=True,exist_ok=True)
for o in bpy.data.objects:
 if not o.name.startswith('FAU-000003_') or o.type!='MESH':continue
 reg={g.index:g.name[len('_region_'):] for g in o.vertex_groups if g.name.startswith('_region_')}
 attr=o.data.color_attributes.new(name='RegionalCoat',type='FLOAT_COLOR',domain='POINT')
 for v,c in zip(o.data.vertices,attr.data):
  x,y,z=v.co;region=next((reg[g.group] for g in v.groups if g.group in reg),'body')
  if region=='body':
   # Coat is warm ochre along the flank, lighter around belly and throat;
   # gradual duskier spine and lower paws, no toy-like hard color bands.
   belly=math.exp(-((z-.60)/.18)**2)*math.exp(-((y-.02)/.82)**2)
   muzzle=math.exp(-((y+1.325)/.14)**2-((z-.995)/.094)**2)
   chin=math.exp(-((y+1.26)/.13)**2-((z-.962)/.047)**2)
   brow=math.exp(-((abs(x)-.15)/.056)**2-((y+1.21)/.092)**2-((z-1.13)/.035)**2)
   tear=math.exp(-((abs(x)-.133)/.018)**2-((y+1.275)/.075)**2-((z-1.068)/.063)**2)
   dorsal=math.exp(-((z-1.04)/.22)**2)*math.exp(-((y-.22)/.77)**2)
   paw=math.exp(-((z-.08)/.11)**2)
   grain=.025*math.sin(x*43+math.sin(y*29))+ .017*math.sin(z*49+y*13)
   m=0.98+.56*belly+1.40*muzzle+.63*chin-.16*dorsal-.15*paw-.10*brow-.38*tear+grain
   tint=(m*1.0,m*(1+.12*belly+.18*muzzle+.10*chin),m*(1+.24*belly+.42*muzzle+.20*chin))
  elif region=='mane':
   edge=math.exp(-((abs(x)-.23)/.15)**2);bottom=max(0,min(1,(.97-z)/.24))
   angle=math.atan2(x,z-.93);grain=.065*math.sin(angle*17+math.sin(y*15))
   front=max(0,min(1,(-y-.8)/.30));m=.85+.66*edge-.27*bottom+.22*front+grain+.16*math.sin(angle*17+y*9);tint=(m*1.07,m*.96,m*.84)
  else:tint=(1,1,1)
  c.color=(*[max(.25,min(2.6,t)) for t in tint],1)
for mat in bpy.data.materials:
 if not mat.use_nodes or 'Lion natural' not in mat.name:continue
 nt=mat.node_tree;bs=nt.nodes.get('Principled BSDF');link=bs.inputs['Base Color'].links[0];src=link.from_socket;nt.links.remove(link)
 v=nt.nodes.new('ShaderNodeVertexColor');v.layer_name='RegionalCoat';mix=nt.nodes.new('ShaderNodeMixRGB');mix.blend_type='MULTIPLY';mix.inputs[0].default_value=1
 nt.links.new(src,mix.inputs[1]);nt.links.new(v.outputs['Color'],mix.inputs[2]);nt.links.new(mix.outputs['Color'],bs.inputs['Base Color'])
bpy.ops.wm.save_as_mainfile(filepath=str(out/'African_Lion_working.blend'),compress=True)
print('COAT_OK')

