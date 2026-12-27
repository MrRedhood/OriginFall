import os,sys,json,math,random
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from legacy_wearable_mesh import *
from render_legacy_wearables import render_pack
# Original historical and work-wear visuals; stand-alone garments without body meshes.
PAL.update({'hidewarm':(.34,.19,.08),'rawedge':(.20,.107,.05),'wooldark':(.15,.14,.12),'woolcream':(.57,.53,.43),'rust':(.38,.13,.045),'canvasgold':(.39,.33,.15),'bluegray':(.075,.14,.20),'denim':(.07,.17,.25),'reflect':(.58,.61,.58),'linenwarm':(.65,.57,.42),'sage':(.23,.32,.20),'medicalblue':(.11,.34,.45),'tealdark':(.04,.22,.25),'goldtrim':(.65,.40,.09),'earth':(.27,.16,.08)})
def ns(d):return [36,20,12,8][d]
def ss(d):return [8,6,4,3][d]
def cp(dst,src,offset=(0,0,0),scale=(1,1,1)):
 b=len(dst.v);dst.v.extend(tuple(p[k]*scale[k]+offset[k] for k in range(3)) for p in src.v);dst.c.extend(src.c);dst.f.extend(tuple(b+i for i in face) for face in src.f)
def lp(m,z,rx,ry,c,n,pleat=0,cx=0,cy=0,warp=0,phase=0):
 return m.ring([(cx+rx*cos(2*pi*j/n)*(1+pleat*sin(2*pi*j/n*6+phase)),cy+ry*sin(2*pi*j/n)*(1+pleat*sin(2*pi*j/n*6+phase)),z+warp*sin(2*pi*j/n*5+phase)) for j in range(n)],c,.045)
def loop_shell(m,rings):
 for a,b in zip(rings,rings[1:]):m.bridge(a,b)
def cap_loop(m,r,c,center,rev=False):m.cap(r,center,c,rev)
def cylinder(m,center,r,h,c,d,inner=0):
 n=ns(d);x,y,z=center;A=lp(m,z,r,r,c,n,cx=x,cy=y);B=lp(m,z+h,r,r,c,n,cx=x,cy=y);m.bridge(A,B);m.cap(A,(x,y,z),c,True)
 if inner:
  C=lp(m,z+h,r-inner,r-inner,'shade',n,cx=x,cy=y);D=lp(m,z+h*.67,r-inner,r-inner,'shade',n,cx=x,cy=y);m.bridge(B,C);m.bridge(C,D);m.cap(D,(x,y,z+h*.67),'shade')
 else:m.cap(B,(x,y,z+h),c)
def neckband(m,z,rx,ry,c,d):
 A=lp(m,z,rx,ry,c,ns(d));B=lp(m,z+.024,rx,ry,c,ns(d));C=lp(m,z+.022,rx*.82,ry*.82,'shade',ns(d));loop_shell(m,[A,B,C])
def torso(p,d):
 # Forefront +Y. Garment has open hem and shallow collar/sleeve interiors; no NPC body.
 m=Mesh();n=ns(d);C=p.get('c','linenwarm');T=p.get('trim',C);L=p.get('length',.68);W=p.get('width',.44);D=p.get('depth',.24);fl=p.get('flare',1);fit=p.get('fit',.85);bow=p.get('belly',0);sleeve=p.get('sleeve',0);pleat=p.get('pleat',.03)
 levels=[(0,W*.50*fl,D*.49,0),(.12*L,W*.50*fl,D*.50,bow*.12),(.45*L,W*.5*fit,D*.48+bow,bow*.25),(.75*L,W*.50,D*.52,bow*.10),(.92*L,W*.49,D*.37,0),(L,W*.20,D*.28,0)]
 if d>=2:levels=[levels[k] for k in (0,2,4,5)]
 rings=[lp(m,z,x,y,T if k in (0,len(levels)-1) and p.get('edge') else C,n,pleat if k<len(levels)-2 else .012,cy=cy,warp=.008 if k==0 else .002) for k,(z,x,y,cy) in enumerate(levels)]
 loop_shell(m,rings)
 # open neck lip, hem interior not extruded body
 inn=lp(m,L-.018,W*.17,D*.23,'shade',n);m.bridge(rings[-1],inn);inn2=lp(m,.03,W*.46*fl,D*.45,'shade',n);m.bridge(inn2,rings[0])
 if sleeve:
  for side in (-1,1):
   pts=[Vector((side*W*.40,0,L*.84)),Vector((side*(W*.59+sleeve*.18),0,L*.78-sleeve*.26)),Vector((side*(W*.64+sleeve*.25),0,L*.74-sleeve*.86))]
   if d>=2:pts=[pts[0],pts[-1]]
   rad=p.get('sleeve_r',.082);rs=[]
   for j,o in enumerate(pts):
    V=(pts[-1]-pts[0]).normalized();X=Vector((0,1,0));Y=X.cross(V).normalized();r=rad*(1-.30*j/(len(pts)-1));rs.append(m.ring([o+r*(cos(2*pi*k/ss(d))*X+sin(2*pi*k/ss(d))*Y) for k in range(ss(d))],T if j==len(pts)-1 and p.get('cuffs') else C))
   loop_shell(m,rs);o=pts[-1];inr=m.ring([o+rad*.49*(cos(2*pi*k/ss(d))*X+sin(2*pi*k/ss(d))*Y) for k in range(ss(d))],'shade');m.bridge(rs[-1],inr)
 if p.get('collar') and d<3:
  # Tailored lapel/neck silhouette remains attached to garment front.
  for side in (-1,1):
   pts=[(side*W*.07,D*.09,L*.98),(side*W*.22,D*.39,L*.91),(side*W*.18,D*.52,L*.72)]
   m.tube(pts,W*.037,T,ss(d),.45)
 if p.get('front') and d<3:
  m.tube([(0,D*.50, L*.09),(0,D*.51+bow*.7,L*.43),(0,D*.52,L*.75),(0,D*.30,L*.97)],.009,T,ss(d),.55)
  if d<2:
   for k in range(p.get('buttons',4)):m.ell((.019,D*.52+bow*.55,L*(.18+k*.62/max(1,p.get('buttons',4)-1))),(.007,.004,.007),p.get('button_color','metal'),6,4)
 if p.get('pockets') and d<2:
  for side in (-1,1):
   z=L*.25;Y=D*.475+bow*.12
   m.box((side*W*.24,Y+.012,z),(W*.25,.025,L*.14),T)
   if p.get('chest_pocket'):m.box((side*W*.24,D*.49,L*.68),(W*.20,.022,L*.11),C)
 if p.get('rib') and d<2:
  for i in range(3 if d==0 else 2):
   z=.012+i*.011;A=lp(m,z,W*.505*fl,D*.506,T,n);B=lp(m,z+.005,W*.505*fl,D*.506,T,n);m.bridge(A,B)
 if p.get('bands') and d<3:
  for z in (L*.18,L*.27):
   A=lp(m,z,W*.50*fl,D*.505,'reflect',n);B=lp(m,z+.030,W*.50*fl,D*.505,'reflect',n);m.bridge(A,B)
 if p.get('hood'):
  # Hollow fabric hood with dark inset interior and open forward aperture; no head model.
  hz=L+.113;hr=p.get('hood_r',.125);rr=[]
  for y,xr,zr,k in [(-.10,.035,.050,C),(-.055,hr*.91,hr*1.03,C),(.007,hr,hr*1.15,C),(.073,hr*.83,hr*.94,T),(.068,hr*.66,hr*.76,'shade')]:
   rr.append(m.ring([(xr*cos(2*pi*j/n),y,hz+zr*sin(2*pi*j/n)) for j in range(n)],k))
  loop_shell(m,rr);m.cap(rr[0],(0,-.115,hz),C,True);inner=m.ring([(hr*.58*cos(2*pi*j/n),-.045,hz+hr*.64*sin(2*pi*j/n)) for j in range(n)],'shade');m.bridge(rr[-1],inner);m.cap(inner,(0,-.06,hz),'shade')
 if p.get('waist_tie') and d<2:
  z=L*.48;ys=D*.53+bow*.65
  m.tube([(-W*.4,ys*.72,z),(0,ys+.02,z),(W*.4,ys*.72,z)],.012,T,ss(d),.65);m.tube([(-.015,ys+.02,z),(-.06,ys+.02,z-.11)],.007,T,ss(d))
 return m
