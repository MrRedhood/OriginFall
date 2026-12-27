from advanced_mesh import *
def render_pack(specs,builders,category,tag,stem,folder):
    catalog={c['id']:c for c in json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'advanced_fictional_input_catalog.json')))}
    os.makedirs(folder,exist_ok=True);groups={};manifest=[]
    for i,name,kind,params in specs:
        id=f'APE-{i:06d}';obs=[];tiers={}
        for d,tier in enumerate(('MASTER','R0','R1','R2')):
            tiers[tier]={}
            parts=builders[kind](params,d)
            for side,m,offset in parts:
                ob=m.create(id+'_'+tier+'_'+side,mirror=side=='R',offset=offset)
                ob['asset_id']=id;ob['source_resource_id']=catalog[id]['old_id'];ob['tier']=tier;ob['wearable_side']=side;ob['queue_name']=name;ob['visual_status']='Inert civilian stock representation; operation, engineering & physical properties unverified.'
                tiers[tier][side]={'triangles':len(ob.data.polygons),'verts':len(ob.data.vertices),'preview_offset_x_m':offset}
                obs.append(ob)
        groups[id]=obs;manifest.append({'id':id,'row':i,'old_id':catalog[id]['old_id'],'source':catalog[id]['source'],'source_name':catalog[id]['source_name'],'name':name,'category':category,'tiers':tiers,'material_count':1,'texture_bytes':0,'functional_integration':'unverified','asset_placement':'independent named LOD nodes; only one tier selected; paired parts separate; art-only'})
    scene=bpy.context.scene;scene.render.engine='BLENDER_WORKBENCH';scene.display.shading.light='STUDIO';scene.display.shading.color_type='VERTEX';scene.display.shading.show_shadows=True;scene.display.shading.show_cavity=True;scene.display.shading.cavity_type='BOTH';scene.display.shading.background_type='WORLD';scene.world.color=(.075,.075,.075)
    scene.render.resolution_x=384;scene.render.resolution_y=384;scene.render.resolution_percentage=100;scene.render.image_settings.file_format='PNG';scene.render.film_transparent=True
    bpy.ops.object.camera_add();cam=bpy.context.object;cam.data.type='ORTHO';scene.camera=cam
    for a in manifest:
        id=a['id'];points=[]
        for b,obs in groups.items():
            for ob in obs:
                ob.hide_render=not(b==id and ob['tier']=='R0')
                if not ob.hide_render:points.extend(v.co for v in ob.data.vertices)
        lo=Vector([min(v[k] for v in points) for k in range(3)]);hi=Vector([max(v[k] for v in points) for k in range(3)]);focus=(lo+hi)/2;ext=max(hi-lo)
        cam.location=focus+Vector((.55,.95,.65))*ext*2.5;cam.rotation_euler=(focus-cam.location).to_track_quat('-Z','Y').to_euler();cam.data.ortho_scale=ext*1.48
        scene.render.filepath=os.path.join(folder,id+'_R0.png');bpy.ops.render.render(write_still=True)
    for obs in groups.values():
        for ob in obs:ob.hide_render=False;ob.hide_set(ob['tier']!='R0')
    blend=os.path.join(folder,stem+'.blend');bpy.ops.wm.save_as_mainfile(filepath=blend,compress=True)
    bpy.ops.object.select_all(action='DESELECT')
    for obs in groups.values():
        for ob in obs:
            if ob['tier']!='MASTER':ob.hide_set(False);ob.select_set(True)
    glb=os.path.join(folder,stem+'.glb');bpy.ops.export_scene.gltf(filepath=glb,export_format='GLB',use_selection=True,export_extras=True,export_vertex_color='ACTIVE')
    json.dump({'batch':tag,'asset_count':len(manifest),'blender':bpy.app.version_string,'assets':manifest,'blend_sha256':hashlib.sha256(open(blend,'rb').read()).hexdigest(),'glb_sha256':hashlib.sha256(open(glb,'rb').read()).hexdigest()},open(os.path.join(folder,'manifest.json'),'w'),indent=2)
