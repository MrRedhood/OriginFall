"""Blender presentation from the exact Godot metric sample export; no fake concept art."""
import bpy, json, math, gzip
from pathlib import Path
from mathutils import Vector
from PIL import Image, ImageDraw, ImageFont
root=Path(__file__).resolve().parents[1];out=root/'blender';tiles=out/'environment_tiles';tiles.mkdir(exist_ok=True)
path=root/'data/environment_gallery_samples.json'
data=json.loads(path.read_text() if path.exists() else gzip.decompress((root/'data/environment_gallery_samples.json.gz').read_bytes()))
bpy.ops.wm.read_factory_settings(use_empty=True)
scene=bpy.context.scene
bindings={a['id']:Path(a['path']).name for a in json.loads((root/'data/natural_asset_bindings.json').read_text())}
profiles={int(a['id']):a for a in json.loads((root/'data/environment_profiles.json').read_text())}
# Reuse exact existing mobile R1 meshes, not newly duplicated source assets.
asset_ids={a['asset'] for region in data['profiles'] for a in region['natural']}
source={}
for file in sorted({bindings.get(a,'') for a in asset_ids}):
    if not file:continue
    p=root/'natural_assets'/file
    if not p.is_file():raise FileNotFoundError(p)
    before=set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=str(p))
    for o in set(bpy.data.objects)-before:
        if o.type=='MESH' and o.name.endswith('_R1') and o.name.split('_')[0] in asset_ids:
            source[o.name.split('_')[0]]=o.data
            o.data.use_fake_user=True
        bpy.data.objects.remove(o,do_unlink=True)
assert asset_ids.issubset(source),asset_ids-set(source)
def make_surface_material():
    mat=bpy.data.materials.new('Shared seeded terrain shader');mat.use_nodes=True
    nodes=mat.node_tree.nodes;links=mat.node_tree.links
    bs=nodes.get('Principled BSDF');bs.inputs['Roughness'].default_value=.92
    v=nodes.new('ShaderNodeVertexColor');v.layer_name='SurfaceColor'
    noise=nodes.new('ShaderNodeTexNoise');noise.inputs['Scale'].default_value=95;noise.inputs['Detail'].default_value=3.3
    ramp=nodes.new('ShaderNodeValToRGB');ramp.color_ramp.elements[0].color=(.48,.45,.43,1);ramp.color_ramp.elements[1].color=(1,.99,.94,1)
    links.new(noise.outputs['Fac'],ramp.inputs[0])
    mix=nodes.new('ShaderNodeMixRGB');mix.blend_type='MULTIPLY';mix.inputs[0].default_value=.58;links.new(v.outputs[0],mix.inputs[1]);links.new(ramp.outputs[0],mix.inputs[2]);links.new(mix.outputs[0],bs.inputs['Base Color'])
    bump=nodes.new('ShaderNodeBump');bump.inputs['Strength'].default_value=.18;bump.inputs['Distance'].default_value=.45
    links.new(noise.outputs['Fac'],bump.inputs['Height']);links.new(bump.outputs['Normal'],bs.inputs['Normal'])
    return mat
