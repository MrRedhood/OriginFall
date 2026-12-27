import sys,os,math
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from wearable_mesh_common import *
from render_wearables import render_pack
def add_box(m,center,sc,c):
 m.box(center,sc,c)
def loopxy(m,z,xr,yr,c,n,cy=0,cx=0):
 return m.ring([(cx+xr*cos(2*pi*j/n),cy+yr*sin(2*pi*j/n),z) for j in range(n)],c)
def compression(p,d):
 n=[32,18,12,8][d];m=Mesh();L=.255;W=.082
 # Fitted in-shoe sock with toe and soft ankle contour, no thick shoe sole.
 sh=[shape(2*pi*j/n,L,W,1.03,.95,.05) for j in range(n)]
 rr=[m.ring([(x,y,.003) for x,y in sh],'gray'),m.ring([(x*.94,y,.026+.012*(1-sin(2*pi*j/n))*.5) for j,(x,y) in enumerate(sh)],'gray'),m.ring([(x*.72,y*.72-.004,.048+.019*(1-sin(2*pi*j/n))*.5) for j,(x,y) in enumerate(sh)],'gray')]
 for z,rx,ry,cy,c in [(.095,.035,.043,-.055,'gray'),(.19,.045,.052,-.058,'gray'),(.30,.047,.054,-.058,'gray'),(.365,.041,.048,-.058,'black'),(.379,.039,.047,-.058,'black'),(.375,.033,.041,-.058,'shade')]:
  rr.append(loopxy(m,z,rx,ry,c,n,cy))
 if d>=2:rr=[rr[j] for j in (0,2,3,5,7,8)]
 for A,B in zip(rr,rr[1:]):m.bridge(A,B)
 m.cap(rr[0],(0,0,.003),'gray',True)
 m.cap(rr[-1],(0,-.058,.36),'shade')
 if d<2:
  for j in range(8 if d==0 else 5):
   a=2*pi*j/(8 if d==0 else 5)
   m.tube([(.035*cos(a),-.055+.043*sin(a),.10),(.046*cos(a),-.058+.053*sin(a),.20),(.047*cos(a),-.058+.054*sin(a),.31)],.0016,'black',4)
 twin=Mesh();twin.v=list(m.v);twin.c=list(m.c);twin.f=list(m.f)
 return [('L',m,-.059),('R',twin,.059)]
def cork(p,d):
 # Sheet stock—not finished sole or insole. Visible slab, irregular cork tones, rolled-up edge.
 m=Mesh();nx=[20,12,7,4][d];ny=[16,10,6,3][d];rs=[];rng=random.Random(8101)
 for side in (0,1):
  R=[]
  for j in range(ny+1):
   y=-.22+.44*j/ny
   for i in range(nx+1):
    x=-.18+.36*i/nx;z=(.035*(max(0,(x+.18)/.36-.80)/.20)**2)+side*.007
    c=(.39+rng.random()*.13,.24+rng.random()*.075,.10+rng.random()*.06)
    R.append(m.vtx((x,y,z),c))
  rs.append(R)
 for side,R in enumerate(rs):
  for j in range(ny):
   for i in range(nx):
    a=j*(nx+1)+i;b=a+1;c=a+nx+1;dd=c+1
    if side:m.quad(R[a],R[b],R[dd],R[c])
    else:m.quad(R[c],R[dd],R[b],R[a])
 edge=list(range(nx+1))+[j*(nx+1)+nx for j in range(1,ny+1)]+[ny*(nx+1)+i for i in range(nx-1,-1,-1)]+[j*(nx+1) for j in range(ny-1,0,-1)]
 for i,a in enumerate(edge):b=edge[(i+1)%len(edge)];m.quad(rs[0][a],rs[0][b],rs[1][b],rs[1][a])
 return [('MAIN',m,0)]
def cyl(m,r,h,z,c,n,center=(0,0),hole=0):
 x,y=center;A=loopxy(m,z,r,r,c,n,y,x);B=loopxy(m,z+h,r,r,c,n,y,x);m.bridge(A,B)
 if hole:
  C=loopxy(m,z+h,hole,hole,'shade',n,y,x);D=loopxy(m,z,hole,hole,'shade',n,y,x);m.bridge(B,C);m.bridge(C,D);m.bridge(D,A)
 else:m.cap(A,(x,y,z),c,True);m.cap(B,(x,y,z+h),c)
