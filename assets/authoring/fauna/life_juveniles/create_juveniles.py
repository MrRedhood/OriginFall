"""OriginFall juvenile livestock variants from authorized parent .blend sources.
Nonuniform anatomical growth transforms, rest rig and per-clip rotations remapped
to the juvenile rest basis. No adult source modifications. Rendering is QA only.
"""
import bpy, math, json, os, sys, shutil, hashlib
from pathlib import Path
from mathutils import Vector, Quaternion, Euler
from mathutils.kdtree import KDTree
ROOT=Path(os.environ.get('ORIGINFALL_JUVENILE_OUTPUT_DIR',str(Path(__file__).resolve().parent))).resolve()
ADULT_ROOT=Path(os.environ.get('ORIGINFALL_ADULT_RIG_ROOT',str(ROOT.parent/'priority_animals'))).resolve()
# body length, leg height, barrel depth, barrel breadth, neck length, neck elevation,
# muzzle length, cranium breadth, cranium height, foot breadth, tail length.
CATALOG={
 'cattle':('PAN-000026','Cattle','CattleCalf','Domestic cattle calf',(.51,.64,.40,.41,.48,.50,.59,.72,.70,.57,.63)),
 'waterbuffalo':('PAN-000027','WaterBuffalo','BuffaloCalf','Domestic water buffalo calf',(.54,.65,.42,.43,.50,.51,.61,.74,.72,.59,.63)),
 'sheep':('PAN-000051','Sheep','Lamb','Domestic sheep lamb',(.50,.59,.41,.45,.48,.50,.59,.72,.72,.54,.70)),
 'domesticgoat':('PAN-000052','DomesticGoat','GoatKid','Domestic goat kid',(.49,.62,.42,.42,.46,.52,.58,.73,.70,.55,.70)),
 'pig':('PAN-000053','Pig','Piglet','Domestic piglet',(.43,.48,.48,.46,.46,.45,.50,.65,.62,.53,.69)),
 'horse':('PAN-000023','Horse','Foal','Domestic horse foal',(.52,.70,.46,.45,.52,.57,.64,.72,.72,.62,.58)),
 'donkey':('PAN-000024','Donkey','DonkeyFoal','Domestic donkey foal',(.53,.68,.46,.45,.53,.58,.62,.76,.75,.62,.65)),
 'dog':('PAN-000049','DomesticDog','Puppy','Domestic dog puppy',(.43,.43,.44,.49,.45,.49,.54,.78,.75,.66,.68)),
 'cat':('PAN-000050','DomesticCat','Kitten','Domestic cat kitten',(.44,.43,.42,.48,.45,.48,.58,.76,.76,.61,.74)),
}
def smooth(v):
 v=max(0.,min(1.,v)); return v*v*(3.-2.*v)
def mix(a,b,t):return a+(b-a)*t
def bounds(vertices):
 return [[min(v[i] for v in vertices),max(v[i] for v in vertices)] for i in range(3)]
def sha(path):
 h=hashlib.sha256()
 with open(path,'rb') as f:
  for b in iter(lambda:f.read(1<<20),b''):h.update(b)
 return h.hexdigest()
def evaluated_bounds(o):
 ev=o.evaluated_get(bpy.context.evaluated_depsgraph_get()); me=ev.to_mesh()
 try:return bounds([ev.matrix_world@v.co for v in me.vertices])
 finally:ev.to_mesh_clear()
def horn_guide(key):
 if key=='cattle':
  return [(.16,-1.29,1.63,.082),(.25,-1.27,1.70,.074),(.36,-1.23,1.78,.062),(.45,-1.20,1.86,.051),(.52,-1.17,1.95,.039),(.55,-1.14,2.04,.030),(.56,-1.11,2.13,.022),(.555,-1.09,2.21,.013),(.54,-1.08,2.27,.004)]
 if key=='waterbuffalo':
  return [(.18,-1.29,1.63,.113),(.31,-1.20,1.64,.112),(.47,-1.12,1.62,.104),(.64,-1.03,1.60,.082),(.77,-.92,1.65,.067),(.87,-.78,1.72,.051),(.93,-.62,1.83,.038),(.96,-.44,1.96,.024),(.94,-.28,2.08,.006)]
 if key=='domesticgoat':
  return [(.083,-1.265,1.750,.044),(.116,-1.235,1.85,.039),(.159,-1.18,1.94,.031),(.190,-1.09,2.03,.023),(.215,-.98,2.10,.014),(.224,-.88,2.13,.003)]
 return []
