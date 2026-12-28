import bpy, math, json, hashlib, os
from mathutils import Vector, Quaternion
from pathlib import Path
root=Path(__file__).parent
SPEC=[
(6,'Sylvan',1.78,.168,.95,[(.29,.39,.21),(.47,.36,.21)],[(.19,.26,.14),(.35,.30,.15)]),
(7,'Stonekin',1.49,.225,1.26,[(.39,.35,.31),(.48,.42,.35)],[(.29,.22,.17),(.33,.29,.23)]),
(8,'Marshborn',1.67,.174,1.02,[(.28,.38,.24),(.44,.48,.29)],[(.21,.29,.17),(.30,.25,.17)]),
(9,'Tidefolk',1.73,.163,.97,[(.28,.42,.45),(.43,.50,.48)],[(.19,.34,.36),(.27,.30,.24)]),
(10,'Dunewalkers',1.91,.163,.91,[(.46,.31,.20),(.58,.40,.26)],[(.37,.28,.16),(.39,.37,.28)])]
def material(name,col,rough=.82):
    m=bpy.data.materials.new(name);m.diffuse_color=(*col,1);m.use_nodes=True
    p=m.node_tree.nodes.get('Principled BSDF');p.inputs['Base Color'].default_value=(*col,1);p.inputs['Roughness'].default_value=rough
    return m
class Builder:
    def __init__(self): self.v=[];self.f=[];self.mi=[];self.w=[]
    def vert(self,p,b): self.v.append(tuple(p));self.w.append(b);return len(self.v)-1
    def face(self,p,m):self.f.append(p);self.mi.append(m)
    def ring(self,rings,n,m,b):
        # rows center X,Y,Z followed by X/Y radii; oriented along Z
        inds=[]
        for x,y,z,rx,ry in rings:
            inds.append([self.vert((x+rx*math.cos(2*math.pi*j/n),y+ry*math.sin(2*math.pi*j/n),z),b) for j in range(n)])
        self.face(tuple(reversed(inds[0])),m);self.face(tuple(inds[-1]),m)
        for a,c in zip(inds,inds[1:]):
            for j in range(n):self.face((a[j],a[(j+1)%n],c[(j+1)%n],c[j]),m)
    def ell(self,p,r,n,m,b): 
        x,y,z=p;rx,ry,rz=r
        self.ring([(x,y,z-rz*.94,rx*.34,ry*.34),(x,y,z-rz*.53,rx*.84,ry*.84),(x,y,z,rx,ry),(x,y,z+rz*.72,rx*.69,ry*.69),(x,y,z+rz*.98,rx*.14,ry*.14)],n,m,b)
    def limb(self,a,c,ra,rc,n,m,b):
        a=Vector(a);c=Vector(c);d=c-a;q=Vector((0,0,1)).rotation_difference(d.normalized())
        rings=[]
        for k,r in [(0,ra),(.45,(ra+rc)*.53),(1,rc)]:
            center=a+d*k;rings.append([self.vert(center+q@Vector((r*math.cos(j*2*math.pi/n),r*.88*math.sin(j*2*math.pi/n),0)),b) for j in range(n)])
        self.face(tuple(reversed(rings[0])),m);self.face(tuple(rings[-1]),m)
        for x,y in zip(rings,rings[1:]):
            for j in range(n):self.face((x[j],x[(j+1)%n],y[(j+1)%n],y[j]),m)
    def chain(self,rings,n):
        # Continuous skin ring chain: each row center, radius, weights, outgoing material.
        inds=[]
        for i,(p,r,w,m) in enumerate(rings):
            center=Vector(p);prev=Vector(rings[max(0,i-1)][0]);nxt=Vector(rings[min(i+1,len(rings)-1)][0])
            tangent=(nxt-prev).normalized(); u=Vector((0,1,0)).cross(tangent).normalized(); v=tangent.cross(u).normalized()
            inds.append([self.vert(center+u*(r*math.cos(j*2*math.pi/n))+v*(r*.86*math.sin(j*2*math.pi/n)),w) for j in range(n)])
        self.face(tuple(reversed(inds[0])),rings[0][3]);self.face(tuple(inds[-1]),rings[-1][3])
        for i,(x,y) in enumerate(zip(inds,inds[1:])):
            for j in range(n): self.face((x[j],x[(j+1)%n],y[(j+1)%n],y[j]),rings[i][3])
    def patch(self,points,m,b):self.face(tuple(self.vert(p,b) for p in points),m)
