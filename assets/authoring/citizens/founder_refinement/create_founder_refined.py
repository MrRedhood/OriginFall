"""Original individually sculpted founder head/neck/hair refinements.
Preserve canonical existing body archetypes, bone rest positions and low tiers.
Candidate high mesh is exported separately for exact old-rig/native-clip graft.
"""
import bpy,pathlib,json,sys,math,shutil,hashlib
from mathutils import Vector
from math import sin,cos,pi,exp,sqrt,atan2
ROOT=pathlib.Path(__file__).resolve().parents[4]
args=sys.argv[sys.argv.index('--')+1:];baseline=pathlib.Path(args[0]);selected=args[1] if len(args)>1 else None
# Isolate exact current original authoring helpers; do not change parent checkout.
deps=ROOT/'qa/base_authoring/assets/authoring/citizens';deps.mkdir(parents=True,exist_ok=True)
for n in ['create_hominins.py','citizen_realistic_geometry.py','citizen_realistic_materials.py']:shutil.copy2(baseline/'assets/authoring/citizens'/n,deps/n)
# Import locally copied authoring functions. The module's directory constants
# are redirectable only via file location, so copy in a deep, isolated path.
sys.path.insert(0,str(deps));import create_hominins as orig
sys.path.insert(0,str(pathlib.Path(__file__).resolve().parent));from founder_spec import SPECS,width,mouth_q,QMIN,head_uv,hair_uv,eye_uv,ear_uv,lid_uv
reg=json.loads((baseline/'world_generation/game/data/citizen_visual_registry.json').read_text());rows={r['id']:r for r in reg['archetypes']}

def lerp(a,b,t):return a+(b-a)*t

class HeadBuilder:
 def __init__(self,m):self.m=m;self.faces_uv={}
 def push(self,pos,w):self.m.v.append(tuple(pos));self.m.w.append({k:v for k,v in w.items() if v>1e-7});return len(self.m.v)-1
 def face(self,indices,uv):
  k=len(self.m.f);self.m.f.append(tuple(indices));self.m.m.append(11)
  assert len(indices)==len(uv);self.faces_uv[k]=dict(zip(indices,uv))
 def sphere(self,c,rad,n,lat,uvfunc,bone='head',wave=0,phase=0):
  rows=[]
  for j in range(1,lat):
   t=pi*j/lat;row=[]
   for i in range(n):
    a=2*pi*i/n;r=sin(t)*(1+wave*cos(5*a+t*2+phase))
    row.append(self.push((c[0]+rad[0]*r*cos(a),c[1]+rad[1]*r*sin(a),c[2]+rad[2]*cos(t)),{bone:1}))
   rows.append(row)
  top=self.push((c[0],c[1],c[2]+rad[2]),{bone:1});bottom=self.push((c[0],c[1],c[2]-rad[2]),{bone:1})
  for i in range(n):
   j=(i+1)%n;u0=i/n;u1=(i+1)/n
   self.face([top,rows[0][i],rows[0][j]],[uvfunc((u0+u1)*.5,1),uvfunc(u0,1-1/lat),uvfunc(u1,1-1/lat)])
   for k in range(len(rows)-1):
    v0=1-(k+1)/lat;v1=1-(k+2)/lat
    self.face([rows[k][i],rows[k+1][i],rows[k+1][j],rows[k][j]],[uvfunc(u0,v0),uvfunc(u0,v1),uvfunc(u1,v1),uvfunc(u1,v0)])
   self.face([bottom,rows[-1][j],rows[-1][i]],[uvfunc((u0+u1)*.5,0),uvfunc(u1,1/lat),uvfunc(u0,1/lat)])
 def braid(self,points,radii,n=12):
  rows=[]
  for j,(p,rad) in enumerate(zip(points,radii)):
   D=Vector(points[min(j+1,len(points)-1)])-Vector(points[max(j-1,0)]);D.normalize();X=Vector((1,0,0));X=(X-D*D.dot(X)).normalized();Y=D.cross(X).normalized()
   row=[]
   for i in range(n):
    a=2*pi*i/n;rr=rad*(1+.19*cos(3*a+j*1.06));row.append(self.push(Vector(p)+rr*(cos(a)*X+sin(a)*Y),{'head':1}))
   rows.append(row)
  for j in range(len(rows)-1):
   for i in range(n):
    k=(i+1)%n;u=i/n;v=(i+1)/n;t=j/(len(rows)-1);q=(j+1)/(len(rows)-1)
    self.face([rows[j][i],rows[j][k],rows[j+1][k],rows[j+1][i]],[hair_uv(u,t),hair_uv(v,t),hair_uv(v,q),hair_uv(u,q)])
  for j,rev in [(0,True),(len(rows)-1,False)]:
   ids=rows[j][::-1] if rev else rows[j];self.face(ids,[hair_uv(i/n,j/(len(rows)-1)) for i in range(n)])

