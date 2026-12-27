import bpy, math, random, json, os, hashlib
from mathutils import Vector
from math import sin,cos,exp,sqrt,pi
OUT=os.path.dirname(os.path.abspath(__file__))
bpy.ops.object.select_all(action='SELECT'); bpy.ops.object.delete(use_global=False)
specs=[
('TRN-000001','Watershed outlet and stream junction','watershed'),
('TRN-000002','Coastal tidal inlet','inlet'),
('TRN-000003','Terraced hillside field','terrace'),
]
m=bpy.data.materials.new('OriginFall terrain baked vertex palette'); m.use_nodes=True
n=m.node_tree.nodes.new('ShaderNodeVertexColor'); n.layer_name='TerrainTint'
p=m.node_tree.nodes.get('Principled BSDF'); m.node_tree.links.new(n.outputs['Color'],p.inputs['Base Color']); p.inputs['Roughness'].default_value=.91; m.diffuse_color=(.25,.34,.18,1)
def clamp(x): return min(1,max(0,x))
def mix(a,b,t): return tuple(x+(y-x)*clamp(t) for x,y in zip(a,b))
def sample(kind,x,y):
    u=x/24; v=y/24
    detail=.45*sin(11*u+2*v)*cos(10*v-3*u)+.20*sin(28*u+19*v)
    if kind=='watershed':
        # Independent tributaries visibly join a downstream meandering reach.
        a=abs(u-(.09*sin(4*v)+.03))
        b=abs(u-(.63*max(v,0)+.03)) if v>=0 else 2
        c=abs(u-(-.63*max(v,0)+.03)) if v>=0 else 2
        d=min(a,b,c); water=d<.125
        z=max(0,3.9*(1-exp(-17*max(d-.10,0)**2))+.43*detail)
        color=(.035,.19,.22) if water else mix((.43,.34,.20),(.14,.27,.085),clamp((d-.12)*5))
        if water: z=.045; color=mix(color,(.08,.32,.33),.5+detail*.5)
    elif kind=='inlet':
        center=.20*sin(3*v)+.03
        d=abs(u-center); width=.20+.31*max(-v,0)+.065*sin(8*v)
        water=(d<width or v<-.77)
        if water: z=.04;color=mix((.025,.16,.22),(.08,.36,.36),clamp((d/width)*.7+detail*.18))
        else:
            shore=min(d-width,v+.77)
            z=max(.045,min(3.5,shore*8)+detail*.4)
            color=mix((.67,.53,.30),(.22,.35,.13),clamp(shore*4))
    else:
        slope=(v+1)*.5; step=math.floor(slope*7)/7
        fraction=(slope*7)%1
        z=7.2*step+.20*detail+max(0,(fraction-.80)*4)
        ridge=fraction>.80
        color=(.32,.25,.15) if ridge else mix((.19,.30,.095),(.42,.35,.16),.50+.4*cos(45*u+sin(9*v)))
        # Breaks at side edges distinguish bare retaining banks from cultivated terraces.
        if abs(u)>.84: color=(.34,.26,.15);z=7.2*slope
    if kind!='terrace' and not water: color=mix(color,(.29,.24,.13),clamp(.10+detail*.28))
    color=tuple(clamp(c*(.95+.075*sin(x*2.9+y*1.7))) for c in color)+(1,)
    return z,color
def make(asset,kind,tier,res):
    verts=[]; cols=[]; faces=[]
    for iy in range(res+1):
        for ix in range(res+1):
            x=-24+48*ix/res;y=-24+48*iy/res
            z,c=sample(kind,x,y);verts.append((x,y,z)); cols.append(c)
    for iy in range(res):
        for ix in range(res):
            a=iy*(res+1)+ix;b=a+1;c=a+res+1;d=c+1
            faces.extend([(a,b,d),(a,d,c)])
    me=bpy.data.meshes.new(asset+'_'+tier+'_mesh');me.from_pydata(verts,[],faces);me.update()
    attr=me.color_attributes.new(name='TerrainTint',type='BYTE_COLOR',domain='POINT')
    for a,c in zip(attr.data,cols):a.color=c
    me.color_attributes.active_color=attr
    ob=bpy.data.objects.new(asset+'_'+tier,me);bpy.context.collection.objects.link(ob);ob.data.materials.append(m)
    for p in me.polygons:p.use_smooth=True
    ob['originfall_asset_id']=asset;ob['tier']=tier;ob['placement']='48m terrain patch; independently place one selected LOD; boundary samples are identical at shared grid coordinates';ob['physics']='No gameplay or generated collision; terrain surface visual only'
    return ob
groups={}; metadata=[]
for id,name,kind in specs:
    groups[id]=[make(id,kind,t,n) for t,n in [('MASTER',72),('R0',32),('R1',16),('R2',8)]]
    metadata.append({'id':id,'name':name,'lod_triangles':{o['tier']:len(o.data.polygons) for o in groups[id]},'footprint_m':[48,48],'material_count':1,'color_method':'shared material, baked per-vertex palette, no texture residency','collision':'R2 surface candidate only; game collision deferred','edge':'same coordinate height sampling across LODs; different terrain types need transition tiles'})
scene=bpy.context.scene
scene.render.engine='BLENDER_WORKBENCH'
scene.display.shading.light='STUDIO';scene.display.shading.color_type='VERTEX';scene.display.shading.show_shadows=True;scene.display.shading.show_cavity=True;scene.display.shading.cavity_type='BOTH';scene.display.shading.background_type='WORLD'
scene.world.color=(.055,.055,.055)
scene.render.resolution_x=640;scene.render.resolution_y=640;scene.render.resolution_percentage=100
scene.render.image_settings.file_format='PNG';scene.render.film_transparent=True
bpy.ops.object.camera_add(location=(52,-65,68));cam=bpy.context.object;cam.rotation_euler=(Vector((0,0,2))-cam.location).to_track_quat('-Z','Y').to_euler();cam.data.type='ORTHO';cam.data.ortho_scale=77;scene.camera=cam
for id,_,_ in specs:
    for a,obs in groups.items():
        for ob in obs: ob.hide_render=not(a==id and ob['tier']=='R0')
    scene.render.filepath=os.path.join(OUT,id+'_R0.png');bpy.ops.render.render(write_still=True)
    scene.render.resolution_x=160;scene.render.resolution_y=160
    scene.render.filepath=os.path.join(OUT,id+'_icon.png');bpy.ops.render.render(write_still=True)
    scene.render.resolution_x=640;scene.render.resolution_y=640
for obs in groups.values():
    for ob in obs:ob.hide_render=False;ob.hide_set(ob['tier']!='R0')
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT,'Priority_Terrain_001.blend'),compress=True)
bpy.ops.object.select_all(action='DESELECT')
for obs in groups.values():
    for ob in obs:
        if ob['tier']!='MASTER':ob.hide_set(False);ob.select_set(True)
bpy.ops.export_scene.gltf(filepath=os.path.join(OUT,'Priority_Terrain_001.glb'),export_format='GLB',use_selection=True,export_extras=True,export_vertex_color='ACTIVE')
json.dump({'asset_count':len(metadata),'blender':bpy.app.version_string,'assets':metadata},open(os.path.join(OUT,'priority_terrain_001_manifest.json'),'w'),indent=2)
