"""Original fully clothed human early-life visual archetypes for OriginFall.
Independent visual age proportions; no age/sex/reproduction simulation or biological inference.
Uses the existing checked human mesh/material authoring helpers without changing prior IDs.
Run: blender -b -t 2 -P assets/authoring/citizens/create_human_early_life.py
"""
import bpy,math,hashlib,json,struct,sys
from pathlib import Path
from mathutils import Vector
from math import sin,cos,pi,exp,sqrt
sys.path.insert(0,str(Path(__file__).resolve().parent))
from create_hominins import Mesh,mat,meshobj,armature,export_model,geom
from citizen_realistic_geometry import close_mesh
from citizen_realistic_materials import augment_materials
ROOT=Path(__file__).resolve().parents[3];SPEC='SPC-000001';SOURCE=ROOT/'assets/blender/citizens/SPC-000001-early-life.blend'
STAGES=('infant','young-child','adolescent')
SKINS=[(.57,.34,.23),(.30,.14,.085),(.70,.48,.33),(.45,.24,.15)]
HAIRS=[(.11,.052,.025),(.045,.025,.014),(.27,.16,.075),(.095,.052,.028)]
CLOTHS=[(.16,.25,.28),(.31,.20,.13),(.24,.29,.17),(.27,.19,.23),(.18,.28,.20),(.34,.28,.19)]
def shade(c,s):return tuple(max(.01,min(.95,v*s)) for v in c)
def palette(i,stage):
  # Independent, non-gendered design choice for each stable label.
  return SKINS[(i+stage)%4],HAIRS[(i*3+stage)%4],CLOTHS[(i+2*stage)%6]
def params(stage,sex,var):
  # Presentation labels only: height/frame/hair choices do not model biological sex.
  i=(0 if sex=='male' else 2)+(var-1)
  j=STAGES.index(stage);skin,hair,cloth=palette(i,j)
  if stage=='young-child':
    heights=[.91,.97,.95,.89];frames=[1.02,.96,1.04,.99];h=heights[i];fr=frames[i];sh=.102*h*fr;hip=.091*h*fr;depth=.069*h*fr
    skull=[1.00,1.055,.98,1.035][i];leg=.412;shoulder=.724;chest=.647;neck=.792;style=[0,2,1,3][i]
  elif stage=='adolescent':
    heights=[1.49,1.58,1.53,1.44];frames=[.99,.94,1.04,.96];h=heights[i];fr=frames[i];sh=.108*h*fr;hip=.087*h*fr;depth=.060*h*fr
    skull=[.82,.78,.805,.835][i];leg=.455;shoulder=.775;chest=.702;neck=.842;style=[2,0,4,1][i]
  else:
    h=[.58,.63,.60,.56][i];fr=[1.03,.96,1.0,1.06][i];sh=.11*h;hip=.10*h;depth=.10*h;skull=1;leg=0;shoulder=0;chest=0;neck=0;style=i
  return {'h':h,'sh':sh,'hip':hip,'depth':depth,'skull':skull,'limb':1.0,'brow':.025 if stage=='young-child' else .035,
          'child':True,'skin':skin,'hair':hair,'cloth':cloth,'var':i+1,'style':style,'sex':sex,'name':'Human early-life visual',
          'stage':stage,'leg':leg,'shoulder_frac':shoulder,'chest_frac':chest,'neck_frac':neck,'frame':fr}