class JuvenileWarp:
 def __init__(self,key,bones,params):
  self.key=key
  self.length,self.leg,self.depth,self.width,self.neck,self.nheight,self.muzzle,self.hwidth,self.hheight,self.foot,self.tail=params
  self.bones=bones
  self.chest=bones.get('neckA',bones.get('neck'))[0]
  self.head=bones['head'][0]
  self.upper=bones['frontLUpper'][0]
  self.S=self.upper.z/(1.39 if key in ('cattle','waterbuffalo') else 1.39 if key in ('sheep','domesticgoat') else 1.18 if key in ('horse','donkey') else 1.04 if key=='pig' else 1.0)
  self.tailbase=bones.get('tailA',bones.get('tail0'))[0]
  self.horn=[]
  pts=horn_guide(key); cum=0
  for a,b in zip(pts,pts[1:]):
   av=Vector(a[:3]); bv=Vector(b[:3]); length=(bv-av).length
   self.horn.append((av,bv,a[3],b[3],cum,length));cum+=length
  self.hornlen=cum
 def horn_shorten(self,p):
  if not self.horn:return p
  sign=1 if p.x>=0 else -1;v=Vector((abs(p.x),p.y,p.z))/self.S
  if v.x<.055 or v.z<1.50 or v.y>-.10:return p
  best=None
  for a,b,r1,r2,base,len_ in self.horn:
   d=b-a;t=max(0.,min(1.,(v-a).dot(d)/d.length_squared));cl=a+d*t
   radius=mix(r1,r2,t);dist=(v-cl).length; s=base+len_*t
   score=dist/max(.012,radius)
   if best is None or score<best[0]:best=(score,dist,radius,s,cl)
  score,dist,radius,s,cl=best
  cap=radius*1.64+.025
  # Compress arc length monotonically from the attached horn root. Preserve
  # the proximal base; residual tips become short rounded juvenile horn buds.
  hold=.035 if self.key!='domesticgoat' else .019
  new_s=min(s,hold)+max(0.,s-hold)*(.13 if self.key!='domesticgoat' else .16)
  nc=cl
  for a,b,_,_,base,len_ in self.horn:
   if new_s<=base+len_+1e-8:
    nc=a+(b-a)*max(0.,min(1.,(new_s-base)/len_));break
  radial=mix(1.,.55,smooth((s-.012)/.12))
  q=nc+(v-cl)*radial
  w=smooth((cap-dist)/max(.01,cap-radius*1.15))
  q=v.lerp(q,w)
  # Sparse R1 silhouette vertices may be farther from the guide than its
  # anatomical surface radius. An independent broad, continuous cranial
  # projection cap applies to all tiers; remaining tips cannot keep an adult
  # horn silhouette just because LOD decimation skipped nearby samples.
  if self.key=='cattle' and q.y<-.72:
   t=smooth((q.z-1.58)/.12)*smooth((-.72-q.y)/.18)
   if q.z>1.69:q.z=mix(q.z,1.69+(q.z-1.69)*.11,t)
   if q.x>.25:q.x=mix(q.x,.25+(q.x-.25)*.19,t)
  elif self.key=='waterbuffalo' and q.y<-.18:
   t=smooth((q.x-.29)/.12)*smooth((q.z-1.45)/.13)*smooth((-.18-q.y)/.16)
   if q.x>.28:q.x=mix(q.x,.28+(q.x-.28)*.15,t)
   if q.z>1.67:q.z=mix(q.z,1.67+(q.z-1.67)*.12,t)
   if q.y>-1.23:q.y=mix(q.y,-1.23+(q.y+1.23)*.19,t)
  elif self.key=='domesticgoat' and q.y<-.74:
   t=smooth((q.z-1.71)/.10)*smooth((-.74-q.y)/.14)
   if q.z>1.77:q.z=mix(q.z,1.77+(q.z-1.77)*.13,t)
   if q.x>.12:q.x=mix(q.x,.12+(q.x-.12)*.24,t)
   if q.y>-1.25:q.y=mix(q.y,-1.25+(q.y+1.25)*.23,t)
  return Vector((sign*q.x,q.y,q.z))*self.S
 def basez(self,z):
  # Long slender limbs under a much shallower juvenile barrel.
  pivot=self.upper.z*.69
  return z*self.leg if z<=pivot else pivot*self.leg+(z-pivot)*self.depth
 def blend_head(self,p):
  reach=max(.025,self.chest.y-self.head.y)
  f=smooth((self.chest.y-p.y-.18*reach)/(.80*reach))
  h=smooth((p.z-self.upper.z*.52)/(self.upper.z*.35))
  return f*h
 def ymap(self,y):
  # Rest skeleton uses exactly the same continuous piecewise transform.
  c=self.chest.y; h=self.head.y
  if y>=c: return y*self.length
  if y>=h:return c*self.length+(y-c)*self.neck
  return c*self.length+(h-c)*self.neck+(y-h)*self.muzzle
 def __call__(self,point,with_horns=True):
  p=Vector(point)
  if with_horns:p=self.horn_shorten(p)
  if self.key=='domesticgoat':
   v=p/self.S
   # Compress chin beard only, preserving the throat and lower muzzle.
   w=smooth((-1.23-v.y)/.10)*smooth((.13-abs(v.x))/.075)*smooth((1.42-v.z)/.12)
   if v.z<1.42:p.z=mix(p.z,self.S*(1.42+(v.z-1.42)*.19),w)
  # Shorter infant tail, continuous on the rear silhouette and skeletal tail.
  tw=smooth((p.y-self.tailbase.y)/(max(.015,self.upper.z*.15)))
  if tw>0:
   p.y=mix(p.y,self.tailbase.y+(p.y-self.tailbase.y)*self.tail,tw)
   p.z=mix(p.z,self.tailbase.z+(p.z-self.tailbase.z)*self.tail,tw)
  hw=self.blend_head(p)
  x=p.x*mix(self.width,self.hwidth,hw)
  y=self.ymap(p.y)
  base=self.basez(p.z)
  head_origin=self.basez(self.upper.z)+(self.head.z-self.upper.z)*self.nheight
  z=mix(base,head_origin+(p.z-self.head.z)*self.hheight,hw)
  # Enlarged infant feet/hoof pads relative to narrowed body. Keep joint centers
  # on the same transformed skeletal axis rather than widening the stance.
  if p.z<self.upper.z*.48:
   side='L' if p.x>=0 else 'R'
   prefix=('front' if p.y<0 else 'hind')+side
   b=self.bones.get(prefix+'Paw')
   if b:
    center=b[0].x; q=center*self.width+(p.x-center)*self.foot
    fw=smooth((self.upper.z*.48-p.z)/(self.upper.z*.37))
    x=mix(x,q,fw)
  return Vector((x,y,z))
