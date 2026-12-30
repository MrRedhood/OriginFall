"""Reference-board adult/elder NPC models. Real independent meshes, age/face/body presets and fitted clothing.
Only adult, clothed models; same identity is preserved across a man's civilian and professional wardrobe.
"""
from pathlib import Path
import sys,json,random,hashlib
HERE=Path(__file__).resolve().parent
BASE=HERE.parent/"authoring"
ROSTER=json.loads((HERE/"npc_reference_roster.json").read_text())
profile_id=sys.argv[sys.argv.index("--")+1]
PROFILE=next(r for r in ROSTER if r["id"]==profile_id)
rng=random.Random(PROFILE["seed"])
male=PROFILE["sex"]=="male"
old=PROFILE["elder"]
src=(BASE/"generate_story_characters.py").read_text();src=src[:src.index("args=sys.argv[sys.argv.index")]
src=src.replace('OUT=ROOT/"characters"','OUT=ROOT/"npc_characters"')
src=src.replace('ident="OFST-"+identity+"-"+stage','ident=PROFILE["id"]')
src=src.replace('if stage=="A" and identity!="OM":m.update(cupsize=.69 if identity=="F24" else .75)','if stage=="A" and p["gender"]==0:m.update(cupsize=p["cupsize"])')
src=src.replace('hair_name=p["hair"] if stage!="C" or identity=="OM" else ("ponytail01" if identity=="F24" else "braid01")','hair_name=PROFILE["hair"]')
src=src.replace('hairmat=set_tex(hair,mod_texture(hsrc,TEX/(identity+"_"+hair_name+".png"),"hair_brown" if identity=="F24" else "hair_black"))','hairmat=set_tex(hair,npc_hair_texture(hsrc,TEX/(ident+"_hair.png"),PROFILE))')
src=src.replace('{"OM":824,"F24":214,"F28":282}[identity]','PROFILE["seed"]')
src=src.replace('(.032,.017,.010) if identity=="F24" else (.010,.009,.008)','(.36,.35,.33) if PROFILE["elder"] else (.021,.012,.008)')
src=src.replace('rgb[zone]*=.38','rgb[zone]*=.76')
src=src.replace('TEX/("om_heterochromia.png" if identity=="OM" else "dark_irises.png")','TEX/"npc_dark_irises.png"')
start=src.index(' # Collared outfit includes footwear.');end=src.index(' # Sanitize packed skin texture',start)
src=src[:start]+'''
 suit_name=outfit_source(PROFILE)
 suit=add("clothes",suit_name,"Clothes");suit.name=ident+"_Wardrobe"
 shoes=add("clothes","shoes04","Clothes");shoes.name=ident+"_Shoes"
 trim_socks(shoes,rig);T.bake_targets(b)
 style_outfit(b,suit,shoes,rig,ident,PROFILE)
 expr=facial_keys(b)
 bpy.context.view_layer.objects.active=b;b.select_set(True)
 E.bake_modifiers_remove_helpers(b,bake_masks=True,bake_subdiv=False,remove_helpers=True,also_proxy=False)
'''+src[end:]
src=src.replace('if identity=="OM":goggles(eye,rig,ident)','npc_accessories(b,rig,ident,PROFILE)')
__file__=str(BASE/"generate_story_characters.py");exec(compile(src,__file__,"exec"),globals())
# Reuse the proven garment/rig functions; parameterize the same actual skirt system by distinct design.
helper=(HERE/"refine_adults.py").read_text()
helper=helper[helper.index("def trim_socks("):helper.rindex("args=sys.argv[sys.argv.index")]
helper=helper.replace('hem=knee-.085 if identity=="F24" else knee-.045','hem=profile_hem(PROFILE,rig,knee)')
helper=helper.replace('color=(.009,.018,.09) if identity=="F24" else (.005,.047,.025)','color=linear_color(PROFILE["color"])')
helper=helper.replace('m=cloth(ident+"_silk" if identity=="F24" else ident+"_emerald_crepe",color,identity=="F24")','m=cloth(ident+"_woven_fabric",color,PROFILE["style"] in ("gown","sari","wrap","pleated")); textile(m,PROFILE,ident)')
helper=helper.replace('(0.12 if identity=="F24" else .075)','skirt_width(PROFILE)').replace('(0.088 if identity=="F24" else .065)','(skirt_width(PROFILE)*.72)')
helper=helper.replace('pleat=(.023*t**1.2)','pleat=(.028*t**1.2 if PROFILE["style"] in ("pleated","tiered","lehenga","anarkali") else .018*t**1.2)')
helper=helper.replace('math.sin(9*q+1.8*t)','math.sin((18 if PROFILE["style"]=="pleated" else 9)*q+1.8*t)')
helper=helper.replace('drape=(.018*math.sin(3*q-5*t)+.008*math.sin(7*q+4*t))*t if identity=="F28" else .009*t*math.sin(5*q)','drape=(.024*math.sin(3*q-5*t)+.013*math.sin(7*q+4*t))*t if PROFILE["style"] in ("wrap","gown","sari") else .007*t*math.sin(5*q)')
helper=helper.replace('  for i in range(N):\n   q=2*math.pi*i/N\n   pleat=', '  if PROFILE["style"]=="tiered":\n   frill=0.022*sum(math.exp(-((t-u)/.036)**2) for u in (.33,.66));a+=frill;b+=frill*.72\n  if PROFILE["style"]=="gown":\n   taper=1-.14*math.exp(-((t-.64)/.22)**2);a*=taper;b*=taper\n  for i in range(N):\n   q=2*math.pi*i/N\n   pleat=')

