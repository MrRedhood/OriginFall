import sys,os
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from wearable_mesh_common import *
from render_wearables import render_pack
# Standalone original garment silhouettes: unrigged, open shell, no mannequin.
def loop(m,z,rx,ry,c,n,pleat=0,cx=0,cy=0):
 return m.ring([(cx+rx*cos(2*pi*j/n)*(1+pleat*sin(2*pi*j/n*6)),cy+ry*sin(2*pi*j/n)*(1+pleat*sin(2*pi*j/n*6)),z+.005*sin(2*pi*j/n*4)) for j in range(n)],c,.03)
def basic_torso(p,d):
 n=[32,18,12,8][d];sides=[10,6,5,4][d]
 m=Mesh();C=p.get('c','linen');trim=p.get('trim',C);L=p.get('length',.74);W=p.get('width',.43);depth=p.get('depth',.25);fl=p.get('flare',1.05)
 # hem to waist, chest, shoulder and neck ring.
 hs=[(0,W*.50*fl,depth*.49,.045),(.16*L,W*.49,depth*.49,.045),(.53*L,W*.43,depth*.46,.05),(.78*L,W*.51,depth*.51,.025),(.94*L,W*.49,depth*.38,.015),(L,W*.20,depth*.29,0)]
 if d>=2:hs=[hs[i] for i in (0,2,4,5)]
 rings=[loop(m,z,rx,ry,trim if k in (0,len(hs)-1) else C,n,pl) for k,(z,rx,ry,pl) in enumerate(hs)]
 for a,b in zip(rings,rings[1:]):m.bridge(a,b)
 # Shallow open hem and neckline, do not instantiate underlying NPC body.
 rim=loop(m,L-.018,W*.17,depth*.23,'shade',n);m.bridge(rings[-1],rim);bottom=loop(m,.035,W*.46*fl,depth*.44,'shade',n);m.bridge(bottom,rings[0])
 if p.get('sleeves',0):
  sl=p['sleeves'];r=p.get('sleeve_radius',.077)
  for side in (-1,1):
   pts=[Vector((side*W*.41,0,L*.84)),Vector((side*(W*.62+sl*.21),0,L*.74-sl*.20)),Vector((side*(W*.68+sl*.25),0,L*.75-sl*.80))]
   if d>=2:pts=[pts[0],pts[-1]]
   sleeve=[]
   for j,o in enumerate(pts):
    D=(pts[-1]-pts[0]).normalized();X=Vector((0,1,0));Y=X.cross(D).normalized();R=r*(1-j/(len(pts)-1)*.25)
    sleeve.append(m.ring([o+R*(cos(2*pi*k/sides)*X+sin(2*pi*k/sides)*Y) for k in range(sides)],trim if j==len(pts)-1 else C))
   for a,b in zip(sleeve,sleeve[1:]):m.bridge(a,b)
   o=pts[-1];inner=m.ring([o+r*.56*(cos(2*pi*k/sides)*X+sin(2*pi*k/sides)*Y) for k in range(sides)],'shade');m.bridge(sleeve[-1],inner)
 if p.get('front',False) and d<3:
  # shirt/coat seam, alternative closure detailing and pockets are visual only.
  front=depth*.49
  m.box((0,front+.003,L*.52),(.018,.009,L*.86),trim)
  if d<2:
   for k in range(4):m.ell((.016,front+.012,L*(.20+k*.16)),(.006,.004,.006),p.get('buttons','metal'),6,4)
 if p.get('pockets') and d<2:
  for side in [-1,1]:m.box((side*W*.23,depth*.47,L*.26),(W*.23,.021,L*.14),trim)
 if p.get('collar') and d<2:
  for side in [-1,1]:
   m.tube([(side*W*.09,.06,L*.998),(side*W*.19,depth*.4,L*.94),(side*W*.08,depth*.46,L*.86)],W*.026,trim,sides,.45)
 if p.get('hood'):
  # Hollow hood with open forward face, not a sculpted mannequin head.
  hz=L+.10
  rr=[]
  for yy,rx,rz in [(-.112,.023,.035),(-.071,.10,.12),(-.002,.117,.137),(.073,.096,.112),(.070,.079,.091)]:
   rr.append(m.ring([(rx*cos(2*pi*j/n),yy,hz+rz*sin(2*pi*j/n)) for j in range(n)],trim if yy==.073 else C))
  for a,b in zip(rr,rr[1:]):m.bridge(a,b)
  m.cap(rr[0],(0,-.125,hz),C,True)
  A=m.ring([(.068*cos(2*pi*j/n),-.02,hz+.078*sin(2*pi*j/n)) for j in range(n)],'shade');m.bridge(rr[-1],A);m.cap(A,(0,-.06,hz),'shade')
 if p.get('belt') and d<2:
  A=loop(m,L*.52,W*.45,depth*.49,trim,n);B=loop(m,L*.55,W*.45,depth*.49,trim,n);m.bridge(A,B)
 if p.get('reflective'):
  # contrasting bands represent visibility art; no measured protection.
  for z in (L*.24,L*.32):
   A=loop(m,z,W*.49,depth*.51,'silver',n);B=loop(m,z+.034,W*.49,depth*.51,'silver',n);m.bridge(A,B)
  for side in (-1,1):
   m.tube([(side*W*.27,depth*.50,L*.32),(side*W*.29,depth*.49,L*.60),(side*W*.29,depth*.39,L*.91)],.018,'silver',5,.5)
 return m
