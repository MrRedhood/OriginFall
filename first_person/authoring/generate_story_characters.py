"""OriginFall experimental first-person character authoring. CC0 source asset data via MPFB.
Run in Blender 4.3.2 with the pinned MPFB checkout and verified system zip extracted.
All output is clothed, with irreversible geometry masks on hidden skin. No explicit content.
"""
import bpy, os, math, json, sys, addon_utils, gzip, bmesh
from pathlib import Path
from mathutils import Vector, Quaternion
from PIL import Image, ImageDraw, ImageFilter
import numpy as np
from importlib import import_module
ROOT=Path(__file__).resolve().parent
PACK=ROOT/"system_assets"
OUT=ROOT/"characters"; OUT.mkdir(exist_ok=True)
TEX=OUT/"textures"; TEX.mkdir(exist_ok=True)
repo=bpy.context.preferences.extensions.repos.get("User Default")
repo.use_custom_directory=True; repo.custom_directory=str(ROOT/"blender_user/extensions/user_default")
addon_utils.enable("bl_ext."+repo.module+".mpfb",default_set=True,persistent=False)
pkg="bl_ext."+repo.module+".mpfb"
def svc(n): return getattr(import_module(pkg+".services."+n.lower()),n)
H,T,E,L=map(svc,("HumanService","TargetService","ExportService","LocationService"))
bpy.context.preferences.addons[pkg].preferences.mpfb_second_root=str(PACK)
L.update_second_root()
TARG=ROOT/"mpfb2/src/mpfb/data/targets"
PRESETS={
 "OM": {"gender":1.0,"adult":18,"muscle":.72,"weight":.43,"height":.75,"proportions":.56,"race":{"asian":.55,"caucasian":.32,"african":.13},"skin":"young_asian_male","hair":"short01","brow":"eyebrow003",
 "face":[("head/head-rectangular",.28),("chin/chin-width-incr",.18),("nose/nose-scale-horiz-decr",.14),("cheek/l-cheek-bones-incr",.16),("cheek/r-cheek-bones-incr",.16)]},
 "F24":{"gender":0.0,"adult":24,"muscle":.48,"weight":.62,"height":.56,"proportions":.53,"race":{"asian":.50,"caucasian":.40,"african":.10},"skin":"young_asian_female","hair":"long01","brow":"eyebrow006","face":[("head/head-oval",.38),("chin/chin-width-decr",.16),("nose/nose-point-up",.12),("cheek/l-cheek-volume-incr",.16),("cheek/r-cheek-volume-incr",.16)]},
 "F28":{"gender":0.0,"adult":28,"muscle":.54,"weight":.66,"height":.62,"proportions":.55,"race":{"asian":.47,"caucasian":.22,"african":.31},"skin":"young_african_female","hair":"braid01","brow":"eyebrow011","face":[("head/head-diamond",.30),("chin/chin-prominent-incr",.16),("nose/nose-scale-horiz-incr",.12),("cheek/l-cheek-bones-incr",.23),("cheek/r-cheek-bones-incr",.23)]}
}
def path(cat,name,ext): return next((PACK/cat).rglob(name+ext))
def set_tex(obj,source):
 mat=obj.data.materials[0]; nt=mat.node_tree
 im=bpy.data.images.load(str(source),check_existing=True)
 for n in nt.nodes:
  if n.type=='TEX_IMAGE' and (n.name=="DiffuseTexture" or n.name=="AlphaMapTexture"):
   n.image=im
 return mat
