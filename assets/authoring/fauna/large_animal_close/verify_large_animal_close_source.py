"""Verify reopened authored Blender source, packed texture bytes and native rig."""
import bpy,pathlib,json,hashlib,math
root=pathlib.Path(__file__).resolve().parents[4];m=json.loads((root/'docs/assets/large_animal_close_manifest.json').read_text());checks=0
def ck(v,k):
 global checks
 assert v,k;checks+=1
for r in m['records']:
 bpy.ops.wm.open_mainfile(filepath=str(root/r['source']))
 ob=bpy.data.objects[r['mesh']];ob.data.calc_loop_triangles()
 ck(len(ob.data.loop_triangles)==r['triangles'],r['id']+' geometry')
 ck(ob.data.uv_layers.active is not None and len(ob.data.materials)==1,r['id']+' UV/material')
 rig=next(x for x in bpy.context.scene.objects if x.type=='ARMATURE')
 ck([x.name for x in rig.data.bones]==r['bones'],r['id']+' original rig')
 ck(any(x.type=='ARMATURE' and x.object==rig for x in ob.modifiers),r['id']+' skin binding')
 ck(all(v.groups and all(math.isfinite(w.weight) and w.weight>=0 for w in v.groups) for v in ob.data.vertices),r['id']+' finite groups')
 mat=ob.data.materials[0];nodes=mat.node_tree.nodes
 ck(mat.use_nodes and nodes.get('Principled BSDF') is not None,r['id']+' PBR')
 ck(nodes['Principled BSDF'].inputs['Metallic'].default_value==0,r['id']+' nonmetal')
 ck(nodes['Principled BSDF'].inputs['Base Color'].is_linked and nodes['Principled BSDF'].inputs['Normal'].is_linked and nodes['Principled BSDF'].inputs['Roughness'].is_linked,r['id']+' actual maps connected')
 bykind={'albedo':'Anatomical pigment','normal':'Anatomical skin and coat tangent detail','roughness':'Regional roughness (G)'}
 for t in r['texture_maps']:
  image=nodes[bykind[t['kind']]].image
  ck(image is not None and image.packed_file is not None,r['id']+' packed texture')
  ck(hashlib.sha256(image.packed_file.data).hexdigest()==t['sha256'],r['id']+' packed map SHA')
  ck(tuple(image.size)==(t['width'],t['height']),r['id']+' dimensions')
  ck(image.colorspace_settings.name==('sRGB' if t['kind']=='albedo' else 'Non-Color'),r['id']+' correct color space')
 # The source preserves all imported native actions for future editing.
 acts={a.name for a in bpy.data.actions}
 ck(len(acts)>=15,r['id']+' native source action data')
 for clip in r['native_clips']:
  ck(any(a==clip or a.startswith(clip+'_') or a.startswith(clip+'.') or a.startswith(clip+' ') for a in acts),r['id']+' source clip '+clip)
 print('LARGE_ANIMAL_CLOSE_SOURCE_OK',r['id'],len(acts),'actions; 3 packed textures',flush=True)
print('LARGE_ANIMAL_CLOSE_SOURCE_PASS',checks,'checks')
