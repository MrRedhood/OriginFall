"""Regenerate the exact original adult character presets with reference-informed wardrobe.
CC0 MPFB base and existing pose/face authoring; no reference photographs embedded.
Run with -- OM-A/F24-A/F28-A. Output stays in a distinct candidate directory.
"""
from pathlib import Path
import sys
HERE=Path(__file__).resolve().parent
BASE=HERE.parent/"authoring"
src=(BASE/"generate_story_characters.py").read_text()
src=src[:src.index("args=sys.argv[sys.argv.index")]
src=src.replace('OUT=ROOT/"characters"','OUT=ROOT/"reference_characters"')
# Preserve original macro/face/rig presets while replacing adult styling only.
src=src.replace('hair_name=p["hair"] if stage!="C" or identity=="OM" else ("ponytail01" if identity=="F24" else "braid01")','hair_name={"OM":"short02","F24":"ponytail01","F28":"long01"}[identity]')
src=src.replace('p["brow"]),','{"OM":"eyebrow009","F24":"eyebrow005","F28":"eyebrow008"}[identity]),')
src=src.replace('rgb[zone]*=.38','rgb[zone]*=.72')
src=src.replace('dark_irises.png','refinement_dark_irises.png')
src=src.replace('raw_skin=path("skins",p["skin"],".mhmat")','raw_skin=path("skins","young_asian_female" if identity=="F28" else p["skin"],".mhmat")')
start=src.index(' # Collared outfit includes footwear.')
end=src.index(' # Sanitize packed skin texture',start)
src=src[:start]+'''
 # Tailored reference-inspired adult clothing. The original armature remains authoritative.
 if identity=="OM":
  suit=add("clothes","male_casualsuit01","Clothes");suit.name=ident+"_Wardrobe"
  ss=path("clothes","male_casualsuit01_diffuse",".png")
  set_tex(suit,mod_texture(ss,TEX/(identity+"_tailored_suit.png"),"om_suit"))
  shoes=add("clothes","shoes04","Clothes");shoes.name=ident+"_Shoes"
  trim_socks(shoes,rig)
  polish_om(suit,shoes,rig,ident)
  T.bake_targets(b)
 else:
  suit=add("clothes","female_casualsuit01","Clothes");suit.name=ident+"_Wardrobe"
  shoes=add("clothes","shoes04","Clothes");shoes.name=ident+"_Shoes"
  trim_socks(shoes,rig)
  T.bake_targets(b)
  dress(b,suit,shoes,rig,ident,identity)
 expr=facial_keys(b)
 bpy.context.view_layer.objects.active=b;b.select_set(True)
 E.bake_modifiers_remove_helpers(b,bake_masks=True,bake_subdiv=False,remove_helpers=True,also_proxy=False)
''' + src[end:]
src=src.replace('if identity=="OM":goggles(eye,rig,ident)','enhance_skin(b,identity)\n eye_bs=eye.data.materials[0].node_tree.nodes.get("Principled BSDF");eye_bs.inputs["Roughness"].default_value=.31;eye_bs.inputs["Specular IOR Level"].default_value=.24\n if identity=="OM":fashion_glasses(eye,rig,ident)\n restyle_hair(hair,rig,ident,identity)\n if identity!="OM":earrings(rig,ident,identity)')
src=src.replace('bsdf.inputs["Subsurface Weight"].default_value=.065','bsdf.inputs["Subsurface Weight"].default_value=.10')
# Execute source definitions in module globals with original resource root.
__file__=str(BASE/"generate_story_characters.py")
exec(compile(src,__file__,"exec"),globals())

def trim_socks(shoes,rig):
 ankle=rig.data.bones["foot_l"].head_local.z
 bm=bmesh.new();bm.from_mesh(shoes.data)
 bmesh.ops.delete(bm,geom=[v for v in bm.verts if v.co.z>ankle+.035],context="VERTS")
 bm.to_mesh(shoes.data);bm.free();shoes.data.update()