def mod_texture(src,dst,kind):
 if dst.exists(): return dst
 im=Image.open(src).convert("RGBA"); arr=np.asarray(im).astype(np.float32); rgb=arr[:,:,:3]
 gray=rgb@np.array([.25,.60,.15])
 if "female_casualsuit01" in src.name:
  # Replace the CC0 source logo with clean fabric sampled from the same texture.
  h,w=gray.shape; y,x=np.indices((h,w)); blend=np.clip((.092*w-np.hypot(x-.792*w,y-.233*h))/(.015*w),0,1)
  shifted=np.roll(rgb,int(.49*w),axis=1);rgb[:]=rgb*(1-blend[:,:,None])+shifted*blend[:,:,None]
  gray=rgb@np.array([.25,.60,.15])
 yy,xx=np.indices(gray.shape)
 if kind=="om_suit":
  w,h=im.size
  shirt=((xx<w*.355)&(yy>h*.315))|((xx>w*.71)&(yy>h*.205))
  white=np.clip(177+(gray-60)*1.45,45,247)
  black=np.clip(12+gray*.29,7,85)
  val=np.where(shirt,white,black)
  rgb[:]=np.stack((val*1.01,val,val*.985),axis=-1)
 elif kind=="eye_om":
  # Texture's first iris center, radius sampled directly from the licensed source.
  w,h=im.size;rr=np.hypot((xx/w-.706)*w,(yy/h-.299)*h)
  zone=rr<w*.119
  v=np.sqrt(np.clip(gray/255,0,1))*255
  red=np.stack((np.minimum(245,v*1.35),v*.19,v*.18),axis=-1)
  pupil=rr<w*.035
  rgb[zone&~pupil]=red[zone&~pupil]
 elif kind=="eye_dark":
  w,h=im.size; zone=(np.hypot((xx/w-.706)*w,(yy/h-.299)*h)<w*.119)|(np.hypot((xx/w-.293)*w,(yy/h-.700)*h)<w*.119)
  rgb[zone]*=.38
 elif kind=="hair_black":
  rgb[:]=np.stack((gray*.49,gray*.46,gray*.43),axis=-1)
 elif kind=="hair_brown":
  rgb[:]=np.stack((gray*.88,gray*.70,gray*.55),axis=-1)
 elif kind in ("f24_suit","f28_suit"):
  # Avoid the source branding in derivative outfits; mute blue fabric, retain denim.
  blue=(rgb[:,:,2]>rgb[:,:,0]*1.12)&(rgb[:,:,2]>rgb[:,:,1]*1.04)
  color=(.58,.82,.76) if kind=="f24_suit" else (.67,.55,.53)
  rgb[blue]=np.stack((gray*color[0],gray*color[1],gray*color[2]),axis=-1)[blue]
 Image.fromarray(np.clip(arr,0,255).astype(np.uint8),"RGBA").save(dst)
 return dst
def skin_visible_only(obj,src,dst):
 # Rasterize only actual retained UV faces (not masked body parts), pad edges for mip filtering.
 im=Image.open(src).convert("RGB"); w,h=im.size
 mask=Image.new("L",(w,h)); draw=ImageDraw.Draw(mask)
 uv=obj.data.uv_layers.active.data
 for p in obj.data.polygons:
  pts=[(round(float(uv[i].uv.x)*(w-1)),round((1-float(uv[i].uv.y))*(h-1))) for i in p.loop_indices]
  draw.polygon(pts,fill=255)
 mask=mask.filter(ImageFilter.MaxFilter(17))
 im=Image.composite(im,Image.new("RGB",(w,h),(153,116,103)),mask);im.save(dst,quality=94)
 return dst
def material(name,c,rough=.4,metal=0):
 m=bpy.data.materials.new(name);m.use_nodes=True;p=m.node_tree.nodes.get("Principled BSDF")
 p.inputs["Base Color"].default_value=(*c,1);p.inputs["Roughness"].default_value=rough;p.inputs["Metallic"].default_value=metal
 return m
def curve_mesh(name,points,radius,mat,rig,closed=False):
 c=bpy.data.curves.new(name,'CURVE');c.dimensions='3D';c.bevel_depth=radius;c.bevel_resolution=3
 spl=c.splines.new('POLY');spl.points.add(len(points)-1)
 for p,xyz in zip(spl.points,points):p.co=(*xyz,1)
 spl.use_cyclic_u=closed
 o=bpy.data.objects.new(name,c);bpy.context.collection.objects.link(o);o.data.materials.append(mat)
 bpy.ops.object.select_all(action="DESELECT");bpy.context.view_layer.objects.active=o;o.select_set(True)
 bpy.ops.object.convert(target='MESH');o=bpy.context.object;o.select_set(False)
 o.parent=rig
 vg=o.vertex_groups.new(name="head");vg.add(list(range(len(o.data.vertices))),1.0,"REPLACE")
 a=o.modifiers.new("Character rig","ARMATURE");a.object=rig
 return o