def model(spec,stage,sex,var,lod):
    sid,name,H,width,depth,skins,cloths=spec
    adult=stage=='adult';male=sex=='male'
    H*=((1.025 if male else .974) if adult else (.61+.045*var+(0.011 if male else -0.008)))
    H*=1+.043*(var-.5);width*=H/spec[2]*(1+(0.065 if adult and male else -.025)+.085*(var-.5))
    shoulder=width*.91;hip=width*.86; headH=H*(.133 if adult else .185);headW=headH*(.355+.042*var+(.070 if sid==7 else 0)+(.021 if male else -.017))
    crotch=H*(.47 if sid in (6,10) and adult else .42 if adult else .39);neck=H-headH; chest=crotch+(neck-crotch)*.76
    armz=chest; elbow=armz-(H*.168 if adult else H*.14);wrist=elbow-H*.137
    n=9 if lod==0 else 5
    mats=[material('skin',skins[var],.53 if sid==8 else .78),material('woven_outer',cloths[var]),material('woven_trousers',tuple(c*.57 for c in cloths[var])),material('leather',(.20,.115,.058)),material('hair',(.09+.055*var,.075+.035*var,.048+.024*var)),material('eye',(.065,.05,.03)),material('trim',(.49,.40,.23)),material('skin_detail',tuple(c*.67 for c in skins[var]),.59)]
    b=Builder(); P={}
    P['root']=((0,0,0),(0,0,H*.13),None)
    P['pelvis']=((0,0,crotch),(0,0,crotch+H*.07),'root')
    P['spine']=((0,0,crotch+H*.07),(0,0,chest-H*.04),'pelvis')
    P['chest']=((0,0,chest-H*.04),(0,0,neck),'spine')
    P['neck']=((0,0,neck),(0,0,neck+.045*H),'chest')
    P['head']=((0,0,neck+.045*H),(0,0,H),'neck')
    b.ring([(0,0,crotch-H*(.077 if var else .043),hip*(1.25 if var else 1.10),hip*.67*depth),(0,0,crotch+.04*H,hip,hip*.67*depth),(0,0,chest-H*.12,width*.78,width*.54*depth),(0,0,chest,width,width*.62*depth),(0,0,chest+H*.032,width*.88,width*.55*depth),(0,0,neck-H*.028,width*.43,width*.32*depth)],n,1,'spine')
    # Neck and face, facial planes rather than spherical head.
    b.ring([(0,0,neck-.044*H,headW*.64,headW*.67),(0,0,neck-.012*H,headW*.60,headW*.65),(0,0,neck+.19*headH,headW*.65,headW*.63)],n,0,'neck')
    b.ring([(0,-headW*.08,neck-.015*headH,headW*.51,headW*.57),(0,-headW*.11,neck+headH*.17,headW*(.76 if sid!=7 else .88),headW*.74),(0,0,neck+headH*.42,headW,headW*.82),(0,0,neck+headH*.69,headW*.98,headW*.85),(0,headW*.05,neck+headH*.88,headW*.68,headW*.72),(0,headW*.03,H,headW*.22,headW*.28)],n+1,0,'head')
    if lod==0:
        # eyes set against orbital profile and wedge nose
        for s in (-1,1):
            ey=neck+headH*.57; xx=s*headW*.40
            b.ell((xx,-headW*.745,ey),(headW*.13,headW*.045,headH*.012 if sid==10 else headH*.017),5,5,'head')
            b.patch([(xx-headW*.20,-headW*.81,ey+headH*.035),(xx+headW*.16,-headW*.81,ey+headH*.035),(xx+headW*.13,-headW*.81,ey+headH*.052),(xx-headW*.16,-headW*.81,ey+headH*.061)],7,'head')
        z=neck+headH*.4;b.patch([(-headW*.16,-headW*.82,z),(0,-headW*1.045,z-headH*.025),(headW*.16,-headW*.82,z),(0,-headW*.82,z+headH*.18)],0,'head')
        b.patch([(-headW*.26,-headW*.76,neck+headH*.24),(headW*.25,-headW*.76,neck+headH*.24),(0,-headW*.85,neck+headH*.205)],7,'head')
    # hairstyle shapes, for every sex; variant 1 swept crop and variant 2 longer crown.
    if sid in (6,7,10): 
        b.ring([(0,headW*.22,neck+headH*(.46 if var else .73),headW*.96,headW*.72),(0,headW*.08,neck+headH*.86,headW*.92,headW*.83),(headW*.12*var,headW*.09,H+headH*(.075 if var else .035),headW*(.40 if var else .32),headW*.37)],n,4,'head')
        if lod==0 and var:
            b.ring([(headW*.15,headW*.55,neck-headH*.15,headW*.53,headW*.29),(0,headW*.50,neck+headH*.38,headW*.83,headW*.43),(0,headW*.35,neck+headH*.70,headW*.87,headW*.50)],6,4,'head')
    if sid==7 and lod==0:
        for s in (-1,1):
            b.patch([(s*headW*.89,-headW*.37,neck+headH*.24),(s*headW*.95,-headW*.20,neck+headH*.46),(s*headW*.83,headW*.25,neck+headH*.67),(s*headW*.84,-headW*.24,neck+headH*.43)],7,'head')
    for s in (-1,1):
        suffix='.L' if s>0 else '.R'
        # Ear/fins articulated with head, geometry not merely recolor.
        if sid==9:
            b.patch([(s*headW*.73,0,neck+headH*.30),(s*headW*1.58,.018,neck+headH*.62),(s*headW*1.18,.024,neck+headH*.76),(s*headW*.82,0,neck+headH*.65)],0,'head')
            if lod==0:
                b.patch([(s*headW*.73,0,neck+headH*.30),(s*headW*1.10,.027,neck+headH*.55),(s*headW*1.58,.018,neck+headH*.62)],0,'head')
            if lod==0:b.patch([(s*headW*.84,-.002,neck+headH*.37),(s*headW*1.47,.013,neck+headH*.64),(s*headW*1.03,.018,neck+headH*.61)],7,'head')
        else:
            b.ell((s*headW*.94,0,neck+headH*.48),(headW*.21,headW*.21,headH*(.11 if sid==6 else .09)),5 if lod==0 else 4,0,'head') if lod==0 else None
        sh=(s*shoulder,0,chest+H*.024);el=(s*(shoulder+width*.44),-.008*H,elbow);wr=(s*(shoulder+width*.50),-.018*H,wrist);hand=(wr[0],wr[1],wrist-H*.058)
        ua='upper_arm'+suffix;la='lower_arm'+suffix;ha='hand'+suffix
        P[ua]=(sh,el,'chest');P[la]=(el,wr,ua);P[ha]=(wr,hand,la)
        ar=width*(.35 if sid==7 else .34)
        shoulder_start=(s*shoulder*.72,0,chest+H*.04)
        b.chain([(shoulder_start,ar*.82,{'chest':.7,ua:.3},1),
                 (tuple(Vector(sh)+Vector((0,0,-H*.012))),ar*1.02,{'chest':.25,ua:.75},1),
                 (tuple(Vector(sh).lerp(Vector(el),.46)),ar*.96,ua,1),
                 (el,ar*.79,{ua:.48,la:.52},1),
                 (tuple(Vector(el).lerp(Vector(wr),.29)),ar*.83,la,1),
                 (wr,ar*.50,{la:.6,ha:.4},0),
                 (tuple(Vector(wr).lerp(Vector(hand),.48)),ar*.60,ha,0),
                 (hand,ar*.42,ha,0)] if lod==0 else
                [(shoulder_start,ar*.82,{'chest':.5,ua:.5},1),(sh,ar*1.04,ua,1),(el,ar*.81,{ua:.48,la:.52},1),(wr,ar*.50,{la:.6,ha:.4},0),(hand,ar*.40,ha,0)],n)
        if lod==0 and sid in (6,8):
            for j in range(3):
                x=hand[0]+(j-1)*ar*.31
                b.patch([(x-ar*.13,hand[1]-.006,hand[2]+H*.014),(x+ar*.12,hand[1]-.006,hand[2]+H*.014),(x+ar*.12,hand[1]-.006,hand[2]-H*.005),(x-ar*.10,hand[1]-.006,hand[2]-H*.007)],0,ha)
            if sid==8:b.patch([(hand[0]-ar*.47,hand[1],hand[2]),(hand[0]+ar*.50,hand[1],hand[2]),(hand[0]+ar*.26,hand[1],hand[2]-H*.013),(hand[0]-ar*.20,hand[1],hand[2]-H*.013)],7,ha)
        thigh=(s*hip*.50,0,crotch);knee=(s*hip*.57,-H*.008,crotch*.50);ankle=(s*hip*.61,0,H*.069);toe=(ankle[0],-H*.055,H*.036)
        ul='upper_leg'+suffix;ll='lower_leg'+suffix;ft='foot'+suffix
        P[ul]=(thigh,knee,'pelvis');P[ll]=(knee,ankle,ul);P[ft]=(ankle,toe,ll)
        tr=hip*.50
        b.chain([(tuple(Vector(thigh)+Vector((0,0,H*.04))),tr*1.02,{'pelvis':.5,ul:.5},2),
                 (tuple(Vector(thigh).lerp(Vector(knee),.27)),tr,ul,2),
                 (knee,tr*.70,{ul:.5,ll:.5},2),
                 (tuple(Vector(knee).lerp(Vector(ankle),.30)),tr*.83,ll,2),
                 (ankle,tr*.48,{ll:.75,ft:.25},2)] if lod==0 else
                [(tuple(Vector(thigh)+Vector((0,0,H*.04))),tr*1.01,{'pelvis':.5,ul:.5},2),(knee,tr*.70,{ul:.5,ll:.5},2),(ankle,tr*.48,{ll:.75,ft:.25},2)],n)
        b.ring([(ankle[0],-H*.025,H*.009,tr*.59,H*.049),(ankle[0],-H*.02,H*.045,tr*.61,H*.053),(ankle[0],0,H*.087,tr*.51,tr*.56)],n,3,ft)
    # belt and species-specific tunic details
    if lod==0:
        b.ring([(0,0,neck-H*.041,width*.52,width*.38*depth),(0,0,neck-H*.026,width*.45,width*.34*depth)],n,6,'spine')
        b.ring([(0,0,crotch+H*.037,hip*1.055,hip*.67*depth),(0,0,crotch+H*.064,hip*1.055,hip*.67*depth)],n,3,'spine')
        for j in range(3):
            z=crotch+H*(.12+j*.047);y=-width*.61*depth
            if sid==6:
                x=(j-1)*width*.19;b.patch([(x,y,z),(x-width*.12,y-.003,z+H*.024),(x,y-.008,z+H*.052),(x+width*.14,y-.003,z+H*.028)],6,'spine')
            elif sid in (8,9,10):
                b.patch([(-width*.38,y,z),(width*.38,y,z),(width*.32,y,z+H*.011),(-width*.32,y,z+H*.011)],6,'spine')
        for q in (-1,1):
            if var:
                b.patch([(q*width*.67,-width*.38*depth,chest-H*.075),(q*width*.58,-width*.43*depth,chest-H*.14),(q*width*.55,-width*.43*depth,chest-H*.14),(q*width*.64,-width*.38*depth,chest-H*.075)],6,'spine')
            else:
                b.patch([(q*hip*.89,-hip*.36*depth,crotch-H*.03),(q*hip*.82,-hip*.40*depth,crotch+.025*H),(q*hip*.78,-hip*.40*depth,crotch+.025*H),(q*hip*.85,-hip*.36*depth,crotch-H*.03)],6,'spine')
        if sid==7:
            for q in (-1,1):
                b.patch([(q*width*.88,-width*.33*depth,chest),(q*width*.64,-width*.54*depth,chest-H*.07),(q*width*.46,-width*.60*depth,chest-H*.035)],6,'spine')
        if var:
            # offset diagonal sash changes geometry and silhouette, not sex restricted
            b.patch([(-width*.85,-width*.55*depth,chest),(-width*.53,-width*.59*depth,chest),(width*.57,-width*.47*depth,crotch+H*.07),(width*.37,-width*.50*depth,crotch+H*.07)],6,'spine')
    ID=f'CIT-SPC-{sid:06d}-{stage}-{sex}-{var+1:02d}'
    name_id=ID if lod==0 else ID+'_R1'
    mesh=bpy.data.meshes.new(name_id+'_mesh');mesh.from_pydata(b.v,[],b.f);mesh.update()
    obj=bpy.data.objects.new(name_id+'_Body',mesh);bpy.context.collection.objects.link(obj)
    for m in mats:mesh.materials.append(m)
    for p,i in zip(mesh.polygons,b.mi):p.material_index=i;p.use_smooth=True
    # one joined asset, armature uses fixed species-agnostic bone IDs
    arm=bpy.data.armatures.new(name_id+'_Rig');rig=bpy.data.objects.new(name_id,arm);bpy.context.collection.objects.link(rig);obj.parent=rig
    bpy.context.view_layer.objects.active=rig;rig.select_set(True);bpy.ops.object.mode_set(mode='EDIT')
    for bn,(a,c,parent) in P.items():
        bone=arm.edit_bones.new(bn);bone.head=a;bone.tail=c
        if parent:bone.parent=arm.edit_bones[parent]
    bpy.ops.object.mode_set(mode='OBJECT');rig.select_set(False)
    mod=obj.modifiers.new('Skin','ARMATURE');mod.object=rig
    groups={bn:obj.vertex_groups.new(name=bn) for bn in P}
    for i,bn in enumerate(b.w):
        for key,val in (bn.items() if isinstance(bn,dict) else [(bn,1)]):groups[key].add([i],val,'REPLACE')
    for clip,frames in [('Idle',[(1,0),(16,.035),(31,0)]),('Walk',[(1,.36),(13,-.36),(25,.36)])]:
        for frame,x in frames:
            for bn in ['upper_leg.L','upper_leg.R','lower_leg.L','lower_leg.R','upper_arm.L','upper_arm.R','chest']:
                pb=rig.pose.bones[bn];pb.rotation_mode='XYZ';sign=-1 if bn.endswith('.R') else 1
                ang=0
                if clip=='Walk':
                    ang=sign*x*(-.55 if bn.startswith('upper_arm') else .65 if bn.startswith('lower_leg') else 1)
                    if bn=='chest':ang=x*.09
                elif bn=='chest':ang=x
                pb.rotation_euler=(ang,0,0);pb.keyframe_insert('rotation_euler',frame=frame,group=bn)
        action=rig.animation_data.action;action.name=name_id+'_'+clip
        track=rig.animation_data.nla_tracks.new();track.name=name_id+'_'+clip;track.strips.new(action.name,1,action)
        rig.animation_data.action=None
    for pb in rig.pose.bones: pb.rotation_euler=(0,0,0)
    mesh.calc_loop_triangles();tri=len(mesh.loop_triangles)
    return rig,obj,{'id':ID,'node':name_id,'species':f'SPC-{sid:06d}','stage':stage,'sex':sex,'appearance_variant':var+1,'height_m':round(H+headH*(.07 if var else .025) if sid in (6,7,10) else H,4),'triangles':tri,'vertices':len(mesh.vertices),'bones':len(P),'clips':['Idle','Walk'],'geometry_sha256':hashlib.sha256(str(b.v).encode()).hexdigest()}