def rig_mesh(name,verts,faces,mat,rig,assign):
 me=bpy.data.meshes.new(name);me.from_pydata(verts,[],faces);me.update()
 ob=bpy.data.objects.new(name,me);bpy.context.collection.objects.link(ob);ob.parent=rig
 ob.data.materials.append(mat);groups={}
 for v in ob.data.vertices:
  for n,w in assign(v.co):
   if w<1e-6:continue
   if n not in groups:groups[n]=ob.vertex_groups.new(name=n)
   groups[n].add([v.index],w,"REPLACE")
 a=ob.modifiers.new("Original character rig","ARMATURE");a.object=rig
 for p in me.polygons:p.use_smooth=True
 return ob

def cloth(name,color,satin):
 m=material(name,color,.46 if satin else .59,0)
 nt=m.node_tree;p=nt.nodes.get("Principled BSDF");p.inputs["Sheen Weight"].default_value=.25 if satin else .18
 p.inputs["Coat Weight"].default_value=.045 if satin else .01
 p.inputs["Specular IOR Level"].default_value=.27
 p.inputs["Coat Roughness"].default_value=.30
 # A real tiled normal image, exported as tangent normal (not Blender-only procedural).
 out=TEX/"reference_fabric_normal.png"
 if not out.exists():
  y,x=np.indices((256,256));h=np.sin(x*math.pi/2)*.045+np.sin(y*math.pi/2)*.045
  v=np.stack((-(np.roll(h,-1,1)-np.roll(h,1,1)), -(np.roll(h,-1,0)-np.roll(h,1,0)),np.ones_like(h)),axis=-1)
  v/=np.linalg.norm(v,axis=-1,keepdims=True);Image.fromarray(((v*.5+.5)*255).astype(np.uint8)).save(out)
 im=bpy.data.images.load(str(out),check_existing=True);im.colorspace_settings.name="Non-Color"
 tex=nt.nodes.new("ShaderNodeTexImage");tex.image=im;normal=nt.nodes.new("ShaderNodeNormalMap");normal.inputs["Strength"].default_value=.22
 nt.links.new(tex.outputs["Color"],normal.inputs["Color"]);nt.links.new(normal.outputs["Normal"],p.inputs["Normal"])
 return m

