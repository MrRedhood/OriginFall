"""Remove protruding goggle-like face elements. Echoowl's facial ruff lies on
its actual cranial surface; natural small forward-facing eye and beak geometry.
Preserve all previous canonical and new joint/clip bindings."""
import bpy,sys,math,json
import numpy as np
from pathlib import Path
from mathutils import Vector,Quaternion
from math import sin,cos,pi,sqrt
root=Path(sys.argv[sys.argv.index('--')+1]);scene=bpy.context.scene
mat=bpy.data.materials.get('Natural fictional wetland mobile atlas');hqmat=bpy.data.materials.get('Natural fictional wetland close atlas');assert mat and hqmat
s=(root/'rebuild_wetland.py').read_text();exec(s[s.index('def mix('):s.index('scene=bpy.context.scene;scene.render')]);a=s[s.index('def decimate('):s.index('for id,name,kind,S,base,accent in specs:\n groups[id]={}')];exec(a)
base=(.32,.26,.20);accent=(.63,.56,.43);aid='PAN-000048';S=.49
def owl_real(B,base,accent):
 # integrated visual head/neck and rounded torso, no detached toy face discs.
 B.ell((0,0,.43),(.24,.232,.315),base,'body',detail=1,palette=lambda p:mix(base,accent,.14+.24*max(0,sin(p[2]*53+4*p[1])*cos(p[0]*35))))
 B.ell((.015,0,.747),(.176,.203,.175),base,'head',detail=1)
 for sg,side in ((-1,'L'),(1,'R')):
  cy=sg*.088;cz=.756
  def surf(y,z,off=.001):
   return (.015+.176*sqrt(max(.02,1-(y/.203)**2-((z-.747)/.175)**2))+off,y,z)
  n=[8,12,20,40][B.lev];P=[surf(cy,cz,.002)];faces=[]
  for j in range(n):
   a=2*pi*j/n;P.append(surf(cy+.087*cos(a),cz+.093*sin(a),.0018))
  for j in range(n):faces.append((0,j+1,(j+1)%n+1))
  def facepal(p):
   rr=sqrt(((p[1]-cy)/.087)**2+((p[2]-cz)/.093)**2);a=math.atan2(p[2]-cz,p[1]-cy)
   return mix(accent,base,.23+.34*rr+.09*sin(a*19))
  B.add(P,faces,accent,'head',facepal)
  ex,ey,ez=surf(cy,cz+.009,.003)
  B.ell((ex,ey,ez),(.009,.029,.031),(.20,.11,.035),'head',detail=-3)
  B.ell((ex+.006,ey,ez),(.005,.018,.020),(.018,.014,.008),'head',detail=-5)
  B.ell((-.045,sg*.202,.475),(.174,.066,.26),base,'wing_'+side',detail=-2,palette=lambda p:mix(base,accent,.10+.32*max(0,sin(p[2]*61+p[0]*22))))
  if B.lev>=2:
   for j in range(5 if B.lev==2 else 13):
    t=j/(4 if B.lev==2 else 12);z=.38+t*.18
    root=(-.015,sg*.263,z+.04);end=(-.20-0.026*t,sg*.237,z-.06)
    B.membrane([root,(-.09,sg*.267,z+.024),end,(-.14,sg*.269,z-.025)],mix(base,accent,.28+.11*sin(j*2)),'wing_'+side)
  B.sweep([(.05,sg*.105,.18),(.095,sg*.114,.06)],[.026,.019],(.47,.35,.21),'wing_'+side',sides=5)
  if B.lev>=1:
   for k in (-1,0,1):B.sweep([(.095,sg*.114,.06),(.16,sg*.114+k*.028,.016)],[.01,.002],(.28,.22,.16),'wing_'+side',sides=4)
  if B.lev>=2:B.sweep([(-.01,sg*.16,.875),(-.05,sg*.20,.957)],[.023,.003],base,'head',sides=5)
 B.sweep([(.172,0,.700),(.223,0,.681),(.226,0,.640)],[.027,.020,.003],(.44,.31,.16),'head',sides=6)
 B.membrane([(-.15,-.10,.30),(-.35,-.14,.18),(-.38,.12,.18),(-.15,.10,.30)],base,'tail')
rigs={o.name.split('_')[0]:o for o in bpy.data.objects if o.type=='ARMATURE'};groups={a:{t:bpy.data.objects[a+'_'+t] for t in ('MASTER','HQ','R0','R1','R2')} for a in rigs}
for lv,tier in [(3,'MASTER'),(2,'R0'),(3,'HQ'),(1,'R1'),(0,'R2')]:
 old=groups[aid][tier];bpy.data.objects.remove(old,do_unlink=True);B0=B(S,lv);owl_real(B0,base,accent);o=B0.finish(aid,'Echoowl',tier);groups[aid][tier]=o
 if tier in ('MASTER','HQ'):o.data.materials[0]=hqmat
 if tier in ('R0','HQ'):skin_existing(o,B0,rigs[aid],'owl',S)
 if tier!='MASTER':decimate(o,{'HQ':8500,'R0':1500,'R1':460,'R2':184}[tier])
 o.data.calc_loop_triangles();print('REALISTIC_ECHOOWL',tier,len(o.data.loop_triangles),flush=True)
m=json.load(open(root/'manifest.json'));next(x for x in m['assets'] if x['id']==aid)['triangles']={t:len(o.data.loop_triangles) for t,o in groups[aid].items()}
(root/'manifest.json').write_text(json.dumps(m,indent=2))
cam=scene.camera;target=Vector((0,0,.50*S));cam.location=(2.8*S,-2.8*S,1.8*S);cam.rotation_euler=(target-cam.location).to_track_quat('-Z','Y').to_euler();cam.data.ortho_scale=1.5*S
for rig in rigs.values():
 for tr in rig.animation_data.nla_tracks:tr.mute=True
 rig.animation_data.action=None
 for b in rig.pose.bones:b.matrix_basis.identity()
scene.frame_set(1)
for tier in ('HQ','R0','R1'):
 for a,g in groups.items():
  for t,o in g.items():o.hide_render=not(a==aid and t==tier);o.hide_set(o.hide_render)
 scene.render.filepath=str(root/'preview'/f'{aid}_{tier}.png');bpy.ops.render.render(write_still=True)
for a,g in groups.items():
 for t,o in g.items():o.hide_render=t!='R0';o.hide_set(t!='R0')
bpy.ops.wm.save_as_mainfile(filepath=bpy.data.filepath,compress=True)
def export(tiers,file):
 bpy.ops.object.select_all(action='DESELECT')
 for a,g in groups.items():
  for t,o in g.items():
   if t in tiers:o.hide_set(False);o.select_set(True)
  rigs[a].hide_set(False);rigs[a].select_set(True)
  for tr in rigs[a].animation_data.nla_tracks:tr.mute=False
 bpy.ops.export_scene.gltf(filepath=str(root/file),export_format='GLB',use_selection=True,export_extras=True,export_vertex_color='ACTIVE',export_animation_mode='NLA_TRACKS',export_animations=True)
export(('R0','R1','R2'),'Priority_Wetland_001.glb');export(('HQ',),'Priority_Wetland_001_HQ.glb')
