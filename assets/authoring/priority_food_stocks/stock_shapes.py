import math
from math import sin,cos,pi
from stock_mesh import PAL
PAL.update({
 'apple':(.43,.05,.022),'peargreen':(.48,.54,.105),'blackberry':(.055,.024,.052),'blueberry':(.091,.17,.29),'strawberry':(.70,.045,.025),'figskin':(.23,.071,.14),'figpulp':(.65,.25,.21),'baobab':(.36,.29,.18),'tamarind':(.35,.16,.065),'mango':(.70,.33,.045),'breadfruit':(.35,.48,.14),'jackfruit':(.43,.50,.135),'guava':(.55,.64,.20),'passion':(.28,.043,.16),'passionpulp':(.84,.52,.045),'prickly':(.45,.056,.12),'peach':(.80,.36,.13),'cherry':(.39,.026,.047),'olive':(.24,.30,.065),'date':(.24,.091,.040),'banana':(.78,.61,.08),'citrus':(.85,.36,.035),'lemon':(.80,.72,.075),'grape':(.18,.051,.20),'pomegranate':(.57,.059,.054),'pineapple':(.55,.38,.07),'cocoa':(.31,.12,.053),'coffeebean':(.18,.067,.023),'tealeaf':(.16,.30,.075),'coconutfiber':(.27,.13,.047),'nutkernel':(.70,.57,.36),'walnut':(.36,.22,.09),'mushcap':(.32,.17,.07),'mushflesh':(.72,.66,.48),'earthroot':(.32,.16,.083),'sweetroot':(.44,.12,.07),'radish':(.56,.034,.07),'beet':(.30,.022,.077),'beetcut':(.58,.033,.17),'leaflight':(.38,.52,.13),'leekwhite':(.86,.87,.65),'leekgreen':(.16,.36,.16),'cabbage':(.29,.48,.16),'lettuce':(.48,.66,.19),'cucumber':(.105,.30,.08),'pumpkin':(.80,.22,.025),'squash':(.72,.56,.25),'eggplantskin':(.15,.039,.16),'okra':(.22,.41,.09),'cane':(.38,.52,.17),'caneflesh':(.84,.77,.49),'sack':(.46,.34,.20),'flour':(.88,.83,.69),'grainflake':(.70,.52,.24),'sugarcrystal':(.91,.88,.78),'jar':(.25,.46,.37),'jam':(.49,.032,.08),'oil':(.63,.47,.06),'milk':(.91,.90,.80),'beef':(.42,.060,.038),'fat':(.85,.65,.47),'smoked':(.24,.075,.036),'codflesh':(.81,.78,.63),'salmon':(.75,.26,.16),'roe':(.84,.31,.028),'nori':(.07,.16,.08),'kelp':(.23,.30,.07),'shellgray':(.35,.36,.34),'shellcream':(.75,.67,.49),'shellblue':(.084,.15,.19)})
def sphere(M,x,y,z,sx,sy,sz,c,angle=0,irr=.10):
 M.ball(x,y,z,sx,sy,sz,c,angle,n=max(6,M.n),r=max(4,M.r),irr=irr)
def leaf(M,x,y,z,ln,wd,ang,col='leaf',curl=.012):
 pts=[(-ln/2,0,0),(-ln*.24,-wd*.50,curl*.45),(ln*.13,-wd*.43,curl*.72),(ln/2,0,curl),(ln*.13,wd*.43,curl*.72),(-ln*.24,wd*.50,curl*.45),(0,0,curl*.88)]
 if M.d<.1:pts=[pts[0],pts[1],pts[3],pts[5]];f=[(0,1,2),(0,2,3)]
 else:f=[(6,i,(i+1)%6) for i in range(6)]
 v=[(x+a*cos(ang)-b*sin(ang),y+a*sin(ang)+b*cos(ang),z+c) for a,b,c in pts]
 M.append(v,f,col,.18)
 # tiny actual midrib
 if M.d>.3:M.tube([v[0],(x,y,z+curl*.9),v[3]],.0007,'lightgreen',4)
def stem(M,x,y,z,h=.018,ang=0,col='darkbread'):
 M.tube([(x,y,z),(x+.004*cos(ang),y+.004*sin(ang),z+h*.5),(x+.009*cos(ang),y+.009*sin(ang),z+h)],.0025,col,4)
def pile(M,shape,count,radius=.065):
 for i in range(max(2,int(count*M.d))):
  a=i*2.399963+M.seed*.01;rr=radius*math.sqrt((i+.35)/(count*M.d+1));shape(rr*cos(a),rr*sin(a),a,i)
def fruit(M,x,y,r,col,kind='apple',angle=0,z=.001):
 ring={
 'apple':[(0,0),(.52,.03),(.88,.19),(1,.48),(.94,.76),(.63,.94),(.23,.86),(0,.87)],
 'pear':[(0,0),(.53,.04),(.90,.22),(1,.42),(.76,.67),(.40,.91),(.30,1.15),(.15,1.28),(0,1.28)],
 'mango':[(0,0),(.48,.04),(.88,.22),(1,.56),(.83,.93),(.49,1.20),(.22,1.28),(0,1.27)],
 'fig':[(0,0),(.72,.05),(.96,.29),(.85,.68),(.38,.92),(.13,1.09),(0,1.11)],
 'citrus':[(0,0),(.57,.09),(.90,.32),(1,.52),(.88,.83),(.57,1.04),(0,1.11)],
 'lemon':[(0,0),(.30,.08),(.80,.25),(.97,.55),(.87,.86),(.50,1.06),(.22,1.17),(0,1.22)],
 'berry':[(0,0),(.76,.11),(1,.38),(.83,.72),(.45,.88),(.0,.89)],
 'strawberry':[(0,0),(.38,.12),(.65,.30),(.91,.65),(1,.90),(.72,1.07),(0,1.09)],
 'eggplant':[(0,0),(.54,.05),(.91,.22),(1,.55),(.78,.97),(.44,1.33),(.24,1.55),(0,1.62)],
 'onion':[(0,0),(.42,.03),(.84,.21),(1,.51),(.83,.80),(.42,1),(.16,1.16),(0,1.21)],
 'root':[(0,0),(.39,.16),(.68,.38),(.91,.72),(1,1.03),(.70,1.11),(0,1.13)]
 }[kind]
 M.lathe(x,y,[(rad*r*.80,z+zz*r*1.65) for rad,zz in ring],col,irr=.065,angle=angle,ell=.93)
 return z+ring[-1][1]*r*1.65
