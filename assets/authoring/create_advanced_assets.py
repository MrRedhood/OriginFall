import sys,os,json,math,random
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from advanced_mesh import *
from render_advanced import render_pack
# Civilian inert stock appearances, not electrical circuits, motor or protective engineering.
PAL.update({'rust':(.39,.12,.035),'goldtrim':(.62,.39,.10),'tealdark':(.035,.19,.21),'copper':(.54,.235,.09),'copperdark':(.32,.125,.052),'brightcu':(.73,.38,.16),'pcb':(.055,.20,.11),'pcbline':(.39,.44,.14),'chip':(.06,.065,.075),'pin':(.56,.58,.58),'wafer':(.18,.25,.44),'waferteal':(.12,.38,.42),'waferpurple':(.27,.19,.42),'cellblue':(.085,.14,.35),'railgray':(.37,.41,.43),'steelbright':(.61,.65,.66),'laminate':(.27,.30,.31),'tray':(.105,.12,.12),'fiber':(.56,.67,.69),'ivory':(.71,.69,.62),'label':(.57,.63,.59),'deepblue':(.04,.10,.22),'rubberdark':(.036,.04,.043),'goldpin':(.55,.38,.12),'panelblue':(.16,.29,.36),'shieldgray':(.35,.39,.40),'sealwhite':(.77,.76,.69)})
mat.node_tree.nodes.get('Principled BSDF').inputs['Roughness'].default_value=.60
def ns(d):return [36,14,10,6][d]
def ss(d):return [8,5,4,3][d]
def main(m):return [('MAIN',m,0)]
def loop(m,center,rx,ry,c,n,zaxis='Z',slope=0):
 x,y,z=center;pts=[]
 for j in range(n):
  a=2*pi*j/n
  if zaxis=='Z':q=(x+rx*cos(a),y+ry*sin(a),z+slope*sin(a))
  elif zaxis=='X':q=(x+slope*sin(a),y+rx*cos(a),z+ry*sin(a))
  else:q=(x+rx*cos(a),y+slope*sin(a),z+ry*sin(a))
  pts.append(q)
 return m.ring(pts,c,.035)
def cylinder(m,center,r,h,c,d,axis='Z',cap=True):
 x,y,z=center;v=[x,y,z];k='XYZ'.index(axis);w=list(v);w[k]+=h
 A=loop(m,v,r,r,c,ns(d),axis);B=loop(m,w,r,r,c,ns(d),axis);m.bridge(A,B)
 if cap:m.cap(A,v,c,True);m.cap(B,w,c)
 return A,B
def annular(m,center,outer,inner,h,c,d,axis='Z'):
 v=list(center);w=list(v);w['XYZ'.index(axis)]+=h;n=ns(d)
 A=loop(m,v,outer,outer,c,n,axis);B=loop(m,w,outer,outer,c,n,axis);C=loop(m,w,inner,inner,'shade',n,axis);D=loop(m,v,inner,inner,'shade',n,axis)
 for a,b in ((A,B),(B,C),(C,D),(D,A)):m.bridge(a,b)
def band(m,center,r,width,c,d,axis='Z'):
 v=list(center);w=list(v);w['XYZ'.index(axis)]+=width
 A=loop(m,v,r,r,c,ns(d),axis);B=loop(m,w,r,r,c,ns(d),axis);m.bridge(A,B)
def roundbox(m,center,size,c,d,bevel=.16):
 # Rounded rectangular exterior package forms; lower LODs use fewer corner segments.
 x,y,z=center;W,D,H=size;n=[32,14,10,8][d]
 rings=[]
 for k,(zz,scale) in enumerate([(-H*.5,.92),(-H*.36,1),(H*.36,1),(H*.5,.92)]):
  if d>=2 and k==1:continue
  pts=[]
  for j in range(n):
   a=2*pi*j/n;co=cos(a);si=sin(a);e=.42 if d<2 else .52
   pts.append((x+W*.5*scale*(1 if co>=0 else -1)*abs(co)**e,y+D*.5*scale*(1 if si>=0 else -1)*abs(si)**e,z+zz))
  rings.append(m.ring(pts,c,.025))
 for a,b in zip(rings,rings[1:]):m.bridge(a,b)
 m.cap(rings[0],(x,y,z-H*.5),c,True);m.cap(rings[-1],(x,y,z+H*.5),c)
