"""Original authored continuous-surface citizen art for SPC-000006..SPC-000010.
Metric Z-up; front is -Y. Generated mesh only; no biology or identity authority."""
import bpy, math, json, hashlib, random, sys, struct
from mathutils import Vector
from mathutils.kdtree import KDTree
from mathutils.bvhtree import BVHTree
from pathlib import Path
import bmesh
import numpy as np
root=Path(__file__).parent
TAU=math.tau
SPEC=[
(6,'Sylvan',1.78,.190,.95,[(.29,.37,.23),(.44,.35,.23)],[(.18,.27,.16),(.34,.31,.18)]),
(7,'Stonekin',1.49,.232,1.21,[(.37,.35,.31),(.48,.43,.36)],[(.25,.18,.13),(.31,.29,.23)]),
(8,'Marshborn',1.67,.188,1.08,[(.25,.37,.26),(.40,.44,.30)],[(.17,.27,.18),(.27,.24,.16)]),
(9,'Tidefolk',1.73,.183,.99,[(.26,.40,.41),(.39,.46,.43)],[(.15,.28,.31),(.25,.27,.21)]),
(10,'Dunewalkers',1.91,.183,.93,[(.46,.29,.18),(.58,.37,.23)],[(.33,.25,.15),(.38,.34,.25)])]

def mix(a,b,t):return a+(b-a)*t
def gauss(x,c,w):return math.exp(-((x-c)/w)**2)
def vec(x):return Vector(x)
def lerp(a,b,t):return vec(a).lerp(vec(b),t)
def smooth_profile(rows,t):
    if t<=rows[0][0]:return rows[0][1:]
    if t>=rows[-1][0]:return rows[-1][1:]
    for i in range(len(rows)-1):
        a,z=rows[i],rows[i+1]
        if a[0]<=t<z[0]:
            f=(t-a[0])/(z[0]-a[0])
            return tuple(mix(x,y,f) for x,y in zip(a[1:],z[1:]))
    raise ValueError(t)

# Original small seamless surface maps. Shared between all archetypes, no per-character texture allocation.
def make_images():
    images={}
    N=128
    yy,xx=np.mgrid[0:N,0:N]; rng=np.random.default_rng(1601)
    noise=rng.random((N,N))-.5
    for kind in ('fabric','hide','skin','hair'):
        if kind=='fabric':
            height=(np.sin(xx*TAU/4)*np.sin(yy*TAU/8)*.014+np.sin(yy*TAU/4)*.022+noise*.018)
            val=.91+height*1.45
        elif kind=='hide':
            height=.009*np.cos(xx*TAU/16)*np.cos(yy*TAU/16)+noise*.026
            val=.93+height*1.2
        elif kind=='skin':
            height=.005*np.sin(xx*TAU/16)*np.sin(yy*TAU/8)+noise*.016
            val=.98+height*.8
        else:
            height=.017*np.cos(xx*TAU/5)+noise*.005
            val=.91+height*2
        rgba=np.ones((N,N,4),np.float32);rgba[:,:,:3]=val[:,:,None]
        im=bpy.data.images.new('OriginFall_'+kind+'_albedo',width=N,height=N,alpha=True)
        im.pixels.foreach_set(rgba.ravel());im.pack()
        dx=(np.roll(height,-1,axis=1)-np.roll(height,1,axis=1))*7
        dy=(np.roll(height,-1,axis=0)-np.roll(height,1,axis=0))*7
        normal=np.stack([-dx,-dy,np.ones_like(dx)],axis=2);normal/=np.linalg.norm(normal,axis=2,keepdims=True)
        rgba[:,:,:3]=normal*.5+.5
        nm=bpy.data.images.new('OriginFall_'+kind+'_normal',width=N,height=N,alpha=True)
        nm.colorspace_settings.name='Non-Color';nm.pixels.foreach_set(rgba.ravel());nm.pack()
        images[kind]=(im,nm)
    return images

def material(name,col,rough=.8,kind=None,images=None):
    m=bpy.data.materials.new(name);m.diffuse_color=(*col,1);m.use_nodes=True
    nodes=m.node_tree.nodes; links=m.node_tree.links;p=nodes.get('Principled BSDF');p.inputs['Base Color'].default_value=(*col,1);p.inputs['Roughness'].default_value=rough
    if kind:
        texture=nodes.new('ShaderNodeTexImage');texture.image=images[kind][0]
        multiply=nodes.new('ShaderNodeMixRGB');multiply.blend_type='MULTIPLY';multiply.inputs[0].default_value=1;multiply.inputs[2].default_value=(*col,1)
        links.new(texture.outputs['Color'],multiply.inputs[1]);links.new(multiply.outputs['Color'],p.inputs['Base Color'])
        normal=nodes.new('ShaderNodeTexImage');normal.image=images[kind][1]
        nm=nodes.new('ShaderNodeNormalMap');nm.inputs['Strength'].default_value=.27 if kind=='skin' else .55
        links.new(normal.outputs['Color'],nm.inputs['Color']);links.new(nm.outputs['Normal'],p.inputs['Normal'])
    return m