def adhesive(p,d):
 m=Mesh();n=[32,20,12,8][d];r=.073
 cyl(m,r,.16,0,'gray',n);cyl(m,r*1.035,.012,.153,'metal',n);cyl(m,r*.43,.015,.165,'black',n)
 A=loopxy(m,.045,r*1.012,r*1.012,'orange',n);B=loopxy(m,.113,r*1.012,r*1.012,'orange',n);m.bridge(A,B)
 m.box((0,.074,.076),(.059,.004,.038),'cream') # unbranded inert label block
 if d<3:m.tube([(-.049,0,.171),(-.044,0,.218),(0,0,.235),(.044,0,.218),(.049,0,.171)],.005,'metal',[8,5,4,3][d],.8)
 return [('MAIN',m,0)]
def rounded_rect(m,z,rx,ry,c,n,curve=.25,off=(0,0)):
 # round-corner folded fabric layer outlines.
 pts=[]
 for j in range(n):
  a=2*pi*j/n;u=cos(a);v=sin(a);s=.55
  pts.append((off[0]+rx*(1 if u>=0 else -1)*abs(u)**s,off[1]+ry*(1 if v>=0 else -1)*abs(v)**s,z+curve*.018*sin(a*3)))
 return m.ring(pts,c,.02)
def cloth_stack(m,rx,ry,base,th,colors,n,offset=(0,0)):
 for i,C in enumerate(colors):
  z=base+i*th
  o=(offset[0]+.005*sin(i*2),offset[1]+.004*cos(i*2))
  A=rounded_rect(m,z,rx*.96,ry*.96,C,n,off=o);B=rounded_rect(m,z+th*.4,rx,ry,C,n,off=o);D=rounded_rect(m,z+th*.86,rx*.97,ry*.96,C,n,off=o)
  m.bridge(A,B);m.bridge(B,D);m.cap(D,(o[0],o[1],z+th*.86),C);m.cap(A,(o[0],o[1],z),C,True)
def sareedisplay(p,d):
 m=Mesh();n=[28,18,12,8][d];cloth_stack(m,.19,.145,0,.033,['red','gold','silk'] if d<3 else ['red','silk'],n)
 # Draped pallu flows from fold over retail display edge, contrasting border.
 rows=[]
 for i in range(8 if d<2 else 4):
  t=i/(7 if d<2 else 3);y=.025+.26*t;z=.112-.10*t**3
  rows.append([m.vtx((-.11,y,z),'gold'),m.vtx((-.09,y,z+.009),'silk'),m.vtx((.088,y,z+.009),'silk'),m.vtx((.11,y,z),'gold')])
 for A,B in zip(rows,rows[1:]):
  for j in range(3):m.quad(A[j],B[j],B[j+1],A[j+1])
 return [('MAIN',m,0)]
def silkshawl(p,d):
 m=Mesh();n=[28,18,12,8][d];cloth_stack(m,.16,.115,0,.028,['violet','silk'],n,(-.085,0))
 # A folded, wound scarf beside the heavier shawl.
 r=.042;L=.28;cx=.15
 A=m.ring([(cx+r*cos(2*pi*j/n),-L/2,r+r*sin(2*pi*j/n)) for j in range(n)],'gold')
 B=m.ring([(cx+r*cos(2*pi*j/n),L/2,r+r*sin(2*pi*j/n)) for j in range(n)],'silk');m.bridge(A,B);m.cap(A,(cx,-L/2,r),'gold',True);m.cap(B,(cx,L/2,r),'gold')
 return [('MAIN',m,0)]
def garment(p,d):
 m=Mesh();n=[28,18,12,8][d];cloth_stack(m,.14,.18,0,.035,['cream','navy','linen'] if d<3 else ['cream','linen'],n)
 # Folded shirt: open collar visual and folded sleeve blocks distinguish from fabric stock.
 z=.112
 m.tube([(-.052,.09,z),(-.03,.055,z+.014),(0,.04,z+.016),(.03,.055,z+.014),(.052,.09,z)],.009,'white',[6,5,4,3][d],.6)
 m.box((-.087,-.015,z),(.065,.15,.017),'linen');m.box((.087,-.015,z),(.065,.15,.017),'linen')
 if d<2:m.tube([(0,.04,z),(0,-.11,z)],.002,'stitch',4,.5)
 return [('MAIN',m,0)]
