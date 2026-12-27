"""Blender Python: author skeletal action overlays from canonical exported bind rigs.
No copyrighted material or new mesh: the source is existing OriginFall GLB.
Use: blender -b -t 2 --python author_motion.py -- audit.json asset_dir output.json
Quaternion output is in each exact glTF joint local basis, consumed by Godot.
"""
import bpy, json, sys, struct, math
from pathlib import Path
from mathutils import Matrix,Quaternion,Vector
from math import sin,cos,pi
args=sys.argv[sys.argv.index('--')+1:]
audit=json.loads(Path(args[0]).read_text());assets=Path(args[1]);out=Path(args[2])
def taxon(a):return a.get('adult_species_id',a['species_id'])
def idn(a):return int(taxon(a).split('-')[1])
def ispan(a):return taxon(a).startswith('PAN')
def mk_transform(n):
 if 'matrix' in n:
  m=n['matrix'];return Matrix(tuple(tuple(m[j*4+i] for j in range(4)) for i in range(4)))
 t=Matrix.Translation(Vector(n.get('translation',[0,0,0])))
 rq=n.get('rotation',[0,0,0,1]);q=Quaternion((rq[3],rq[0],rq[1],rq[2]));r=q.to_matrix().to_4x4();s=Matrix.Diagonal((*n.get('scale',[1,1,1]),1))
 return t@r@s
pack={}
for a in audit.values():
 f=assets/Path(a['path']).name
 if f not in pack:
  b=f.read_bytes();n=struct.unpack_from('<I',b,12)[0];g=json.loads(b[20:20+n]);parents={c:i for i,n in enumerate(g['nodes']) for c in n.get('children',[])}
  memo={}
  def world(i):
   if i not in memo:memo[i]=(world(parents[i])@mk_transform(g['nodes'][i])) if i in parents else mk_transform(g['nodes'][i])
   return memo[i]
  for i in range(len(g['nodes'])):world(i)
  pack[f]=(g,memo)
def native_choice(a):
 clips=a['native_clips'];p=a['profile'];id=idn(a);name=a['name'].lower()
 actual={}
 def pick(key,*opts):
  for c in opts:
   if c in clips:actual[key]=c;break
 if p=='large':
  pick('idle','idle');pick('walk','walk','waddle','hop','lope','crawl')
  pick('run','run','sprint','fast_walk','fast_pace','trot','long_bound','high_walk','bound')
  pick('flee','flee','bolt','sprint','zigzag','run','fast_walk','fast_pace','trot','bound','high_walk')
  pick('eat','feed','graze_walk','forage','bamboo_feed','browse_high','browse_walk','lichen_browse','root_soil','gnaw','fish_catch','forage_dig','chew')
  pick('drink','drink')
  pick('rest','rest','standing_rest','crouch','sit','bask')
  pick('attack','defensive_swing','pounce','defense_display','startle_charge','charge','kick_defense','defensive_stomp','tusk_display','jaw_open','chest_display','leap','horn_display','antler_display','yawn_display')
  pick('swim','swim','bottom_walk')
  pick('dead','death')
 else:
  pick('idle',a['species_id']+'_idle',a['species_id']+'_behavior',a['species_id']+'_idle_peck',a['species_id']+'_swim_gesture')
 # Dedicated juvenile worker's own verified clip map takes precedence.
 if a.get('adult_species_id'):
  for k,v in a.get('clip_mapping',{}).items():
   if k in ('idle','walk','run','flee','eat','drink','rest','attack','swim','fly','dead') and v in clips:
    actual[k]=v
  if 'attack' not in a.get('clip_mapping',{}):actual.pop('attack',None)
 return actual
