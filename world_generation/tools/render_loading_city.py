"""Render the OriginFall loading city directly from repository GLB R0 assets.
Usage: blender --background --factory-startup --python render_loading_city.py -- <repo_root> <output_png>
No network or external art. Streets and lot/ground are staging geometry based on
the existing city paved road palette; all visible buildings and trees are actual
OriginFall R0 meshes with their original materials/transforms.
"""
import bpy, sys, math, os, random, json, hashlib, tempfile, subprocess
from mathutils import Vector
from pathlib import Path
args=sys.argv[sys.argv.index('--')+1:]
repo=Path(args[0]); out=Path(args[1]); out.parent.mkdir(parents=True,exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
scene=bpy.context.scene
random.seed(17)
packs={
 'buildings/priority/Priority_Civic_003.glb':['PBL-000039','PBL-000043','PBL-000046','PBL-000048','PBL-000049','PBL-000050','PBL-000051','PBL-000053','PBL-000057'],
 'buildings/priority/Priority_Utilities_007.glb':['PBL-000145','PBL-000146'],
 'buildings/priority/Priority_Retail_004.glb':['PBL-000071','PBL-000077','PBL-000079','PBL-000084','PBL-000081'],
 'flora/Timber_Palm_Flora_016.glb':['PLT-000157','PLT-000158','PLT-000166'],
 'flora/Wild_Fruits_Flora_001.glb':['PLT-000001','PLT-000002'],
 'vehicles/Vehicles_HumanPowered_001.glb':['VEH-000007','VEH-000010'],
 'buildings/legacy/Legacy_Exterior_Buildings_004.glb':['BLD-007006','BLD-007021','BLD-007026','BLD-007031'],
 'buildings/Community_Offices_111.glb':['BLD-001103','BLD-001108'],
 'buildings/Multiunit_Residences_100.glb':['BLD-000994','BLD-000996','BLD-000997'],
 'buildings/Harbor_Residences_125.glb':['BLD-001250'],
 'buildings/Canal-Side_Residences_144.glb':['BLD-001439'],
 'infrastructure/Infrastructure_Routes_001.glb':['INF-000014','INF-000016'],
 'infrastructure/Infrastructure_Transit_Shore_003.glb':['INF-000049','INF-000059','INF-000060','INF-000061'],
 'vehicles/Vehicles_Civilian_Road_006.glb':['VEH-000059','VEH-000060','VEH-000061','VEH-000063'],
 'vehicles/Vehicles_Civilian_Freight_007.glb':['VEH-000065','VEH-000069','VEH-000070','VEH-000071'],
 'vehicles/Vehicles_Civilian_Watercraft_004.glb':['VEH-000040','VEH-000032'],
 'lighting/Lighting_Modern_004.glb':['LGT-000049','LGT-000051','LGT-000052'],

}
base=repo/'assets/runtime'; templates={}; provenance={}; sparse_cache=tempfile.TemporaryDirectory(prefix='originfall-splash-assets-')
for file,ids in packs.items():
 path=base/file
 # Sparse Godot checkouts may omit original modern art packs. Their exact
 # committed game bytes can be read from the same authorized repository.
 if not path.is_file():
  path=Path(sparse_cache.name)/Path(file).name
  with path.open('wb') as f: subprocess.run(['git','-C',str(repo),'show','HEAD:assets/runtime/'+file],stdout=f,check=True)
 before=set(bpy.data.objects)
 bpy.ops.import_scene.gltf(filepath=str(path))
 added=set(bpy.data.objects)-before
 by_name={ob.name:ob for ob in added}
 for id in ids:
  node=id+'_R0_off' if id.startswith('LGT-') else id+'_R0'
  ob=by_name[node]
  templates[id]=ob
  provenance[id]={'source':'assets/runtime/'+file,'node':node,'sha256':hashlib.sha256(path.read_bytes()).hexdigest()}
  ob.hide_render=True; ob.hide_set(True)
 for ob in added:
  if ob not in templates.values():bpy.data.objects.remove(ob,do_unlink=True)
# Every visual clone shares original imported mesh and original material data.
used={}
def place(id,x,y,rot=0,scale=1,ground=.12):
 t=templates[id]; ob=t.copy(); ob.data=t.data
 scene.collection.objects.link(ob); ob.name=f'{id}_scene_{used.get(id,0)+1:02d}'
 ob.hide_render=False; ob.hide_set(False)
 if isinstance(scale,(tuple,list)): ob.scale=Vector(tuple(ob.scale[i]*scale[i] for i in range(3)))
 else: ob.scale*=scale
 ob.rotation_euler.rotate_axis('Z',math.radians(rot)); bpy.context.view_layer.update()
 corners=[ob.matrix_world@Vector(c) for c in ob.bound_box]
 cx=(min(c.x for c in corners)+max(c.x for c in corners))/2
 cy=(min(c.y for c in corners)+max(c.y for c in corners))/2
 cz=min(c.z for c in corners)
 ob.location+=Vector((x-cx,y-cy,ground-cz))
 used[id]=used.get(id,0)+1
 return ob

def mat(name,h,rough=.85):
 m=bpy.data.materials.new(name);m.diffuse_color=tuple(int(h[i:i+2],16)/255 for i in (0,2,4))+(1,)
 m.use_nodes=True; shader=m.node_tree.nodes.get('Principled BSDF')
 # Blender linear RGB from exact sRGB palette.
 rgb=[int(h[i:i+2],16)/255 for i in (0,2,4)]
 rgb=[v/12.92 if v<=.04045 else ((v+.055)/1.055)**2.4 for v in rgb]
 shader.inputs['Base Color'].default_value=(*rgb,1);shader.inputs['Roughness'].default_value=rough
 return m

def slab(name,x,y,w,d,z,height,material):
 bpy.ops.mesh.primitive_cube_add(size=1, location=(x,y,z+height/2))
 ob=bpy.context.object; ob.name=name; ob.dimensions=(w,d,height); ob.data.materials.append(material)
 return ob
# Original road meshes and waterfront modules are now exact existing R0
# assets from the same repo. Geometry at crossings, lot slabs, land/water
# and garden courts is scene staging only.
grass=mat('staging ground','70905e');lawn=mat('garden turf','809d61');slate=mat('asphalt junction staging','51585b')
walk=mat('paved stone #aaa49b','aaa49b');curb=mat('paved stone #c0b9ae','c0b9ae');park=mat('park ground','779c59');water=mat('river staging','3c7483',.19)
slab('landscape base',0,40,275,255,-.20,.20,grass)
xs=[-68,-44,-20,4,28,52,76];ys=[-24,0,24,48,72,96]
# Exact original asphalt and boulevard segments. Their 4m original length
# is tiled regularly; scaled width suits a readable concept city street.
# Junction staging squares avoid overlapping marker geometry and z-fighting.
for x in xs:
 for ia in range(len(ys)-1):
  lo,hi=ys[ia],ys[ia+1]; length=hi-lo-7.6
  for j in range(4):place('INF-000014',x,lo+3.8+length*(j+.5)/4,0,(2.0,length/16,1.0),.015)
for y in ys:
 for ia in range(len(xs)-1):
  lo,hi=xs[ia],xs[ia+1];length=hi-lo-7.6
  for j in range(4):
   if y==-24:place('INF-000016',lo+3.8+length*(j+.5)/4,y,90,(1.43,length/16,1.0),.015)
   else:place('INF-000014',lo+3.8+length*(j+.5)/4,y,90,(2.0,length/16,1.0),.015)
for x in xs:
 for y in ys:slab('crossroad',x,y,7.6,7.6,.01,.065,slate)
# Limit all sidewalks to individual blocks: no coplanar overlap.
for ix in range(len(xs)-1):
 for iy in range(len(ys)-1):
  x=(xs[ix]+xs[ix+1])/2;y=(ys[iy]+ys[iy+1])/2
  slab('lot court',x,y,16.5,16.5,.04,.065,walk if iy>0 else lawn)
# Denser skyline, variation from genuine towers, apartments, smaller residences,
# civic offices and cultural assets. A green park separates two city blocks.
layout=[
 ('PBL-000071',-56,-12,0,.96),('PBL-000084',-32,-12,180,.94),
 ('BLD-007021',-8,-12,0,.90),('BLD-007006',16,-12,180,.84),
 ('PBL-000048',40,-12,0,1),('PBL-000084',64,-12,180,.93),
 ('PBL-000039',-56,12,90,.80),('BLD-000994',-32,12,180,.60),
 ('PBL-000049',-8,12,0,.97),('PBL-000146',16,12,90,1.06),
 ('BLD-001103',40,12,0,.58),('PBL-000146',64,12,90,1.05),
 ('PBL-000049',-56,36,90,.93),('PBL-000051',-32,36,90,1.0),
 ('PBL-000050',-8,36,0,1.05),('PBL-000049',16,36,180,1.12),
 ('PBL-000051',40,36,180,1.10),('PBL-000146',64,36,90,1.03),
 ('PBL-000146',-56,60,90,.96),('PBL-000049',-32,60,180,.94),
 ('PBL-000051',-8,60,0,1.05),('PBL-000050',16,60,90,.89),
 ('PBL-000049',40,60,0,1.05),('BLD-000996',64,60,90,.64),
 ('BLD-000997',-56,84,90,.59),('PBL-000146',-32,84,180,.86),
 ('BLD-007031',-8,84,0,.90),('PBL-000145',16,84,90,.93),
 ('BLD-007026',40,84,0,.79),('BLD-001108',64,84,90,.57),
 ('PBL-000048',-79,11,90,.92),('PBL-000146',-79,36,0,.93),
 ('PBL-000049',-79,60,0,.86),('PBL-000053',87,35,90,.70),
 ('PBL-000051',87,59,0,.83),('BLD-001250',87,12,90,.76),
 # genuine small auxiliary shops on selected blocks
 ('PBL-000077',-61,-5,0,.85),('PBL-000079',-27,-5,0,.85),
 ('PBL-000081',35,-5,180,.81),('PBL-000077',69,-5,180,.82),
 ('PBL-000077',-14,18,0,.79),('PBL-000079',21,18,180,.82),
 ('PBL-000081',-37,42,0,.75),('PBL-000077',45,42,180,.76),
 ('PBL-000081',-61,66,0,.78),('PBL-000079',69,66,180,.78),
 ('BLD-001439',-43,-34,90,.86),('BLD-001439',43,-34,90,.86),
]
for row in layout:place(*row)
# Small culture park, plaza and genuine existing trees lining road and shore.
for x in [-15,-1,9,23]:
 for y in [-16,-8]:
  if (x,y) in [(-1,-16),(9,-16)]:continue
  place(random.choice(['PLT-000001','PLT-000166','PLT-000158']),x,y,random.randint(0,359),random.uniform(.4,.58))
for x in [-62,-50,-38,-26,-14,-2,10,22,34,46,58,70]:
 for y in [-18,18,30,42,54,66,78,90]:
  if random.random()<.23:continue
  # all are genuine original trees; align to block-edge plantings.
  place(random.choice(['PLT-000001','PLT-000002','PLT-000157','PLT-000158','PLT-000166']),x,y,random.randint(0,359),random.uniform(.32,.60))
# Actual LED and residential streetlights, not synthetic lamps.
for x in [-64,-40,-16,8,32,56,80]:
 for y in [-19,5,29,53,77]:
  place(random.choice(['LGT-000049','LGT-000051','LGT-000052']),x,y,90,.85,.12)
# Actual cars and buses along the original asphalt modules; orientation of
# authored vehicle R0 x-axis is corrected to each road direction.
vehicles=[('VEH-000059',-42,-24,0),('VEH-000060',-18,-24,180),
 ('VEH-000063',30,-24,0),('VEH-000071',55,-24,180),
 ('VEH-000060',-22,9,90),('VEH-000059',-18,34,270),
 ('VEH-000061',6,11,90),('VEH-000065',2,58,270),
 ('VEH-000069',-54,0,0),('VEH-000070',-60,1.5,0),
 ('VEH-000071',26,30,90),('VEH-000063',50,14,270),
 ('VEH-000059',52,60,90),('VEH-000060',66,24,180),
 ('VEH-000010',-38,-17,90),('VEH-000007',20,-17,180)]
for id,x,y,r in vehicles:
 place(id,x,y,r,.88,.13)
# Waterfront park and original stone-quay modules. Foreground river keeps
# low visual complexity underneath startup text/progress controls.
slab('riverbank park',5,-35,170,17,.015,.08,park)
slab('promenade path',5,-31,170,1.8,.105,.045,walk)
for x in range(-78,89,8):
 place('INF-000059',x,-43,90,(1.2,1.96,1.0),-.10)
for x in [-73,-63,-53,-33,-23,-13,13,23,33,53,63,73]:
 place(random.choice(['PLT-000157','PLT-000158','PLT-000166']),x,-36,random.randint(0,359),random.uniform(.40,.64))
for x in [-63,-27,9,45,75]:place('LGT-000051',x,-40,90,.85,.1)
for x,y in [(-66,-47),(-58,-47),(65,-47),(73,-47)]:place('INF-000060',x,y,90,(1.0,1.7,1),-.12)
slab('foreground river',10,-69,260,50,-.015,.035,water)
place('VEH-000040',-40,-52,0,.85,-.65)
place('VEH-000032',47,-58,0,1,-.35)
place('INF-000061',76,-40,0,1.4,.13)
# Woodland beyond the last neighborhoods. These original meshes break up
# the green backdrop instead of relying on a fake skyline or external art.
for x in range(-93,101,7):
 for y in [101,108,115]:
  if random.random()<.16:continue
  place(random.choice(['PLT-000157','PLT-000158','PLT-000166']),x+random.uniform(-1.8,1.8),y+random.uniform(-1.5,1.5),random.randint(0,359),random.uniform(.55,.95))
for x in [-92,95]:
 for y in range(15,101,8):place(random.choice(['PLT-000157','PLT-000158','PLT-000166']),x,y,random.randint(0,359),random.uniform(.48,.78))
# Keep render lighting in the spirit of in-game day/night climate, not external HDRI.
world=bpy.data.worlds.new('Neutral warm sky');scene.world=world;world.use_nodes=True
world.node_tree.nodes['Background'].inputs[0].default_value=(.36,.46,.54,1);world.node_tree.nodes['Background'].inputs[1].default_value=.95
def aim(ob,at):
 ob.rotation_euler=(Vector(at)-ob.location).to_track_quat('-Z','Y').to_euler()
bpy.ops.object.light_add(type='SUN',location=(-65,-58,90))
sun=bpy.context.object;sun.name='Warm late afternoon';sun.data.energy=2.8;sun.data.color=(1,.88,.73);sun.data.angle=math.radians(5);aim(sun,(8,18,0))
bpy.ops.object.light_add(type='AREA',location=(65,-30,75))
fill=bpy.context.object;fill.name='Blue sky fill';fill.data.energy=14000;fill.data.shape='DISK';fill.data.size=85;fill.data.color=(.68,.83,1);aim(fill,(5,20,0))
bpy.ops.object.camera_add(location=(115,-162,144))
cam=bpy.context.object;aim(cam,(5,31,10.0));cam.data.type='ORTHO';cam.data.ortho_scale=164;scene.camera=cam
engine=args[2] if len(args)>2 else 'CYCLES'
scene.render.engine=engine
if engine=='CYCLES':
 scene.cycles.device='CPU';scene.cycles.samples=28;scene.cycles.use_denoising=False;scene.cycles.adaptive_threshold=.045;scene.cycles.max_bounces=5
else:scene.eevee.taa_render_samples=32
scene.render.resolution_x=1280;scene.render.resolution_y=720;scene.render.resolution_percentage=100
scene.render.image_settings.file_format='PNG';scene.render.image_settings.color_mode='RGB';scene.render.filepath=str(out)
scene.view_settings.view_transform='AgX';scene.view_settings.look='AgX - Medium High Contrast';scene.view_settings.exposure=.30
scene.render.film_transparent=False
manifest={'render':'Blender 4.3.2 '+engine+'; original imported R0 mesh/material clones; exact original road, boulevard, quay and streetlight meshes; only ground, junctions, sidewalk courts, river and lighting staging','asset_ids':{k:dict(provenance[k],instances=v) for k,v in sorted(used.items())},'paved_road_palette_source':'world_generation/game/scripts/city_paved_road_variants.gd','resolution':[1280,720]}
out.with_suffix('.json').write_text(json.dumps(manifest,indent=2))
bpy.ops.render.render(write_still=True)
