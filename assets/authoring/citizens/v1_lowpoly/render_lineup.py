"""Render actual V1 derivative GLB meshes, no proxy silhouettes."""
import argparse,sys,math
from pathlib import Path
import bpy
from mathutils import Vector

def main():
    ap=argparse.ArgumentParser();ap.add_argument('--repo-root',type=Path,required=True);ap.add_argument('--out',type=Path,required=True);ap.add_argument('--tier',choices=['R0','R1','R2'],default='R0');ap.add_argument('--pbr',action='store_true');args=ap.parse_args(sys.argv[sys.argv.index('--')+1:])
    bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
    names=['adult-male-01','adult-female-01','adult-male-02','adult-female-04','child-male-01','child-female-01','young-child-male-01','young-child-female-01','infant-male-01','infant-female-01']
    rootpath=args.repo_root/'assets/runtime/citizens/v1/SPC-000001'
    for i,name in enumerate(names):
        id='CIT-SPC-000001-'+name
        old=set(bpy.data.objects)
        bpy.ops.import_scene.gltf(filepath=str(rootpath/(id+'.glb')))
        new=[o for o in bpy.data.objects if o not in old]
        roots=[o for o in new if o.parent not in new]
        assert len(roots)>0
        x=(i%5-2)*1.15;y=1.2 if i<5 else -1.2
        for o in roots:o.location.x+=x;o.location.y+=y
        found=0
        for o in new:
            if o.type=='MESH':
                wanted=o.name==id+'__'+args.tier
                o.hide_render=not wanted;o.hide_set(not wanted);found+=int(wanted)
        assert found==1,(id,[o.name for o in new])
        # Arrange adult roles and children in two tiers, preserving actual height.
        if i<5:
            for o in roots:o.location.z+=.03
        labelcurve=bpy.data.curves.new('Caption','FONT');labelcurve.body=name.replace('-01','').replace('-02',' 2').replace('-04',' 4').replace('young-child','young').replace('adult-','')
        labelcurve.size=.12;labelcurve.align_x='CENTER';labelcurve.align_y='CENTER'
        label=bpy.data.objects.new('Caption',labelcurve);bpy.context.scene.collection.objects.link(label)
        label.location=(x,y-.58,.016)
    # Workbench shows actual low-poly silhouettes and embedded material base colors,
    # stable and fast; PBR texture preservation is checked separately in binary QA.
    scene=bpy.context.scene;scene.render.engine='BLENDER_EEVEE_NEXT' if args.pbr else 'BLENDER_WORKBENCH';scene.render.resolution_x=1500;scene.render.resolution_y=900;scene.render.resolution_percentage=100
    scene.display.shading.light='STUDIO';scene.display.shading.studiolight_rotate_z=0.3;scene.display.shading.studio_light='paint.sl'
    scene.display.shading.color_type='MATERIAL';scene.display.shading.show_shadows=True;scene.display.shading.show_cavity=True
    scene.display.shading.cavity_type='WORLD';scene.display.shading.curvature_ridge_factor=1.5
    scene.display.shading.background_type='WORLD';scene.world.color=(.14,.16,.19)
    if args.pbr:
        scene.world.use_nodes=True;scene.world.node_tree.nodes['Background'].inputs['Color'].default_value=(.35,.41,.52,1);scene.world.node_tree.nodes['Background'].inputs['Strength'].default_value=.35
        for name,loc,target,power,size in [('Key',(-3,-5,7),(0,0,1),1800,7),('Fill',(4,-2,5),(0,0,1),1200,5),('Rim',(1,4,6),(0,0,1),1600,6)]:
            data=bpy.data.lights.new(name,'AREA');data.energy=power;data.shape='DISK';data.size=size
            light=bpy.data.objects.new(name,data);scene.collection.objects.link(light);light.location=loc;light.rotation_euler=(Vector(target)-light.location).to_track_quat('-Z','Y').to_euler()
        scene.view_settings.view_transform='AgX'

    scene.display.shading.show_object_outline=False
    bpy.ops.mesh.primitive_plane_add(size=200);floor=bpy.context.object;floor.location.z=-.04;mat=bpy.data.materials.new('Floor');mat.diffuse_color=(.18,.20,.22,1);mat.use_nodes=True;mat.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value=(.16,.19,.23,1);mat.node_tree.nodes['Principled BSDF'].inputs['Roughness'].default_value=.9;floor.data.materials.append(mat)
    camera_data=bpy.data.cameras.new('Lineup');camera=bpy.data.objects.new('Lineup',camera_data);scene.collection.objects.link(camera)
    camera.location=(3,-10,7.7) if args.pbr else (0,-10,7.7);camera.rotation_euler=(Vector((0,0,.65))-camera.location).to_track_quat('-Z','Y').to_euler();camera_data.type='ORTHO';camera_data.ortho_scale=6.6;scene.camera=camera
    # Orient caption to camera so labels are readable on diagnostic render.
    for o in bpy.data.objects:
        if o.type=='FONT':
            o.rotation_euler=camera.rotation_euler;o.location.z=.07
            if args.pbr:
                textmat=bpy.data.materials.get('Title') or bpy.data.materials.new('Title');textmat.use_nodes=True;shader=textmat.node_tree.nodes['Principled BSDF'];shader.inputs['Base Color'].default_value=(.7,.8,.9,1);shader.inputs['Emission Color'].default_value=(.7,.8,.9,1);shader.inputs['Emission Strength'].default_value=.35
                o.data.materials.append(textmat)
    args.out.parent.mkdir(parents=True,exist_ok=True);scene.render.filepath=str(args.out);scene.render.image_settings.file_format='PNG';bpy.ops.render.render(write_still=True)

if __name__=='__main__':main()