def biped_bones(p):
 h=p['h'];sh=p['sh'];hip=p['hip'];leg=p['leg'];shoulder=h*p['shoulder_frac'];chest=h*p['chest_frac'];neck=h*p['neck_frac'];pelvis=h*leg
 young=p['stage']=='young-child';arm1=(.137 if young else .150)*h;arm2=(.116 if young else .130)*h;handlen=(.048 if young else .055)*h
 b={'root':((0,0,0),(0,0,.075*h),None),
    'pelvis':((0,0,pelvis-.025*h),(0,0,pelvis+.037*h),'root'),
    'spine':((0,0,pelvis+.037*h),(0,0,chest),'pelvis'),
    'chest':((0,0,chest),(0,0,shoulder),'spine'),
    'neck':((0,0,shoulder),(0,0,neck),'chest'),
    'head':((0,0,neck),(0,0,h),'neck')}
 for suf,sg in [('.L',1),('.R',-1)]:
    # More compact child limbs and rounded, stable shoulder/hip placement.
    u=(sg*sh*.95,0,shoulder);e=(sg*(sh+.028*h),-.004*h,shoulder-arm1);w=(sg*(sh+.045*h),-.008*h,shoulder-arm1-arm2)
    tip=(w[0]+sg*.006*h,w[1]-.004*h,w[2]-handlen)
    b['upper_arm'+suf]=(u,e,'chest');b['forearm'+suf]=(e,w,'upper_arm'+suf);b['hand'+suf]=(w,tip,'forearm'+suf)
    a=(sg*hip*.57,0,pelvis);k=(sg*hip*.58,-.008*h,pelvis*(.54 if young else .53));ank=(sg*hip*.63,.005*h,.058*h);toe=(ank[0],-.061*h,.040*h)
    b['thigh'+suf]=(a,k,'pelvis');b['shin'+suf]=(k,ank,'thigh'+suf);b['foot'+suf]=(ank,toe,'shin'+suf)
 return b
def infant_transform(h,p):
  # Independent recumbent geometry: longitudinal authoring Z becomes world ground Y,
  # the face looks upward. Center origin is on the small integrated resting cloth.
  x,y,z=p;return (x,z-h*.5,h*.121+.011-y)
def infant_bones(p):
 h=p['h'];t=lambda x,y,z:infant_transform(h,(x,y,z))
 return {'root':((0,0,0),(0,0,.055),None),
         'pelvis':(t(0,0,.20*h),t(0,0,.37*h),'root'),
         'spine':(t(0,0,.37*h),t(0,0,.53*h),'pelvis'),
         'chest':(t(0,0,.53*h),t(0,0,.68*h),'spine'),
         'neck':(t(0,0,.68*h),t(0,0,.735*h),'chest'),
         'head':(t(0,0,.735*h),t(0,0,.995*h),'neck')}
def wrap_weights(q):
 if q<.31:return {'pelvis':1}
 if q<.43:
  a=(q-.31)/.12;return {'pelvis':1-a,'spine':a}
 if q<.53:return {'spine':1}
 if q<.62:
  a=(q-.53)/.09;return {'spine':1-a,'chest':a}
 return {'chest':1}