def goggles(eyes,rig,ident):
 bpy.context.view_layer.update()
 vs=[v.co.copy() for v in eyes.data.vertices]
 centers=[sum((v for v in vs if v.x*s>0),Vector((0,0,0)))/len([v for v in vs if v.x*s>0]) for s in (-1,1)]
 mat=material(ident+"_goggle_frame",(.012,.018,.024),.26,.56)
 pad=material(ident+"_goggle_pad",(.035,.04,.045),.64,0)
 made=[]
 lensmat=material(ident+"_clear_lenses",(.72,.88,.96),.09,0)
 lensbsdf=lensmat.node_tree.nodes.get("Principled BSDF");lensbsdf.inputs["Alpha"].default_value=.018;lensbsdf.inputs["Specular IOR Level"].default_value=.36
 lensmat.surface_render_method="DITHERED"
 for c in centers:
  rx=max(.018,abs(c.x)*.77); rz=rx*.70
  y=min(v.y for v in vs)-rx*.65
  pts=[(c.x+rx*math.cos(t),y+.003*math.cos(t)**2,c.z+rz*math.sin(t)) for t in np.linspace(0,2*math.pi,48,endpoint=False)]
  made.append(curve_mesh(ident+"_goggle_rim",pts,rx*.115,mat,rig,True))
  lv=[(c.x,y-.002,c.z)]+[(c.x+rx*.93*math.cos(t),y+.003*math.cos(t)**2,c.z+rz*.93*math.sin(t)) for t in np.linspace(0,2*math.pi,48,endpoint=False)]
  lf=[(0,1+i,1+(i+1)%48) for i in range(48)]
  mesh=bpy.data.meshes.new(ident+"_lens_mesh");mesh.from_pydata(lv,[],lf);mesh.update()
  lo=bpy.data.objects.new(ident+"_clear_lens",mesh);bpy.context.collection.objects.link(lo);lo.data.materials.append(lensmat);lo.parent=rig
  g=lo.vertex_groups.new(name="head");g.add(list(range(len(lv))),1.0,"REPLACE");a=lo.modifiers.new("Character rig","ARMATURE");a.object=rig
  made.append(lo)
  side=1 if c.x>0 else -1
  made.append(curve_mesh(ident+"_temple",[(c.x+side*rx,y,c.z),(side*rx*2.4,y+.035,c.z+.006),(side*rx*2.3,y+.085,c.z-.008)],rx*.11,pad,rig))
 left,right=centers; gap=abs(right.x-left.x)
 made.append(curve_mesh(ident+"_bridge",[(left.x+gap*.35,min(v.y for v in vs)-.021,left.z),(0,min(v.y for v in vs)-.027,left.z+.006),(right.x-gap*.35,min(v.y for v in vs)-.021,right.z)],gap*.033,mat,rig))
 return made
