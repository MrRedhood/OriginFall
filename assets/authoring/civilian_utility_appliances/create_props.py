import os,sys,json,hashlib,math
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from advanced_mesh import Mesh,PAL,mat,bpy,Vector,pi,sin,cos
from pathlib import Path
B=Path(__file__).parent
PAL.update({
 'porcelain':(.73,.75,.735),'ivory':(.68,.68,.61),'warmgrey':(.49,.50,.48),'palegrey':(.59,.62,.61),
 'brushed':(.43,.48,.51),'rim':(.60,.64,.65),'slate':(.13,.17,.19),'darkglass':(.055,.076,.087),
 'glossblack':(.033,.039,.045),'rubber':(.064,.066,.065),'bluegrey':(.09,.23,.28),'deepteal':(.065,.27,.285),
 'mutedgreen':(.27,.47,.39),'display':(.11,.21,.23),'displaybar':(.43,.57,.52),'glassmist':(.54,.65,.62),
 'glassshade':(.34,.43,.43),'tealtrim':(.22,.40,.38),'icewhite':(.80,.83,.80),'amber':(.69,.45,.15),
 'darksteel':(.21,.25,.28),'screenaccent':(.47,.54,.48),'button':(.31,.36,.36),
})
mat.name='OriginFall shared inert civilian utility stock vertex material'
p=mat.node_tree.nodes.get('Principled BSDF');p.inputs['Roughness'].default_value=.56
# Low-cost per-tier hard-surface modeling. All control marks, doors, spouts,
# containers and fittings are closed, opaque, nonfunctional visual geometry.
def orient(v,axis):
    x,y,z=v
    if axis=='Y':return (x,z,-y)
    if axis=='X':return (z,x,y)
    return v

def add(c,v):return tuple(c[i]+v[i] for i in range(3))
class PropMesh(Mesh):
    def __init__(self):
        super().__init__();self.flat=set()
    def create(self,*args,**kwargs):
        ob=super().create(*args,**kwargs)
        for i in self.flat:ob.data.polygons[i].use_smooth=False
        return ob
    def box(self,center,size,col):
        start=len(self.f);super().box(center,size,col);self.flat.update(range(start,len(self.f)))
    def tube(self,pts,r,col,sides=6,flat=1):
        # For planar handles and the curved tap, choose a stable cross-section
        # basis. This avoids the source helper rolling 90 degrees at a vertical
        # last bend and twisting an otherwise continuous exterior silhouette.
        points=[Vector(p) for p in pts]
        span=[max(p[k] for p in points)-min(p[k] for p in points) for k in range(3)]
        fixed=Vector([float(k==min(range(3),key=lambda i:span[i])) for k in range(3)])
        rings=[]
        for i,p in enumerate(points):
            tangent=points[min(i+1,len(points)-1)]-points[max(i-1,0)]
            if tangent.length<1e-8:continue
            tangent.normalize();u=fixed-tangent*tangent.dot(fixed)
            if u.length<1e-6:
                u=Vector((0,1,0))-tangent*tangent.y
            u.normalize();v=tangent.cross(u)
            rings.append(self.ring([p+r*(cos(2*pi*j/sides)*u+flat*sin(2*pi*j/sides)*v) for j in range(sides)],col,0))
        for a,b in zip(rings,rings[1:]):self.bridge(a,b)
        if len(rings)>1:
            start=len(self.f);self.cap(rings[0],pts[0],col,True);self.cap(rings[-1],pts[-1],col)
            self.flat.update(range(start,len(self.f)))