def blanket(p,d):
 m=Mesh();n=[28,18,12,8][d]
 # thick rolled blanket and tied wrapping. Distinct from thin fabric stock.
 r=.095;L=.39
 A=m.ring([(-L/2,r*cos(2*pi*j/n),r+r*sin(2*pi*j/n)) for j in range(n)],'fur');B=m.ring([(L/2,r*cos(2*pi*j/n),r+r*sin(2*pi*j/n)) for j in range(n)],'gray');m.bridge(A,B);m.cap(A,(-L/2,0,r),'fur',True);m.cap(B,(L/2,0,r),'fur')
 for x in [-.12,.12]:
  A=m.ring([(x-.013,r*1.03*cos(2*pi*j/n),r+r*1.03*sin(2*pi*j/n)) for j in range(n)],'tan');B=m.ring([(x+.013,r*1.03*cos(2*pi*j/n),r+r*1.03*sin(2*pi*j/n)) for j in range(n)],'tan');m.bridge(A,B)
 return [('MAIN',m,0)]
def sack(p,d):
 m=Mesh();n=[28,18,12,8][d]
 for j,(x,y,z,H,W,D) in enumerate([(-.13,0,0,.35,.11,.085),(.12,.025,0,.29,.13,.095),(.00,-.18,0,.11,.15,.105)]):
  rings=[]
  for k,(t,s) in enumerate([(0,.60),(.10,.96),(.42,1),(.77,.86),(.91,.34),(1,.43)]):
   if d>=2 and k==1:continue
   rings.append(m.ring([(x+W*s*cos(2*pi*i/n)*(1+.035*sin(2*pi*i/n*5)),y+D*s*sin(2*pi*i/n),z+H*t) for i in range(n)],'grasslight' if k in (4,5) else 'grass',.03))
  for a,b in zip(rings,rings[1:]):m.bridge(a,b)
  m.cap(rings[0],(x,y,z),'grass',True);m.cap(rings[-1],(x,y,z+H),'grasslight')
  if d<3:
   A=loopxy(m,z+H*.89,W*.38,D*.38,'tan',n,y,x);B=loopxy(m,z+H*.93,W*.38,D*.38,'tan',n,y,x);m.bridge(A,B)
 return [('MAIN',m,0)]
def mat(p,d):
 m=Mesh();n=[28,18,12,8][d];cloth_stack(m,.28,.18,0,.028,['grasslight'],n)
 # short raised fibre pattern at R0; far surface remains simple.
 if d<2:
  count=13 if d==0 else 8
  for j in range(count):
   y=-.16+.32*j/max(1,count-1)
   m.tube([(-.26,y,.027),(0,y+.008*sin(j*2),.032),(.26,y,.027)],.0035,'grass',4,.7)
 return [('MAIN',m,0)]
def gauze(p,d):
 m=Mesh();n=[28,18,12,8][d]
 # Two hollow wound bandage rolls, partly unwound strip; no treatment instruction.
 cyl(m,.043,.08,0,'cream',n,(-.054,0),.012);cyl(m,.035,.064,0,'white',n,(.055,.02),.010)
 m.box((0,.095,.007),(.082,.19,.008),'white')
 if d<2:
  for k in range(3):
   z=.025+k*.019
   A=loopxy(m,z,.044,.044,'linen',n,0,-.054);B=loopxy(m,z+.004,.044,.044,'linen',n,0,-.054);m.bridge(A,B)
 return [('MAIN',m,0)]
# Original skipped row IDs retained where actual distinct geometry justified.
wearable=[(44,'Compression work socks','compression',None)]
components=[(81,'Cork footbed sheet','cork',None),(87,'Industrial adhesive container','adhesive',None)]
# Product market props are explicitly named active queue rows; IDs outside footwear section retain unique namespace,
# row metadata records exact textual row in staging.
products=[(101,'Silk saree product display','sareedisplay',None),(102,'Silk scarf and shawl inventory','silkshawl',None),(103,'Cotton garment bundle','garment',None),(104,'Wool blanket bundle','blanket',None),(105,'Jute sack bundle','sack',None),(106,'Coir floor mat','mat',None),(107,'Medical gauze roll','gauze',None)]
builders={'compression':compression,'cork':cork,'adhesive':adhesive,'sareedisplay':sareedisplay,'silkshawl':silkshawl,'garment':garment,'blanket':blanket,'sack':sack,'mat':mat,'gauze':gauze}
args=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else ['wearable']
group=args[0];specs,category,tag={'wearable':(wearable,'Other wearable clothing and accessories','044_extra'),'components':(components,'Materials and components','081_087_extra'),'products':(products,'Textile products and markets','101_107') }[group]
render_pack(specs,builders,category,tag,'Priority_Wearables_'+tag,os.path.join(os.path.dirname(os.path.abspath(__file__)),'batch_'+tag))
