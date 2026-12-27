"""Reopen every actual saved juvenile source in Blender; no synthetic fixture."""
import bpy,json,sys,hashlib
from pathlib import Path
ROOT=Path(__file__).resolve().parent
CAT={
'cattle':('PAN-000026','CattleCalf'),'waterbuffalo':('PAN-000027','BuffaloCalf'),'sheep':('PAN-000051','Lamb'),
'domesticgoat':('PAN-000052','GoatKid'),'pig':('PAN-000053','Piglet'),'horse':('PAN-000023','Foal'),
'donkey':('PAN-000024','DonkeyFoal'),'dog':('PAN-000049','Puppy'),'cat':('PAN-000050','Kitten')}
for key,(adult,stem) in CAT.items():
 aid='JUV-'+adult; file=ROOT/'sources'/(stem+'_RIGGED.blend');g=json.loads((ROOT/'reports'/key/'geometry_qa.json').read_text())
 bpy.ops.wm.open_mainfile(filepath=str(file));rig=bpy.data.objects[aid+'_RIG']
 assert rig.type=='ARMATURE' and set(b.name for b in rig.data.bones)==set(g['bone_names'])
 assert {b.name:b.parent.name if b.parent else None for b in rig.data.bones}==g['bone_parents']
 assert set(a.name for a in bpy.data.actions)==set(g['clips'])
 assert set(t.name for t in rig.animation_data.nla_tracks)==set(g['clips'])
 tiers={}
 for tier in ['MASTER','HQ','R0','R1']:
  o=bpy.data.objects[aid+'_'+tier];assert o.type=='MESH' and o.parent==rig
  assert any(m.type=='ARMATURE' and m.object==rig for m in o.modifiers)
  assert len(o.data.uv_layers)>0
  if tier in ['R0','R1']:
   for v in o.data.vertices:
    assert abs(sum(g.weight for g in v.groups)-1)<.004,(key,tier,v.index)
  tiers[tier]={'vertices':len(o.data.vertices),'polygons':len(o.data.polygons)}
 images=[i for i in bpy.data.images if i.size[0]>0 and i.size[1]>0]
 assert len(images)>=7 and all(i.packed_file for i in images)
 result={'id':aid,'file':file.name,'sha256':hashlib.sha256(file.read_bytes()).hexdigest(),'tiers':tiers,'bones':len(rig.data.bones),'clips':sorted(g['clips']),
 'packed_images':len(images),'status':'BLENDER_SOURCE_REOPEN_PASS'}
 (ROOT/'reports'/key/'source_reopen.json').write_text(json.dumps(result,indent=2))
 print('JUVENILE_SOURCE_REOPEN_PASS',aid,len(rig.data.bones),len(g['clips']),flush=True)

