#!/usr/bin/env python3
"""Reconstructed exact original R0 gallery render recipe, Blender 4.3.2.
No source writes. Outputs 256px transparent PNG; encode separately.
"""
import argparse,hashlib,json,struct,sys
from pathlib import Path
import bpy
from mathutils import Vector
CASES=(
 ("BLD-006851","BLD-930005","assets/runtime/buildings/legacy/Legacy_Exterior_Buildings_003.glb","8548c8ccbb7539518b4ba718df6a1646f0f03188e2b4208d7be62d3874db9cdd",696),
 ("WTR-000023","WTR-000023","assets/runtime/water/Water_Sources_Storage_001.glb","bea3134c9f4c4a7d22dd2535d58e884fc5e44cee206520818e22a8f67ab95d08",354),
)
def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
def light(scene,name,target,location,energy,scale):
    data=bpy.data.lights.new(name,'AREA');data.energy=energy;data.shape='DISK';data.size=scale
    obj=bpy.data.objects.new(name,data);scene.collection.objects.link(obj);obj.location=location;obj.rotation_euler=(target-obj.location).to_track_quat('-Z','Y').to_euler()
def render(root,out,row):
    asset,plan,rel,expected,triangles=row;file=root/rel;node=asset+'_R0'
    if not file.is_file() or sha(file)!=expected:raise ValueError("Source missing or SHA mismatch "+rel)
    raw=file.read_bytes()
    if raw[:4]!=b'glTF':raise ValueError("Not an original GLB")
    doc=json.loads(raw[20:20+struct.unpack_from('<I',raw,12)[0]])
    matches=[n for n in doc['nodes'] if n.get('name')==node]
    if len(matches)!=1 or 'mesh' not in matches[0] or 'children' in matches[0]:raise ValueError("Ambiguous R0 role "+node)
    prim=doc['meshes'][matches[0]['mesh']]['primitives']
    source_triangles=sum(doc['accessors'][p['indices']]['count']//3 for p in prim)
    if source_triangles!=triangles:raise ValueError("Unexpected source triangles")
    bpy.ops.wm.read_factory_settings(use_empty=True);bpy.ops.import_scene.gltf(filepath=str(file))
    found=[o for o in bpy.context.scene.objects if o.name==node and o.type=='MESH']
    if len(found)!=1:raise ValueError("Ambiguous imported mesh "+node)
    mesh=found[0];matrix=mesh.matrix_world.copy();mesh.parent=None;mesh.matrix_world=matrix
    for ob in list(bpy.context.scene.objects):
        if ob!=mesh:bpy.data.objects.remove(ob,do_unlink=True)
    mesh.data.calc_loop_triangles()
    if len(mesh.data.loop_triangles)!=triangles:raise ValueError("Imported triangles mismatch")
    pts=[mesh.matrix_world@v.co for v in mesh.data.vertices]
    lo=Vector(tuple(min(p[i] for p in pts) for i in range(3)));hi=Vector(tuple(max(p[i] for p in pts) for i in range(3)))
    target=(lo+hi)*.5;extent=max(hi-lo);scene=bpy.context.scene
    camera_data=bpy.data.cameras.new('GalleryCamera');camera_data.type='ORTHO'
    camera=bpy.data.objects.new('GalleryCamera',camera_data);scene.collection.objects.link(camera)
    camera.location=target+Vector((1,-1,.90)).normalized()*extent*3
    camera.rotation_euler=(target-camera.location).to_track_quat('-Z','Y').to_euler()
    basis=camera.rotation_euler.to_matrix().transposed();projected=[basis@(p-target) for p in pts]
    minx,maxx=min(p.x for p in projected),max(p.x for p in projected);miny,maxy=min(p.y for p in projected),max(p.y for p in projected)
    camera.location+=camera.rotation_euler.to_matrix()@Vector(((minx+maxx)*.5,(miny+maxy)*.5,0))
    camera_data.ortho_scale=max(maxx-minx,maxy-miny)*1.13;scene.camera=camera
    scene.world=bpy.data.worlds.new('Neutral studio');scene.world.use_nodes=True
    scene.world.node_tree.nodes['Background'].inputs[0].default_value=(.65,.65,.65,1)
    scene.world.node_tree.nodes['Background'].inputs[1].default_value=.38
    light(scene,'Key',target,target+Vector((-1.5,-2,3))*extent,extent**2*240,extent*2.0)
    light(scene,'Fill',target,target+Vector((2,-.5,1.5))*extent,extent**2*85,extent*1.5)
    light(scene,'Rim',target,target+Vector((-.7,2,2))*extent,extent**2*130,extent*1.3)
    scene.render.engine='CYCLES';scene.cycles.device='CPU';scene.cycles.samples=96;scene.cycles.use_denoising=False;scene.cycles.seed=1729
    scene.view_settings.view_transform='Standard';scene.view_settings.look='None';scene.view_settings.exposure=-.40
    scene.render.resolution_x=256;scene.render.resolution_y=256;scene.render.resolution_percentage=100
    scene.render.film_transparent=True;scene.render.image_settings.file_format='PNG';scene.render.image_settings.color_mode='RGBA';scene.render.image_settings.color_depth='8'
    scene.render.filepath=str(out/f'{asset}.png');bpy.ops.render.render(write_still=True)
    if sha(file)!=expected:raise ValueError("Source changed")
    return {"visual_id":asset,"plan_id":plan,"source_path":rel,"source_sha256":expected,"role":node,"source_triangles":source_triangles,"imported_triangles":len(mesh.data.loop_triangles),"imported_vertices":len(mesh.data.vertices),"material_names":[m.name for m in mesh.data.materials],"color_attributes":[a.name for a in mesh.data.color_attributes],"uv_layers":[u.name for u in mesh.data.uv_layers],"blender_xyz_bounds_m":[list(lo),list(hi)],"image":f'{asset}.png',"image_sha256":sha(out/f'{asset}.png')}
def main():
    if bpy.app.version!=(4,3,2):raise RuntimeError("Pinned Blender 4.3.2 required")
    p=argparse.ArgumentParser();p.add_argument('--repo-root',type=Path,required=True);p.add_argument('--output',type=Path,required=True);args=p.parse_args(sys.argv[sys.argv.index('--')+1:])
    root=args.repo_root.resolve();out=args.output.resolve()
    if out.is_relative_to(root) or out.exists():raise ValueError("New isolated output directory required")
    out.mkdir(parents=True);rows=[render(root,out,row) for row in CASES]
    (out/'render_receipt.json').write_text(json.dumps({'schema':1,'blender':'4.3.2','rows':rows},indent=2)+'\n')
    print('DEVELOPER_CARD_RENDER models=2 source_hashes_unchanged=2 triangles=1050 failures=0')
if __name__=='__main__':main()