def torso(p,d):return [('MAIN',basic_torso(p,d),0)]
def socks(p,d):
 L,W,H,C,lining=p;spec=S(L,W,.004,'sock',H,C,C,'none',shaftwidth=.90,lining=lining,collar=lining,opening=.22)
 gap=W*.63;return [('L',shoe(spec,d),-gap),('R',shoe(spec,d),gap)]
def belt(p,d):
 C,utility=p;m=Mesh();n=[36,20,12,8][d];w=.066 if utility else .038
 A=loop(m,0,.166,.112,C,n);B=loop(m,w,.166,.112,C,n);C1=loop(m,w,.156,.103,'shade',n);D=loop(m,0,.156,.103,'shade',n)
 for a,b in [(A,B),(B,C1),(C1,D),(D,A)]:m.bridge(a,b)
 m.box((0,.117,w*.5),(.065,.023,w*.92),'metal');m.box((0,.131,w*.5),(.044,.008,w*.63),'shade');m.box((0,.137,w*.5),(.008,.006,w*.56),'metal')
 if utility:
  for side in (-1,1):
   m.box((side*.12,.079,-.009),(.10,.05,.13),'olive');m.box((side*.12,.109,.04),(.10,.018,.04),'canvas')
  if d<2:m.box((.17,-.02,0),(.047,.04,.12),'gray')
 return [('MAIN',m,0)]
def glove(p,d):
 C,cuff,kind=p;m=Mesh();n=[18,12,8,6][d];l=[7,5,4,3][d]
 if kind=='mitten':
  m.ell((0,0,.102),(.050,.026,.088),C,n,l);m.ell((-.043,0,.085),(.020,.022,.047),C,n,l)
 else:
  m.ell((0,0,.085),(.048,.024,.064),C,n,l)
  for j,x in enumerate([-.033,-.011,.012,.034]):
   length=[.073,.098,.094,.075][j]
   m.ell((x,0,.128+length*.47),(.013,.016,length*.57),C,n,l)
  m.ell((-.048,.005,.073),(.022,.019,.043),C,n,l)
 if d==0:
  for x in [-.025,0,.025]:m.tube([(x,.022,.065),(x,.026,.102),(x,.02,.135)],.0018,'stitch',5)
 A=loop(m,-cuff,.051,.027,'gray' if cuff>.09 else C,n);B=loop(m,.043,.043,.025,C,n);m.bridge(A,B)
 inn=loop(m,-cuff+.005,.044,.023,'shade',n);m.bridge(inn,A)
 # clone geometry by building twice; right mirror.
 m2=Mesh();m2.v=list(m.v);m2.f=list(m.f);m2.c=list(m.c)
 return [('L',m,-.078),('R',m2,.078)]
def sari(p,d):
 # Traditional draped waist/skirt shell with asymmetric shoulder pallu; art not cloth simulation.
 C,trim=p;m=Mesh();n=[40,24,14,10][d]
 rings=[loop(m,0,.33,.25,trim,n,.08),loop(m,.10,.31,.24,C,n,.08),loop(m,.50,.24,.16,C,n,.10),loop(m,.88,.16,.12,C,n,.09),loop(m,.94,.155,.11,trim,n)]
 if d>=2:rings=[rings[j] for j in (0,2,4)]
 for a,b in zip(rings,rings[1:]):m.bridge(a,b)
 bod=basic_torso({'c':C,'trim':trim,'length':.48,'width':.35,'depth':.20,'sleeves':.13},d)
 base=len(m.v);m.v.extend((x,y,z+.86) for x,y,z in bod.v);m.c.extend(bod.c);m.f.extend(tuple(base+j for j in f) for f in bod.f)
 # wide ribbon from hip across front chest to shoulder, trailing behind.
 points=[(-.17,.13,.87),(-.10,.17,1.02),(.02,.145,1.15),(.13,.09,1.32),(.16,-.035,1.34),(.20,-.095,1.15),(.18,-.12,.86)]
 width=.17
 A=[];B=[]
 for j,(x,y,z) in enumerate(points):
  A.append(m.vtx((x-width*.5,y,z-.026),trim));B.append(m.vtx((x+width*.5,y,z+.026),C))
 for i in range(len(A)-1):m.quad(A[i],A[i+1],B[i+1],B[i])
 return [('MAIN',m,0)]
