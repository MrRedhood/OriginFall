import sys,os,json,math,random
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from advanced_stock_shapes import *
from render_advanced_extra import render_pack
PAL.update({'polymer':(.63,.66,.65),'polymerblue':(.25,.40,.47),'voiddark':(.065,.038,.105),'voidedge':(.18,.19,.35),'ethercyan':(.08,.43,.43),'etherdark':(.035,.18,.23),'ethergold':(.43,.33,.15),'chemjug':(.12,.19,.19),'medicalmint':(.18,.39,.37),'medicalwhite':(.72,.75,.69),'reagentbrown':(.32,.16,.09),'amber':(.46,.22,.08),'matteblack':(.04,.045,.05)})
def polymer(p,d):
 m=Mesh();rng=random.Random(18001)
 # Bulk manufactured pellet bin plus sealed sack, visibly different from raw stone/feed.
 roundbox(m,(0,0,.026),(.27,.22,.045),'polymerblue',d)
 for side in (-1,1):
  m.box((side*.128,0,.072),(.025,.22,.10),'polymerblue');m.box((0,side*.099,.072),(.27,.022,.10),'polymerblue')
 m.ell((0,0,.085),(.115,.081,.032),'polymer',ns(d),[7,5,4,3][d])
 # Representative pellet clusters, not a granular physical simulation.
 N=22 if d==0 else 12 if d==1 else 5 if d==2 else 2
 for i in range(N):
  x=rng.uniform(-.091,.091);y=rng.uniform(-.057,.057);z=.108+.013*(1-(x/.115)**2-(y/.081)**2)
  m.ell((x,y,z),(.008,.006,.005),'ivory' if i%4==0 else 'polymer',8 if d<2 else 5,[5,4,3,3][d])
 if d<2:
  for side in (-1,1):m.box((side*.114,.110,.051),(.035,.01,.025),'label')
 return main(m)
def voidglass(p,d):
 m=Mesh();# intentionally fictional finished material stock, no real physical properties.
 # Three independently stepped prismatic plates with faceted irregular corners and dark iridescent edge palette.
 n=8 if d<2 else 6
 for i in range(3 if d<3 else 2):
  z=.015+i*.018;rx=.20-i*.010;ry=.135-i*.005;offset=.014*i
  A=[];B=[];C=[]
  for j in range(n):
   t=2*pi*j/n+pi/8
   x=offset+rx*cos(t);y=ry*sin(t)
   A.append(m.vtx((x*.97,y*.97,z),'voidedge'));B.append(m.vtx((x,y,z+.006),'waferpurple' if j%3==0 else 'voidedge'));C.append(m.vtx((x*.96,y*.96,z+.012),'voiddark'))
  m.bridge(A,B);m.bridge(B,C);m.cap(A,(offset,0,z),'voiddark',True);m.cap(C,(offset,0,z+.012),'voiddark')
  if d<2 and i==2:
   # Stylized isolated narrow reflection stripe, not a real optical property.
   m.tube([(offset-.09,-.07,z+.014),(offset+.02,-.025,z+.014),(offset+.12,.050,z+.014)],.004,'waferteal',4,.35)
 for x in (-.17,.17):m.box((x,0,.006),(.031,.25,.012),'wood')
 return main(m)
def xenofiber(p,d):
 m=Mesh();# Fictional pale woven fiber output, distinguish from ordinary cloth roll.
 # braided bundle alongside open planar reinforcement-like weave; visual shape only.
 n=ns(d)
 for i in range(3 if d<2 else 2):
  y=-.056+.056*i;pts=[]
  for j in range(n+1):
   t=j/n;pts.append((-.165+.33*t,y+.008*sin(2*pi*t*6+i),.025+.006*cos(2*pi*t*6+i)))
  m.tube(pts,.012,'ethercyan' if i%2 else 'etherdark',ss(d),.75)
 # Folded woven sheet with visibly crossing colored strands at selective near, coarse mesh far.
 rows=[];M=9 if d<2 else 5 if d==2 else 3
 for i in range(M):
  y=.035+.15*i/max(1,M-1);z=.016+.032*sin(pi*i/max(1,M-1))
  rows.append([m.vtx((-.13+.26*j/max(1,M-1),y,z+.003*sin(j*1.6)),'etherdark' if (i+j)%4==0 else 'ethercyan') for j in range(M)])
 for A,B in zip(rows,rows[1:]):
  for j in range(M-1):m.quad(A[j],A[j+1],B[j+1],B[j])
 if d<2:
  for i in range(5):
   x=-.115+.23*i/4;m.tube([(x,.039,.020),(x,.112,.052),(x,.184,.020)],.003,'fiber',4,.5)
  for i in range(3):
   x=-.12+i*.12;m.tube([(x,-.075,.028),(x,-.027,.05),(x,.03,.028)],.005,'ethergold',4,.6)
 return main(m)