def capabilities(a):
 p=a['profile'];n=idn(a);pan=ispan(a);name=a['name'].lower()
 if p=='large':
  acts={'idle','walk','run','flee','eat','drink','rest','attack','dead'}
  if not pan and n in (9,18,33,34,35,36):acts.add('swim')
  if a.get('adult_species_id'):
   # Do not invent adult aggressive display on an immature variant. Retain an
   # actual juvenile-approved defense clip only when worker mapping says so.
   if 'attack' not in a.get('clip_mapping',{}):acts.discard('attack')
   if 'swim' not in a.get('clip_mapping',{}):acts.discard('swim')
  return acts
 if p=='bird' or p=='owl_group':
  acts={'idle','walk','run','flee','eat','drink','rest','attack','dead'}
  # Flightless/reduced-flight domesticated species do not receive powered flight.
  if (pan and n in (7,8,9,10,11,12,13,14,16,17,18,19,22,56,48) and n not in (8,14,16,17)) or (not pan and n!=74):acts.add('fly')
  if pan and n in (7,8,9,13,14,22,56) or not pan and n in (67,70,71,72,74):acts.add('swim')
  return acts
 if p=='grazer':return {'idle','walk','run','flee','eat','drink','rest','attack','dead'}
 if p=='swimmer' or p=='aquatic_invertebrate':
  return {'idle','swim','flee','eat','rest','attack','dead'} - ({'attack'} if p=='aquatic_invertebrate' and n in (107,116) else set())
 if p=='bee_group':return {'idle','fly','flee','eat','rest','dead'}
 if p=='flyer':return {'idle','fly','flee','eat','rest','dead'}|({'walk','drink'} if not pan and n==50 else set())
 if p=='insect':return {'idle','walk','run','flee','eat','drink','rest','attack','dead'}
 if p=='crustacean':return {'idle','walk','run','flee','eat','rest','attack','dead'}|({'swim'} if not pan and n==114 else set())
 if p=='serpentine':return {'idle','walk','flee','eat','drink','rest','dead'}|({'attack'} if n in (38,39) else set())
 if p=='turtle':return {'idle','walk','flee','eat','drink','rest','dead'}|({'swim'} if (pan and n==43) or (not pan and n==108) else set())
 if p=='aquatic_mammal':return {'idle','swim','flee','eat','rest','dead'}|({'walk','run','drink','attack'} if n in (109,111,125) else set())
 if p=='small_land':
  result={'idle','walk','run','flee','eat','drink','rest','attack','dead'}
  if (pan and n==33) or (not pan and n in (42,43,123)):result.add('swim')
  if not pan and n in (44,46,47,48,123):result.discard('attack')
  return result
 raise ValueError(p)
def action_duration(a,act):
 p=a['profile'];return {'idle':2.8,'walk':1.15,'run':.70,'flee':.65,'eat':2.0,'drink':2.2,'rest':3.2,'attack':1.1,'swim':1.25,'fly':.75,'dead':1.8}[act]*(.75 if p in ('flyer','insect','bee_group') else 1.)