def cutdisk(M,x,y,z,r,c,inside,angle=0,segments=8,ell=1):
 M.lathe(x,y,[(0,z),(r*.96,z),(r,z+.007),(r*.96,z+.012),(0,z+.012)],c,irr=.03,ell=ell,angle=angle)
 M.lathe(x,y,[(0,z+.012),(r*.88,z+.012),(r*.86,z+.013),(0,z+.013)],inside,irr=.025,ell=ell,angle=angle)
 for j in range(segments if M.d>.3 else max(3,segments//2)):
  a=2*pi*j/(segments if M.d>.3 else max(3,segments//2))+angle
  M.tube([(x+.004*cos(a),y+.004*sin(a),z+.014),(x+.78*r*cos(a),y+.78*r*sin(a)*ell,z+.014)],.0011,'white',4)
def pod(M,x,y,z,length,width,col,angle=0,curve=.02,seg=5):
 pts=[]
 for i in range(seg+1):
  t=i/seg;xx=(t-.5)*length;yy=curve*sin(t*pi);pts.append((x+xx*cos(angle)-yy*sin(angle),y+xx*sin(angle)+yy*cos(angle),z+width*.5+width*.25*sin(t*pi)))
 M.tube(pts,width*.5,col,max(5,M.n//2))
def fruitset(M,kind,col,r,n=3,stem_col='darkbread'):
 locations=[(-r*.82,r*.53),(.83*r,.45*r),(0,-.85*r),(-r*1.35,-r*.7)]
 for j,(x,y) in enumerate(locations[:n]):
  top=fruit(M,x,y,r*(.91+.07*j),col,kind,angle=j*.7)
  stem(M,x,y,top,.016,j*.8,stem_col)
  if j==0:leaf(M,x+.007,y,top+.009,r*.7,r*.30,.7,'leaf')
def tapered_root(M,x,y,ln,wd,c,a):
 N=max(6,M.n//2);vs=[];fs=[]
 for j,(t,r) in enumerate([(0,.45),(.08,1),(.28,.89),(.51,.67),(.77,.33),(.96,.09),(1,.02)]):
  X=(t-.5)*ln;Y=.004*sin(t*pi)
  for k in range(N):
   th=2*pi*k/N;rad=wd*.5*r*(1+.06*sin(th*3+j));xx=X;yy=Y+rad*cos(th)
   vs.append((x+xx*cos(a)-yy*sin(a),y+xx*sin(a)+yy*cos(a),wd*.5+rad*sin(th)))
 for j in range(6):
  for k in range(N):fs.append((j*N+k,j*N+(k+1)%N,(j+1)*N+(k+1)%N,(j+1)*N+k))
 fs+=[tuple(reversed(range(N))),tuple(6*N+k for k in range(N))]
 M.append(vs,fs,c,.14)
def oval_leaf(M,x,y,z,ln,wd,a,col,ruffle=.05):
 vs=[(x,y,z+.006)];N=max(8,M.n)
 for k in range(N):
  t=2*pi*k/N;u=ln*.5*cos(t);v=wd*.5*sin(t)*(1+ruffle*cos(5*t));zz=z+.005+u*u*.45+ruffle*.004*cos(7*t)
  vs.append((x+u*cos(a)-v*sin(a),y+u*sin(a)+v*cos(a),zz))
 M.append(vs,[(0,k+1,(k+1)%N+1) for k in range(N)],col,.16)
 if M.d>.3:M.tube([(x-ln*.45*cos(a),y-ln*.45*sin(a),z+.007),(x,y,z+.007),(x+ln*.45*cos(a),y+ln*.45*sin(a),z+.007)],.001,'leaflight',4)
def ribbon(M,x,y,z,ln,wd,a):
 N=3 if M.d<.1 else max(5,M.n//2);v=[];f=[]
 for j in range(N+1):
  t=j/N;u=ln*(t-.5);w=wd*.5*sin(pi*t)**.65
  for b in [-1,1]:
   yy=b*w+.012*sin(t*3*pi);v.append((x+u*cos(a)-yy*sin(a),y+u*sin(a)+yy*cos(a),z+.008+.012*sin(t*2*pi+b*.3)))
 for j in range(N):f.append((j*2,j*2+1,j*2+3,j*2+2))
 M.append(v,f,'kelp',.18)

def create(M,i):
 b=M.ball;L=M.lathe;B=M.box;T=M.torus;S=M.scatter
 if i==1:
  fruitset(M,'apple','apple',.045,3);cutdisk(M,.068,-.043,.002,.034,'apple','cream',.28,5)
 elif i==2:fruitset(M,'pear','peargreen',.038,3)
 elif i==3:
  for x,y in [(-.041,.028),(.031,.03),(0,-.04)]:
   sphere(M,x,y,.022,.022,.025,.022,'blackberry')
   for n in range(max(5,int(17*M.d))):
    a=n*2.399963;zz=.014+.021*(n%3)/3;rr=.020*math.sqrt(max(0,1-((zz-.022)/.022)**2));b(x+rr*cos(a),y+rr*sin(a),zz,.009,.009,.009,'blackberry',n=6,r=3)
 elif i==4:
  def one(x,y,a,j):
   sphere(M,x,y,.015,.015,.014,.014,'blueberry');T(x,y,.028,.006,.002,'shellblue',segments=max(5,M.n//2));b(x,y,.029,.003,.003,.002,'char')
  pile(M,one,9,.051)
 elif i==5:
  for x,y in [(-.031,.024),(.034,.024),(0,-.042)]:
   z=fruit(M,x,y,.033,'strawberry','strawberry')
   for a in [0,2*pi/3,4*pi/3]:leaf(M,x,y,z,.022,.009,a,'leaf',.005)
   for j in range(max(5,int(18*M.d))):
    a=j*2.399963;zz=.016+.038*(j%5)/5;rr=.027*(.27+.73*min(1,zz/.048));b(x+rr*cos(a),y+rr*sin(a),zz,.0022,.002,.0024,'cream',n=5,r=2)
 elif i==6:
  fruitset(M,'fig','figskin',.036,2);cutdisk(M,.015,-.043,.004,.032,'figskin','figpulp',.1,5)
  S(.015,-.043,.020,.022,'cream','bean',24,.002)
 elif i==7:
  for x,y,a in [(-.034,.031,.35),(.038,-.025,-.7)]:sphere(M,x,y,.037,.070,.024,.036,'baobab',a,irr=.17)
  cutdisk(M,.06,.046,.003,.025,'baobab','cream',.1,4)
 elif i==8:
  for y,a in [(-.034,.5),(.005,-.5),(.041,.35)]:
   pod(M,-y*sin(a),y*cos(a),.003,.104,.017,'tamarind',a,.004,6)
   for j in range(5):
    x=(j-2)*.022;b(x*cos(a)-y*sin(a),x*sin(a)+y*cos(a),.014,.015,.010,.013,'tamarind',a,n=8,r=4)
 elif i==9:
  sphere(M,-.033,.023,.036,.052,.030,.035,'mango',.75,irr=.07);sphere(M,.035,.027,.036,.056,.029,.035,'mango',-.4,irr=.08);stem(M,-.068,.002,.050,.017,.8);cutdisk(M,.014,-.038,.004,.043,'mango','gold',.45,3,ell=.68)
 elif i in (10,11):
  ell=.69 if i==11 else .94;rad=.078 if i==11 else .060;z=.056;col='jackfruit' if i==11 else 'breadfruit'
  sphere(M,-.018,.012,z,rad,rad*ell,.055,col,.3,irr=.10)
  for j in range(max(10,int(55*M.d))):
   a=j*2.399963;yy=-1+2*(j+.5)/(55*M.d+1);rr=math.sqrt(max(0,1-yy*yy));x=-.018+rad*rr*cos(a);y=.012+rad*ell*rr*sin(a);zz=z+.055*abs(yy)
   b(x,y,zz,.007 if i==11 else .005,.006,.005,'lightgreen',n=5,r=2)
  if i==11:
   for j in range(3):b(.067,-.045+j*.019,.018,.015,.012,.016,'gold',n=7,r=4)
  else:cutdisk(M,.045,-.045,.004,.040,'breadfruit','cream',0,5)
 elif i==12:
  fruitset(M,'citrus','guava',.034,2);cutdisk(M,.015,-.044,.003,.031,'guava','cream',.2,4);S(.015,-.044,.019,.023,'gold','bean',24,.0025)
 elif i==13:
  fruitset(M,'citrus','passion',.035,2);cutdisk(M,.015,-.043,.003,.032,'passion','passionpulp',0,5);S(.015,-.043,.018,.025,'char','bean',26,.003)
 elif i==14:
  for x,y,a in [(-.037,.026,.2),(.039,.023,.8),(0,-.044,-.6)]:sphere(M,x,y,.030,.028,.036,.029,'prickly',a)
  S(0,-.031,.056,.022,'char','bean',13,.002)
 elif i==15:
  fruitset(M,'apple','peach',.045,2)
  for x,y in [(-.037,.024),(.037,.020)]:
   M.tube([(x,y-.034,.017),(x,y-.040,.035),(x,y-.038,.052),(x,y-.025,.068)],.0014,'syrup',4)
  cutdisk(M,.010,-.046,.004,.034,'peach','gold',.2,4);sphere(M,.010,-.046,.020,.012,.011,.008,'nut')
 elif i==16:
  for x,y,a in [(-.035,.020,.5),(.035,.02,1.9),(-.03,-.032,-.6),(.033,-.035,.8)]:
   sphere(M,x,y,.018,.019,.018,.018,'cherry');stem(M,x,y,.035,.039,a,'leaf')
 elif i==17:
  pile(M,lambda x,y,a,j:b(x,y,.012,.022,.012,.012,'olive',a,n=8,r=4),10,.067)
 elif i==18:
  pile(M,lambda x,y,a,j:b(x,y,.014,.029,.014,.013,'date',a,n=10,r=4,irr=.22),7,.07)
 elif i==19:
  for n in range(5 if M.d>.3 else 3):
   a=-.60+n*.27;pts=[((j-3)*.026*cos(a)-(.02*sin(j*pi/6)+n*.016-.035)*sin(a), (j-3)*.026*sin(a)+(.02*sin(j*pi/6)+n*.016-.035)*cos(a),.022+.032*sin(j*pi/6)) for j in range(7)]
   M.tube(pts,.015,'banana',max(6,M.n//2));b(*pts[-1],.008,.008,.007,'char',n=6,r=3)
  sphere(M,-.077,-.005,.036,.020,.024,.018,'leaf')
 elif i==20:
  fruitset(M,'citrus','citrus',.043,2);cutdisk(M,.010,-.045,.004,.038,'citrus','orange',0,9)
 elif i==21:
  fruitset(M,'lemon','lemon',.036,2);cutdisk(M,.015,-.043,.004,.032,'lemon','gold',.2,8)
 elif i==22:
  for j in range(max(8,int(22*M.d))):
   a=j*2.399963;rr=.035*math.sqrt((j+.5)/(22*M.d+1));x=rr*cos(a);y=(j%6-2.5)*.018;z=.019+.026*(1-rr/.04)
   b(x,y,z,.019,.017,.018,'grape',n=8,r=4)
  stem(M,0,.060,.041,.025,.6,'leaf');leaf(M,.025,.06,.05,.043,.022,1.1,'leaf')
 elif i==23:
  for x,y in [(-.035,.025),(.038,.025)]:
   z=fruit(M,x,y,.040,'pomegranate','citrus')
   for j in range(5):leaf(M,x,y,z,.019,.008,j*2*pi/5,'darkbread',.004)
  cutdisk(M,.008,-.049,.002,.034,'pomegranate','cream',0,6)
  S(.008,-.049,.019,.024,'pomegranate','bean',29,.004)
 elif i==24:
  L(0,0,[(0,.001),(.024,.001),(.040,.018),(.047,.055),(.042,.097),(.025,.114),(0,.114)],'pineapple',irr=.05)
  for j in range(max(12,int(44*M.d))):
   a=j*2.399963;zz=.02+.085*(j%9)/9;rr=.043-.012*abs(zz-.055)/.055;B(rr*cos(a),rr*sin(a),zz,.006,.008,.006,'gold',a,.06)
  for j in range(10 if M.d>.3 else 5):
   a=j*2*pi/10;leaf(M,.018*cos(a),.018*sin(a),.109,.10,.017,a,'leaf',.073)
 elif i in (25,80):
  def one(x,y,a,j):
   b(x,y,.012,.024,.011,.010,'cocoa' if i==25 else 'coffeebean',a,n=8,r=4)
   if M.d>.3:M.tube([(x-.016*cos(a),y-.016*sin(a),.020),(x+.016*cos(a),y+.016*sin(a),.021)],.0014,'char',4)
  pile(M,one,12,.07)
 elif i==26:
  pile(M,lambda x,y,a,j:b(x,y,.014,.018,.015,.014,'cherry',a,n=8,r=4),12,.065)
  leaf(M,.015,.045,.027,.06,.024,.5,'tealeaf')
 elif i==27:
  for j in range(max(6,int(18*M.d))):
   a=j*2.399963;rr=.055*math.sqrt(j/18);leaf(M,rr*cos(a),rr*sin(a),.003+.002*(j%3),.055,.021,a,'tealeaf',.012)
 elif i==28:
  sphere(M,-.038,.02,.045,.052,.046,.048,'coconutfiber',.2,irr=.14)
  L(.038,-.03,[(0,.004),(.031,.005),(.045,.029),(.049,.044),(.046,.047),(.037,.042),(.030,.021),(0,.018)],'coconutfiber',irr=.09)
  L(.038,-.03,[(0,.017),(.031,.022),(.042,.043),(.038,.044),(.029,.022),(0,.019)],'white',irr=.06)
 elif i in (29,30,31,32,33,34,35):
  def one(x,y,a,j):
   col='walnut' if i in (31,33) else ('nutkernel' if j%3==0 else 'nut')
   if i==30:
    L(x,y,[(0,.001),(.014,.001),(.021,.009),(.023,.017),(.017,.022),(0,.024)],'nut',irr=.10,ell=.7,angle=a)
    L(x,y,[(0,.001),(.013,.002),(.014,.005),(0,.005)],'nutkernel',irr=.05)
   elif i==34:pod(M,x,y,.004,.035,.014,col,a,.012,5)
   elif i==35:B(x,y,.012,.019,.010,.010,col,a,.28)
   else:
    sx,sy,sz={29:(.018,.014,.016),30:(.022,.018,.011),31:(.020,.016,.018),32:(.019,.006,.007),33:(.025,.011,.012)}[i]
    b(x,y,sz,sx,sy,sz,col,a,n=max(8,M.n//2),r=4,irr=.25 if i in (31,33) else .08)
    if i in (31,33) and M.d>.3:
     M.tube([(x-.016*cos(a),y-.016*sin(a),sz*1.8),(x,y,sz*2),(x+.016*cos(a),y+.016*sin(a),sz*1.8)],.002,'darkbread',4)
  pile(M,one,8 if i!=32 else 14,.067)
 elif i in (36,37,38,39,40,41):
  for x,y,a,scale in [(-.037,.027,.4,1),(.041,.023,.8,.82),(.005,-.046,-.5,.76)]:
   rad=.035*scale;h=.075*scale
   if i==41:
    sphere(M,x,y,h*.45,rad,rad*.95,h*.45,'mushflesh',a,irr=.2)
    for j in range(max(8,int(24*M.d))):
     aa=j*2.399963;rr=rad*.9;px=x+rr*cos(aa);py=y+rr*sin(aa);zz=.028+(j%5)*.008
     M.tube([(px,py,zz+.013),(px+.003*cos(aa),py+.003*sin(aa),zz)],.002,'cream',4)
   else:
    L(x,y,[(0,.002),(.009*scale,.002),(.011*scale,.015),(.008*scale,h*.66),(0,h*.70)],'mushflesh',irr=.08)
    if i==36:L(x,y,[(0,h*.48),(rad*.38,h*.5),(rad,h*.76),(rad*.96,h*.84),(rad*.52,h*.74),(0,h*.60)],'gold',irr=.16)
    elif i==37:L(x,y,[(0,h*.54),(rad*.88,h*.55),(rad,h*.68),(rad*.82,h*.93),(rad*.4,h*1.03),(0,h*1.05)],'mushcap',irr=.08)
    elif i==38:
     L(x,y,[(0,h*.46),(rad*.36,h*.48),(rad*.65,h*.64),(rad*.51,h*1.02),(rad*.23,h*1.25),(0,h*1.27)],'walnut',irr=.22)
     for j in range(max(6,int(20*M.d))):
      aa=j*2.399963;rr=rad*.46;zz=h*(.63+(j%6)*.10);b(x+rr*cos(aa),y+rr*sin(aa),zz,.004,.004,.005,'darkbread',n=5,r=2)
    elif i==39:L(x+.017,y,[(0,h*.48),(rad*.97,h*.60),(rad,h*.68),(rad*.65,h*.79),(0,h*.72)],'mushflesh',irr=.15,ell=.65,angle=a)
    else:L(x,y,[(0,h*.53),(rad*.88,h*.53),(rad,h*.56),(rad*.93,h*.64),(rad*.60,h*.72),(0,h*.73)],'mushcap',irr=.14)
    if i in (36,39,40) and M.d>.3:
     for k in range(7):
      t=k*2*pi/7;M.tube([(x+.009*cos(t),y+.009*sin(t),h*.53),(x+rad*.85*cos(t),y+rad*.85*sin(t),h*.58)],.0015,'cream',4)
 elif i in (42,43,44,45,46,47,48,49,62):
  col={42:'sweetroot',43:'earthroot',44:'earthroot',45:'carrot',46:'cream',47:'beet',48:'cream',49:'radish',62:'squash'}[i]
  for j,(x,y,a) in enumerate([(-.044,.022,.65),(.044,.013,-.55),(.0,-.044,.11)]):
   if i in (42,43,44,45,48):
    length={42:.090,43:.118,44:.12,45:.105,48:.105}[i];width={42:.032,43:.027,44:.038,45:.023,48:.027}[i]
    if i in (45,48):
     # tapered root form with a clipped green crown
     pts=[(x+(k/5-.5)*length*cos(a),y+(k/5-.5)*length*sin(a),.007+width*(1-k/5)*.46) for k in range(6)]
     tapered_root(M,x,y,length,width,col,a)
     for k in range(3):leaf(M,pts[0][0],pts[0][1],.021,.044,.010,a+pi+(k-1)*.6,'leaf',.014)
    else:sphere(M,x,y,width*.62,length*.53,width*.51,width*.60,col,a,irr=.20 if i in (43,44) else .09)
   else:
    rr=.038 if i!=49 else .025;z=fruit(M,x,y,rr,col,'root' if i==62 else 'onion',angle=a)
    for k in range(3):leaf(M,x,y,z,.055,.014,a+k*1.7,'beet' if i==47 else 'leaf',.014)
  if i in (42,43,47,62):cutdisk(M,.061,-.042,.003,.023,col,{42:'carrot',43:'white',47:'beetcut',62:'cream'}[i],.3,4)
 elif i==50:
  fruitset(M,'onion','bread',.037,3);cutdisk(M,.063,-.048,.003,.030,'bread','white',.1,3)
  for j in range(3):T(.063,-.048,.018,.007+j*.006,.0012,'onion',segments=max(7,M.n//2))
 elif i==51:
  for j,(x,y,a) in enumerate([(-.04,.03,.7),(.037,.017,.35),(-.008,-.042,.8)]):
   pod(M,x,y,.004,.115,.023,'leekwhite',a,0,4)
   for k in range(3):leaf(M,x+.045*cos(a),y+.045*sin(a),.018,.094,.019,a+.22*(k-1),'leekgreen',.035)
 elif i in (52,53,60):
  if i==52:sphere(M,0,0,.045,.067,.063,.043,'cabbage',irr=.09)
  for j in range(max(6,int((24 if i==52 else 18)*M.d))):
   a=j*2.399963;rr=.036 if i==52 else .055
   oval_leaf(M,rr*cos(a),rr*sin(a),.012+(j%4)*.009,.083 if i==52 else .105,.049 if i!=60 else .035,a,'cabbage' if i==52 else ('lettuce' if i==53 else 'leaf'),.24 if i==53 else .035)
  if i==52:cutdisk(M,.072,-.045,.003,.032,'cabbage','cream',0,7)
 elif i==54:
  for x,y,a in [(-.03,.023,.6),(.036,-.022,-.6)]:sphere(M,x,y,.025,.084,.027,.025,'cucumber',a,irr=.09)
  cutdisk(M,.071,.034,.003,.024,'cucumber','peargreen',.1,7)
 elif i==55:
  sphere(M,0,0,.055,.067,.065,.052,'pumpkin',irr=.06)
  for j in range(8 if M.d>.3 else 5):
   a=j*2*pi/8;sphere(M,.041*cos(a),.041*sin(a),.053,.041,.027,.049,'pumpkin',a,irr=.04)
  stem(M,0,0,.106,.026,.6,'leaf');cutdisk(M,.068,-.057,.004,.035,'pumpkin','gold',.2,5)
 elif i==56:
  sphere(M,-.017,-.015,.043,.046,.041,.043,'squash',.8);L(-.017,-.015,[(0,.031),(.037,.032),(.027,.071),(.020,.103),(.018,.119),(0,.119)],'squash',irr=.07)
  stem(M,-.017,-.015,.119,.012,.8,'darkbread');cutdisk(M,.054,-.037,.004,.030,'squash','cream',.4,5)
 elif i==57:
  for x,y in [(-.034,.021),(.033,.025),(0,-.042)]:
   z=fruit(M,x,y,.039,'tomato','apple')
   for j in range(5):leaf(M,x,y,z,.024,.010,j*2*pi/5,'leaf',.004)
 elif i==58:
  fruitset(M,'eggplant','eggplantskin',.036,2)
  for x,y in [(-.029,.019),(.030,.016)]:
   for j in range(4):leaf(M,x,y,.082,.033,.014,j*pi/2,'leaf',.010)
 elif i==59:
  for j in range(4 if M.d>.3 else 3):
   x=(j-1.5)*.033;y=(j%2)*.020-.01;a=.18*(j-1)
   # long conical pentagonal pod and pointed apex
   vv=[];ff=[];N=5
   for z,rad in [(0,.007),(.014,.012),(.060,.008),(.095,.001)]:
    for k in range(N):
     t=2*pi*k/N;xx=(z-.047)*cos(a)+rad*sin(t)*sin(a);yy=(z-.047)*sin(a)-rad*sin(t)*cos(a);vv.append((x+xx,y+yy,.012+rad*cos(t)))
   for k in range(3):
    for j in range(N):ff.append((k*N+j,k*N+(j+1)%N,(k+1)*N+(j+1)%N,(k+1)*N+j))
   ff+=[tuple(reversed(range(N))),tuple(range(3*N,4*N))];M.append(vv,ff,'okra',.10)
  cutdisk(M,.055,-.045,.003,.016,'okra','white',0,5)
 elif i==61:
  for j in range(5 if M.d>.3 else 3):
   y=(j-2)*.019;pod(M,0,y,.006,.175,.017,'cane',.15,0,5)
   for k in range(4):
    x=(k-1.5)*.042;T(x*cos(.15)-y*sin(.15),x*sin(.15)+y*cos(.15),.019,.009,.0017,'darkbread',segments=max(5,M.n//2))
  cutdisk(M,.073,-.046,.003,.010,'cane','caneflesh',0,4)
 elif i in (63,64,65,66,67,70,78):
  # visually distinct stock container and detached sample for food inventory
  if i in (63,70):
   L(-.037,.016,[(0,.002),(.039,.002),(.045,.018),(.043,.080),(.033,.113),(.034,.117),(.028,.119),(.022,.088),(0,.087)],'sack',irr=.12)
   L(-.037,.016,[(0,.087),(.027,.087),(.028,.104),(0,.11)],'flour' if i==63 else 'sugarcrystal',irr=.10)
  elif i==78:
   L(-.04,.016,[(0,.002),(.040,.002),(.043,.006),(.043,.097),(.040,.100),(0,.100)],'steel')
   L(-.04,.016,[(0,.101),(.037,.101),(.038,.104),(0,.105)],'cream')
  else:
   L(-.025,.02,[(0,.002),(.047,.002),(.061,.026),(.061,.030),(.056,.029),(.042,.008),(0,.008)],'sack')
   L(-.025,.02,[(0,.009),(.042,.009),(.046,.029),(0,.034)],'grainflake',irr=.08)
  if i in (63,78):
   L(.042,-.038,[(0,.002),(.038,.002),(.040,.013),(.027,.030),(0,.041)],'flour',irr=.17)
  elif i==70:
   for k in range(max(6,int(25*M.d))):
    a=k*2.399963;rr=.033*math.sqrt(k/25);B(.050+rr*cos(a),-.033+rr*sin(a),.007,.004,.004,.006,'sugarcrystal',a,.06)
  else:
   for j in range(max(8,int(36*M.d))):
    a=j*2.399963;rr=.043*math.sqrt(j/36);x=.045+rr*cos(a);y=-.04+rr*sin(a)
    if i==64:B(x,y,.007,.010,.006,.002,'brownrice',a,.25)
    elif i==65:b(x,y,.007,.014,.007,.0025,'grainflake',a,n=6,r=3)
    elif i==66:b(x,y,.009,.011,.008,.008,'cream',a,n=6,r=3,irr=.22)
    else:
     b(x,y,.007,.012,.006,.006,'yellowrice',a,n=6,r=3)
     if j%2==0 and M.d>.3:M.tube([(x,y,.010),(x+.004*cos(a),y+.004*sin(a),.022)],.0013,'leaflight',4)
 elif i==68:
  for j in range(max(9,int(32*M.d))):
   y=(j%8-3.5)*.005;z=.003+(j//8)*.004
   M.tube([(-.095,y,z),(.095,y,z+.0004*sin(j))],.0022,'gold',4)
  B(-.022,0,.012,.009,.026,.012,'sack',0,.12)
 elif i==69:
  for x,y in [(-.040,.029),(.044,-.029)]:
   for k in range(max(4,int(11*M.d))):
    a=k*2.399963;rr=.010+.003*k;T(x,y,.006+(k%3)*.004,rr,.0024,'cream',ell=.83,angle=a,segments=max(8,M.n//2))
 elif i==71:
  L(-.025,.015,[(0,.002),(.043,.002),(.048,.024),(.048,.080),(.032,.101),(.034,.115),(.031,.117),(0,.117)],'darkcurry',irr=.015)
  L(-.025,.015,[(0,.117),(.034,.117),(.035,.125),(0,.125)],'darkbread')
  L(.050,-.034,[(0,.002),(.033,.002),(.036,.014),(.030,.019),(0,.020)],'brass');L(.05,-.034,[(0,.019),(.030,.020),(0,.021)],'syrup')
 elif i==72:
  for j in range(max(6,int(16*M.d))):
   a=j*2.399963;rr=.059*math.sqrt(j/16);x=rr*cos(a);y=rr*sin(a)
   L(x,y,[(0,.002),(.018,.002),(.021,.006),(.020,.012),(0,.013)],['syrup','carrot','bread'][j%3],irr=.24,ell=.70,angle=a)
 elif i in (73,74,83):
  col={73:'jam',74:'jar',83:'syrup'}[i]
  L(-.032,.014,[(0,.002),(.043,.002),(.046,.009),(.044,.079),(.036,.089),(.036,.100),(.031,.102),(.029,.086),(0,.084)],col,irr=.02)
  L(-.032,.014,[(0,.085),(.032,.085),(.033,.091),(0,.092)],'jam' if i==73 else ('mustard' if i==74 else 'gold'))
  L(.043,.047,[(0,.002),(.031,.002),(.033,.008),(0,.009)],'steel')
  if i==73:
   S(.04,-.034,.008,.029,'jam','bean',15,.007)
  elif i==74:
   for j in range(4):pod(M,.021+j*.016,-.040,.002,.045,.014,'cucumber',.55+j*.30,.005,4)
  else:
   # hexagonal wax section separate from honey jar
   for j in range(3 if M.d>.3 else 2):
    for k in range(3 if M.d>.3 else 2):
     x=.019+k*.018;y=-.053+j*.016
     L(x,y,[(0,.002),(.010,.002),(.010,.019),(.008,.020),(.007,.004),(0,.004)],'gold',n=6)
 elif i in (75,76):
  if i==75:
   L(0,.017,[(0,.002),(.044,.002),(.045,.006),(.045,.083),(.041,.084),(.041,.011),(0,.011)],'steel')
   L(0,.017,[(0,.060),(.040,.060),(.040,.070),(0,.070)],'kidney')
   S(0,.017,.075,.033,'kidney','bean',29,.005)
   L(.06,-.049,[(0,.002),(.040,.002),(.041,.005),(0,.006)],'steel')
  else:
   B(0,.008,.021,.070,.042,.020,'steel',.04,.23);B(0,.008,.042,.065,.037,.004,'gold',.04,.21)
   for j in range(3):sphere(M,(j-1)*.040,.008,.047,.017,.030,.007,'fishskin',.04,irr=.07)
   B(.025,-.057,.005,.068,.039,.003,'steel',.18,.20)
 elif i==77:
  L(0,0,[(0,.002),(.032,.002),(.035,.008),(.035,.105),(.023,.120),(.012,.131),(.012,.166),(.014,.168),(0,.168)],'oil')
  L(0,0,[(0,.168),(.015,.168),(.016,.179),(0,.179)],'darkplate');B(.0,-.034,.055,.022,.002,.028,'cream',0,.18)
 elif i==79:
  B(-.012,.0,.011,.067,.044,.010,'chocolate',.14,.08)
  for j in range(4):
   for k in range(3):
    x=(j-1.5)*.031;y=(k-1)*.026;B(x,y,.023,.013,.011,.005,'chocolate',.14,.12)
  B(.066,-.04,.010,.016,.028,.007,'chocolate',-.2,.11)
 elif i==81:
  L(-.027,.014,[(0,.002),(.064,.002),(.065,.010),(.064,.045),(0,.049)],'gold',irr=.025)
  # wedge with radial cut surfaces
  vs=[(.027,-.018,.002),(.091,-.052,.002),(.091,.017,.002),(.027,-.018,.043),(.091,-.052,.043),(.091,.017,.043)]
  M.append(vs,[(0,2,1),(3,4,5),(0,1,4,3),(1,2,5,4),(2,0,3,5)],'cream',.035)
  S(.073,-.018,.045,.016,'nut','bean',7,.003)
 elif i==82:
  B(-.015,.005,.024,.061,.039,.023,'cream',.12,.10);B(.029,.013,.048,.021,.037,.005,'gold',.12,.10)
  B(-.043,-.002,.007,.038,.047,.003,'ceramic',.12,.03);B(.069,-.046,.010,.020,.026,.008,'cream',-.3,.13)
 elif i==84:
  L(0,0,[(0,.002),(.045,.002),(.047,.008),(.046,.099),(.035,.113),(.031,.126),(.032,.130),(.029,.132),(.026,.116),(0,.112)],'steel')
  L(0,0,[(0,.114),(.027,.114),(.028,.117),(0,.118)],'milk')
  for x in [-.046,.046]:T(x,0,.095,.014,.003,'steel',segments=max(8,M.n//2))
 elif i in (85,86,87):
  if i==85:
   for x,y,a in [(-.042,.022,.3),(.036,-.04,-.6)]:
    sphere(M,x,y,.027,.064,.046,.024,'beef',a,irr=.14)
    for j in range(max(3,int(10*M.d))):
     aa=j*2.399963;rr=.041;T(x+rr*.65*cos(aa),y+rr*.60*sin(aa),.044,.005,.0013,'fat',ell=.75,segments=max(6,M.n//2))
  elif i==86:
   B(-.018,.017,.033,.081,.047,.032,'smoked',.13,.19)
   for j in range(3):B(.045+j*.022,-.038,.014,.012,.035,.011,'beef',.1,.18)
  else:
   for j in range(6 if M.d>.3 else 3):B((j%3-1)*.047,(j//3-.5)*.052,.009,.028,.012,.008,'smoked',j*.8,.22)
 elif i==88:
  for j in range(6 if M.d>.3 else 3):B((j%3-1)*.046,(j//3-.5)*.055,.005+j*.001,.027,.035,.002,'cream',j*.19,.08)
 elif i==89:
  L(-.025,.017,[(0,.002),(.046,.002),(.051,.008),(.055,.064),(.041,.084),(.036,.087),(.036,.094),(.031,.094),(0,.092)],'brass',irr=.02)
  L(-.025,.017,[(0,.092),(.036,.092),(.036,.097),(0,.098)],'darkcurry')
  L(.055,-.035,[(0,.002),(.032,.002),(.036,.010),(.035,.014),(0,.014)],'brass')
  L(.055,-.035,[(0,.014),(.030,.014),(0,.015)],'darkcurry')
  M.tube([(.055,-.034,.013),(.082,-.024,.026),(.103,-.011,.031)],.003,'steel',4)
 elif i in (90,91,92):
  for x,y,a in [(-.035,.025,.18),(.037,-.035,-.38)]:
   col='salmon' if i==91 else ('bread' if i==92 else 'codflesh')
   # non-graphic cut fillet, broad shoulder tapering towards tip, striation
   poly=[(-.062,-.040),(-.035,-.049),(.020,-.036),(.060,-.018),(.065,.014),(.012,.043),(-.048,.046)] if i==91 else ([(-.085,-.022),(-.065,-.031),(.010,-.018),(.078,-.007),(.068,.008),(.005,.018),(-.066,.029)] if i==92 else [(-.075,-.030),(-.057,-.042),(.016,-.029),(.073,-.007),(.069,.010),(.005,.024),(-.057,.041)])
   v=[(x+xx*cos(a)-yy*sin(a),y+xx*sin(a)+yy*cos(a),z) for z in [.002, (.026 if i==91 else (.019 if i==90 else .012))] for xx,yy in poly];N=len(poly);ff=[tuple(reversed(range(N))),tuple(range(N,2*N))]+[(j,(j+1)%N,(j+1)%N+N,j+N) for j in range(N)];M.append(v,ff,col,.11)
   for j in range(4 if M.d>.3 else (2 if M.d>.1 else 0)):
    xx=(-.045+j*.024);z=.028 if i==91 else (.021 if i==90 else .014);M.tube([(x+xx*cos(a)-.026*sin(a),y+xx*sin(a)+.026*cos(a),z),(x+(xx+.012)*cos(a),y+(xx+.012)*sin(a),z),(x+xx*cos(a)+.026*sin(a),y+xx*sin(a)-.026*cos(a),z)],.0016,'fat' if i==91 else 'cream',4)
 elif i==93:
  L(0,0,[(0,.002),(.048,.002),(.063,.021),(.062,.024),(.055,.024),(.043,.008),(0,.008)],'ceramic')
  L(0,0,[(0,.008),(.053,.009),(.054,.022),(0,.026)],'roe',irr=.05);S(0,0,.030,.044,'roe','bean',48,.0045)
 elif i==94:
  for j in range(5 if M.d>.3 else 3):B(0,0,.004+j*.004,.066,.047,.002,'nori',.04*j,.06)
 elif i==95:
  for j in range(max(4,int(13*M.d))):
   a=j*2.399963;rr=.035*math.sqrt(j/13);ribbon(M,rr*cos(a),rr*sin(a),.006+j*.001,.160,.032,a)
 elif i in (96,97,98,103):
  for j,(x,y,a) in enumerate([(-.045,.021,.2),(.038,.020,.85),(.004,-.044,-.8)]):
   rad={96:.041,97:.043,98:.036,103:.041}[i];ell={96:.92,97:.77,98:.56,103:.69}[i];col={96:'shellcream',97:'shellgray',98:'shellblue',103:'shellcream'}[i]
   L(x,y,[(0,.003),(.041*.45,.005),(rad,.018),(rad*.98,.025),(rad*.83,.023),(rad*.46,.009),(0,.009)],col,irr=.15 if i==97 else .05,ell=ell,angle=a)
   sphere(M,x,y,.018,rad*.55,rad*.52*ell,.012,'codflesh' if i!=98 else 'orange',a,irr=.08)
   if i==96:B(x-.037*cos(a),y-.037*sin(a),.008,.013,.016,.006,col,a,.17)
   if i==103:L(x+.017*cos(a),y+.017*sin(a),[(0,.024),(rad*.87,.025),(rad*.9,.031),(rad*.65,.044),(0,.047)],col,irr=.045,ell=.69,angle=a)
   for k in range(5 if M.d>.3 else 2):
    t=k*pi/5+a;M.tube([(x,y,.009),(x+rad*.95*cos(t),y+rad*.95*sin(t)*ell,.024)],.0015,col,4)
 elif i==99:
  for x,y,a in [(-.043,.035,.32),(.043,.032,-.65),(.003,-.047,1.05)]:
   pts=[(x+.030*cos(a+t),y+.030*sin(a+t),.012+.005*sin(t)) for t in [j*.36 for j in range(8)]]
   M.tube(pts,.011,'shrimp',max(6,M.n//2))
   for pt in pts[1::2]:b(*pt,.012,.012,.010,'shrimp',n=6,r=3)
 elif i==100:
  sphere(M,0,0,.027,.069,.032,.025,'shrimp',.25,irr=.06)
  for j in range(4):
   x=(j-1.5)*.023;y=x*.25;b(x,y,.038,.017,.028,.019,'shrimp',.2,n=8,r=4)
  for a in [-.55,.05,.65]:leaf(M,.068,.017,.014,.055,.022,a,'chicken',.005)
 elif i==101:
  for x,y in [(-.046,.033),(.045,.032),(.005,-.043)]:
   T(x,y,.009,.027,.008,'codflesh',ell=.88,angle=.20,segments=max(7,M.n))
 elif i==102:
  for j in range(5 if M.d>.3 else 3):
   a=j*2.399963;rr=.038;x=rr*cos(a);y=rr*sin(a);b(x,y,.019,.027,.016,.018,'codflesh',a,n=8,r=4);leaf(M,x,y,.034,.035,.012,a,'shrimp',.004)
 else:raise ValueError(i)
