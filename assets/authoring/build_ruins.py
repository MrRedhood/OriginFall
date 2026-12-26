"""Supplement the first 40 exterior building source packs with individually designed ruins and map icons.
Usage: blender -b PATH_TO_EXISTING.blend --python build_ruins.py -- AUTHORED_SOURCE.py OUTPUT PACK START_ID
Source must be one of our four original authored Blender scripts. No game implementation.
"""
import bpy, math, random, json, sys, os
import numpy as np
from mathutils import Vector
from pathlib import Path
TAU=math.tau;PI=math.pi
source,out,pack,start=sys.argv[sys.argv.index('--')+1:];out=Path(out);out.mkdir(parents=True,exist_ok=True);start=int(start)
src=Path(source).read_text();known=['primitive_shelters_001.py','early_housing_002.py','storage_preservation_003.py','settlement_infrastructure_004.py']
assert Path(source).name in known
import ast
tiles=ast.literal_eval(src.split('tiles=',1)[1].splitlines()[0])
MAT=bpy.data.objects[f'BLD-{start:06}_MASTER'].data.materials[0]
# Known locally-authored mesh utility, no module side effects from original source.
exec(src[src.index('class Mesh:'):src.index('def roof_gable')])
scene=bpy.context.scene
def rubble(m,x,y,num,spread,tile='stone'):
 for i in range(num):
  a=m.r.uniform(0,TAU);r=m.r.uniform(.15,spread);m.rock((x+math.cos(a)*r,y+math.sin(a)*r,.035),(.17+m.r.random()*.18,.15+m.r.random()*.17,.13+m.r.random()*.35),tile,5)
def stump(m,x,y,h=.42,r=.075,z=0):m.rod((x,y,z),(x+.09,y+.07,z+h),r,'weathered',5)
def sheet(m,x,y,w,l,tile,angle=.08):
 m.strip((x-w/2,y-l/2,.08),(x+w/2,y-l/2+.17,.13),(x+w/2-.18,y+l/2,.20),(x-w/2,y+l/2,.12),tile,4,.05)
def wall(m,x,y,w,l,h,tile):
 m.box((x,y,h/2),(w,l,h),tile,jitter=.025)
