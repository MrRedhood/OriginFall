import bpy,os,sys,json,hashlib
from mathutils import Vector
src,out=sys.argv[sys.argv.index('--')+1:];src=os.path.abspath(src);out=os.path.abspath(out)
configs=[
('TIN',['tin_ingot'],(.58,.65,.69),.45),
('BRONZE',['bronze_ingot','cast_bronze'],(.48,.28,.14),.46),
('PIG_IRON',['pig_iron'],(.14,.16,.17),.68),
('CARBON_STEEL',['carbon_steel'],(.31,.34,.35),.48),
('CAST_IRON',['cast_iron'],(.20,.21,.22),.72),
('STAINLESS_STEEL',['stainless_steel'],(.63,.65,.67),.28),
('TOOL_STEEL',['tool_steel'],(.35,.38,.41),.43),
('ALUMINUM',['aluminum_ingot'],(.68,.73,.75),.38),
('ZINC',['zinc_ingot'],(.50,.58,.63),.52),
('LEAD',['lead_ingot'],(.25,.29,.34),.61),
('NICKEL',['nickel_ingot'],(.57,.58,.53),.40),
('BRASS',['brass_ingot'],(.70,.51,.20),.42)]
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
tiers=('MASTER','R0','R1','R2');names=['PRS-000182_'+t for t in tiers]
with bpy.data.libraries.load(src,link=False) as (s,d):
 assert all(n in s.objects for n in names);d.objects=names
originals=d.objects;groups={};manifest=[]
def digest(m):
 m.calc_loop_triangles()
 return hashlib.sha256(repr(([tuple(v.co) for v in m.vertices],[tuple(t.vertices) for t in m.loop_triangles])).encode()).hexdigest()
for key,ids,palette,roughness in configs:
 mat=bpy.data.materials.new('OriginFall stock material '+key);mat.use_nodes=True;mat.diffuse_color=(*palette,1)
 p=mat.node_tree.nodes.get('Principled BSDF');p.inputs['Roughness'].default_value=roughness;p.inputs['Metallic'].default_value=.9
 obs=[];hs={};counts={}
 for tier,old in zip(tiers,originals):
  o=old.copy();o.data=old.data.copy();m=o.data;bpy.context.collection.objects.link(o);o.hide_set(False);o.hide_render=False
  hs[tier]=digest(m);counts[tier]=len(m.loop_triangles);attr=m.color_attributes.active_color;assert attr
  rows=[tuple(c.color) for c in attr.data];lum=[.2126*c[0]+.7152*c[1]+.0722*c[2] for c in rows];avg=sum(lum)/len(lum)
  for c,l in zip(attr.data,lum):
   factor=1+.36*(l/avg-1);c.color=tuple(max(0,min(1,x*factor)) for x in palette)+(1,)
  m.materials.clear();m.materials.append(mat)
  for poly in m.polygons:poly.material_index=0
  assert digest(m)==hs[tier]
  o.name='PRS-000182_'+key+'_'+tier;m.name=o.name+'_mesh';o['canonical_primary_id']='PRS-000182';o['material_variant']=key;o['resource_ids']=','.join(ids);o['additional_primary_count']=0;o['tier']=tier;o['visual_note']='Representative alloy stock color only, not material identification or engineering data.'
  obs.append(o)
 n=mat.node_tree.nodes.new('ShaderNodeVertexColor');n.layer_name=obs[1].data.color_attributes.active_color.name;mat.node_tree.links.new(n.outputs['Color'],p.inputs['Base Color'])
 groups[key]=obs;manifest.append({'key':key,'resource_ids':ids,'palette_linear':palette,'metallic':.9,'roughness':roughness,'triangle_counts':counts,'unchanged_blender_geometry_sha256':hs})
for old in originals:bpy.data.objects.remove(old,do_unlink=True)
scene=bpy.context.scene;scene.render.engine='CYCLES';scene.cycles.device='CPU';scene.cycles.samples=24;scene.cycles.use_denoising=False
scene.render.resolution_x=384;scene.render.resolution_y=384;scene.render.resolution_percentage=100;scene.render.film_transparent=True;scene.render.image_settings.file_format='PNG'
scene.world.use_nodes=True;scene.world.node_tree.nodes.get('Background').inputs[0].default_value=(.5,.52,.55,1);scene.world.node_tree.nodes.get('Background').inputs[1].default_value=.5
scene.view_settings.view_transform='AgX'
bpy.ops.object.camera_add();cam=bpy.context.object;cam.data.type='ORTHO';scene.camera=cam
lights=[]
for energy,size in [(210,2.0),(125,1.4),(225,1.0)]:
 bpy.ops.object.light_add(type='AREA');ob=bpy.context.object;ob.data.energy=energy;ob.data.shape='DISK';ob.data.size=size;lights.append(ob)
for c in manifest:
 key=c['key']
 for i,obs in groups.items():
  for ob in obs:ob.hide_render=(i!=key or ob['tier']!='R0')
 ob=groups[key][1];pts=[ob.matrix_world@v.co for v in ob.data.vertices];lo=Vector([min(v[k] for v in pts) for k in range(3)]);hi=Vector([max(v[k] for v in pts) for k in range(3)]);focus=(hi+lo)/2;ext=max(hi-lo)
 cam.location=focus+Vector((.55,.92,.52))*ext*2.6;cam.rotation_euler=(focus-cam.location).to_track_quat('-Z','Y').to_euler();cam.data.ortho_scale=ext*1.45
 for light,delta,power,size in zip(lights,[(.9,1.0,1.7),(-1.3,.5,.7),(.3,-1.1,1.3)],[125,48,90],[1.15,1.4,.9]):
  light.location=focus+Vector(delta)*ext;light.rotation_euler=(focus-light.location).to_track_quat('-Z','Y').to_euler();light.data.energy=power*ext**2;light.data.size=size*ext
 scene.render.filepath=os.path.join(out,key+'_proof.png');bpy.ops.render.render(write_still=True)
for obs in groups.values():
 for ob in obs:ob.hide_render=False;ob.hide_set(ob['tier']!='R0')
blend=os.path.join(out,'Refined_Metal_Stock_Material_Variants.blend');bpy.ops.wm.save_as_mainfile(filepath=blend,compress=True)
bpy.ops.object.select_all(action='DESELECT')
for obs in groups.values():
 for ob in obs:
  if ob['tier']!='MASTER':ob.hide_set(False);ob.select_set(True)
glb=os.path.join(out,'Refined_Metal_Stock_Material_Variants.glb')
bpy.ops.export_scene.gltf(filepath=glb,export_format='GLB',use_selection=True,export_extras=True,export_vertex_color='ACTIVE')
sha=lambda path:hashlib.sha256(open(path,'rb').read()).hexdigest()
json.dump({'asset_count':0,'noncounted_material_variant_count':len(manifest),'canonical_primary_id':'PRS-000182','source_sha256':sha(src),'variants':manifest,'blender':bpy.app.version_string,'blend_sha256':sha(blend),'glb_sha256':sha(glb),'limitations':'Illustrative material appearance of cast ingot stock. Colors/roughness not measured properties; no actual resource recipes, crafting or physical phone FPS tested.'},open(os.path.join(out,'manifest.json'),'w'),indent=2)