def infant_mesh(p,lod):
 m=Mesh();h=p['h'];i=p['var'];fr=p['frame'];n=32 if lod==0 else 12
 # Solid cloth swaddle shape. No exposed torso/limb geometry under it.
 shape=[(.035,.021,.028),(.055,.044,.047),(.10,.067,.060),(.18,.083,.072),(.26,.091,.085),(.36,.104,.095),(.44,.112,.099),
        (.52,.122,.106),(.60,.116,.105),(.66,.102,.095),(.715,.074,.075),(.743,.045,.048)]
 if lod==1:shape=[shape[k] for k in (0,2,4,6,8,10,11)]
 start=len(m.v);m.rings([((0,0,q*h),rx*h*fr,ry*h) for q,rx,ry in shape],n,0,[wrap_weights(q) for q,rx,ry in shape])
 # Independent fabric contour and woven fold geometry, no visible anatomical underwear.
 for j,(q,rx,ry) in enumerate(shape):
    for k in range(n):
      a=2*pi*k/n;idx=start+j*n+k;x,y,z=m.v[idx];wave=1+(.024 if lod==0 else .010)*sin(4*a+q*10+i*.71)+.009*cos(7*a-q*13)
      m.v[idx]=(x*wave,y*wave,z)
 def interpol(q):
  for (a,rx,ry),(b,sx,sy) in zip(shape,shape[1:]):
   if q<=b:
    f=max(0,min(1,(q-a)/(b-a)));return h*fr*(rx+(sx-rx)*f),h*(ry+(sy-ry)*f)
  return h*.05,h*.05
 # Fitted overlapping swaddle flap and diagonal fabric fold seams; no strap hardware.
 if lod==0:
  verts=[];faces=[];weights=[]
  for j in range(19):
   q=.21+j*.49/18
   a=pi+(q-.21)/.49*pi*(.86 if i%2 else .96)
   if i%2==0:a=3*pi-a
   for k in range(5):
    theta=a+(k/4-.5)*(.20+.09*sin(pi*j/18));rx,ry=interpol(q)
    f=1.011+.006*sin(pi*k/4)
    verts.append((rx*cos(theta)*f,ry*sin(theta)*f,q*h));weights.append(wrap_weights(q))
  for j in range(18):
   for k in range(4):
    x=j*5+k;faces.append((x,x+1,x+6,x+5))
  m.add(verts,faces,9,weights)
  for band in range(2):
   verts=[];faces=[];weights=[]
   for j in range(23):
    a=pi+j*pi/22;qq=.29+band*.21+.075*sin(a+(i%2)*.78+band*.45)
    for off in (-.004,.004):
     q=qq+off;rx,ry=interpol(q);verts.append((rx*cos(a)*1.013,ry*sin(a)*1.013,q*h));weights.append(wrap_weights(q))
   for j in range(22):
    a=j*2;faces.append((a,a+1,a+3,a+2))
   m.add(verts,faces,9,weights)
 # Rounded infant skull and cheeks, with an upward-facing resting expression.
 chin=.733*h;hh=.258*h;rx=h*(.106+.003*((i-1)%2));ry=h*(.091+.002*(i%3))
 profile=[(0,.18),(.08,.48),(.18,.72),(.28,.89),(.40,.99),(.54,1.02),(.66,1.03),(.77,.95),(.86,.77),(.94,.45),(1,.05)]
 def inter(q):
  for (a,r),(b,s) in zip(profile,profile[1:]):
   if q<=b:return r+(s-r)*max(0,min(1,(q-a)/(b-a)))
  return .05
 def fy(q,x):
  rr=rx*max(.05,inter(q));fx=max(-.999,min(.999,x/rr));factor=sqrt(max(0,1-fx*fx));xn=x/rx
  y=-ry*(.67*inter(q)+.33*sqrt(inter(q)))*factor
  def g(cx,cz,sx,sz):return exp(-((xn-cx)/sx)**2-((q-cz)/sz)**2)
  # Small nose and soft cheeks, high cranial dome; closed eyes are shallow creases.
  y-=ry*(.27*g(0,.39,.19,.075)+.12*g(0,.45,.12,.11)+.08*(g(-.14,.375,.10,.047)+g(.14,.375,.10,.047)))
  y+=ry*.036*(g(-.38,.49,.22,.07)+g(.38,.49,.22,.07))
  y-=ry*.085*(g(-.43,.34,.25,.11)+g(.43,.34,.25,.11))
  y-=ry*.040*g(0,.23,.28,.045)
  return y-.002*h
 qvals=sorted(set([x/22 for x in range(23)]+[.23,.375,.39,.49,.54])) if lod==0 else [0,.10,.25,.42,.60,.78,.90,1]
 nn=36 if lod==0 else 12;v=[];f=[]
 for j,q in enumerate(qvals):
  rr=rx*inter(q)
  for k in range(nn):
   a=2*pi*k/nn;x=rr*cos(a)
   y=fy(q,x) if sin(a)<0 else ry*(.73*inter(q)+.27*sqrt(inter(q)))*sin(a)+.004*h*sin(pi*q)
   v.append((x,y,chin+hh*q))
 for j in range(len(qvals)-1):
  for k in range(nn):
   a=j*nn+k;b=j*nn+(k+1)%nn;f.append((a,b,b+nn,a+nn))
 f.extend([tuple(reversed(range(nn))),tuple((len(qvals)-1)*nn+k for k in range(nn))]);m.add(v,f,1,{'head':1})
 if lod==0:
  q=.385;m.ell((0,fy(q,0)+.006*h,chin+hh*q),(.010*h,.011*h,.012*h),12,7,1,'head')
  # Closed eyelid patches and calm mouth contour, following actual head surface.
  for sg in (-1,1):
   cx=sg*rx*.40;ex=rx*.19;pts=[];faces=[]
   for j in range(10):
    x=cx+ex*(-1+2*j/9);q=.496-.018*sin(pi*j/9)
    for off in (-.005,.005):
     qq=q+off;pts.append((x,fy(qq,x)-.0021*h,chin+hh*qq))
   for j in range(9):
    k=j*2;faces.append((k,k+1,k+3,k+2))
   m.add(pts,faces,8,{'head':1})
   ear=(sg*rx*.92,.006*h,chin+hh*.42)
   m.ell(ear,(h*.015,h*.016,h*.027),12,6,1,'head')
   m.ell((ear[0]+sg*.009*h,ear[1]-.003*h,ear[2]),(h*.005,h*.007,h*.016),10,5,8,'head')
   nx=sg*rx*.12;q=.352;m.ell((nx,fy(q,nx)-.0018*h,chin+hh*q),(.0027*h,.0012*h,.0018*h),8,4,8,'head')
  pts=[]
  for j in range(11):
   x=rx*.22*(-1+2*j/10);q=.237-.011*sin(pi*j/10)
   for off in (-.0048,.0048):
    qq=q+off;pts.append((x,fy(qq,x)-.0017*h,chin+hh*qq))
  m.add(pts,[(j*2,j*2+1,j*2+3,j*2+2) for j in range(10)],8,{'head':1})
 # Close-fitting hair or soft bonnet around cranial back leaves entire face unobstructed.
 rows=[];f=[];v=[];matidx=4 if i in (1,3) else 9
 levels=8 if lod==0 else 4;nh=28 if lod==0 else 10
 for j in range(levels):
  t=j/(levels-1)
  for k in range(nh):
   a=2*pi*k/nh;front=max(0,-sin(a));back=max(0,sin(a))
   startq=.56+.25*front-.11*back+(.018 if matidx==4 else .0)*sin(a*4+i)
   q=startq+(1-startq)*t;rr=rx*(inter(q)+(.028 if matidx==9 else .012)*sin(pi*t))
   if j==levels-1:rr=rx*.045
   x=rr*cos(a);y=(ry*(.67*inter(q)+.33*sqrt(inter(q))+.035)*sin(a))-.002*h if front else ry*(.73*inter(q)+.27*sqrt(inter(q))+.045)*sin(a)+.004*h
   if j==0 and front:y=fy(q,x)-.0014*h
   if j==levels-1:y=ry*.035*sin(a)
   z=chin+hh*q+.0025*h
   v.append((x,y,z))
 for j in range(levels-1):
  for k in range(nh):
   a=j*nh+k;b=j*nh+(k+1)%nh;f.append((a,b,b+nh,a+nh))
 f.append(tuple((levels-1)*nh+k for k in range(nh)));m.add(v,f,matidx,{'head':1})
 # All authored longitudinal geometry is transformed into a genuinely recumbent actor.
 m.v=[infant_transform(h,v) for v in m.v]
 # Integrated soft resting pad; not a gameplay inventory item.
 padn=24 if lod==0 else 10
 m.rings([((0,0,.001),h*.184,h*.52),((0,0,h*.016+.001),h*.196,h*.53),((0,0,h*.026+.002),h*.182,h*.51)],padn,3,[{'root':1}]*3)
 return m