def ruin(n,w,l):
 m=Mesh(n*2137)
 # Each ruin is physically grounded, with surviving fragments characteristic of its original design.
 if n==1:
  stump(m,-w*.36,-l*.28,.50);m.rod((-w*.35,-l*.29,.19),(w*.32,l*.21,.16),.075,'bark',5);sheet(m,0,0,w*.75,l*.66,'leaf')
 elif n==2:
  for i in range(4):stump(m,-w*.43+i*w*.23,-l*.30,.43-.04*i)
  m.strip((-w*.38,-l*.3,.05),(-w*.11,-l*.3,.20),(.13,-l*.12,.40),(-w*.35,-l*.03,.19),'reed',3)
 elif n==3:
  for a in [0,TAU/3,TAU*2/3]:stump(m,w*.32*math.cos(a),l*.32*math.sin(a),.22,.045)
  sheet(m,-.1,0,w*.65,l*.69,'hide');m.rod((-w*.32,-l*.25,.10),(w*.21,l*.31,.16),.05,'cutwood',5)
 elif n==4:
  for i in range(8):
   a=i*TAU/8;x=w*.38*math.cos(a);y=l*.38*math.sin(a);m.rod((x,y,.02),(.44*x,.44*y,.18+.13*(i%3)),.055,'bark',5)
  sheet(m,0,.2,w*.51,l*.43,'leaf')
 elif n==5:
  for i in range(8):
   a=i*TAU/10;wall(m,w*.38*math.cos(a),l*.38*math.sin(a),.45,.33,.30+.08*(i%3),'mud')
  sheet(m,.18,0,w*.54,l*.55,'thatch')
 elif n==6:
  wall(m,0,0,w*.76,l*.72,.13,'soil')
  for x in [-w*.32,w*.32]:wall(m,x,.10,.24,l*.63,.37,'mud')
  m.rod((-w*.28,-l*.24,.17),(w*.26,l*.20,.24),.076,'weathered',5)
 elif n==7:
  for i in range(4):stump(m,-w*.4+i*w*.25,-l*.31,.37)
  sheet(m,-.18,-l*.18,w*.68,l*.32,'reed');rubble(m,w*.25,.4,4,.42)
 elif n==8:
  for x,y in [(-w*.4,-l*.3),(-w*.4,l*.3),(w*.4,l*.3)]:stump(m,x,y,.6,.095)
  m.rod((-w*.36,-l*.26,.30),(w*.31,l*.24,.15),.10,'cutwood',5);sheet(m,.3,0,w*.71,l*.48,'thatch')
 elif n==9:
  for i in range(9):
   a=i*TAU/11;m.rock((w*.32*math.cos(a),l*.32*math.sin(a),.02),(.43,.41,.21+.09*(i%3)),'snow',6)
  m.box((0,0,.05),(w*.66,l*.54,.10),'ice',jitter=.04)
 elif n==10:
  for x in [-w*.32,w*.32]:
   for y in [-l*.27,l*.27]:stump(m,x,y,.64,.13)
  sheet(m,.1,0,w*.61,l*.61,'reed');m.box((-.2,-l*.28,.24),(w*.51,.58,.15),'weathered',yaw=.23)
 elif n==11:
  for x,y in [(-w*.29,-l*.31),(w*.31,-l*.31),(-w*.29,l*.31)]:stump(m,x,y,.80,.11)
  wall(m,-w*.28,.10,.19,l*.56,.50,'mud');sheet(m,.29,.12,w*.53,l*.55,'thatch')
 elif n==12:
  wall(m,-w*.36,0,.31,l*.71,.72,'mud');wall(m,.07,l*.31,w*.62,.30,.45,'mud');rubble(m,w*.20,-.2,7,.74,'mud')
 elif n==13:
  wall(m,-w*.34,0,.40,l*.72,.82,'stone');wall(m,.06,l*.32,w*.64,.39,.45,'stone');rubble(m,w*.13,.1,10,.82,'slate')
 elif n==14:
  for x in [-w*.38,-w*.08,w*.27]:
   for y in [-l*.31,l*.30]:stump(m,x,y,.49,.11)
  m.rod((-w*.38,-l*.31,.49),(w*.29,l*.23,.19),.12,'weathered',5);sheet(m,.6,0,w*.67,l*.48,'thatch')
 elif n==15:
  for x in [-w*.37,w*.37]:wall(m,x,0,.33,l*.70,.55,'mud')
  wall(m,0,l*.32,w*.70,.30,.71,'mud');rubble(m,.25,.3,8,.78,'mud')
 elif n==16:
  wall(m,-w*.36,-.2,.31,l*.63,.93,'brick');wall(m,0,l*.30,w*.61,.34,.67,'brick');rubble(m,w*.15,-.2,8,.80,'brick')
 elif n==17:
  for x in [-w*.34,0,w*.34]:
   for y in [-l*.30,l*.30]:stump(m,x,y,.75,.11)
  m.box((0,.08,.39),(w*.64,l*.43,.19),'weathered',yaw=.12);m.rod((-w*.24,-l*.38,.08),(.1,-l*.18,.63),.08,'bark',5)
 elif n==18:
  wall(m,0,.50,w*.75,l*.60,.43,'soil');wall(m,-w*.31,-l*.27,.34,.78,.55,'stone');rubble(m,.20,-l*.24,7,.61)
 elif n==19:
  wall(m,-w*.35,-.12,.32,l*.62,.63,'weathered');wall(m,.06,l*.33,w*.60,.33,.57,'stone');rubble(m,w*.18,-l*.22,10,.90,'slate')
 elif n==20:
  wall(m,-w*.33,0,.33,l*.68,1.28,'brick');wall(m,.06,l*.31,w*.62,.35,.82,'mud');m.box((.10,-.12,.33),(w*.65,l*.38,.14),'weathered',yaw=.16);rubble(m,w*.19,-l*.27,8,.62,'brick')
 elif n==21:
  for x in [-w*.33,w*.33]:
   for y in [-l*.30,l*.30]:stump(m,x,y,.42,.07)
  m.box((0,.09,.19),(w*.70,l*.50,.12),'weathered',yaw=.13);sheet(m,-.10,.2,w*.55,l*.45,'reed')
 elif n==22:
  for i in range(9):
   a=i*TAU/11;m.rock((w*.35*math.cos(a),l*.35*math.sin(a),.035),(.19,.19,.26),'mud',5)
  m.box((.12,-.09,.13),(w*.45,.13,.10),'weathered',yaw=.50)
 elif n==23:
  wall(m,-w*.33,0,.31,l*.65,.78,'mud');wall(m,0,l*.30,w*.64,.29,.47,'mud');rubble(m,w*.16,-l*.21,7,.64,'brick')
 elif n==24:
  for x in [-w*.3,w*.3]:
   for y in [-l*.25,l*.25]:stump(m,x,y,.58,.12)
  m.box((0,.02,.35),(w*.57,l*.44,.15),'weathered',yaw=.13);sheet(m,0,.1,w*.49,l*.45,'thatch')
 elif n==25:
  wall(m,-w*.31,0,.28,l*.54,.43,'mud');rubble(m,.15,l*.14,8,.55,'stone');m.box((w*.16,l*.11,.35),(.43,.42,.66),'stone')
 elif n==26:
  wall(m,0,.38,w*.71,l*.62,.43,'soil');wall(m,-w*.32,-l*.27,.32,.76,.53,'stone');rubble(m,.1,-l*.25,5,.55,'stone')
 elif n==27:
  wall(m,-w*.36,0,.41,l*.73,.88,'brick');wall(m,.05,l*.30,w*.64,.38,.68,'stone');m.box((w*.20,-.12,.23),(w*.30,l*.45,.14),'weathered',yaw=.12);rubble(m,.20,-l*.29,8,.77,'brick')
 elif n==28:
  wall(m,-w*.34,0,.37,l*.64,.58,'stone');wall(m,.04,l*.29,w*.60,.34,.42,'stone');rubble(m,.2,-l*.28,6,.61,'stone')
 elif n==29:
  for i in range(11):
   a=i*TAU/14;m.rock((w*.35*math.cos(a),l*.35*math.sin(a),.01),(.36,.36,.27+.08*(i%3)),'stone',6)
  wall(m,.1,.18,w*.4,l*.3,.13,'soil')
 elif n==30:
  wall(m,-w*.37,0,.40,l*.68,.91,'brick');wall(m,0,l*.31,w*.67,.37,.61,'brick')
  m.box((w*.12,-.18,.23),(w*.58,l*.41,.16),'weathered',yaw=.10);rubble(m,w*.25,-l*.23,9,.82,'stone')
 elif n==31:
  for i in range(7):
   a=i*TAU/9;m.rock((w*.35*math.cos(a),l*.35*math.sin(a),.01),(.22,.22,.18),'stone',5)
  m.box((.05,0,.025),(w*.46,l*.44,.06),'dark',jitter=.013)
 elif n==32:
  for i in range(8):
   a=i*TAU/12;m.rock((w*.40*math.cos(a),l*.40*math.sin(a),-.12),(.23,.22,.20),'stone',5)
  m.box((0,0,-.19),(w*.66,l*.60,.12),'mud',jitter=.025);m.rod((-w*.30,-l*.25,.08),(.11,.15,.25),.075,'weathered',5)
 elif n==33:
  for i in range(9):
   a=i*TAU/12;m.rock((w*.34*math.cos(a),l*.34*math.sin(a),.02),(.20,.19,.29),'stone',5)
  stump(m,w*.28,0,.52,.09);m.rod((-w*.30,-.15,.12),(w*.12,.25,.20),.075,'weathered',5)
 elif n==34:
  for x in [-w*.33,w*.32]:stump(m,x,-l*.30,.42)
  sheet(m,0,-.08,w*.73,l*.42,'reed')
 elif n==35:
  for x in np.linspace(-w*.44,w*.44,8):stump(m,float(x),.04,.28+.15*m.r.random(),.13)
  m.rod((-w*.44,.17,.20),(w*.22,.27,.14),.08,'weathered',5)
 elif n==36:
  for x in [-w*.31,w*.31]:
   for y in [-l*.28,l*.28]:stump(m,x,y,.77,.13)
  m.box((.14,.14,.36),(w*.65,l*.63,.17),'weathered',yaw=.16)
  m.rod((-w*.34,-l*.36,.04),(w*.17,.23,.32),.11,'bark',5)
 elif n==37:
  for x in [-w*.36,-w*.08,w*.28]:
   for y in [-l*.30,l*.30]:stump(m,x,y,.46,.10)
  sheet(m,.1,.02,w*.69,l*.51,'thatch');m.rod((-w*.35,-l*.30,.15),(w*.35,l*.28,.18),.11,'weathered',5)
 elif n==38:
  # Eroded segment: discontinuous road surface, exposed pothole strips.
  for i in range(6):
   x=-w*.42+i*w*.17
   if i==3:continue
   m.box((x,0,.018),(w*.13,l*.79,.08),'soil',jitter=.025)
   m.box((x,-l*.20,.051),(w*.12,.21,.035),'mud')
   m.box((x,l*.20,.051),(w*.12,.21,.035),'mud')
 elif n==39:
  for x in [-w*.43,w*.43]:wall(m,x,0,.65,l*.9,.48,'stone')
  for y in [-l*.29,l*.29]:m.rod((-w*.41,y,.39),(-w*.03,y+.18,.09),.13,'weathered',5)
  for i in range(4):m.box((-w*.37+i*.28,0,.30),(.22,l*.75,.12),'weathered',yaw=.065*i)
 elif n==40:
  for i in range(9):
   a=i*TAU/13;m.rock((w*.25*math.cos(a),l*.26*math.sin(a),.01),(.30,.29,.30+.10*(i%2)),'brick',6)
  rubble(m,w*.18,-l*.22,7,.60,'stone');stump(m,-w*.35,l*.28,.42)
 return m
