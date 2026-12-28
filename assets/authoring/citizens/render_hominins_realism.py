import bpy,sys
from mathutils import Vector
from pathlib import Path
args=sys.argv[sys.argv.index('--')+1:]
scene=bpy.context.scene
scene.render.engine='CYCLES';scene.cycles.samples=16;scene.cycles.use_denoising=False
scene.render.resolution_x=1500;scene.render.resolution_y=880;scene.render.resolution_percentage=100
scene.world.color=(.10,.11,.12);scene.view_settings.exposure=-.3
# Show real game geometry, only R0. If pair view, isolate first adult male/female side by side.
mode=args[1] if len(args)>1 else 'gallery'
rigs=[x for x in scene.objects if x.type=='ARMATURE']
if mode in ('pair','face','walk'):
    good=[next((r for r in rigs if 'adult-male-01__RIG' in r.name),None),next((r for r in rigs if 'adult-female-01__RIG' in r.name),None)]
    good=[r for r in good if r is not None]
    if not good:good=rigs[:2]
    for r in rigs:
        if r not in good:
            for child in r.children:child.hide_render=True
    gap=.74 if mode in ('pair','walk') else .37
    for i,r in enumerate(good):r.location=(gap*i,0,0)
    # Three quarter full body or face views show actual continuous anatomy.
    center=Vector((gap*.5,0,.88 if mode in ('pair','walk') else 1.59))
    cam_at=center+Vector((1.8,-8,1.15 if mode in ('pair','walk') else .14))
    ortho=3.22 if mode in ('pair','walk') else .81
    if mode=='walk':
        for r in good:
            for tr in r.animation_data.nla_tracks:tr.mute=tr.name!='walk'
        scene.frame_set(7)
else:
    for r in rigs:r.location.y*=1.45
    center=Vector((2.5,1.38,.80));cam_at=Vector((3,-8.2,7.7));ortho=7.5
    if len(rigs)<=4:center=Vector((1.875,0,.85));cam_at=Vector((2,-7.3,3.8));ortho=5.4
    if mode=='far':
        for r in rigs:
            for child in r.children:
                child.hide_render=not child.name.endswith('__R1')
                if child.name.endswith('__R1'):child.hide_viewport=False
        ortho=11.2
bpy.ops.mesh.primitive_plane_add(size=100,location=(2,1,-.005));ground=bpy.context.object
mat=bpy.data.materials.new('QA studio');mat.diffuse_color=(.105,.12,.13,1);ground.data.materials.append(mat)
bpy.ops.object.camera_add(location=cam_at);cam=bpy.context.object;cam.rotation_euler=(center-cam.location).to_track_quat('-Z','Y').to_euler();cam.data.type='ORTHO';cam.data.ortho_scale=ortho;scene.camera=cam
for name,loc,e,size in [('key',(-3.2,-4.5,6.3),1700,5),('fill',(5,-1,4),800,4),('rim',(1,5,5),1200,3)]:
 bpy.ops.object.light_add(type='AREA',location=loc);o=bpy.context.object;o.data.energy=e;o.data.shape='DISK';o.data.size=size;o.rotation_euler=(center-o.location).to_track_quat('-Z','Y').to_euler()
scene.render.image_settings.file_format='PNG';scene.render.filepath=args[0];bpy.ops.render.render(write_still=True)