class Builder:
    def __init__(self):
        self.v=[]; self.f=[]; self.mi=[];self.w=[];self.uv=[]
    def vert(self,p,b,uv=None):
        self.v.append(tuple(p));self.w.append(b);self.uv.append(tuple(uv or (p[0]*2,p[2]*2)));return len(self.v)-1
    def face(self,indices,m):self.f.append(tuple(indices));self.mi.append(m)
    def patch(self,points,m,b):
        self.face(tuple(self.vert(p,b) for p in points),m)
    def cap(self,inds,m,reverse=False):self.face(tuple(reversed(inds)) if reverse else inds,m)
    def connect(self,a,b,m):
        assert len(a)==len(b)
        for j in range(len(a)):self.face((a[j],a[(j+1)%len(a)],b[(j+1)%len(a)],b[j]),m)
    def ring(self,rows,n,m,weights,fold=0):
        inds=[]
        for k,(x,y,z,rx,ry) in enumerate(rows):
            verts=[]
            for j in range(n):
                a=TAU*j/n;f=1+fold*(.55*math.cos(a*4+k*.18)+.25*math.cos(a*7-k*.27))
                verts.append(self.vert((x+rx*math.cos(a)*f,y+ry*math.sin(a)*f,z),weights,(j/n,k/max(1,len(rows)-1))))
            inds.append(verts)
        self.cap(inds[0],m,True)
        for a,b in zip(inds,inds[1:]):self.connect(a,b,m)
        self.cap(inds[-1],m)
    def ell(self,p,r,n,m,b,rings=7):
        # Closed parametric spheroid, taper both poles into actual points.
        x,y,z=p;rx,ry,rz=r
        prev=None
        bottom=self.vert((x,y,z-rz),b,(.5,0))
        for k in range(1,rings):
            t=math.pi*k/rings;R=math.sin(t);Z=z-rz*math.cos(t)
            row=[self.vert((x+rx*R*math.cos(TAU*j/n),y+ry*R*math.sin(TAU*j/n),Z),b,(j/n,k/rings)) for j in range(n)]
            if prev is None:
                for j in range(n):self.face((bottom,row[(j+1)%n],row[j]),m)
            else:self.connect(prev,row,m)
            prev=row
        top=self.vert((x,y,z+rz),b,(.5,1))
        for j in range(n):self.face((prev[j],prev[(j+1)%n],top),m)
    def chain(self,rows,n,m=0,angles=None,first=None):
        # continuous arbitrary cross section along stable local frame; rows: center, rx, ry, skin weights, material
        prev=first
        for k,(p,rx,ry,w,mat) in enumerate(rows):
            p=vec(p);a=vec(rows[max(k-1,0)][0]);c=vec(rows[min(k+1,len(rows)-1)][0])
            axis=(c-a).normalized();ref=vec((0,1,0))
            if abs(axis.dot(ref))>.96:ref=vec((1,0,0))
            u=ref.cross(axis).normalized();v=axis.cross(u).normalized()
            phase=angles or [TAU*j/n for j in range(n)]
            row=[self.vert(p+u*(rx*math.cos(t))+v*(ry*math.sin(t)),w,(j/n,k/max(1,len(rows)-1))) for j,t in enumerate(phase)]
            if prev is None:self.cap(row,mat,True)
            else:self.connect(prev,row,mat)
            prev=row
        self.cap(prev,rows[-1][-1])
        return prev
    def face_data(self,z,x,radii,headw,headh,skin_depth,detail=1):
        # based on real anatomical landmarks; sculpt nasal bridge, eye sockets, cheeks and chin in one face surface.
        rx,ry,y0=smooth_profile(radii,z);rx*=headw;ry*=skin_depth
        X=x/headw;Y=y0*headw-ry*math.sqrt(max(0,1-(x/max(rx,.001))**2))
        style=getattr(self,'face_variant',0)
        ns=(.92,1.17,.81,1.02)[style] if detail>.8 else .82
        jaw=(1.08,1.03,.91,.97)[style]
        sculpt=0.
        sculpt += .23*ns*gauss(X,0,.17+.012*(style%2))*gauss(z,.47,.11)    # bridge
        sculpt += .28*ns*gauss(X,0,.17+.025*(style%2))*gauss(z,.37,.05)
        sculpt += .065*ns*gauss(abs(X),.16,.09)*gauss(z,.35,.04)
        sculpt -= .043*gauss(abs(X),.107,.042)*gauss(z,.326,.022)    # tip, soft nostrils
        sculpt += .06*gauss(X,0,.33)*gauss(z,.29,.06)
        sculpt += (.09+.027*(style>=2))*gauss(abs(X),.49,.26)*gauss(z,.43+.018*(style>=2),.11) # cheek
        sculpt -= .19*gauss(abs(X),.42,.25)*gauss(z,.54,.065) # orbital recess
        sculpt += (.10 if style<2 else .065)*gauss(abs(X),.42,.27)*gauss(z,.63,.045)
        sculpt += .07*gauss(X,0,.34)*gauss(z,.195,.036)
        sculpt += .028*gauss(X,0,.30)*gauss(z,.235,.020)
        sculpt += .08*jaw*gauss(X,0,.45)*gauss(z,.13,.055)
        return Y-headw*sculpt*detail

def bone_weights(a,b,t=.5):return {a:1-t,b:t}
def fuse_garment(b,H):
    selected=[f for f,m in zip(b.f,b.mi) if m==1]
    used=sorted({i for f in selected for i in f});remap={old:i for i,old in enumerate(used)}
    shell=bpy.data.meshes.new('TemporaryClosedCloth');shell.from_pydata([b.v[i] for i in used],[],[tuple(remap[i] for i in f) for f in selected]);shell.update()
    item=bpy.data.objects.new('TemporaryClosedCloth',shell);bpy.context.collection.objects.link(item)
    bpy.ops.object.select_all(action='DESELECT');item.select_set(True);bpy.context.view_layer.objects.active=item
    bpy.ops.object.mode_set(mode='EDIT');bpy.ops.mesh.select_all(action='SELECT');bpy.ops.mesh.normals_make_consistent(inside=False);bpy.ops.object.mode_set(mode='OBJECT')
    # voxel union of closed garment components: eliminates intersections and makes real connected shoulder surfaces.
    rem=item.modifiers.new('Voxel union','REMESH');rem.mode='VOXEL';rem.voxel_size=H*.0044;rem.use_smooth_shade=True
    bpy.ops.object.modifier_apply(modifier=rem.name)
    sm=item.modifiers.new('Soft cloth surface','SMOOTH');sm.factor=.63;sm.iterations=7;bpy.ops.object.modifier_apply(modifier=sm.name)
    item.data.calc_loop_triangles();n=len(item.data.loop_triangles)
    if n>2200:
        dec=item.modifiers.new('Garment surface budget','DECIMATE');dec.ratio=2200/n;dec.use_collapse_triangulate=True;bpy.ops.object.modifier_apply(modifier=dec.name)
    item.data.validate(verbose=False);item.data.update()
    coords=[v.co.copy() for v in item.data.vertices];faces=[tuple(f.vertices) for f in item.data.polygons]
    graph=[set() for _ in coords];edge_counts={}
    for f in faces:
        for a,c in zip(f,f[1:]+f[:1]):
            graph[a].add(c);graph[c].add(a);e=tuple(sorted((a,c)));edge_counts[e]=edge_counts.get(e,0)+1
    left=set(range(len(coords)));components=[]
    while left:
        q=[left.pop()];count=0
        while q:
            j=q.pop();count+=1
            for k in graph[j]:
                if k in left:left.remove(k);q.append(k)
        components.append(count)
    assert len(components)==1,('garment disconnected',components)
    assert all(v==2 for v in edge_counts.values()),'garment union is non-manifold'
    cloth_stats={'components':len(components),'nonmanifold_edges':sum(v!=2 for v in edge_counts.values()),'triangles':len(item.data.loop_triangles)}
    bvh=BVHTree.FromPolygons(coords,faces)
    kd=KDTree(len(used))
    for j,i in enumerate(used):kd.insert(vec(b.v[i]),j)
    kd.balance()
    out=Builder()
    old_used=sorted({i for f,m in zip(b.f,b.mi) if m!=1 for i in f});idx={}
    for i in old_used:idx[i]=out.vert(b.v[i],b.w[i],b.uv[i])
    for f,m in zip(b.f,b.mi):
        if m!=1:out.face([idx[i] for i in f],m)
    add=[]
    for p in coords:
        weights={}
        for _,j,dist in kd.find_n(p,4):
            src=b.w[used[j]];source=src.items() if isinstance(src,dict) else [(src,1)]
            f=1/max(H*.002,dist)**2
            for bone,val in source:weights[bone]=weights.get(bone,0)+val*f
        best=sorted(weights.items(),key=lambda row:-row[1])[:4];total=sum(v for k,v in best);assert total>0
        uv=(math.atan2(p.y,p.x)/TAU+.5,p.z/H*2.0)
        add.append(out.vert(p,{k:v/total for k,v in best},uv))
    for f in faces:out.face([add[i] for i in f],1)
    bpy.data.objects.remove(item,do_unlink=True)
    out.face_variant=getattr(b,'face_variant',0);out.cloth_stats=cloth_stats
    return out,bvh
