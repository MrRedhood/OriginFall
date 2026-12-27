"""Refine two actual aquatic meshes after visual inspection. Starfish continuous
organic radial surface replaces intersecting isolated arms; crab broad natural
carapace, articulated angular shell and textured dorsal ridges. Preserve exact
original IDs, rest rigs/animations and shared mobile/HQ atlases."""
import bpy,bmesh,math,sys,json
import numpy as np
from pathlib import Path
from mathutils import Vector
from math import sin,cos,pi,sqrt
ROOT=Path(sys.argv[sys.argv.index('--')+1]);scene=bpy.context.scene
s=(ROOT/'rebuild_aquatic.py').read_text()
# All definitions preserved from original authoring script, no second source or
# reset of current actual model. Reuse canonical data and texture atlas.
exec(s[s.index('def flerp('):s.index('groups={};manifest=[]')])
# Direct radial continuous manifold profile with slightly asymmetric rounded arms;
# geometric granular bumps in near/HQ body itself (not attached isolated spheres).
def starfish_real(B):
 L=B.level;n=[20,34,60,110,180][L];rings=[2,3,6,17,36][L]
 def uv(p):
  x,y,z=p
  return (.03+.68*(x+.50),.5+y*.92)
 def point(theta,t,top):
  # Deep concave channels between arms; variable realistic arm bends.
  phi=theta+.038*sin(3*theta)+.021*sin(7*theta)
  lobe=(.5+.5*cos(5*theta))**2.9
  R=.155+.32*lobe+.013*sin(3*theta+.3)+.006*sin(8*theta)
  r=R*t;z=.041
  thickness=.029*(1-t*t)**.72+.022*(.6+.4*lobe)*(1-t)**.7
  # Rounded arm ridges follow actual dorsal profile.
  grain=(.0046 if L>=2 else .0022)*(sin(63*r+13*theta)*sin(71*r-17*theta)+.45*cos(147*r+21*theta))
  z+=((thickness+grain*(1-t)*(0.5+.5*lobe)) if top else -thickness*.52)
  return (r*cos(phi),r*sin(phi),z)
 rim=[B.point(point(i*2*pi/n,1,True),{'body':1.}) for i in range(n)]
 for top in (True,False):
  prev=rim
  for j in range(1,rings):
   t=(rings-j)/rings;cur=[B.point(point(i*2*pi/n,t,top),{'body':1.}) for i in range(n)]
   for i in range(n):
    k=(i+1)%n
    for f in ((prev[i],prev[k],cur[k]),(prev[i],cur[k],cur[i])):
     B.tri(*f,[uv(B.vnorm(v)) for v in f])
   prev=cur
  p=(0,0,.09 if top else .013);mid=B.point(p,{'body':1.})
  for i in range(n):
   f=(prev[i],prev[(i+1)%n],mid);B.tri(*f,[uv(B.vnorm(v)) for v in f])
# Preserve crab limbs/claws authored in existing source; refine actual body shell
# already present, add realistic carapace shape and skin roughness.
def crab_refine(B):
 crust(B,'crab')
 # carapace natural anatomy: shallow paired gastric and branchial ridges, fine
 # irregularity at lateral shell margin. Weight stable with body.
 if B.level>=2:
  for sg in (-1,1):
   for j in range(4 if B.level==2 else 9):
    t=j/(3 if B.level==2 else 8);x=-.16+.27*t;y=sg*(.11+.026*sin(pi*t));z=.263-.013*t
    B.ell((x,y,z),(.012,.009,.005),'body','body',sides=6 if B.level==2 else 9,rings=4)
rigs={o.name.split('_')[0]:o for o in bpy.data.objects if o.type=='ARMATURE'}
groups={a:{t:bpy.data.objects[a+'_'+t] for t in ('MASTER','HQ','R0','R1','R2')} for a in rigs}
m=json.load(open(ROOT/'manifest.json'))
for aid,index,kind,S in [('FAU-000112',11,'crab',.31),('FAU-000116',14,'starfish',.26)]:
 # Recover exact historical atlas tile from original source manifest order.
 index=next(i for i,row in enumerate(m['assets']) if row['id']==aid)
 # Actual scale from authored source; never use guessed display length.
 S=next(row['representative_length_scale_m'] for row in m['assets'] if row['id']==aid)
 rig=rigs[aid]
 for lv,tier in [(4,'MASTER'),(3,'HQ'),(2,'R0'),(1,'R1'),(0,'R2')]:
  old=groups[aid][tier];mat=old.data.materials[0];bpy.data.objects.remove(old,do_unlink=True)
  B=Builder(index,S,lv,[],kind);starfish_real(B) if kind=='starfish' else crab_refine(B)
  o=B.finish(aid+'_'+tier,tier,rig,mat)
  if tier!='MASTER':decimate(o,{'HQ':8500,'R0':1500,'R1':460,'R2':184}[tier])
  o.data.validate(verbose=False,clean_customdata=False);o.data.update();o.data.calc_loop_triangles();groups[aid][tier]=o
  next(row for row in m['assets'] if row['id']==aid)['triangles'][tier]=len(o.data.loop_triangles)
  print('INVERTEBRATE_REVISED',aid,tier,len(o.data.loop_triangles),flush=True)
