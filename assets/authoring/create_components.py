import sys,os
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from wearable_mesh_common import *
from render_wearables import render_pack
def cylinder(m,r,h,c,n=16,center=(0,0,0),rim=0):
 x,y,z=center; A=m.ring([(x+r*cos(2*pi*j/n),y+r*sin(2*pi*j/n),z) for j in range(n)],c);B=m.ring([(x+r*cos(2*pi*j/n),y+r*sin(2*pi*j/n),z+h) for j in range(n)],c);m.bridge(A,B);m.cap(A,(x,y,z),c,True)
 if not rim:m.cap(B,(x,y,z+h),c)
 else:
  C=m.ring([(x+(r-rim)*cos(2*pi*j/n),y+(r-rim)*sin(2*pi*j/n),z+h) for j in range(n)],c);m.bridge(B,C);D=m.ring([(x+(r-rim)*cos(2*pi*j/n),y+(r-rim)*sin(2*pi*j/n),z+h*.70) for j in range(n)],'shade');m.bridge(C,D);m.cap(D,(x,y,z+h*.7),'shade',True)
def hide(p,d):
 C=p;m=Mesh();n=[42,24,14,10][d]
 # Irregular stretched hide silhouette with natural edge cutouts and slight drying warp.
 outline=[(.32*sin(2*pi*j/n)*(1+.20*sin(2*pi*j/n*5)),.42*cos(2*pi*j/n)*(1+.14*cos(2*pi*j/n*7)),.012+.023*sin(2*pi*j/n*4)) for j in range(n)]
 A=m.ring(outline,C);B=m.ring([(x*.97,y*.97,z+.007) for x,y,z in outline],'tan');m.bridge(A,B);m.cap(B,(0,0,.024),C);m.cap(A,(0,0,.012),C,True)
 if d<2:
  for t in range(3):
   y=-.20+t*.20;m.tube([(-.23,y,.026),(0,y+.025,.030),(.23,y,.026)],.005,'leather',5,.35)
 return [('MAIN',m,0)]
def strips(p,d):
 m=Mesh();n=[24,16,10,8][d];count=6 if d<2 else 4
 for i in range(count):
  r=.064+i*.013
  # curved flattened rawhide ribbon, twist into loose bundle.
  pts=[(r*cos(j*2*pi/n*1.63),r*sin(j*2*pi/n*1.63),.008+i*.012+.004*j/n) for j in range(n+1)]
  m.tube(pts,.010,'rawhide',5,.37)
 m.tube([(-.11,0,.065),(-.09,.03,.12),(0,.045,.13),(.10,.025,.12),(.12,0,.065)],.008,'stitch',5,.7)
 return [('MAIN',m,0)]
def roll(p,d):
 kind,C,trim=p;m=Mesh();n=[28,18,12,8][d]
 if kind=='felt':
  r=.09;length=.32
  # roll rotates length along X for recognisable shelf placement.
  for yoff in [-.055,.055]:
   A=m.ring([(-length/2,yoff+r*cos(2*pi*j/n),r+r*sin(2*pi*j/n)) for j in range(n)],C)
   B=m.ring([(length/2,yoff+r*cos(2*pi*j/n),r+r*sin(2*pi*j/n)) for j in range(n)],C);m.bridge(A,B);m.cap(A,(-length/2,yoff,r),trim,True);m.cap(B,(length/2,yoff,r),trim)
 else:
  r=.055;length=.35
  A=m.ring([(-length/2,r*cos(2*pi*j/n),r+r*sin(2*pi*j/n)) for j in range(n)],C);B=m.ring([(length/2,r*cos(2*pi*j/n),r+r*sin(2*pi*j/n)) for j in range(n)],C);m.bridge(A,B)
  m.cap(A,(-length/2,0,r),trim,True);m.cap(B,(length/2,0,r),trim)
  m.box((0,.11,.008),(.35,.21,.010),C)
  if d<2:
   for x in [-.14,.14]:m.tube([(x,-r,.05),(x,0,.11),(x,r,.05)],.007,'tan',5,.5)
 return [('MAIN',m,0)]