def make_head(name,p,b,m,s):
 h=p['h'];shoulder=b['chest'][1][2];neck=b['neck'][1][2];chin=neck+.004*h;hh=h-chin
 rx=h*.052*p['skull']*(.98+.015*(p['var']%4))*s['face_width'];ry=rx*.91
 builder=HeadBuilder(m)
 def g(xn,q,cx,cz,sx,sz):return exp(-((xn-cx)/sx)**2-((q-cz)/sz)**2)
 def front_y(q,x):
  q=max(0,min(1,q));R=width(q,s)*rx;fx=max(-.998,min(.998,x/max(.001,R)));f=sqrt(max(0,1-fx*fx))**.79;xn=x/rx
  y=-ry*(.67*width(q,s)+.33*sqrt(width(q,s)))*f
  # Continuous nasal bridge, nasal tip and alar wings; not a triangular add-on.
  y-=ry*(s['nose_proj']*g(xn,q,0,.413,s['nose_width'],.090)+s['bridge']*g(xn,q,0,.542,.103,.163)+.093*(g(xn,q,-s['nose_width']*.78,.369,.095,.043)+g(xn,q,s['nose_width']*.78,.369,.095,.043)))
  # Sculpted orbital sockets and cheekbones, small individual brow differences.
  y+=ry*.105*(g(xn,q,-s['eye_sep'],s['eye_q'],.205,.075)+g(xn,q,s['eye_sep'],s['eye_q'],.205,.075))
  y-=ry*(.080 if name=='om' else .055)*(g(xn,q,-s['eye_sep'],s['eye_q']+.083,.255,.057)+g(xn,q,s['eye_sep'],s['eye_q']+.083,.255,.057))
  y-=ry*(.080+.045*(s['cheek']-1))*(g(xn,q,-.49,.445,.23,.105)+g(xn,q,.49,.445,.23,.105))
  # Lips and chin remain on the same surface.
  mq=mouth_q(xn,s);lipedge=exp(-(abs(xn)/max(.001,s['mouth_width']*.77))**4)
  y-=ry*(.075*exp(-((q-mq-.014)/.027)**2)+.097*exp(-((q-mq+.016)/.029)**2))*lipedge
  y+=ry*.028*exp(-((q-mq)/.0065)**2)*lipedge
  y-=ry*s['chin_proj']*g(xn,q,0,.095,.45,.075)
  # Very slight natural off-axis asymmetry, no rigid mirrored doll face.
  y-=ry*.006*xn*sin(pi*q)*s['part']
  return y-.002*h
 def skin_point(a,q):
  R=width(q,s)*rx;x=R*cos(a)
  if sin(a)<0:y=front_y(q,x)
  else:y=ry*(.70*width(q,s)+.30*sqrt(width(q,s)))*sin(a)+.003*h*sin(pi*q)
  lift=.052*hh*max(0,1-q/.25)**1.5*(abs(cos(a))**1.5+.40*max(0,sin(a)))
  return Vector((x,y,chin+hh*q+lift))
 def surface_uv(x,q):
  R=width(max(0,min(1,q)),s)*rx;f=max(-.999,min(.999,x/max(1e-5,R)))
  return head_uv(2*pi-math.acos(f),q)
 # Fully continuous skin neck and head. The lower ring is embedded in the
 # existing fitted collar; the jaw is sculpted into the throat, not a cap
 # separated from a cylinder. Bone blending only near original neck joint.
 N=40;secs=[]
 for z,rxn,ryn,cy,w in [(shoulder+.020*h,.0285*h,.029*h,0,{'chest':.35,'neck':.65}),(shoulder+.041*h,.027*h,.026*h,.001*h,{'neck':1}),(chin-.022*h,.0265*h,.0256*h,.004*h,{'neck':.85,'head':.15}),(chin-.010*h,.027*h,.027*h,.003*h,{'neck':.56,'head':.44})]:
  q=max(QMIN,(z-chin)/hh);rr=[]
  for i in range(N):
   a=2*pi*i/N;y=cy+ryn*sin(a)
   rr.append(builder.push((rxn*cos(a),y,z),w))
  secs.append((q,rr))
 qlist=[0,.035,.07,.105,.145,.18,.215,.233,.247,.260,.28,.31,.345,.37,.388,.408,.43,.452,.475,.50,.53,.555,.575,.595,.62,.65,.68,.715,.75,.79,.83,.875,.92,.96,1.]
 for q in qlist:
  rr=[];amt=max(0,1-q/.065)*.28;w={'head':1-amt,'neck':amt}
  for i in range(N):rr.append(builder.push(skin_point(2*pi*i/N,q),w))
  secs.append((q,rr))
 for j in range(len(secs)-1):
  q0,lo=secs[j];q1,hi=secs[j+1]
  for i in range(N):
   ii=(i+1)%N;a=2*pi*i/N;aa=2*pi*(i+1)/N
   builder.face([lo[i],lo[ii],hi[ii],hi[i]],[head_uv(a,q0),head_uv(aa,q0),head_uv(aa,q1),head_uv(a,q1)])
 # Fully enclosed at scalp (inside hair), lower collar remains embedded.
 builder.face(secs[-1][1],[head_uv(i*2*pi/N,1) for i in range(N)])
 # Interpolate the actual generated visible front mesh surface, not only
 # the mathematical sculpt, to prevent partial occlusion of eye whites
 # after triangulation. PBR eyelids then meet the actual sculpted skin.
 def actual_y(q,x):
  q=min(qlist[-1],max(qlist[0],q));hits=[]
  j=next((j for j in range(len(qlist)-1) if qlist[j]<=q<=qlist[j+1]),len(qlist)-2)
  za=chin+hh*q
  for k in range(N//2,N):
   aa=2*pi*k/N;bb=2*pi*(k+1)/N
   v=[skin_point(aa,qlist[j]),skin_point(bb,qlist[j]),skin_point(bb,qlist[j+1]),skin_point(aa,qlist[j+1])]
   # Account for either quad diagonal that the exporter may triangulate.
   for A,B,C in [(v[0],v[1],v[2]),(v[0],v[2],v[3]),(v[0],v[1],v[3]),(v[1],v[2],v[3])]:
    den=(B.z-C.z)*(A.x-C.x)+(C.x-B.x)*(A.z-C.z)
    if abs(den)<1e-10:continue
    u=((B.z-C.z)*(x-C.x)+(C.x-B.x)*(za-C.z))/den
    v0=((C.z-A.z)*(x-C.x)+(A.x-C.x)*(za-C.z))/den;w=1-u-v0
    if min(u,v0,w)>=-1e-5:hits.append(u*A.y+v0*B.y+w*C.y)
  return min(hits) if hits else front_y(q,x)
 eyeq=s['eye_q'];ex=rx*s['eye_width']*1.16;ez=hh*s['eye_height']*.84
 for sg in [-1,1]:
  cx=sg*rx*s['eye_sep'];z0=chin+hh*eyeq
  def eye_shape(a,t):
   # Natural elongated almond, tapered corners and slight personal tilt.
   dx=ex*cos(a)*t
   dz=ez*sin(a)*t*(1-.33*abs(cos(a)))+s['eye_tilt']*hh*sg*cos(a)*t
   x=cx+dx;z=z0+dz;q=(z-chin)/hh
   return x,z,q,dx,dz
  # Small curved visible eye surface with iris texture and no separate
  # protruding cartoon pupil or eyebrow tube.
  n=24;prev=None;rowsx=[]
  center=builder.push((cx,actual_y(eyeq,cx)-.00230*h,z0),{'head':1})
  for frac in (.40,.76,1.0):
   rr=[];uvs=[]
   for i in range(n):
    a=2*pi*i/n;x,z,q,dx,dz=eye_shape(a,frac)
    bulge=.00120*h+.00110*h*(1-frac*frac)
    rr.append(builder.push((x,actual_y(q,x)-bulge,z),{'head':1}));uvs.append(eye_uv(.5+dx/(2*ex),.5+(dz-s['eye_tilt']*hh*sg*cos(a)*frac)/(2*ez)))
   rowsx.append((rr,uvs))
  rr,uvs=rowsx[0]
  for i in range(n):j=(i+1)%n;builder.face([center,rr[i],rr[j]],[eye_uv(.5,.5),uvs[i],uvs[j]])
  for z in range(len(rowsx)-1):
   a,au=rowsx[z];bb,bu=rowsx[z+1]
   for i in range(n):j=(i+1)%n;builder.face([a[i],bb[i],bb[j],a[j]],[au[i],bu[i],bu[j],au[j]])
  # Sculpt two rounded lid bands, tapering into the adjacent skin.
  # Lower lid shallower than upper. Shared opening ring supplies smooth
  # curvature and the small skin/lash atlas tile gives a natural rim.
  inner=rowsx[-1][0];lidrows=[inner];lidv=[.04]
  for frac,offset,vv in [(1.075,.00105,.43),(1.20,.00020,.95)]:
   row=[]
   for i in range(n):
    a=2*pi*i/n;x,z,q,_,_=eye_shape(a,frac)
    z+=ez*(.13 if frac>1.1 else .07)*sin(a)*(1 if sin(a)>0 else .60);q=(z-chin)/hh
    y=actual_y(q,x)-offset*h
    row.append(builder.push((x,y,z),{'head':1}))
   lidrows.append(row);lidv.append(vv)
  for kk in range(len(lidrows)-1):
   a,bb=lidrows[kk:kk+2]
   for i in range(n):
    j=(i+1)%n;u0=i/n;u1=(i+1)/n
    builder.face([a[i],bb[i],bb[j],a[j]],[lid_uv(u0,lidv[kk]),lid_uv(u0,lidv[kk+1]),lid_uv(u1,lidv[kk+1]),lid_uv(u1,lidv[kk])])
  # Anatomically shaped external ear, small concha and rim, no separate
  # oversized spherical ear blob. UV maps the warm ear tile.
  n=18;earz=chin+hh*.49;ear_y=.006*h;earx=sg*rx*.93;ey=.0115*h*s['ear'];ez2=.0175*h*s['ear']
  rings=[]
  for rad,offset in [(1,.0015*h),(.82,.006*h),(.50,.0032*h),(.15,.0017*h)]:
   rr=[];uvs=[]
   for i in range(n):
    a=2*pi*i/n;u=cos(a);v=sin(a)
    x=earx+sg*(offset+.003*h*rad*abs(u));y=ear_y+ey*rad*u*(.83+.17*v);z=earz+ez2*rad*v
    rr.append(builder.push((x,y,z),{'head':1}));uvs.append(ear_uv(.5+.49*rad*u,.5+.49*rad*v))
   rings.append((rr,uvs))
  for k in range(len(rings)-1):
   a,au=rings[k];bb,bu=rings[k+1]
   for i in range(n):j=(i+1)%n;builder.face([a[i],a[j],bb[j],bb[i]],[au[i],au[j],bu[j],bu[i]])
  rr,uvs=rings[-1];builder.face(rr,uvs)
 # Individual, natural scalp line and swept lock volume; no generic helmet.
 n=40;levels=12;hairrows=[];style=s['hair'];part=s['part']
 def hair_point(a,t):
  front=max(0,-sin(a));back=max(0,sin(a))
  q0=.56+(s['hairline']-.56)*front-.105*back+.032*sin(2*a+part)*front+.021*cos(5*a+s['seed'])+.008*sin(13*a+part)*front
  if name=='om':q0-=.025*front*exp(-((cos(a)-part)/.42)**2)
  elif name=='mira':q0+=.035*front*exp(-(cos(a)/.20)**2)-.028*front*exp(-((abs(cos(a))-.64)/.23)**2)
  elif name=='ananya':q0-=.050*front*exp(-((cos(a)-part)/.58)**2)+.015*cos(15*a)*front
  elif name=='kavya':q0+=.035*front*exp(-((cos(a)-part)/.25)**2)-.035*front*exp(-((abs(cos(a))-.72)/.27)**2)
  if style==4:q0-=.040*front*exp(-((cos(a)-part)/.45)**2)
  q=q0+(1-q0)*t;R=width(q,s)*rx;sk=skin_point(a,q)
  # Integrated subtle scalp ridges create direction/part in silhouette.
  wave=(.016*cos(11*a+5*t+part)+.012*sin(7*a-4*t))*sin(pi*t)
  vol=rx*(.024+.075*sin(pi*t)+wave+.012*sin(4*a+part)*sin(pi*t))
  if style==4:vol+=rx*.17*exp(-((cos(a)-.39)/.58)**2)*front*sin(pi*t)**.85
  if style==0:vol+=rx*.018*cos(7*a-8*t)*sin(pi*t)
  off=Vector((cos(a),sin(a),.16*sin(pi*t)))*vol
  if t==0:off=Vector((cos(a),sin(a),0))*rx*.014
  return sk+off+Vector((0,0,.004*h+.004*h*sin(pi*t)))
 for j in range(levels):
  t=1-(1-j/(levels-1))**1.30;hairrows.append([builder.push(hair_point(2*pi*i/n,t),{'head':1}) for i in range(n)])
 for j in range(levels-1):
  for i in range(n):
   k=(i+1)%n;t=1-(1-j/(levels-1))**1.30;tt=1-(1-(j+1)/(levels-1))**1.30
   builder.face([hairrows[j][i],hairrows[j][k],hairrows[j+1][k],hairrows[j+1][i]],[hair_uv(i/n,t),hair_uv((i+1)/n,t),hair_uv((i+1)/n,tt),hair_uv(i/n,tt)])
 builder.face(hairrows[-1],[hair_uv(i/n,1) for i in range(n)])
 # Existing style families, refined into distinct meaningful volumes.
 if name=='om':
  builder.sphere((.003*h,ry*.84,chin+hh*.70),(.025*h,.024*h,.025*h),14,6,hair_uv,wave=.030,phase=part)
 elif name=='mira':
  builder.sphere((-.004*h,ry*.88,chin+hh*.49),(.030*h,.027*h,.034*h),16,6,hair_uv,wave=.035,phase=part)
  pts=[(-.004*h,ry*.96,chin+hh*.35),(-.006*h,ry*1.13,chin+hh*.21),(-.008*h,ry*1.25,chin+hh*.04),(-.012*h,ry*1.35,chin-.018*h),(-.016*h,ry*1.41,chin-.043*h),(-.018*h,ry*1.42,chin-.067*h)]
  builder.braid(pts,[.017*h,.018*h,.018*h,.016*h,.013*h,.007*h],12)
 elif name=='kavya':
  builder.sphere((-.005*h,ry*.88,chin+hh*.40),(.033*h,.030*h,.033*h),16,7,hair_uv,wave=.045,phase=part)
 elif name=='ishita':
  # Sculpted side-swept integrated surface already carries volume; add one
  # tapered lock following scalp direction instead of a forehead sphere.
  rows=[]
  for j in range(5):
   t=.12+.63*j/4;ang=part+4.72+.18*j/4;radial=[]
   for i in range(5):
    a=ang+(i-2)*.07*sin(pi*(j+1)/6);pt=hair_point(a,t)+Vector((cos(a),sin(a),.2))*(.003*h*sin(pi*(j+1)/6))
    radial.append(builder.push(pt,{'head':1}))
   rows.append(radial)
  for j in range(4):
   for i in range(4):builder.face([rows[j][i],rows[j][i+1],rows[j+1][i+1],rows[j+1][i]],[hair_uv(i/4,j/4),hair_uv((i+1)/4,j/4),hair_uv((i+1)/4,(j+1)/4),hair_uv(i/4,(j+1)/4)])
 return builder.faces_uv

def mats_for(aid,p,name):
 skin=p['skin'];cloth=p['cloth'];hair=p['hair'];mat=orig.mat
 mats=[mat(aid+'_woven_overgarment',cloth,.92),mat(aid+'_skin',skin,.68),mat(aid+'_leather',tuple(x*.47 for x in cloth)),mat(aid+'_trouser',tuple(x*.73 for x in cloth)),mat(aid+'_hair',hair,.7),mat(aid+'_eye',(.31,.28,.24),.52),mat(aid+'_iris',(.035,.027,.019),.35),mat(aid+'_fastener',(.35,.22,.10)),mat(aid+'_lip',orig.mix(skin,(.28,.085,.06),.24)),mat(aid+'_cloth_seam',tuple(c*.91 for c in cloth),.96),mat(aid+'_hair_variation',tuple(c*.94 for c in hair),.76)]
 from citizen_realistic_materials import augment_materials
 augment_materials(mats)
 hm=mat(aid+'_refined_face_hair_atlas',(1,1,1),.68);nd=hm.node_tree.nodes;lk=hm.node_tree.links;bs=nd['Principled BSDF']
 for k,y,lin in [('albedo',180,False),('normal',-110,True),('roughness',-380,True)]:
  im=bpy.data.images.load(str(ROOT/'qa/atlas'/name/(name+'_'+k+'.png')),check_existing=False);im.name=name+'_founder_'+k;im.colorspace_settings.name='Non-Color' if lin else 'sRGB';im.pack()
  tex=nd.new('ShaderNodeTexImage');tex.image=im;tex.location=(-450,y);tex.extension='EXTEND'
  if k=='albedo':lk.new(tex.outputs['Color'],bs.inputs['Base Color'])
  elif k=='normal':
   nm=nd.new('ShaderNodeNormalMap');nm.inputs['Strength'].default_value=.70;nm.location=(-100,-100);lk.new(tex.outputs['Color'],nm.inputs['Color']);lk.new(nm.outputs['Normal'],bs.inputs['Normal'])
  else:
   sp=nd.new('ShaderNodeSeparateColor');sp.mode='RGB';sp.location=(-120,-340);lk.new(tex.outputs['Color'],sp.inputs['Color']);lk.new(sp.outputs['Green'],bs.inputs['Roughness'])
 mats.append(hm);return mats

def main():
 for name,aid in reg['founder_bindings'].items():
  if selected and name!=selected:continue
  for o in list(bpy.data.objects):bpy.data.objects.remove(o,do_unlink=True)
  bpy.data.orphans_purge(do_local_ids=True,do_linked_ids=True,do_recursive=True)
  r=rows[aid];p=orig.shape_params(0,'adult',r['sex'],r['variant']);b=orig.bones_for(p);assert round(p['h'],4)==r['height_m']
  data=orig.close_mesh(p,b,orig.Mesh)
  shoulder=b['chest'][1][2]
  cut=next(i for i,(v,w) in enumerate(zip(data.v,data.w)) if v[2]>shoulder and w.get('neck',0)>.6 and w.get('chest',0)>.3)
  # Retain the exact existing fully covered body topology, continuous
  # shoulder branches, hand/leg joints, tunic, footwear and original design.
  first=next(i for i,f in enumerate(data.f) if any(v>=cut for v in f))
  assert all(max(f)<cut for f in data.f[:first]) and all(min(f)>=cut for f in data.f[first:])
  data.v=data.v[:cut];data.w=data.w[:cut];data.f=data.f[:first];data.m=data.m[:first]
  body_tri=data.tri()
  custom=make_head(name,p,b,data,SPECS[name]);tri=data.tri()
  print('FOUNDER_GEOMETRY',name,'body triangles',body_tri,'new total',tri,flush=True)
  assert tri<=10000,(name,tri)
  mats=mats_for(aid,p,name);rig=orig.armature(aid,b);ob=orig.meshobj(aid,data,rig,mats,0)
  # Preserve body UV exactly; intentionally override head faces only using
  # original face-index + vertex-id lookup after normals recalculation.
  uv=ob.data.uv_layers.active
  for i,mp in custom.items():
   poly=ob.data.polygons[i];assert set(poly.vertices)==set(mp),(aid,i,poly.vertices,mp)
   for li in poly.loop_indices:uv.data[li].uv=mp[ob.data.loops[li].vertex_index]
  orig.actions(rig);rig.data.pose_position='REST'
  bpy.ops.object.select_all(action='DESELECT');rig.select_set(True);ob.select_set(True);bpy.context.view_layer.objects.active=rig
  bpy.ops.export_scene.gltf(filepath=str(ROOT/'qa'/f'{name}_candidate.glb'),export_format='GLB',use_selection=True,export_animations=False,export_skins=True,export_materials='EXPORT',export_extras=True,export_cameras=False,export_lights=False,export_yup=True)
  rig.data.pose_position='POSE'
  bpy.context.scene.render.fps=24;bpy.context.scene.frame_start=1;bpy.context.scene.frame_end=25
  bpy.ops.file.pack_all();bpy.ops.wm.save_as_mainfile(filepath=str(ROOT/'assets/blender/citizens/overrides'/f'{aid}_REFINED.blend'),compress=True)
  print('FOUNDER_SAVED',name,tri,flush=True)
if __name__=='__main__':main()