helper=helper.replace('u*4,vi//N/(rows-1)*3','u*4,vi//N/(rows-1)')
exec(compile(helper,str(HERE/"refine_adults.py"),"exec"),globals())

def linear_color(rgb):
 return tuple(((x/255+.055)/1.055)**2.4 if x/255>.04045 else x/255/12.92 for x in rgb)

# Stable identity-specific morphology. Male casual/work share all seed-driven parameters.
style=PROFILE["style"];age=PROFILE["age"];sex=PROFILE["sex"]
races=["asian","caucasian","african"];race_vals=[rng.uniform(.1,.8) for _ in races]
if PROFILE["identity"].endswith(("E02","E07")):race_vals=[.18,.18,.83]
else:race_vals[0]*=2.8
race_total=sum(race_vals);race={k:v/race_total for k,v in zip(races,race_vals)}
skin_tone="african" if race["african"]>.55 else "asian" if race["asian"]>.45 else "caucasian"
skin_age="old" if age>=60 else "middleage" if age>=40 else "young"
skin=skin_age+"_"+skin_tone+"_"+sex
brow=f"eyebrow{rng.choice([1,2,3,4,5,8,9,10,11,12]):03}"
PRESETS["NPC"]={
 "gender":1.0 if male else 0.0,"adult":age,"muscle":rng.uniform(.35,.8) if male else rng.uniform(.31,.6),"weight":rng.uniform(.35,.75) if male else rng.uniform(.48,.78),"height":rng.uniform(.38,.78),"proportions":rng.uniform(.45,.62),"cupsize":rng.uniform(.48,.72),"race":race,"skin":skin,"hair":PROFILE["hair"],"brow":brow,
 "face":[("head/head-"+rng.choice(["oval","round","rectangular","diamond"]),rng.uniform(.12,.45)),("chin/chin-width-"+rng.choice(["incr","decr"]),rng.uniform(.12,.3)),("nose/nose-scale-horiz-"+rng.choice(["incr","decr"]),rng.uniform(.08,.30)),("cheek/l-cheek-bones-incr",rng.uniform(.05,.25)),("cheek/r-cheek-bones-incr",rng.uniform(.05,.25))]
}
def npc_hair_texture(src,out,p):
 im=Image.open(src).convert("RGBA");a=np.array(im).astype(np.float32);g=a[:,:,:3]@np.array([.25,.60,.15])
 if p["elder"]:a[:,:,:3]=np.stack((g*.58+93,g*.57+91,g*.55+88),axis=-1)
 elif p["seed"]%4==0:a[:,:,:3]=np.stack((g*.76,g*.53,g*.39),axis=-1)
 else:a[:,:,:3]=np.stack((g*.49,g*.44,g*.39),axis=-1)
 Image.fromarray(np.clip(a,0,255).astype(np.uint8),"RGBA").save(out);return out
DRESSES={"wrap","sari","floral","lehenga","tiered","anarkali","gown","shirt_dress","pleated","headwrap"}
def outfit_source(p):
 if p["sex"]=="male":return p["style"]
 if p["style"] in DRESSES:return "female_casualsuit01"
 if p["style"]=="business":return "male_elegantsuit01"
 if p["design"]=="ivory_blouse_denim":return "male_casualsuit01"
 if p["style"]=="jacket":return "male_casualsuit05"
 if p["style"]=="jumpsuit":return "male_worksuit01"
 return "female_casualsuit01"
def profile_hem(p,r,knee):
 foot=r.data.bones["foot_l"].head_local.z
 if p["design"] in ("emerald_wrap_dress","emerald_maxi_braid"):return foot+.08
 if p["design"]=="black_ruched_dress":return knee+.045
 return foot+.035 if p["style"] in ("gown","sari","anarkali","lehenga","headwrap") else knee-.115 if p["style"] in ("tiered","floral","pleated") else knee-.045 if p["style"] in ("wrap","shirt_dress") else knee-.09
def skirt_width(p):
 return {"wrap":.040,"gown":.10,"sari":.025,"lehenga":.29,"anarkali":.20,"tiered":.19,"floral":.16,"pleated":.17,"shirt_dress":.075,"headwrap":.09,"salwar":.05}.get(p["style"],.1)
def textile(mat,p,ident):
 if p["style"] not in ("sari","floral","lehenga","anarkali","tiered","shirt_dress","gown"):return
 rgb=tuple(p["color"]);im=Image.new("RGB",(512,512),rgb);d=ImageDraw.Draw(im);r=random.Random(p["seed"])
 if p["style"]=="floral":
  for _ in range(70):
   x,y=r.randrange(512),r.randrange(512);rad=r.randint(7,20)
   for a in range(5):
    q=a*2*math.pi/5;xx=x+math.cos(q)*rad;yy=y+math.sin(q)*rad;d.ellipse((xx-rad/2,yy-rad/2,xx+rad/2,yy+rad/2),fill=(239,225,174))
   d.ellipse((x-rad/4,y-rad/4,x+rad/4,y+rad/4),fill=(113,77,39))
 elif p["style"] in ("sari","lehenga","anarkali"):
  gold=(194,147,70)
  for y in range(35,470,66):
   for x in range(24,510,69):
    d.polygon([(x,y-7),(x+5,y),(x,y+10),(x-5,y)],outline=gold,width=2)
  for y in [0,12,25,470,485,497]:d.rectangle((0,y,512,y+5),fill=gold)
  for x in range(0,512,24):d.polygon([(x,30),(x+12,45),(x+24,30)],outline=gold,width=2)
 elif p["style"]=="gown" and p["seed"]%2==0:
  for _ in range(500):
   x,y=r.randrange(512),r.randrange(512);g=tuple(min(255,c+60) for c in rgb);d.ellipse((x,y,x+1,y+2),fill=g)
 elif p["style"]=="shirt_dress":
  for y in range(0,512,4):d.line((0,y,512,y),fill=tuple(min(255,c+5) for c in rgb),width=1)
 else:return
 f=TEX/(ident+"_fabric.jpg");im.save(f,quality=95);nt=mat.node_tree;tx=nt.nodes.new("ShaderNodeTexImage");tx.image=bpy.data.images.load(str(f),check_existing=True);nt.links.new(tx.outputs["Color"],nt.nodes.get("Principled BSDF").inputs["Base Color"])