def rotation_for(a,act,t,available):
 """Pose deltas in model world axes, genuine species-family phase differences."""
 p=a['profile'];n=idn(a);pan=ispan(a);result={};progress=t;theta=2*pi*t
 env=sin(pi*t)**2;step=sin(theta);side=cos(theta);half=.5-.5*cos(theta)
 # model space in glTF Y-up: old forward +Z, new +X. Pitch about transverse, yaw +Y.
 axis_pitch=Vector((1,0,0)) if p=='large' else Vector((0,0,-1))
 axis_roll=Vector((0,0,1)) if p=='large' else Vector((1,0,0))
 axis_yaw=Vector((0,1,0))
 def q(name,axis,angle):
  if name in available and abs(angle)>1e-9:
   result[name]=result.get(name,Quaternion()) @ Quaternion(axis,angle)
 def pitch(name,v):q(name,axis_pitch,v)
 def yaw(name,v):q(name,axis_yaw,v)
 def roll(name,v):q(name,axis_roll,v)
 def all_named(names,fn,v):
  for name in names:
   if name in available:fn(name,v)
 head='head' if 'head'in available else next((x for x in available if 'head' in x.lower()),'')
 necks=[s for s in available if 'neck' in s.lower() or 'trunk' in s.lower()]
 necks=necks[:4]
 body='body' if 'body' in available else 'root' if 'root' in available else available[0]
 # Existing body root is not translated; movement is driven by authoritative simulation.
 if act=='idle':
  pitch(body,.018*step);pitch(head,.025*side)
  all_named(necks,pitch,.015*step)
  yaw('tail',.03*step)
 elif act in ('walk','run','flee'):
  amp=.27 if act=='walk' else .47 if act=='run' else .55
  if p in ('bird','owl_group'):
   for s,phase in (('L',1),('R',-1)):
    pitch('leg_'+s,phase*amp*step);pitch('foot_'+s,-phase*amp*.62*step+.14*max(0,phase*step))
   pitch(body,.025*sin(theta*2));pitch('neck',-.07*sin(theta*2));pitch(head,.045*sin(theta*2));yaw('tail',.06*step)
   if act=='flee':
    roll('wing_L',.16*env);roll('wing_R',-.16*env)
  elif p=='grazer':
   for s,ph in (('L',1),('R',-1)):
    for l,phase in (('front',ph),('hind',-ph)):
     pitch(l+'_'+s,phase*amp*step);pitch(l+'_lower_'+s,-phase*amp*.45*step-.14*max(0,phase*step))
   pitch(body,.035*sin(theta*2));pitch('neck',.045*step);yaw('tail',.08*step)
  elif p in ('small_land','turtle','insect','crustacean','aquatic_mammal'):
   # Two independent side appendages available on existing mobile mesh. Bounded
   # alternating stride/scuttle gesture; no claim of individually articulated legs.
   yaw('wing_L',amp*.50*step);yaw('wing_R',-amp*.50*step)
   roll('wing_L',.09*max(0,step));roll('wing_R',-.09*max(0,-step))
   pitch(body,.025*sin(theta*2));yaw('tail',.10*step);pitch(head,.035*side)
  elif p=='serpentine':
   # Existing continuous body has one bone; whole-body undulation indication,
   # not true segment-by-segment serpentine gait.
   yaw(body,.12*step);pitch(head,.04*side);yaw('tail',.09*sin(theta-.7))
  else: # swimmer/flyer fallback uses family mode, never running on land
   yaw(body,.08*step);yaw('tail',.24*sin(theta-.6));roll('wing_L',.16*step);roll('wing_R',-.16*step)
 elif act=='swim':
  if p in ('bird','owl_group'):
   pitch('leg_L',.31*step);pitch('leg_R',-.31*step);pitch('foot_L',-.19*step);pitch('foot_R',.19*step);pitch(body,.035*side);pitch('neck',-.03*step)
  elif p in ('swimmer','aquatic_mammal','aquatic_invertebrate','turtle','small_land','crustacean'):
   cet=not pan and n in (81,82,83,84,85,109,111,124)
   if cet:pitch('tail',.22*step);pitch(body,.045*sin(theta-.6))
   else:yaw('tail',.23*step);yaw(body,.055*sin(theta-.7))
   # Rays and turtles use paired flipper motion.
   ray=(pan and n==29) or not pan and n in (90,91,108)
   if ray:roll('wing_L',.25*step);roll('wing_R',-.25*step)
   else:roll('wing_L',.095*step);roll('wing_R',-.095*step)
 elif act=='fly':
  if p=='bee_group':yaw(body,.12*step);pitch(body,.08*sin(theta*2));roll(body,.05*side)
  else:
   # Existing folded bird wings are not fully spread-flight geometry. Gesture
   # lifts/flaps them in place; bird flight path is externally simulated.
   amp=.40 if p in ('bird','owl_group') else .50
   roll('wing_L',amp*step);roll('wing_R',-amp*step)
   pitch(body,.035*sin(theta*2));pitch('head',.02*side)
   if p in ('bird','owl_group'):
    pitch('leg_L',-.20*env);pitch('leg_R',-.20*env);pitch('foot_L',.13*env);pitch('foot_R',.13*env)
 elif act=='eat':
  if p in ('bird','owl_group'):
   # Neck alternates two pecks within one action; no fake ingestion.
   a=.5-.5*cos(theta*2)
   pitch('neck',.29*a);pitch(head,.24*a);pitch(body,.055*a)
  elif p=='grazer':pitch('neck',.24*env);pitch(head,.27*env+.045*sin(theta*3));pitch(body,.03*env)
  elif p=='large':
   for x in necks:pitch(x,.12*env/max(1,len(necks)))
   pitch(head,.20*env+.045*sin(theta*3))
   jaw=next((x for x in available if 'jaw' in x.lower()),'');pitch(jaw,.11*(.5-.5*cos(theta*4)))
  elif p in ('swimmer','aquatic_invertebrate','aquatic_mammal'):
   pitch(head,.10*env);pitch(body,.04*env);roll('wing_L',.09*env);roll('wing_R',-.09*env)
  else:
   pitch(head,.14*env+.04*sin(theta*3));pitch(body,.045*env);yaw('wing_L',.08*env);yaw('wing_R',-.08*env)
 elif act=='drink':
  if p in ('bird','owl_group'):
   pitch('neck',.24*env);pitch(head,.19*env-.13*sin(theta));pitch(body,.03*env)
  elif p=='grazer':pitch('neck',.30*env);pitch(head,.23*env);pitch(body,.025*env)
  elif p=='large':
   for x in necks:pitch(x,.17*env/max(1,len(necks)))
   pitch(head,.16*env)
  else:pitch(head,.18*env);pitch(body,.05*env)
 elif act=='rest':
  pitch(body,.018*step);pitch(head,-.07*(1-.12*step));all_named(necks,pitch,-.07)
  if p in ('bird','owl_group'):
   pitch('leg_L',.12);pitch('leg_R',.12);pitch('foot_L',-.10);pitch('foot_R',-.10);roll('wing_L',-.06);roll('wing_R',.06)
  elif p=='grazer':
   for l in ('front','hind'):
    for s in ('L','R'):pitch(l+'_'+s,.08);pitch(l+'_lower_'+s,-.08)
  elif p not in ('large','swimmer','aquatic_invertebrate'):yaw('tail',.025*step)
 elif act=='attack':
  # Non-graphic threat/lunge presentation; no combat simulation or guaranteed hit.
  pitch(body,.075*env);pitch(head,-.18*env+.13*max(0,sin(theta*2)))
  if p in ('bird','owl_group'):pitch('neck',-.11*env);roll('wing_L',.15*env);roll('wing_R',-.15*env)
  if p=='grazer':pitch('neck',-.15*env);pitch('front_L',.22*env);pitch('front_lower_L',-.12*env)
  if p=='large':
   for x in necks:pitch(x,-.13*env/max(1,len(necks)))
   jaw=next((x for x in available if 'jaw' in x.lower()),'');pitch(jaw,.14*env)
  if p in ('crustacean','aquatic_invertebrate','small_land','insect'):
   yaw('wing_L',-.16*env);yaw('wing_R',.16*env)
 elif act=='dead':
  # Terminal non-graphic pose. Movement ceases; body roll is modest to avoid
  # terrain penetration for unknown body/collision geometry (no ragdoll).
  s=t*t*(3-2*t)
  roll(body,(.52 if p not in ('swimmer','aquatic_invertebrate','aquatic_mammal') else .70)*s)
  pitch(head,.12*s);yaw('tail',.05*s)
 return result
