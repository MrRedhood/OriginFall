import bpy, math, json, os, sys, hashlib, random
from mathutils import Vector
from pathlib import Path
from math import pi,sin,cos
import bmesh
sys.path.insert(0,str(Path(__file__).resolve().parent))
from citizen_realistic_geometry import close_mesh
from citizen_realistic_materials import augment_materials,make_uv

ROOT=Path(__file__).resolve().parents[3]
RUNTIME=ROOT/'assets/runtime/citizens'; SOURCE=ROOT/'assets/blender/citizens'; DOC=ROOT/'docs/assets'
for p in (RUNTIME,SOURCE,DOC):p.mkdir(parents=True,exist_ok=True)
SPC=[('Homo sapiens',1.70,1.00,1.00,1.00,0.0),('Neanderthal-inspired',1.64,1.13,1.09,1.03,.15),('Denisovan-inspired',1.72,1.065,1.04,1.045,.08),('Homo erectus-inspired',1.69,.96,1.065,.96,.13),('H. floresiensis-inspired',1.08,.92,1.06,.94,.04)]
SKINS=[(.53,.30,.18),(.27,.125,.065),(.72,.49,.32),(.39,.19,.105),(.61,.36,.20),(.45,.25,.14),(.77,.55,.39),(.33,.16,.085)]
HAIRS=[(.035,.019,.010),(.09,.045,.02),(.19,.10,.045),(.065,.043,.027),(.15,.075,.03)]
CLOTH=[(.115,.065,.034),(.18,.14,.072),(.071,.105,.065),(.147,.075,.038),(.067,.092,.115),(.192,.154,.091),(.121,.081,.096),(.096,.108,.062)]

class Mesh:
    def __init__(self):self.v=[];self.f=[];self.m=[];self.w=[]
    def add(self,v,f,m,w):
        base=len(self.v);self.v.extend(tuple(x) for x in v);self.f.extend(tuple(base+i for i in face) for face in f);self.m.extend([m]*len(f));self.w.extend([w]*len(v) if isinstance(w,dict) else w)
    def rings(self,rows,n,mat,weights,cap=True,twist=0,faceted=False):
        # rows: center, radius tangent X/Y. Wrapped quads; closed ends.
        v=[];f=[]
        for j,(c,rx,ry) in enumerate(rows):
            for i in range(n):
                t=2*pi*i/n+twist
                v.append((c[0]+rx*cos(t),c[1]+ry*sin(t),c[2]))
        for j in range(len(rows)-1):
            for i in range(n):
                a=j*n+i;b=j*n+(i+1)%n;f.append((a,b,b+n,a+n))
        if cap:f.extend([tuple(reversed(range(n))),tuple((len(rows)-1)*n+i for i in range(n))])
        self.add(v,f,mat,[weights[j] for j in range(len(rows)) for _ in range(n)])
    def tube(self,points,radii,n,mat,weights,cap=True):
        # Shared orientation basis projected against each ring tangent. Limb ring radii follow anatomy.
        v=[];f=[]
        for j,p in enumerate(points):
            p=Vector(p);d=Vector(points[min(j+1,len(points)-1)])-Vector(points[max(j-1,0)])
            d.normalize();x=Vector((1,0,0));x=(x-d*d.dot(x)).normalized();y=d.cross(x).normalized()
            rx,ry=radii[j]
            for i in range(n):
                t=2*pi*i/n;v.append(p+x*(rx*cos(t))+y*(ry*sin(t)))
        for j in range(len(points)-1):
            for i in range(n):
                a=j*n+i;b=j*n+(i+1)%n;f.append((a,b,b+n,a+n))
        if cap:f.extend([tuple(reversed(range(n))),tuple((len(points)-1)*n+i for i in range(n))])
        self.add(v,f,mat,[weights[j] for j in range(len(points)) for _ in range(n)])
    def ell(self,c,rad,n,nlat,mat,bone,front=0):
        v=[(c[0],c[1],c[2]-rad[2])];f=[]
        for j in range(1,nlat):
            t=-pi/2+pi*j/nlat
            for i in range(n):
                p=2*pi*i/n;v.append((c[0]+rad[0]*cos(t)*cos(p),c[1]+rad[1]*cos(t)*sin(p),c[2]+rad[2]*sin(t)))
        top=len(v);v.append((c[0],c[1],c[2]+rad[2]));f.extend([(0,1+(i+1)%n,1+i) for i in range(n)])
        for j in range(nlat-2):
            for i in range(n):
                a=1+j*n+i;b=1+j*n+(i+1)%n;f.append((a,b,b+n,a+n))
        f.extend([(1+(nlat-2)*n+i,1+(nlat-2)*n+(i+1)%n,top) for i in range(n)])
        self.add(v,f,mat,{bone:1})
    def tri(self):return sum(len(f)-2 for f in self.f)

