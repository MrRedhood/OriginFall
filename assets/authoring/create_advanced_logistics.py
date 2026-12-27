import sys,os,json,math,random
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from advanced_stock_shapes import *
from render_logistics import render_pack
PAL.update({'palletwood':(.42,.28,.15),'palletdark':(.24,.15,.08),'cargo_green':(.10,.20,.17),'cargo_blue':(.09,.19,.31),'cargo_rust':(.44,.15,.059),'carton':(.54,.36,.19),'tape':(.69,.56,.35),'cargo_black':(.055,.061,.067),'harness':(.19,.24,.27),'harnesspad':(.06,.075,.085),'screen':(.035,.088,.12),'silverstock':(.59,.62,.60),'futurepanel':(.18,.32,.36),'packing':(.64,.66,.58)})
def pallet_piece(m,center,d,scale=1):
 x,y,z=center;W=1.13*scale;D=.84*scale
 # Decorative stacked exterior timber stock; no actual freight load/rating data.
 N=[7,6,4,3][d]
 for i in range(N):
  yy=y-D*.43+D*.86*i/max(1,N-1);m.box((x,yy,z+.105*scale),(W,D*.115,.040*scale),'palletwood')
 for xx in (-W*.39,0,W*.39):
  m.box((x+xx,y,z+.045*scale),(.115*scale,D*.96,.07*scale),'palletdark')
 for yy in (-D*.33,D*.33):m.box((x,y+yy,z+.016*scale),(W,.10*scale,.032*scale),'palletwood')
def pallet(p,d):
 m=Mesh()
 for k in range(4 if d<2 else 3 if d==2 else 2):pallet_piece(m,(.012*k,0,.12*k),d)
 if d==0:
  # superficial wear marks on top slats.
  for j in range(5):
   y=-.32+j*.16;m.tube([(-.51,y,.48),(-.45,y,.48)],.004,'palletdark',4,.4)
 return main(m)
def open_tote(m,center,size,c,d):
 x,y,z=center;W,D,H=size
 m.box((x,y,z+.022*H),(W*.88,D*.88,.044*H),c)
 # Sloping open walls. Four panels with outward lip, static stackable package silhouette.
 n=4 if d<3 else 3
 for side in (-1,1):
  # use thin closed wall panels for readability at scene distance.
  m.box((x+side*W*.465,y,z+H*.5),(.045*W,D,H),c)
  m.box((x,y+side*D*.465,z+H*.5),(W,.045*D,H),c)
  m.box((x+side*W*.47,y,z+H*.99),(.07*W,D*1.03,.055*H),'railgray')
  m.box((x,y+side*D*.47,z+H*.99),(W*1.03,.07*D,.055*H),'railgray')
 if d<2:
  for side in (-1,1):
   for i in range(4):
    xx=x-W*.33+W*.66*i/3;m.box((xx,y+side*D*.493,z+H*.44),(.018*W,.02*D,H*.74),'tray')
  for side in (-1,1):m.box((x+side*W*.49,y,z+H*.76),(.016*W,D*.37,H*.14),'shade')
def tote(p,d):
 m=Mesh()
 # One open tote plus nested stack, visible sorting inventory, not duplicate closed crate.
 open_tote(m,(-.32,0,0),(.49,.36,.20),'cargo_blue',d)
 for k in range(3 if d<2 else 2 if d==2 else 1):open_tote(m,(.29,0,.095*k),(.48,.36,.18),'cargo_green',d)
 return main(m)
def rigid_crate(m,center,size,c,d):
 x,y,z=center;W,D,H=size
 roundbox(m,(x,y,z+H*.45),(W,D,H*.90),c,d)
 roundbox(m,(x,y,z+H*.94),(W*1.02,D*1.02,H*.12),'railgray',d)
 # Closed rugged reusable stock shell, not engineering or load validation.
 for side in (-1,1):
  m.box((x+side*W*.30,y+D*.51,z+H*.87),(.10*W,.035*D,.18*H),'metal')
  m.box((x+side*W*.5,y,z+H*.48),(.035*W,D*.31,.12*H),'shade')
 if d<2:
  for side in (-1,1):
   for j in range(3):
    yy=y-D*.31+D*.62*j/2;m.tube([(x+side*W*.48,yy,z+H*.11),(x+side*W*.50,yy,z+H*.79)],W*.012,'cargo_black',ss(d),.6)