motions={};bindings={}
for aid,a in sorted(audit.items()):
 f=assets/Path(a['path']).name;g,world=pack[f];mesh=next(x for x in g['nodes'] if x.get('name')==a['mesh']);joints=g['skins'][mesh['skin']]['joints'];bones={g['nodes'][i]['name']:world[i].to_quaternion() for i in joints}
 native=native_choice(a);cap=capabilities(a);actionmap={};d={}
 for act in sorted(cap):
  if act in native:
   actionmap[act]={'kind':'native','clip':native[act]};continue
  duration=action_duration(a,act);times=[0,.125,.25,.375,.5,.625,.75,.875,1.]
  by={}
  for t in times:
   raw=rotation_for(a,act,t,list(bones))
   for name,Q in raw.items():
    basis=bones[name];delta=basis.inverted() @ Q @ basis;delta.normalize()
    by.setdefault(name,{})[t]=[round(delta.x,7),round(delta.y,7),round(delta.z,7),round(delta.w,7)]
  # Selected action must actually rotate a real bone; identity-only never captured.
  if not by:continue
  tracks={}
  for bone,keys in by.items():
   seq=[keys.get(t,[0,0,0,1]) for t in times]
   if max(sum(abs(a-b) for a,b in zip(seq[0],s)) for s in seq)>1e-5 or sum(abs(a-b) for a,b in zip(seq[0],[0,0,0,1]))>1e-5:
    tracks[bone]=seq
  assert tracks,(aid,act)
  d[act]={'duration':round(duration,4),'loop':act not in ('attack','dead'),'times':[round(t*duration,4) for t in times],'rotations':tracks}
  actionmap[act]={'kind':'authored','clip':act}
 # Explicit unsupported-action fallbacks; never present flight as mammal run etc.
 fallback={}
 for act in ('idle','walk','run','flee','eat','drink','rest','attack','swim','fly','dead'):
  if act in actionmap:continue
  target='rest' if act in ('drink','dead') and 'rest'in actionmap else 'swim' if act in ('walk','run') and 'swim'in actionmap else 'fly' if act in ('walk','run') and 'fly'in actionmap else 'idle'
  assert target in actionmap,(aid,target)
  fallback[act]=target
 motions[aid]=d
 a=dict(a);a['actions']=actionmap;a['unsupported_fallback']=fallback;a['capabilities']=sorted(actionmap)
 # Distinguish visual animation fidelity rather than claim complete anatomy.
 a['motion_fidelity']='existing articulated native rig + authored missing action overlays' if a['profile']=='large' else 'coarse in-place skeletal gesture; existing mobile rig anatomical limits retained'
 bindings[aid]=a
out.write_text(json.dumps({'schema':1,'authoring_blender':bpy.app.version_string,'motions':motions},separators=(',',':')))
if all(a.get('adult_species_id') for a in bindings.values()):
 out.with_name('juvenile_model_bindings.json').write_text(json.dumps({'schema':1,'variants':bindings},indent=2))
else:
 out.with_name('animal_animation_bindings.json').write_text(json.dumps({'schema':1,'animals':bindings},indent=2))
print('MOTION_AUTHOR_OK',len(bindings),sum(len(v) for v in motions.values()),sum(len(x['actions']) for x in bindings.values()))