# 10 unique ruins on origin plus actual original R0 icons. Add source originals in existing .blend,
# avoid modifying original intact/damaged geometry; supplemental GLB contains ruins alone.
col=bpy.data.collections.new(pack+' ruin supplements');scene.collection.children.link(col)
records=[];objs=[]
for n in range(start,start+10):
 aid=f'BLD-{n:06}';orig=bpy.data.objects[aid+'_MASTER'];w,l=orig.dimensions.x,orig.dimensions.y
 # Long linear assets may be oriented either way; use original long axis.
 if n==35 and w<l:w,l=l,w
 o=ruin(n,w,l).mesh(aid+'_ruined',col);o['asset_id']=aid;o['state']='ruined';o.data.calc_loop_triangles();objs.append(o)
 records.append({'id':aid,'object':o.name,'triangles':len(o.data.loop_triangles),'source_collection':orig.users_collection[0].name})
for o in bpy.data.objects:
 if o.type=='MESH':o.hide_render=True;o.hide_set(True)
bpy.ops.object.select_all(action='DESELECT')
for o in objs:o.hide_set(False);o.select_set(True)
bpy.context.view_layer.objects.active=objs[0]
bpy.ops.export_scene.gltf(filepath=str(out/(pack+'.glb')),export_format='GLB',use_selection=True,export_texcoords=True,export_normals=True,export_materials='EXPORT',export_yup=True,export_cameras=False)
# Source stores supplemental designs with original intact masters visible, ruins hidden.
for o in objs:o.select_set(False);o.hide_set(True)
for n in range(start,start+10):
 o=bpy.data.objects[f'BLD-{n:06}_MASTER'];o.hide_set(False);o.hide_render=False