def add_master_hair_groom(hair,rig,ident,identity):
 # Master-only fine strands over actual licensed hair-card geometry.
 # Geometry follows each visible UV-textured card, without including it in mobile export.
 mesh=hair.data;mesh.calc_loop_triangles();uv=mesh.uv_layers.active.data
 im=next(n.image for n in hair.data.materials[0].node_tree.nodes if n.type=="TEX_IMAGE" and n.name=="DiffuseTexture")
 pixels=np.array(Image.open(bpy.path.abspath(im.filepath)).convert("RGBA"))
 h,w=pixels.shape[:2];rng=np.random.default_rng({"OM":824,"F24":214,"F28":282}[identity])
 triangles=list(mesh.loop_triangles);areas=np.array([max(t.area,1e-12) for t in triangles]);areas/=areas.sum()
 c=bpy.data.curves.new(ident+"_MasterHairFibers","CURVE");c.dimensions="3D";c.resolution_u=1;c.bevel_depth=.000065;c.bevel_resolution=0
 mats=[material(ident+"_fiber_"+str(i),tuple(np.array((.032,.017,.010) if identity=="F24" else (.010,.009,.008))*(.72+i*.22)),.61) for i in range(4)]
 for m in mats:c.materials.append(m)
 count=0
 for choice in rng.choice(len(triangles),size=5500,replace=True,p=areas):
  tri=triangles[int(choice)];a,b,d=[mesh.vertices[i].co.copy() for i in tri.vertices]
  r=np.sort(rng.random(2));ww=[r[0],r[1]-r[0],1-r[1]]
  tex=sum((uv[i].uv*float(x) for i,x in zip(tri.loops,ww)),Vector((0,0)))
  rgba=pixels[min(h-1,max(0,int((1-tex.y)*(h-1)))),min(w-1,max(0,int(tex.x*(w-1))))]
  if rgba[3]<210:continue
  p=a*float(ww[0])+b*float(ww[1])+d*float(ww[2])
  # Follow a local tangent dominated by the projected downward/backward direction.
  n=(b-a).cross(d-a)
  if n.length_squared<1e-12:continue
  n.normalize()
  bias=Vector((0,.18,-1)) if identity!="OM" else Vector((.16,.75,.38))
  tangent=bias-n*bias.dot(n)
  if tangent.length_squared<1e-10:tangent=b-a
  tangent.normalize();length=float(rng.uniform(.0025,.0065) if identity=="OM" else rng.uniform(.003,.010))
  sp=c.splines.new("POLY");sp.points.add(3);sp.material_index=int(rng.integers(0,4))
  for i,q in enumerate(sp.points):
   t=i/3;co=p+t*tangent*length+n*(.00012+.00022*math.sin(math.pi*t));q.co=(*co,1)
  count+=1
 o=bpy.data.objects.new(ident+"_MasterHairFibers",c);bpy.context.collection.objects.link(o);o["source_only"]=True;o["hair_strands"]=count
 bpy.context.view_layer.update();world=o.matrix_world.copy();o.parent=rig;o.parent_type="BONE";o.parent_bone="head";o.matrix_world=world
 return count
def set_rot(rig,name,axis,deg):
 b=rig.pose.bones[name];q=b.bone.matrix_local.to_quaternion()
 b.rotation_mode='QUATERNION';b.rotation_quaternion=q.inverted()@Quaternion(axis,math.radians(deg))@q
def pose(rig,typ,phase):
 for b in rig.pose.bones:
  b.rotation_mode='QUATERNION';b.rotation_quaternion=Quaternion();b.location=(0,0,0)
 # Lower arms into natural relaxed stance; motion is an authored first pass.
 for s,sign in [('l',1),('r',-1)]:
  set_rot(rig,"upperarm_"+s,(0,1,0),sign*30)
  set_rot(rig,"lowerarm_"+s,(1,0,0),22)
 swing=math.sin(phase)
 if typ in ("Walk","Run"):
  amp=24 if typ=="Walk" else 42
  for s,sign in [('l',1),('r',-1)]:
   set_rot(rig,"thigh_"+s,(1,0,0),sign*swing*amp)
   set_rot(rig,"calf_"+s,(1,0,0),max(0,-sign*swing)*(34 if typ=="Walk" else 65))
   set_rot(rig,"foot_"+s,(1,0,0),-sign*swing*10)
   # composite lowering + swing, in arm-local basis
   b=rig.pose.bones["upperarm_"+s];q=b.bone.matrix_local.to_quaternion()
   b.rotation_quaternion=q.inverted()@Quaternion((1,0,0),math.radians(-sign*swing*amp*.75))@Quaternion((0,1,0),math.radians(sign*30))@q
  set_rot(rig,"spine_02",(0,0,1),swing*4)
 elif typ=="Wave":
  set_rot(rig,"upperarm_r",(0,1,0),-55)
  set_rot(rig,"lowerarm_r",(0,1,0),70+15*swing)
 elif typ=="Idle":
  set_rot(rig,"spine_02",(1,0,0),swing*1.2)
  set_rot(rig,"head",(0,0,1),swing*2)
