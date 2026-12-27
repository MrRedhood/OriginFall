"""Save separate Android-editable Blender source from exact completed juvenile full source.
Preserves R0/R1 mesh topology, vertices, UVs, materials/packed image bytes, weights,
rest bones, all keyframes and NLA bindings. Full masters remain untouched.
"""
from pathlib import Path
import bpy,json,hashlib,struct
ROOT=Path(__file__).resolve().parent
S=ROOT/'sources'; O=ROOT/'compressed_sources'/'mobile'; O.mkdir(parents=True,exist_ok=True)
CAT=[('PAN-000026','CattleCalf'),('PAN-000027','BuffaloCalf'),('PAN-000051','Lamb'),('PAN-000052','GoatKid'),('PAN-000053','Piglet'),('PAN-000023','Foal'),('PAN-000024','DonkeyFoal'),('PAN-000049','Puppy'),('PAN-000050','Kitten')]
def sha(path):return hashlib.sha256(path.read_bytes()).hexdigest()
def hash_record(rows):
 return hashlib.sha256(json.dumps(rows,sort_keys=True,separators=(',',':')).encode()).hexdigest()
def packed_image(im):
 assert im.packed_file is not None,im.name
 return {'name':im.name,'size':list(im.size),'colorspace':im.colorspace_settings.name,'sha256':hashlib.sha256(bytes(im.packed_file.data)).hexdigest()}
def signature(aid):
 rig=bpy.data.objects[aid+'_RIG']
 assert rig.type=='ARMATURE'
 rows={}
 for tier in ('R0','R1'):
  ob=bpy.data.objects[aid+'_'+tier];assert ob.parent==rig and any(m.type=='ARMATURE' and m.object==rig for m in ob.modifiers)
  mesh=ob.data;v=[(tuple(x.co),[(g.group,g.weight) for g in x.groups]) for x in mesh.vertices]
  edges=[tuple(e.vertices) for e in mesh.edges];polys=[(tuple(p.vertices),p.material_index,p.use_smooth) for p in mesh.polygons]
  uv=[(u.name,[tuple(x.uv) for x in u.data]) for u in mesh.uv_layers]
  images=[];material_names=[]
  for mat in mesh.materials:
   assert mat and mat.use_nodes
   material_names.append(mat.name)
   for node in mat.node_tree.nodes:
    if node.type=='TEX_IMAGE' and node.image:
     images.append(packed_image(node.image))
  assert len(images)>=2
  rows[tier]={'mesh_sha256':hash_record([v,edges,polys,uv,[g.name for g in ob.vertex_groups],material_names]),
   'vertices':len(v),'polygons':len(polys),'packed_images':sorted(images,key=lambda x:x['name'])}
 bones=[(b.name,b.parent.name if b.parent else None,b.use_deform,[tuple(row) for row in b.matrix_local],tuple(b.head_local),tuple(b.tail_local)) for b in rig.data.bones]
 rows['rig_sha256']=hash_record(bones);rows['bone_count']=len(bones)
 actions={}
 for a in bpy.data.actions:
  curves=[]
  for fc in a.fcurves:
   curves.append([fc.data_path,fc.array_index,fc.group.name if fc.group else None,fc.extrapolation,
                 [(tuple(k.co),tuple(k.handle_left),tuple(k.handle_right),k.handle_left_type,k.handle_right_type,k.interpolation) for k in fc.keyframe_points]])
  actions[a.name]=hash_record(curves)
 assert len(actions)==15
 rows['actions']=actions
 rows['nla']=[(t.name,t.mute,[(s.name,s.action.name,float(s.frame_start),float(s.frame_end),float(s.action_frame_start),float(s.action_frame_end)) for s in t.strips]) for t in rig.animation_data.nla_tracks]
 assert len(rows['nla'])==15
 return rows
manifest=[]
for adult,stem in CAT:
 aid='JUV-'+adult; source=S/(stem+'_RIGGED.blend');target=O/(stem+'_MOBILE_EDITABLE.blend')
 bpy.ops.wm.open_mainfile(filepath=str(source));before=signature(aid)
 rig=bpy.data.objects[aid+'_RIG'];rig['source_scope']='Android editable R0/R1; full four-tier master retained independently'
 for tier in ('MASTER','HQ'):
  ob=bpy.data.objects[aid+'_'+tier];bpy.data.objects.remove(ob,do_unlink=True)
 for tier in ('R0','R1'):
  ob=bpy.data.objects[aid+'_'+tier];ob.hide_set(tier!='R0');ob.hide_render=(tier!='R0')
 bpy.ops.outliner.orphans_purge(do_local_ids=True,do_linked_ids=False,do_recursive=True)
 # Ensure no dropped action, skin, mobile texture, UV or geometry.
 after_cleanup=signature(aid);assert after_cleanup==before,(aid,'cleanup altered editable content')
 scene=bpy.context.scene;scene['source_scope']='Android editable R0/R1; optional HQ/MASTER intentionally not embedded'
 scene['full_master_sha256']=sha(source)
 bpy.ops.wm.save_as_mainfile(filepath=str(target),compress=True)
 bpy.ops.wm.open_mainfile(filepath=str(target));after_reopen=signature(aid)
 assert after_reopen==before,(aid,'compressed save/reopen altered editable content')
 objects={ob.name for ob in bpy.context.scene.objects if ob.type=='MESH'}
 assert objects=={aid+'_R0',aid+'_R1'}
 assert len([im for im in bpy.data.images if im.packed_file])==4
 row={'id':aid,'adult_id':adult,'full_master_file':source.name,'full_master_sha256':sha(source),'full_master_bytes':source.stat().st_size,
      'mobile_editable_file':target.name,'mobile_editable_sha256':sha(target),'mobile_editable_bytes':target.stat().st_size,
      'scope':'Android-editable source: exact R0/R1 and shared rest rig, packed mobile textures, 15 actions. Optional HQ/MASTER geometry/textures deliberately omitted; separate full master is unchanged. Blender compressed save is not intended byte-identical to full master.',
      'blender_compressed_save':True,'reopen_content_signature':hash_record(after_reopen),'retained_components':after_reopen}
 (O/(stem+'_mobile_source_qa.json')).write_text(json.dumps(row,indent=2)+'\n');manifest.append(row)
 print('COMPACT_MOBILE_REOPEN_PASS',aid,source.stat().st_size,target.stat().st_size,flush=True)
(O/'compact_mobile_manifest.json').write_text(json.dumps(manifest,indent=2)+'\n')
print('ALL_COMPACT_MOBILE_PASS',len(manifest),sum(x['full_master_bytes'] for x in manifest),sum(x['mobile_editable_bytes'] for x in manifest),flush=True)