def spool(p,d):
 kind=p;m=Mesh();n=ns(d)
 if kind=='wire':r=.145;hub=.053;width=.118;flange=.17;c='copper';fl='wood';axis='X'
 elif kind=='cable':r=.37;hub=.125;width=.39;flange=.43;c='rubberdark';fl='wood';axis='X'
 else:r=.112;hub=.044;width=.074;flange=.135;c='fiber';fl='deepblue';axis='Z'
 base=(-width*.5,0,flange) if axis=='X' else (0,0,0)
 v=list(base);k='XYZ'.index(axis)
 # Components are closed exterior stock representations; no operational wire gauge or connectivity.
 cylinder(m,base,r,width,c,d,axis)
 v[k]-=.012;cylinder(m,v,flange,.014,fl,d,axis)
 w=list(base);w[k]+=width-.002;cylinder(m,w,flange,.014,fl,d,axis)
 # Recessed-looking ring centers on outer faces, visually differentiate optical cassette.
 for off in (-.014,width+.017):
  vv=list(base);vv[k]+=off;band(m,vv,hub,.006,'shade',d,axis)
 if d<3:
  count=8 if kind=='cable' else 11 if kind=='wire' else 7
  if d==2:count=4
  for i in range(count):
   vv=list(base);vv[k]+=width*(i+.35)/count
   band(m,vv,r*1.008,width*.028,'copperdark' if kind=='wire' else 'gray' if kind=='cable' else 'ivory',d,axis)
 if kind=='cable' and d<2:
  # Wooden exterior drum slat accent bands.
  for s in (-1,1):
   x=s*(width*.5+.017)
   for j in range(4):
    a=2*pi*j/4;y=flange*.64*cos(a);z=flange+flange*.64*sin(a)
    m.box((x,y,z),(.018,.07,.045),'metal')
 elif kind=='fiber':
  # Compact cassette with two protective side covers and neutral decorative ferrule cap.
  m.box((-.086,0,.023),(.028,.065,.045),'deepblue');m.box((.086,0,.023),(.028,.065,.045),'deepblue')
  if d<2:m.tube([(.08,.02,.08),(.145,.05,.055),(.18,.08,.03)],.004,'fiber',ss(d),.6)
 return main(m)
def transformer(p,d):
 m=Mesh();n=ns(d)
 # Abstract stock of stacked laminated rectangular ring pieces, decorative only.
 count=[10,6,3,2][d]
 for i in range(count):
  z=i*.014
  # Four closed rectangular elements create visible center opening.
  for side in (-1,1):
   m.box((side*.104,0,z+.006),(.075,.28,.012),'laminate')
   m.box((0,side*.106,z+.006),(.15,.068,.012),'railgray')
 # Bottom shipping spacer and neutral strap marks.
 for x in (-.115,.115):m.box((x,0,-.014),(.075,.32,.028),'wood')
 if d<2:
  for y in (-.07,.07):m.box((0,y,count*.014+.002),(.27,.016,.007),'metal')
 return main(m)