def dress(body,suit,shoes,rig,ident,identity):
 # Keep the fitted CC0 shirt topology/weights; cut its separate jeans component.
 waist=rig.data.bones["spine_02"].head_local.z
 hip=rig.data.bones["pelvis"].head_local.z
 shoulder=rig.data.bones["upperarm_l"].head_local
 knee=rig.data.bones["calf_l"].head_local.z
 hem=knee-.085 if identity=="F24" else knee-.045
 H=rig.data.bones["head"].tail_local.z
 bm=bmesh.new();bm.from_mesh(suit.data);bm.verts.ensure_lookup_table()
 components=[];seen=set()
 for v in bm.verts:
  if v in seen:continue
  stack=[v];seen.add(v);comp=[]
  while stack:
   a=stack.pop();comp.append(a)
   for e in a.link_edges:
    q=e.other_vert(a)
    if q not in seen:seen.add(q);stack.append(q)
  components.append(comp)
 bmesh.ops.delete(bm,geom=[v for c in components if max(v.co.z for v in c)<waist+.13 for v in c],context="VERTS")
 bm.to_mesh(suit.data);bm.free();suit.data.update()
 assert len(suit.data.vertices)>500
 # Shorten shirt at the waist without tearing its seam, preserving weights.
 low=min(v.co.z for v in suit.data.vertices)
 for v in suit.data.vertices:
  if v.co.z<waist+.03:v.co.z=waist-.018+(v.co.z-low)*.09
 # Colors in linear light, matching the blue satin and emerald fabric reference.
 color=(.009,.018,.09) if identity=="F24" else (.005,.047,.025)
 m=cloth(ident+"_silk" if identity=="F24" else ident+"_emerald_crepe",color,identity=="F24")
 suit.data.materials.clear();suit.data.materials.append(m)
 # Gather the fitted shirt's waist extent; skirt geometry starts under sash.
 near=[v.co.copy() for v in suit.data.vertices if v.co.z<waist+.04]
 rx=max(abs(v.x) for v in near);ymin=min(v.y for v in near);ymax=max(v.y for v in near)
 cy=(ymin+ymax)/2;ry=(ymax-ymin)/2
 # Use actual full-body vertices around hips to establish skirt clearance.
 vs=[v.co.copy() for v in body.data.vertices]
 hipvs=[v for v in vs if hip-.04<v.z<hip+.035 and abs(v.x)<.24]
 if hipvs: hx=max(abs(v.x) for v in hipvs)+.037;hy=max(abs(v.y-cy) for v in hipvs)+.035
 else:hx=rx*1.4;hy=ry*1.4
 rx=max(rx,.105);ry=max(ry,.075);hx=max(hx,rx*1.37);hy=max(hy,ry*1.29)
 # Circular skirt rings with irregular gravity-driven pleats, distinct silhouette/drape.
 N=96;rows=27;verts=[];faces=[]
 for j in range(rows):
  t=j/(rows-1);z=waist-.035+(hem-waist+.035)*t
  f=min(1,t/.27)
  a=(rx+.005)*(1-f)+hx*f+(0.12 if identity=="F24" else .075)*max(0,(t-.27)/.73)
  b=(ry+.006)*(1-f)+hy*f+(0.088 if identity=="F24" else .065)*max(0,(t-.27)/.73)
  for i in range(N):
   q=2*math.pi*i/N
   pleat=(.023*t**1.2)*(math.sin(9*q+1.8*t)+.42*math.sin(15*q-2*t))
   drape=(.018*math.sin(3*q-5*t)+.008*math.sin(7*q+4*t))*t if identity=="F28" else .009*t*math.sin(5*q)
   verts.append(((a+pleat)*math.cos(q),cy+(b+pleat)*math.sin(q),z+drape))
 for j in range(rows-1):
  for i in range(N):
   k=j*N+i;k2=j*N+(i+1)%N;faces.append((k,k2,k2+N,k+N))
 def weights(co):
  t=max(0,min(1,(waist-co.z)/(waist-hem)))
  w=.65*max(0,(t-.16)/.84)
  # smoothly blend left/right thighs; cloth remains coherent around centerline
  l=max(0,min(1,.5+co.x/(max(rx,.08)*2)))
  return [("pelvis",(1-w)*.6),("spine_01",(1-w)*.4),("thigh_l",w*l),("thigh_r",w*(1-l))]
 sk=rig_mesh(ident+"_DrapedSkirt",verts,faces,m,rig,weights)
 uv=sk.data.uv_layers.new(name="Fabric UV")
 for poly in sk.data.polygons:
  indices=[sk.data.loops[i].vertex_index for i in poly.loop_indices]
  seam=any(i%N==0 for i in indices) and any(i%N==N-1 for i in indices)
  for li,vi in zip(poly.loop_indices,indices):
   u=vi%N/N
   if seam and vi%N==0:u=1
   uv.data[li].uv=(u*4,vi//N/(rows-1)*3)
 # Actual waistband is a separately weighted satin band with top/bottom piping.
 bm2=material(ident+"_sash",tuple(c*.65 for c in color),.34)
 wv=[];wf=[]
 for z in [waist-.035,waist+.013]:
  for i in range(N):
   q=2*math.pi*i/N;wv.append(((rx+.005)*math.cos(q),cy+(ry+.006)*math.sin(q),z))
 for i in range(N):wf.append((i,(i+1)%N,(i+1)%N+N,i+N))
 rig_mesh(ident+"_WaistSash",wv,wf,bm2,rig,lambda co:[("pelvis",.6),("spine_01",.4)])
 
 # Keep only exposed arms, head/collar and lower legs. No hidden torso/pelvis geometry.
 # Remove the original jeans-based mask, use actual dressed-body keep regions.
 original_mask=body.vertex_groups["Delete.female_casualsuit01"].index
 shoe_mask=body.vertex_groups["Delete.shoes04"].index
 for mod in list(body.modifiers):
  if mod.type=="MASK" and mod.vertex_group!="body":body.modifiers.remove(mod)
 # Vertex groups provide a geometrically meaningful sleeve cutoff.
 upper=rig.data.bones["upperarm_l"].head_local;elbow=rig.data.bones["lowerarm_l"].head_local
 keep=[]
 for v in body.data.vertices:
  c=v.co
  # Exact original upper garment mask prevents shoulder and sleeve skin intersections.
  covered=any(g.group==original_mask and g.weight>.5 for g in v.groups)
  upper_exposed=(c.z>waist+.055 or (abs(c.x)>upper.x+.08 and c.z>hip+.005)) and not covered
  lower_leg=c.z<hem+.035
  if upper_exposed or lower_leg:keep.append(v.index)
 vg=body.vertex_groups.new(name="ReferenceExposedSkin");vg.add(keep,1,"REPLACE")
 mask=body.modifiers.new("Reference dress exposed skin only","MASK");mask.vertex_group=vg.name
 # New fitted sandal geometry with low heel, not a stiletto that breaks existing foot pose.
 make_sandals(body,shoes,rig,ident,identity)

def make_sandals(body,shoes,rig,ident,identity):
 # Using the exact original shoes' bounds provides reliable clearance around each foot.
 original=[v.co.copy() for v in shoes.data.vertices]
 bpy.data.objects.remove(shoes,do_unlink=True)
 metal=material(ident+"_SandalStraps",(.42,.31,.12) if identity=="F28" else (.45,.49,.52),.26,.72)
 sole=material(ident+"_SandalSole",(.068,.047,.029),.62,.0)
 for side,suf in [(1,"l"),(-1,"r")]:
  foot=rig.data.bones["foot_"+suf].head_local;ball=rig.data.bones["ball_"+suf].head_local
  vv=[v for v in original if v.x*side>0];x0=(min(v.x for v in vv)+max(v.x for v in vv))/2
  ymin=min(v.y for v in vv)+.006;ymax=max(v.y for v in vv)-.008
  center=(ymin+ymax)/2;length=(ymax-ymin)/2
  width=(max(v.x for v in vv)-min(v.x for v in vv))*.43
  z0=min(v.z for v in vv)-.003;N=48
  V=[];F=[]
  for dz in [0,.012]:
   for i in range(N):
    q=2*math.pi*i/N;yy=center+length*math.sin(q)
    ww=width*(.87+.13*math.cos(q+math.pi/2))
    V.append((x0+ww*math.cos(q),yy,z0+dz))
  for i in range(N):F.append((i,(i+1)%N,(i+1)%N+N,i+N))
  F.extend([tuple(reversed(range(N))),tuple(range(N,2*N))])
  def fw(c):
   t=max(0,min(1,(ball.y+.025-c.y)/.05))
   return [("foot_"+suf,1-t),("ball_"+suf,t)]
  rig_mesh(ident+"_SandalSole_"+suf,V,F,sole,rig,fw)
  # Two straps wrap over actual foot: front at the ball, rear around ankle.
  for j,yy in enumerate([ball.y-.016,foot.y-.019]):
   pts=[(x0+width*.94*math.cos(q),yy,z0+.011+(0.033 if j==0 else .063)*math.sin(q)) for q in np.linspace(0,math.pi,22)]
   o=curve_mesh(ident+"_SandalStrap_"+suf+str(j),pts,.005,metal,rig)
   for g in list(o.vertex_groups):o.vertex_groups.remove(g)
   for bname in ["foot_"+suf,"ball_"+suf]:o.vertex_groups.new(name=bname)
   for v in o.data.vertices:
    for n,w in fw(v.co):
     if w>0:o.vertex_groups[n].add([v.index],w,"REPLACE")

def polish_om(suit,shoes,rig,ident):
 p=suit.data.materials[0].node_tree.nodes.get("Principled BSDF");p.inputs["Roughness"].default_value=.79;p.inputs["Specular IOR Level"].default_value=.18
 shoe=shoes.data.materials[0].node_tree.nodes.get("Principled BSDF");shoe.inputs["Roughness"].default_value=.29
 # Waist belt with a visible metal buckle, following original trousers.
 z=rig.data.bones["pelvis"].tail_local.z-.04
 vs=[v.co for v in suit.data.vertices if abs(v.co.z-z)<.025 and abs(v.co.x)<.27]
 if not vs:return
 rx=max(abs(v.x) for v in vs)+.006;cy=(min(v.y for v in vs)+max(v.y for v in vs))/2;ry=(max(v.y for v in vs)-min(v.y for v in vs))/2+.005
 n=72;mat=material(ident+"_leather_belt",(.012,.009,.007),.43)
 vv=[(rx*math.cos(2*math.pi*i/n),cy+ry*math.sin(2*math.pi*i/n),z+d) for d in [-.014,.014] for i in range(n)]
 ff=[(i,(i+1)%n,(i+1)%n+n,i+n) for i in range(n)]
 rig_mesh(ident+"_Belt",vv,ff,mat,rig,lambda co:[("pelvis",1)])
 buck=material(ident+"_belt_buckle",(.24,.18,.10),.23,.83)
 # curve_mesh binds to head by default, rebind to pelvis.
 o=curve_mesh(ident+"_Buckle",[(-.024,cy-ry-.003,z-.011),(.024,cy-ry-.003,z-.011),(.024,cy-ry-.003,z+.011),(-.024,cy-ry-.003,z+.011)],.0028,buck,rig,True)
 for g in list(o.vertex_groups):o.vertex_groups.remove(g)
 g=o.vertex_groups.new(name="pelvis");g.add(list(range(len(o.data.vertices))),1,"REPLACE")

def fashion_glasses(eye,rig,ident):
 # Low-profile black wraparound lenses, rounded rectangular outline.
 pts=[v.co.copy() for v in eye.data.vertices];front=min(v.y for v in pts)
 centers=[sum((v for v in pts if v.x*s>0),Vector())/len([v for v in pts if v.x*s>0]) for s in (-1,1)]
 frame=material(ident+"_black_acetate",(.009,.007,.006),.24,.08)
 lens=material(ident+"_smoke_lenses",(.012,.015,.017),.19,.15)
 p=lens.node_tree.nodes.get("Principled BSDF");p.inputs["Coat Weight"].default_value=.28
 for c in centers:
  rx=abs(c.x)*.94;rz=rx*.49;y=front-.02
  xy=[]
  for q in np.linspace(0,2*math.pi,56,endpoint=False):
   x=math.copysign(abs(math.cos(q))**.55,math.cos(q));z=math.copysign(abs(math.sin(q))**.70,math.sin(q))
   xy.append((c.x+rx*x,y+.010*(abs(x)**2),c.z+rz*z+x*.004*(1 if c.x>0 else -1)))
  curve_mesh(ident+"_goggle_rim",xy,.0037,frame,rig,True)
  vv=[(c.x,y-.003,c.z)]+[(x,yy-.001,z) for x,yy,z in xy]
  rig_mesh(ident+"_smoke_lens",vv,[(0,i+1,(i+1)%len(xy)+1) for i in range(len(xy))],lens,rig,lambda co:[("head",1)])
  s=1 if c.x>0 else -1
  curve_mesh(ident+"_temple",[(c.x+s*rx,y+.008,c.z+.009),(s*.081,y+.05,c.z+.009),(s*.085,y+.12,c.z-.01)],.0037,frame,rig)
 gap=abs(centers[0].x)
 curve_mesh(ident+"_bridge",[(-gap*.21,front-.016,centers[0].z+.008),(0,front-.025,centers[0].z+.012),(gap*.21,front-.016,centers[1].z+.008)],.0034,frame,rig)

def enhance_skin(body,identity):
 m=body.data.materials[0];nt=m.node_tree;p=nt.nodes.get("Principled BSDF")
 im=next(n.image for n in nt.nodes if n.type=="TEX_IMAGE" and n.name=="DiffuseTexture")
 # preserve actual photographic UV detail, adjust warmth and saturation to reference.
 fp=Path(bpy.path.abspath(im.filepath));im2=Image.open(fp).convert("RGB")
 arr=np.array(im2).astype(np.float32)/255.;gamma=1.17 if identity=="OM" else 1.09 if identity=="F24" else 1.15
 arr=arr**gamma;arr*=np.array([1.045,.985,.92] if identity!="F24" else [1.035,.99,.95])
 gray=arr@np.array([.299,.587,.114]);arr=np.clip(gray[:,:,None]+1.18*(arr-gray[:,:,None]),0,1)
 # Source anatomical lip vertex group and UVs: subtle natural pigment, no copied reference pixels.
 w,h=im2.size;mask=Image.new("L",(w,h));draw=ImageDraw.Draw(mask)
 vg=body.vertex_groups.get("lips")
 if vg:
  group=vg.index;uv=body.data.uv_layers.active.data
  val=[sum(g.weight for g in v.groups if g.group==group) for v in body.data.vertices]
  for poly in body.data.polygons:
   intensity=sum(val[i] for i in poly.vertices)/len(poly.vertices)
   if intensity>.2:
    pts=[(uv[i].uv.x*(w-1),(1-uv[i].uv.y)*(h-1)) for i in poly.loop_indices]
    draw.polygon(pts,fill=round(min(1,intensity)*255))
  mask=mask.filter(ImageFilter.GaussianBlur(2.2))
  amount=np.array(mask).astype(np.float32)/255*({"OM":.12,"F24":.30,"F28":.33}[identity])
  tint=np.array([.59,.235,.22] if identity=="F24" else [.59,.22,.18] if identity=="F28" else [.58,.29,.23])
  arr=arr*(1-amount[:,:,None])+tint*amount[:,:,None]
 # Low-amplitude photographic-grain modulation: visibly present only in close render.
 rng=np.random.default_rng(180 if identity=="OM" else 240 if identity=="F24" else 280)
 grain=rng.normal(0,.007,arr.shape[:2]).astype(np.float32)
 arr=np.clip(arr+grain[:,:,None],0,1)
 out=TEX/(body.name+"_reference_skin.jpg");Image.fromarray(np.clip(arr*255,0,255).astype(np.uint8)).save(out,quality=97)
 set_tex(body,out);p.inputs["Roughness"].default_value=.44;p.inputs["Specular IOR Level"].default_value=.30

def restyle_hair(hair,rig,ident,identity):
 # Deform existing licensed hair cards coherently; original skin weights preserved.
 h=rig.data.bones["head"].tail_local.z;neck=rig.data.bones["neck_01"].head_local.z
 for v in hair.data.vertices:
  x,y,z=v.co
  if identity=="OM":
   t=max(0,min(1,(z-(h-.115))/.125))
   v.co.x=x*(1+.13*t)+.012*t*math.sin(25*y+9*x)
   v.co.z=z+.034*t+.008*t*math.sin(90*x+44*y)
  elif identity=="F24":
   # Ponytail swept into a low pinned bun, leaving visible crown part and flyaways.
   if z<neck+.04 and y>-.036:
    t=max(0,min(1,(neck+.04-z)/.38));v.co.z=z+(neck+.04-z)*.85;v.co.y=y+.025*math.sin(t*math.pi)
    v.co.x=x*.7
  else:
   t=max(0,min(1,(h-.12-z)/.55));v.co.x=x*(1+.13*t)+.025*t*math.sin(27*z+10*x)
   v.co.y=y+.017*t*math.sin(26*z+6*x)
 # Deep dark hair with moderate shine rather than plastic.
 bs=hair.data.materials[0].node_tree.nodes.get("Principled BSDF");bs.inputs["Roughness"].default_value=.47;bs.inputs["Specular IOR Level"].default_value=.24
 sculpt_locks(hair,rig,ident,identity)

def sculpt_locks(hair,rig,ident,identype):
 h=rig.data.bones["head"].tail_local.z;head=rig.data.bones["head"].head_local.z
 scale=(h-head)/.145
 base=(.033,.018,.010) if identype=="F24" else (.016,.009,.006)
 mats=[material(ident+"_hair_lock_"+str(i),tuple(c*(.74+i*.18) for c in base),.47,.0) for i in range(4)]
 V=[];F=[];M=[];UV=[]
 # A true alpha-strand texture, deterministically generated, for narrow sculpted cards.
 texfile=TEX/(identype+"_hair_strands.png")
 if not texfile.exists():
  rng=np.random.default_rng(182 if identype=="OM" else 242 if identype=="F24" else 282)
  W,H=128,512;y,x=np.indices((H,W));strand=np.zeros((H,W));alpha=np.zeros((H,W))
  for j in range(48):
   center=rng.uniform(5,W-5)+rng.uniform(.25,2)*np.sin(y/85+rng.uniform(0,6.28))
   radius=rng.uniform(.43,1.8)
   g=np.exp(-((x-center)/radius)**2);strand+=g*rng.uniform(.3,.9);alpha=np.maximum(alpha,g)
  strand=np.clip(strand,0,1)
  rgb=np.zeros((H,W,4));rgb[:,:,:3]=np.array([52,32,20] if identype=="F24" else [33,22,15])*(.53+.62*strand[:,:,None])
  edge=np.clip(np.minimum(x,W-1-x)/8,0,1);tip=np.clip((H-1-y)/45,0,1)
  rgb[:,:,3]=np.clip(alpha*2,0,1)*edge*tip*255;Image.fromarray(rgb.astype(np.uint8),"RGBA").save(texfile)
 im=bpy.data.images.load(str(texfile),check_existing=True)
 for m in mats:
  nt=m.node_tree;bs=nt.nodes.get("Principled BSDF");tx=nt.nodes.new("ShaderNodeTexImage");tx.image=im
  nt.links.new(tx.outputs["Color"],bs.inputs["Base Color"]);nt.links.new(tx.outputs["Alpha"],bs.inputs["Alpha"]);m.surface_render_method="DITHERED"
 def lock(points,width,mi,phase=0):
  pts=[Vector((x*scale,y*scale,h+z*scale)) for x,y,z in points]
  # Embed near the scalp: no visible cut-off hair-card roots.
  pts[0].z-=.024*scale
  sample=[]
  for k in range(len(pts)-1):
   a=pts[max(0,k-1)];b=pts[k];c=pts[k+1];d=pts[min(len(pts)-1,k+2)]
   for q in range(7):
    t=q/7;sample.append(.5*((2*b)+(-a+c)*t+(2*a-5*b+4*c-d)*t*t+(-a+3*b-3*c+d)*t*t*t))
  sample.append(pts[-1])
  # layered intersecting ribbons, not a smooth tubular lock
  for cidx in range(4):
   start=len(V);angle=cidx*math.pi/4
   for j,p in enumerate(sample):
    t=j/(len(sample)-1);tangent=(sample[min(j+1,len(sample)-1)]-sample[max(0,j-1)]).normalized()
    normal=tangent.cross(Vector((0,1,0)))
    if normal.length<1e-6:normal=tangent.cross(Vector((1,0,0)))
    normal.normalize();binormal=tangent.cross(normal).normalized()
    across=normal*math.cos(angle)+binormal*math.sin(angle)
    r=width*scale*(.80+.18*math.sin(math.pi*t))*max(.035,(1-t)**.52)
    pp=p+normal*(cidx-1.5)*.0008*scale
    for side in (-1,1):
     V.append(tuple(pp+across*r*side));UV.append(((side+1)/2,t))
   for j in range(len(sample)-1):
    k=start+2*j;F.append((k,k+1,k+3,k+2));M.append(mi)
 if identype=="OM":
  for k in range(9):
   x=-.052+k*.012;phase=k*.7
   lock([(x*.65,.025,-.010),(x+.006,.004,.009+.008*math.sin(phase)),(x+.018,-.041,.010),(x+.007,-.091,-.008),(x-.013,-.112,-.020-.012*math.sin(phase))],.011+k%3*.001,k%4,phase)
 elif identype=="F24":
  for side in [-1,1]:
   for k in range(6):
    x=side*(.014+.007*k);shift=.004*k
    lock([(x*.2,-.018,.006),(side*(.039+shift),-.057,.006-.003*k),(side*(.069+shift),-.077,-.030-.005*k),(side*.081,-.034,-.079),(side*.074,.037,-.083)],.008+k%2*.001,k%4,k)
   # face framing tendrils, attached near the temples.
   lock([(side*.071,-.045,-.025),(side*.08,-.084,-.055),(side*.078,-.092,-.106),(side*.091,-.072,-.151),(side*.085,-.081,-.205)],.0055,2)
   lock([(side*.071,.045,-.051),(side*.048,.098,-.096),(side*.032,.106,-.13),(side*.010,.081,-.15)],.015,1)
 else:
  for side in [-1,1]:
   for k in range(6):
    x=side*(.067+.005*k);length=.30+.027*k if side<0 else .21+.023*k
    lock([(side*(.022+.003*k),-.021,.004),(side*.072,-.075,-.047),(x,-.086-.004*k,-.13),(x+side*.017,-.075-.004*k,-.21),(x-side*.010,-.115-.003*k,-length),(x+side*.01,-.117-.002*k,-length-.075)],.010+.001*(k%3),k%4,k)
 def weight(co):
  t=min(.62,max(0,(head-.10*scale-co.z)/(.38*scale))) if identype=="F28" else 0
  return [("head",1-t),("spine_03",t)]
 if V:
  o=rig_mesh(ident+"_SculptedHairLocks",V,F,mats[0],rig,weight)
  for m in mats[1:]:o.data.materials.append(m)
  uv=o.data.uv_layers.new(name="Strand UV")
  for p,mi in zip(o.data.polygons,M):
   p.material_index=mi
   for li in p.loop_indices:uv.data[li].uv=UV[o.data.loops[li].vertex_index]

def earrings(rig,ident,identity):
 head=rig.data.bones["head"];h=head.head_local.z
 # Place small pendants at lower ears, with actual geometry attached to head.
 metal=material(ident+"_jewelry",(.50,.38,.18) if identity=="F28" else (.55,.59,.62),.21,.85)
 pearl=material(ident+"_pearl",(.75,.66,.49) if identity=="F28" else (.84,.84,.85),.22,.14)
 for s in [-1,1]:
  x=s*.074;y=-.037;z=h-.005
  curve_mesh(ident+"_earring_loop",[(x,y+.006*math.cos(t),z+.006*math.sin(t)) for t in np.linspace(0,2*math.pi,30,endpoint=False)],.0014,metal,rig,True)
  # teardrop pendant
  vv=[];ff=[];n=16
  for j in range(7):
   t=j/6;rad=.0045*math.sin(math.pi*(.04+.92*t))
   for i in range(n):
    q=2*math.pi*i/n;vv.append((x+rad*math.cos(q),y+rad*math.sin(q),z-.007-.013*t))
  for j in range(6):
   for i in range(n):ff.append((j*n+i,j*n+(i+1)%n,(j+1)*n+(i+1)%n,(j+1)*n+i))
  rig_mesh(ident+"_earring_pendant",vv,ff,pearl,rig,lambda co:[("head",1)])

args=sys.argv[sys.argv.index("--")+1:] if "--" in sys.argv else ["OM-A","F24-A","F28-A"]
for a in args:
 identity,stage=a.rsplit("-",1)
 assert stage=="A" and identity in ("OM","F24","F28")
 create(identity,stage)