def clear():
    bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
    for datab in (bpy.data.meshes,bpy.data.armatures,bpy.data.materials,bpy.data.actions):
        for x in list(datab):
            if x.users==0:datab.remove(x)
for spec in SPEC:
    sid,name,*_=spec;clear(); records={};r0=[]
    for lod in [0,1]:
        objs=[]
        for stage in ['adult','child']:
            for sex in ['male','female']:
                for variant in [0,1]:
                    rig,obj,rec=model(spec,stage,sex,variant,lod);objs.extend([rig,obj]);records.setdefault(rec['id'],{})['R'+str(lod)]=rec
                    if lod==0:r0.append((rig,obj))
        bpy.ops.object.select_all(action='DESELECT')
        for obj in objs:obj.select_set(True)
        f=root/'packs'/f'SPC-{sid:06d}_R{lod}.glb'
        bpy.ops.export_scene.gltf(filepath=str(f),use_selection=True,export_format='GLB',export_animations=True,export_animation_mode='NLA_TRACKS',export_optimize_animation_size=True)
        for item in records.values():item['R'+str(lod)]['pack']=str(f.relative_to(root))
    bpy.ops.object.select_all(action='DESELECT')
    bpy.ops.wm.save_as_mainfile(filepath=str(root/'sources'/f'SPC-{sid:06d}.blend'),compress=True)
    (root/'registry'/f'SPC-{sid:06d}.json').write_text(json.dumps({'species':name,'source':f'SPC-{sid:06d}','identity_authority':'OriginAI; visual archetypes only','archetypes':records},indent=2))
    # camera-ready gallery render of R0s
    for o in bpy.data.objects:
        if o.type in ('MESH','ARMATURE') and '_R1' in o.name: o.hide_render=True;o.hide_set(True)
    for i,(rig,obj) in enumerate(r0):
        rig.location=((i%4-1.5)*1.28,0, (0 if i<4 else 2.18)); rig.animation_data.nla_tracks[-1].mute=True
    bpy.ops.object.camera_add(location=(0,-9,3.0));cam=bpy.context.object;cam.rotation_euler=(Vector((0,0,1.85))-cam.location).to_track_quat('-Z','Y').to_euler();cam.data.type='ORTHO';cam.data.ortho_scale=5.7
    scene=bpy.context.scene;scene.camera=cam;scene.render.engine='BLENDER_WORKBENCH';scene.display.shading.light='STUDIO';scene.display.shading.color_type='MATERIAL';scene.display.shading.show_shadows=True;scene.display.shading.show_cavity=True;scene.display.shading.cavity_type='BOTH';scene.display.shading.background_type='WORLD';scene.world.color=(.13,.13,.13);scene.render.resolution_x=1200;scene.render.resolution_y=1000;scene.render.resolution_percentage=100;scene.render.filepath=str(root/'qa'/f'SPC-{sid:06d}.png');scene.frame_set(1);bpy.ops.render.render(write_still=True)