def wafer(p,d):
 m=Mesh();n=ns(d)
 # Compact upright cassette with iridescent disk stock, no chip pattern specification.
 m.box((0,0,.013),(.26,.18,.026),'tray')
 for side in (-1,1):
  m.box((side*.119,0,.105),(.025,.17,.19),'railgray')
  m.box((side*.105,.075,.193),(.034,.035,.025),'tray')
 count=[9,6,4,2][d];r=.092
 for i in range(count):
  y=-.069+.138*i/max(1,count-1)
  # Disk directly built with varying cool tint sectors to evoke polished wafer.
  A=[];B=[]
  cols=('wafer','waferteal','waferpurple')
  for j in range(n):
   a=2*pi*j/n;c=cols[(j//max(1,n//6))%3]
   A.append(m.vtx((r*cos(a),y-.0015,.109+r*sin(a)),c));B.append(m.vtx((r*cos(a),y+.0015,.109+r*sin(a)),c))
  m.bridge(A,B);m.cap(A,(0,y-.0015,.109),'wafer',True);m.cap(B,(0,y+.0015,.109),'waferteal')
 return main(m)
def chips(p,d):
 kind=p;m=Mesh()
 # Visible retail stock trays. Package pins/markings are arbitrary aesthetic silhouettes, not real circuits.
 if kind=='transistor':count=[8,5,3,2][d];W=.22;D=.14
 else:count=[6,4,3,2][d];W=.24;D=.18
 roundbox(m,(0,0,.011),(W,D,.022),'tray',d)
 for i in range(count):
  cols=3 if kind=='transistor' else 2;x=(i%cols-(cols-1)/2)*.064;y=(i//cols-(math.ceil(count/cols)-1)/2)*.049
  if kind=='transistor':
   roundbox(m,(x,y,.027),(.037,.030,.027),'chip',d)
   if d<3:
    for k in (-1,0,1):m.box((x+k*.012,y+.025,.014),(.005,.027,.005),'pin')
   if d<2:m.box((x,y-.009,.043),(.020,.006,.002),'gray')
  else:
   roundbox(m,(x,y,.029),(.059,.057,.020),'chip',d);m.box((x,y,.041),(.039,.038,.004),'railgray')
   if d<3:
    for side in (-1,1):
     N=5 if d<2 else 3
     for k in range(N):m.box((x+side*.036,y-.022+.044*k/max(1,N-1),.023),(.016,.004,.005),'goldpin')
   if d<2:m.box((x-.014,y+.014,.045),(.009,.004,.002),'label')
 return main(m)
def board(p,d):
 m=Mesh();n=ns(d)
 # Inert board stock, abstract decorative trace markings and closed blocks, no functional design or electrical values.
 for i in range(3 if d<2 else 2):
  z=i*.010;roundbox(m,(.005*i,.004*i,z+.005),(.24,.16,.008),'pcb',d)
 top=(2 if d<2 else 1)*.010+.010
 for x,y,s in [(-.053,.028,.042),(.04,.025,.036),(-.035,-.035,.024),(.065,-.037,.028)]:
  roundbox(m,(x,y,top+.006),(s,s*.78,.012),'chip',d)
  if d<2:m.box((x,y,top+.014),(s*.56,.007,.002),'gray')
 if d<3:
  for i in range(8 if d<2 else 3):
   y=-.067+i*.017;m.box((.105,y,top+.003),(.016,.006,.004),'goldpin')
 if d<2:
  for j in range(7):
   x=-.10+j*.028;y=-.06+(j%3)*.009
   # Purely decorative independent line segments, not a connected circuit layout.
   m.tube([(x,y,top+.002),(x+.009,y+.006,top+.002),(x+.014,y+.022,top+.002)],.0017,'pcbline',4,.5)
 return main(m)
def capacitors(p,d):
 m=Mesh();count=[8,6,4,2][d]
 roundbox(m,(0,0,.009),(.20,.16,.018),'tray',d)
 for i in range(count):
  x=(i%4-1.5)*.044;y=(i//4-(math.ceil(count/4)-1)/2)*.061;H=.043 if i%2==0 else .055
  cylinder(m,(x,y,.018),.017,H,'deepblue' if i%2 else 'gray',d)
  cylinder(m,(x,y,.018+H),.0175,.003,'pin',d)
  if d<2:band(m,(x,y,.026),.0172,.010,'label',d)
 return main(m)
def resistor(p,d):
 m=Mesh();count=[12,6,4,2][d];roundbox(m,(0,0,.007),(.21,.135,.014),'tray',d)
 for i in range(count):
  x=(i%3-1)*.065;y=(i//3-(math.ceil(count/3)-1)/2)*.027
  # Inert decorative axial component stock; arbitrary stripe arrangement, not coded electrical values.
  cylinder(m,(x-.016,y,.022),.008,.032,'sand',d,'X')
  if d<3:
   for side in (-1,1):m.tube([(x+side*.016,y,.022),(x+side*.029,y,.020)],.0019,'pin',ss(d))
  if d<2:
   for j,c in enumerate(('rust','black','goldtrim' if 'goldtrim' in PAL else 'gold')):
    band(m,(x-.009+j*.008,y,.022),.0084,.003,c,d,'X')
 return main(m)
def battery(p,d):
 m=Mesh();count=[10,6,4,2][d]
 # Sealed civilian energy-cell inventory, no internal layers, wiring, specifications or assembly.
 roundbox(m,(0,0,.015),(.225,.16,.03),'tray',d)
 for i in range(count):
  x=(i%5-2)*.040;y=(i//5-(math.ceil(count/5)-1)/2)*.064
  cylinder(m,(x,y,.030),.017,.062,'tealdark' if 'tealdark' in PAL else 'deepblue',d)
  cylinder(m,(x,y,.092),.016,.005,'pin',d)
  cylinder(m,(x,y,.097),.006,.003,'metal',d)
  if d<2:band(m,(x,y,.044),.0172,.011,'label',d)
 return main(m)
def motor(p,d):
 m=Mesh()
 # Closed industrial motor-component exterior shell; no rotor, internal electrical paths or technical specs.
 body=(-.115,0,.12);cylinder(m,body,.095,.23,'railgray',d,'X')
 cylinder(m,(-.14,0,.12),.102,.025,'laminate',d,'X');cylinder(m,(.115,0,.12),.104,.024,'laminate',d,'X')
 # Cosmetic sealed end cap and generic rounded front boss; no operational shaft/engineering.
 cylinder(m,(.137,0,.12),.043,.023,'metal',d,'X')
 if d<3:
  count=10 if d<2 else 5
  for j in range(count):
   a=2*pi*j/count;y=.092*cos(a);z=.12+.092*sin(a)
   m.tube([(-.100,y,z),(.100,y,z)],.006,'gray',ss(d))
 roundbox(m,(.0,0,.225),(.105,.090,.051),'railgray',d)
 for x in (-.073,.073):m.box((x,0,.018),(.090,.22,.035),'wood')
 return main(m)
def solar(p,d):
 m=Mesh();n=ns(d);count=5 if d<2 else 3
 roundbox(m,(0,0,.012),(.24,.22,.024),'tray',d)
 for i in range(count):
  z=.026+i*.004;roundbox(m,(0,0,z),(.196,.190,.003),'cellblue',d)
 top=.026+(count-1)*.004+.002
 if d<3:
  # Inert abstract surface stripes only; no actual cell interconnection pattern.
  N=7 if d<2 else 3
  for j in range(N):
   x=-.087+.174*j/max(1,N-1);m.box((x,0,top+.001),(.0016,.174,.002),'pin')
  for y in (-.058,.058):m.box((0,y,top+.0015),(.181,.0023,.0025),'pin')
 return main(m)
def leds(p,d):
 m=Mesh();count=[10,6,4,2][d];roundbox(m,(0,0,.008),(.19,.15,.016),'tray',d)
 for i in range(count):
  x=(i%5-2)*.033;y=(i//5-(math.ceil(count/5)-1)/2)*.061
  c=('red','orange','white','green','cellblue')[i%5]
  cylinder(m,(x,y,.018),.012,.010,'gray',d)
  m.ell((x,y,.034),(.010,.010,.013),c,[24,10,8,6][d],[7,4,3,3][d])
  if d<2:
   for s in (-1,1):m.box((x+s*.005,y+.018,.015),(.002,.020,.003),'pin')
 return main(m)
def panel(p,d):
 kind=p;m=Mesh()
 if kind=='aluminum':
  # Visible stack of closed ribbed exterior stock panels, not a validated structure.
  for i in range(4 if d<2 else 2):
   z=.018+i*.027;roundbox(m,(.007*i,0,z),(.66,.42,.023),'steelbright',d)
  z=.018+(3 if d<2 else 1)*.027+.014
  if d<3:
   for x in (-.22,-.11,.0,.11,.22):
    m.tube([(x,-.18,z),(x,.18,z)],.007,'railgray',ss(d),.6)
  for x in (-.26,.26):m.box((x,0,.009),(.045,.45,.018),'wood')
 else:
  # Purely visual fictional shielding-material panels. No material, radiation or structural specifications.
  for i in range(3 if d<2 else 2):
   z=.04+i*.043;roundbox(m,(.008*i,.008*i,z),(.60,.42,.041),'shieldgray',d)
  top=.04+(2 if d<2 else 1)*.043+.023
  # Contrasting sealed edge finish and stylized identification panel.
  for x in (-.26,.26):m.box((x,.0,top+.006),(.045,.38,.008),'orange')
  m.box((0,-.12,top+.005),(.15,.065,.010),'black')
  if d<2:
   for x in (-.25,.25):
    for y in (-.15,.15):m.ell((x,y,top+.006),(.013,.013,.007),'metal',8,4)
 return main(m)
def filt(p,d):
 m=Mesh();n=ns(d)
 # Civilian habitat replacement cartridge exterior; no filtration chemistry, pressure, internal function or pathogen handling.
 roundbox(m,(-.10,0,.033),(.15,.18,.060),'tray',d)
 for i,x in enumerate((-.10,.11) if d<3 else (-.10,)):
  cylinder(m,(x,0,.065),.066,.19,'ivory',d)
  cylinder(m,(x,0,.065),.070,.017,'railgray',d)
  cylinder(m,(x,0,.253),.071,.017,'railgray',d)
  if d<3:
   for j in range(8 if d<2 else 4):
    a=2*pi*j/(8 if d<2 else 4);xx=x+.066*cos(a);yy=.066*sin(a)
    m.tube([(xx,yy,.088),(xx,yy,.235)],.0037,'gray',ss(d))
  if d<2:m.box((x,.070,.17),(.053,.008,.063),'label')
 return main(m)
kindmap={1:('spool','wire'),2:('spool','cable'),3:('transformer',None),4:('wafer',None),5:('chips','transistor'),6:('board',None),7:('capacitors',None),8:('resistor',None),9:('battery',None),10:('motor',None),11:('solar',None),12:('leds',None),13:('spool','fiber'),14:('chips','microprocessor'),15:('panel','aluminum'),16:('panel','shield'),17:('filter',None)}
builders={'spool':spool,'transformer':transformer,'wafer':wafer,'chips':chips,'board':board,'capacitors':capacitors,'resistor':resistor,'battery':battery,'motor':motor,'solar':solar,'leds':leds,'panel':panel,'filter':filt}
catalog=json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'advanced_catalog.json')))
args=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else ['1','9'];lo,hi=map(int,args);tag=f'{lo:03d}_{hi:03d}';specs=[]
for c in catalog:
 i=int(c['id'].split('-')[1])
 if lo<=i<=hi:
  kind,param=kindmap[i];specs.append((i,c['name'],kind,param))
render_pack(specs,builders,'Advanced civilian material and support prop stock',tag,'Advanced_Civilian_Stock_'+tag,os.path.join(os.path.dirname(os.path.abspath(__file__)),'batch_'+tag))
