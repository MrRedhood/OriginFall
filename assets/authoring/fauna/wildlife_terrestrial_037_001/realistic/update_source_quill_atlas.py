"""Replace exact four shared texture images in a copy of the verified HQ-refined Blender source."""
import bpy,sys,json,hashlib
from pathlib import Path
d=Path(sys.argv[sys.argv.index('--')+1]);source=Path(sys.argv[sys.argv.index('--')+2]);out=d/'Wildlife_Terrestrial_037_001_QUILL_REFINED.blend'
bpy.ops.wm.open_mainfile(filepath=str(source))
before={o.name:(len(o.data.vertices),len(o.data.polygons),len(o.data.uv_layers)) for o in bpy.data.objects if o.type=='MESH'}
rig_before={o.name:([b.name for b in o.data.bones],[t.name for t in o.animation_data.nla_tracks]) for o in bpy.data.objects if o.type=='ARMATURE'}
textures=[]
for tier in ('mobile','HQ'):
 prefix='Terrestrial adult natural skin — '+('mobile atlas' if tier=='mobile' else 'optional HQ atlas')
 for kind in ('albedo','normal'):
  name=prefix+'_'+kind
  old=bpy.data.images.get(name);assert old is not None,(name,[i.name for i in bpy.data.images])
  old.name=name+'_REPLACED'
  f=d/f'{tier}_{kind}.png';im=bpy.data.images.load(str(f),check_existing=False);im.name=name;im.colorspace_settings.name=old.colorspace_settings.name
  assert tuple(im.size)==tuple(old.size)
  im.pack()
  assert im.packed_file is not None
  node_count=0
  for m in bpy.data.materials:
   if not m.use_nodes or m.node_tree is None:continue
   for node in m.node_tree.nodes:
    if node.type=='TEX_IMAGE' and node.image==old:
     node.image=im;node_count+=1
  assert node_count>=1 and old.users==0,(name,node_count,old.users)
  bpy.data.images.remove(old)
  textures.append({'name':name,'packed_sha256':hashlib.sha256(bytes(im.packed_file.data)).hexdigest(),'input_sha256':hashlib.sha256(f.read_bytes()).hexdigest(),'dimensions':list(im.size),'node_references':node_count})
  assert textures[-1]['packed_sha256']==textures[-1]['input_sha256'],'packed PNG mismatch'
assert before=={o.name:(len(o.data.vertices),len(o.data.polygons),len(o.data.uv_layers)) for o in bpy.data.objects if o.type=='MESH'}
assert rig_before=={o.name:([b.name for b in o.data.bones],[t.name for t in o.animation_data.nla_tracks]) for o in bpy.data.objects if o.type=='ARMATURE'}
bpy.ops.wm.save_as_mainfile(filepath=str(out),compress=True)
bpy.ops.wm.open_mainfile(filepath=str(out))
assert before=={o.name:(len(o.data.vertices),len(o.data.polygons),len(o.data.uv_layers)) for o in bpy.data.objects if o.type=='MESH'}
assert rig_before=={o.name:([b.name for b in o.data.bones],[t.name for t in o.animation_data.nla_tracks]) for o in bpy.data.objects if o.type=='ARMATURE'}
for t in textures:
 im=bpy.data.images[t['name']];assert im.packed_file is not None and hashlib.sha256(bytes(im.packed_file.data)).hexdigest()==t['input_sha256']
(d/'source_exactness.json').write_text(json.dumps({'meshes':len(before),'rigs':len(rig_before),'same_mesh_counts_and_rig_clip_names':True,'reopened':True,'textures':textures},indent=2))
print('QUILL_SOURCE_REOPENED',len(before),len(rig_before),len(textures))