def mix(a,b,t):return tuple(x*(1-t)+y*t for x,y in zip(a,b))
def mat(name,rgb,rough=.8):
    q=bpy.data.materials.new(name);q.diffuse_color=(*rgb,1);q.use_nodes=True
    p=q.node_tree.nodes.get('Principled BSDF');p.inputs['Base Color'].default_value=(*rgb,1);p.inputs['Roughness'].default_value=rough
    return q

def shape_params(si,stage,sex,var):
    name,base,stock,skull,limb,brow=SPC[si]
    child=stage=='child';rng=random.Random(si*10000+var*71+int(child)*300+int(sex=='female')*101)
    adult_height=base*(1.025 if sex=='male' else .975)*(1+(.035 if var%2==0 else -.026)+(var-2)*.007)
    h=adult_height*(.955+.014*(var%2))
    frame=stock*(.91+.095*(var%3))*(1.035 if sex=='male' else 1)
    # no child sex emphasis: frame, proportions seeded independently of biological sex.
    sh=(.098 if child else .115 if sex=='male' else .103)*h*frame
    hip=(.088 if child else .088 if sex=='male' else .101)*h*frame
    depth=.061*h*frame
    skin=SKINS[(si*3+var*2+(sex=='female')+(child*3))%len(SKINS)];skin=mix(skin,(.48,.32,.23),.12)
    hair=[(.26,.24,.21),(.085,.075,.061),(.31,.30,.27),(.125,.111,.094)][(var-1)+2*(sex=='female')]
    cloth=CLOTH[(si*3+var*2+(sex=='female')+child)%len(CLOTH)]
    return dict(h=h,sh=sh,hip=hip,depth=depth,skull=skull,limb=limb,brow=brow,child=child,skin=skin,hair=hair,cloth=cloth,var=var,style=([0,4] if sex=='male' else [2,3])[var-1],sex=sex,name=name,elder=True,lean=.016 if var==1 else .007)

def bones_for(p):
    h=p['h'];sh=p['sh'];hip=p['hip'];ch=p['child'];leg=.475 if not ch else .423
    hipz=h*leg;chestz=h*(.722 if not ch else .692);shoulderz=h*(.795 if not ch else .743);neckz=h*(.859 if not ch else .806)
    headz=h*(.924 if not ch else .895)
    b={'root':((0,0,0),(0,0,.08*h),None),'pelvis':((0,0,hipz-.025*h),(0,0,hipz+.038*h),'root'),'spine':((0,0,hipz+.038*h),(0,0,chestz),'pelvis'),'chest':((0,0,chestz),(0,0,shoulderz),'spine'),'neck':((0,0,shoulderz),(0,0,neckz),'chest'),'head':((0,0,neckz),(0,0,h),'neck')}
    for suf,sg in [('.L',1),('.R',-1)]:
        shoulder=(sg*sh*.94,0,shoulderz);elbow=(sg*(sh+.032*h),-.004*h,shoulderz-.154*h*p['limb']);wrist=(sg*(sh+.046*h),-.017*h,shoulderz-.282*h*p['limb']);hand=(wrist[0]+sg*.008*h,wrist[1]-.004*h,wrist[2]-(.064 if not ch else .058)*h)
        b['upper_arm'+suf]=(shoulder,elbow,'chest');b['forearm'+suf]=(elbow,wrist,'upper_arm'+suf);b['hand'+suf]=(wrist,hand,'forearm'+suf)
        upper=(sg*hip*.56,0,hipz); knee=(sg*hip*.57,0,h*(leg*.54)); ankle=(sg*hip*.63,.005*h,.058*h); toe=(ankle[0],-.069*h,.042*h)
        b['thigh'+suf]=(upper,knee,'pelvis');b['shin'+suf]=(knee,ankle,'thigh'+suf);b['foot'+suf]=(ankle,toe,'shin'+suf)
    for k,(a,c,parent) in list(b.items()):
        def lean(q):
            x,y,z=q;return (x,y-p['lean']*h*max(0,(z-.43*h)/(.57*h)),z)
        b[k]=(lean(a),lean(c),parent)
    return b