def rubber(p,d):
 m=Mesh();n=ns(d)
 # Three flexible sheet stock layers with upturned edge; not footwear sole or natural latex container.
 for k in range(3 if d<2 else 2):
  rows=[];N=n//2
  for j in range(N+1):
   y=-.18+.36*j/N;z=.010+k*.010+.05*max(0,(j/N-.71)/.29)**2
   rows.append([m.vtx((-.21+.42*i/N,y,z+.004*sin(i*1.3)),'matteblack' if k%2 else 'rubberdark') for i in range(N+1)])
  for A,B in zip(rows,rows[1:]):
   for j in range(N):m.quad(A[j],A[j+1],B[j+1],B[j])
 # Distinct flexible curled spare sheet roll to side.
 cylinder(m,(.26,-.12,.055),.055,.24,'rubberdark',d,'Y')
 if d<2:band(m,(.26,-.124,.055),.048,.004,'gray',d,'Y')
 return main(m)
def jug(p,d):
 m=Mesh();n=ns(d)
 # Sealed inert maintenance jug with molded carry cutout visual, no formula or directions.
 roundbox(m,(-.07,0,.10),(.16,.10,.20),'chemjug',d)
 roundbox(m,(-.07,0,.198),(.15,.100,.040),'chemjug',d)
 cylinder(m,(-.025,-.025,.220),.023,.022,'black',d)
 m.tube([(-.125,.015,.217),(-.125,.015,.257),(-.064,.015,.270),(-.040,.012,.225)],.013,'chemjug',ss(d),.62)
 m.box((-.070,.051,.112),(.095,.006,.073),'orange')
 m.box((-.072,.055,.11),(.060,.003,.034),'label')
 # Second sealed smaller jug demonstrates visible product stock, not dose/volume.
 roundbox(m,(.077,.035,.067),(.10,.074,.134),'chemjug',d);cylinder(m,(.077,.018,.135),.020,.014,'black',d);m.box((.077,.075,.075),(.065,.006,.04),'orange')
 return main(m)
def antiseptic(p,d):
 m=Mesh();# Sealed generic bottles as healthcare inventory only, no chemical or administration information.
 roundbox(m,(0,0,.009),(.17,.12,.018),'tray',d)
 for i,(x,y,H) in enumerate([(-.040,0,.095),(.035,-.020,.080),(.035,.035,.065)]):
  r=.024 if i==0 else .021
  cylinder(m,(x,y,.018),r,H*.82,'ivory',d);cylinder(m,(x,y,.018+H*.82),r*.70,H*.12,'medicalwhite',d);cylinder(m,(x,y,.018+H*.94),r*.72,.010,'medicalmint',d)
  band(m,(x,y,.035),r*1.012,.028,'medicalmint',d)
 return main(m)