def dhoti(p,d):
 C,trim=p;m=Mesh();n=[24,16,10,8][d]
 A=loop(m,.79,.18,.125,trim,n,.03);B=loop(m,.72,.21,.14,C,n,.10);m.bridge(B,A)
 for side in [-1,1]:
  rings=[loop(m,.05,.16,.12,trim,n,.18,cx=side*.12),loop(m,.35,.20,.15,C,n,.14,cx=side*.10),loop(m,.61,.16,.14,C,n,.10,cx=side*.08),loop(m,.75,.10,.095,C,n,.03,cx=side*.07)]
  for a,b in zip(rings,rings[1:]):m.bridge(a,b)
 return [('MAIN',m,0)]
def salwar(p,d):
 m=basic_torso({'c':'violet','trim':'gold','length':.83,'width':.40,'depth':.24,'flare':1.18,'sleeves':.39,'front':True},d)
 m.v=[(x,y,z+.58) for x,y,z in m.v];n=[24,16,10,8][d]
 for side in [-1,1]:
  R=[loop(m,0,.076,.07,'gold',n,.10,cx=side*.11),loop(m,.25,.145,.12,'silk',n,.10,cx=side*.10),loop(m,.50,.14,.11,'silk',n,.11,cx=side*.09),loop(m,.70,.09,.086,'silk',n,cx=side*.08)]
  for a,b in zip(R,R[1:]):m.bridge(a,b)
 return [('MAIN',m,0)]
def scarf(p,d):
 C,trim=p;m=Mesh();n=[24,16,10,8][d]
 # Drape wraps around a hollow neck and two freely hanging ends.
 A=loop(m,.60,.125,.09,trim,n,.08);B=loop(m,.49,.15,.12,C,n,.10);m.bridge(B,A)
 for side in [-1,1]:
  pts=[]
  for k in range(6 if d<2 else 3):
   t=k/(5 if d<2 else 2);x=side*(.105+.045*t);y=.065+.01*sin(t*pi*3);z=.49-.49*t
   pts.append([m.vtx((x-.06,y,z+.015*sin(t*10)),trim),m.vtx((x+.06,y+.02*cos(t*5),z),C)])
  for a,b in zip(pts,pts[1:]):m.quad(a[0],b[0],b[1],a[1])
 return [('MAIN',m,0)]
def hat(p,d):
 kind,C,trim=p;m=Mesh();n=[36,24,16,10][d]
 if kind=='turban':
  layers=[(.0,.105,.088),(.033,.128,.108),(.071,.135,.112),(.11,.128,.105),(.15,.108,.085),(.17,.073,.063)]
  if d>=2:layers=[layers[j] for j in (0,2,4,5)]
  rings=[loop(m,z,x,y,C,n,.02) for z,x,y in layers]
  for a,b in zip(rings,rings[1:]):m.bridge(a,b)
  m.cap(rings[-1],(0,0,.182),C)
  if d<2:
   for z,rx,ry in layers[1:-1]:m.tube([(rx*cos(2*pi*j/n),ry*sin(2*pi*j/n),z+.016*sin(2*pi*j/n)) for j in range(n)]+[(rx,0,z)],.006,trim,4)
  return [('MAIN',m,0)]
 W,depth,H=(.235,.215,.115) if kind=='straw' else ((.185,.17,.12) if kind=='leather' else (.14,.135,.125))
 # wide shade brim or compact hard hat brow.
 inner=loop(m,0,.102,.084,'shade',n);outer=loop(m,.006,W,depth,C,n,.015)
 bottom=loop(m,-.006,W*.99,depth*.99,trim,n,.015);m.bridge(inner,outer);m.bridge(outer,bottom)
 crown=[loop(m,.015,.107,.09,trim,n),loop(m,H*.30,.109,.095,C,n),loop(m,H*.78,.088,.078,C,n),loop(m,H,.046,.035,C,n)]
 if d>=2:crown=[crown[0],crown[2],crown[3]]
 for a,b in zip(crown,crown[1:]):m.bridge(a,b)
 m.cap(crown[-1],(0,0,H+.008),C)
 if d<2 and kind=='hard':
  for x in [-.035,0,.035]:m.tube([(x,.092,.06),(x,.03,H),(x,-.07,.083)],.007,trim,5)
 if d<2 and kind=='straw':
  for t in range(1,4):
   z=.01+t*.015;R=.107
   m.tube([(R*cos(2*pi*j/n),R*.85*sin(2*pi*j/n),z) for j in range(n)]+[(R,0,z)],.0025,trim,4)
 return [('MAIN',m,0)]
