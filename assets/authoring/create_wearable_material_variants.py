import bpy,math,random,os,sys,json,hashlib
from mathutils import Vector
from math import sin,cos,pi,exp
args=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else []
if len(args)!=3:raise SystemExit('usage: blender -b --python create_wearable_material_variants.py -- BASE_APPAREL.blend BASE_COMPONENTS.blend OUTPUT_DIR')
sources=[os.path.abspath(args[0]),os.path.abspath(args[1])];OUT=os.path.abspath(args[2]);os.makedirs(OUT,exist_ok=True)
configs=[
 {'id':'WEA-000055','name':'Silk saree wearable','key':'SILK','row':56,'category':'Other wearable clothing and accessories','source':sources[0],'roughness':.28,'metallic':.08,'sheen':.35,'model':'same drape; dark peacock-teal satin weave and woven gold border'},
 {'id':'WEA-000071','name':'Suede leather sheet','key':'SUEDE','row':73,'category':'Materials and components','source':sources[1],'roughness':.95,'metallic':0,'sheen':.05,'model':'same irregular cut-hide form; low-contrast brushed warm-brown nap and darker edge fibers'}
]
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
# Original reproducible 256² shared atlas, four textured tiles. No external artwork.
N=256;tile=N//2;rng=random.Random(20261227);pix=[]
def cl(x):return min(1,max(0,x))
for y in range(N):
 for x in range(N):
  tx=x//tile;ty=y//tile;u=(x%tile)/tile;v=(y%tile)/tile
  if ty==0:
   # satin weave: long horizontal/vertical crossing filament patterns, subtle slub and uniform color.
   weave=.026*sin(2*pi*u*41)+.013*cos(2*pi*v*46)+.009*sin(2*pi*(u+v)*21)
   slub=.016*sin(2*pi*(u*.8+v*4.0))
   brocade=.036*(.5+.5*cos(2*pi*(u*7-v*6)))*(.5+.5*cos(2*pi*v*8))
   # Continuous satin-to-gold strip: per-vertex UV assignment preserves interpolated border.
   mix=cl((x/N-.44)/.12);mix=mix*mix*(3-2*mix)
   shade=cl(x/N/.055)
   body=(.055,.32,.39);gold=(.77,.55,.19)
   base=tuple(body[i]*(1-mix)+gold[i]*mix for i in range(3))
   col=tuple(cl((k+weave*(.55 if i==0 else 1.0)+slub+brocade*mix)*(.40+.60*shade)) for i,k in enumerate(base))
  else:
   # Brushed suede: spatially coherent low-amplitude nap direction, micro grain and warm mottling.
   mott=.02*sin(2*pi*(u*5.4+v*3.7))+.012*cos(2*pi*(u*7-v*2.5))
   brush=.015*sin(2*pi*(u*48+v*.9)+.9*sin(v*2*pi*4.0))
   grain=(rng.random()-.5)*.045
   base=(.55,.36,.23) if tx==0 else (.38,.23,.13)
   col=tuple(cl(k+mott*(1 if i==0 else .65)+brush+grain) for i,k in enumerate(base))
  pix.extend((*col,1.0))
# Write a genuine PNG using standard library to avoid generated image buffer/color-space reset.
import zlib,struct,binascii
def chunk(tag,data):return struct.pack('>I',len(data))+tag+data+struct.pack('>I',binascii.crc32(tag+data)&0xffffffff)
raw=bytearray()
for y in reversed(range(N)): # PNG top-down while Blender UV image origin is lower-left.
 raw.append(0)
 for x in range(N):
  i=(y*N+x)*4;raw.extend(round(cl(v)*255) for v in pix[i:i+3])