for o in bpy.data.objects:
 if o.type=='MESH':o.hide_render=True
world=scene.world;world.use_nodes=True;world.node_tree.nodes['Background'].inputs[0].default_value=(.43,.55,.70,1);world.node_tree.nodes['Background'].inputs[1].default_value=.8
gmat=bpy.data.materials.new('preview ground');gmat.diffuse_color=(.18,.21,.18,1)
bpy.ops.mesh.primitive_plane_add(size=800);ground=bpy.context.object;ground.data.materials.append(gmat)
def aim(o,p):o.rotation_euler=(Vector(p)-o.location).to_track_quat('-Z','Y').to_euler()
bpy.ops.object.light_add(type='SUN');sun=bpy.context.object;sun.data.energy=1.8;sun.rotation_euler=(.55,-.5,-.4)
bpy.ops.object.camera_add();cam=bpy.context.object;scene.camera=cam;cam.data.type='ORTHO'
scene.render.engine='CYCLES';scene.cycles.samples=12;scene.cycles.use_denoising=False;scene.render.image_settings.file_format='PNG';scene.view_settings.view_transform='AgX'
for n,ru in zip(range(start,start+10),objs):
 aid=f'BLD-{n:06}';m=bpy.data.objects[aid+'_MASTER'];low=bpy.data.objects[aid+'_R0'];base=m.location
 pt=base+Vector((0,0,m.dimensions.z*.32));cam.location=pt+Vector((12,-16,11))*max(1,max(m.dimensions)/12);aim(cam,pt);cam.data.ortho_scale=max(5.5,max(m.dimensions)*1.48)
 ground.location=(base.x,base.y,-.27 if n==32 else -.01);ground.hide_render=False;scene.render.film_transparent=False;scene.render.resolution_x=320;scene.render.resolution_y=320
 ru.location=base;ru.hide_render=False;ru.hide_set(False);scene.render.filepath=str(out/f'ruin_{n:02}.png');bpy.ops.render.render(write_still=True);ru.hide_render=True;ru.location=(0,0,0)
 low.location=base;low.hide_render=False;low.hide_set(False);ground.hide_render=True;scene.render.film_transparent=True;scene.render.resolution_x=128;scene.render.resolution_y=128;scene.render.filepath=str(out/f'map_{n:02}.png');bpy.ops.render.render(write_still=True);low.hide_render=True;low.location=(0,0,0)
# Strip preview and original intact objects from this separate supplemental source.
for o in list(bpy.data.objects):
 if o not in objs:bpy.data.objects.remove(o,do_unlink=True)
for o in objs:o.hide_render=False;o.hide_set(False);o.location=(0,0,0)
for me in list(bpy.data.meshes):
 if me.users==0:bpy.data.meshes.remove(me)
bpy.ops.wm.save_as_mainfile(filepath=str(out/(pack+'.blend')),compress=True)
(out/'manifest.json').write_text(json.dumps({'pack':pack,'records':records,'scope':'Supplement only. Existing intact and damaged assets preserved; no game integration, no new primary asset count.'},indent=2))
print('SUPPLEMENT_READY',pack,flush=True)
