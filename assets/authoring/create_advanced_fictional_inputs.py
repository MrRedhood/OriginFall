import sys,os,json,math,random
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from advanced_stock_shapes import *
from render_fictional_inputs import render_pack
PAL.update({'aetherstone':(.10,.16,.24),'aetherfacet':(.23,.30,.39),'aethervein':(.42,.48,.61),'lumi':(.17,.49,.54),'lumipale':(.47,.71,.72),'lumidark':(.09,.29,.35),'frostfibre':(.52,.66,.69),'froststem':(.26,.40,.48),'frosttip':(.72,.77,.74),'echomoss':(.18,.34,.14),'echopale':(.34,.47,.23),'echodark':(.075,.18,.10)})
def rock(m,center,scale,c1,c2,d,seed):
 r=random.Random(seed);n=[16,12,8,6][d];x,y,z=center;W,D,H=scale
 rings=[]
 for k,(h,s) in enumerate([(0,.55),(.18,.94),(.63,1),(.90,.64),(1,.27)]):
  if d>=2 and k==1:continue
  pts=[]
  for j in range(n):
   a=2*pi*j/n;v=.83+.19*r.random();pts.append((x+W*s*cos(a)*v,y+D*s*sin(a)*v,z+H*h+.045*H*sin(j*2.3+k)))
  rings.append(m.ring(pts,c1 if k%2 else c2,.12))
 for A,B in zip(rings,rings[1:]):m.bridge(A,B)
 m.cap(rings[0],(x,y,z),c1,True);m.cap(rings[-1],(x,y,z+H),c2)
 return rings
def aetherstone(p,d):
 m=Mesh();# Entirely fictional, illustrative visual palette and faceted specimen geometry; no new canonical material properties.
 rock(m,(-.07,0,0),(.14,.10,.16),'aetherstone','aetherfacet',d,460)
 rock(m,(.09,.022,0),(.087,.072,.101),'aetherstone','aetherfacet',d,461)
 if d<3:
  # Decorative pale surface inclusions only; not real geology/physical behavior.
  for pts in [[(-.185,.015,.045),(-.15,.059,.080),(-.082,.081,.106),(-.042,.034,.145)],[(.03,.077,.038),(.081,.088,.060),(.129,.069,.092)]]:
   m.tube(pts,.006,'aethervein',ss(d),.52)
 return main(m)
def prism(m,base,r,H,tilt,c1,c2,d,seed):
 # Fictional illustrative irregular prism, no optical, geological, or physical performance implied.
 n=8 if d<2 else 6 if d==2 else 5;R=random.Random(seed);x,y,z=base;dx,dy=tilt
 pts=[];top=[]
 for i in range(n):
  a=i*2*pi/n;r0=r*(.9+.16*R.random())
  pts.append((x+r0*cos(a),y+r0*sin(a),z));top.append((x+dx+r0*.92*cos(a),y+dy+r0*.92*sin(a),z+H*.78+H*.05*sin(i*1.8)))
 A=m.ring(pts,c1,.10);B=m.ring(top,c2,.11);m.bridge(A,B);m.cap(A,(x,y,z),c1,True);m.cap(B,(x+dx*.98,y+dy*.98,z+H),c2)
def lumicrystal(p,d):
 m=Mesh();rock(m,(0,0,0),(.16,.12,.038),'lumidark','aetherstone',d,470)
 rng=random.Random(47);N=[13,8,5,3][d]
 for i in range(N):
  angle=i*2*pi/N+0.2;dist=.020+.10*(i%3)/2;H=.11+.12*rng.random()
  x=dist*cos(angle);y=dist*sin(angle);z=.024
  prism(m,(x,y,z),.023+.016*rng.random(),H,(.055*cos(angle),.046*sin(angle)),'lumidark' if i%3==0 else 'lumi','lumipale',d,470+i)
 return main(m)
def frostbloom(p,d):
 m=Mesh();rng=random.Random(48)
 # Loose harvested fibre stock silhouette with pale braided strands; no unsupported origin biology or insulation property.
 n=[30,18,11,7][d];N=[10,7,5,3][d]
 for i in range(N):
  y=-.075+.15*i/max(1,N-1);pts=[]
  phase=rng.random()*2*pi
  for j in range(n+1):
   t=j/n;x=-.15+.30*t;z=.026+(.010+.007*i/max(1,N-1))*sin(t*6*pi+phase)+.006*sin(j*.8)
   pts.append((x,y+.012*sin(t*4*pi+phase),z))
  m.tube(pts,.0075 if i%3 else .011,'frostfibre' if i%2 else 'frosttip',ss(d),.63)
 if d<3:
  for x in (-.071,.071):
   m.tube([(x,-.094,.020),(x,-.06,.055),(x,0,.065),(x,.060,.055),(x,.094,.020)],.005,'froststem',ss(d),.5)
 return main(m)
def echomoss(p,d):
 m=Mesh();rng=random.Random(49)
 # Fictional harvested moss-like cushion fragments, with varied natural-looking lobed surface.
 # No biological species traits, growth claims or real ecological properties are invented.
 for k,(cx,cy,rx,ry) in enumerate([(-.082,.014,.095,.072),(.073,.018,.086,.068),(.008,-.072,.065,.045)]):
  m.ell((cx,cy,.023),(rx,ry,.027),'echodark',ns(d),[7,5,4,3][d])
  N=[25,13,6,3][d]
  for j in range(N):
   a=rng.random()*2*pi;r=math.sqrt(rng.random());x=cx+rx*.85*r*cos(a);y=cy+ry*.85*r*sin(a);H=.021+.026*rng.random()
   rr=.014+.011*rng.random()
   m.ell((x,y,.039+H*.25),(rr,rr*.78,H*.54),'echopale' if j%4==0 else 'echomoss',8 if d<2 else 6,[6,4,3,3][d])
   if d<2 and j%3==0:
    m.tube([(x,y,.040),(x+.009,y+.005,.054+H*.5),(x-.004,y+.010,.066+H*.5)],.0027,'echopale',4,.62)
 return main(m)
kindmap={46:('aether',None),47:('lumi',None),48:('frost',None),49:('moss',None)}
builders={'aether':aetherstone,'lumi':lumicrystal,'frost':frostbloom,'moss':echomoss}
catalog=json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'advanced_fictional_input_catalog.json')))
args=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else ['46','49'];lo,hi=map(int,args);tag=f'{lo:03d}_{hi:03d}';specs=[]
for c in catalog:
 i=int(c['id'].split('-')[1])
 if lo<=i<=hi:
  kind,param=kindmap[i];specs.append((i,c['name'],kind,param))
render_pack(specs,builders,'Advanced fictional recipe input stock',tag,'Advanced_Civilian_Stock_'+tag,os.path.join(os.path.dirname(os.path.abspath(__file__)),'batch_'+tag))