def geom(p,b,lod):
    m=Mesh();h=p['h'];sh=p['sh'];hip=p['hip'];d=p['depth'];child=p['child'];n=12 if lod==0 else 8;l=8 if lod==0 else 5
    pelvis=b['pelvis'][0][2];shoulder=b['chest'][1][2];neck=b['neck'][1][2]
    # layered trousers/tunic fully cover torso and legs; tunic silhouette cut varies by variant.
    hem=pelvis-(.056+.035*(p['var']%4))*h
    flare=1.045+.035*(p['var']%3)
    torso_base=len(m.v);torso_faces=len(m.f)
    m.rings([((0,0,hem),hip*(flare+.15),d*1.23),((0,0,pelvis+.025*h),hip*1.02,d*.95),((0,0,pelvis+.105*h),hip*.93,d*.86),((0,0,shoulder-.055*h),sh*.94,d),((0,0,shoulder-.012*h),sh*.99,d*.79),((0,0,shoulder+.016*h),sh*.52,d*.57)],n,0,[{'pelvis':1},{'pelvis':1},{'spine':.7,'pelvis':.3},{'chest':.7,'spine':.3},{'chest':1},{'chest':1}])
    if lod==0:
        # Folded cloth geometry, not painted stripes: center crease, asymmetrical hem and shoulder rays.
        for j in range(4):
            for i in range(n):
                ii=torso_base+j*n+i;vx,vy,vz=m.v[ii];a=2*pi*i/n
                fold=(.012+.014*(j==0))*sin(3*a+p['var']*.7)+.017*cos(5*a-p['var']*.2)
                dz=.005*h*cos(3*a+p['var']) if j==0 else 0
                m.v[ii]=(vx*(1+fold),vy*(1+fold),vz+dz)
        for i in range(n):
            if i in (2,8):m.m[torso_faces+i]=9
    if lod==0:
        beltz=pelvis+.053*h
        m.rings([((0,0,beltz-.009*h),hip*1.03,d*.982),((0,0,beltz+.009*h),hip*1.025,d*.982)],n,2,[{'spine':.3,'pelvis':.7}]*2)
        m.ell((0,-d*.985,beltz),(.014*h,.006*h,.011*h),6,3,7,'pelvis')
        m.rings([((0,0,shoulder+.012*h),sh*.55,d*.60),((0,0,shoulder+.026*h),sh*.37,d*.45)],n,2,[{'chest':1}]*2,cap=False)
        if p['var']%2==0:
            m.ell((hip*.65,-d*.78,pelvis-.015*h),(.026*h,.019*h,.04*h),6,3,2,'pelvis')
    torso_end=len(m.v)
    for suf in ('.L','.R'):
        sg=1 if suf=='.L' else -1
        u,e,w,hand=map(Vector,(b['upper_arm'+suf][0],b['upper_arm'+suf][1],b['forearm'+suf][1],b['hand'+suf][1]))
        # full sleeve down to cuff, subtle rounded muscles rather than spheres
        ar=.030*h*(sh/(.106*h));mid=u.lerp(e,.42);fore=e.lerp(w,.50)
        # Embedded shoulder seam: cross-section starts within torso, avoids a ball-shaped shoulder cap.
        u0=Vector((sg*sh*.78,0,shoulder-.031*h));mid.x*=.97
        sleeve_first=len(m.f)
        m.tube([u0,mid,e,fore,w],[(ar*.83,ar*.90),(ar*.98,ar*.99),(ar*.78,ar*.72),(ar*.74,ar*.68),(ar*.49,ar*.52)],l,0,[{'chest':.60,'upper_arm'+suf:.40},{'upper_arm'+suf:1},{'upper_arm'+suf:.5,'forearm'+suf:.5},{'forearm'+suf:1},{'forearm'+suf:1}])
        if lod==0:
            # Narrow cuff seam and fabric panel on the underside, using the muted cloth-trim material.
            for fi in (sleeve_first+3*l+1,sleeve_first+3*l+2):m.m[fi]=9
        m.ell(tuple(w.lerp(hand,.52)),(.018*h,.014*h,.028*h),6 if lod==0 else 5,3,1,'hand'+suf)
        a,k,ank,toe=map(Vector,(b['thigh'+suf][0],b['thigh'+suf][1],b['shin'+suf][1],b['foot'+suf][1]));rr=hip*.47
        m.tube([a,a.lerp(k,.44),k,k.lerp(ank,.55),ank],[(rr,rr),(rr*.87,rr*.90),(rr*.63,rr*.66),(rr*.57,rr*.60),(rr*.38,rr*.42)],l,3,[{'pelvis':.2,'thigh'+suf:.8},{'thigh'+suf:1},{'thigh'+suf:.5,'shin'+suf:.5},{'shin'+suf:1},{'shin'+suf:1}])
        # Boot length consistent with anatomy and ground contact.
        m.rings([((ank[0],-.026*h,.002*h),.024*h,.058*h),((ank[0],-.026*h,.024*h),.025*h,.059*h),((ank[0],-.002*h,.073*h),.018*h,.026*h)],8 if lod==0 else 6,2,[{'foot'+suf:1},{'foot'+suf:1},{'foot'+suf:.65,'shin'+suf:.35}])
    head_start=len(m.v)
    # Neck hidden in collar.
    m.rings([((0,0,shoulder),.033*h,.031*h),((0,0,neck+.014*h),.029*h,.031*h)],l,1,[{'neck':1}]*2)
    # Sculpted face as jaw/cheek/cranium rings, taper to chin and scalp.
    hz=(1-neck/h)*h;chin=neck+.004*h;top=h;head_height=top-chin
    rx=h*(.052 if not child else .069)*p['skull'];ry=rx*.88
    width=[.43+.025*(p['var']%3),.70+.025*(p['var']%2),.86,.985,1.0,.76,.24];frac=[0,.12,.26,.44,.62,.81,1]
    rows=[]
    for j,(q,wid) in enumerate(zip(frac,width)):
        off=-.009*h if j in [0,1] else 0.0
        if j==3:off-=p['brow']*rx*.23
        rows.append(((0,off,chin+head_height*q),rx*wid,ry*(.55+.45*wid)))
    if lod==1:rows=[rows[i] for i in [0,2,4,6]]
    m.rings(rows,n,1,[{'head':1}]*len(rows))
    # Hair shaped cap, variation with coiffure silhouette. Never bare scalp generic recolors.
    hair_style=p['style'];hair_rx=rx*(1.07+.015*hair_style);hair_z=chin+head_height*(.60 if hair_style==0 else .49 if hair_style==2 else .48)
    hrows=[((0,.008*h,hair_z),hair_rx,ry*1.06),((0,.006*h,chin+head_height*.79),hair_rx*.94,ry*1.06),((0,.001*h,top+.004*h*(hair_style%3)),hair_rx*.64,ry*.76),((0,0,top+.011*h),hair_rx*.14,ry*.16)]
    if lod==1:hrows=[hrows[0],hrows[2],hrows[3]]
    hairbase=len(m.v);hairface=len(m.f)
    m.rings(hrows,n,4,[{'head':1}]*len(hrows),cap=True)
    for j in range(len(hrows)):
        for i in range(n):
            a=2*pi*i/n;ii=hairbase+j*n+i;vx,vy,vz=m.v[ii]
            front=max(0,-sin(a));back=max(0,sin(a))
            wave=.022*cos((3+p['style']%3)*a+p['var']*.8)
            # An irregular higher front hairline, low nape and side temples.
            vz+=head_height*((.22*front-.13*back+.055*cos(3*a+p['style'])) if j==0 else .025*cos(4*a+p['style']))
            m.v[ii]=(vx*(1+wave),vy*(1+wave),vz)
    if lod==0:
        for j in range(len(hrows)-1):
            for i in range(n):
                if (i+2*j+p['style'])%5==0:m.m[hairface+j*n+i]=10
    if lod==0:
        # Ears, brow and nose emphasize individual bone shape, subtle face rather than cartoon eyes.
        eyez=chin+head_height*.54; front=-ry*.94;eye_sep=rx*(.43+.025*(p['var']%3))
        for sg in [-1,1]:
            m.ell((sg*rx*.97,.006*h,chin+head_height*.43),(rx*.26,ry*.24,head_height*.15),6,3,1,'head')
            m.ell((sg*eye_sep,front,eyez),(rx*.145,ry*.052,head_height*.027),6,3,5,'head')
            m.ell((sg*eye_sep,front-ry*.058,eyez),(rx*.061,ry*.039,head_height*.025),6,3,6,'head')
            brow_w=rx*(.255+p['brow']*.22)
            m.ell((sg*eye_sep,front+ry*.025,eyez+head_height*.08),(brow_w,ry*.13,head_height*.028),6,3,4,'head')
        # Narrow natural nose, adult face variation through cranial proportions.
        m.ell((0,-ry*.99,chin+head_height*.385),(rx*(.17+.025*(p['var']%2)),ry*(.22+p['brow']*.1),head_height*.115),7,4,1,'head')
        m.ell((0,-ry*.86-.004*h,chin+head_height*.215),(rx*.23,ry*.045,head_height*.017),6,3,8,'head')
        # asymmetrical grooming silhouettes: tied hair, ridge or swept side.
        if hair_style in (2,3):
            m.ell((0,ry*.78,chin+head_height*.46),(rx*.62,ry*.52,head_height*.41),8,4,4,'head')
            if hair_style==3:
                for sg in (-1,1):m.ell((sg*rx*.68,-ry*.19,chin+head_height*.43),(rx*.30,ry*.35,head_height*.47),6,3,4,'head')
        elif hair_style==1:m.ell((rx*.34,ry*.30,top),(rx*.49,ry*.43,head_height*.19),8,3,4,'head')
        elif hair_style==4:m.ell((-rx*.36,-ry*.25,top-.014*h),(rx*.52,ry*.65,head_height*.16),8,3,4,'head')
        # Fine creases have stable colour and shallow shape; no age stereotype in postures.
        crease_z=chin+head_height*.655
        for sg in (-1,1):
            m.ell((sg*rx*.28,-ry*.97,crease_z),(rx*.23,ry*.018,head_height*.008),6,3,8,'head')
            m.ell((sg*rx*.57,-ry*.82,chin+head_height*.30),(rx*.055,ry*.025,head_height*.038),6,3,8,'head')
        if p['sex']=='male' and p['var']==2:
            # Trimmed greying beard, confined to lower jaw; other male has clean shaven chin.
            m.ell((0,-ry*.56,chin+head_height*.095),(rx*.53,ry*.47,head_height*.113),7,3,4,'head')
    # Centerline geometry shares the skeleton's elder upper-body lean. Limb tubes already follow bones.
    for i in list(range(torso_end))+list(range(head_start,len(m.v))):
        x,y,z=m.v[i];m.v[i]=(x,y-p['lean']*h*max(0,(z-.43*h)/(.57*h)),z)
    return m