def animations(rig,ident):
 for name,duration in (("Idle",72),("Walk",32),("Run",24),("Wave",60)):
  action=bpy.data.actions.new(ident+"_"+name);rig.animation_data_create();rig.animation_data.action=action
  for frame in range(1,duration+2,4):
   phase=(frame-1)/duration*2*math.pi;pose(rig,name,phase)
   for b in rig.pose.bones:
    b.keyframe_insert(data_path="rotation_quaternion",frame=frame,group=b.name)
   rig.pose.bones["Root"].keyframe_insert(data_path="location",frame=frame)
  # exact loop closing key
  pose(rig,name,0)
  for b in rig.pose.bones: b.keyframe_insert(data_path="rotation_quaternion",frame=duration+1,group=b.name)
  rig.pose.bones["Root"].keyframe_insert(data_path="location",frame=duration+1)
  action.use_fake_user=True
  rig.animation_data.action=None
  tr=rig.animation_data.nla_tracks.new();tr.name=name
  tr.strips.new(name,int(action.frame_range[0]),action);tr.mute=True
 pose(rig,"Idle",0)
def facial_keys(b):
 # Add five independently adjustable expressions using bundled CC0 face target deltas.
 keys={"Smile":{"mouth-corner-puller":.72,"mouth-upward-retraction":.36},
       "Anger":{"eyebrows-left-down":.65,"eyebrows-right-down":.65,"mouth-compression":.5},
       "Sadness":{"eyebrows-left-inner-up":.60,"eyebrows-right-inner-up":.60,"mouth-depression":.52},
       "Blink":{"eye-left-closure":.92,"eye-right-closure":.92},
       "MouthOpen":{"mouth-open":.55}}
 if b.data.shape_keys is None:b.shape_key_add(name="Basis")
 for key,parts in keys.items():
  temps=[]
  for unit,w in parts.items():
   temp=T.load_target(b,str(TARG/"expression/units/asian"/(unit+".target.gz")),weight=w,name="_tmp_"+unit)
   temps.append(temp)
  sk=b.shape_key_add(name=key,from_mix=True)
  for t in temps:b.shape_key_remove(t)
  sk.value=0
 return list(keys)
def clear():
 bpy.ops.object.select_all(action="SELECT");bpy.ops.object.delete(use_global=False)
 for datablocks in (bpy.data.meshes,bpy.data.armatures,bpy.data.materials,bpy.data.curves,bpy.data.actions,bpy.data.images):
  for d in list(datablocks):
   if d.users==0:datablocks.remove(d)