def crate(p,d):
 m=Mesh();rigid_crate(m,(0,0,0),(.60,.44,.40),'cargo_green',d)
 return main(m)
def container(p,d):
 m=Mesh()
 # Unbranded closed corrugated dry-cargo shell only; exterior loading prop, no refrigerated machinery.
 W=2.35;L=5.80;H=2.41
 m.box((0,0,H*.5),(W,L,H),'cargo_rust')
 for x in (-W*.48,W*.48):
  for z in (.095,H-.095):m.box((x,0,z),(.13,L+.07,.15),'cargo_black')
 for y in (-L*.49,L*.49):
  for x in (-W*.48,W*.48):m.box((x,y,H*.5),(.15,.15,H+.02),'cargo_black')
 # Visible corrugation lines simplified at distance.
 n=[26,18,10,5][d]
 for side in (-1,1):
  for j in range(n):
   y=-L*.44+L*.88*j/max(1,n-1)
   m.box((side*W*.506,y,H*.50),(.07,.07,H*.86),'cargo_rust')
 # Closed twin cargo doors, exterior locking-like graphic bars not functional hardware.
 for x in (-W*.245,W*.245):
  m.box((x,-L*.508,H*.50),(W*.475,.071,H*.87),'cargo_rust')
  if d<3:
   for z in (.30,H-.30):m.box((x,-L*.553,z),(W*.40,.07,.065),'railgray')
  if d<2:m.tube([(x,-L*.56,.22),(x,-L*.56,H-.22)],.028,'metal',ss(d))
 for x in (-W*.46,W*.46):
  for y in (-L*.47,L*.47):m.box((x,y,.04),(.20,.21,.08),'gray')
 return main(m)
def cartons(p,d):
 m=Mesh();# Distinct visible cartons on a shallow outer load platform.
 m.box((0,0,.055),(.82,.65,.11),'palletdark')
 boxes=[(-.23,-.20,.11,.32,.28,.28),(.13,-.19,.11,.32,.27,.26),(-.22,.14,.11,.35,.27,.29),(.15,.13,.11,.30,.27,.31),(-.10,-.035,.40,.38,.31,.26)]
 if d>=3:boxes=[boxes[0],boxes[2],boxes[-1]]
 for x,y,z,W,D,H in boxes:
  m.box((x,y,z+H*.5),(W,D,H),'carton')
  m.box((x,y,z+H+.004),(W*.22,D,.008),'tape')
  if d<2:m.box((x,y-D*.505,z+H*.60),(W*.39,.007,H*.23),'label')
 return main(m)
def trolley(p,d):
 m=Mesh();W=.68;D=.52;H=1.12
 m.box((0,0,.095),(W,D,.07),'tray')
 for side in (-1,1):
  for y in (-D*.45,D*.45):
   x=side*W*.45;m.tube([(x,y,.12),(x,y,H)],.024,'metal',ss(d));m.ell((x,y,.051),(.049,.030,.049),'black',ns(d),[6,5,4,3][d])
 # Tall mesh sides on rolling cage, open front frame, static no wheel/door function.
 for side in (-1,1):
  x=side*W*.45
  for z in (.15,.40,.66,.90,H):
   if d>=3 and z not in (.15,.66,H):continue
   m.tube([(x,-D*.45,z),(x,D*.45,z)],.010,'metal',ss(d))
  for j in range(4 if d<2 else 2):
   y=-D*.32+D*.64*j/max(1,(4 if d<2 else 2)-1);m.tube([(x,y,.15),(x,y,H)],.008,'metal',ss(d))
 for z in (.15,.40,.66,.90,H):
  if d>=3 and z not in (.15,.66,H):continue
  m.tube([(-W*.45,D*.45,z),(W*.45,D*.45,z)],.010,'metal',ss(d))
 if d<2:
  for j in range(3):
   x=-W*.31+W*.62*j/2;m.tube([(x,D*.45,.15),(x,D*.45,H)],.008,'metal',ss(d))
 m.tube([(-W*.45,-D*.47,H),(W*.45,-D*.47,H)],.025,'cargo_blue',ss(d),.65)
 return main(m)