def poncho(p,d):
 C=p;m=Mesh();n=[36,22,14,10][d]
 rings=[loop(m,0,.50,.34,C,n,.11),loop(m,.37,.38,.26,C,n,.12),loop(m,.68,.23,.15,C,n,.05),loop(m,.79,.10,.08,'navy',n)]
 for a,b in zip(rings,rings[1:]):m.bridge(a,b)
 inner=loop(m,.775,.08,.06,'shade',n);m.bridge(rings[-1],inner)
 if d<2:m.tube([(0,.16,.67),(0,.22,.37),(0,.32,.01)],.007,'navy',5,.4)
 return [('MAIN',m,0)]
def apron(p,d):
 C=p;m=Mesh();n=[24,16,10,8][d]
 # Frontal panel, lower flared skirt, chest bib and loop.
 R=[]
 for z,width,y in [(0,.25,.08),(.18,.24,.09),(.49,.20,.10),(.60,.15,.08),(.86,.10,.06)]:
  R.append([m.vtx((width*(-1+2*j/(n//2-1)),y+.04*sin(pi*j/(n//2-1)),z),C) for j in range(n//2)])
 for a,b in zip(R,R[1:]):
  for j in range(len(a)-1):m.quad(a[j],a[j+1],b[j+1],b[j])
 m.tube([(-.10,.06,.86),(-.09,-.02,1.02),(0,-.08,1.06),(.09,-.02,1.02),(.10,.06,.86)],.016,'tan',6,.5)
 if d<2:
  for side in [-1,1]:m.box((side*.10,.13,.35),(.14,.038,.18),'leather')
  m.tube([(-.21,.08,.49),(-.12,-.13,.50),(0,-.16,.50),(.12,-.13,.50),(.21,.08,.49)],.015,'tan',5,.5)
 return [('MAIN',m,0)]
def goggles(p,d):
 m=Mesh();n=[24,16,10,8][d]
 for side in [-1,1]:
  cx=side*.052;A=m.ring([(cx+.051*cos(2*pi*j/n),.035,.027*sin(2*pi*j/n)) for j in range(n)],'black');B=m.ring([(cx+.043*cos(2*pi*j/n),.046,.020*sin(2*pi*j/n)) for j in range(n)],'gray')
  m.bridge(A,B);m.cap(B,(cx,.049,0),(.29,.43,.47),True)
 m.tube([(-.013,.035,.002),(0,.033,.012),(.013,.035,.002)],.010,'black',5)
 m.tube([(-.10,.025,0),(-.09,-.084,0),(0,-.11,0),(.09,-.084,0),(.10,.025,0)],.014,'black',6,.55)
 return [('MAIN',m,0)]
def respirator(p,d):
 m=Mesh();n=[24,16,10,8][d]
 m.ell((0,.04,.0),(.094,.057,.081),'gray',n,6 if d<2 else 4)
 for side in [-1,1]:
  m.ell((side*.058,.084,-.027),(.033,.026,.032),'white',n,5 if d<2 else 3)
 m.tube([(-.09,.02,0),(-.08,-.09,0),(0,-.11,.02),(.08,-.09,0),(.09,.02,0)],.013,'black',6,.55)
 if d<2:m.box((0,.10,.005),(.042,.008,.025),'black')
 return [('MAIN',m,0)]
def bag(p,d):
 kind,C,trim=p;m=Mesh();n=[28,18,12,8][d]
 W,D,H=(.29,.17,.43) if kind=='backpack' else (.33,.12,.28)
 rings=[loop(m,0,W*.46,D*.47,trim,n,.025),loop(m,.04,W*.50,D*.50,C,n,.035),loop(m,H*.83,W*.52,D*.49,C,n,.04),loop(m,H,W*.41,D*.39,trim,n,.02)]
 for a,b in zip(rings,rings[1:]):m.bridge(a,b)
 m.cap(rings[0],(0,0,0),C,True);m.cap(rings[-1],(0,0,H+.015),C)
 if kind=='backpack':
  m.ell((0,D*.48,H*.40),(W*.39,.046,H*.26),trim,n,6 if d<2 else 4)
  for side in [-1,1]:
   x=side*.08;m.tube([(x,-D*.39,H*.92),(x,-D*.73,H*.66),(x,-D*.72,H*.27),(x,-D*.37,H*.08)],.021,'black',6,.65)
  m.tube([(-.05,-.01,H),(0,-.02,H+.055),(.05,-.01,H)],.012,'black',6,.6)
 else:
  m.box((0,D*.47,H*.76),(W*.86,.025,H*.32),trim);m.box((0,D*.64,H*.61),(.034,.012,.055),'metal')
  m.tube([(-W*.45,0,H*.86),(-W*.60,0,H*2.0),(0,0,H*2.45),(W*.60,0,H*2.0),(W*.45,0,H*.86)],.016,'tan',6,.55)
 return [('MAIN',m,0)]
# IDs correspond to exact rows; near-identical material-only alternatives intentionally left pending/reuse.
specs=[
(41,'Cotton socks','socks',(.25,.083,.105,'cream','linen')),
(42,'Wool thermal socks','socks',(.26,.092,.24,'gray','fur')),
(43,'Silk stockings','socks',(.25,.08,.60,'silk','silk')),
# compression work socks same profile as longer sock; leave as variant pending fit.
(45,'Leather belt','belt',('leather',False)),
(46,'Canvas utility belt','belt',('canvas',True)),
(47,'Leather work gloves','glove',('leather',.055,'glove')),
(48,'Heat-resistant forge gloves','glove',('gray',.15,'glove')),
(49,'Cold-weather mittens','glove',('cream',.08,'mitten')),
(50,'Waterproof raincoat','torso',{'c':'orange','trim':'navy','length':1.02,'flare':1.2,'sleeves':.52,'front':True,'hood':True,'pockets':True}),
(51,'Wool winter coat','torso',{'c':'gray','trim':'black','length':.89,'flare':1.1,'sleeves':.46,'sleeve_radius':.09,'front':True,'collar':True,'pockets':True,'belt':True}),
(52,'Cotton tunic','torso',{'c':'cream','trim':'linen','length':.75,'flare':1.16,'sleeves':.21,'sleeve_radius':.072}),
(53,'Linen shirt','torso',{'c':'linen','trim':'cream','length':.55,'flare':.97,'sleeves':.42,'sleeve_radius':.063,'front':True,'collar':True}),
(54,'Silk kurta','torso',{'c':'silk','trim':'gold','length':.96,'flare':1.15,'sleeves':.45,'sleeve_radius':.069,'front':True,'collar':True}),
(55,'Cotton saree','sari',('red','cream')),
# silk saree material alternative does not earn separate mesh absent distinct drape.
(57,'Dhoti garment','dhoti',('cream','gold')),
(58,'Salwar kameez set','salwar',None),
(59,'Headscarf and shawl','scarf',('sand','red')),
(60,'Turban wrap','hat',('turban','orange','sand')),
(61,'Straw sunhat','hat',('straw','grasslight','grass')),
(62,'Leather brimmed hat','hat',('leather','leather','tan')),
(63,'Rain poncho','poncho','green'),
(64,'Apron and tool pockets','apron','tan'),
(65,'High-visibility vest','torso',{'c':'orange','trim':'cream','length':.59,'flare':1.01,'sleeves':0,'front':True,'pockets':True,'reflective':True}),
(66,'Protective hard hat','hat',('hard','orange','gray')),
(67,'Protective goggles','goggles',None),
(68,'Respirator face mask','respirator',None),
(69,'Backpack and shoulder straps','bag',('backpack','olive','canvas')),
(70,'Leather satchel','bag',('satchel','tan','leather'))]
# helper S mirrors exact footwear builder signature.
def S(L,W,sole,upper,h,C,S,closure,**kw):return (L,W,sole,upper,h,C,S,closure,kw)
builders={'socks':socks,'belt':belt,'glove':glove,'torso':torso,'sari':sari,'dhoti':dhoti,'salwar':salwar,'scarf':scarf,'hat':hat,'poncho':poncho,'apron':apron,'goggles':goggles,'respirator':respirator,'bag':bag}
args=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else ['41','50']
start,end=map(int,args);tag=f'{start:03d}_{end:03d}'
render_pack([a for a in specs if start<=a[0]<=end],builders,'Other wearable clothing and accessories',tag,'Priority_Apparel_'+tag,os.path.join(os.path.dirname(os.path.abspath(__file__)),'batch_'+tag))