def armature(key,b):
    data=bpy.data.armatures.new(key+'_skeleton');obj=bpy.data.objects.new(key+'__RIG',data);bpy.context.collection.objects.link(obj);bpy.context.view_layer.objects.active=obj;obj.select_set(True)
    bpy.ops.object.mode_set(mode='EDIT')
    for n,(head,tail,parent) in b.items():
        bone=data.edit_bones.new(n);bone.head=head;bone.tail=tail
        if parent:bone.parent=data.edit_bones[parent]
    bpy.ops.object.mode_set(mode='OBJECT');obj.show_in_front=True;obj.select_set(False);return obj

def actions(rig):
    # Per-rig two explicitly named NLA strips, retained for GLTF export.
    rig.animation_data_create();rig.animation_data.action=None
    for name,frames in [('idle',[(1,0),(13,.018),(25,0)]),('walk',[(1,0),(7,1),(13,0),(19,-1),(25,0)])]:
        a=bpy.data.actions.new(rig.name+'_'+name);rig.animation_data.action=a
        for frame,v in frames:
            for bone in rig.pose.bones:
                bone.rotation_mode='XYZ';bone.rotation_euler=(0,0,0);bone.location=(0,0,0)
            if name=='idle':
                rig.pose.bones['chest'].rotation_euler.x=v;rig.pose.bones['head'].rotation_euler.y=v*.7
            else:
                for suf,sg in [('.L',1),('.R',-1)]:
                    rig.pose.bones['thigh'+suf].rotation_euler.x=sg*v*.38
                    rig.pose.bones['shin'+suf].rotation_euler.x=max(0,-sg*v)*.33
                    rig.pose.bones['upper_arm'+suf].rotation_euler.x=-sg*v*.25
                    rig.pose.bones['forearm'+suf].rotation_euler.x=.12+sg*v*.07
                rig.pose.bones['pelvis'].rotation_euler.z=.028*v
            for bone in rig.pose.bones:bone.keyframe_insert(data_path='rotation_euler',frame=frame,group=bone.name)
        rig.animation_data.action=None;tr=rig.animation_data.nla_tracks.new();tr.name=name;strip=tr.strips.new(name,1,a);strip.name=name;strip.blend_type='REPLACE';tr.mute=True
    bpy.context.scene.frame_set(1)