def create(identity,stage):
 clear();p=PRESETS[identity];age={"C":8,"T":15,"A":p["adult"]}[stage];ident="OFST-"+identity+"-"+stage
 m=T.get_default_macro_info_dict()
 m.update(gender=p["gender"],age=(age-1)/48 if age<25 else .5+(age-25)/130,
          muscle=p["muscle"] if stage=="A" else .5,
          weight=p["weight"] if stage=="A" else .49,
          height=p["height"] if stage=="A" else .55,
          proportions=p["proportions"] if stage=="A" else .5)
 m["race"]=p["race"]
 if stage=="A" and identity!="OM":m.update(cupsize=.69 if identity=="F24" else .75)
 b=H.create_human(macro_detail_dict=m);b.name=ident+"_Skin";b["story_age"]=age;b["story_id"]=ident
 for name,w in p["face"]:
  f=TARG/(name+".target.gz")
  if f.exists():T.load_target(b,str(f),weight=w*(.73 if stage=="C" else .88 if stage=="T" else 1))
 if stage=="C":
  for target,w in [("head/head-round",.19),("chin/chin-height-decr",.12),("cheek/l-cheek-volume-incr",.16),("cheek/r-cheek-volume-incr",.16)]:
   T.load_target(b,str(TARG/(target+".target.gz")),weight=w)
 rig=H.add_builtin_rig(b,"game_engine");rig.name=ident+"_Rig";rig["story_age"]=age
 raw_skin=path("skins",p["skin"],".mhmat");H.set_character_skin(str(raw_skin),b,skin_type="GAMEENGINE")
 def add(cat,name,kind):return H.add_mhclo_asset(str(path(cat,name,".mhclo")),b,asset_type=kind,material_type="GAMEENGINE",subdiv_levels=1)
 eye=add("eyes","high-poly","Eyes");eye.name=ident+"_Eyes"
 eye_key="blue" if identity=="OM" else "brown"
 eye_src=PACK/"eyes/materials"/(eye_key+"_eye.png")
 set_tex(eye,mod_texture(eye_src,TEX/("om_heterochromia.png" if identity=="OM" else "dark_irises.png"),"eye_om" if identity=="OM" else "eye_dark"))
 for label,cat,fn in [("Eyebrows","eyebrows",p["brow"]),("Eyelashes","eyelashes","eyelashes01"),("Teeth","teeth","teeth_base")]:
  a=add(cat,fn,label);a.name=ident+"_"+label
 hair_name=p["hair"] if stage!="C" or identity=="OM" else ("ponytail01" if identity=="F24" else "braid01")
 hair=add("hair",hair_name,"Hair");hair.name=ident+"_Hair"
 hsrc=path("hair",hair_name+"_diffuse",".png")
 hairmat=set_tex(hair,mod_texture(hsrc,TEX/(identity+"_"+hair_name+".png"),"hair_brown" if identity=="F24" else "hair_black"))
 hairbsdf=hairmat.node_tree.nodes.get("Principled BSDF");hairbsdf.inputs["Roughness"].default_value=.72;hairbsdf.inputs["Specular IOR Level"].default_value=.12
 # Collared outfit includes footwear. Child and teen wardrobe stays fully covered.
 suit_name="male_casualsuit01" if identity=="OM" else (("female_casualsuit01" if identity=="F24" else "female_elegantsuit01") if stage=="A" else "male_casualsuit01")
 suit=add("clothes",suit_name,"Clothes");suit.name=ident+"_Wardrobe"
 ss=path("clothes",suit_name+"_diffuse",".png")
 set_tex(suit,mod_texture(ss,TEX/(identity+"_"+suit_name+"_v2.png"),"om_suit" if identity=="OM" else "f24_suit" if identity=="F24" else "f28_suit"))
 # MakeFemale casual suit may have no shoes. Use separate flats for female adult only.
 shoes=add("clothes","shoes04","Clothes");shoes.name=ident+"_Shoes"
 # Keep shoes and short sock cuff, avoiding long sock geometry poking through trousers.
 if not (identity=="F28" and stage=="A"):
  ankle=rig.data.bones["foot_l"].head_local.z
  bm=bmesh.new();bm.from_mesh(shoes.data)
  remove=[v for v in bm.verts if v.co.z>ankle+.045]
  if remove:bmesh.ops.delete(bm,geom=remove,context="VERTS")
  bm.to_mesh(shoes.data);bm.free();shoes.data.update()
 T.bake_targets(b)
 # For the younger versions retain only head, neck and hands; remove covered
 # torso and pelvis permanently, in addition to all fitted garment masks.
 if stage!="A":
  neck=rig.data.bones["neck_01"].head_local.z
  wrist=abs(rig.data.bones["hand_l"].head_local.x)
  # Keep only the non-intimate upper neck/collar region plus hands.
  # The open collar extends below the skeleton neck joint, so scale this
  # allowance with height; the fitted garment mask still hides covered skin.
  collar_floor=neck-.12*rig.data.bones["head"].tail_local.z
  keep=[v.index for v in b.data.vertices if v.co.z>=collar_floor or abs(v.co.x)>=wrist*.93]
  group=b.vertex_groups.new(name="VisibleMinorSkinOnly");group.add(keep,1.0,"REPLACE")
  mm=b.modifiers.new("Age-appropriate exposed skin only","MASK");mm.vertex_group=group.name
 expr=facial_keys(b)
 E.bake_modifiers_remove_helpers(b,bake_masks=True,bake_subdiv=False,remove_helpers=True,also_proxy=False)
 # Sanitize packed skin texture to exactly retained UV coverage.
 skin_mat=b.data.materials[0]
 skin_image=next(n.image for n in skin_mat.node_tree.nodes if n.type=="TEX_IMAGE" and n.name=="DiffuseTexture")
 original=Path(bpy.path.abspath(skin_image.filepath))
 set_tex(b,skin_visible_only(b,original,TEX/(ident+"_visible_skin.jpg")))
 nt=skin_mat.node_tree;bsdf=nt.nodes.get("Principled BSDF");bsdf.inputs["Roughness"].default_value=.48;bsdf.inputs["Subsurface Weight"].default_value=.065;bsdf.inputs["Specular IOR Level"].default_value=.3
 texcoord=nt.nodes.new("ShaderNodeTexCoord");noise=nt.nodes.new("ShaderNodeTexNoise");noise.inputs["Scale"].default_value=390;noise.inputs["Detail"].default_value=2;noise.inputs["Roughness"].default_value=.62;nt.links.new(texcoord.outputs["UV"],noise.inputs["Vector"]);bump=nt.nodes.new("ShaderNodeBump");bump.inputs["Strength"].default_value=.14;bump.inputs["Distance"].default_value=.00023;nt.links.new(noise.outputs["Fac"],bump.inputs["Height"]);nt.links.new(bump.outputs["Normal"],bsdf.inputs["Normal"])
 # Avoid exporting any unused original body images (especially minor versions).
 for i in list(bpy.data.images):
  if i.users==0 and i.name!="Render Result":bpy.data.images.remove(i)
 if identity=="OM":goggles(eye,rig,ident)
 groom_count=add_master_hair_groom(hair,rig,ident,identity)
 # Original useful texture detail and subdivision preserved; render source master.
 for obj in bpy.context.scene.objects:
  if obj.type=="MESH":
   for poly in obj.data.polygons:poly.use_smooth=True
   if obj==b:
    sub=obj.modifiers.new("Master skin smoothing","SUBSURF");sub.levels=1;sub.render_levels=2
   for mod in obj.modifiers:
    if mod.type=='SUBSURF':mod.render_levels=2 if obj==b else 1
 animations(rig,ident)
 bpy.context.scene.frame_set(1)
 # Height is measured from actual base on ground; scale rig hierarchy only.
 bpy.context.view_layer.update()
 # Preserve source-compatible rig and animation; ground root adjusted by lowest visible mesh.
 dg=bpy.context.evaluated_depsgraph_get()
 vs=[o.evaluated_get(dg).matrix_world@v.co for o in bpy.context.scene.objects if o.type=='MESH' for v in o.evaluated_get(dg).data.vertices]
 minz=min(v.z for v in vs);maxz=max(v.z for v in vs)
 rig.location.z-=minz
 bpy.context.preferences.filepaths.save_version=0
 bpy.ops.file.pack_all();bpy.ops.wm.save_as_mainfile(filepath=str(OUT/(ident+".blend")),compress=True)
 stats={"id":ident,"age":age,"mesh_objects":sum(o.type=="MESH" for o in bpy.context.scene.objects),"bones":len(rig.data.bones),"visible_skin_vertices":len(b.data.vertices),"master_hair_strands":groom_count,"expression_keys":expr,"height_m":round(maxz-minz,4),"actions":[a.name for a in bpy.data.actions if a.name.startswith(ident)],"state":"candidate; visual and GLB QA pending"}
 (OUT/(ident+".json")).write_text(json.dumps(stats,indent=2)+"\n")
 print("GENERATED",json.dumps(stats),flush=True)
 return ident
args=sys.argv[sys.argv.index("--")+1:] if "--" in sys.argv else ["OM-A"]
for a in args:
 identity,stage=a.rsplit("-",1);create(identity,stage)