def blister(p,d):
 m=Mesh()
 # Generic medicine stock visual, not product/dose-specific. Closed carton + representative sealed blister tray.
 roundbox(m,(-.075,.024,.032),(.145,.098,.060),'white',d)
 m.box((-.075,.074,.036),(.128,.004,.025),'medicalmint')
 m.box((-.075,.074,.027),(.066,.005,.008),'label')
 roundbox(m,(.09,-.031,.011),(.145,.103,.018),'pin',d)
 n=ns(d)//2;N=8 if d<2 else 4 if d==2 else 2
 for j in range(N):
  x=.09+(j%4-1.5)*.030;y=-.031+(j//4-.4)*.043
  m.ell((x,y,.023),(.011,.014,.007),'medicalwhite',max(6,n),[6,5,4,3][d])
 return main(m)
def vial(p,d):
 m=Mesh();# Generic closed medication vial tray, no filling/dosing/handling instructions.
 roundbox(m,(0,0,.012),(.17,.14,.024),'tray',d)
 count=[8,6,4,2][d]
 for i in range(count):
  x=(i%3-1)*.046;y=(i//3-(math.ceil(count/3)-1)/2)*.038
  r=.016;H=.044
  cylinder(m,(x,y,.023),r,H*.63,'medicalblue' if 'medicalblue' in PAL else 'cellblue',d)
  cylinder(m,(x,y,.023+H*.63),r*.78,H*.20,'ivory',d);cylinder(m,(x,y,.023+H*.83),r*.84,.010,'silver',d)
  if d<3:band(m,(x,y,.032),r*1.01,.013,'medicalwhite',d)
 return main(m)
def reagent(p,d):
 m=Mesh();# Generically sealed test supply bottle rack, no reagent identity or process.
 m.box((0,0,.014),(.21,.16,.028),'gray')
 for x in (-.095,.095):m.box((x,0,.046),(.018,.16,.072),'gray')
 count=[6,6,4,2][d]
 for i in range(count):
  x=(i%3-1)*.057;y=(i//3-(math.ceil(count/3)-1)/2)*.069
  r=.024;H=.072 if i%2==0 else .057
  cylinder(m,(x,y,.029),r,H*.75,'reagentbrown',d)
  cylinder(m,(x,y,.029+H*.75),r*.66,H*.17,'amber',d);cylinder(m,(x,y,.029+H*.92),r*.80,.012,'black',d)
  band(m,(x,y,.039),r*1.01,.025,'medicalwhite',d)
 return main(m)
def copperfitting(p,d):
 m=Mesh()
 # Generic civilian decorative pipe fitting inventory, no plumbing sizing, pressure or assembly instruction.
 # Broad elbow shell silhouette, tee-like exterior stock, and one coupling ring.
 pts=[(-.13,-.06,.033),(-.13,.015,.033),(-.105,.063,.033),(-.058,.084,.033),(.015,.084,.033)]
 m.tube(pts,.027,'copper',ss(d))
 for xyz,axis in [((-.13,-.065,.033),'Y'),((.012,.084,.033),'X')]:
  cylinder(m,xyz,.032,.013,'brightcu',d,axis)
 m.tube([(.075,-.072,.034),(.075,.075,.034)],.025,'copper',ss(d))
 m.tube([(.075,0,.034),(.145,0,.034)],.024,'copper',ss(d))
 cylinder(m,(.150,0,.034),.029,.012,'brightcu',d,'X')
 annular(m,(.18,.068,.0),.032,.019,.032,'copper',d)
 return main(m)
def bearing(p,d):
 m=Mesh();# Decorative ring stock; no mechanical tolerance, load or operation claims.
 for i in range(4 if d<2 else 2):
  z=.011+i*.018;annular(m,(-.065,0,z),.057,.033,.014,'railgray',d)
 annular(m,(.071,.01,.0),.063,.037,.016,'steelbright',d)
 if d<2:
  band(m,(.071,.01,.017),.050,.004,'shade',d)
 return main(m)
def gear(p,d):
 m=Mesh()
 for i in range(3 if d<2 else 2):
  z=.012+i*.019;n=[32,20,12,8][d]
  # Stylized gear blank shape only; tooth rhythm non-functional/no actual gear dimensions.
  pts=[]
  for j in range(n):
   a=2*pi*j/n;r=.063*(1.0 if j%2==0 else .88);pts.append((-.06+r*cos(a),r*sin(a),z))
  A=m.ring(pts,'laminate');B=m.ring([(x,y,zz+.016) for x,y,zz in pts],'steelbright')
  C=loop(m,(-.06,0,z+.016),.022,.022,'shade',n);D=loop(m,(-.06,0,z),.022,.022,'shade',n)
  m.bridge(A,B);m.bridge(B,C);m.bridge(C,D);m.bridge(D,A)
 # Smooth spare blank beside visible toothed-disc stock.
 annular(m,(.079,0,.009),.055,.025,.022,'metal',d)
 return main(m)
def heatsink(p,d):
 m=Mesh()
 # Inert decorative finned aluminium blank-like stock; no thermal dimensions or design.
 roundbox(m,(0,0,.011),(.195,.16,.022),'steelbright',d)
 count=[10,7,4,3][d]
 for i in range(count):
  x=-.078+.156*i/max(1,count-1);m.box((x,0,.055),(.011,.145,.078),'railgray')
 if d<2:
  for y in (-.07,.07):m.box((0,y,.022),(.18,.010,.015),'steelbright')
 return main(m)
def busbar(p,d):
 m=Mesh()
 # Flat copper strip stock, no voltages, wiring or functional circuit.
 for j in range(4 if d<2 else 2):
  y=-.052+.035*j;z=.013+j*.008
  roundbox(m,(0,y,z),(.23,.028,.009),'copper',d)
  if d<3:
   for x in (-.091,.091):cylinder(m,(x,y,z+.006),.004,.002,'shade',d)
 return main(m)
def composite(p,d):
 m=Mesh()
 # Manufactured layered exterior panel-stock stack, visually exposed strata, no structural values.
 for i in range(3 if d<2 else 2):
  z=.034+i*.042
  roundbox(m,(.012*i,0,z),(.48,.32,.036),'laminate',d)
  # visible colored strip near edge represents composite-layer appearance, not material recipe.
  m.box((.012*i,.157,z),(.45,.006,.014),'panelblue')
  m.box((.012*i,-.157,z),(.45,.006,.014),'panelblue')
 top=.034+(2 if d<2 else 1)*.042+.024
 if d<3:
  for x in (-.16,.16):m.tube([(x,-.137,top),(x,.137,top)],.006,'gray',ss(d),.55)
 for x in (-.18,.18):m.box((x,0,.011),(.06,.35,.022),'wood')
 return main(m)
def fastener(p,d):
 m=Mesh();roundbox(m,(0,0,.009),(.20,.16,.018),'tray',d)
 N=5 if d<2 else 3 if d==2 else 2
 # Generic decorative stock tray of fasteners; no exact thread, size or mechanical claims.
 for i in range(N):
  x=-.065+.13*i/max(1,N-1)
  cylinder(m,(x,-.048,.022),.007,.041,'copper',d,'Y')
  m.box((x,-.055,.023),(.016,.013,.014),'brightcu')
 for j in range(3 if d<2 else 2):
  x=-.056+j*.054;annular(m,(x,.042,.020),.013,.006,.009,'copper',d)
 if d<2:
  for j in range(3):annular(m,(-.056+j*.054,.075,.019),.010,.005,.003,'brightcu',d)
 return main(m)
kindmap={18:('polymer',None),19:('void',None),20:('xeno',None),21:('rubber',None),22:('jug',None),23:('antiseptic',None),24:('blister',None),25:('vial',None),26:('reagent',None),27:('copperfitting',None),28:('bearing',None),29:('gear',None),30:('sink',None),31:('busbar',None),32:('composite',None),33:('fastener',None)}
builders={'polymer':polymer,'void':voidglass,'xeno':xenofiber,'rubber':rubber,'jug':jug,'antiseptic':antiseptic,'blister':blister,'vial':vial,'reagent':reagent,'copperfitting':copperfitting,'bearing':bearing,'gear':gear,'sink':heatsink,'busbar':busbar,'composite':composite,'fastener':fastener}
catalog=json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'advanced_extra_catalog.json')))
args=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else ['18','26'];lo,hi=map(int,args);tag=f'{lo:03d}_{hi:03d}';specs=[]
for c in catalog:
 i=int(c['id'].split('-')[1])
 if lo<=i<=hi:
  kind,param=kindmap[i];specs.append((i,c['name'],kind,param))
render_pack(specs,builders,'Advanced civilian material and support prop stock',tag,'Advanced_Civilian_Stock_'+tag,os.path.join(os.path.dirname(os.path.abspath(__file__)),'batch_'+tag))