atlas_path=os.path.join(OUT,'Wearable_Material_Variants_Atlas.png')
open(atlas_path,'wb').write(b'\x89PNG\r\n\x1a\n'+chunk(b'IHDR',struct.pack('>IIBBBBB',N,N,8,2,0,0,0))+chunk(b'IDAT',zlib.compress(bytes(raw),9))+chunk(b'IEND',b''))
atlas=bpy.data.images.load(atlas_path);atlas.name='OriginFall Silk and Suede Atlas';atlas.colorspace_settings.name='sRGB';atlas.pack()
groups={}
for conf in configs:
 id=conf['id'];names=[id+'_'+tier+'_MAIN' for tier in ('MASTER','R0','R1','R2')]
 with bpy.data.libraries.load(conf['source'],link=False) as (data_from,data_to):
  assert all(n in data_from.objects for n in names),(names,data_from.objects[:10]);data_to.objects=names
 mat=bpy.data.materials.new(id+' '+conf['key']+' original material');mat.use_nodes=True;nodes=mat.node_tree.nodes;p=nodes.get('Principled BSDF');p.inputs['Roughness'].default_value=conf['roughness'];p.inputs['Metallic'].default_value=conf['metallic']
 if 'Sheen Weight' in p.inputs:p.inputs['Sheen Weight'].default_value=conf['sheen']
 if 'Sheen Roughness' in p.inputs:p.inputs['Sheen Roughness'].default_value=.36 if conf['key']=='SILK' else .95
 mat.diffuse_color=(.035,.235,.26,1) if conf['key']=='SILK' else (.42,.245,.13,1)
 tex=nodes.new('ShaderNodeTexImage');tex.image=atlas;tex.interpolation='Linear';tex.extension='EXTEND';mat.node_tree.links.new(tex.outputs['Color'],p.inputs['Base Color'])
 uvn=nodes.new('ShaderNodeUVMap');uvn.uv_map='VariantAtlasUV';mat.node_tree.links.new(uvn.outputs['UV'],tex.inputs['Vector'])
 oblist=[];counts={};source_geo={}
 for tier,ob in zip(('MASTER','R0','R1','R2'),data_to.objects):
  bpy.context.collection.objects.link(ob);ob.hide_set(False);ob.hide_render=False
  me=ob.data
  # Record unchanged Blender source positions and triangle topology before modifying material/UV.
  me.calc_loop_triangles()
  digest=lambda mesh:hashlib.sha256(repr(([tuple(v.co) for v in mesh.vertices],[tuple(t.vertices) for t in mesh.loop_triangles])).encode()).hexdigest()
  source_geo[tier]=digest(me);counts[tier]=len(me.loop_triangles)
  attr=me.color_attributes.active_color
  old=[tuple(v.color) for v in attr.data] if attr else []
  lo=[min(v.co[k] for v in me.vertices) for k in range(3)];hi=[max(v.co[k] for v in me.vertices) for k in range(3)]
  uv=me.uv_layers.new(name='VariantAtlasUV');me.uv_layers.active=uv
  for poly in me.polygons:
   # Identify original palette's trim region, preserving its layout via the atlas; material is not a new geometry.
   cc=[old[me.loops[i].vertex_index][:3] for i in poly.loop_indices] if old else [(0.2,.1,.05)]
   r,g,b=(sum(c[k] for c in cc)/len(cc) for k in range(3))
   if conf['key']=='SILK':tile_x=0;tile_y=0
   else:tile_x=1 if r<.26 else 0;tile_y=1
   for j in poly.loop_indices:
    vid=me.loops[j].vertex_index;co=me.vertices[vid].co;x=(co[0]-lo[0])/max(hi[0]-lo[0],1e-6)
    k=2 if conf['key']=='SILK' else 1
    y=(co[k]-lo[k])/max(hi[k]-lo[k],1e-6)
    if conf['key']=='SILK':
     # Primary source tint is per point; smooth interpolation avoids arbitrary per-triangle gold patches.
     orig=old[vid][0] if old else .4
     ux=.63+.30*x if orig>.6 else .020+.024*x if orig<.15 else .10+.30*x
     uv.data[j].uv=(ux,(4+y*(tile-8))/N)
    else:uv.data[j].uv=((tile_x*tile+4+x*(tile-8))/N,(tile_y*tile+4+y*(tile-8))/N)
  for col in list(me.color_attributes):me.color_attributes.remove(col)
  me.materials.clear();me.materials.append(mat)
  for poly in me.polygons:poly.material_index=0
  me.calc_loop_triangles();assert digest(me)==source_geo[tier]
  ob.name=id+'_'+conf['key']+'_'+tier+'_MAIN';me.name=ob.name+'_mesh'
  ob['canonical_primary_id']=id;ob['material_variant']=conf['name'];ob['additional_primary_count']=0;ob['tier']=tier;ob['fit_status']='Shared checked geometry, alternative material only; physical properties and rig-fit unverified.'
  oblist.append(ob)
 groups[id]=oblist;conf['triangle_counts']=counts;conf['unchanged_blender_geometry_sha256']=source_geo
