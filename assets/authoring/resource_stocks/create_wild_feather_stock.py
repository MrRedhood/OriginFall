"""Native, standalone generic naturally shed feather; not a species identifier.
The visible single feather is an art reference, not a count of inventory units.
"""
import bpy,math,sys,json
from pathlib import Path
from mathutils import Vector
sys.path.insert(0,str(Path(__file__).resolve().parent));from wild_feather_specs import OUT,QA,AID,RID,BASE,NAME
from math import pi,sin,cos
def material():
 m=bpy.data.materials.new(AID+' original vane and shaft PBR');m.use_nodes=True;nd=m.node_tree.nodes;lk=m.node_tree.links;bs=nd['Principled BSDF'];bs.inputs['Metallic'].default_value=0
 for name,non in [('albedo',False),('normal',True),('roughness',True)]:
  im=bpy.data.images.load(str(QA/'atlas'/f'{name}.png'),check_existing=False);im.name=BASE+'_'+name;im.colorspace_settings.name='Non-Color' if non else 'sRGB';im.pack()
  tex=nd.new('ShaderNodeTexImage');tex.image=im;tex.name='Original '+name;tex.extension='EXTEND'
  if name=='albedo':lk.new(tex.outputs['Color'],bs.inputs['Base Color'])
  elif name=='normal':
   nm=nd.new('ShaderNodeNormalMap');nm.inputs['Strength'].default_value=.85;lk.new(tex.outputs['Color'],nm.inputs['Color']);lk.new(nm.outputs['Normal'],bs.inputs['Normal'])
  else:
   sp=nd.new('ShaderNodeSeparateColor');lk.new(tex.outputs['Color'],sp.inputs['Color']);lk.new(sp.outputs['Green'],bs.inputs['Roughness'])
 return m
def spine(t):
 return (.011*sin(t*1.38*pi)-.008*t,.32*(t-.50),.003+.023*sin(t*pi*.84)+.006*t*t)
def width(t,side):
 q=max(0,min(1,(t-.16)/.84))
 k=sin(pi*q)**.65
 return (.038 if side<0 else .030)*k*(.78+.28*q)
def create(tier,m):
 n=[34,14,7][tier];ac=[5,3,2][tier];shafts=[18,10,5][tier];sides=[8,6,4][tier]
 v=[];f=[];uv=[]
 def vert(q):v.append(tuple(q));return len(v)-1
 def face(ids,coords):
  f.append(ids);uv.append(coords)
 def pos(t,a,side):
  x,y,z=spine(t);w=width(t,side)
  # Natural slightly uneven, non-serrated vane margins and sparse small
  # splits. Avoid blade-like edge; feather surface is curved and flexible.
  ripple=1+(.045*sin(t*106)+.024*sin(t*167))*a*a
  for o,mag in [(.47,.12),(.69,.19),(.81,.12)]:
   ripple-=mag*math.exp(-((t-o)/.015)**2)*a**5*(1.0 if side<0 else .7)
  if tier==2:ripple=1
  x+=side*w*a*ripple;y-=.012*a*sin(pi*t);z+=.0055*a*a*sin(t*pi)*(-.6 if side<0 else 1)
  return (x,y,z)
 # A single continuous double-sided tapered vane attached along the shaft.
 # Tip and root are welded; left / right asymmetry is authored.
 rows=[];U={}
 for j in range(n+1):
  t=.16+.84*j/n
  if j in (0,n):
   ix=vert(spine(t));rows.append([ix]*(2*ac+1));U[ix]=(.4,t);continue
  row=[]
  for i in range(2*ac+1):
   a=(i-ac)/ac;ix=vert(pos(t,abs(a),-1 if a<0 else 1));row.append(ix);U[ix]=(.4+.395*a,t)
  rows.append(row)
 for j in range(n):
  for i in range(2*ac):
   ids=[rows[j][i],rows[j][i+1],rows[j+1][i+1],rows[j+1][i]]
   ids=list(dict.fromkeys(ids));face(ids,[U[k] for k in ids])
 # Continuous gently arcing rachis, tapered hollow-like quill represented
 # exterior-only. Real narrow round section, not a long thick rod.
 rings=[]
 for j in range(shafts):
  t=j/shafts;cx,cy,cz=spine(t);r=.00185*(1-t)**.8+.00012;row=[]
  for i in range(sides):
   a=2*pi*i/sides;ix=vert((cx+r*cos(a),cy,cz+r*sin(a)));row.append(ix)
  rings.append(row)
 for j in range(shafts-1):
  for i in range(sides):
   ii=(i+1)%sides;face([rings[j][i],rings[j][ii],rings[j+1][ii],rings[j+1][i]],[(.81+.18*i/sides,j/shafts),(.81+.18*(i+1)/sides,j/shafts),(.81+.18*(i+1)/sides,(j+1)/shafts),(.81+.18*i/sides,(j+1)/shafts)])
 tip=vert(spine(1));foot=vert(spine(0))
 for i in range(sides):
  ii=(i+1)%sides;face([rings[-1][i],rings[-1][ii],tip],[(.81+.18*i/sides,.94),(.81+.18*(i+1)/sides,.94),(.90,1)])
  face([rings[0][ii],rings[0][i],foot],[(.81+.18*(i+1)/sides,0),(.81+.18*i/sides,0),(.90,.01)])
 zmin=min(p[2] for p in v);v=[(x,y,z-zmin) for x,y,z in v]
 name=AID+'_R'+str(tier);mesh=bpy.data.meshes.new(name);mesh.from_pydata(v,[],f);mesh.update();assert not mesh.validate(verbose=False,clean_customdata=False)
 layer=mesh.uv_layers.new(name='Original vane and shaft atlas')
 for poly,coords in zip(mesh.polygons,uv):
  for li,co in zip(poly.loop_indices,coords):layer.data[li].uv=co
  poly.use_smooth=True
 obj=bpy.data.objects.new(name,mesh);bpy.context.collection.objects.link(obj);mesh.materials.append(m);obj['asset_id']=AID;obj['resource_id']=RID;obj['visual_only']=True
 mesh.calc_loop_triangles();return obj,len(mesh.loop_triangles)
bpy.ops.wm.read_factory_settings(use_empty=True);m=material();models=[];lods={}
for t in range(3):
 o,n=create(t,m);assert n<=[1100,350,130][t],(t,n);models.append(o)
 lods['R'+str(t)]={'mesh':o.name,'triangles':n,'vertices':len(o.data.vertices),'dimensions_m':[round(v,6) for v in o.dimensions]}
 print('WILD_FEATHER_LOD',t,n,flush=True)
bpy.ops.object.select_all(action='DESELECT')
for o in models:o.select_set(True)
pack=OUT/'assets/runtime/resources'/(BASE+'.glb');bpy.ops.export_scene.gltf(filepath=str(pack),export_format='GLB',use_selection=True,export_animations=False,export_apply=True)
for i,o in enumerate(models):o.location=(i*.12,0,0);o.hide_render=i>0;o.hide_set(i>0)
bpy.ops.file.pack_all();src=OUT/'assets/blender/resources'/(BASE+'.blend');bpy.ops.wm.save_as_mainfile(filepath=str(src),compress=True)
(OUT/'docs/assets/wild_feather_stock_manifest.json').write_text(json.dumps({'schema':1,'records':[{'id':AID,'name':NAME,'resource_id':RID,'source':str(src.relative_to(OUT)),'pack':str(pack.relative_to(OUT)),'lods':lods,'visual_policy':'Representative naturally shed feather inventory and reference visual; exact stock identity, no invented animal action, no poultry/down reuse, no recipe authority.'}]},indent=2)+'\n')