def model(spec,stage,sex,var,lod,images):
    sid,name,H,width,depth,skins,cloths=spec
    adult=stage=='adult';male=sex=='male';idx=var+2*(not male)
    H*=((1.045 if male else .963) if adult else (.615+.043*var+(.006 if male else -.009)))
    H*=1+.037*(var-.5);width*=H/spec[2]*(1+(.12 if adult and male else -.055 if adult else 0)+.10*(var-.5))
    # Body dimensions reflect individual and adult silhouette only; children remain prepubescent.
    shoulder=width*(1.04 if adult and male else .97 if adult else .98)
    hip=width*(.83 if adult and male else 1.02 if adult else .90)
    waist=width*(.80 if adult and male else .73 if adult else .86)
    headH=H*(.132 if adult else .186);headW=headH*(.35+.048*var+(.064 if sid==7 else .012)+(.019 if adult and male else -.007 if adult else 0))
    face_depth=headW*(.88+.05*var+(.13 if sid==7 else 0))
    crotch=H*(.465 if sid in (6,10) and adult else .445 if adult else .405); neck=H-headH
    shz=neck-.064*H;chest=crotch+(shz-crotch)*.79
    elbow=shz-H*(.172 if adult else .146);wrist=elbow-H*(.145 if adult else .126)
    # Individual dye/hair tones stay close to original species palette.
    skin=tuple(c*(1+(.028 if male else -.018)) for c in skins[var])
    cloth=cloths[var]
    if idx%2==1:cloth=tuple(c*f for c,f in zip(cloth,(1.10,.94,.80)))
    if idx>=2:cloth=tuple(c*f for c,f in zip(cloth,(.85,1.08,1.13)))
    trousers=tuple(c*.63 for c in cloth)
    hair_col=((.050,.028,.015),(.13,.077,.035),(.085,.046,.022),(.18,.118,.058))[idx]
    mats=[material('skin',skin,.51 if sid in (8,9) else .70,'skin',images),
          material('woven_outer',cloth,.88,'fabric',images),
          material('woven_trousers',trousers,.91,'fabric',images),
          material('leather',(.16,.080,.042),.77,'hide',images),
          material('hair',hair_col,.62,'hair',images),
          material('eye',(.045,.034,.023),.42,None,images),
          material('trim',(.36,.27,.13),.85,'fabric',images),
          material('skin_detail',tuple(c*.71 for c in skin),.59,'skin',images),
          material('sclera',(.34,.32,.25),.42,None,images)]
    b=Builder();b.face_variant=idx;P={}
    P['root']=((0,0,0),(0,0,H*.13),None)
    P['pelvis']=((0,0,crotch),(0,0,crotch+H*.07),'root')
    P['spine']=((0,0,crotch+H*.07),(0,0,chest-H*.04),'pelvis')
    P['chest']=((0,0,chest-H*.04),(0,0,neck),'spine')
    P['neck']=((0,0,neck-.024*H),(0,0,neck+.043*H),'chest')
    P['head']=((0,0,neck+.043*H),(0,0,H),'neck')
    armn=24; body_n=32
    # An age-appropriate layered outer garment with attached continuous sleeves. Ring holes bridged to sleeve rings.
    hem=crotch-H*(.055 if idx in (0,2) else .11)
    torso_rows=[
      (hem,hip*1.12,hip*.72*depth),(hem+H*.025,hip*1.09,hip*.70*depth),
      (crotch+H*.045,hip,hip*.69*depth),(crotch+H*.11,waist,waist*.72*depth),
      (chest-H*.085,width*.81,width*.64*depth),(chest-H*.030,width*.94,width*.65*depth),
      (shz-H*.048,shoulder*.96,width*.65*depth),(shz-H*.005,shoulder,width*.58*depth),
      (shz+H*.030,shoulder*.86,width*.50*depth),(neck-H*.029,width*.45,width*.35*depth),
      (neck-H*.021,width*.39,width*.32*depth)]
    rings=[]
    for k,(z,rx,ry) in enumerate(torso_rows):
        row=[]
        for j in range(body_n):
            a=TAU*j/body_n
            pleat=(.025 if k<4 else .009)*math.cos(a*7+idx*.4)+(.015 if k<4 else .006)*math.cos(a*11+k*.46)
            x=rx*math.cos(a)*(1+pleat)
            y=ry*math.sin(a)*(1+pleat)
            if adult and not male and k in (4,5,6) and y<0:
                y-=width*.085*gauss(abs(math.cos(a)),.47,.33)
            if k<3:y+=width*.025*math.sin(a*3+idx)
            w='pelvis' if k<2 else bone_weights('pelvis','spine',.7) if k==2 else 'spine' if k<5 else bone_weights('spine','chest',.65) if k==5 else 'chest'
            row.append(b.vert((x,y,z),w,(j/body_n,k/(len(torso_rows)-1))))
        rings.append(row)
    b.cap(rings[0],1,True);b.cap(rings[-1],1)
    # create openings on opposite sides from underarm to shoulder top, 8 edges horizontal × 2 vertical.
    span=5;lo=6;hi=8
    def in_hole(j):
        return any(((j-center)%body_n)<span or ((center-j)%body_n)<=span for center in (0,body_n//2))
    for k in range(len(rings)-1):
        a,c=rings[k],rings[k+1]
        for j in range(body_n):
            if False:continue
            b.face((a[j],a[(j+1)%body_n],c[(j+1)%body_n],c[j]),1)
    # Continuous neck and sculpted original face: broad jaw Stonekin, narrow long Sylvan and Dune, coastal variation.
    radii=[(-.20,.63,.61,.08),(-.08,.60,.62,.09),(.00,.46,.58,-.05),(.09,.64,.68,-.045),(.19,.78 if sid!=7 else .91,.75,-.04),(.31,.89,.84,0),(.44,1.0,.93,.015),(.56,.96,.90,.02),(.68,.91,.92,.045),(.79,.89,.93,.08),(.90,.68,.77,.10),(.97,.38,.43,.10),(1.0,.05,.09,.08)]
    face_rows=[-.20,-.13,-.07,0,.045,.09,.135,.19,.24,.29,.34,.38,.43,.48,.52,.56,.60,.64,.69,.74,.80,.85,.90,.95,1.0]
    fn=32
    prev=None
    for k,t in enumerate(face_rows):
        rx,ry,y0=smooth_profile(radii,t);row=[]
        for j in range(fn):
            a=TAU*j/fn;x=headW*rx*math.cos(a)
            if math.sin(a)<0:
                y=b.face_data(t,x,radii,headW,headH,face_depth,.72 if not adult else .92)
            else:y=y0*headW+face_depth*ry*math.sin(a)
            w='neck' if t<-.07 else bone_weights('neck','head',.5) if t<=.05 else 'head'
            row.append(b.vert((x,y,neck+t*headH),w,(j/fn,(t+.2)/1.2)))
        if prev is None:b.cap(row,0,True)
        else:b.connect(prev,row,0)
        prev=row
    b.cap(prev,0)
    # Sculpted eyelids and almond eyes with recessed sclera and iris; smaller protected eyelid opening for Dunewalkers.
    eye_t=.545+.007*(idx-1.5); eye_x=headW*(.42+.025*var)
    for sx in (-1,1):
        cx=sx*eye_x; rx=headW*.185; rz=headH*(.017 if sid==10 else .029)
        N=16
        perimeter=[];mid=[]
        for j in range(N):
            a=TAU*j/N;x=cx+rx*math.cos(a);t=eye_t+(rz/headH)*math.sin(a)
            y=b.face_data(t,x,radii,headW,headH,face_depth,.72 if not adult else .92)-headW*.012
            perimeter.append(b.vert((x,y,neck+t*headH),'head',(j/N,.5)))
            xx=cx+rx*.81*math.cos(a);tt=eye_t+(rz/headH)*.75*math.sin(a)
            yy=b.face_data(tt,xx,radii,headW,headH,face_depth,.72 if not adult else .92)-headW*.025
            mid.append(b.vert((xx,yy,neck+tt*headH),'head',(j/N,.4)))
        b.connect(perimeter,mid,7);b.cap(mid,8)
        # iris and pupil on front, minimal white margin
        y=b.face_data(eye_t,cx,radii,headW,headH,face_depth,.72 if not adult else .92)-headW*.034
        b.ell((cx,y,neck+eye_t*headH),(headW*.067,headW*.013,rz*.74),12,5,'head',6)
        # curved brow follows face rather than floating wedge
        brow=[]
        for k in range(7):
            f=k/6;xx=cx+(f-.5)*headW*.40
            tt=eye_t+.076+.017*math.sin(f*math.pi)+.009*sx*(f-.5)
            yy=b.face_data(tt,xx,radii,headW,headH,face_depth,.72 if not adult else .92)-headW*.009
            brow.append(((xx,yy,neck+tt*headH),headW*.015*(.5+math.sin(f*math.pi)),headW*.012,'head',7))
        b.chain(brow,5,7)
    # Lips integrated into face shape, subtle narrow line with curved endpoints.
    lip=[]
    for k in range(9):
        x=headW*.34*(k/4-1);t=.221+.009*abs(k/4-1)
        y=b.face_data(t,x,radii,headW,headH,face_depth,.72 if not adult else .92)-headW*.015
        lip.append(((x,y,neck+t*headH),headW*.010,headW*.010,'head',7))
    b.chain(lip,5,7)
    # Distinct ear morphology and surface coloring; nature of species unchanged.
    for s in (-1,1):
        if sid==9:
            # Rounded finlike ear membrane, curled leading edge, shaped not flat wedge.
            x=s*headW*.83
            points=[(x,headW*.04,neck+headH*.33),(s*headW*1.18,headW*.13,neck+headH*.35),(s*headW*1.57,headW*.30,neck+headH*.56),(s*headW*1.47,headW*.25,neck+headH*.71),(s*headW*1.12,headW*.07,neck+headH*.70),(x,0,neck+headH*.59)]
            center=vec((s*headW*1.11,-headW*.035,neck+headH*.53)); ci=b.vert(center,'head')
            vi=[b.vert(p,'head') for p in points]
            for j in range(len(vi)):b.face((ci,vi[j],vi[(j+1)%len(vi)]),0)
            rear=b.vert(center+vec((0,headW*.045,0)),'head')
            for j in range(len(vi)):b.face((rear,vi[(j+1)%len(vi)],vi[j]),0)
            for end in points[1:5]:
                a=vec((x,-headW*.01,neck+headH*.46)); c=vec(end)
                b.chain([(a,headW*.015,headW*.014,'head',7),(lerp(a,c,.57)+vec((0,-headW*.02,0)),headW*.011,headW*.008,'head',7),(c,headW*.003,headW*.003,'head',7)],5,7)
        else:
            # Helix and antihelix; compact ears on Stonekin, longer original Sylvan silhouette.
            cx=s*headW*.89;ez=neck+headH*.48;eh=headH*(.113 if sid==6 else .093)
            b.ell((cx,headW*.07,ez),(headW*.19,headW*.125,eh),12,0,'head',7)
            b.ell((cx+s*headW*.035,-headW*.018,ez),(headW*.10,headW*.044,eh*.58),10,7,'head',6)
    # Different hairstyles by individual (four options for 006/007/010), independent of identity role.
    if sid in (6,7,10):
        hn=32;last=None
        style=idx
        for k in range(11):
            t=k/10;row=[]
            for j in range(hn):
                a=j*TAU/hn;front=max(0,-math.sin(a));back=max(0,math.sin(a))
                # forehead hairline: part, side drape, crown and long tied hair.
                low=.60+.13*front-.16*back
                if style==1:low-=.10*back+.08*max(0,math.cos(a))
                if style==2:low-=.15*back+.08*abs(math.cos(a))*(1-front)
                if style==3:low-=.23*back+.11*max(0,-math.cos(a))
                low+=.024*math.sin(a*3+style)*(front+.22)
                z=mix(low,1.014,t);rx,ry,y0=smooth_profile(radii,min(z,.982))
                wave=.022*math.cos(a*11+t*7+style)+.019*math.cos(a*5+t*4)+.016*math.cos(a*3+t*2+style)
                sx=(rx+.075+wave)*headW*math.cos(a)
                sy=(ry+.075+wave)*face_depth*math.sin(a)+y0*headW
                if t>.94: sx*=max(.05,(1-t)*8);sy*=max(.07,(1-t)*7)
                row.append(b.vert((sx,sy,neck+headH*z),'head',(j/hn,t)))
            if last is not None:b.connect(last,row,4)
            last=row
        b.cap(last,4)
        if style in (2,3):
            # Tied ponytail / braids modeled with curved continuous hair shafts.
            if style==2:
                b.ell((headW*.19,headW*.88,neck+headH*.65),(headW*.45,headW*.39,headH*.14),16,4,'head',8)
            else:
                for s in (-1,1):
                    pts=[(s*headW*.62,headW*.36,neck+headH*.53),(s*headW*.73,headW*.33,neck+headH*.29),(s*headW*.66,headW*.27,neck+.015*H),(s*headW*.74,headW*.21,neck-.032*H)]
                    b.chain([(p,headW*r,headW*r*.84,'head',4) for p,r in zip(pts,(.20,.18,.13,.07))],10,4)
    for s in (-1,1):
        su='.L' if s>0 else '.R'
        # Shoulder socket shares the garment vertices; no detached cap.
        sh=vec((s*shoulder*.86,0,shz));el=vec((s*(shoulder+width*.28),-.012*H,elbow));wr=vec((s*(shoulder+width*.35),-.020*H,wrist))
        hand_tip=wr+vec((s*.008*H,-.003*H,-.073*H))
        ua='upper_arm'+su;la='lower_arm'+su;ha='hand'+su
        P[ua]=(sh,el,'chest');P[la]=(el,wr,ua);P[ha]=(wr,hand_tip,la)
        ar=width*(.36 if sid==7 else .30)*(1.09 if adult and male else .95 if adult else 1)
        palm=lerp(wr,hand_tip,.49);knuckles=lerp(wr,hand_tip,.75)
        cuffstart=lerp(el,wr,.87)
        cuffend=lerp(el,wr,.98)
        sleeve_rows=[
           (vec((s*shoulder*.50,0,shz-.008*H)),ar*.85,ar*.83,bone_weights('chest',ua,.20),1),
           (sh+vec((0,0,-H*.008)),ar*1.10,ar*.99,bone_weights('chest',ua,.57),1),
           (lerp(sh,el,.18),ar*1.11,ar*.99,bone_weights('chest',ua,.83),1),
           (lerp(sh,el,.36),ar*1.04,ar*.90,ua,1),
           (lerp(sh,el,.64),ar*.93,ar*.83,ua,1),
           (lerp(sh,el,.88),ar*.84,ar*.77,bone_weights(ua,la,.2),1),
           (el,ar*.85,ar*.72,bone_weights(ua,la,.5),1),
           (lerp(el,wr,.14),ar*.91,ar*.79,bone_weights(ua,la,.86),1),
           (lerp(el,wr,.40),ar*.87,ar*.75,la,1),
           (lerp(el,wr,.68),ar*.70,ar*.63,la,1),
           (cuffstart,ar*.61,ar*.60,la,1),
           (cuffend,ar*.60,ar*.57,bone_weights(la,ha,.16),1)]
        b.chain(sleeve_rows,armn)
        b.chain([(cuffstart,ar*.64,ar*.62,la,6),(cuffend,ar*.66,ar*.62,bone_weights(la,ha,.16),6),
                 (wr,ar*.50,ar*.43,bone_weights(la,ha,.42),6),
                 (palm,ar*.65,ar*.40,ha,0),(knuckles,ar*.59,ar*.35,ha,0),(hand_tip,ar*.37,ar*.29,ha,0)],armn)
        # Original hand fingers with actual narrow digit geometry rooted within the palm.
        for f in range(4):
            x=knuckles.x+(f-1.5)*ar*.26;start=(x,knuckles.y-.002,knuckles.z)
            length=H*(.026+.006*(1-abs(f-1.5)/1.5))*(1.11 if sid==6 else 1)
            end=(x,knuckles.y-.007,knuckles.z-length)
            pts=[start,lerp(start,end,.40),lerp(start,end,.74)+vec((0,-.003,0)),end]
            b.chain([(p,ar*r,ar*r*.81,ha,0) for p,r in zip(pts,(.16,.145,.125,.061))],8)
            if sid==8 and f<3:
                xx=x+ar*.26;zend=knuckles.z-length*.69
                b.patch([(x,knuckles.y-.002,knuckles.z-.004),(xx,knuckles.y-.002,knuckles.z-.004),(xx,knuckles.y-.005,zend),(x,knuckles.y-.005,zend)],0,ha)
        thumbstart=(palm.x-s*ar*.45,palm.y-.006,palm.z+.012*H)
        thumbend=(palm.x-s*ar*.62,palm.y-.012,palm.z-.018*H)
        b.chain([(thumbstart,ar*.23,ar*.20,ha,0),(lerp(thumbstart,thumbend,.5),ar*.20,ar*.16,ha,0),(thumbend,ar*.10,ar*.09,ha,0)],9)
        # Continuous lower body under the tunic. Hip connection overlapped by tailored hem, no visible joint.
        thigh=vec((s*hip*.45,0,crotch));knee=vec((s*hip*.55,-.010*H,crotch*.50));ankle=vec((s*hip*.64,0,H*.065));toe=vec((ankle.x,-H*.073,H*.032))
        ul='upper_leg'+su;ll='lower_leg'+su;ft='foot'+su
        P[ul]=(thigh,knee,'pelvis');P[ll]=(knee,ankle,ul);P[ft]=(ankle,toe,ll)
        tr=hip*.49*(1.05 if sid==7 else 1)
        legrows=[
         (thigh+vec((0,0,H*.04)),tr*1.03,tr*.94,bone_weights('pelvis',ul,.4),2),
         (lerp(thigh,knee,.11),tr*1.03,tr*.92,ul,2),
         (lerp(thigh,knee,.35),tr*.98,tr*.86,ul,2),
         (lerp(thigh,knee,.65),tr*.83,tr*.74,ul,2),
         (lerp(thigh,knee,.87),tr*.71,tr*.66,bone_weights(ul,ll,.22),2),
         (knee,tr*.73,tr*.62,bone_weights(ul,ll,.5),2),
         (lerp(knee,ankle,.15),tr*.76,tr*.68,bone_weights(ul,ll,.78),2),
         (lerp(knee,ankle,.38),tr*.83,tr*.75,ll,2),
         (lerp(knee,ankle,.62),tr*.71,tr*.65,ll,2),
         (lerp(knee,ankle,.85),tr*.49,tr*.43,ll,2),
         (ankle,tr*.47,tr*.40,bone_weights(ll,ft,.27),2)]
        b.chain(legrows,20)
        # Leather ankle boot, shaped heel/arch/toe profile and visible thin sole.
        bx=ankle.x
        b.ring([(bx,-H*.034,H*.004,tr*.65,H*.055),(bx,-H*.035,H*.014,tr*.68,H*.057),(bx,-H*.036,H*.030,tr*.64,H*.054),(bx,-H*.020,H*.052,tr*.56,H*.037),(bx,0,H*.080,tr*.54,tr*.45),(bx,0,H*.105,tr*.53,tr*.44)],24,3,ft)
        b.ring([(bx,-H*.034,H*.003,tr*.67,H*.057),(bx,-H*.034,H*.012,tr*.69,H*.058)],24,7,ft)
        b.ring([(bx,0,H*.092,tr*.54,tr*.45),(bx,0,H*.106,tr*.55,tr*.46)],20,6,bone_weights(ll,ft,.55))
    # Fuse closed sleeves and torso through real voxel remeshing and surface smoothing;
    # interpolate skin weights from the original garment (bounded nearest vertices).
    b, garment_bvh = fuse_garment(b,H)
    def at_front(x,z,offset=.0018):
        hit,norm,_,_=garment_bvh.ray_cast(vec((x,-H,z)),vec((0,1,0)),H*2)
        return (x,hit.y-offset-(.0013 if sid==7 else 0),z) if hit is not None else None
    def front_patch(points,m,w):
        verts=[at_front(x,z) for x,z in points]
        if all(p is not None for p in verts):b.patch(verts,m,w)
    def band(z,width_z,material_id,w,n=48):
        if sid==7:n=80
        loops=[]
        for zz in (z-width_z/2,z+width_z/2):
            row=[]
            for j in range(n):
                a=TAU*j/n;direction=vec((math.cos(a),math.sin(a),0));orig=vec((0,0,zz))
                hit,norm,_,_=garment_bvh.ray_cast(orig,direction,H*.45)
                if hit is None:return
                row.append(b.vert(hit+direction*(H*.0035 if sid==7 else .002),w,(j/n,(zz-z)/width_z+.5)))
            loops.append(row)
        b.connect(loops[0],loops[1],material_id)
    bz=crotch+H*.052;band(bz,H*.020,3,'pelvis');band(hem+H*.026,H*.007,6,'pelvis')
    buck=at_front(0,bz,.006)
    if buck:b.ell(buck,(H*.022,H*.007,H*.012),16,6,'pelvis',6)
    for k in range(3):
        z=chest-H*(.10+k*.052)
        if sid==6:
            x=(k-1)*width*.20
            front_patch([(x,z-H*.011),(x-width*.086,z),(x,z+H*.017),(x+width*.091,z)],6,'spine')
        elif sid==7:
            front_patch([(-width*.28,z),(-width*.18,z+H*.006),(width*.17,z+H*.006),(width*.26,z)],6,'spine')
        elif sid==8:
            front_patch([(-width*.32,z),(width*.24,z+H*.008),(width*.29,z+H*.003),(-width*.28,z-H*.005)],6,'spine')
        elif sid==9:
            front_patch([(-width*.29,z+H*.005),(0,z),(width*.29,z+H*.005),(0,z-H*.004)],6,'spine')
        elif sid==10:
            front_patch([(-width*.36,z),(width*.36,z),(width*.31,z+H*.008),(-width*.31,z+H*.008)],6,'spine')
    if idx in (1,3):
        # Surface-following sash constructed as shared vertices so no detached panels.
        prev=None
        for j in range(15):
            t=j/14;z=mix(shz-H*.029,crotch+H*.075,t);x=mix(-width*.62,width*.52,t)
            pts=[at_front(x-width*.08,z,.003),at_front(x+width*.08,z,.003)]
            if any(p is None for p in pts):prev=None;continue
            row=[b.vert(p,'chest' if t<.23 else 'spine',(q,t)) for q,p in enumerate(pts)]
            if prev is not None:b.face((prev[0],prev[1],row[1],row[0]),6)
            prev=row
    # Understated stone/mineral or wetland skin pattern, no invented scales or gills.
    if sid in (7,8,9):
        for s in (-1,1):
            for i in range(5):
                t=.34+i*.052;x=s*headW*(.70+.06*math.sin(i*1.7+idx))
                if abs(x)>headW*smooth_profile(radii,t)[0]*.96:continue
                y=b.face_data(t,x,radii,headW,headH,face_depth,.72 if not adult else .92)-.0008
                w=headW*(.026+.008*(i%2));h=headH*(.009 if sid!=7 else .016)
                b.patch([(x-w,y,neck+t*headH),(x,y-.001,neck+t*headH+h),(x+w,y,neck+t*headH),(x+w*.2,y,neck+t*headH-h)],7,'head')

    ID=f'CIT-SPC-{sid:06d}-{stage}-{sex}-{var+1:02d}'
    name_id=ID if lod==0 else ID+'_R1'
    mesh=bpy.data.meshes.new(name_id+'_mesh'); mesh.from_pydata(b.v,[],b.f);mesh.update()
    obj=bpy.data.objects.new(name_id+'_Body',mesh);bpy.context.collection.objects.link(obj)
    for m in mats:mesh.materials.append(m)
    for p,i in zip(mesh.polygons,b.mi):p.material_index=i;p.use_smooth=True
    uv=mesh.uv_layers.new(name='SurfaceUV')
    for poly in mesh.polygons:
        vs=[b.uv[mesh.loops[i].vertex_index] for i in poly.loop_indices];wrap=max(x[0] for x in vs)-min(x[0] for x in vs)>.55 and all(0<=x[0]<=1 for x in vs)
        for li,(u,v) in zip(poly.loop_indices,vs):uv.data[li].uv=(1.0+u if wrap and u<.30 else u,v)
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
    # Normalize face orientation, keeping mesh topology and vertex weights unchanged.
    bpy.context.view_layer.objects.active=obj;obj.select_set(True);bpy.ops.object.mode_set(mode='EDIT');bpy.ops.mesh.select_all(action='SELECT');bpy.ops.mesh.normals_make_consistent(inside=False);bpy.ops.object.mode_set(mode='OBJECT')
    mesh.calc_loop_triangles();count=len(mesh.loop_triangles)
    # Derived R1 uses the same authored mesh and bone weights; simplify only geometry.
    target=760 if lod==1 else 9300
    if count>target:
        dec=obj.modifiers.new('Geometric simplification','DECIMATE');dec.ratio=target/count*.97;dec.use_collapse_triangulate=True
        bpy.ops.object.modifier_move_up(modifier=dec.name);bpy.ops.object.modifier_apply(modifier=dec.name)
    obj.select_set(False);mesh=obj.data
    mesh.validate(verbose=False,clean_customdata=False);mesh.update()
    for vertex in mesh.vertices:
        weighted=[(g.group,g.weight) for g in vertex.groups if g.weight>.000001]
        if not weighted:
            obj.vertex_groups['root'].add([vertex.index],1,'REPLACE')
            continue
        weighted.sort(key=lambda row:-row[1])
        for g,w in weighted[4:]:obj.vertex_groups[g].remove([vertex.index])
        weighted=weighted[:4];total=sum(w for g,w in weighted)
        for g,w in weighted:obj.vertex_groups[g].add([vertex.index],w/total,'REPLACE')
    if lod==1:
        for poly in mesh.polygons:
            poly.material_index={5:0,6:1,7:0,8:0}.get(poly.material_index,poly.material_index)
    # Measured original surface pigmentation and cloth shading, applied as a neutral multiplier.
    colors=mesh.color_attributes.new(name='SurfaceVariation',type='FLOAT_COLOR',domain='POINT')
    mesh.color_attributes.active_color=colors
    material_per_vertex={i:[] for i in range(len(mesh.vertices))}
    for poly in mesh.polygons:
        for i in poly.vertices:material_per_vertex[i].append(poly.material_index)
    for v in mesh.vertices:
        x,y,z=v.co;kind=max(set(material_per_vertex[v.index]),key=material_per_vertex[v.index].count) if material_per_vertex[v.index] else 0
        X=x/H;Y=y/H;Z=z/H
        raw=(math.sin(X*83+Y*29+idx)*math.sin(Z*107+Y*19)+.37*math.sin(X*171-Z*113))
        if kind in (0,7):
            strength=.095 if sid==7 else .064 if sid in (8,9) else .041
            val=.94+raw*strength
            rgb=(val*(1.008 if sid==10 else 1),val,val*(.975 if sid in (7,10) else 1))
        elif kind in (1,2,6):
            val=.94+.035*raw-.055*max(0,-math.cos(Z*31+X*19))
            rgb=(val,val,val)
        elif kind==4:
            val=.93+.05*raw;rgb=(val,val,val)
        else:rgb=(.98,.98,.98)
        colors.data[v.index].color=tuple(max(.65,min(1.12,c)) for c in rgb)+(1,)

    # Improved true gait: continuous leg rotation, bent swing knee, heel rollover, subtle counter movement.
    for clip,frames in [('Idle',range(1,62,10)),('Walk',range(1,32,3))]:
        for frame in frames:
            t=(frame-1)/(60 if clip=='Idle' else 30); phase=t*TAU
            for bn in ['upper_leg.L','upper_leg.R','lower_leg.L','lower_leg.R','foot.L','foot.R','upper_arm.L','upper_arm.R','lower_arm.L','lower_arm.R','chest','spine','head']:
                pb=rig.pose.bones[bn];pb.rotation_mode='XYZ';offset=math.pi if bn.endswith('.R') else 0
                wave=math.sin(phase+offset);swing=max(0,math.sin(phase+offset-.60))
                ang=0;twist=0
                if clip=='Walk':
                    if bn.startswith('upper_leg'):ang=.36*wave
                    elif bn.startswith('lower_leg'):ang=-.40*swing
                    elif bn.startswith('foot'):ang=.13*wave+.12*swing
                    elif bn.startswith('upper_arm'):ang=-.24*wave
                    elif bn.startswith('lower_arm'):ang=.07+.09*max(0,-wave)
                    elif bn=='chest':twist=.035*math.cos(phase)
                    elif bn=='spine':ang=.022*math.cos(phase*2)
                    elif bn=='head':twist=-.016*math.cos(phase)
                elif bn in ('chest','spine'):ang=.009*math.sin(phase)
                pb.rotation_euler=(ang,0,twist);pb.keyframe_insert('rotation_euler',frame=frame,group=bn)
        action=rig.animation_data.action;action.name=name_id+'_'+clip
        track=rig.animation_data.nla_tracks.new();track.name=name_id+'_'+clip;track.strips.new(action.name,1,action);rig.animation_data.action=None
    for pb in rig.pose.bones:pb.rotation_euler=(0,0,0)
    mesh.calc_loop_triangles()
    geom=hashlib.sha256(str([tuple(v.co) for v in mesh.vertices]).encode()).hexdigest()
    return rig,obj,{'id':ID,'node':name_id,'species':f'SPC-{sid:06d}','stage':stage,'sex':sex,'appearance_variant':var+1,'height_m':round(max(v.co.z for v in mesh.vertices),4),'triangles':len(mesh.loop_triangles),'vertices':len(mesh.vertices),'bones':len(P),'clips':['Idle','Walk'],'geometry_sha256':geom,'garment_union':b.cloth_stats,'art_revision':3}
def clear():
    bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
    for db in (bpy.data.meshes,bpy.data.armatures,bpy.data.materials,bpy.data.actions,bpy.data.images):
        for x in list(db):
            if x.users==0:db.remove(x)
def apply_vertex_materials():
    # Saved editable Blender source renders the same factor × texture × vertex tint as the runtime GLB.
    for m in bpy.data.materials:
        if not m.use_nodes:continue
        nodes=m.node_tree.nodes;links=m.node_tree.links;shader=nodes.get('Principled BSDF')
        if not shader:continue
        dst=shader.inputs['Base Color'];mixnode=nodes.new('ShaderNodeMixRGB');mixnode.blend_type='MULTIPLY';mixnode.inputs[0].default_value=1
        if dst.links:
            prev=dst.links[0].from_socket;links.remove(dst.links[0]);links.new(prev,mixnode.inputs[1])
        else:mixnode.inputs[1].default_value=dst.default_value
        vc=nodes.new('ShaderNodeVertexColor');vc.layer_name='SurfaceVariation';links.new(vc.outputs['Color'],mixnode.inputs[2]);links.new(mixnode.outputs['Color'],dst)
def render_gallery(r0,sid,detail=False):
    for o in bpy.data.objects:
        if o.type in ('MESH','ARMATURE') and '_R1' in o.name:o.hide_render=True;o.hide_set(True)
    if detail:
        # close face/surface comparison of all four adult individuals
        for i,(rig,obj) in enumerate(r0):
            if i>=4:rig.hide_render=True;obj.hide_render=True
            else:rig.location=((i-1.5)*.62,0,-max(v.co.z for v in obj.data.vertices))
        target=vec((0,-.03,-.25));loc=vec((.15,-6,.13));scale=2.48;res=(1280,640)
    else:
        for i,(rig,obj) in enumerate(r0):rig.location=((i%4-1.5)*1.15,0,0 if i<4 else 2.18);rig.animation_data.nla_tracks[-1].mute=True
        target=vec((0,0,1.88));loc=vec((.10,-9,2.75));scale=5.15;res=(1400,1130)
    bpy.ops.object.camera_add(location=loc);cam=bpy.context.object;cam.rotation_euler=(target-loc).to_track_quat('-Z','Y').to_euler();cam.data.type='ORTHO';cam.data.ortho_scale=scale
    scene=bpy.context.scene;scene.camera=cam;scene.render.engine='BLENDER_WORKBENCH'
    scene.display.shading.light='STUDIO';scene.display.shading.color_type='MATERIAL';scene.display.shading.show_shadows=True;scene.display.shading.show_cavity=True;scene.display.shading.cavity_type='BOTH';scene.display.shading.background_type='WORLD';scene.world.color=(.10,.11,.12);scene.display.shading.studiolight_rotate_z=.4
    if detail:
        scene.render.engine='CYCLES';scene.cycles.device='CPU';scene.cycles.samples=24;scene.cycles.use_denoising=False
        scene.world.use_nodes=True;bg=scene.world.node_tree.nodes.get('Background');bg.inputs['Color'].default_value=(.16,.18,.20,1);bg.inputs['Strength'].default_value=.24
        scene.view_settings.view_transform='AgX';scene.view_settings.exposure=-.25
        for name,loc,energy,size in [('Key',(-3,-4,2.5),300,3),('Fill',(3,-2,1.5),115,3),('Rim',(0,2,2.5),190,3)]:
            bpy.ops.object.light_add(type='AREA',location=loc);light=bpy.context.object;light.name=name;light.data.energy=energy;light.data.shape='DISK';light.data.size=size;light.rotation_euler=(target-light.location).to_track_quat('-Z','Y').to_euler()
    scene.render.resolution_x,scene.render.resolution_y=res;scene.render.resolution_percentage=100;scene.render.filepath=str(root/'qa'/f'SPC-{sid:06d}{"_detail" if detail else ""}.png');scene.frame_set(1);bpy.ops.render.render(write_still=True)
def apply_palette_to_glb(f):
    data=f.read_bytes();n,t=struct.unpack_from('<II',data,12);assert t==0x4E4F534A
    g=json.loads(data[20:20+n]);other=data[20+n:]
    for m in g['materials']:
        p=m.get('pbrMetallicRoughness',{})
        if 'baseColorTexture' in p:
            mat=bpy.data.materials.get(m['name']);assert mat is not None,m['name']
            p['baseColorFactor']=list(mat.diffuse_color)
    j=json.dumps(g,separators=(',',':')).encode();j+=b' '*((-len(j))%4)
    f.write_bytes(struct.pack('<4sII',b'glTF',2,20+len(j)+len(other))+struct.pack('<II',len(j),0x4E4F534A)+j+other)
def main():
    selected=[int(x) for x in sys.argv[sys.argv.index('--')+1:]] if '--' in sys.argv else []
    for spec in SPEC:
        sid,name,*_=spec
        if selected and sid not in selected:continue
        clear();records={};r0=[];images=make_images()
        for lod in (0,1):
            objs=[]
            for stage in ('adult','child'):
                for sex in ('male','female'):
                    for variant in (0,1):
                        rig,obj,rec=model(spec,stage,sex,variant,lod,images);objs.extend([rig,obj]);records.setdefault(rec['id'],{})['R'+str(lod)]=rec
                        if lod==0:r0.append((rig,obj))
            bpy.ops.object.select_all(action='DESELECT')
            for obj in objs:obj.select_set(True)
            f=root/'packs'/f'SPC-{sid:06d}_R{lod}.glb'
            bpy.ops.export_scene.gltf(filepath=str(f),use_selection=True,export_format='GLB',export_animations=True,export_animation_mode='NLA_TRACKS',export_optimize_animation_size=True,export_vertex_color='ACTIVE')
            apply_palette_to_glb(f)
            for item in records.values():item['R'+str(lod)]['pack']=str(f.relative_to(root))
        apply_vertex_materials();bpy.ops.object.select_all(action='DESELECT');bpy.ops.wm.save_as_mainfile(filepath=str(root/'sources'/f'SPC-{sid:06d}.blend'),compress=True)
        (root/'registry'/f'SPC-{sid:06d}.json').write_text(json.dumps({'species':name,'source':f'SPC-{sid:06d}','identity_authority':'OriginAI; visual archetypes only','art_revision':3,'archetypes':records},indent=2))
        render_gallery(r0,sid);render_gallery(r0,sid,True)
if __name__=='__main__':main()