def mainpart(m):return [('MAIN',m,0)]
def garment(p,d):return mainpart(torso(p,d))
def cape(p,d):
 m=Mesh();n=ns(d);kind=p;C={'hide':'hidewarm','fur':'wooldark','grass':'grass'}[kind];T={'hide':'rawedge','fur':'fur','grass':'grasslight'}[kind]
 L={'hide':.52,'fur':1.19,'grass':.68}[kind];W={'hide':.30,'fur':.40,'grass':.38}[kind];D={'hide':.20,'fur':.26,'grass':.25}[kind]
 # Open-front drape arc, narrower at neck, real layered edges and knots.
 arc=[pi*.18+2*pi*.82*j/n for j in range(n+1)]
 # angle from +Y around sides and back; front gap at theta=0.
 rings=[]
 for k,(z,rx,ry) in enumerate([(0,W,D),(L*.25,W*.91,D*.91),(L*.63,W*.74,D*.76),(L*.87,W*.63,D*.60),(L,.095,.075)]):
  if d>=2 and k==1:continue
  pts=[]
  for j,a in enumerate(arc):
   warp=(.028 if kind=='grass' else .075 if kind=='fur' else .038)*sin(a*5+.8) if k==0 else .008*sin(a*3)
   q=1+.045*sin(a*6)
   pts.append((rx*sin(a)*q,ry*cos(a)*q,z+warp))
  rings.append(m.ring(pts,T if k in (0,4) else C,.055))
 for A,B in zip(rings,rings[1:]):
  for j in range(len(A)-1):m.quad(A[j],A[j+1],B[j+1],B[j])
 if kind=='grass':
  # Shingle-like woven grass panels rather than smooth plastic cape.
  rows=5 if d<2 else 3
  for k in range(rows):
   z=L*(.08+k*.14);rx=W*(1-.075*k);ry=D*(1-.075*k)
   strips=[]
   nn=n if d<2 else max(6,n-2)
   for j in range(nn):
    a=arc[0]+(arc[-1]-arc[0])*j/nn;b=a+(arc[-1]-arc[0])/nn*1.02
    A=m.vtx((rx*sin(a),ry*cos(a),z+L*.10),T);B=m.vtx((rx*sin(b),ry*cos(b),z+L*.10),C)
    mid=(a+b)/2;lo=m.vtx(((rx+.012)*sin(mid),(ry+.012)*cos(mid),z-L*.03),T);m.tri(A,B,lo)
 elif kind=='fur' and d<2:
  # continuous irregular fur edge using broader textured cuff-like strip rather than costly individual strands.
  A=rings[0];B=m.ring([(m.v[i][0]*1.028,m.v[i][1]*1.025,m.v[i][2]+.043) for i in A],T,.12)
  for j in range(len(A)-1):m.quad(A[j],A[j+1],B[j+1],B[j])
  # broad plush neck-front edge and irregular short strands along the hem.
  for a in (arc[0],arc[-1]):
   m.tube([(W*.98*sin(a),D*.98*cos(a),.025),(W*.85*sin(a),D*.84*cos(a),L*.34),(W*.65*sin(a),D*.66*cos(a),L*.68),(.10*sin(a),.075*cos(a),L)],.018,'fur',ss(d),.64)
  for j in range(0,len(A)-1,2 if d==1 else 1):
   i0=A[j];i1=A[j+1];v0=m.v[i0];v1=m.v[i1];v=m.vtx(((v0[0]+v1[0])*.5,(v0[1]+v1[1])*.5,min(v0[2],v1[2])-.026),'fur',.90);m.tri(i0,i1,v)
 # Tie at neck, two visible cord tails.
 z=L*.94;m.tube([(-.07,.073,z),(-.06,.105,z-.01),(0,.125,z-.025),(.07,.073,z)],.009,'rawhide',ss(d),.65)
 if d<2:m.tube([(0,.125,z-.025),(.028,.13,z-.11)],.006,'rawhide',ss(d))
 return mainpart(m)