def box(m,c,size,col,d,axis='Z',r=None):
    # Rounded-rectangle section and thin vertical bevel for realistic appliance panels.
    # The dimensions are artistic-scale approximations, not engineering specs.
    W,D,H=size
    if d>0 and (min(W,D)<.04 and H<.028): # tiny cosmetic panel marks; no unnecessary roundness
        dims=(W,D,H) if axis=='Z' else (W,H,D) if axis=='Y' else (H,W,D)
        m.box(c,dims,col);return
    R=r if r is not None else min(W,D,H)*.09
    R=min(R,W*.38,D*.38,H*.38);q=[6,3,2,1][d]
    rings=[]
    for z,shrink in [(-H/2,R*.33),(-H/2+R*.35,0),(H/2-R*.35,0),(H/2,R*.33)]:
        if d>=2 and len(rings)==1 and shrink==0: # preserve bevel only at top in far tiers
            continue
        hw=W/2-shrink;hd=D/2-shrink;rr=max(.00008,R-shrink*.4);pts=[]
        for k,(sx,sy) in enumerate([(1,1),(-1,1),(-1,-1),(1,-1)]):
            cx=sx*(hw-rr);cy=sy*(hd-rr)
            for j in range(q+1):
                a=k*pi/2+j*pi/(2*q)
                pts.append(add(c,orient((cx+rr*cos(a),cy+rr*sin(a),z),axis)))
        rings.append(m.ring(pts,col,.015))
    for k,(a,b) in enumerate(zip(rings,rings[1:])):
        start=len(m.f);m.bridge(a,b)
        # A long planar panel should remain flat; corners and narrow bevels
        # retain smooth normals. The planar caps cannot be smoothed into
        # a triangular pyramid-shaped shading artifact.
        if len(rings)==2 or k==1:
            for i in range(len(a)):
                j=(i+1)%len(a)
                if (Vector(m.v[a[i]])-Vector(m.v[a[j]])).length>R*2.2:
                    m.flat.add(start+i*2);m.flat.add(start+i*2+1)
    cap_start=len(m.f)
    m.cap(rings[0],add(c,orient((0,0,-H/2),axis)),col,True)
    m.cap(rings[-1],add(c,orient((0,0,H/2),axis)),col)
    m.flat.update(range(cap_start,len(m.f)))

def cyl(m,c,r,h,col,d,axis='Z',r2=None):
    n=[32,20,12,8][d];r2=r if r2 is None else r2
    A=m.ring([add(c,orient((r*cos(i*2*pi/n),r*sin(i*2*pi/n),0),axis)) for i in range(n)],col,.025)
    B=m.ring([add(c,orient((r2*cos(i*2*pi/n),r2*sin(i*2*pi/n),h),axis)) for i in range(n)],col,.025)
    m.bridge(A,B);start=len(m.f);m.cap(A,c,col,True);m.cap(B,add(c,orient((0,0,h),axis)),col);m.flat.update(range(start,len(m.f)))

def ring(m,c,r,width,depth,col,d,axis='Z'):
    n=[36,24,16,10][d];r0=max(r-width,.0002)
    rs=[]
    for rad,z in [(r,0),(r,depth),(r0,depth),(r0,0)]:
        rs.append(m.ring([add(c,orient((rad*cos(i*2*pi/n),rad*sin(i*2*pi/n),z),axis)) for i in range(n)],col,.02))
    for i in range(4):m.bridge(rs[i],rs[(i+1)%4])

def panel(m,x,y,z,w,h,dep,col,d):
    box(m,(x,y,z),(w,h,dep),col,d,'Y',min(w,h)*.08)
def line(m,x,y,z,w,h,col):
    m.box((x,y,z),(w,.004,h),col)
