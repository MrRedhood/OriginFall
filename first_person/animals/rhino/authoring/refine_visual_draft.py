"""White rhinoceros original-source anatomical detail draft.
Preserves exact geometry connectivity, repaired rig and current animation curves.
Not a complete asset until render, exported skin and independent QA pass.
"""
import bpy,numpy as np,json,math
from pathlib import Path
root=Path(__file__).resolve().parent;o=bpy.data.objects['FAU-000019_FP_WEIGHTED_DRAFT'];rig=bpy.data.objects['FAU-000019_RIG'];m=o.data
assert len(m.vertices)==109230 and len(rig.data.bones)==25 and len(bpy.data.actions)==15
P=np.array([tuple(v.co) for v in m.vertices],np.float32);Q=P.copy();n=np.array([tuple(v.normal) for v in m.vertices],np.float32);x,y,z=P.T
colorattr=m.color_attributes['RhinocerosCoat'];rgba=np.array([tuple(c.color) for c in colorattr.data],np.float32)
assert len(rgba)==len(P)
def smooth(t,a,b):
 u=np.clip((t-a)/(b-a),0,1);return u*u*(3-2*u)
# Rhinoceros species-specific white rhino broad, squared grazing lip. All
# attached nostril/mouth geometry receives the same continuous position field.
lip=smooth(-y,2.03,2.28)*(1-smooth(z,.90,1.02))
Q[:,0]+=x*.075*lip;Q[:,1]-=.018*lip*smooth(np.abs(x),.06,.27)
# Solid hindquarters and characteristic shoulder hump, muted silhouette change.
shoulder=np.exp(-((y+.62)/.48)**2)*smooth(z,1.38,1.90)
Q[:,2]+=.057*shoulder;Q[:,0]+=np.sign(x)*.021*np.exp(-((y+.72)/.46)**2-((z-1.35)/.38)**2)*smooth(np.abs(x),.26,.46)
# Smaller, gently curved ear tips with retained base articulation.
ears=smooth(np.abs(x),.16,.29)*smooth(z,1.45,1.70)*np.exp(-((y+1.38)/.22)**2)
Q[:,2]-=.032*ears;Q[:,1]+=.015*ears*np.sin(np.abs(x)*24+z*11)
# Horn region identified using source color and position, preserve muted keratin.
horn=smooth(-y,1.56,1.82)*smooth(z,1.23,1.48)*(1-smooth(np.abs(x),.085,.18))*smooth(rgba[:,0],.075,.14)
# Distinct skin folds at heavy neck and leg joints, subtle natural micro-relief.
neck=np.exp(-((y+1.12)/.40)**2)*smooth(z,.86,1.16)*(1-smooth(z,1.47,1.72))*smooth(np.abs(x),.12,.29)
leg=np.exp(-((z-.55)/.20)**2)*smooth(np.abs(x),.20,.41)*(1-smooth(np.abs(x),.55,.63))
wrinkle=.0035*neck*np.sin(76*y+31*z+2.6*np.sin(12*x))+.0023*leg*np.sin(84*z+3*np.sin(16*x)+9*y)
micro=.00085*np.sin(117*x+31*y+17*z+2.7*np.sin(38*z+13*y))*np.sin(89*z+27*y+1.1*np.sin(35*x))
fade=smooth(z,.055,.13)
scalar=(wrinkle+micro)*(1-horn)*fade
# Fine longitudinal ridge motion across horn, not replacement geometry.
scalar+=horn*.0017*np.sin(140*x+17*y)*np.sin(33*y+12*z)
Q+=n*scalar[:,None]
# Sculpt soft orbital rolls around paired actual eyes; don't enlarge their beads.
for side in(-1,1):
 dx=(x-.253*side)*side;dy=y+1.515;dz=z-1.179
 rr=np.sqrt((dy/.044)**2+(dz/.030)**2)
 eyelid=np.exp(-((rr-1.0)/.36)**2)*np.exp(-(dx/.056)**2)
 Q+=n*(.0035*eyelid)[:,None]
# Source vertex hue remains; only subtle fold shadow/dust and horn grain.
dust=.029*np.sin(x*8+y*4+z*6)+.019*np.sin(z*21-y*9)
wrinkletint=1+dust-.055*(neck+leg)*np.maximum(0,np.sin(76*y+31*z))
hornshade=1+.044*np.sin(75*x+23*y)+.023*np.cos(67*z)
rgba[:,:3]=np.clip(rgba[:,:3]*(wrinkletint*(1-horn)+hornshade*horn)[:,None],0,1)
m.vertices.foreach_set('co',Q.ravel());colorattr.data.foreach_set('color',rgba.ravel());m.update()
m.calc_loop_triangles();rig.data.pose_position='REST'
for a in bpy.data.actions:a.use_fake_user=True
assert len(rig.animation_data.nla_tracks)==15
rec=dict(status='unverified visual draft',vertices=len(P),triangles=len(m.loop_triangles),max_offset_m=float(np.linalg.norm(Q-P,axis=1).max()),bones=len(rig.data.bones),clips=len(bpy.data.actions))
(root/'working/visual_draft.json').write_text(json.dumps(rec,indent=2)+'\n')
bpy.ops.wm.save_as_mainfile(filepath=str(root/'working/FAU-000019_VISUAL_DRAFT.blend'));print('RHINO_VISUAL_DRAFT',rec)