def meshobj(key,data,rig,mats,lod):
    mesh=bpy.data.meshes.new(key+f'_R{lod}_Mesh');mesh.from_pydata(data.v,[],data.f);mesh.update();mesh.validate(verbose=False)
    obj=bpy.data.objects.new(key+f'__R{lod}',mesh);bpy.context.collection.objects.link(obj);obj.parent=rig
    for a in mats:mesh.materials.append(a)
    for p,i in zip(mesh.polygons,data.m):p.material_index=i;p.use_smooth=True
    bm=bmesh.new();bm.from_mesh(mesh);bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces));bm.to_mesh(mesh);bm.free();mesh.update()
    make_uv(mesh)
    for n in rig.data.bones.keys():obj.vertex_groups.new(name=n)
    for i,w in enumerate(data.w):
        for n,x in w.items():obj.vertex_groups[n].add([i],x,'REPLACE')
    mod=obj.modifiers.new('Citizen skeleton','ARMATURE');mod.object=rig;obj['render_lod']=lod;obj['triangles']=data.tri();return obj

def export_model(key,rig,meshes,species):
    bpy.ops.object.select_all(action='DESELECT');rig.select_set(True)
    for ob in meshes:ob.select_set(True)
    bpy.context.view_layer.objects.active=rig
    for tr in rig.animation_data.nla_tracks:tr.mute=False
    path=RUNTIME/species/(key+'.glb');path.parent.mkdir(exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=str(path),export_format='GLB',use_selection=True,export_animations=True,export_animation_mode='NLA_TRACKS',export_skins=True,export_materials='EXPORT',export_extras=True,export_cameras=False,export_lights=False,export_yup=True)
    for tr in rig.animation_data.nla_tracks:tr.mute=True
    bpy.context.scene.frame_set(1);bpy.ops.object.select_all(action='DESELECT')
    return path

