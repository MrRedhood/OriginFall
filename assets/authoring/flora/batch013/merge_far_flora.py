"""Replace only far visual representation with three actual baked-view impostor planes.
Original geometric far mesh is retained in editable source as a non-exported reference.
No gameplay or camera-dependent runtime logic.
"""
import bpy,sys,json,struct
from pathlib import Path
p=Path(sys.argv[sys.argv.index('--')+1]).resolve();out=Path(sys.argv[sys.argv.index('--')+2]).resolve();out.mkdir(parents=True,exist_ok=True)
meta=json.loads((p/'far_atlas_metadata.json').read_text());mat=bpy.data.materials.new('OriginFall Flora Far Cutout');mat.use_nodes=True;mat.use_backface_culling=False;mat.surface_render_method='DITHERED';mat.alpha_threshold=.42
im=bpy.data.images.load(str(p/'flora_far_atlas.png'));im.pack();nt=mat.node_tree;bs=nt.nodes.get('Principled BSDF');bs.inputs['Roughness'].default_value=.9;t=nt.nodes.new('ShaderNodeTexImage');t.image=im;nt.links.new(t.outputs['Color'],bs.inputs['Base Color']);nt.links.new(t.outputs['Alpha'],bs.inputs['Alpha'])
raw=json.loads((p.parent/'manifest.json').read_text());records={r['id']:r for r in raw['records']}
for r in meta:
 aid=r['id'];old=bpy.data.objects[aid+'_R2'];old.name=aid+'_R2_GEOMETRIC_REFERENCE';old.data.name=old.name;old.hide_render=True;old.hide_set(True);col=old.users_collection[0]
 verts=[];faces=[];uvs=[];cx,cy,cz=r['center'];span=r['span'];h=r['height']
 for q in r['views']:
  j=q['view'];x0,y0,x1,y1=q['source_bounds_px'];x,y,w,l=q['atlas_rect_px']
  res=q.get('capture_size',128);left=(x0/res-.5)*span;right=(x1/res-.5)*span;bottom=(.5-y1/res)*span;top=(.5-y0/res)*span
  # Three orthogonal opaque-cutout textured planes; the horizontal canopy gives
  # foliage coverage from raised strategic cameras. Crop each to actual silhouette.
  if j==0:ps=[(cx+left,cy,cz+bottom),(cx+right,cy,cz+bottom),(cx+right,cy,cz+top),(cx+left,cy,cz+top)]
  elif j==1:ps=[(cx,cy+left,cz+bottom),(cx,cy+right,cz+bottom),(cx,cy+right,cz+top),(cx,cy+left,cz+top)]
  else:
   z=r['bounds_min'][2]+h*(.88 if aid in ('PLT-000123','PLT-000124') else .80 if aid=='PLT-000128' else .73 if aid in ('PLT-000122','PLT-000125','PLT-000126','PLT-000127','PLT-000129','PLT-000130') else .42)
   ps=[(cx+left,cy+bottom,z),(cx+right,cy+bottom,z),(cx+right,cy+top,z),(cx+left,cy+top,z)]
  k=len(verts);verts+=ps;faces.append((k,k+1,k+2,k+3));uvs.append([(x/1024,1-(y+l)/512),((x+w)/1024,1-(y+l)/512),((x+w)/1024,1-y/512),(x/1024,1-y/512)])
 name=aid+'_R2';mesh=bpy.data.meshes.new(name);mesh.from_pydata(verts,[],faces);mesh.update();mesh.materials.append(mat);uv=mesh.uv_layers.new(name='AtlasUV')
 for f,a in zip(mesh.polygons,uvs):
  for k,xy in zip(f.loop_indices,a):uv.data[k].uv=xy
 o=bpy.data.objects.new(name,mesh);col.objects.link(o);o['asset_id']=aid;o['tier']='R2';o['visual_mode']='Three baked views from actual R0; use only at tiny projected size';o.hide_render=True;o.hide_set(True)
 mesh.calc_loop_triangles();rec=records[aid];rec['lods']['R2_geometric_reference']=rec['lods']['R2'];rec['lods']['R2']={'triangles':len(mesh.loop_triangles),'vertices':len(mesh.vertices),'mode':'Three masked orthogonal baked-view planes','source_view_metadata':r}
# Save with original editable masters, near tiers and single extra geometric reference per plant.
bpy.context.scene.cycles.transparent_max_bounces=128
bpy.ops.wm.save_as_mainfile(filepath=str(out/'Mediterranean_Tropical_Flora_013.blend'),compress=True)
for o in bpy.context.selected_objects:o.select_set(False)
objs=[]
for r in raw['records']:
 for label in ['R0','R1','R2','seedling','harvested','dead']:
  o=bpy.data.objects[r['id']+'_'+label];o.hide_set(False);o.hide_render=False;o.location=(0,0,0);o.select_set(True);objs.append(o)
bpy.context.view_layer.objects.active=objs[0]
g=out/'Mediterranean_Tropical_Flora_013.glb';bpy.ops.export_scene.gltf(filepath=str(g),export_format='GLB',use_selection=True,export_apply=False,export_texcoords=True,export_normals=True,export_materials='EXPORT',export_yup=True,export_cameras=False)
b=g.read_bytes();ln=struct.unpack('<I',b[12:16])[0];j=json.loads(b[20:20+ln]);rest=b[20+ln:]
for m in j['materials']:
 if 'Cutout' in m['name']:m['alphaMode']='MASK';m['alphaCutoff']=.42;m['doubleSided']=True
 if 'Far Cutout' in m['name']:m.setdefault('extensions',{})['KHR_materials_unlit']={};m['pbrMetallicRoughness']['metallicFactor']=0.0
if 'KHR_materials_unlit' not in j.setdefault('extensionsUsed',[]):j['extensionsUsed'].append('KHR_materials_unlit')
s=json.dumps(j,separators=(',',':')).encode();s+=b' '*((-len(s))%4);g.write_bytes(struct.pack('<4sII',b'glTF',2,20+len(s)+len(rest))+struct.pack('<I4s',len(s),b'JSON')+s+rest)
(out/'manifest.json').write_text(json.dumps(raw,indent=2)+'\n');print('FAR_MERGE_OK')