def fur(p,d):
 m=Mesh();n=[24,16,12,8][d]
 for i in range(3):
  ang=i*.42;pts=[]
  for j in range(n):
   t=2*pi*j/n;x=.19*cos(t)*(1+.16*sin(5*t));y=.13*sin(t)*(1+.08*cos(7*t));pts.append((x*cos(ang)-y*sin(ang),x*sin(ang)+y*cos(ang),.018+i*.031+.013*cos(3*t)))
  A=m.ring(pts,'tan');B=m.ring([(x*.97,y*.97,z+.012) for x,y,z in pts],'fur');m.bridge(A,B);m.cap(B,(0,0,.044+i*.031),'fur')
 return [('MAIN',m,0)]
def woven(p,d):
 m=Mesh();n=[20,14,10,8][d]
 A=[];B=[]
 for j in range(n):
  y=-.19+.38*j/(n-1);A.append(m.vtx((-.16,y,.014+.02*sin(j*.50)),'grasslight'));B.append(m.vtx((.16,y,.014+.02*sin(j*.50+.6)),'grass'))
 for j in range(n-1):m.quad(A[j],A[j+1],B[j+1],B[j])
 if d<2:
  for i in range(7):
   x=-.14+i*.046;m.tube([(x,-.19,.023),(x,0,.028),(x,.19,.022)],.003,'tan',4,.4)
 return [('MAIN',m,0)]
def latex(p,d):
 m=Mesh();n=[28,18,12,8][d];cylinder(m,.085,.135,'wood',n,rim=.009)
 m.ell((0,0,.113),(.074,.074,.009),'white',n,4)
 if d<2:m.tube([(-.084,0,.116),(-.075,0,.193),(0,0,.217),(.075,0,.193),(.084,0,.116)],.007,'metal',5)
 return [('MAIN',m,0)]
def soles(p,d):
 kind=p;m=Mesh();n=[36,20,12,8][d]
 color={'rubber':'rubber','wood':'wood','insole':'tan'}[kind];th={'rubber':.022,'wood':.027,'insole':.005}[kind]
 for offset in [-.065,.065]:
  sh=[shape(2*pi*j/n,.27,.105,1.05,.92,.1) for j in range(n)]
  A=m.ring([(x+offset,y,0) for x,y in sh],color)
  B=m.ring([(x*.98+offset,y,th+.012*max(0,-y/.135) if kind=='wood' else th) for x,y in sh],color);m.bridge(A,B);m.cap(A,(offset,0,0),color,True);m.cap(B,(offset,0,th),color)
  if kind=='rubber' and d<2:
   for j in range(6):
    y=-.083+j*.031;m.box((offset,y,th+.002),(.069,.015,.007),'gray')
  if kind=='insole' and d<2:
   m.tube([(offset,-.10,th+.001),(offset,.02,th+.002),(offset,.09,th+.002)],.002,'stitch',4,.45)
 return [('MAIN',m,0)]
def spool(p,d):
 kind=p;m=Mesh();n=[28,18,12,8][d]
 r,h=(.045,.068) if kind=='lace' else (.024,.047)
 cylinder(m,r*1.27,h*.10,'wood',n);cylinder(m,r,h*.80,'cream' if kind=='lace' else 'red',n,(0,0,h*.10));cylinder(m,r*1.27,h*.10,'wood',n,(0,0,h*.90))
 if d<2:
  N=4 if d==1 else 7
  for i in range(N):
   t=.13+i*.73/max(1,N-1)
   m.tube([(r*1.035*cos(2*pi*j/n),r*1.035*sin(2*pi*j/n),h*t) for j in range(n)]+[(r*1.035,0,h*t)],r*.025,'stitch' if kind=='lace' else 'silk',4,.7)
  # loose tail from spool stock
  m.tube([(r,0,h*.2),(r*1.5,.02,.006),(r*2,.05,.004),(r*2.5,.035,.004)],r*.05,'cream' if kind=='lace' else 'red',5,.6)
 return [('MAIN',m,0)]
