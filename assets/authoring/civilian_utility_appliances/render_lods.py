import bpy,sys,json
from pathlib import Path
from mathutils import Vector
folder=Path(sys.argv[sys.argv.index('--')+1])
manifest=json.load(open(folder/'manifest.json'))
scene=bpy.context.scene;cam=scene.camera
scene.render.resolution_x=260;scene.render.resolution_y=260;scene.render.resolution_percentage=100
scene.render.engine='BLENDER_WORKBENCH';scene.render.film_transparent=True
objects=[o for o in bpy.data.objects if o.type=='MESH']
for a in manifest['assets']:
    r0=bpy.data.objects[a['id']+'_R0_MAIN'];points=[v.co for v in r0.data.vertices]
    lo=Vector([min(v[k] for v in points) for k in range(3)]);hi=Vector([max(v[k] for v in points) for k in range(3)])
    focus=(lo+hi)/2;ext=max(hi-lo);cam.location=focus+Vector((.59,1.10,.59))*ext*2.5
    cam.rotation_euler=(focus-cam.location).to_track_quat('-Z','Y').to_euler();cam.data.ortho_scale=ext*1.44
    for tier in ['R0','R1','R2']:
        name=a['id']+'_'+tier+'_MAIN'
        for o in objects:o.hide_render=(o.name!=name);o.hide_set(o.name!=name)
        scene.render.filepath=str(folder/(a['id']+'_'+tier+'_lod.png'))
        bpy.ops.render.render(write_still=True)