def render(o,filename,focus='side',transparent=False):
 scene=bpy.context.scene
 # temporary lights, camera and floor. Authoring blend is saved before rendering.
 for ob in scene.objects:
  if ob.type=='MESH':ob.hide_render=(ob!=o);ob.hide_set(ob!=o)
 b=evaluated_bounds(o);center=Vector(((b[0][0]+b[0][1])/2,(b[1][0]+b[1][1])/2,(b[2][0]+b[2][1])/2))
 span=max(b[1][1]-b[1][0],b[2][1]-b[2][0],.1)
 scene.world.use_nodes=True;scene.world.node_tree.nodes['Background'].inputs[0].default_value=(.51,.61,.73,1);scene.world.node_tree.nodes['Background'].inputs[1].default_value=.75
 # choose same deterministic camera style, close fit to actual juvenile geometry
 loc=center+Vector((2.8,-2.4,1.45))*span if focus=='side' else center+Vector((2.0,-3.7,1.7))*span
 bpy.ops.object.camera_add(location=loc);cam=bpy.context.object;cam.data.type='ORTHO';cam.data.ortho_scale=span*1.22;cam.rotation_euler=(center-cam.location).to_track_quat('-Z','Y').to_euler();scene.camera=cam
 ground=None
 if not transparent:
  bpy.ops.mesh.primitive_plane_add(size=span*35,location=(0,0,b[2][0]-.004));ground=bpy.context.object
  m=bpy.data.materials.new('Juvenile QA ground');m.diffuse_color=(.22,.25,.21,1);ground.data.materials.append(m)
 lights=[]
 for direction,watts,size in [((1.4,-1.8,2.8),360,1.8),((-1.4,.8,2.0),180,1.4)]:
  bpy.ops.object.light_add(type='AREA',location=center+Vector(direction)*span);light=bpy.context.object
  light.data.energy=watts*span*span;light.data.size=size*span;light.rotation_euler=(center-light.location).to_track_quat('-Z','Y').to_euler();lights.append(light)
 scene.render.engine='CYCLES';scene.cycles.samples=14;scene.cycles.use_denoising=False
 scene.render.resolution_x=384 if not transparent else 192;scene.render.resolution_y=320 if not transparent else 192;scene.render.resolution_percentage=100
 scene.render.film_transparent=transparent;scene.render.image_settings.file_format='PNG';scene.view_settings.view_transform='AgX'
 scene.render.filepath=str(filename);bpy.ops.render.render(write_still=True)
 for ob in [cam]+lights+([ground] if ground else []):bpy.data.objects.remove(ob,do_unlink=True)
