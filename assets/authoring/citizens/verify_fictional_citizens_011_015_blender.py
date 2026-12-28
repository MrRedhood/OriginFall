"""Open each editable source; verify genuine weighted mesh and evaluated poses."""
import bpy,sys,math,json
from pathlib import Path
root=Path(sys.argv[sys.argv.index('--')+1]);manifest=json.loads((root/'docs/assets/citizen_fictional_011_015_manifest.json').read_text())
checks=0;max_joint_stretch=0.;moved=0
def ck(c,msg):
 global checks
 assert c,msg
 checks+=1
for sp in manifest['species_ids']:
 rows=[r for r in manifest['models'] if r['species_id']==sp]
 bpy.ops.wm.open_mainfile(filepath=str(root/rows[0]['source_path']))
 for row in rows:
  rig=bpy.data.objects[row['id']];mesh=bpy.data.objects[row['r0_mesh']];proxy=bpy.data.objects[row['r1_node']]
  ck(rig.type=='ARMATURE' and mesh.type=='MESH','source armature and mesh')
  ck(len(rig.data.bones)==18,'source bones')
  ck(any(m.type=='ARMATURE' and m.object==rig for m in mesh.modifiers),'armature modifier')
  ck(proxy.hide_render and proxy.type=='MESH','static proxy source')
  ck(len(mesh.data.uv_layers)==1,'source UV atlas')
  ck(sum(len(v.groups)>1 for v in mesh.data.vertices)==row['blend_weight_vertices'],'source weight count')
  ck(all(abs(sum(g.weight for g in v.groups)-1.)<.007 for v in mesh.data.vertices),'source normalized weights')
  mats=mesh.data.materials;ck(len(mats)==1,'bounded one material')
  images=[n.image for n in mats[0].node_tree.nodes if n.type=='TEX_IMAGE']
  ck(len(images)==2 and all(i.packed_file and tuple(i.size)==(256,256) for i in images),'packed original materials')
  normal=next(i for i in images if 'Normal' in i.name);sample=list(normal.pixels[:16384]);ck(min(sample[2::4])>.8 and max(sample[0::4])-min(sample[0::4])>.01,'real varying normal pixels after source reopen')
  sc=bpy.context.scene;sc.frame_set(1);dg=bpy.context.evaluated_depsgraph_get();ev=mesh.evaluated_get(dg);me=ev.to_mesh();a=[v.co.copy() for v in me.vertices];ev.to_mesh_clear()
  sc.frame_set(7);dg=bpy.context.evaluated_depsgraph_get();ev=mesh.evaluated_get(dg);me=ev.to_mesh();b=[v.co.copy() for v in me.vertices];ev.to_mesh_clear()
  ck(len(a)==len(b)==len(mesh.data.vertices),'deformed topology stable')
  ck(all(math.isfinite(q) for v in b for q in v),'finite deformed vertex positions')
  changed=sum((u-v).length>.0005 for u,v in zip(a,b));ck(changed>100,'actual mesh deforms');moved+=changed
  # Continuous edges joining mixed-weight vertices across elbows/knees stay bounded in sampled walk.
  stretch=[]
  for edge in mesh.data.edges:
   i,j=edge.vertices
   if len(mesh.data.vertices[i].groups)<2 and len(mesh.data.vertices[j].groups)<2:continue
   d0=(a[i]-a[j]).length;d1=(b[i]-b[j]).length
   if d0>.002:stretch.append(d1/d0)
  ck(len(stretch)>100,'actual joint topology paths')
  ck(max(stretch)<2.6 and min(stretch)>.15,'bounded joint stretch at sample');max_joint_stretch=max(max_joint_stretch,max(stretch))
 print('BLENDER_SOURCE_QA_SPECIES',sp,len(rows),flush=True)
print('BLENDER_SOURCE_QA_PASS',checks,'checks; changed vertices',moved,'max joint stretch',round(max_joint_stretch,4),flush=True)