def waist_info(rig,suit):
 z=rig.data.bones["spine_02"].head_local.z
 vs=[v.co for v in suit.data.vertices if abs(v.co.z-z)<.07 and abs(v.co.x)<.24]
 rx=max(abs(v.x) for v in vs);mn=min(v.y for v in vs);mx=max(v.y for v in vs)
 return z,rx,(mn+mx)/2,(mx-mn)/2
def ring_panel(name,rig,mat,levels,weight,steps=72,front_open=False):
 V=[];F=[]
 for z,cx,cy,rx,ry in levels:
  for i in range(steps):
   q=2*math.pi*i/steps;V.append((cx+rx*math.cos(q),cy+ry*math.sin(q),z))
 for j in range(len(levels)-1):
  for i in range(steps):
   q=2*math.pi*(i+.5)/steps
   if front_open and abs((q-1.5*math.pi+math.pi)%(2*math.pi)-math.pi)<.34:continue
   k=j*steps+i;k2=j*steps+(i+1)%steps;F.append((k,k2,k2+steps,k+steps))
 o=rig_mesh(name,V,F,mat,rig,weight);uv=o.data.uv_layers.new(name="Cloth UV")
 for p in o.data.polygons:
  for li in p.loop_indices:
   v=o.data.loops[li].vertex_index;uv.data[li].uv=(v%steps/steps,v//steps/max(1,len(levels)-1))
 return o
def rebind(o,bone):
 for g in list(o.vertex_groups):o.vertex_groups.remove(g)
 g=o.vertex_groups.new(name=bone);g.add(list(range(len(o.data.vertices))),1,"REPLACE")
def box(name,loc,scale,mat,rig,bone):
 bpy.ops.mesh.primitive_cube_add(size=1,location=loc);o=bpy.context.object;o.name=name;o.scale=scale
 bpy.ops.object.transform_apply(location=False,rotation=False,scale=True);o.parent=rig;o.data.materials.append(mat);a=o.modifiers.new("Bound to original rig","ARMATURE");a.object=rig
 g=o.vertex_groups.new(name=bone);g.add(list(range(len(o.data.vertices))),1,"REPLACE")
 b=o.modifiers.new("Soft seams","BEVEL");b.width=.0015;b.segments=2
 bpy.ops.object.modifier_apply(modifier=b.name)
 return o

def recolored_fabric(mat,source,ident,part,rgb,profile):
 img=Image.open(source).convert("RGB");a=np.array(img).astype(np.float32)
 # Remove the source tool-brand decoration from the exact UV region before recoloring.
 # Sample neighboring fabric in the same island; retain seams and wrinkles.
 h,w=a.shape[:2];yy,xx=np.indices((h,w))
 if "female_casualsuit01" in source.name:
  mask=np.clip((.094*w-np.hypot(xx-.792*w,yy-.233*h))/(.017*w),0,1)
  sample=np.roll(a,int(.49*w),axis=1);a=a*(1-mask[:,:,None])+sample*mask[:,:,None]
 elif "male_casualsuit04" in source.name or "male_casualsuit02" in source.name:
  mask=np.clip((.075*w-np.hypot(xx-.556*w,yy-.168*h))/(.014*w),0,1)
  sample=np.roll(a,int(-.12*h),axis=0);a=a*(1-mask[:,:,None])+sample*mask[:,:,None]
 lum=a@np.array([.299,.587,.114]);anchor=max(24,float(np.percentile(lum,65)))
 sh=np.clip((lum+16)/(anchor+16),.36,1.36)
 out=np.clip(np.array(rgb,dtype=float)[None,None,:]*sh[:,:,None],0,255)
 # preserve the licensed suit's high-contrast shirt and tie islands
 if part=="top" and profile.get("style")=="male_elegantsuit01":
  high=lum>204
  if profile.get("role")=="doctor":out[high]=np.array([35,74,118])
  elif profile.get("role")=="pilot":out[high]=np.array([226,228,225])
  elif profile.get("role")=="lawyer":out[high]=np.array([235,231,217])
  elif profile.get("role")=="teacher":out[high]=np.array([210,197,175])
 path=TEX/(ident+"_"+part+"_fabric.jpg");Image.fromarray(out.astype(np.uint8)).save(path,quality=95)
 nt=mat.node_tree;tx=nt.nodes.new("ShaderNodeTexImage");tx.image=bpy.data.images.load(str(path),check_existing=True);nt.links.new(tx.outputs["Color"],nt.nodes.get("Principled BSDF").inputs["Base Color"])

def style_outfit(body,suit,shoes,rig,ident,p):
 style=p["style"];male=p["sex"]=="male";col=linear_color(p["color"])
 original_mat=suit.data.materials[0];original_tex=next((n.image for n in original_mat.node_tree.nodes if n.type=="TEX_IMAGE" and n.name=="DiffuseTexture"),None);source=Path(bpy.path.abspath(original_tex.filepath)) if original_tex else None
 if not male and style in DRESSES:
  dress(body,suit,shoes,rig,ident,"F24" if p["seed"]%2 else "F28")
  if p["design"]=="sage_blouse_cream_pleats":
   sage=cloth(ident+"_sage_blouse",linear_color([107,132,104]),False);suit.data.materials.clear();suit.data.materials.append(sage)
  if style in ("wrap","gown") and p["seed"]%2==0:
   z,rx,cy,ry=waist_info(rig,suit)
   brooch=material(ident+"_brooch",(.55,.32,.075),.29,.75)
   box(ident+"_waist_brooch",(rx*.5,-ry+cy-.013,z-.012),(.038,.009,.035),brooch,rig,"pelvis")
  if style in ("sari","lehenga","anarkali","salwar","headwrap"):drape_panel(rig,suit,ident,p)
  if style=="wrap":wrap_bodice(rig,suit,ident,p)
  return
 # Fitted licensed source clothing; material split gives genuine separate shirt/trouser appearance.
 top=cloth(ident+"_top",col,style=="jumpsuit");bottom=cloth(ident+"_bottom",linear_color([46,55,65] if p["sex"]=="male" else [42,60,83]),False)
 if style in ("business","jumpsuit") or (male and p.get("outfit")=="work"):bottom=cloth(ident+"_trousers",col if style not in ("male_elegantsuit01",) or p.get("role") in ("police_officer","teacher","lawyer") else linear_color([27,39,64]),False)
 if style=="cargo":bottom=cloth(ident+"_cargo",linear_color([83,84,58]),False)
 if p.get("outfit")=="casual" and p.get("role") in ("doctor","pilot","firefighter","police_officer"):bottom=cloth(ident+"_casual_pants",linear_color([71,74,74]),False)
 if source and source.exists():
  recolored_fabric(top,source,ident,"top",p["color"],p)
  # convert current linear bottom color to sRGB; keep original fabric's wrinkles and seams
  c=bottom.node_tree.nodes.get("Principled BSDF").inputs["Base Color"].default_value
  rgb=[round(255*(12.92*x if x<.00313 else 1.055*x**(1/2.4)-.055)) for x in c[:3]]
  recolored_fabric(bottom,source,ident,"bottom",rgb,p)
 if male and p.get("role")=="chef" and p.get("outfit")=="work":
  pic=Image.new("RGB",(256,256),(218,215,203));dr=ImageDraw.Draw(pic)
  for u in range(0,256,8):
   for v in range(0,256,8):
    if (u//8+v//8)%2:dr.rectangle((u,v,u+7,v+7),fill=(31,29,27))
  f=TEX/(ident+"_chef_check.jpg");pic.save(f,quality=96);nt=bottom.node_tree;tx=nt.nodes.new("ShaderNodeTexImage");tx.image=bpy.data.images.load(str(f),check_existing=True);nt.links.new(tx.outputs["Color"],nt.nodes.get("Principled BSDF").inputs["Base Color"])
 suit.data.materials.clear();suit.data.materials.append(top);suit.data.materials.append(bottom)
 waist=rig.data.bones["pelvis"].tail_local.z
 # Assign materials by actual connected garment components, not a horizontal line
 # through the jacket. Some casual garments intentionally use one connected mesh.
 roots=list(range(len(suit.data.vertices)))
 def find(i):
  while roots[i]!=i:roots[i]=roots[roots[i]];i=roots[i]
  return i
 for e in suit.data.edges:
  a0,b0=e.vertices;roots[find(a0)]=find(b0)
 bounds={}
 for v in suit.data.vertices:
  k=find(v.index);lo,hi=bounds.get(k,(100.,-100.));bounds[k]=(min(lo,v.co.z),max(hi,v.co.z))
 for poly in suit.data.polygons:
  lo,hi=bounds[find(poly.vertices[0])]
  if len(bounds)>1:poly.material_index=int(hi<waist+.15 and lo<waist-.15)
  else:poly.material_index=int(poly.center.z<waist-.015 and abs(poly.center.x)<.31)
 if male and p.get("outfit")=="work":uniform_details(rig,suit,ident,p)
 elif male and p.get("role")=="farmer":wrap_lower(rig,suit,ident,p)
 elif male and p.get("role") in ("teacher","lawyer") and p.get("outfit")=="casual":tunic_extension(rig,suit,ident,p)
 elif not male and style=="salwar":
  tunic_extension(rig,suit,ident,p)
  drape_panel(rig,suit,ident,p)
 elif not male and style=="cargo":
  for s in (-1,1):box(ident+"_cargo_pocket",(s*.13,-.06,waist-.24),(.085,.022,.11),bottom,rig,"thigh_l" if s>0 else "thigh_r")

def wrap_bodice(rig,suit,ident,p):
 from mathutils.bvhtree import BVHTree
 from mathutils.kdtree import KDTree
 z,rx,cy,ry=waist_info(rig,suit);sh=rig.data.bones["upperarm_l"].head_local
 co=[v.co.copy() for v in suit.data.vertices];tree=BVHTree.FromPolygons(co,[tuple(f.vertices) for f in suit.data.polygons]);kd=KDTree(len(co))
 for i,v in enumerate(co):kd.insert(v,i)
 kd.balance();m=cloth(ident+"_wrap_cross_fold",tuple(x*.80 for x in linear_color(p["color"])),True)
 V=[];F=[];W=[];N=24;U=12
 for t in range(N):
  q=t/(N-1);zz=sh.z-.035+(z+.014-sh.z+.035)*q;cx=sh.x*.68*(1-q)-rx*.6*q
  for j in range(U):
   u=j/(U-1)-.5;xx=cx+u*.09*(1-.4*q);hit,*_=tree.ray_cast(Vector((xx,-1,zz+u*.03)),Vector((0,1,0)),2)
   yy=hit.y-.006-.004*math.sin(j/(U-1)*math.pi*3) if hit else cy-ry-.008
   V.append((xx,yy,zz+u*.03));_,vi,_=kd.find(Vector(V[-1]));row=[(suit.vertex_groups[g.group].name,g.weight) for g in suit.data.vertices[vi].groups if suit.vertex_groups[g.group].name in rig.data.bones];total=sum(w for _,w in row);W.append([(n,w/total) for n,w in row] if total else [("spine_03",1)])
 for t in range(N-1):
  for j in range(U-1):
   i=t*U+j;F.append((i,i+1,i+1+U,i+U))
 o=rig_mesh(ident+"_WrapFold",V,F,m,rig,lambda c:[("spine_03",1)])
 for g in list(o.vertex_groups):o.vertex_groups.remove(g)
 gs={}
 for i,row in enumerate(W):
  for n,w in row:
   if n not in gs:gs[n]=o.vertex_groups.new(name=n)
   gs[n].add([i],w,"REPLACE")

def drape_panel(rig,suit,ident,p):
 z,rx,cy,ry=waist_info(rig,suit);shoulder=rig.data.bones["upperarm_l"].head_local
 mat=cloth(ident+"_drape",linear_color(p["color"]),True);textile(mat,p,ident)
 from mathutils.bvhtree import BVHTree
 from mathutils.kdtree import KDTree
 garments=[suit]+[o for o in bpy.context.scene.objects if o.name in (ident+"_DrapedSkirt",ident+"_KneeLengthTunic")]
 surf=[]
 for ob in garments:
  pts=[v.co.copy() for v in ob.data.vertices];faces=[tuple(f.vertices) for f in ob.data.polygons]
  tree=BVHTree.FromPolygons(pts,faces,all_triangles=False);kd=KDTree(len(pts))
  for k,v in enumerate(pts):kd.insert(v,k)
  kd.balance();surf.append((ob,tree,kd))
 V=[];F=[];W=[];U=21;K=40
 # Project the cloth to the actual fitted garment surface, preventing the
 # former diagonal panel's obvious intersection with the blouse.
 for j in range(K):
  t=j/(K-1)
  if t<.55:
   a=t/.55;cx=shoulder.x*.72*(1-a)-.085*a;zz=shoulder.z-.009+(z-.10-shoulder.z)*a;wid=.128
  else:
   a=(t-.55)/.45;cx=-.085-.038*a;zz=z-.10-.37*a;wid=.17
  for i in range(U):
   q=i/(U-1)-.5;xx=cx+q*wid;zv=zz+q*.022
   hit=[]
   for ob,tree,kd in surf:
    loc,normal,ix,dist=tree.ray_cast(Vector((xx,-1,zv)),Vector((0,1,0)),2)
    if loc is not None:hit.append((dist,loc,ob,kd))
   if hit:
    _,loc,ob,kd=min(hit,key=lambda x:x[0]);yy=loc.y-.012-.005*math.sin(q*12+3*t)
    _,vi,_=kd.find(loc);row=[(ob.vertex_groups[g.group].name,g.weight) for g in ob.data.vertices[vi].groups if ob.vertex_groups[g.group].name in rig.data.bones.keys()];total=sum(w for _,w in row);row=[(n,w/total) for n,w in row] if total else [("pelvis",1)]
   else:
    yy=-.11;row=[("spine_03",1)] if t<.2 else [("pelvis",1)]
   V.append((xx,yy,zv));W.append(row)
 for j in range(K-1):
  for i in range(U-1):
   k=j*U+i;F.append((k,k+1,k+1+U,k+U))
 groups={}
 o=rig_mesh(ident+"_DrapedPallu",V,F,mat,rig,lambda c:[("pelvis",1)])
 for g in list(o.vertex_groups):o.vertex_groups.remove(g)
 for i,row in enumerate(W):
  for n,w in row:
   if n not in groups:groups[n]=o.vertex_groups.new(name=n)
   groups[n].add([i],w,"REPLACE")
 uv=o.data.uv_layers.new(name="Textile UV")
 for poly in o.data.polygons:
  for li in poly.loop_indices:
   v=o.data.loops[li].vertex_index;uv.data[li].uv=(v%U/(U-1),v//U/(K-1))

def headgear(rig,ident,kind,color):
 top=rig.data.bones["head"].tail_local.z;h=rig.data.bones["head"].length;rx=h*.66;ry=h*.61;cy=-.022
 mat=material(ident+"_headgear",linear_color(color),.45)
 if kind=="chef":
  levels=[(top-.045,0,cy,rx,ry),(top-.016,0,cy,rx,ry),(top+.046,0,cy,rx*1.10,ry*1.10),(top+.075,0,cy,rx*.95,ry*.95),(top+.085,0,cy,.004,.004)]
 elif kind=="turban":
  levels=[(top-.07,0,cy,rx*.97,ry*.98),(top-.04,0,cy,rx*1.08,ry*1.08),(top-.010,0,cy,rx*1.10,ry*1.09),(top+.02,0,cy,rx*.85,ry*.87),(top+.045,0,cy,.003,.003)]
 elif kind in ("helmet","hardhat"):
  levels=[(top-.055,0,cy,rx*1.14,ry*1.25),(top-.035,0,cy,rx*1.20,ry*1.28),(top-.016,0,cy,rx*.98,ry),(top+.043,0,cy,rx*.68,ry*.70),(top+.058,0,cy,.003,.003)]
 else:
  levels=[(top-.052,0,cy,rx,ry),(top-.024,0,cy,rx*1.05,ry*1.08),(top+.003,0,cy,rx*.95,ry*.96),(top+.012,0,cy,.002,.002)]
 ring_panel(ident+"_"+kind,rig,mat,levels,lambda co:[("head",1)],48)
 if kind=="turban":
  for j in range(4):
   pts=[(rx*(.99+.02*j)*math.cos(q),cy+ry*(1+.02*j)*math.sin(q),top-.064+.018*j+.01*math.cos(q)) for q in np.linspace(0,2*math.pi,72,endpoint=False)]
   curve_mesh(ident+"_turban_fold",pts,.003,mat,rig,True)
 if kind=="cap":box(ident+"_visor",(0,cy-ry*.83,top-.048),(rx*1.65,ry*.75,.012),material(ident+"_visor_dark",(.013,.012,.011),.27),rig,"head")
def wrap_lower(rig,suit,ident,p):
 z,rx,cy,ry=waist_info(rig,suit);calf=rig.data.bones["calf_l"].head_local.z
 mat=cloth(ident+"_traditional_wrap",linear_color([51,77,109] if p.get("outfit")=="casual" else [231,222,190]),False)
 ring_panel(ident+"_traditional_wrap",rig,mat,[(z,0,cy,rx+.02,ry+.02),(z-.1,0,cy,rx*1.23,ry*1.12),(calf-.18,0,cy,rx*1.34,ry*1.22)],lambda c:[("pelvis",.5),("thigh_l",.25),("thigh_r",.25)])
def tunic_extension(rig,suit,ident,p):
 z,rx,cy,ry=waist_info(rig,suit);knee=rig.data.bones["calf_l"].head_local.z
 m=cloth(ident+"_tailored_tunic",linear_color(p["color"]),False)
 # Distinct knee-length fitted kurta/kameez exterior and real side openings.
 V=[];F=[];N=72;K=18
 for j in range(K):
  t=j/(K-1);zz=z-.012+(knee+.035-z+.012)*t
  for i in range(N):
   q=2*math.pi*i/N;V.append(((rx+.012+.045*t)*math.cos(q),cy+(ry+.015+.032*t)*math.sin(q),zz+.004*math.sin(8*q)*t))
 for j in range(K-1):
  for i in range(N):
   q=2*math.pi*(i+.5)/N
   if j>K//2 and (abs(math.sin(q))<.19):continue
   k=j*N+i;k2=j*N+(i+1)%N;F.append((k,k2,k2+N,k+N))
 rig_mesh(ident+"_KneeLengthTunic",V,F,m,rig,lambda c:[("pelvis",.65),("thigh_l",.175),("thigh_r",.175)])

def uniform_details(rig,suit,ident,p):
 role=p["role"];z,rx,cy,ry=waist_info(rig,suit);ch=rig.data.bones["spine_03"].head_local.z;should=rig.data.bones["upperarm_l"].head_local
 yellow=material(ident+"_high_visibility",(.54,.68,.025),.52)
 white=material(ident+"_uniform_white",(.72,.73,.69),.5)
 black=material(ident+"_uniform_black",(.015,.019,.022),.47)
 gold=material(ident+"_brass",(.42,.28,.07),.35,.65)
 if role=="doctor":
  # Stethoscope tube anchored to torso, and longer coat hem distinct from a suit.
  coat=cloth(ident+"_lab_coat",linear_color([240,239,232]),False)
  ring_panel(ident+"_coat_tails",rig,coat,[(z+.035,0,cy,rx+.012,ry+.014),(z-.20,0,cy,rx*1.29,ry*1.18),(z-.33,0,cy,rx*1.36,ry*1.25)],lambda c:[("pelvis",.75),("spine_01",.25)],front_open=True)
  from mathutils.bvhtree import BVHTree
  tree=BVHTree.FromPolygons([v.co.copy() for v in suit.data.vertices],[tuple(f.vertices) for f in suit.data.polygons])
  pts=[]
  for i in range(45):
   q=i/44;xx=-.083+.166*q;zz=should.z-.025-.14*math.sin(math.pi*q)
   hit,*_=tree.ray_cast(Vector((xx,-1,zz)),Vector((0,1,0)),2);yy=hit.y-.013 if hit else -.15
   pts.append((xx,yy,zz))
  o=curve_mesh(ident+"_stethoscope",pts,.004,black,rig);rebind(o,"spine_03")
  box(ident+"_hospital_badge",(.072,-ry-.04,ch+.025),(.04,.008,.045),white,rig,"spine_03")
 elif role=="chef":
  headgear(rig,ident,"chef",[245,242,235])
  for s in (-1,1):
   for j in range(4):box(ident+"_chef_button",(s*.035,-ry-.025,ch-.045*j),(.009,.006,.009),black,rig,"spine_03")
 elif role in ("firefighter","construction_engineer"):
  headgear(rig,ident,"helmet" if role=="firefighter" else "hardhat",[234,193,33])
  for zz in [z-.07,ch-.02]:
   ring_panel(ident+"_reflective_band",rig,yellow,[(zz,0,cy,rx+.018,ry+.024),(zz+.025,0,cy,rx+.018,ry+.024)],(lambda c:[("pelvis",1)]) if zz<z else (lambda c:[("spine_03",1)]),48)
  if role=="firefighter":
   for suf in ("l","r"):
    knee=rig.data.bones["calf_"+suf].head_local;ankle=rig.data.bones["foot_"+suf].head_local
    zz=ankle.z+(knee.z-ankle.z)*.28;cx=ankle.x+(knee.x-ankle.x)*.28;cy1=ankle.y+(knee.y-ankle.y)*.28
    ring_panel(ident+"_reflective_calf_"+suf,rig,yellow,[(zz,cx,cy1,.066,.071),(zz+.028,cx,cy1,.068,.072)],lambda c,suf=suf:[("calf_"+suf,1)],36)
    box(ident+"_protective_knee_"+suf,(knee.x,knee.y-.079,knee.z),(.09,.025,.105),black,rig,"calf_"+suf)
  if role=="construction_engineer":
   for s in (-1,1):box(ident+"_vest_strap",(s*.07,-ry-.036,(should.z+ch)/2),(.047,.012,should.z-ch+.10),yellow,rig,"spine_03")
 elif role in ("pilot","police_officer"):
  headgear(rig,ident,"cap",[24,32,47] if role=="pilot" else [159,126,82])
  for s in (-1,1):box(ident+"_epaulette",(s*should.x*.82,should.y,should.z+.018),(.055,.036,.014),gold,rig,"spine_03")
  box(ident+"_badge",(.074,-ry-.028,ch+.043),(.026,.007,.023),gold,rig,"spine_03")
 elif role=="mechanic":
  for s in (-1,1):box(ident+"_coverall_pocket",(s*.075,-ry-.026,ch-.05),(.067,.014,.055),black,rig,"spine_03")
 elif role=="farmer":wrap_lower(rig,suit,ident,p);headgear(rig,ident,"turban",[209,201,180])
 elif role=="lawyer":
  ring_panel(ident+"_robe",rig,black,[(z+.06,0,cy,rx+.018,ry+.018),(z-.25,0,cy,rx*1.30,ry*1.3),(rig.data.bones["calf_l"].head_local.z-.12,0,cy,rx*1.40,ry*1.35)],lambda c:[("pelvis",.7),("thigh_l",.15),("thigh_r",.15)],front_open=True)
  for s in (-1,1):box(ident+"_legal_neck_band",(s*.019,-ry-.024,should.z-.04),(.026,.005,.095),white,rig,"spine_03")
 elif role=="teacher":box(ident+"_teacher_book",(-rx*.85,-ry-.06,ch-.09),(.12,.038,.18),material(ident+"_book_cover",(.18,.06,.027),.58),rig,"spine_03")

def facial_hair(body,rig,p):
 if p["sex"]!="male":return
 i=int(p["identity"][-2:])
 if i==6:return # pilot clean shaven
 mat=body.data.materials[0];nt=mat.node_tree;im=next(n.image for n in nt.nodes if n.type=="TEX_IMAGE" and n.name=="DiffuseTexture")
 src=Path(bpy.path.abspath(im.filepath));base=Image.open(src).convert("RGB");w,h=base.size
 mask=Image.new("L",(w,h));d=ImageDraw.Draw(mask);uv=body.data.uv_layers.active.data
 head=rig.data.bones["head"];scale=head.length/.15;z=head.head_local.z
 # Find the actual authored lip anatomy and derive pigment around that landmark.
 # Continuous barycentric interpolation removes boxy face patches.
 lips=body.vertex_groups.get("lips");assert lips is not None
 lip=[v.co.copy() for v in body.data.vertices if any(g.group==lips.index and g.weight>.4 for g in v.groups)]
 if not lip:return
 lip_top=max(v.z for v in lip);lip_bottom=min(v.z for v in lip);half=max(abs(v.x) for v in lip)
 lip_y=min(v.y for v in lip)
 have_beard=i in (1,3,4,7,8,9,10)
 def strength(c):
  x=abs(c.x);zz=c.z
  front=np.clip((lip_y+.045*scale-c.y)/(.025*scale),0,1)
  moust=math.exp(-((x-half*.62)/(.011*scale))**2-((zz-lip_top-.007*scale)/(.006*scale))**2)*.54
  jaw=0
  if have_beard:
   jaw=(math.exp(-((x-half*.65)/(.024*scale))**2-((zz-lip_bottom+.027*scale)/(.017*scale))**2)*.43+
        math.exp(-((x-half*1.43)/(.012*scale))**2-((zz-lip_bottom+.007*scale)/(.025*scale))**2)*.27)
  return min(.64,moust+jaw)*front
 values=[strength(v.co) for v in body.data.vertices]
 image=np.zeros((h,w),dtype=np.float32);body.data.calc_loop_triangles()
 for tri in body.data.loop_triangles:
  vals=np.array([values[i] for i in tri.vertices]);
  if vals.max()<.007:continue
  pts=np.array([(uv[k].uv.x*(w-1),(1-uv[k].uv.y)*(h-1)) for k in tri.loops])
  x0=max(0,int(pts[:,0].min()));x1=min(w-1,int(pts[:,0].max())+1);y0=max(0,int(pts[:,1].min()));y1=min(h-1,int(pts[:,1].max())+1)
  if x1<=x0 or y1<=y0:continue
  yy,xx=np.mgrid[y0:y1+1,x0:x1+1];a0,b0,c0=pts;den=(b0[1]-c0[1])*(a0[0]-c0[0])+(c0[0]-b0[0])*(a0[1]-c0[1])
  if abs(den)<1e-6:continue
  u=((b0[1]-c0[1])*(xx-c0[0])+(c0[0]-b0[0])*(yy-c0[1]))/den;v=((c0[1]-a0[1])*(xx-c0[0])+(a0[0]-c0[0])*(yy-c0[1]))/den;ww=1-u-v
  keep=(u>=-.01)&(v>=-.01)&(ww>=-.01);blend=np.where(keep,np.clip(u*vals[0]+v*vals[1]+ww*vals[2],0,1),0)
  image[y0:y1+1,x0:x1+1]=np.maximum(image[y0:y1+1,x0:x1+1],blend)
 mask=Image.fromarray((image*255).astype(np.uint8),"L").filter(ImageFilter.GaussianBlur(3.5))
 a=np.array(base).astype(np.float32);m=np.array(mask).astype(np.float32)/255
 rr=np.random.default_rng(p["seed"]);noise=rr.random(m.shape);m*=.48+.52*noise
 tint=np.array([104,101,97] if p["elder"] else [34,24,19])
 a=a*(1-m[:,:,None])+tint*m[:,:,None]
 f=TEX/(p["id"]+"_beard_skin.jpg");Image.fromarray(np.clip(a,0,255).astype(np.uint8)).save(f,quality=96);set_tex(body,f)

def prescription_glasses(rig,ident):
 eye=next(o for o in bpy.context.scene.objects if o.name.endswith("_Eyes"))
 vs=[v.co.copy() for v in eye.data.vertices];front=min(v.y for v in vs)
 centers=[sum((v for v in vs if v.x*s>0),Vector())/len([v for v in vs if v.x*s>0]) for s in (-1,1)]
 mat=material(ident+"_prescription_frame",(.018,.012,.009),.3,.3)
 for c in centers:
  rx=abs(c.x)*.76;rz=rx*.67;yy=front-.018
  pts=[]
  for q in np.linspace(0,2*math.pi,36,endpoint=False):
   x=math.copysign(abs(math.cos(q))**.7,math.cos(q));z=math.copysign(abs(math.sin(q))**.7,math.sin(q));pts.append((c.x+rx*x,yy+.003*x*x,c.z+rz*z))
  curve_mesh(ident+"_glasses_rim",pts,.0018,mat,rig,True)
  side=1 if c.x>0 else -1
  curve_mesh(ident+"_glasses_temple",[(c.x+side*rx,yy,c.z),(side*.079,yy+.04,c.z+.004),(side*.081,yy+.11,c.z-.006)],.0018,mat,rig)
 g=abs(centers[0].x)*.24
 curve_mesh(ident+"_glasses_bridge",[(-g,front-.018,centers[0].z+.003),(0,front-.022,centers[0].z+.006),(g,front-.018,centers[1].z+.003)],.0016,mat,rig)

def nuanced_complexion(body,p):
 mat=body.data.materials[0];nt=mat.node_tree;im=next(n.image for n in nt.nodes if n.type=="TEX_IMAGE" and n.name=="DiffuseTexture")
 source=Path(bpy.path.abspath(im.filepath));base=Image.open(source).convert("RGB");a=np.array(base).astype(np.float32)/255
 mix=random.Random(p["seed"]+117);gamma=mix.uniform(1.04,1.37) if p["seed"]%3 else mix.uniform(.99,1.12)
 a=np.clip(a**gamma*np.array([1.015,.98,.945]),0,1)
 gray=a@np.array([.299,.587,.114]);a=np.clip(gray[:,:,None]+1.10*(a-gray[:,:,None]),0,1)
 f=TEX/(p["id"]+"_complexion.jpg");Image.fromarray((a*255).astype(np.uint8)).save(f,quality=97);set_tex(body,f)

def npc_accessories(body,rig,ident,p):
 if p["sex"]=="female":
  earrings(rig,ident,"F28" if p["seed"]%2 else "F24")
  if p["style"]=="headwrap":headgear(rig,ident,"turban",p["color"])
 # Actual distinct age-appropriate skin textures, preserve body source volume.
 nuanced_complexion(body,p)
 facial_hair(body,rig,p)
 if p.get("role") in ("doctor","teacher") or p["identity"]=="NPC-E08":prescription_glasses(rig,ident)
 mat=body.data.materials[0];bs=mat.node_tree.nodes.get("Principled BSDF")
 bs.inputs["Roughness"].default_value=.49 if p["elder"] else .44
create("NPC","A")
# Extend source receipt with actual stable identity and outfit distinction.
f=OUT/(PROFILE["id"]+".json");data=json.loads(f.read_text());rig=next(o for o in bpy.context.scene.objects if o.type=="ARMATURE");body=next(o for o in bpy.context.scene.objects if o.name.endswith("_Skin"))
target_rng=random.Random(PROFILE["seed"]+190)
target_h=target_rng.uniform(1.66,1.88) if PROFILE["sex"]=="male" else target_rng.uniform(1.50,1.76)
native_h=rig.data.bones["head"].tail_local.z+.02
scale=target_h/native_h;rig.scale=(scale,scale,scale);rig.location.z*=scale
bpy.context.view_layer.update()
bpy.context.preferences.filepaths.save_version=0;bpy.ops.wm.save_as_mainfile(filepath=bpy.data.filepath,compress=True)
data["height_m"]=round(data["height_m"]*scale,4);data["target_body_height_m"]=round(target_h,4)
head_floor=rig.data.bones["head"].head_local.z+.025
face_vertices=sorted(tuple(round(float(x),5) for x in v.co) for v in body.data.vertices if v.co.z>head_floor)
rig_sig=[[b.name,[round(float(x),5) for row in b.matrix_local for x in row]] for b in rig.data.bones]
data.update({"face_signature":hashlib.sha256(json.dumps(face_vertices).encode()).hexdigest(),"rig_signature":hashlib.sha256(json.dumps(rig_sig).encode()).hexdigest(),"identity":PROFILE["identity"],"design":PROFILE["design"],"sex":PROFILE["sex"],"seed":PROFILE["seed"],"style":PROFILE["style"],"source_preset":PRESETS["NPC"]});f.write_text(json.dumps(data,indent=2)+"\n")
