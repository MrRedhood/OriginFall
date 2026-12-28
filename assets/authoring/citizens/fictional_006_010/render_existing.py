"""Reopen original packed .blend, verify source ownership and render true PBR close comparisons."""
import bpy,sys,json
from pathlib import Path
p=Path(__file__).parent
sys.path.insert(0,str(p))
import build
selected=[int(x) for x in sys.argv[sys.argv.index('--')+1:]] if '--' in sys.argv else range(6,11)
checks=0
for sid in selected:
 bpy.ops.wm.open_mainfile(filepath=str(p/'sources'/f'SPC-{sid:06d}.blend'))
 r0=[]
 for stage in ('adult','child'):
  for sex in ('male','female'):
   for v in (1,2):
    id=f'CIT-SPC-{sid:06d}-{stage}-{sex}-{v:02d}'
    for tier in (0,1):
     n=id if tier==0 else id+'_R1'
     rig=bpy.data.objects[n];obj=bpy.data.objects[n+'_Body']
     assert rig.location.length<1e-6 and obj.parent==rig;checks+=1
     assert len(rig.data.bones)==18 and len(obj.vertex_groups)==18;checks+=1
     obj.data.calc_loop_triangles();assert len(obj.data.loop_triangles)<=(10000 if tier==0 else 1000);checks+=1
     assert obj.data.color_attributes.get('SurfaceVariation') is not None;checks+=1
     assert all(im.packed_file for im in bpy.data.images if im.name.startswith('OriginFall_'));checks+=1
     if tier==0:rig.animation_data.nla_tracks[-1].mute=True;r0.append((rig,obj))
 build.render_gallery(r0,sid,True)
print('Reopened source mesh/rig/packed texture checks:',checks,'failures: 0')