def create_species(si):
    for obj in list(bpy.data.objects):bpy.data.objects.remove(obj,do_unlink=True)
    for dat in list(bpy.data.meshes):
        if dat.users==0:bpy.data.meshes.remove(dat)
    bpy.data.orphans_purge(do_local_ids=True,do_linked_ids=True,do_recursive=True)
    species=f'SPC-{si+1:06d}';records=[];items=[]
    for stage in ['elder']:
        for sex in ['male','female']:
            count=2
            for var in range(1,count+1):
                key=f'CIT-{species}-{stage}-{sex}-{var:02d}';p=shape_params(si,stage,sex,var);b=bones_for(p)
                skin=p['skin'];cloth=p['cloth'];hair=p['hair']
                mats=[mat(key+'_woven_overgarment',cloth,.92),mat(key+'_skin',skin,.68),mat(key+'_leather',tuple(x*.47 for x in cloth)),mat(key+'_trouser',tuple(x*.73 for x in cloth)),mat(key+'_hair',hair,.7),mat(key+'_eye',(.31,.28,.24),.52),mat(key+'_iris',(.035,.027,.019),.35),mat(key+'_fastener',(.35,.22,.10)),mat(key+'_lip',mix(skin,(.28,.085,.06),.24)),mat(key+'_cloth_seam',tuple(c*.91 for c in cloth),.96),mat(key+'_hair_variation',mix(hair,(.35,.34,.31),.15) if var==2 else tuple(c*.94 for c in hair),.76)]
                augment_materials(mats)
                rig=armature(key,b);meshes=[];tris=[]
                for lod in [0,1]:
                    q=close_mesh(p,b,Mesh) if lod==0 else geom(p,b,lod)
                    if lod==1:
                        for j,frac in [(0,.94),(1,.17)]:
                            for i in range(8):
                                a=2*pi*i/8;left=.5+.5*max(-1,min(1,cos(a)*2.4));q.w[j*8+i]={k:x for k,x in {'pelvis':1-frac,'thigh.L':frac*left,'thigh.R':frac*(1-left)}.items() if x>1e-6}
                    tris.append(q.tri());meshes.append(meshobj(key,q,rig,mats,lod))
                print('MODEL',key,'tri',tris,flush=True)
                assert tris[0]<=10000,(key,tris)
                assert tris[1]<=500,(key,tris)
                actions(rig);path=export_model(key,rig,meshes,species)
                # Source authoring scene gallery only: runtime positions all origin, choose exact named mesh role.
                rig.location=((len(items)%4)*1.25,0,0);meshes[1].hide_render=True;meshes[1].hide_viewport=True
                items.append((rig,meshes[0]))
                records.append(dict(id=key,species_id=species,stage=stage,sex=sex,variant=var,height_m=round(p['h'],4),body_frame=round(p['sh']/p['h'],5),hair_style=p['style'],rig_family='hominin_biped_v1',rig_node=rig.name,lod_nodes=[x.name for x in meshes],triangles=tris,material_count=len(mats),clips=['idle','walk'],bones=list(b.keys()),material_names=[a.name for a in mats],material_semantics={'skin':[mats[i].name for i in (1,8)],'hair':[mats[i].name for i in (4,10)],'cloth':[mats[i].name for i in (0,3,9)],'leather':[mats[2].name]},source=str((SOURCE/(species+'-elders.blend')).relative_to(ROOT)),runtime=str(path.relative_to(ROOT)),sha256=hashlib.sha256(path.read_bytes()).hexdigest(),bytes=path.stat().st_size,fictional_interpretation=si>0))
    bpy.context.scene.render.fps=24
    bpy.context.scene.frame_start=1;bpy.context.scene.frame_end=25
    bpy.ops.wm.save_as_mainfile(filepath=str(SOURCE/(species+'-elders.blend')),compress=True)
    return records

if __name__=='__main__':
    argv=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else []
    selection=[0];all=[]
    for si in selection:all.extend(create_species(si))
    (DOC/'citizen_human_elders_registry.json').write_text(json.dumps({'schema':1,'scope':'Original clothed human elder visual archetypes; no population, biological ageing process or naming authority.','records':all},indent=2)+'\n')