def mats_for(id,p):
 skin=p['skin'];cloth=p['cloth'];hair=p['hair']
 mats=[mat(id+'_woven_overgarment',cloth,.91),mat(id+'_skin',skin,.70),mat(id+'_leather',shade(cloth,.49)),mat(id+'_trouser',shade(cloth,.73)),mat(id+'_hair',hair,.71),mat(id+'_eye',(.38,.35,.31),.56),mat(id+'_iris',(.055,.041,.024),.39),mat(id+'_fastener',(.31,.22,.12)),mat(id+'_lip',tuple(a*.76+b*.24 for a,b in zip(skin,(.32,.14,.12))),.76),mat(id+'_cloth_seam',shade(cloth,1.19),.94),mat(id+'_hair_variation',shade(hair,1.06),.76)]
 if p['stage']=='infant':
  lip=tuple(a*.73+b*.27 for a,b in zip(skin,(.11,.07,.055)))
  mats[8].diffuse_color=(*lip,1);mats[8].node_tree.nodes.get('Principled BSDF').inputs['Base Color'].default_value=(*lip,1)
 augment_materials(mats);return mats
def motions(rig,p):
 rig.animation_data_create();rig.animation_data.action=None
 infant=p['stage']=='infant';young=p['stage']=='young-child'
 labels=['idle_rest_breathing'] if infant else ['idle','walk']
 for label in labels:
  frames=49 if infant else 37 if label=='idle' or young else 29
  action=bpy.data.actions.new(rig.name+'_'+label);rig.animation_data.action=action
  for fn in [1,1+(frames-1)//4,1+(frames-1)//2,1+3*(frames-1)//4,frames]:
   phase=(fn-1)*2*pi/(frames-1);s=sin(phase);breath=(1-cos(phase))*.5
   for bone in rig.pose.bones:
    bone.rotation_mode='XYZ';bone.rotation_euler=(0,0,0);bone.scale=(1,1,1)
   if infant:
    # gentle local chest breathing; no root motion, lifting, crawling or walking.
    rig.pose.bones['chest'].scale=(1+.011*breath,1,1+.008*breath)
    rig.pose.bones['head'].rotation_euler.y=.004*s
   elif label=='idle':
    rig.pose.bones['chest'].rotation_euler.x=.013*breath
    rig.pose.bones['head'].rotation_euler.y=.021*s
   else:
    # In-place gait; young child short stride / light arm sway, adolescent longer stride.
    for suf,sg in [('.L',1),('.R',-1)]:
     rig.pose.bones['thigh'+suf].rotation_euler.x=sg*s*(.25 if young else .33)
     rig.pose.bones['shin'+suf].rotation_euler.x=max(0,-sg*s)*(.24 if young else .31)
     rig.pose.bones['upper_arm'+suf].rotation_euler.x=-sg*s*(.13 if young else .20)
     rig.pose.bones['forearm'+suf].rotation_euler.x=(.07 if young else .10)+sg*s*.045
    rig.pose.bones['pelvis'].rotation_euler.z=.018*s
   for bone in rig.pose.bones:
    bone.keyframe_insert(data_path='rotation_euler',frame=fn,group=bone.name)
    if infant and bone.name=='chest':bone.keyframe_insert(data_path='scale',frame=fn,group=bone.name)
  rig.animation_data.action=None;track=rig.animation_data.nla_tracks.new();track.name=label;strip=track.strips.new(label,1,action);strip.name=label;track.mute=True
 bpy.context.scene.frame_set(1)
 return labels
def exported_metadata(path,id,r0_name):
 data=path.read_bytes();ln=struct.unpack_from('<I',data,12)[0];g=json.loads(data[20:20+ln]);binbase=28+ln
 node=next(n for n in g['nodes'] if n['name']==r0_name);h=hashlib.sha256()
 for q in g['meshes'][node['mesh']]['primitives']:
  a=g['accessors'][q['attributes']['POSITION']];v=g['bufferViews'][a['bufferView']];off=binbase+v.get('byteOffset',0)+a.get('byteOffset',0);h.update(data[off:off+a['count']*12])
 return h.hexdigest(),[m['name'] for m in g['materials']],[a['name'] for a in g.get('animations',[])]

def main():
 for ob in list(bpy.data.objects):bpy.data.objects.remove(ob,do_unlink=True)
 bpy.data.orphans_purge(do_local_ids=True,do_linked_ids=True,do_recursive=True)
 records=[];items=[]
 for stage in STAGES:
  for sex in ('male','female'):
   for var in (1,2):
    key=f'CIT-{SPEC}-{stage}-{sex}-{var:02d}';p=params(stage,sex,var);b=infant_bones(p) if stage=='infant' else biped_bones(p)
    materials=mats_for(key,p);rig=armature(key,b);meshes=[];counts=[];blended=[]
    for tier in (0,1):
     if stage=='infant':q=infant_mesh(p,tier)
     elif tier==0:q=close_mesh(p,b,Mesh)
     else:
      q=geom(p,b,1)
      for j,frac in [(0,.94),(1,.17)]:
       for i in range(8):
        a=2*pi*i/8;left=.5+.5*max(-1,min(1,cos(a)*2.4));q.w[j*8+i]={k:x for k,x in {'pelvis':1-frac,'thigh.L':frac*left,'thigh.R':frac*(1-left)}.items() if x>1e-6}
     ob=meshobj(key,q,rig,materials,tier);ob.data.calc_loop_triangles();count=len(ob.data.loop_triangles);counts.append(count);meshes.append(ob);blended.append(sum(len(v.groups)>1 for v in ob.data.vertices))
    assert counts[0]<=10000 and counts[1]<=1000,(key,counts)
    clips=motions(rig,p);path=export_model(key,rig,meshes,SPEC);geometry,actual_mats,actual_clips=exported_metadata(path,key,meshes[0].name);assert set(actual_clips)==set(clips),(key,actual_clips,clips)
    # Export at local origin, gallery placement only in editable source.
    i=len(items)%4;row=STAGES.index(stage);rig.location=((i-1.5)*1.20,row*2.3,0);meshes[1].hide_render=True;meshes[1].hide_viewport=True
    items.append((rig,meshes[0]))
    extent=[max(v.co[k] for v in meshes[0].data.vertices)-min(v.co[k] for v in meshes[0].data.vertices) for k in range(3)]
    cloth=[materials[j].name for j in (0,3,9) if materials[j].name in actual_mats]
    records.append({'id':key,'species_id':SPEC,'stage':stage,'sex':sex,'variant':var,'height_m':round(p['h'],4),'visual_dimensions_m':[round(x,4) for x in extent],'body_frame':round(p['sh']/p['h'],5),'rig_family':'human_infant_rest_v1' if stage=='infant' else 'hominin_biped_early_life_v1','rig_node':rig.name,'lod_nodes':[o.name for o in meshes],'triangles':counts,'clips':clips,'bones':list(b.keys()),'material_names':actual_mats,'material_semantics':{'cloth':cloth},'source':str(SOURCE.relative_to(ROOT)),'runtime':str(path.relative_to(ROOT)),'sha256':hashlib.sha256(path.read_bytes()).hexdigest(),'bytes':path.stat().st_size,'r0_position_sha256':geometry,'blended_weight_vertices':blended,'age_appropriate_fully_clothed':True})
    print('EARLY_LIFE_MODEL',key,counts,blended,path.stat().st_size,flush=True)
 bpy.context.scene.render.fps=24;bpy.context.scene.frame_start=1;bpy.context.scene.frame_end=49
 bpy.context.preferences.filepaths.save_version=0;bpy.ops.wm.save_as_mainfile(filepath=str(SOURCE),compress=True)
 for row in records:row['source_sha256']=hashlib.sha256(SOURCE.read_bytes()).hexdigest()
 assert len(records)==12 and len({r['r0_position_sha256'] for r in records})==12
 (ROOT/'docs/assets/citizen_human_early_life_registry.json').write_text(json.dumps({'schema':1,'scope':'Original clothed human early-life visual archetypes; presentation labels do not infer biology. Infants rest only. Existing citizen IDs untouched.','records':records},indent=2)+'\n')
 print('EARLY_LIFE_GENERATOR_OK',len(records),sum(r['bytes'] for r in records),flush=True)
if __name__=='__main__':main()