def cooler(p,d):
 m=Mesh();# Portable closed parcel cold-chain carrier, no thermal performance claim.
 roundbox(m,(0,0,.12),(.42,.31,.24),'ivory',d)
 roundbox(m,(0,0,.258),(.44,.32,.045),'cargo_blue',d)
 m.tube([(-.12,0,.285),(-.134,0,.335),(0,0,.365),(.134,0,.335),(.12,0,.285)],.016,'cargo_black',ss(d),.70)
 for x in (-.10,.10):m.box((x,-.17,.233),(.046,.022,.056),'metal')
 if d<2:m.box((0,-.16,.118),(.16,.009,.075),'label')
 return main(m)
def liquid_tote(p,d):
 m=Mesh()
 # Sealed generic bulk liquid vessel appearance; no chemical containment, flow, vent or pressure engineering.
 W=.80;D=.73;H=.88
 roundbox(m,(0,0,H*.5+.06),(W*.91,D*.91,H),'ivory',d)
 roundbox(m,(0,0,H+.055),(.19,.18,.055),'gray',d)
 m.box((0,0,.035),(W+.05,D+.05,.070),'cargo_black')
 for x in (-W*.49,W*.49):
  for y in (-D*.49,D*.49):m.tube([(x,y,.075),(x,y,H+.05)],.023,'metal',ss(d))
 for z in (.12,.35,.62,H+.05):
  if d>=3 and z not in (.12,H+.05):continue
  for x in (-W*.49,W*.49):m.tube([(x,-D*.49,z),(x,D*.49,z)],.011,'metal',ss(d))
  for y in (-D*.49,D*.49):m.tube([(-W*.49,y,z),(W*.49,y,z)],.011,'metal',ss(d))
 if d<2:
  for x in (-W*.18,W*.18):
   for y in (-D*.49,D*.49):m.tube([(x,y,.10),(x,y,H+.02)],.009,'metal',ss(d))
  for y in (-D*.18,D*.18):
   for x in (-W*.49,W*.49):m.tube([(x,y,.10),(x,y,H+.02)],.009,'metal',ss(d))
 return main(m)
def exosuit(p,d):
 m=Mesh()
 # Fictional inert civilian worker-worn exterior frame. Deliberately no motors, actuators,
 # controls, joint engineering, lifting specifications, load paths or operational mechanism.
 # Open torso harness and broad shoulder padding, empty interior, no NPC.
 m.box((0,-.13,1.22),(.27,.105,.37),'harnesspad')
 for side in (-1,1):
  x=side*.165
  m.tube([(x,.105,1.11),(x,.08,1.37),(x,0,1.50),(x,-.13,1.42),(x,-.19,1.23)],.035,'harness',ss(d),.65)
  m.tube([(side*.19,-.06,.93),(side*.20,-.07,1.22),(side*.16,-.13,1.40)],.028,'railgray',ss(d))
  m.box((side*.18,.06,1.32),(.09,.075,.18),'harnesspad')
 # Decorative belt rim and two leg frame silhouettes, closed feature blocks only.
 n=ns(d);A=loop(m,(0,0,.86),.19,.12,'harnesspad',n);B=loop(m,(0,0,.925),.19,.12,'harnesspad',n);m.bridge(A,B)
 for side in (-1,1):
  x=side*.15
  m.tube([(x,0,.88),(side*.21,.005,.68),(side*.22,.015,.44),(side*.19,.015,.17)],.025,'harness',ss(d))
  m.tube([(side*.08,-.025,.87),(side*.09,-.03,.60),(side*.13,-.025,.40),(side*.12,-.02,.15)],.019,'metal',ss(d))
  m.ell((side*.22,.02,.46),(.052,.039,.056),'futurepanel',ns(d),[7,5,4,3][d])
  m.box((side*.19,.04,.25),(.095,.055,.15),'harnesspad')
  roundbox(m,(side*.15,.045,.06),(.15,.26,.07),'harness',d)
 if d<2:m.box((0,.116,.895),(.08,.025,.055),'futurepanel')
 return main(m)