def bars(m,y,z,start,span,n,col,d,h=.009):
    if d>=3:n=max(1,n//2)
    for j in range(n):
        line(m,start+span*(j+.5)/n,y,z,span*.65/n,h,col)
def feet(m,W,D,h,d):
    if d<3:
        for x in [-W*.34,W*.34]:
            for y in [-D*.34,D*.34]:
                cyl(m,(x,y,0),min(W,D)*.065,h,'rubber',d)
def handle(m,x,y,z,length,vertical,d,col='rim'):
    # Decorative closed handle; no part operates.
    if d>=3:
        m.box((x,y+.012,z),(.019,.024,length) if vertical else (length,.025,.019),col)
        return
    a=(-length/2,length/2);pts=[]
    if vertical:
        pts=[(x,y,z+a[0]),(x,y+.028,z+a[0]+.022),(x,y+.035,z),(x,y+.028,z+a[1]-.022),(x,y,z+a[1])]
    else:
        pts=[(x+a[0],y,z),(x+a[0]+.025,y+.026,z),(x,y+.032,z),(x+a[1]-.025,y+.026,z),(x+a[1],y,z)]
    m.tube(pts,.014,col,[12,8,5,4][d],.85)

def washer(d):
    m=PropMesh();W=.60;D=.57;H=.85
    feet(m,W,D,.035,d);box(m,(0,0,.035+H/2),(W,D,H),'porcelain',d,r=.018)
    panel(m,0,.29,.48,.51,.61,.028,'palegrey',d);ring(m,(0,.306,.445),.222,.022,.016,'rim',d,'Y')
    ring(m,(0,.323,.445),.200,.021,.009,'rubber',d,'Y');cyl(m,(0,.331,.445),.177,.012,'darkglass',d,'Y')
    if d<2:
        cyl(m,(0,.345,.445),.151,.0015,'slate',d,'Y')
        line(m,-.052,.349,.496,.117,.009,'darksteel')
    panel(m,0,.292,.806,.52,.070,.015,'icewhite',d);panel(m,-.15,.303,.805,.16,.038,.01,'display',d)
    cyl(m,(.148,.306,.807),.029,.014,'rim',d,'Y')
    if d<2:
        bars(m,.309,.806,-.03,.115,4,'button',d);line(m,.151,.322,.818,.006,.013,'darksteel')
        line(m,-.12,.302,.754,.13,.009,'darksteel')
    return m

def dryer(d):
    m=PropMesh();W=.605;D=.59;H=.86
    feet(m,W,D,.025,d);box(m,(0,0,.025+H/2),(W,D,H),'warmgrey',d,r=.022)
    panel(m,0,.301,.486,.49,.59,.032,'palegrey',d)
    panel(m,0,.322,.488,.395,.472,.020,'slate',d)
    panel(m,0,.336,.492,.332,.388,.012,'darkglass',d)
    handle(m,.163,.344,.49,.135,True,d,'palegrey')
    panel(m,0,.301,.132,.47,.129,.014,'darksteel',d)
    for j in range([10,6,4,2][d]):line(m,0,.311,.087+j*.078/max(1,[10,6,4,2][d]-1),.36,.006,'rubber')
    panel(m,0,.302,.806,.49,.079,.012,'slate',d)
    panel(m,.06,.312,.807,.18,.042,.01,'display',d)
    cyl(m,(-.174,.312,.805),.028,.014,'rim',d,'Y')
    if d<2:bars(m,.319,.807,-.12,.10,3,'screenaccent',d)
    return m

def dispenser(d):
    m=PropMesh();box(m,(0,-.024,.144),(.118,.048,.28),'rim',d,r=.01)
    box(m,(0,.015,.158),(.121,.093,.277),'icewhite',d,r=.025)
    panel(m,0,.065,.144,.038,.118,.006,'bluegrey',d)
    panel(m,0,.068,.19,.021,.063,.005,'tealtrim',d)
    box(m,(0,.015,.022),(.083,.067,.023),'slate',d,r=.012)
    panel(m,0,.066,.052,.073,.027,.008,'palegrey',d)
    if d<2:panel(m,0,.069,.275,.036,.010,.002,'button',d)
    return m

def tap(d):
    m=PropMesh();cyl(m,(0,0,0),.056,.016,'rim',d);cyl(m,(0,0,.016),.039,.035,'brushed',d)
    # Smooth curving exterior arc, closed ends, no water passage/engineering details.
    pts=[(0,0,.045),(0,-.003,.097),(0,.002,.158),(0,.022,.198),(0,.060,.210),(0,.108,.194),(0,.129,.155)]
    if d>=2:pts=[pts[i] for i in [0,2,4,6]]
    m.tube(pts,.027,'brushed',[18,12,8,6][d])
    cyl(m,(0,.129,.139),.024,.016,'darksteel',d)
    panel(m,0,.031,.081,.026,.017,.005,'darkglass',d)
    if d<2:ring(m,(0,0,.017),.051,.004,.004,'darksteel',d)
    return m

def dishwasher(d):
    m=PropMesh();W=.60;D=.59;H=.82
    feet(m,W,D,.022,d);box(m,(0,0,.022+H/2),(W,D,H),'warmgrey',d,r=.014)
    panel(m,0,.301,.433,.57,.734,.023,'brushed',d)
    panel(m,0,.315,.79,.54,.068,.015,'slate',d)
    handle(m,0,.323,.711,.431,False,d,'rim')
    panel(m,0,.302,.052,.55,.074,.014,'rubber',d)
    if d<2:
        panel(m,.09,.325,.789,.175,.028,.005,'display',d);bars(m,.331,.795,-.19,.18,5,'button',d)
        line(m,0,.317,.18,.50,.003,'darksteel')
    elif d==2:panel(m,.09,.325,.789,.175,.025,.003,'display',d)
    return m

def leak(d):
    m=PropMesh();box(m,(0,0,.010),(.088,.079,.020),'tealtrim',d,r=.007)
    box(m,(0,0,.031),(.086,.077,.029),'porcelain',d,r=.012)
    if d<3:
        box(m,(0,.006,.046),(.044,.022,.002),'palegrey',d,r=.003)
        cyl(m,(0,.004,.047),.0055,.002,'deepteal',d)
    else:box(m,(0,.005,.046),(.025,.012,.003),'tealtrim',d,r=.002)
    if d<2:
        for x in [-.025,.025]:box(m,(x,0,.003),(.007,.040,.005),'rubber',d)
    return m

def meter(d):
    m=PropMesh();box(m,(0,0,.066),(.162,.114,.095),'bluegrey',d,r=.022)
    cyl(m,(0,0,.10),.056,.025,'darksteel',d);cyl(m,(0,0,.125),.054,.009,'rim',d)
    cyl(m,(0,0,.133),.048,.006,'palegrey',d);box(m,(0,0,.14),(.068,.035,.004),'display',d,r=.005)
    for s in [-1,1]:
        x=-.138 if s<0 else .083
        cyl(m,(x,0,.05),.031,.055,'brushed',d,'X')
        cyl(m,((-.14 if s<0 else .13),0,.05),.038,.016,'darksteel',d,'X')
        if d<2:
            cyl(m,((-.118 if s<0 else .107),0,.05),.035,.008,'rim',d,'X')
    if d<2:
        for j in range(5):m.box((-.025+j*.012,0,.143),(.007,.016,.002),'displaybar')
    return m

def fridge(d):
    m=PropMesh();W=.67;D=.68;H=1.78;feet(m,W,D,.037,d)
    box(m,(0,0,.037+H/2),(W,D,H),'palegrey',d,r=.023)
    panel(m,0,.350,.608,.645,1.066,.03,'porcelain',d)
    panel(m,0,.35,1.49,.645,.644,.03,'palegrey',d)
    line(m,0,.369,1.162,.61,.013,'darksteel')
    handle(m,.254,.369,.68,.42,True,d,'brushed');handle(m,.254,.369,1.40,.245,True,d,'brushed')
    if d<2:
        panel(m,-.145,.371,1.625,.127,.052,.009,'display',d)
        bars(m,.377,1.625,-.184,.08,3,'displaybar',d,.011)
        panel(m,0,.341,.044,.585,.041,.018,'darksteel',d)
    return m

def freezer(d):
    m=PropMesh();W=1.10;D=.64;H=.84;feet(m,W,D,.030,d)
    box(m,(0,0,.428),(W,D,.796),'ivory',d,r=.027)
    box(m,(0,0,.843),(W+.016,D+.018,.086),'porcelain',d,r=.019)
    panel(m,0,.327,.791,1.00,.018,.007,'darksteel',d);handle(m,0,.333,.828,.326,False,d,'palegrey')
    panel(m,.395,.327,.165,.198,.123,.014,'slate',d)
    if d<2:
        for j in range(4):line(m,.395,.337,.124+j*.025,.156,.009,'rubber')
        panel(m,-.386,.329,.17,.07,.032,.006,'bluegrey',d)
    return m

def controller(d):
    m=PropMesh();box(m,(0,-.015,.086),(.192,.03,.17),'porcelain',d,r=.008)
    panel(m,0,.009,.086,.202,.18,.023,'slate',d)
    panel(m,0,.023,.092,.173,.135,.009,'darkglass',d)
    panel(m,0,.028,.092,.155,.116,.004,'display',d)
    if d<3:
        for j in range(3 if d<2 else 2):
            line(m,-.023,.031,.060+j*.027,.078,.012,'displaybar')
            line(m,.048,.031,.060+j*.027,.022,.012,'deepteal')
    if d<2:line(m,0,.024,.020,.034,.004,'screenaccent')
    return m

def induction(d):
    m=PropMesh();box(m,(0,0,.035),(.36,.39,.068),'slate',d,r=.017)
    box(m,(0,0,.073),(.352,.382,.013),'glossblack',d,r=.006)
    for radius in [.122,.084] if d<2 else [.121]:
        ring(m,(0,-.028,.081),radius,.004,.0013,'darksteel',d)
    box(m,(0,.145,.081),(.22,.06,.002),'display',d,r=.001)
    if d<2:
        for x in [-.1,-.057,.058,.1]:m.box((x,.145,.083),(.021,.012,.002),'button')
        m.box((0,.152,.083),(.053,.012,.002),'displaybar')
    return m

def microwave(d):
    m=PropMesh();box(m,(0,0,.168),(.49,.39,.322),'brushed',d,r=.015)
    panel(m,-.082,.203,.173,.306,.287,.025,'slate',d)
    panel(m,-.09,.219,.178,.258,.218,.010,'darkglass',d)
    handle(m,.052,.223,.18,.174,True,d,'rim')
    panel(m,.178,.202,.177,.122,.273,.023,'palegrey',d)
    panel(m,.178,.218,.269,.092,.041,.006,'display',d)
    if d<2:
        for j in range(3):
            for k in range(3):panel(m,.149+k*.029,.218,.211-j*.024,.019,.015,.004,'button',d)
        cyl(m,(.178,.219,.09),.026,.009,'rim',d,'Y')
        line(m,-.086,.227,.139,.192,.006,'darksteel')
    else:cyl(m,(.178,.218,.098),.025,.009,'rim',d,'Y')
    return m

def rice(d):
    m=PropMesh();cyl(m,(0,0,0),.118,.024,'rubber',d)
    cyl(m,(0,0,.024),.143,.174,'ivory',d,r2=.148)
    cyl(m,(0,0,.198),.149,.016,'darksteel',d)
    cyl(m,(0,0,.214),.148,.022,'palegrey',d,r2=.125)
    # Rounded opaque lid cap and carry arch.
    cyl(m,(0,0,.235),.125,.02,'palegrey',d,r2=.074)
    m.tube([(-.065,0,.249),(-.055,0,.283),(0,0,.295),(.055,0,.283),(.065,0,.249)],.013,'slate',[12,8,5,4][d])
    for x in [-.154,.154]:box(m,(x,0,.184),(.046,.066,.027),'darksteel',d,r=.009)
    panel(m,0,.15,.102,.12,.075,.006,'slate',d);panel(m,0,.156,.109,.08,.039,.005,'display',d)
    if d<2:line(m,.022,.16,.102,.026,.008,'amber')
    return m

def processor(d):
    m=PropMesh();box(m,(0,0,.073),(.255,.234,.14),'warmgrey',d,r=.027)
    panel(m,0,.119,.072,.151,.055,.009,'slate',d)
    if d<3:
        for x in [-.047,0,.047]:cyl(m,(x,.127,.072),.012,.006,'rim',d,'Y')
    cyl(m,(0,0,.143),.103,.026,'darksteel',d)
    cyl(m,(0,0,.169),.113,.134,'glassshade',d,r2=.125)
    ring(m,(0,0,.174),.113,.009,.008,'glassmist',d)
    cyl(m,(0,0,.303),.131,.02,'slate',d)
    cyl(m,(.044,0,.323),.044,.064,'glassmist',d)
    cyl(m,(.044,0,.387),.048,.012,'rubber',d)
    m.tube([(.115,0,.279),(.160,0,.268),(.171,0,.222),(.163,0,.183),(.112,0,.177)],.013,'slate',[10,8,5,4][d])
    return m

def blender(d):
    m=PropMesh();box(m,(0,0,.075),(.176,.174,.145),'slate',d,r=.026)
    panel(m,0,.091,.072,.128,.059,.012,'brushed',d)
    cyl(m,(0,.099,.07),.027,.011,'darksteel',d,'Y')
    cyl(m,(0,0,.147),.071,.024,'rubber',d)
    # Closed tapered eight-or-more-sided pitcher with opaque glasslike color;
    # no blade, motor, blade attachment or control implementation.
    n=[16,12,8,6][d];rs=[]
    for z,r,c in [(.172,.060,'glassshade'),(.204,.075,'glassmist'),(.384,.101,'glassmist'),(.408,.107,'glassshade')]:
        rs.append(m.ring([(r*cos(i*2*pi/n),r*sin(i*2*pi/n),z) for i in range(n)],c,.05))
    for a,b in zip(rs,rs[1:]):m.bridge(a,b)
    m.cap(rs[0],(0,0,.172),'glassshade',True);m.cap(rs[-1],(0,0,.408),'glassshade')
    cyl(m,(0,0,.408),.109,.018,'darksteel',d,r2=.103)
    cyl(m,(0,0,.426),.046,.011,'rim',d)
    m.tube([(.094,0,.377),(.144,0,.357),(.158,0,.295),(.151,0,.237),(.071,0,.212)],.012,'glassshade',[12,8,5,4][d])
    if d<2:
        for i in range(4):m.box((-.038,.085,.253+i*.026),(.025,.002,.003),'glassshade')
    return m

builders={k:v for k,v in [('washer',washer),('dryer',dryer),('dispenser',dispenser),('tap',tap),('dishwasher',dishwasher),('leak',leak),('meter',meter),('fridge',fridge),('freezer',freezer),('controller',controller),('induction',induction),('microwave',microwave),('rice',rice),('processor',processor),('blender',blender)]}
catalog=json.load(open(B/'catalog.json'))
groups={};manifest=[]
args=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else ['batch']
folder=B/args[0];folder.mkdir(exist_ok=True)
stem='Civilian_Utility_Appliances_001'
for a in catalog:
    id=a['id'];tiers={};obs=[]
    for d,tier in enumerate(('MASTER','R0','R1','R2')):
        m=builders[a['shape']](d)
        ob=m.create(id+'_'+tier+'_MAIN'); ob['stable_id']=id;ob['asset_id']=id;ob['tier']=tier;ob['source_catalog_id']=id;ob['queue_name']=a['name'];ob['visual_status']='Closed inert exterior stock prop; no appliance function, safety, utility connection, or gameplay effect implemented.'
        tiers[tier]={'MAIN':{'triangles':len(ob.data.polygons),'verts':len(ob.data.vertices),'preview_offset_x_m':0}}
        obs.append(ob)
    groups[id]=obs
    manifest.append({**a,'category':'Civilian utility appliance and equipment exterior','tiers':tiers,'material_count':1,'texture_bytes':0,'functional_integration':'unverified','asset_placement':'independent centered LOD object nodes; renderer chooses one tier'})
# Actual R0 previews created at matched angle with transparent background.
scene=bpy.context.scene;scene.render.engine='BLENDER_WORKBENCH';scene.display.shading.light='STUDIO'
scene.display.shading.color_type='VERTEX';scene.display.shading.show_shadows=True
scene.display.shading.show_cavity=True;scene.display.shading.cavity_type='BOTH';scene.display.shading.show_object_outline=False
scene.render.resolution_x=400;scene.render.resolution_y=400;scene.render.resolution_percentage=100;scene.render.film_transparent=True
bpy.ops.object.camera_add();cam=bpy.context.object;cam.data.type='ORTHO';scene.camera=cam
for a in manifest:
    id=a['id'];points=[]
    for b,obs in groups.items():
        for ob in obs:
            ob.hide_render=not(b==id and ob['tier']=='R0')
            if not ob.hide_render:points.extend(v.co for v in ob.data.vertices)
    lo=Vector([min(v[k] for v in points) for k in range(3)]);hi=Vector([max(v[k] for v in points) for k in range(3)])
    focus=(lo+hi)/2;ext=max(hi-lo)
    cam.location=focus+Vector((.59,1.10,.59))*ext*2.5
    cam.rotation_euler=(focus-cam.location).to_track_quat('-Z','Y').to_euler()
    cam.data.ortho_scale=ext*1.44;cam.data.clip_start=.0004;cam.data.clip_end=20
    scene.render.filepath=str(folder/(id+'_R0.png'));bpy.ops.render.render(write_still=True)
for obs in groups.values():
    for ob in obs:ob.hide_render=False;ob.hide_set(ob['tier']!='R0')
blend=folder/(stem+'.blend');bpy.ops.wm.save_as_mainfile(filepath=str(blend),compress=True)
bpy.ops.object.select_all(action='DESELECT')
for obs in groups.values():
    for ob in obs:
        if ob['tier']!='MASTER':ob.hide_set(False);ob.select_set(True)
glb=folder/(stem+'.glb');bpy.ops.export_scene.gltf(filepath=str(glb),export_format='GLB',use_selection=True,export_extras=True,export_vertex_color='ACTIVE')
json.dump({'batch':'civilian_utility_001','asset_count':len(manifest),'blender':bpy.app.version_string,'assets':manifest,'blend_sha256':hashlib.sha256(blend.read_bytes()).hexdigest(),'glb_sha256':hashlib.sha256(glb.read_bytes()).hexdigest()},open(folder/'manifest.json','w'),indent=2)