# Physically lit proof renders; EEVEE may use GPU; CPU Cycles independent of a display.
scene=bpy.context.scene;scene.render.engine='CYCLES';scene.cycles.device='CPU';scene.cycles.samples=48;scene.cycles.use_denoising=False
scene.render.resolution_x=576;scene.render.resolution_y=576;scene.render.resolution_percentage=100;scene.render.film_transparent=True;scene.render.image_settings.file_format='PNG'
scene.world.use_nodes=True;scene.world.node_tree.nodes.get('Background').inputs[0].default_value=(.11,.13,.15,1);scene.world.node_tree.nodes.get('Background').inputs[1].default_value=.18
scene.view_settings.view_transform='AgX'
bpy.ops.object.camera_add();cam=bpy.context.object;cam.data.type='ORTHO';scene.camera=cam
lights=[]
for energy,size in [(210,2.0),(125,1.4),(225,1.0)]:
 bpy.ops.object.light_add(type='AREA');ob=bpy.context.object;ob.data.energy=energy;ob.data.shape='DISK';ob.data.size=size;lights.append(ob)
for conf in configs:
 id=conf['id']
 for i,obs in groups.items():
  for ob in obs:ob.hide_render=(i!=id or ob['tier']!='R0')
 ob=next(o for o in groups[id] if o['tier']=='R0');pts=[ob.matrix_world@v.co for v in ob.data.vertices];lo=Vector([min(v[k] for v in pts) for k in range(3)]);hi=Vector([max(v[k] for v in pts) for k in range(3)]);focus=(hi+lo)/2;ext=max(hi-lo)
 direction=Vector((.55,.92,.42)) if conf['key']=='SILK' else Vector((.35,.50,.93))
 cam.location=focus+direction*ext*2.6;cam.rotation_euler=(focus-cam.location).to_track_quat('-Z','Y').to_euler();cam.data.ortho_scale=ext*1.34
 for light,delta,power,size in zip(lights,[(.9,1.0,1.7),(-1.3,.5,.7),(.3,-1.1,1.3)],[125,48,90],[1.15,1.4,.9]):
  light.location=focus+Vector(delta)*ext;light.rotation_euler=(focus-light.location).to_track_quat('-Z','Y').to_euler();light.data.energy=power*ext**2;light.data.size=size*ext
 scene.render.filepath=os.path.join(OUT,id+'_'+conf['key']+'_proof.png');bpy.ops.render.render(write_still=True)
for obs in groups.values():
 for ob in obs:ob.hide_render=False;ob.hide_set(ob['tier']!='R0')
blend=os.path.join(OUT,'Priority_Wearable_Material_Variants.blend');bpy.ops.wm.save_as_mainfile(filepath=blend,compress=True)
bpy.ops.object.select_all(action='DESELECT')
for obs in groups.values():
 for ob in obs:
  if ob['tier']!='MASTER':ob.hide_set(False);ob.select_set(True)
glb=os.path.join(OUT,'Priority_Wearable_Material_Variants.glb')
bpy.ops.export_scene.gltf(filepath=glb,export_format='GLB',use_selection=True,export_extras=True,export_vertex_color='NONE')
manifest={'asset_count':0,'noncounted_material_variant_count':2,'variants':configs,'shared_texture_px':[N,N],'shared_texture_channels':'RGB','material_count':2,'blender':bpy.app.version_string,'blend_sha256':hashlib.sha256(open(blend,'rb').read()).hexdigest(),'glb_sha256':hashlib.sha256(open(glb,'rb').read()).hexdigest(),'texture_sha256':hashlib.sha256(open(atlas_path,'rb').read()).hexdigest(),'limitations':'Art-only material variants, identical shared primary geometry. Simulated weave/nap, no measured fabric properties or rig fitting. Physical device FPS unverified.'}
json.dump(manifest,open(os.path.join(OUT,'manifest.json'),'w'),indent=2)