def phone(p,d):
 m=Mesh();# Generic unbranded inert phone retail stock; no real UI, identifiers, tracking or connectivity.
 roundbox(m,(-.055,0,.022),(.075,.148,.016),'cargo_black',d)
 roundbox(m,(-.055,0,.031),(.064,.136,.003),'screen',d)
 # Generic non-text decorative display blocks only, no actual software functionality.
 if d<2:
  for i in range(3):
   x=-.078+.021*i
   for j in range(3):m.box((x,-.031+.022*j,.034),(.012,.012,.002),'panelblue' if (i+j)%2 else 'futurepanel')
  m.box((-.055,.050,.034),(.032,.004,.002),'label')
 # Spare closed retail carton stock.
 roundbox(m,(.059,.006,.023),(.095,.169,.046),'medicalwhite' if 'medicalwhite' in PAL else 'white',d)
 m.box((.059,.006,.048),(.057,.123,.004),'gray')
 if d<2:m.box((.06,-.05,.051),(.042,.012,.002),'label')
 return main(m)
def orbital_rack(p,d):
 m=Mesh()
 # Speculative static exterior freight staging prop, no actual restraint/load or pressure design.
 W=1.02;D=.82;H=1.06
 m.box((0,0,.042),(W,D,.084),'harness')
 for x in (-W*.47,W*.47):
  for y in (-D*.47,D*.47):m.tube([(x,y,.08),(x,y,H)],.032,'silverstock',ss(d))
 for z in (.10,.57,H):
  if d>=3 and z==.57:continue
  for x in (-W*.47,W*.47):m.tube([(x,-D*.47,z),(x,D*.47,z)],.023,'silverstock',ss(d))
  for y in (-D*.47,D*.47):m.tube([(-W*.47,y,z),(W*.47,y,z)],.023,'silverstock',ss(d))
 for j,z in enumerate((.11,.585)):
  roundbox(m,(0,0,z+.165),(.86,.65,.33),'ivory' if j==0 else 'futurepanel',d)
  for x in (-.30,.30):
   m.box((x,-.33,z+.16),(.10,.031,.25),'harness')
   if d<2:m.box((x,-.35,z+.16),(.06,.019,.045),'orange')
 return main(m)
def battery_pack(p,d):
 m=Mesh();# sealed removable civilian battery module visual only; no internals or electrical design.
 for i,(x,y) in enumerate([(-.125,0),(.125,.025)]):
  roundbox(m,(x,y,.075),(.22,.34,.15),'deepblue' if i==0 else 'harness',d)
  roundbox(m,(x,y,.159),(.225,.345,.032),'black',d)
  m.tube([(x-.065,y,.18),(x-.070,y,.215),(x+.070,y,.215),(x+.065,y,.18)],.014,'railgray',ss(d),.63)
  m.box((x,y-.173,.086),(.14,.008,.046),'label')
  if d<2:
   for yy in (-.10,.10):m.box((x,y+yy,.177),(.18,.020,.007),'orange')
 return main(m)
kindmap={34:('pallet',None),35:('tote',None),36:('crate',None),37:('container',None),38:('cartons',None),39:('trolley',None),40:('cooler',None),41:('liquid',None),42:('harness',None),43:('phone',None),44:('orbital',None),45:('battery',None)}
builders={'pallet':pallet,'tote':tote,'crate':crate,'container':container,'cartons':cartons,'trolley':trolley,'cooler':cooler,'liquid':liquid_tote,'harness':exosuit,'phone':phone,'orbital':orbital_rack,'battery':battery_pack}
catalog=json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'advanced_logistics_catalog.json')))
args=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else ['34','41'];lo,hi=map(int,args);tag=f'{lo:03d}_{hi:03d}';specs=[]
for c in catalog:
 i=int(c['id'].split('-')[1])
 if lo<=i<=hi:
  kind,param=kindmap[i];specs.append((i,c['name'],kind,param))
render_pack(specs,builders,'Advanced civilian logistics, equipment and support props',tag,'Advanced_Civilian_Stock_'+tag,os.path.join(os.path.dirname(os.path.abspath(__file__)),'batch_'+tag))
