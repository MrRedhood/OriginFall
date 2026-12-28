"""Original procedural strategy-game humanoid close mesh. No external scans/models/textures."""
import math
from math import pi, sin, cos, exp, sqrt, atan2
from mathutils import Vector

def blend(a,b,t):
    return {k:(1-t)*a.get(k,0)+t*b.get(k,0) for k in set(a)|set(b) if (1-t)*a.get(k,0)+t*b.get(k,0)>.0001}

def close_mesh(p,b,Mesh):
    m=Mesh();h=p['h'];sh=p['sh'];hip=p['hip'];d=p['depth'];ch=p['child'];v=p['var'];eld=p.get('elder',False)
    male=p['sex']=='male';shoulder=b['chest'][1][2];pelvis=b['pelvis'][0][2];neck=b['neck'][1][2]
    # Fully dressed physical build. No exaggerated sex characteristics or child sex emphasis.
    # Adult shapes vary in shoulder/hip/waist ratio; young silhouettes share age-appropriate body proportions.
    waist=hip*(.94 if male or ch else .83);hems=pelvis-(.055+.018*(v%4))*h
    chestwidth=sh*(.86 if male or ch else .80);chestdepth=d*(1.05 if male or ch else 1.14)
    lo=shoulder-.073*h;hi=shoulder+.002*h
    nz=32
    rows=[
      (hems,hip*1.23,d*1.31,{'pelvis':1}),
      (hems+.006*h,hip*1.235,d*1.30,{'pelvis':1}),
      (pelvis-.018*h,hip*1.18,d*1.22,{'pelvis':1}),
      (pelvis+.025*h,hip*1.095,d*1.13,{'pelvis':1}),
      (pelvis+.062*h,waist*1.015,d*.92,{'pelvis':.65,'spine':.35}),
      (pelvis+.091*h,waist,d*.89,{'pelvis':.25,'spine':.75}),
      (pelvis+.128*h,(waist+chestwidth)*.51,d*.97,{'spine':.85,'chest':.15}),
      (lo-.016*h,chestwidth,chestdepth,{'spine':.35,'chest':.65}),
      (lo,sh*.92,chestdepth,{'chest':1}),
      (lo+.25*(hi-lo),sh*.98,d*.99,{'chest':1}),
      (lo+.50*(hi-lo),sh*1.02,d*.92,{'chest':1}),
      (lo+.75*(hi-lo),sh*.99,d*.83,{'chest':1}),
      (hi,sh*.94,d*.70,{'chest':1}),
      (shoulder+.020*h,sh*.69,d*.62,{'chest':1}),
      (shoulder+.034*h,sh*.40,d*.49,{'chest':.8,'neck':.2}),
      (shoulder+.037*h,sh*.36,d*.44,{'chest':.7,'neck':.3})
    ]
    # Correct accidental out-of-order interpolation for small/child torsos.
    for i in range(1,len(rows)):
        if rows[i][0]<=rows[i-1][0]:
            z,rx,ry,w=rows[i];rows[i]=(rows[i-1][0]+.001*h,rx,ry,w)
    V=[];W=[];F=[];M=[]
    def push(pos,w):
        V.append(tuple(pos));W.append(w);return len(V)-1
    def face(ids,mat=0):
        F.append(tuple(ids));M.append(mat)
    def fold(a,j):
        return 1+(.010+.018*(j<4))*sin(5*a+v*.69)+.011*cos(9*a-v*.31)
    for j,(z,rx,ry,w) in enumerate(rows):
        for i in range(nz):
            a=2*pi*i/nz;fr=max(0,-sin(a));ba=max(0,sin(a))
            dz=(.004*h*sin(3*a+v*.8)+.002*h*cos(7*a)) if j<2 else 0
            f=fold(a,j);cx=cos(a);cy=sin(a)
            exponent=.67 if j<3 else .83 if j==3 else 1.0
            x=rx*math.copysign(abs(cx)**exponent,cx)*f;y=ry*math.copysign(abs(cy)**exponent,cy)*f
            # Soft central abdominal and back shapes beneath fabric, not sculpted exposed anatomy.
            y-=fr*d*.035*sin(pi*max(0,min(1,(j-3)/10)))
            y+=ba*d*.018*sin(j*.55)
            ww=dict(w)
            # Lower cloth follows the adjacent thighs in stride. Front/back centre blends both
            # legs gradually so the hem does not stay rigidly attached to the pelvis and clip.
            if j<4:
                thigh_fraction=[.94,.92,.55,.15][j]
                left=.5+.5*max(-1,min(1,cos(a)*2.4))
                ww={'pelvis':1-thigh_fraction,'thigh.L':thigh_fraction*left,'thigh.R':thigh_fraction*(1-left)}
                ww={k:x for k,x in ww.items() if x>1e-6}
            # Shoulder boundary moves naturally with arms.
            if 8<=j<=12:
                for sf,c in [('.L',0),('.R',nz//2)]:
                    delta=min((i-c)%nz,(c-i)%nz)
                    if delta<=3:ww=blend(w,{'upper_arm'+sf:1},.15+.12*(1-delta/3))
            push((x,y,z+dz),ww)
    def in_patch(i,center):
        return (i-center+3)%nz<6
    for j in range(len(rows)-1):
        for i in range(nz):
            if 8<=j<12 and (in_patch(i,0) or in_patch(i,nz//2)):continue
            a=j*nz+i;c=j*nz+(i+1)%nz
            face((a,c,c+nz,a+nz),9 if j in (0,14) or (j<4 and (i+v)%16==4) else 0)
    # Open collar and hem; deep covered underlying anatomy is not modeled. Reverse hem wall to hide backface.
    # Arm branch loops use the exact indices in the torso holes, establishing one continuous manifold textile.
    for sf,sg,center in [('.L',1,0),('.R',-1,nz//2)]:
        lo_row,hi_row=8,12
        boundary=[lo_row*nz+(center+i)%nz for i in range(-3,4)]
        boundary += [j*nz+(center+3)%nz for j in range(lo_row+1,hi_row+1)]
        boundary += [hi_row*nz+(center+i)%nz for i in range(2,-4,-1)]
        boundary += [j*nz+(center-3)%nz for j in range(hi_row-1,lo_row,-1)]
        n=len(boundary)
        u,e,w,hand=map(Vector,(b['upper_arm'+sf][0],b['upper_arm'+sf][1],b['forearm'+sf][1],b['hand'+sf][1]))
        normal=Vector((0,0,0))
        for k,aidx in enumerate(boundary):normal+=Vector(V[aidx]).cross(Vector(V[boundary[(k+1)%n]]))
        dir=(e-u).normalized()
        crossx=Vector((1,0,0));crossx=(crossx-dir*crossx.dot(dir)).normalized();crossy=dir.cross(crossx).normalized()
        cen=sum((Vector(V[j]) for j in boundary),Vector())/n
        q=Vector(V[boundary[0]])-cen
        a0=atan2(q.dot(crossy),q.dot(crossx));sign=1 if normal.dot(dir)>=0 else -1
        ar=.032*h*(sh/(.11*h));ar*=.91 if not male and not ch else 1
        # Ring sections include articulated elbow blend, flex folds and shaped narrow forearm.
        secs=[
          (u.lerp(e,.47),ar*.98,ar*.95,{'upper_arm'+sf:.83,'chest':.17}),
          (u.lerp(e,.74),ar*.90,ar*.90,{'upper_arm'+sf:1}),
          (u.lerp(e,.91),ar*.72,ar*.79,{'upper_arm'+sf:.78,'forearm'+sf:.22}),
          (e,ar*.70,ar*.72,{'upper_arm'+sf:.5,'forearm'+sf:.5}),
          (e.lerp(w,.16),ar*.83,ar*.78,{'upper_arm'+sf:.18,'forearm'+sf:.82}),
          (e.lerp(w,.35),ar*.81,ar*.72,{'forearm'+sf:1}),
          (e.lerp(w,.64),ar*.60,ar*.57,{'forearm'+sf:1}),
          (w-Vector((0,0,-.004*h)),ar*.48,ar*.50,{'forearm'+sf:1}),
          (w,ar*.47,ar*.49,{'forearm'+sf:.9,'hand'+sf:.1})
        ]
        prev=boundary
        for j,(c,rx,ry,weight) in enumerate(secs):
            tangent=(e-u).normalized() if j<3 else (w-e).normalized() if j>4 else (w-u).normalized()
            x=Vector((1,0,0));x=(x-tangent*x.dot(tangent)).normalized();y=tangent.cross(x).normalized()
            ids=[]
            for k in range(n):
                a=a0+sign*2*pi*k/n;ff=1+.035*sin(5*a+j*.81+v)
                ids.append(push(c+x*(rx*cos(a)*ff)+y*(ry*sin(a)*ff),weight))
            for k in range(n):
                k1=(k+1)%n;face((prev[k],prev[k1],ids[k1],ids[k]),9 if j==8 else 0)
            prev=ids
        # Finish wrist with a thin inward collar, not a disconnected shoulder ball.
        face(tuple(reversed(prev)),0)
    # Remove unused vertices within holes and add single connected clothing component.
    used=sorted(set(i for f in F for i in f));remap={i:j for j,i in enumerate(used)}
    m.add([V[i] for i in used],[tuple(remap[i] for i in f) for f in F],0,[W[i] for i in used]);m.m[-len(M):]=M
    # Belt is a fitted continuous wrapped strip with a leather/wood fastening, above the cloth.
    beltz=pelvis+.061*h
    m.rings([((0,0,beltz-.009*h),waist*1.115,d*1.06),((0,0,beltz+.010*h),waist*1.115,d*1.06)],24,2,[{'pelvis':.66,'spine':.34}]*2,cap=False)
    m.ell((.004*h,-d*1.063,beltz),(.011*h,.004*h,.011*h),10,4,7,'pelvis')
    # Small cloth seam at collar.
    m.rings([((0,0,shoulder+.030*h),sh*.43,d*.51),((0,0,shoulder+.039*h),sh*.355,d*.445)],24,9,[{'chest':.8,'neck':.2}]*2,cap=False)
    center_end=len(m.v)
    for sf,sg in [('.L',1),('.R',-1)]:
        u,e,w,hand=map(Vector,(b['upper_arm'+sf][0],b['upper_arm'+sf][1],b['forearm'+sf][1],b['hand'+sf][1]))
        # Natural tapered palm, thumb and a compact four-finger silhouette. Finger pose is not separately rigged.
        hn=(hand-w).normalized();hc=w+(hand-w)*.35
        # Skin wrist extends into cuff and palm: no gap when the wrist swings.
        wrist_pts=[w-hn*.008*h,w+hn*.004*h,w+hn*.018*h]
        m.tube(wrist_pts,[(.012*h,.011*h),(.012*h,.010*h),(.015*h,.011*h)],12,1,[{'forearm'+sf:.65,'hand'+sf:.35},{'forearm'+sf:.25,'hand'+sf:.75},{'hand'+sf:1}])
        m.ell(tuple(hc),(.018*h,.012*h,.029*h),14,6,1,'hand'+sf)
        for j in range(4):
            dx=(j-1.5)*.0072*h;ln=[.019,.023,.021,.017][j]*h
            c=w+(hand-w)*.75+Vector((dx,-.002*h,-ln*.25))
            m.ell(tuple(c),(.0042*h,.006*h,ln*.66),7,3,1,'hand'+sf)
        c=hc+Vector((-sg*.010*h,-.003*h,.006*h));thumb=[c,c+Vector((-sg*.009*h,-.004*h,-.002*h)),c+Vector((-sg*.013*h,-.007*h,-.011*h)),c+Vector((-sg*.014*h,-.007*h,-.018*h))]
        m.tube(thumb,[(.007*h,.006*h),(.007*h,.006*h),(.0058*h,.0055*h),(.0035*h,.0036*h)],10,1,[{'hand'+sf:1}]*4)
        # Fully covered trousers and knee folds. Upper leg roots are concealed inside tunic.
        a,k,ank,toe=map(Vector,(b['thigh'+sf][0],b['thigh'+sf][1],b['shin'+sf][1],b['foot'+sf][1]))
        rr=hip*.435;pts=[a,a.lerp(k,.24),a.lerp(k,.54),a.lerp(k,.80),a.lerp(k,.94),k,k.lerp(ank,.16),k.lerp(ank,.32),k.lerp(ank,.58),k.lerp(ank,.83),ank]
        rrscale=[.84,.93,.88,.74,.65,.62,.72,.77,.61,.44,.38]
        radii=[(rr*s,rr*s*(.91 if j<4 else 1.04)) for j,s in enumerate(rrscale)]
        weights=[{'pelvis':.2,'thigh'+sf:.8}]+[{'thigh'+sf:1}]*3+[{'thigh'+sf:.8,'shin'+sf:.2},{'thigh'+sf:.48,'shin'+sf:.52},{'thigh'+sf:.16,'shin'+sf:.84}]+[{'shin'+sf:1}]*4
        # Fold relief uses subtle ring radius changes at knee/cuff. Smooth vertices blend across the joint.
        m.tube(pts,radii,16,3,weights)
        # Anatomically shaped leather boots: broad forefoot, smaller heel, flat sole; ankle rolls blend with shin.
        n=20;bootv=[];bootf=[];bootw=[]
        for j,(z,rx,cy,ry) in enumerate([(.001,.027,-.028,.067),(.008,.027,-.028,.067),(.024,.027,-.028,.066),(.039,.024,-.016,.051),(.058,.020,.002,.030),(.075,.018,.004,.023)]):
            for i in range(n):
                a0=2*pi*i/n;fore=max(0,-sin(a0));back=max(0,sin(a0));x=ank[0]+rx*h*cos(a0)*(1+.12*fore-.21*back)
                y=(cy+ry*sin(a0))*h
                zz=z*h+(0 if j<2 else .004*h*back)
                bootv.append((x,y,zz));bootw.append({'foot'+sf:1} if j<4 else {'foot'+sf:.72,'shin'+sf:.28})
        bootm=[]
        for j in range(5):
            for i in range(n):
                q=j*n+i;jj=j*n+(i+1)%n;bootf.append((q,jj,jj+n,q+n));bootm.append(9 if j==0 else 2)
        bootf += [tuple(reversed(range(n))),tuple(5*n+i for i in range(n))];bootm += [2,2]
        m.add(bootv,bootf,2,bootw);m.m[-len(bootm):]=bootm
    head_start=len(m.v)
    # Sculpted realistic head. Height/cranial width proportions differ by age/lineage/individual.
    chin=neck+.004*h;top=h;hh=top-chin
    rx=h*(.052 if not ch else .068)*p['skull']*(.98+.015*(v%4));ry=rx*.88
    m.rings([((0,0,shoulder+.023*h),.036*h,.034*h),((0,-.001*h,shoulder+.042*h),.030*h,.030*h),((0,-.002*h,chin+.016*h),.028*h,.030*h)],20,1,[{'chest':.35,'neck':.65},{'neck':1},{'neck':.7,'head':.3}])
    # Continuous cranial mesh: chin, jaw, cheek, brow, temple and skull curves.
    profile=[(0,.16),(.055,.42),(.115,.66),(.20,.80 if male or ch else .74),(.29,.92),(.40,1.0),(.52,1.02),(.63,1.00),(.75,.91),(.85,.73),(.94,.44),(1,.05)]
    def interp(q):
        for i,((qa,ra),(qb,rb)) in enumerate(zip(profile,profile[1:])):
            if q<=qb:
                t=(q-qa)/(qb-qa);span=qb-qa
                qprev,rprev=profile[max(0,i-1)];qnext,rnext=profile[min(len(profile)-1,i+2)]
                da=(rb-rprev)/max(.001,qb-qprev);db=(rnext-ra)/max(.001,qnext-qa)
                result=(2*t*t*t-3*t*t+1)*ra+(t*t*t-2*t*t+t)*span*da+(-2*t*t*t+3*t*t)*rb+(t*t*t-t*t)*span*db
                return max(.048,result)
        return .05
    def face_y(q,x):
        R=max(.05,interp(q))*rx;fx=min(.998,max(-.998,x/R));f=sqrt(max(0,1-fx*fx));xn=x/rx
        # Nose/nostrils/bridge, lips, orbital sockets and cheek relief sculpted into skin surface.
        y=-ry*(.62*interp(q)+.38*sqrt(interp(q)))*f
        def g(cx,cz,sx,sz):return exp(-((xn-cx)/sx)**2-((q-cz)/sz)**2)
        y-=ry*(.43*g(0,.43,.18,.095)+.19*g(0,.54,.105,.19)+.085*(g(-.16,.39,.115,.045)+g(.16,.39,.115,.045)))
        y+=ry*.10*(g(-.44,.575,.22,.079)+g(.44,.575,.22,.079))
        y-=ry*(.065+.05*p['brow'])*(g(-.38,.675,.27,.056)+g(.38,.675,.27,.056))
        y-=ry*.085*(g(-.48,.405,.21,.12)+g(.48,.405,.21,.12))
        y-=ry*.066*g(0,.245,.32,.051);y-=ry*.10*g(0,.11,.43,.073)
        if eld:y+=ry*.035*(g(-.37,.26,.12,.11)+g(.37,.26,.12,.11))
        return y-.003*h
    n=40;qvals=sorted(set([i/24 for i in range(25)]+[.20,.245,.29,.39,.43,.52,.575,.63,.675,.75]))
    vv=[];ff=[];weights=[]
    for j,q in enumerate(qvals):
        R=interp(q)*rx
        for i in range(n):
            a=2*pi*i/n;x=R*cos(a);f=max(0,-sin(a))
            if sin(a)<0:y=face_y(q,x)
            else:y=ry*(.72*interp(q)+.28*sqrt(interp(q)))*sin(a)+.003*h*sin(pi*q)
            zz=chin+hh*q
            vv.append((x,y,zz));weights.append({'head':1})
    for j in range(len(qvals)-1):
        for i in range(n):
            a=j*n+i;c=j*n+(i+1)%n;ff.append((a,c,c+n,a+n))
    ff.extend([tuple(reversed(range(n))),tuple((len(qvals)-1)*n+i for i in range(n))]);m.add(vv,ff,1,weights)
    # Almond-lid eye patches follow actual cranial surface instead of cartoon bulging balls.
    eye_sep=rx*(.44+.018*(v%3));eyeq=.575
    for sg in (-1,1):
        cx=sg*eye_sep;ex=rx*.175;ez=hh*.035
        z0=chin+hh*eyeq
        pts=[(cx,face_y(eyeq,cx)-.0019*h,z0)]
        for i in range(16):
            a=2*pi*i/16;xx=cx+ex*cos(a);zz=z0+ez*sin(a)*(1-.22*abs(cos(a)));qq=(zz-chin)/hh
            pts.append((xx,face_y(qq,xx)-.0011*h,zz))
        m.add(pts,[(0,1+i,1+(i+1)%16) for i in range(16)],5,{'head':1})
        iy=face_y(eyeq,cx)-.0023*h
        m.ell((cx,iy,z0),(ex*.34,.00085*h,ez*.84),12,4,6,'head')
        # Upper eyelid and eyebrow arc, shallow sculpted shape rather than cosmetic outlines.
        arc=[]
        for k in range(7):
            xx=cx+ex*(-1+2*k/6);zz=z0+ez*sin(pi*k/6)+.0006*h;qq=(zz-chin)/hh;arc.append((xx,face_y(qq,xx)-.002*h,zz))
        m.tube(arc,[(.0014*h,.0011*h)]*7,6,1,[{'head':1}]*7)
        browpts=[]
        for k in range(7):
            x=cx+rx*.23*(-1+2*k/6);q=.666+.018*sin(pi*k/6);browpts.append((x,face_y(q,x)-.0008*h,chin+hh*q))
        m.tube(browpts,[(.0013*h,.0011*h)]*7,6,4,[{'head':1}]*7)
        # External ear shell with a small concha inset.
        earx=sg*rx*.935;earz=chin+hh*.48
        m.ell((earx,.006*h,earz),(.012*h,.015*h,.023*h),12,6,1,'head')
        m.ell((earx+sg*.008*h,.003*h,earz+.001*h),(.004*h,.008*h,.014*h),10,4,8,'head')
    # Delicate mouth line and nose nostril shades; skin geometry already supplies realistic volume.
    lipx=rx*.28;lipz=chin+hh*.245
    lips=[]
    for k in range(11):
        x=lipx*(-1+2*k/10);q=.245-.008*sin(2*pi*k/10);lips.append((x,face_y(q,x)-.00035*h,chin+hh*q))
    m.tube(lips,[(.00115*h,.00085*h)]*11,6,8,[{'head':1}]*11)
    for sg in (-1,1):
        nx=sg*rx*.13;q=.385;m.ell((nx,face_y(q,nx)-.0009*h,chin+hh*q),(.0024*h,.00065*h,.0012*h),8,3,8,'head')
    # Hair cap follows skull rather than a hemisphere. Individual hairline, swept geometry and tied-back variants.
    style=p['style'];n=40;levels=9;hairv=[];hairf=[];hairm=[]
    for j in range(levels):
        t=j/(levels-1)
        for i in range(n):
            a=2*pi*i/n;front=max(0,-sin(a));back=max(0,sin(a))
            q0=.51+.19*front-.12*back+.023*sin(3*a+style)+.037*sin(a+style*.9)*front
            if eld and style==0:q0+=.08*front
            q=q0+(1-q0)*t;R=rx*(interp(q)+(.012 if j==0 else .039+.053*sin(pi*t)))
            if j==levels-1:R=.004*h
            wave=.013*sin(15*a+5*t+style)+.009*cos(7*a-4*t+v)
            xx=R*cos(a)*(1+wave)
            radial_y=ry*(.62*interp(q)+.38*sqrt(interp(q))+.08)
            yy=radial_y*sin(a)*(1+wave)-.003*h if sin(a)<0 else radial_y*sin(a)*(1+wave)+.004*h
            if j==0:
                xskin=rx*interp(q)*cos(a)
                yy=(face_y(q,xskin)-.0014*h*front if sin(a)<0 else ry*(.72*interp(q)+.28*sqrt(interp(q)))*sin(a)+.003*h*sin(pi*q)+.0014*h*back)
            if j==levels-1:yy=.004*h*sin(a)
            zz=chin+hh*q+.004*h+.007*h*sin(pi*t)
            hairv.append((xx,yy,zz))
    for j in range(levels-1):
        for i in range(n):
            a=j*n+i;c=j*n+(i+1)%n;hairf.append((a,c,c+n,a+n))
            hairm.append(10 if (i+2*j+style)%9==0 else 4)
    hairf += [tuple((levels-1)*n+i for i in range(n))];hairm.append(4)
    m.add(hairv,hairf,4,{'head':1});m.m[-len(hairm):]=hairm
    # Shape alternatives are true volume. Hair tied back or swept, not simple tint swaps.
    if style in (2,3):
        m.ell((0,ry*.86,chin+hh*.54),(.040*h,.028*h,.046*h),16,8,4,'head')
        if style==3:
            # Small tied braid off back, away from arm joints.
            for j in range(4):
                m.ell((rx*.18,ry*(.98+.04*j),chin+hh*.40-j*.022*h),(.016*h,.016*h,.026*h),10,5,4 if j%2==0 else 10,'head')
    elif style in (1,4):
        m.ell((rx*(.34 if style==1 else -.34),-.014*h,top-.005*h),(.035*h,.039*h,.017*h),14,6,4,'head')
    if eld and male and v==2:
        m.ell((0,-ry*.58,chin+hh*.09),(.028*h,.020*h,.015*h),16,6,4,'head')
    # Slightly varied elder stance remains optional visual morphology only; no age/ability stereotype.
    lean=p.get('lean',0)
    if lean:
        for i in list(range(center_end))+list(range(head_start,len(m.v))):
            x,y,z=m.v[i];m.v[i]=(x,y-lean*h*max(0,(z-.43*h)/(.57*h)),z)
    return m