def fasteners(p,d):
 kind=p;m=Mesh();n=[24,16,10,8][d]
 if kind=='eyelets':
  for i in range(6 if d<2 else 4):
   x=(i%3-.9)*.024;y=(i//3-.5)*.024;r=.007
   A=m.ring([(x+r*cos(2*pi*j/n),y+r*sin(2*pi*j/n),.004) for j in range(n)],'metal');B=m.ring([(x+r*.60*cos(2*pi*j/n),y+r*.60*sin(2*pi*j/n),.006) for j in range(n)],'metal');m.bridge(A,B)
  for j in range(3):
   x=(j-1)*.027;m.tube([(x,.049,.003),(x,.061,.009),(x+.006,.061,.015),(x+.007,.053,.018)],.002,'metal',5)
 else:
  for i in range(2 if d<2 else 1):
   x=(i-.5)*.084 if d<2 else 0;m.box((x,0,.006),(.027,.14,.006),'tan')
   # buckle rectangular open metal frame.
   m.tube([(x-.025,.045,.012),(x-.025,.078,.012),(x+.025,.078,.012),(x+.025,.045,.012),(x-.025,.045,.012)],.0035,'metal',5 if d<2 else 4)
   if d<3:m.tube([(x,.046,.013),(x,.076,.013)],.0025,'metal',5 if d<2 else 4)
 return [('MAIN',m,0)]
def toecap(p,d):
 m=Mesh();n=[28,18,12,8][d]
 # Open curved dome shaped decorative protective insert; no tested protection claim.
 rings=[]
 for j in range(4):
  t=(j/3)*.87;radius=cos(t*pi/2)
  rings.append(m.ring([(.058*radius*cos(2*pi*k/n),.081*radius*sin(2*pi*k/n),.007+.052*sin(t*pi/2)) for k in range(n)],'metal'))
 for a,b in zip(rings,rings[1:]):m.bridge(a,b)
 m.cap(rings[-1],(0,0,.060),'metal');return [('MAIN',m,0)]
def mould(p,d):
 m=Mesh();m.box((0,0,.018),(.19,.34,.036),'gray');n=[28,18,12,8][d]
 # Visual tooling cavity surface, no manufacturing dimensions/configuration.
 sh=[shape(2*pi*j/n,.27,.10) for j in range(n)]
 A=m.ring([(x,y,.041) for x,y in sh],'metal');B=m.ring([(x*.91,y*.91,.038) for x,y in sh],'shade');m.bridge(A,B);m.cap(B,(0,0,.038),'shade')
 if d<2:
  for j in range(6):m.box((0,-.083+j*.031,.040),(.065,.010,.004),'gray')
 return [('MAIN',m,0)]
def polish(p,d):
 m=Mesh();n=[28,18,12,8][d];cylinder(m,.049,.020,'metal',n,(-.043,0,0),.005)
 m.ell((-.043,0,.015),(.041,.041,.007),'black',n,4)
 cylinder(m,.050,.009,'metal',n,(.067,.018,0));cylinder(m,.040,.002,'brown' if False else 'tan',n,(.067,.018,.009))
 return [('MAIN',m,0)]
specs=[
(71,'Tanned leather sheet','hide','tan'),
(72,'Rawhide strip bundle','strips',None),
# Suede leather sheet left as variant of tanned leather stock.
(74,'Wool felt roll','roll',('felt','gray','cream')),
(75,'Fur lining bundle','fur',None),
(76,'Cotton canvas roll','roll',('canvas','canvas','linen')),
(77,'Jute woven sheet','woven',None),
(78,'Natural rubber latex stock','latex',None),
(79,'Vulcanized rubber sole blank','soles','rubber'),
(80,'Wooden sole blank','soles','wood'),
# Cork footbed sheet only rectangular material stock; pending reusable sheet.
(82,'Leather insole blank','soles','insole'),
(83,'Shoe lace spool','spool','lace'),
(84,'Metal eyelet and hook set','fasteners','eyelets'),
(85,'Shoe buckle and strap set','fasteners','buckle'),
(86,'Sewing thread spool','spool','thread'),
# Industrial adhesive container should reuse generic existing container when identified.
(88,'Protective toe-cap insert','toecap',None),
(89,'Tread outsole mould','mould',None),
(90,'Shoe polish and wax tin','polish',None)]
builders={'hide':hide,'strips':strips,'roll':roll,'fur':fur,'woven':woven,'latex':latex,'soles':soles,'spool':spool,'fasteners':fasteners,'toecap':toecap,'mould':mould,'polish':polish}
args=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else ['71','80'];start,end=map(int,args)
tag=f'{start:03d}_{end:03d}'
render_pack([a for a in specs if start<=a[0]<=end],builders,'Materials and components',tag,'Priority_Components_'+tag,os.path.join(os.path.dirname(os.path.abspath(__file__)),'batch_'+tag))
