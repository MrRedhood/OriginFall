"""Matched Blender comparison of actual imported R0 bind geometry and measured
Godot wrapper offsets. Opaque water approximates current preview material.
Not an Android screenshot or a simulation animation claim."""
import bpy,json,sys
from pathlib import Path
from mathutils import Vector
base=Path(sys.argv[sys.argv.index("--")+1])
bind=json.loads((base/'project/game/data/animal_animation_bindings.json').read_text())['animals']
proof=json.loads((base/'actual_water_qa.json').read_text())
measure={r['id']:r for r in proof['actual_rows']}
out=base/'waterline_images';out.mkdir(exist_ok=True)
for aid,depth in [('FAU-000035',2.0),('PAN-000007',1.0),('FAU-000083',30.0)]:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    entry=bind[aid];path=base/'project/animal_assets'/Path(entry['path']).name
    bpy.ops.import_scene.gltf(filepath=str(path))
    model=bpy.data.objects.get(entry['mesh']);assert model and model.type=='MESH'
    imported=list(bpy.context.scene.objects)
    for obj in imported:
        if obj.type=='MESH':obj.hide_render=obj!=model
        if obj.type=='ARMATURE':
            if obj.animation_data:
                obj.animation_data.action=None
                for tr in obj.animation_data.nla_tracks:tr.mute=True
            for b in obj.pose.bones:b.matrix_basis.identity()
    holder=bpy.data.objects.new('ComparisonTransform',None);bpy.context.collection.objects.link(holder)
    for obj in imported:
        if obj.parent is None:
            matrix=obj.matrix_world.copy();obj.parent=holder;obj.matrix_world=matrix
    bpy.context.view_layer.update()
    bb=[model.matrix_world@Vector(c) for c in model.bound_box]
    center=Vector((sum(v.x for v in bb)/8,sum(v.y for v in bb)/8,0))
    L=max(max(v.x for v in bb)-min(v.x for v in bb),max(v.y for v in bb)-min(v.y for v in bb))
    assert L>0
    bpy.ops.mesh.primitive_plane_add(size=L*5,location=(center.x,center.y,0))
    water=bpy.context.object;mat=bpy.data.materials.new('Water: opaque preview approximation');mat.diffuse_color=(.035,.16,.20,1);mat.use_nodes=True
    shader=mat.node_tree.nodes.get('Principled BSDF');shader.inputs['Base Color'].default_value=(.035,.16,.20,1);shader.inputs['Roughness'].default_value=.28
    water.data.materials.append(mat)
    bpy.ops.object.camera_add();cam=bpy.context.object;sc=bpy.context.scene;sc.camera=cam
    target=center+Vector((0,0,L*.06));cam.location=center+Vector((L*.45,-L*1.9,L*1.18));cam.rotation_euler=(target-cam.location).to_track_quat('-Z','Y').to_euler();cam.data.type='ORTHO';cam.data.ortho_scale=L*1.28;cam.data.clip_start=max(.0001,L*.001);cam.data.clip_end=L*30
    for location,energy,size in [((-.45,-1.1,1.6),170,1.8),((1.05,1.15,1.7),110,1.0)]:
        bpy.ops.object.light_add(type='AREA',location=center+Vector(location)*L)
        lamp=bpy.context.object;lamp.data.energy=energy*L*L;lamp.data.size=size*L;lamp.rotation_euler=(target-lamp.location).to_track_quat('-Z','Y').to_euler()
    world=bpy.data.worlds.new('Neutral light');sc.world=world;world.use_nodes=True;world.node_tree.nodes['Background'].inputs[0].default_value=(.4,.48,.54,1);world.node_tree.nodes['Background'].inputs[1].default_value=.65
    sc.render.engine='CYCLES';sc.cycles.samples=16;sc.cycles.use_denoising=False;sc.render.resolution_x=480;sc.render.resolution_y=360;sc.render.resolution_percentage=100;sc.view_settings.view_transform='AgX'
    sc.render.image_settings.file_format='PNG'
    for label,offset in [('prior',-1.2 if aid=='FAU-000083' else -depth),('corrected',float(measure[aid]['new_root_offset']))]:
        holder.location.z=offset;bpy.context.view_layer.update()
        sc.render.filepath=str(out/f'{aid}_{label}.png');bpy.ops.render.render(write_still=True)
print('WATERLINE_MATCHED_BLENDER_COMPARISON_OK')