mat=make_surface_material()
wm=bpy.data.materials.new('Water surface');wm.use_nodes=True;bs=wm.node_tree.nodes['Principled BSDF'];bs.inputs['Base Color'].default_value=(.035,.15,.18,1);bs.inputs['Roughness'].default_value=.21
world=bpy.data.worlds.new('Atmospheric ambient');world.use_nodes=True
world.node_tree.nodes['Background'].inputs[0].default_value=(.25,.34,.43,1);world.node_tree.nodes['Background'].inputs[1].default_value=.48;scene.world=world
sun=bpy.data.lights.new('Soft sun','SUN');sun.energy=2.7;sun.angle=.18;sun.color=(1,.93,.83)
sunob=bpy.data.objects.new('Sun',sun);scene.collection.objects.link(sunob);sunob.rotation_euler=(.65,-.48,-.7)
camdata=bpy.data.cameras.new('Metric terrain gallery camera');cam=bpy.data.objects.new('Terrain camera',camdata);scene.collection.objects.link(cam);camdata.type='ORTHO';scene.camera=cam
scene.render.engine='CYCLES';scene.cycles.samples=14;scene.cycles.use_denoising=False
scene.render.resolution_x=720;scene.render.resolution_y=540;scene.render.resolution_percentage=100
scene.view_settings.view_transform='AgX'
collections=[];meta=[]
for region in data['profiles']:
    id=region['id'];coll=bpy.data.collections.new(f'{id:02d} {region["name"]} (actual 256 m sample)');scene.collection.children.link(coll);collections.append(coll)
    samples=region['points'];n=region['side']
    verts=[(p[0],-p[1],p[2]) for p in samples];faces=[]
    for z in range(n-1):
        for x in range(n-1):
            a=z*n+x;faces.append((a,a+n,a+n+1,a+1))
    mesh=bpy.data.meshes.new(f'Terrain_{id:02d}');mesh.from_pydata(verts,[],faces);mesh.update()
    terrain=bpy.data.objects.new(region['name']+' — sampled terrain',mesh);coll.objects.link(terrain);mesh.materials.append(mat)
    terrain['seed']=str(data['seed']);terrain['latitude_rad']=region['lat'];terrain['longitude_rad']=region['lon'];terrain['extent_metres']=256;terrain['fictional']=region['fictional']
    color=mesh.color_attributes.new(name='SurfaceColor',type='FLOAT_COLOR',domain='POINT')
    # Godot Color uses linear values for rendering; preserve query colors for comparison.
    for i,p in enumerate(samples):color.data[i].color_srgb=(p[6],p[7],p[8],1)
    for q in mesh.polygons:q.use_smooth=True
    wv=[(p[0],-p[1],p[5]+.075 if p[4]!='none' else p[2]-.15) for p in samples];wf=[]
    for face in faces:
        if sum(samples[i][4]!='none' for i in face)>=2:wf.append(face)
    if wf:
        wmesh=bpy.data.meshes.new('Sampled water field');wmesh.from_pydata(wv,[],wf);wmesh.update();water=bpy.data.objects.new('Water',wmesh);coll.objects.link(water);wmesh.materials.append(wm)
    placed=0
    for a in region['natural']:
        mesh=source[a['asset']]
        x,z,h=a['position'];o=bpy.data.objects.new(a['id'],mesh);coll.objects.link(o)
        o.location=(x,-z,h);o.rotation_euler.z=a['rotation'];o.scale=(a['scale'],)*3
        placed+=1
    terrain['placed_existing_assets']=placed
    low=min(v[2] for v in verts);high=max(v[2] for v in verts)
    center=(low+high)*.5
    meta.append({'id':id,'name':region['name'],'fictional':region['fictional'],'instances':placed,'relief_m':high-low,'latitude_rad':region['lat'],'longitude_rad':region['lon'],'center_z':center})
# Save all nine independent exterior landmark samples in one editable source.
for c in collections:c.hide_render=True;c.hide_viewport=True
collections[0].hide_render=False;collections[0].hide_viewport=False
cam.location=(210,-245,175);cam.rotation_euler=(-cam.location).to_track_quat('-Z','Y').to_euler();camdata.ortho_scale=365
bpy.ops.wm.save_as_mainfile(filepath=str(out/'OriginFall_Environment_Gallery.blend'),compress=True)
for coll,item in zip(collections,meta):
    for c in collections:c.hide_render=True
    coll.hide_render=False;coll.hide_viewport=False
    cz=item['center_z'];cam.location=(205,-240,175+cz);cam.rotation_euler=(Vector((0,0,cz))-cam.location).to_track_quat('-Z','Y').to_euler();camdata.ortho_scale=max(360,260+item['relief_m']*.65)
    scene.render.filepath=str(tiles/(str(item['id'])+'.png'));bpy.ops.render.render(write_still=True)
    coll.hide_viewport=True
    print("RENDERED",item['name'],item['instances'],item['relief_m'])
# Assemble actual Blender output images into a labelled preview.
im=Image.new('RGB',(1500,1280),'#101c28');draw=ImageDraw.Draw(im)
font='/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf';bold='/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf'
def ft(size,strong=False):return ImageFont.truetype(bold if strong else font,size)
draw.text((40,22),'ORIGINFALL  /  ENVIRONMENT GALLERY',font=ft(34,True),fill='#eaf4f5')
draw.text((40,66),'Actual Godot metric terrain samples reconstructed in Blender — reference seed 20261227',font=ft(17),fill='#a8c0c9')
for k,item in enumerate(meta):
    x=40+(k%3)*480;y=106+(k//3)*382
    tile=Image.open(tiles/(str(item['id'])+'.png')).convert('RGB').resize((460,302),Image.Resampling.LANCZOS)
    im.paste(tile,(x,y))
    draw.text((x+3,y+308),item['name'],font=ft(19,True),fill='#b6e1e3' if item['fictional'] else '#eaf0ec')
    draw.text((x+3,y+334),f'{"Fictional" if item["fictional"] else "Natural"} · 256 × 256 m · {item["instances"]} asset instances',font=ft(13),fill='#a8c0c9')
im.save(out/'OriginFall_Environment_Gallery.jpg',quality=92)
(out/'environment_gallery_manifest.json').write_text(json.dumps({'seed':data['seed'],'source_environment_sha256':data['environment_sha256'],'tiles':meta,'actual_mesh_sources':len(source)},indent=2)+'\n')
print('GALLERY COMPLETE',len(meta),'actual regions',sum(x['instances'] for x in meta),'existing instances')
