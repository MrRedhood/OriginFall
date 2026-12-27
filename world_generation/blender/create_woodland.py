"""Reconstruct a real sampled OriginFall region in Blender, not a fabricated illustration."""
import bpy, math, json, random
from pathlib import Path
from mathutils import Vector
base=Path(__file__).resolve().parents[1];out=base/'blender'
data=json.loads((base/'data/woodland_preview_samples.json').read_text())
bpy.ops.wm.read_factory_settings(use_empty=True)
scene=bpy.context.scene
points=data['points'];n=data['side']
vertices=[(p[0],-p[1],p[2]) for p in points]
faces=[]
for z in range(n-1):
    for x in range(n-1):
        a=z*n+x;faces.append((a,a+n,a+n+1,a+1))
mesh=bpy.data.meshes.new('Actual meter-scale regional terrain');mesh.from_pydata(vertices,[],faces);mesh.update()
ob=bpy.data.objects.new('OriginFall woodland and river — metre scale',mesh);scene.collection.objects.link(ob)
ob['latitude_deg']=math.degrees(data['lat']);ob['longitude_deg']=math.degrees(data['lon']);ob['source']='Godot world sample, seed 20261227, 512 x 512 metres'
pal=['246a99','276337','527c45','385e51','8d9a4e','b8ab6c','d6b77b','8c9683','dbe7ea','85827b','6b5047','467c64','d6c49a','a18a71','5895ae']
def rgb(v):return [int(v[i:i+2],16)/255 for i in (0,2,4)]
# Shared vertex-colored terrain shader and noise for small-scale surface texture.
m=bpy.data.materials.new('Natural ground atlas');m.use_nodes=True
nodes=m.node_tree.nodes;links=m.node_tree.links
bs=nodes.get('Principled BSDF');bs.inputs['Roughness'].default_value=.91
attr=nodes.new('ShaderNodeVertexColor');attr.layer_name='BiomeColor'
noise=nodes.new('ShaderNodeTexNoise');noise.inputs['Scale'].default_value=185;noise.inputs['Detail'].default_value=4
ramp=nodes.new('ShaderNodeValToRGB');ramp.color_ramp.elements[0].color=(.42,.46,.36,1);ramp.color_ramp.elements[1].color=(1,.98,.85,1);links.new(noise.outputs['Fac'],ramp.inputs[0])
mul=nodes.new('ShaderNodeMixRGB');mul.blend_type='MULTIPLY';mul.inputs[0].default_value=.62;links.new(attr.outputs['Color'],mul.inputs[1]);links.new(ramp.outputs['Color'],mul.inputs[2]);links.new(mul.outputs[0],bs.inputs['Base Color'])
bump=nodes.new('ShaderNodeBump');bump.inputs['Strength'].default_value=.18;bump.inputs['Distance'].default_value=.6;links.new(noise.outputs['Fac'],bump.inputs['Height']);links.new(bump.outputs['Normal'],bs.inputs['Normal'])
mesh.materials.append(m)
color=mesh.color_attributes.new(name='BiomeColor',type='FLOAT_COLOR',domain='POINT')
for i,p in enumerate(points): color.data[i].color=(*rgb(pal[p[3]]),1)
for face in mesh.polygons:face.use_smooth=True
# Water from sampled river/lake heights, no invented extra water body.
wv=[(p[0],-p[1],p[5]+.08 if p[4]!='none' else p[2]-.15) for p in points];wf=[]
for z in range(n-1):
    for x in range(n-1):
        inds=[z*n+x,(z+1)*n+x,(z+1)*n+x+1,z*n+x+1]
        if sum(points[i][4]!='none' for i in inds)<2:continue
        wf.append(tuple(inds))
water_mesh=bpy.data.meshes.new('Sampled river water');water_mesh.from_pydata(wv,[],wf);water_mesh.update()
water=bpy.data.objects.new('Sampled river surface',water_mesh);scene.collection.objects.link(water)
wm=bpy.data.materials.new('River water');wm.diffuse_color=(.035,.18,.22,1);wm.use_nodes=True;bs=wm.node_tree.nodes['Principled BSDF'];bs.inputs['Base Color'].default_value=(.027,.12,.14,1);bs.inputs['Roughness'].default_value=.18;bs.inputs['Metallic'].default_value=.15
water_mesh.materials.append(wm)
bindings={r['id']:Path(r['path']).name for r in json.loads((base/'data/natural_asset_bindings.json').read_text())}
ids={row['asset'] for row in data['plants']}
source={}
# Import actual already-created flora packs, keep only the named R1 meshes.
for fn in set(bindings.get(i,'') for i in ids):
    p=base/'natural_assets'/fn
    if not p.is_file():continue
    before=set(bpy.data.objects);bpy.ops.import_scene.gltf(filepath=str(p))
    for o in set(bpy.data.objects)-before:
        if o.type=='MESH' and o.name.endswith('_R1') and o.name.split('_')[0] in ids:
            source[o.name.split('_')[0]]=o.data
        bpy.data.objects.remove(o,do_unlink=True)
placed=0
for row in data['plants']:
    if row['asset'] not in source:continue
    x,z,h=row['position'];obj=bpy.data.objects.new(row['id'],source[row['asset']]);scene.collection.objects.link(obj)
    obj.location=(x,-z,h);obj.rotation_euler.z=row['rotation'];obj.scale=(row['scale'],)*3;placed+=1
ob['actual_existing_flora_instances']=placed
world=bpy.data.worlds.new('Sky');world.use_nodes=True;world.node_tree.nodes['Background'].inputs[0].default_value=(.31,.48,.60,1);world.node_tree.nodes['Background'].inputs[1].default_value=.45;scene.world=world
sun=bpy.data.lights.new('Late afternoon','SUN');sun.energy=2.7;sun.angle=.12;sun.color=(1,.90,.75)
light=bpy.data.objects.new('Late afternoon',sun);scene.collection.objects.link(light);light.rotation_euler=(.55,-.5,-.6)
c=bpy.data.cameras.new('Regional lens');cam=bpy.data.objects.new('Regional camera',c);scene.collection.objects.link(cam);cam.location=(220,-260,190);cam.rotation_euler=(Vector((0,0,0))-cam.location).to_track_quat('-Z','Y').to_euler();c.type='ORTHO';c.ortho_scale=470;scene.camera=cam
scene.render.engine='CYCLES';scene.cycles.samples=14;scene.cycles.use_denoising=False;scene.render.resolution_x=1200;scene.render.resolution_y=900;scene.render.resolution_percentage=100;scene.view_settings.view_transform='AgX'
bpy.ops.wm.save_as_mainfile(filepath=str(out/'OriginFall_Woodland_Region.blend'),compress=True)
scene.render.filepath=str(out/'OriginFall_Woodland_Region.png');bpy.ops.render.render(write_still=True)
print('REGION COMPLETE',len(vertices),'terrain vertices',len(wf),'water quads',placed,'actual existing plant instances')
