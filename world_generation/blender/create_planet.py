"""Author globe overview with exact equal-area atlas mapped onto a spherical mesh.
This is an exterior render model only; true-size coordinates live in Godot.
"""
import bpy, math, sys
from pathlib import Path
from mathutils import Vector
base=Path(__file__).resolve().parents[1]
out=base/'blender';out.mkdir(exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
scene=bpy.context.scene
def globe_mesh(name,r,nlon,nlat):
    vertices=[(0,0,-r)]; uv=[(0,0)]
    for j in range(1,nlat):
        lat=-math.pi/2+math.pi*j/nlat
        for i in range(nlon):
            lon=-math.pi+math.tau*i/nlon
            vertices.append((r*math.cos(lat)*math.cos(lon),r*math.cos(lat)*math.sin(lon),r*math.sin(lat)))
    top=len(vertices);vertices.append((0,0,r))
    faces=[]; uvfaces=[]
    def idx(j,i):return 1+(j-1)*nlon+(i%nlon)
    def v(j):return (math.sin(-math.pi/2+math.pi*j/nlat)+1)/2
    for i in range(nlon):
        u0,u1=i/nlon,(i+1)/nlon
        faces.append((0,idx(1,i+1),idx(1,i)));uvfaces.append([(u0+u1)*.5,0,u1,v(1),u0,v(1)])
        for j in range(1,nlat-1):
            faces.append((idx(j,i),idx(j,i+1),idx(j+1,i+1),idx(j+1,i)))
            uvfaces.append([u0,v(j),u1,v(j),u1,v(j+1),u0,v(j+1)])
        faces.append((idx(nlat-1,i),idx(nlat-1,i+1),top));uvfaces.append([u0,v(nlat-1),u1,v(nlat-1),(u0+u1)*.5,1])
    mesh=bpy.data.meshes.new(name);mesh.from_pydata(vertices,[],faces);mesh.update()
    uvmap=mesh.uv_layers.new(name='Equal Area Atlas')
    for face,coords in zip(mesh.polygons,uvfaces):
        face.use_smooth=True
        for k,li in enumerate(face.loop_indices):uvmap.data[li].uv=coords[2*k:2*k+2]
    obj=bpy.data.objects.new(name,mesh);scene.collection.objects.link(obj);return obj
globe=globe_mesh('OriginFall_Spherical_Globe_Overview',10,144,72)
globe['real_radius_m']=892062058.0763855;globe['real_surface_km2']='10000000000000'
globe['preview_scale_only']=True;globe['ocean_A_km2']='500000000000';globe['ocean_B_km2']='700000000000';globe['ocean_C_km2']='1300000000000'
mat=bpy.data.materials.new('OriginFall actual equal-area geography');mat.use_nodes=True
nodes=mat.node_tree.nodes;links=mat.node_tree.links
bs=nodes.get('Principled BSDF');bs.inputs['Roughness'].default_value=.62
tex=nodes.new('ShaderNodeTexImage');tex.image=bpy.data.images.load(str(base/'data/globe_surface.jpg'));tex.image.pack();tex.interpolation='Linear'
links.new(tex.outputs['Color'],bs.inputs['Base Color'])
noise=nodes.new('ShaderNodeTexNoise');noise.inputs['Scale'].default_value=85;noise.inputs['Detail'].default_value=3
bump=nodes.new('ShaderNodeBump');bump.inputs['Strength'].default_value=.14;bump.inputs['Distance'].default_value=.025
links.new(noise.outputs['Fac'],bump.inputs['Height']);links.new(bump.outputs['Normal'],bs.inputs['Normal'])
globe.data.materials.append(mat)
# Atmosphere visual rim, not physical scaled gravity.
def light(name,typ,loc,power,color,size=5):
    data=bpy.data.lights.new(name,typ);data.energy=power;data.color=color
    if typ=='AREA':data.shape='DISK';data.size=size
    ob=bpy.data.objects.new(name,data);scene.collection.objects.link(ob);ob.location=loc;ob.rotation_euler=(-ob.location).to_track_quat('-Z','Y').to_euler()
light('Sunlight','AREA',(18,-26,24),6800,(1,.94,.81),18)
light('Blue atmosphere fill','AREA',(-20,4,-5),1800,(.49,.68,1),22)
light('Rim','AREA',(5,20,15),2600,(.5,.8,1),12)
world=bpy.data.worlds.new('Deep space');world.use_nodes=True;world.node_tree.nodes['Background'].inputs[0].default_value=(.006,.012,.025,1);world.node_tree.nodes['Background'].inputs[1].default_value=.55;scene.world=world
camera_data=bpy.data.cameras.new('Globe overview lens');cam=bpy.data.objects.new('Globe overview camera',camera_data);scene.collection.objects.link(cam);cam.location=(29,-28,13);cam.rotation_euler=(-cam.location).to_track_quat('-Z','Y').to_euler();cam.data.type='ORTHO';cam.data.ortho_scale=24;scene.camera=cam
scene.render.engine='CYCLES';scene.cycles.samples=32;scene.cycles.use_denoising=False
scene.render.resolution_x=1000;scene.render.resolution_y=1000;scene.render.resolution_percentage=100
scene.view_settings.view_transform='AgX'
bpy.ops.wm.save_as_mainfile(filepath=str(out/'OriginFall_Planet_Globe.blend'))
bpy.ops.object.select_all(action='DESELECT');globe.select_set(True);bpy.context.view_layer.objects.active=globe
bpy.ops.export_scene.gltf(filepath=str(out/'OriginFall_Planet_Globe.glb'),export_format='GLB',use_selection=True,export_yup=True)
scene.render.filepath=str(out/'OriginFall_Planet_Globe.png');bpy.ops.render.render(write_still=True)
print('GLOBE COMPLETE',len(globe.data.vertices),len(globe.data.polygons))