# Increase real dorsal shell granular and mottled pigmentation in both identical
# tile atlases, leaving all other species' pixels untouched.
for im in bpy.data.images:
 if not im.packed_file or not im.name.endswith('_albedo'):continue
 w,h=im.size;tile=w//4
 data=np.empty(w*h*4,np.float32);im.pixels.foreach_get(data);data=data.reshape(h,w,4)
 U,V=np.meshgrid(np.linspace(0,1,tile,dtype=np.float32),np.linspace(0,1,tile,dtype=np.float32))
 for aid in ('FAU-000112','FAU-000116'):
  j=next(i for i,row in enumerate(m['assets']) if row['id']==aid);r,c=divmod(j,4);A=data[r*tile:(r+1)*tile,c*tile:(c+1)*tile,:3]
  fleck=np.sin(U*2*pi*31+2*np.sin(V*2*pi*9))*np.cos(V*2*pi*36+np.sin(U*2*pi*17))
  organic=np.sin(U*2*pi*8+3*np.sin(V*2*pi*4))*np.sin(V*2*pi*6+2*np.sin(U*2*pi*4))
  factor=(.80+.18*fleck+.10*organic) if aid.endswith('112') else (.83+.20*fleck+.13*organic)
  A[:]=np.clip(A*factor[...,None],.012,.95)
 im.pixels.foreach_set(data.reshape(-1));im.update();im.pack()
# actual separate render previews; preserve existing unaffected species image evidence.
scene.frame_set(1);cam=scene.camera
for rig in rigs.values():
 for tr in rig.animation_data.nla_tracks:tr.mute=True
 rig.animation_data.action=None
 for b in rig.pose.bones:b.matrix_basis.identity()
lights=[o for o in bpy.data.objects if o.type=='LIGHT']
for aid in ('FAU-000112','FAU-000116'):
 S=next(row['representative_length_scale_m'] for row in m['assets'] if row['id']==aid);target=Vector((-.02*S,0,.17*S));loc=Vector((1.1*S,-1.7*S,2.2*S));cam.location=loc;cam.rotation_euler=(target-loc).to_track_quat('-Z','Y').to_euler();cam.data.ortho_scale=1.5*S;cam.data.clip_start=S*.001;cam.data.clip_end=S*50
 for lamp,pos,energy,size in zip(lights,[(.8,-1.5,2.1),(-1.4,-.9,.65),(-.75,1.4,1.65)],[120,42,90],[1.8,1.3,1.5]):
  lamp.location=Vector(pos)*S;lamp.data.energy=energy*S*S;lamp.data.size=size*S;lamp.rotation_euler=(target-lamp.location).to_track_quat('-Z','Y').to_euler()
 for t in ('HQ','R0','R1'):
  for a,g in groups.items():
   for tn,o in g.items():o.hide_render=not(a==aid and tn==t);o.hide_set(o.hide_render)
  scene.render.filepath=str(ROOT/'preview'/f'{aid}_{t}.png');bpy.ops.render.render(write_still=True)
for a,g in groups.items():
 for t,o in g.items():o.hide_render=(t!='R0');o.hide_set(t!='R0')
for r in rigs.values():
 for tr in r.animation_data.nla_tracks:tr.mute=False
scene.frame_set(1);bpy.ops.wm.save_as_mainfile(filepath=str(ROOT/'Wildlife_Aquatic_002.blend'),compress=True)
def export(tiers,file):
 bpy.ops.object.select_all(action='DESELECT')
 for a,g in groups.items():
  for t,o in g.items():
   if t in tiers:o.hide_set(False);o.select_set(True)
  rigs[a].hide_set(False);rigs[a].select_set(True)
 bpy.ops.export_scene.gltf(filepath=str(ROOT/file),export_format='GLB',use_selection=True,export_extras=True,export_animations=True,export_animation_mode='NLA_TRACKS',export_vertex_color='NONE')
export({'R0','R1','R2'},'Wildlife_Aquatic_002.glb');export({'HQ'},'Wildlife_Aquatic_002_HQ.glb')
m['final_visual_refinement']='Continuous irregular radial starfish body, carapace ridge/speckle refinement; retained prior canonical rigs and native clips.'
(ROOT/'manifest.json').write_text(json.dumps(m,indent=2));print('INVERTEBRATE_REFINEMENT_COMPLETE',flush=True)