def skirt(p,d):
 kind=p;m=Mesh();n=ns(d);C={'hide':'hidewarm','wrapped':'linenwarm','loincloth':'canvasgold'}[kind];T={'hide':'rawedge','wrapped':'rust','loincloth':'grasslight'}[kind]
 if kind=='loincloth':
  A=lp(m,.46,.15,.10,'rawhide',n);B=lp(m,.487,.15,.10,'rawhide',n);m.bridge(A,B)
  for side in (-1,1):
   rr=[]
   for z,w,y in [(0,.071,.092),(.16,.085,.12),(.33,.096,.13),(.46,.092,.10)]:
    rr.append([m.vtx((-w+2*w*j/(n//2-1),side*(y+.016*sin(j*.81)),z+.013*sin(j*.44)),T if j in (0,n//2-1) else C) for j in range(n//2)])
   for a,b in zip(rr,rr[1:]):
    for j in range(len(a)-1):m.quad(a[j],a[j+1],b[j+1],b[j])
 else:
  L=.47 if kind=='hide' else .66;W=.235 if kind=='hide' else .28;D=.17 if kind=='hide' else .21
  rr=[lp(m,0,W,D,T,n,.07,warp=.044 if kind=='hide' else .016),lp(m,L*.20,W*.95,D*.95,C,n,.08),lp(m,L*.66,W*.72,D*.74,C,n,.055),lp(m,L,.155,.105,T,n)]
  if d>=2:rr=[rr[0],rr[2],rr[3]]
  loop_shell(m,rr);inn=lp(m,L-.015,.139,.094,'shade',n);m.bridge(rr[-1],inn)
  # Overlapping hand-wrapped seam visible on front.
  if d<3:m.tube([(-.11,D*.91,.015),(-.08,D*.93,L*.42),(.06,D*.67,L*.80),(.09,.10,L)],.008,T,ss(d),.5)
  m.tube([(-.14,.07,L),(-.03,.125,L+.005),(.14,.07,L)],.010,'rawhide' if kind=='hide' else T,ss(d),.6)
 return mainpart(m)
def cordbelt(p,d):
 m=Mesh();n=ns(d);r=.013
 for i in range(3 if d<2 else 2):
  pts=[(.155*cos(2*pi*j/n),.108*sin(2*pi*j/n),.018*i+.004*sin(j*1.9+i)) for j in range(n)];pts.append(pts[0]);m.tube(pts,r*.55,'bark' if i%2==0 else 'grasslight',ss(d),.72)
 m.tube([(-.03,.107,.036),(0,.125,.049),(.03,.11,.034),(0,.12,.018),(-.02,.11,-.036)],.008,'grasslight',ss(d))
 return mainpart(m)
def sewing(p,d):
 kind=p;m=Mesh();n=ns(d)
 if kind=='bone':
  # Flat rolled hide wallet, tied at side, with visible sewing implements.
  m.box((0,0,.012),(.24,.14,.024),'hidewarm');m.tube([(-.11,-.07,.02),(0,-.075,.026),(.11,-.07,.02)],.009,'rawedge',ss(d))
  for j in range(3 if d<3 else 2):
   x=-.08+j*.075;m.tube([(x,-.045,.032),(x+.02,.045,.036),(x+.027,.065,.039)],.0035,'cream',ss(d))
  m.tube([(.08,-.035,.034),(.10,.018,.038),(.065,.05,.039)],.004,'rawhide',ss(d))
 else:
  m.box((0,0,.012),(.19,.09,.024),'navy');m.box((0,0,.027),(.17,.073,.005),'cream')
  for j in range(5 if d<2 else 3):
   x=-.072+j*.03;m.tube([(x,-.024,.033),(x,.024,.034)],.002,'metal',ss(d))
  if d<3:m.tube([(-.08,-.054,.015),(-.12,-.068,.016),(-.16,-.045,.016),(-.12,-.01,.017),(-.08,-.054,.015)],.003,'silk',ss(d))
 return mainpart(m)
def scrape_frame(p,d):
 m=Mesh();n=ns(d)
 # Exterior artisan hide stretcher: static timber and decorative lashings only.
 for x in (-.42,.42):
  m.tube([(x,0,0),(x*.97,0,1.17)],.037,'wood',ss(d));m.tube([(x,0,.12),(x,.28,0)],.029,'bark',ss(d))
 for z in (.16,1.10):m.tube([(-.46,0,z),(.46,0,z)],.034,'wood',ss(d))
 pts=[(.34*sin(2*pi*j/n)*(1+.10*sin(j*2.7)),.01+.006*sin(j*1.7),.63+.43*cos(2*pi*j/n)*(1+.065*cos(j*1.8))) for j in range(n)]
 A=m.ring(pts,'hidewarm',.10);m.cap(A,(0,.02,.63),'hidewarm')
 for j in range(0,n,2 if d<2 else 3):
  x,y,z=pts[j];X=.42 if x>0 else -.42;Z=1.1 if z>.65 else .16
  m.tube([(x,y,z),(x*1.2,.01,z),(X,0,Z)],.007,'rawhide',ss(d))
 return mainpart(m)
def awl(p,d):
 m=Mesh()
 # Two blunt stylized primitive piercing hand-tool props, no functional tool specifications.
 for i,(x,L,R) in enumerate([(-.075,.18,.021),(.078,.14,.026)]):
  m.tube([(x,-L*.32,.022),(x,L*.23,.022)],R,'wood',ss(d))
  N=ss(d);rings=[]
  for y,r in [(L*.18,R*.74),(L*.44,R*.52),(L*.67,R*(.23 if i==0 else .46))]:
   rings.append(m.ring([(x+r*cos(2*pi*j/N),y,.022+r*sin(2*pi*j/N)) for j in range(N)],'gray'))
  loop_shell(m,rings);m.cap(rings[-1],(x,L*.68,.022),'gray')
  if d<2:m.tube([(x-R,L*.18,.021),(x,L*.22,.04),(x+R,L*.18,.021)],.006,'rawhide',ss(d))
 return mainpart(m)
def mantle(p,d):
 m=Mesh();n=ns(d)
 # Unfurled outdoor sleeping cover with raised irregular fur lining edge and folded lower end.
 rows=[]
 for j in range(n//2+1):
  t=j/(n//2);y=-.56+1.12*t;w=.35*(.92+.08*sin(t*pi)+.025*sin(t*4*pi));z=.017+.023*sin(t*pi)+.015*sin(t*pi*7)
  R=[m.vtx((-w+2*w*k/(n//2),y,z+.012*sin(k*1.2+j*.4)),'fur' if k in (0,n//2) else 'hidewarm') for k in range(n//2+1)];rows.append(R)
 for A,B in zip(rows,rows[1:]):
  for k in range(len(A)-1):m.quad(A[k],A[k+1],B[k+1],B[k])
 m.tube([(-.35,-.53,.035),(0,-.55,.068),(.35,-.53,.035)],.019,'fur',ss(d),.7)
 return mainpart(m)
def pouch(p,d):
 m=Mesh();n=ns(d);rr=[lp(m,0,.069,.04,'rawedge',n),lp(m,.025,.087,.047,'hidewarm',n,.05),lp(m,.14,.081,.047,'leather',n,.07),lp(m,.178,.043,.033,'rawedge',n,.11),lp(m,.19,.052,.037,'hidewarm',n,.13)]
 loop_shell(m,rr);m.cap(rr[0],(0,0,0),'leather',True);m.cap(rr[-1],(0,0,.19),'shade')
 for x in (-.045,.045):m.tube([(x,-.041,.08),(x,-.072,.13),(x,-.041,.16)],.010,'tan',ss(d),.5)
 m.tube([(-.04,.025,.17),(0,.054,.177),(.04,.025,.17),(.015,.063,.17),(-.015,.063,.124)],.006,'stitch',ss(d))
 return mainpart(m)
def comb(p,d):
 m=Mesh();kind=p;count=[16,12,7,4][d]
 if kind=='hemp':
  m.box((0,0,.025),(.23,.075,.030),'wood');m.tube([(0,-.02,.025),(0,-.13,.025),(0,-.19,.025)],.019,'bark',ss(d))
  for i in range(count):
   x=-.105+.21*i/max(1,count-1);m.tube([(x,.032,.03),(x,.101,.061)],.004,'metal',ss(d))
 else:
  for side in (-1,1):
   x=side*.16;m.box((x,0,.026),(.19,.12,.032),'wood');m.tube([(x,-.048,.026),(x,-.15,.026)],.020,'bark',ss(d))
   for j in range(3 if d<2 else 2):
    y=-.04+j*.037
    for i in range(count//2+2):
     xx=x-.079+.158*i/max(1,count//2+1);m.tube([(xx,y,.044),(xx+.004,y+.005,.073)],.0027,'metal',ss(d))
 return mainpart(m)
def shears(p,d):
 m=Mesh();# decorative sprung sheep-shearing hand shears, no working edge specification.
 m.tube([(-.04,-.06,.022),(-.055,-.14,.022),(0,-.18,.022),(.055,-.14,.022),(.04,-.06,.022)],.010,'metal',ss(d))
 for side in (-1,1):
  A=m.vtx((side*.05,-.075,.025),'metal');B=m.vtx((side*.022,-.055,.025),'metal');C=m.vtx((side*.012,.125,.026),'gray');D=m.vtx((side*.066,.05,.025),'metal');E=m.vtx((side*.04,-.075,.017),'gray');F=m.vtx((side*.022,-.055,.017),'gray');G=m.vtx((side*.012,.125,.018),'gray');H=m.vtx((side*.066,.05,.017),'gray');m.quad(A,B,C,D);m.quad(H,G,F,E);m.quad(A,E,F,B);m.quad(B,F,G,C);m.quad(C,G,H,D);m.quad(D,H,E,A)
 return mainpart(m)
def knitting(p,d):
 m=Mesh();kind=p;n=ns(d)
 # Open craft swatch with visible regular loops (coarse exterior textile prop).
 rr=[]
 for j in range(5 if d<2 else 3):
  y=-.075+.15*j/(4 if d<2 else 2);rr.append([m.vtx((- .06+.12*k/(n//2),y,.007+.004*sin(k*2+j)), 'linen' if kind=='knit' else 'silk') for k in range(n//2+1)])
 for A,B in zip(rr,rr[1:]):
  for k in range(len(A)-1):m.quad(A[k],A[k+1],B[k+1],B[k])
 if kind=='knit':
  for side in (-1,1):
   m.tube([(side*.09,-.10,.018),(side*.052,.05,.025),(side*.01,.14,.034)],.0038,'wood',ss(d));m.ell((side*.09,-.10,.018),(.009,.010,.009),'tan',8 if d<2 else 6,[5,4,3,3][d])
 else:
  m.tube([(-.085,-.09,.02),(-.035,.06,.024),(-.024,.13,.027),(-.01,.145,.027),(.004,.134,.027)],.005,'wood',ss(d))
 if d<2:
  for j in range(5):
   y=-.06+j*.028;m.tube([(-.05,y,.01),(0,y+.007,.02),(.05,y,.01)],.0025,'stitch',4)
 return mainpart(m)
def trousers(p,d):
 kind=p.get('kind','wool');m=Mesh();n=ns(d);C=p.get('c','wooldark');T=p.get('trim',C);L=p.get('length',.90);W=p.get('width',.39);lo=p.get('leg_width',.104);D=p.get('depth',.22);gap=W*.27
 for side in (-1,1):
  levels=[(0,lo*.81, D*.34,side*gap),(L*.08,lo*.90,D*.36,side*gap),(L*.39,lo,D*.40,side*gap),(L*.69,lo*1.12,D*.48,side*gap*.94),(L*.93,W*.26,D*.46,side*gap*.85)]
  if d>=2:levels=[levels[j] for j in (0,2,4)]
  rings=[lp(m,z,rx,ry,T if j==0 and p.get('cuff') else C,n,.04,cx=x,warp=.005) for j,(z,rx,ry,x) in enumerate(levels)];loop_shell(m,rings)
  inn=lp(m,.026,lo*.70,D*.30,'shade',n,cx=side*gap);m.bridge(inn,rings[0])
  if d<2 and kind in ('denim','overalls'):
   m.tube([(side*(gap+lo*.82),0,.018),(side*(gap+lo*.95),0,L*.42),(side*(W*.46),.02,L*.84)],.003,'stitch',ss(d))
   m.box((side*W*.22,D*.43,L*.80),(.095,.015,.12),T)
 # waist silhouette, two legs remain individually suggested but same garment asset.
 A=lp(m,L*.78,W*.49,D*.48,C,n,.04);B=lp(m,L*.96,W*.50,D*.48,T,n,.02);C1=lp(m,L,W*.46,D*.44,T,n);D1=lp(m,L-.014,W*.42,D*.39,'shade',n);loop_shell(m,[A,B,C1,D1])
 if d<2:
  for x in (-W*.27,0,W*.27):m.box((x,D*.48,L*.968),(.012,.014,.038),T)
 return m
def pant(p,d):return mainpart(trousers(p,d))
def dress(p,d):
 C,T,L=p;m=torso({'c':C,'trim':T,'length':L,'width':.40,'depth':.23,'fit':.71,'flare':1.63,'pleat':.067,'sleeve':.18,'sleeve_r':.066,'edge':True,'cuffs':True},d)
 if d<2:
  A=lp(m,L*.45,.151,.115,T,ns(d));B=lp(m,L*.48,.151,.115,T,ns(d));m.bridge(A,B)
 return mainpart(m)
def overalls(p,d):
 m=trousers({'kind':'overalls','c':'denim','trim':'bluegray','length':.89,'width':.43,'leg_width':.11,'cuff':True},d);n=ns(d)
 # Bib panel rises to chest in front and back; suspenders remain open.
 for side in (-1,1):
  m.box((0,side*.113,1.06),(.30,.045,.34),'denim')
  if side>0 and d<2:m.box((0,.143,1.055),(.18,.026,.135),'bluegray')
 for x in (-.115,.115):
  m.tube([(x,.136,1.18),(x,.105,1.31),(x,0,1.37),(x,-.105,1.31),(x,-.136,1.19)],.027,'denim',ss(d),.55)
  if d<2:m.box((x,.164,1.18),(.046,.022,.040),'metal')
 return mainpart(m)
def outfit(p,d):
 # Named distinct complete wearable set; individually addressable garment assembly, no body.
 kind=p;m=Mesh()
 if kind=='child':
  t=torso({'c':'sage','trim':'linenwarm','length':.39,'width':.31,'depth':.17,'sleeve':.18,'sleeve_r':.049,'front':True,'cuffs':True,'pockets':True},d);cp(m,t,(0,0,.53))
  b=trousers({'kind':'wool','c':'bluegray','trim':'linenwarm','length':.55,'width':.30,'leg_width':.078,'depth':.16,'cuff':True},d);cp(m,b)
 elif kind=='summer':
  t=torso({'c':'linenwarm','trim':'tan','length':.48,'width':.42,'depth':.21,'sleeve':.16,'sleeve_r':.065,'flare':1.08},d);cp(m,t,(0,0,.43))
  b=trousers({'c':'sand','trim':'linen','length':.47,'width':.40,'leg_width':.125,'depth':.22,'cuff':True},d);cp(m,b)
 elif kind=='future':
  b=trousers({'kind':'denim','c':'tealdark','trim':'gray','length':.87,'width':.42,'leg_width':.105,'depth':.24,'cuff':True},d);cp(m,b)
  t=torso({'c':'tealdark','trim':'gray','length':.67,'width':.43,'sleeve':.44,'sleeve_r':.072,'front':True,'pockets':True,'cuffs':True,'edge':True},d);cp(m,t,(0,0,.80))
  if d<2:
   # Decorative modular garment panels, no mechanical specifications.
   for x in (-.12,.12):
    m.box((x,.14,1.25),(.105,.026,.115),'aether');m.box((x,.14,.50),(.090,.024,.14),'gray')
 return mainpart(m)
def ortho(p,d):
 # Wide open/adjustable broad ankle shoe visual: rounded broad toe, three closure bands, low thick outsole.
 spec=(.277,.127,.035,'shoe',.095,'gray','gum','velcro',dict(toe=1.24,heel=1.05,opening=.36,strap_count=3,strap_color='black',midsole='cream',panel='navy',tread=True))
 gap=.089;return [('L',shoe(spec,d),-gap),('R',shoe(spec,d),gap)]
def headgear(p,d):
 kind=p;m=Mesh();n=ns(d)
 if kind=='wool':
  rings=[lp(m,0,.103,.086,'wooldark',n,.025),lp(m,.026,.108,.089,'wooldark',n,.025),lp(m,.070,.106,.088,'woolcream',n,.035),lp(m,.127,.083,.068,'woolcream',n,.04),lp(m,.155,.051,.037,'woolcream',n,.045)]
  if d>=2:rings=[rings[j] for j in (0,2,4)]
  loop_shell(m,rings);m.cap(rings[-1],(0,0,.164),'woolcream')
  if d<2:
   for j in range(8 if d==0 else 6):
    a=j*2*pi/(8 if d==0 else 6);m.tube([(.109*cos(a),.089*sin(a),.002),(.11*cos(a),.090*sin(a),.045)],.0028,'gray',4)
 elif kind=='miner':
  rings=[lp(m,0,.12,.109,'black',n),lp(m,.017,.157,.15,'orange',n),lp(m,.031,.149,.137,'orange',n),lp(m,.048,.112,.10,'orange',n),lp(m,.115,.10,.086,'orange',n),lp(m,.145,.056,.044,'orange',n)]
  if d>=2:rings=[rings[j] for j in (0,2,4,5)]
  loop_shell(m,rings);m.cap(rings[-1],(0,0,.157),'orange')
  # closed decorative front lamp housing and pale lens; no electric/safety mechanism.
  m.ell((0,.125,.091),(.045,.035,.032),'black',n,[6,5,4,3][d]);m.ell((0,.154,.091),(.031,.012,.023),'cream',n,[5,4,3,3][d])
  if d<2:m.tube([(-.115,.015,.043),(-.10,.09,.054),(0,.12,.060),(.10,.09,.054),(.115,.015,.043)],.009,'black',ss(d))
 elif kind=='ear':
  for side in (-1,1):
   m.ell((side*.105,0,.039),(.035,.048,.067),'orange',n,[7,5,4,3][d]);m.ell((side*.082,0,.039),(.014,.043,.055),'black',n,[6,5,4,3][d])
  K=[(-.109*cos(pi*j/(n//2)),0,.055+.142*sin(pi*j/(n//2))) for j in range(n//2+1)]
  m.tube(K,.012,'black',ss(d),.75)
 elif kind=='shield':
  # Closed face-shield art and headband; no optical or thermal safety specification.
  rr=[]
  for z,rx,ry in [(0,.084,.061),(.13,.107,.075),(.21,.11,.08),(.27,.081,.055)]:
   arc=[-pi*.51+pi*1.02*j/n for j in range(n+1)];rr.append(m.ring([(rx*sin(t),.067+ry*cos(t),z) for t in arc],'gray' if z==0 else 'black'))
  for A,B in zip(rr,rr[1:]):
   for j in range(len(A)-1):m.quad(A[j],A[j+1],B[j+1],B[j])
  m.box((0,.152,.155),(.136,.016,.075),'tealdark')
  K=[(.109*cos(2*pi*j/n),.081*sin(2*pi*j/n)-.04,.21) for j in range(n)];K.append(K[0]);m.tube(K,.012,'black',ss(d),.62)
 return mainpart(m)
def medglove(p,d):
 m=Mesh();n=ns(d);lay=[7,5,4,3][d]
 m.ell((0,0,.075),(.042,.017,.058),'medicalblue',n,lay)
 # Fitted fingers individually represented, lightweight narrow cuffs.
 for j,x in enumerate([-.029,-.009,.011,.030]):
  length=[.057,.084,.080,.062][j];m.ell((x,0,.112+length*.43),(.010,.012,length*.56),'medicalblue',max(6,n//2),lay)
 m.ell((-.042,.006,.067),(.014,.013,.035),'medicalblue',max(6,n//2),lay)
 A=lp(m,-.050,.042,.020,'medicalblue',n);B=lp(m,.025,.039,.016,'medicalblue',n);C=lp(m,-.052,.039,.017,'shade',n);m.bridge(A,B);m.bridge(C,A)
 twin=Mesh();twin.v=list(m.v);twin.c=list(m.c);twin.f=list(m.f)
 return [('L',m,-.068),('R',twin,.068)]
def breathing(p,d):
 m=Mesh();n=ns(d)
 # Generic rescue accessory exterior only, deliberately no working gas system, gauges, pressure parameters, or routing.
 m.box((0,-.056,.235),(.25,.075,.39),'black')
 for x in (-.065,.065):
  m.ell((x,.025,.245),(.056,.058,.177),'gray',n,[8,6,4,3][d])
  if d<3:
   for z in (.16,.32):
    A=lp(m,z-.016,.060,.063,'orange',n,cx=x,cy=.025);B=lp(m,z+.016,.060,.063,'orange',n,cx=x,cy=.025);m.bridge(A,B)
 for side in [-1,1]:m.tube([(side*.08,-.10,.41),(side*.15,-.16,.29),(side*.12,-.14,.14)],.023,'black',ss(d),.60)
 # Closed mask placed beside equipment as accessory state; no hidden breathing circuitry.
 m.ell((.19,.02,.083),(.085,.052,.083),'black',n,[7,5,4,3][d]);m.ell((.19,.065,.10),(.066,.023,.057),'tealdark',n,[6,5,4,3][d])
 return mainpart(m)
def bibwader(p,d):
 m=trousers({'kind':'overalls','c':'olive','trim':'rubber','length':.95,'width':.43,'leg_width':.13,'depth':.24,'cuff':True},d)
 # Chest waders have connected apron-shaped bib and molded outer boot silhouettes.
 m.box((0,.09,1.10),(.34,.11,.36),'olive');m.box((0,-.085,1.10),(.34,.10,.35),'olive')
 for x in (-.122,.122):m.tube([(x,.145,1.24),(x,.10,1.42),(x,-.10,1.42),(x,-.14,1.24)],.025,'black',ss(d),.62)
 for x in (-.116,.116):
  foot=shoe((.27,.112,.027,'boot',.125,'olive','rubber','none',dict(tread=True)),d);cp(m,foot,(x,.065,-.023))
 if d<2:m.tube([(-.16,.148,1.02),(0,.157,1.02),(.16,.148,1.02)],.012,'black',ss(d),.60)
 return mainpart(m)
def protective_suit(p,d):
 kind=p;m=Mesh();n=ns(d)
 colors={'chemical':('orange','black'),'expedition':('rust','fur'),'space':('white','gray')}
 C,T=colors[kind]
 # Whole-suit exterior art, no pressure, chemical, oxygen or insulation engineering.
 b=trousers({'kind':'denim' if kind=='space' else 'wool','c':C,'trim':T,'length':.89,'width':.45,'leg_width':.125 if kind=='expedition' else .11,'depth':.24,'cuff':True},d);cp(m,b)
 t=torso({'c':C,'trim':T,'length':.70,'width':.49,'depth':.29,'fit':.90,'sleeve':.49,'sleeve_r':.091,'front':True,'buttons':2,'cuffs':True,'pockets':kind!='chemical','hood':kind!='space','hood_r':.15 if kind=='expedition' else .13,'edge':True,'bands':kind=='expedition'},d);cp(m,t,(0,0,.81))
 if kind=='space':
  # Clearly fictional opaque helmet and sloping visor surface, no technical pressure/life-support content.
  m.ell((0,0,1.69),(.159,.139,.164),'white',n,[8,6,4,3][d]);m.ell((0,.104,1.70),(.128,.048,.092),'tealdark',n,[7,5,4,3][d]);neckband(m,1.49,.119,.105,'gray',d)
  m.box((0,-.18,1.20),(.32,.17,.49),'gray');m.box((0,.15,1.24),(.18,.038,.17),'gray')
  if d<2:
   for x in (-.12,.12):m.box((x,.10,.49),(.11,.029,.16),'silver')
 elif kind=='chemical':
  # Closed illustrative exterior splash hood insert, no performance claim.
  m.ell((0,.095,1.60),(.082,.027,.077),'tealdark',n,[7,5,4,3][d])
 for x in (-.125,.125):
  foot=shoe((.285,.115,.03,'boot',.08,C,'rubber','none',dict(tread=True)),d);cp(m,foot,(x,.052,-.02))
 return mainpart(m)
def tape(p,d):
 m=Mesh();n=ns(d)
 # Coiled flexible tape stock with decorative contrasting tick texture strokes.
 for j in range(3 if d<2 else 2):
  r=.043+j*.007;H=.012
  A=lp(m,0,r,r,'cream',n);B=lp(m,H,r,r,'cream',n);m.bridge(A,B)
 pts=[(.052,.012,.006),(.096,.04,.007),(.16,.028,.007),(.23,.035,.006)];m.tube(pts,.008,'cream',ss(d),.5)
 if d<2:
  for k in range(5):m.box((.11+k*.022,.04,.016),(.003,.010,.002),'black')
 return mainpart(m)
def pattern(p,d):
 m=Mesh();n=ns(d)
 # Tied stack of individually outlined generic garment pattern papers; no garment-cutting instructions.
 for j in range(4 if d<2 else 2):
  z=j*.009;m.box((-.05,.016,z+.004),(.25,.19,.007),'cream' if j%2 else 'linenwarm')
 m.tube([(-.18,-.06,.024),(-.07,-.07,.044),(.07,-.07,.024)],.0045,'rawhide',ss(d));m.tube([(-.18,.08,.024),(-.07,.09,.044),(.07,.08,.024)],.0045,'rawhide',ss(d))
 # rolled sheets alongside stack
 for i in range(2 if d<2 else 1):
  x=.14+i*.04;m.tube([(x,-.15,.026),(x,.12,.026)],.022,'cream',ss(d),.9)
 return mainpart(m)
def embroidery(p,d):
 m=Mesh();n=ns(d)
 A=lp(m,0,.142,.142,'wood',n);B=lp(m,.017,.142,.142,'wood',n);C=lp(m,.017,.128,.128,'linenwarm',n);D=lp(m,.003,.128,.128,'linenwarm',n);loop_shell(m,[A,B,C,D]);m.cap(C,(0,0,.017),'linenwarm')
 # Original stylized botanical embroidery arcs on the textile, no branded motif.
 loops=6 if d<2 else 4
 for k in range(loops):
  a=k*2*pi/loops;pts=[]
  for j in range(7 if d<2 else 4):
   t=j/(6 if d<2 else 3);rho=.018+.078*sin(pi*t);an=a+.52*t;pts.append((rho*cos(an),rho*sin(an),.020))
  m.tube(pts,.003,'rust',ss(d),.5)
 m.box((.14,0,.009),(.022,.05,.023),'metal')
 return mainpart(m)
def iron(p,d):
 m=Mesh();n=ns(d)
 scale=.16
 # Closed exterior silhouette of traditional hand pressing iron, no heating/machinery internals.
 sh=[shape(2*pi*j/n,.19,.10,.76,1,0) for j in range(n)]
 A=m.ring([(x,y,0) for x,y in sh],'metal');B=m.ring([(x*.96,y,.018) for x,y in sh],'metal');C=m.ring([(x*.82,y*.83,.068) for x,y in sh],'black');loop_shell(m,[A,B,C]);m.cap(A,(0,0,0),'metal',True);m.cap(C,(0,0,.068),'black')
 m.tube([(0,-.055,.061),(0,-.065,.113),(0,.005,.130),(0,.058,.109),(0,.055,.062)],.017,'wood',ss(d),.75)
 return mainpart(m)
def display(p,d):
 m=Mesh()
 # Outdoor portable clothes display rack visual only; no indoor fixture or shop model.
 for x in (-.50,.50):
  m.tube([(x,0,0),(x,0,1.48)],.033,'wood',ss(d))
  m.tube([(x,-.24,.025),(x,.24,.025)],.027,'wood',ss(d))
 m.tube([(-.53,0,1.40),(.53,0,1.40)],.032,'wood',ss(d))
 cols=['linenwarm','rust','navy']
 for j,x in enumerate((-.29,0,.29)):
  # Distinct displayed folded/short hanging textile silhouettes, not NPC garments.
  n=ns(d);C=cols[j];W=.10+.025*j;L=.48+.055*j
  R=[]
  for z,w in [(1.31,W*.55),(1.22,W),(1.07,W*.93),(1.31-L,W*1.1)]:
   R.append([m.vtx((x-w+2*w*k/(n//2),.010+.023*sin(k*1.1),z),'stitch' if k in (0,n//2) else C) for k in range(n//2+1)])
  for A,B in zip(R,R[1:]):
   for k in range(len(A)-1):m.quad(A[k],A[k+1],B[k+1],B[k])
  m.tube([(x-.095,0,1.30),(x,0,1.37),(x+.095,0,1.30)],.008,'tan',ss(d))
 return mainpart(m)
def repairkit(p,d):
 m=Mesh();n=ns(d)
 # Closed generic case and abstract textile patch stock, no spacesuit repair instructions.
 m.box((-.075,0,.047),(.25,.17,.085),'gray');m.box((-.075,0,.098),(.255,.174,.018),'white')
 m.tube([(-.13,0,.106),(-.137,0,.157),(-.075,0,.169),(-.013,0,.157),(-.020,0,.105)],.009,'black',ss(d))
 for x in (-.155,.008):m.box((x,.09,.089),(.028,.012,.037),'orange')
 for j in range(3 if d<2 else 2):m.box((.15,.014,.007+j*.009),(.145,.105,.008),'white' if j%2 else 'silver')
 if d<2:m.ell((.15,-.085,.025),(.058,.029,.023),'gray',n,5)
 return mainpart(m)
def sensor_shirt(p,d):
 m=torso({'c':'navy','trim':'tealdark','length':.58,'width':.43,'depth':.23,'sleeve':.18,'sleeve_r':.068,'fit':.90,'edge':True},d)
 # Generic visual chest marker and decorative panel; no real medical sensor circuitry or readings.
 m.box((0,.126,.43),(.067,.018,.048),'silver')
 if d<2:
  for x in (-.10,.10):m.tube([(x,.123,.45),(x*.8,.126,.31),(0,.132,.27)],.004,'aether',ss(d))
 return mainpart(m)
# Each source ID maps to a documented distinct physical archetype; no cosmetic-only new counts.
kindmap={
1:('cape','hide'),2:('cape','fur'),3:('skirt','hide'),5:('cape','grass'),6:('cordbelt',None),7:('sewing','bone'),8:('scrape',None),9:('awl',None),
13:('mantle',None),15:('pouch',None),16:('skirt','loincloth'),19:('comb','hemp'),22:('shears',None),24:('comb','carding'),38:('knit','knit'),39:('knit','crochet'),
50:('skirt','wrapped'),
52:('pants',{'kind':'wool','c':'wooldark','trim':'woolcream','length':.91,'width':.43,'leg_width':.12,'depth':.24,'cuff':True}),
53:('dress',('rust','linenwarm',.94)),
54:('garment',{'c':'leather','trim':'tan','length':.52,'width':.44,'depth':.24,'fit':.89,'sleeve':0,'front':True,'buttons':3,'button_color':'tan','pockets':True,'edge':True}),
58:('overalls',None),
59:('garment',{'c':'silk','trim':'goldtrim','length':1.20,'width':.44,'depth':.26,'fit':.88,'sleeve':.48,'sleeve_r':.13,'flare':1.30,'edge':True,'cuffs':True,'waist_tie':True,'pleat':.06}),
60:('garment',{'c':'navy','trim':'bluegray','length':.60,'width':.46,'depth':.24,'fit':.93,'sleeve':.44,'sleeve_r':.073,'front':True,'buttons':2,'collar':True,'pockets':True,'chest_pocket':True}),
61:('outfit','child'),
62:('garment',{'c':'sage','trim':'cream','length':.90,'width':.42,'depth':.25,'belly':.082,'fit':1.15,'flare':1.29,'sleeve':.25,'sleeve_r':.074,'waist_tie':True,'pleat':.06}),
63:('garment',{'c':'woolcream','trim':'wooldark','length':.65,'width':.46,'depth':.26,'fit':.99,'sleeve':.43,'sleeve_r':.08,'cuffs':True,'rib':True,'edge':True}),
64:('outfit','summer'),
65:('garment',{'c':'olive','trim':'fur','length':.78,'width':.51,'depth':.29,'fit':1.02,'sleeve':.45,'sleeve_r':.10,'front':True,'pockets':True,'hood':True,'hood_r':.154,'cuffs':True,'edge':True}),
66:('garment',{'c':'bluegray','trim':'navy','length':.60,'width':.43,'depth':.23,'fit':.90,'sleeve':.16,'sleeve_r':.066,'edge':True}),
67:('pants',{'kind':'denim','c':'denim','trim':'bluegray','length':.94,'width':.40,'leg_width':.089,'depth':.21,'cuff':True}),
68:('outfit','future'),
78:('orthoshoe',None),81:('headgear','wool'),88:('headgear','miner'),
94:('garment',{'c':'black','trim':'reflect','length':.92,'width':.53,'depth':.30,'fit':.99,'sleeve':.49,'sleeve_r':.102,'front':True,'buttons':3,'collar':True,'pockets':True,'bands':True,'cuffs':True,'edge':True}),
95:('breathing',None),
96:('garment',{'c':'medicalblue','trim':'white','length':1.06,'width':.45,'depth':.24,'fit':.98,'sleeve':.43,'sleeve_r':.075,'flare':1.19,'waist_tie':True,'cuffs':True,'edge':True,'pleat':.05}),
97:('medglove',None),
98:('garment',{'c':'white','trim':'cream','length':.98,'width':.45,'depth':.23,'fit':.89,'sleeve':.44,'sleeve_r':.070,'front':True,'button_color':'gray','collar':True,'pockets':True,'chest_pocket':True,'flare':1.09}),
99:('suit','chemical'),101:('wader',None),102:('suit','expedition'),104:('headgear','ear'),105:('headgear','shield'),106:('suit','space'),
107:('tape',None),109:('sewing','metal'),112:('pattern',None),113:('embroidery',None),114:('iron',None),118:('display',None),127:('sensor',None),133:('repairkit',None)
}
builders={'cape':cape,'skirt':skirt,'cordbelt':cordbelt,'sewing':sewing,'scrape':scrape_frame,'awl':awl,'mantle':mantle,'pouch':pouch,'comb':comb,'shears':shears,'knit':knitting,'garment':garment,'pants':pant,'dress':dress,'overalls':overalls,'outfit':outfit,'orthoshoe':ortho,'headgear':headgear,'breathing':breathing,'medglove':medglove,'suit':protective_suit,'wader':bibwader,'tape':tape,'pattern':pattern,'embroidery':embroidery,'iron':iron,'display':display,'sensor':sensor_shirt,'repairkit':repairkit}
catalog=json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'legacy_wearables_catalog.json')))
assert len(catalog)==len(kindmap)==53
args=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else ['108','117']
lo,hi=map(int,args);tag=f'{lo:03d}_{hi:03d}';specs=[]
for c in catalog:
 i=int(c['id'].split('-')[1]);old=int(c['old_id'].split('-')[1]);kind,p=kindmap[old]
 if lo<=i<=hi:specs.append((i,c['name'],kind,p))
render_pack(specs,builders,'Historical garments, wearable equipment and handcraft props',tag,'Legacy_Priority_Wearables_'+tag,os.path.join(os.path.dirname(os.path.abspath(__file__)),'batch_'+tag))