def build(key):
 adult,title,stem,label,params=CATALOG[key]; aid='JUV-'+adult
 source=ADULT_ROOT/key/'rigged'/(title+'_rigged.blend')
 target=ROOT/'sources'/(stem+'_RIGGED.blend');runtime=ROOT/'delivery'/'assets'/'runtime'/'fauna';report=ROOT/'reports'/key;renders=ROOT/'renders'/key
 for d in [target.parent,runtime,report,renders]:d.mkdir(parents=True,exist_ok=True)
 bpy.ops.wm.open_mainfile(filepath=str(source));scene=bpy.context.scene;scene.render.fps=24
 rig=bpy.data.objects[adult+'_RIG'];meshes=[bpy.data.objects[adult+'_'+s] for s in ('MASTER','HQ','R0','R1')];body=meshes[2]
 for tr in rig.animation_data.nla_tracks:tr.mute=True
 rig.animation_data.action=None
 for b in rig.pose.bones:b.rotation_mode='XYZ';b.rotation_euler=(0,0,0);b.location=(0,0,0);b.scale=(1,1,1)
 scene.frame_set(1);bpy.context.view_layer.update()
 original_mesh_bounds={o.name.rsplit('_',1)[1]:bounds([v.co.copy() for v in o.data.vertices]) for o in meshes}
 old_basis={b.name:b.matrix_local.to_quaternion() for b in rig.data.bones}
 old_bones={b.name:(b.head_local.copy(),b.tail_local.copy()) for b in rig.data.bones}
 old_parents={b.name:b.parent.name if b.parent else None for b in rig.data.bones}
 old_actions={}
 # Read existing actions as numerical key samples; never modify adult copies on disk.
 for action in list(bpy.data.actions):
  frames=sorted({float(k.co.x) for fc in action.fcurves for k in fc.keyframe_points})
  if not frames:continue
  fc_map={(fc.data_path,fc.array_index):fc for fc in action.fcurves}
  samples=[]
  for frame in frames:
   values={}
   for name in old_bones:
    path='pose.bones["'+name+'"]'
    def get(prop,i,default): 
     f=fc_map.get((path+'.'+prop,i));return f.evaluate(frame) if f is not None else default
    e=Euler(tuple(get('rotation_euler',i,0.) for i in range(3)),'XYZ').to_quaternion()
    t=Vector(tuple(get('location',i,0.) for i in range(3)))
    values[name]=(e,t)
   samples.append((frame,values))
  old_actions[action.name]=samples
 assert len(old_actions)>=12 and 'walk' in old_actions and 'idle' in old_actions
 warp=JuvenileWarp(key,old_bones,params)
 # Build same mesh topology, UVs, texture atlases & skin weights, with completely
 # different, nonuniform juvenile vertex coordinates.
 for o in meshes:
  o.hide_set(False)
  for v in o.data.vertices:v.co=warp(v.co)
  o.data.update()
  o.name=aid+'_'+o.name.rsplit('_',1)[1];o['asset_id']=aid;o['adult_asset_id']=adult;o['age_stage']='juvenile'
 # Align ground across all LODs using the R0 reference (actual foot elevation).
 minz=min(v.co.z for v in body.data.vertices); ground_shift=.004-minz
 for o in meshes:
  for v in o.data.vertices:v.co.z+=ground_shift
  o.data.update()
 def W(v):
  r=warp(v,False);r.z+=ground_shift;return r
 bpy.ops.object.select_all(action='DESELECT');rig.hide_set(False);rig.select_set(True);bpy.context.view_layer.objects.active=rig
 bpy.ops.object.mode_set(mode='EDIT')
 for b in rig.data.edit_bones:
  name=b.name;oldh,oldt=old_bones[name];b.use_connect=False;b.head=W(oldh);b.tail=W(oldt)
  old_z=old_basis[name]@Vector((0,0,1))
  b.align_roll(old_z)
 bpy.ops.object.mode_set(mode='OBJECT')
 new_basis={b.name:b.matrix_local.to_quaternion() for b in rig.data.bones}
 assert {b.name:b.parent.name if b.parent else None for b in rig.data.bones}==old_parents
 rig.name=aid+'_RIG';rig['asset_id']=aid;rig['adult_asset_id']=adult;rig['age_stage']='juvenile';rig['variant_display_name']=label
 for tr in list(rig.animation_data.nla_tracks):rig.animation_data.nla_tracks.remove(tr)
 for a in list(bpy.data.actions):bpy.data.actions.remove(a)
 for b in rig.pose.bones:b.rotation_mode='QUATERNION';b.rotation_quaternion=(1,0,0,0);b.location=(0,0,0)
 for o in meshes:o.hide_set(o!=body);o.hide_render=o!=body
 # Root-local translation is mapped using the juvenile scales. Rotation hinge
 # vectors are conjugated through old/new bone rest frames.
 pose_report={}
 for name,samples in old_actions.items():
  act=bpy.data.actions.new(name);rig.animation_data.action=act
  prev={}; heights=[];max_step=0
  for frame,values in samples:
   for bn,b in rig.pose.bones.items():
    oq,ol=values[bn];r0=old_basis[bn];r1=new_basis[bn];q=r1.inverted()@r0@oq@r0.inverted()@r1
    if bn in prev and q.dot(prev[bn])<0:q.negate()
    prev[bn]=q.copy();b.rotation_quaternion=q
    world=r0@ol;world=Vector((world.x*warp.width,world.y*warp.length,world.z*warp.leg));b.location=r1.inverted()@world
    b.keyframe_insert('rotation_quaternion',frame=frame,group=bn);b.keyframe_insert('location',frame=frame,group=bn)
   scene.frame_set(int(frame),subframe=frame-int(frame));bpy.context.view_layer.update()
   bb=evaluated_bounds(body);delta=.004-bb[2][0]
   if name in ('leap','pounce'):delta=max(0.,delta)
   rb=rig.pose.bones['root'];rb.location+=new_basis['root'].inverted()@Vector((0,0,delta));rb.keyframe_insert('location',frame=frame,group='root')
   bpy.context.view_layer.update();bb=evaluated_bounds(body);heights.append(bb[2][0]);max_step=max(max_step,abs(delta))
  for fc in act.fcurves:
   for k in fc.keyframe_points:k.interpolation='LINEAR'
  track=rig.animation_data.nla_tracks.new();track.name=name;track.strips.new(name,int(samples[0][0]),act);track.mute=True;rig.animation_data.action=None
  pose_report[name]={'frames':len(samples),'minimum_ground_z':min(heights),'maximum_ground_z':max(heights),'largest_root_adjustment':max_step}
 for b in rig.pose.bones:b.rotation_quaternion=(1,0,0,0);b.location=(0,0,0)
 scene.frame_set(1);bpy.context.view_layer.update()
 for o in meshes:o.hide_render=not o.name.endswith('_MASTER');o.hide_set(o.hide_render)
 bpy.ops.wm.save_as_mainfile(filepath=str(target),compress=True)
 # Exact skin-compatible independent mobile meshes; HQ remains editable in source.
 for tr in rig.animation_data.nla_tracks:tr.mute=False
 bpy.ops.object.select_all(action='DESELECT')
 for o in meshes:
  visible=o.name.endswith('_R0') or o.name.endswith('_R1');o.hide_set(not visible);o.hide_render=not visible;o.select_set(visible)
 rig.select_set(True);bpy.context.view_layer.objects.active=rig
 glb=runtime/(stem+'_mobile.glb')
 bpy.ops.export_scene.gltf(filepath=str(glb),export_format='GLB',use_selection=True,export_yup=True,export_texcoords=True,export_normals=True,export_materials='EXPORT',export_animations=True,export_animation_mode='NLA_TRACKS',export_skins=True,export_cameras=False)
 for tr in rig.animation_data.nla_tracks:tr.mute=True
 rig.animation_data.action=None
 for b in rig.pose.bones:b.rotation_quaternion=(1,0,0,0);b.location=(0,0,0)
 scene.frame_set(1);bpy.context.view_layer.update()
 # Preserve evidence of bounds and nonuniform proportions for every source tier.
 result={'variant_id':aid,'adult_id':adult,'name':label,'source':str(source),'source_sha256':sha(source),
  'source_variant_blend':str(target),'source_variant_sha256':sha(target),'runtime_path':'assets/runtime/fauna/'+glb.name,'glb_sha256':sha(glb),
  'anatomical_parameters':dict(zip(['body_length','leg_height','barrel_depth','barrel_breadth','neck_length','neck_elevation','muzzle_length','cranium_breadth','cranium_height','paw_breadth','tail_length'],params)),
  'adult_bounds':original_mesh_bounds,'juvenile_bounds':{o.name.rsplit('_',1)[1]:bounds([v.co.copy() for v in o.data.vertices]) for o in meshes},
  'bone_names':list(old_bones),'bone_parents':old_parents,'clips':pose_report,'source_textures':'Original packed coat/normal atlases; no external art.',
  'scope':'Juvenile-specific static anatomy and inherited retargeted clips; age-specific nursing/feeding behavior belongs to simulation; physical Android FPS not measured.'}
 (report/'authoring.json').write_text(json.dumps(result,indent=2))
 print('JUVENILE_EXPORT_OK',key,aid,glb,flush=True)
 render(body,renders/'R0_side.png','side')
 render(body,renders/'R0_front.png','front')
 render(meshes[3],renders/'R1_side.png','side')
 icon=ROOT/'delivery'/'assets'/'runtime'/'map_icons'/(stem+'_map.png');icon.parent.mkdir(parents=True,exist_ok=True)
 render(body,icon,'side',True)
 # A moving gait sample to catch skin tears after rest-pose retarget.
 rig.animation_data.action=bpy.data.actions['walk'];scene.frame_set(13)
 render(body,renders/'walk_13.png','side')
 print('JUVENILE_RENDER_OK',key,flush=True)

if __name__=='__main__':
 keys=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else list(CATALOG)
 for key in keys:build(key)

