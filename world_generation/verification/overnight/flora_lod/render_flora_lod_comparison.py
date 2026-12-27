"""Matched view of actual authored R0/R1/R2 geometric tiers.
Neutral Blender QA, not game screenshots or Android FPS measurements.
"""
import bpy,sys,json
from pathlib import Path
from mathutils import Vector
d=Path(sys.argv[sys.argv.index('--')+1]);out=d/'rendered';out.mkdir(exist_ok=True)
bindings=json.loads((d/'project/data/vegetation_motion_bindings.json').read_text())
for id in ['PLT-000283','PLT-000197','PLT-000252']:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    path=d/'project/natural_assets'/bindings[id]['pack']
    bpy.ops.import_scene.gltf(filepath=str(path))
    sc=bpy.context.scene;meshes=[o for o in bpy.data.objects if o.type=='MESH']
    targets={tier:next(o for o in meshes if o.name==id+'_'+tier) for tier in ['R0','R1','R2']}
    bounds=[o.matrix_world@Vector(v) for o in targets.values() for v in o.bound_box]
    lower=Vector((min(v.x for v in bounds),min(v.y for v in bounds),min(v.z for v in bounds)))
    upper=Vector((max(v.x for v in bounds),max(v.y for v in bounds),max(v.z for v in bounds)))
    center=(lower+upper)/2;L=max(upper-lower);assert L>0
    world=bpy.data.worlds.new('Neutral');sc.world=world;world.use_nodes=True;world.node_tree.nodes['Background'].inputs[0].default_value=(.38,.46,.48,1);world.node_tree.nodes['Background'].inputs[1].default_value=.55
    bpy.ops.object.camera_add();cam=bpy.context.object;sc.camera=cam;cam.data.type='ORTHO';cam.data.ortho_scale=L*1.40;cam.data.clip_start=L*.001;cam.data.clip_end=L*50
    def aim(obj,point):obj.rotation_euler=(point-obj.location).to_track_quat('-Z','Y').to_euler()
    cam.location=center+Vector((.85,-2.1,1.45))*L;aim(cam,center)
    for pos,power,size in [((.8,-1.4,2.1),120,1.8),((-1.1,-.8,.7),45,1.2),((-.6,1.4,1.7),85,1.6)]:
        bpy.ops.object.light_add(type='AREA',location=center+Vector(pos)*L)
        lamp=bpy.context.object;lamp.data.energy=power*L*L;lamp.data.size=size*L;aim(lamp,center)
    sc.render.engine='CYCLES';sc.cycles.samples=16;sc.cycles.use_denoising=False
    sc.render.resolution_x=400;sc.render.resolution_y=360;sc.render.resolution_percentage=100;sc.render.film_transparent=True;sc.view_settings.view_transform='AgX'
    for tier,obj in targets.items():
        for mesh in meshes:mesh.hide_render=mesh!=obj
        sc.render.filepath=str(out/f'{id}_{tier}.png');bpy.ops.render.render(write_still=True)
print('ACTUAL_FLORA_LOD_VISUAL_OK')
