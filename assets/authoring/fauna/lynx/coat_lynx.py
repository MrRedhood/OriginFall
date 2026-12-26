"""Adult lynx pale gray-cream rosette coat, natural warm ivory dense short guard hair and darker
restrained nape ridge, muzzle, knee callosities and tail brush. No fleece-ball style."""
import bpy,math,sys,numpy as np
from pathlib import Path
out=Path(sys.argv[sys.argv.index('--')+1]);out.mkdir(parents=True,exist_ok=True)
def smooth(a,b,x):
 t=np.clip((x-a)/(b-a),0,1);return t*t*(3-2*t)
def mix(a,b,t):return np.asarray(a)*(1-t[:,None])+np.asarray(b)*t[:,None]
def hashgrid(g,salt):
 x=g[:,0].astype(np.int64);y=g[:,1].astype(np.int64);z=g[:,2].astype(np.int64)
 h=(x*73856093)^(y*19349663)^(z*83492791)^salt;h=(h^(h>>13))*1274126177;h=h^(h>>16)
 return (h&0xffffffff)/4294967296.
def noise3(P,scale,salt):
 Q=P/scale;G=np.floor(Q).astype(np.int64);f=Q-G;f=f*f*(3-2*f);out=np.zeros(len(P))
 for i in (0,1):
  for j in (0,1):
   for k in (0,1):
    w=(f[:,0] if i else 1-f[:,0])*(f[:,1] if j else 1-f[:,1])*(f[:,2] if k else 1-f[:,2])
    out+=w*hashgrid(G+[i,j,k],salt)
 return out
def rand2(a,b,k):
 a=np.asarray(a,dtype=np.int64);b=np.asarray(b,dtype=np.int64);h=(a*73856093)^(b*19349663)^(k*83492791);h=(h^(h>>13))*1274126177;h=h^(h>>16);return (h&0xffffffff)/4294967296.
def spots(u,v,cu,cv,seed,ring):
 i=np.floor(u/cu).astype(np.int64);j=np.floor(v/cv).astype(np.int64)
 best=np.full(len(u),99.);theta=np.zeros(len(u));r1=np.zeros(len(u));r2=np.zeros(len(u))
 for a in (-1,0,1):
  for b in (-1,0,1):
   A=i+a;B=j+b;cx=(A+.23+.54*rand2(A,B,seed))*cu;cy=(B+.23+.54*rand2(A,B,seed+2))*cv
   dx=(u-cx)/(cu*(.29+.12*rand2(A,B,seed+4)));dy=(v-cy)/(cv*(.27+.12*rand2(A,B,seed+6)))
   ang=np.arctan2(dy,dx);rz=rand2(A,B,seed+8)*6.283
   d=np.hypot(dx,dy)*(1+.080*np.sin(3*ang+rz)+.060*np.sin(5*ang+rz*.62)+.028*np.sin(7*ang-rz*.3))
   m=d<best;best[m]=d[m];theta[m]=ang[m];r1[m]=rand2(A,B,seed+9)[m];r2[m]=rand2(A,B,seed+10)[m]
 if not ring:return 1-smooth(.46,.80,best),np.zeros(len(u))
 outer=1-smooth(.96,1.09,best);inner=smooth(.34+.17*r2,.49+.17*r2,best)
 broken=.48+.52*smooth(-.61,-.13,np.sin(theta*3+r1*6.28)+.31*np.sin(theta*5+r2*6.28))
 solid=smooth(.80,.94,r1);return np.maximum(outer*inner*broken,outer*solid*.90),(1-smooth(.40,.57,best))*.65*(1-solid)
def colors(P):
 P=P/.55;x,y,z=P.T;n=len(x);ax=np.abs(x)
 R=np.array([[.813,-.469,.342],[.544,.782,-.305],[-.122,.411,.903]]);Q=P@R
 broad=.65*noise3(Q,.29,530261)+.35*noise3(P,.17,530262);mid=noise3(Q,.063,530263);fine=noise3(Q,.023,530264)
 # Eurasian lynx natural warm gray-brown boreal coat, paler cheek ruff/undersides.
 base=np.broadcast_to(np.array([.365,.282,.193]),(n,3)).copy()
 dorsal=smooth(1.14,1.37,z)*smooth(.27,.07,ax)
 base=mix(base,(.233,.184,.132),dorsal*.76)
 flank=smooth(.145,.24,ax)*smooth(.89,1.23,z)
 base=mix(base,(.441,.339,.220),flank*.54)
 belly=smooth(1.03,.73,z)*smooth(.24,.09,ax)
 throat=np.exp(-((y+.77)/.25)**2-((z-1.02)/.17)**2)*smooth(.23,.045,ax)
 inner=smooth(.20,.08,ax)*smooth(.73,.25,z)
 muzzle=np.exp(-((y+1.177)/.125)**2-((z-1.25)/.10)**2)
 ruff=np.exp(-((ax-.205)/.10)**2-((y+.93)/.18)**2-((z-1.205)/.12)**2)
 eye=np.exp(-((ax-.127)/.049)**2-((y+1.067)/.083)**2-((z-1.37)/.053)**2)
 pale=np.maximum.reduce([belly,throat,inner*.70,muzzle*.96,ruff*.63,eye*.66])
 base=mix(base,(.694,.632,.513),pale*.84)
 # Eurasian lynx spots are variable solid dark flecks, not leopard rosettes.
 theta=np.arctan2(x,(z-1.06)*.94);u=y+.019*np.sin(theta*3+y*13);v=theta*.205
 pattern,_=spots(u,v,.153,.135,61,False);pattern*=.60+.34*noise3(Q,.25,530265)
 # Larger spots on shoulders and feet; cylindrical leg mapping avoids stripes.
 leg=(z<.84)&(ax>.105)&(((y>-.68)&(y<-.22))|((y>.35)&(y<.96)))
 front=y<0;cy=np.where(front,np.interp(z,[.06,.116,.28,.55,.81,1.12],[-.605,-.515,-.445,-.435,-.516,-.46]),np.interp(z,[.06,.18,.385,.55,.85,1.14],[.624,.705,.66,.46,.49,.59]))
 cx=np.where(front,.215,.228)*np.sign(x);th=np.arctan2(x-cx,y-cy)
 sl,_=spots(z+.016*np.sin(th*2),th*.060,.146,.105,65,False)
 pattern[leg]=sl[leg]*.69
 # Fine forehead and cheek flecks; clean muzzle and pointed ruff with soft natural dark left/right streaks.
 head=(y<-.80)&(z>1.18)
 sf,_=spots(y,x,.065,.060,68,False);ss,_=spots(y,z+.12*ax,.083,.076,69,False)
 f=smooth(1.26,1.39,z)*smooth(.19,.08,ax);sh=((1-f)*ss+f*sf)*(.65+.35*smooth(1.20,1.37,z))
 pattern[head]=(sh*(1-.94*muzzle)*(1-.75*eye)*(1-.75*ruff))[head]
 # Pale cheek ruff and natural dark stripe from outer eye to ruff edge, not extreme cartoon lines.
 tear=np.exp(-((y+1.06+.14*(1.36-z))/.037)**2-((ax-.132-.20*(1.36-z))/.038)**2)*smooth(1.39,1.35,z)*smooth(1.19,1.24,z)
 pattern=np.maximum(pattern,tear*.72)
 lip=np.exp(-((z-1.194-.014*np.clip((y+1.16)/.16,0,1))/.010)**2)*smooth(-1.03,-1.10,y)*smooth(-1.23,-1.15,y)*smooth(.015,.048,ax)
 pattern=np.maximum(pattern,lip*.80)
 # Tapering dark ears with characteristic pale light center patches and black terminal tuft.
 ear=np.exp(-((ax-.185)/.092)**4-((y+.864)/.078)**4-((z-1.526)/.135)**4)
 inner_ear=np.exp(-((ax-.183)/.060)**2-((z-1.515)/.075)**2-((y+.902)/.036)**2)
 pale_back=np.exp(-((ax-.185)/.045)**2-((z-1.508)/.044)**2-((y+.826)/.025)**2)
 pattern*=1-ear
 base=mix(base,(.094,.068,.046),ear*.90);base=mix(base,(.43,.34,.255),inner_ear*.82);base=mix(base,(.71,.66,.55),pale_back*.84)
 tip=smooth(1.552,1.622,z)*smooth(.12,.18,ax)*smooth(-.99,-.89,y)*smooth(-.73,-.82,y);base=mix(base,(.025,.019,.014),tip*.94)
 # Actual short black terminal tail, not rings.
 tail=y>.94;t=smooth(1.015,1.15,y)*smooth(.85,1.00,z)
 pattern[tail]=np.maximum(pattern[tail]*.40,t[tail]*.99)
 col=mix(base,(.042,.028,.020),np.clip(pattern,0,.94))
 grain=.22*(broad-.5)+.17*(mid-.5)+.14*(fine-.5)
 return np.column_stack([np.clip(col*(1+grain[:,None]),.006,.82),np.ones(n)])
# Replace the seed atlas with irregular directional guard-hair strata, not a repeated sine grid.
N=1024;tile=512;rng=np.random.default_rng(53026013)
albedo=np.ones((N,N,4),dtype=np.float32);normal=np.ones_like(albedo);normal[:]=(.5,.5,1,1)
for idx in range(4):
 yy,xx=divmod(idx,2)
 raw=rng.normal(0,1,(tile,tile)).astype(np.float32)
 # Accumulate unequal-length vertical kernels; natural correlated short strands.
 hair=raw*.30
 for k,w in [(1,.19),(2,.14),(3,.11),(5,.08),(8,.05),(11,.025)]:
  hair+=w*np.roll(raw,k,axis=0)
 hair+=(rng.normal(0,1,(tile,tile)).astype(np.float32)*.10)
 amp=.10 if idx==0 else .028
 rgb=np.clip(.90+amp*hair,.76,1.0)
 albedo[yy*tile:(yy+1)*tile,xx*tile:(xx+1)*tile,:3]=rgb[:,:,None]
 dy,dx=np.gradient(hair);nn=np.stack([-dx*.34,-dy*.27,np.ones_like(dx)],axis=-1);nn/=np.linalg.norm(nn,axis=-1,keepdims=True)
 normal[yy*tile:(yy+1)*tile,xx*tile:(xx+1)*tile,:3]=nn*.5+.5
for im in bpy.data.images:
 if im.name=='lynx_coat_atlas':
  im.pixels.foreach_set(albedo.reshape(-1));im.filepath_raw=str(out/'lynx_guardhair_atlas.png');im.file_format='PNG';im.save();im.pack()
 elif im.name=='lynx_coat_normal':
  im.pixels.foreach_set(normal.reshape(-1));im.filepath_raw=str(out/'lynx_guardhair_normal.png');im.file_format='PNG';im.save();im.pack()
for o in bpy.data.objects:
 if not o.name.startswith('FAU-000026_') or o.type!='MESH':continue
 v=np.empty(len(o.data.vertices)*3,dtype=np.float32);o.data.vertices.foreach_get('co',v);P=v.reshape(-1,3);C=colors(P)
 regions={g.index:g.name[len('_region_'):] for g in o.vertex_groups if g.name.startswith('_region_')}
 labels=[next((regions[g.group] for g in v.groups if g.group in regions),'body') for v in o.data.vertices]
 for poly in o.data.polygons:
  for li in poly.loop_indices:
   ix=o.data.loops[li].vertex_index
   if labels[ix]=='body':continue
   u,w=o.data.uv_layers.active.data[li].uv;tile=int(u>=.5)+2*int(w>=.5)
   C[ix]=[(.38,.29,.20,1),(.13,.095,.066,1),(.018,.013,.009,1),(.091,.054,.017,1)][tile]
   if labels[ix]=='whisker':C[ix]=(.76,.73,.65,1)
   elif labels[ix].startswith('ear'):C[ix]=(.009,.007,.006,1)
   elif tile==2 and P[ix,1]/.55<-1.215 and abs(P[ix,0]/.55)<.060:C[ix]=(.035,.030,.028,1)
 layer=o.data.color_attributes.new(name='LynxCoat',type='FLOAT_COLOR',domain='POINT');layer.data.foreach_set('color',C.astype(np.float32).reshape(-1))
for mat in bpy.data.materials:
 if not mat.use_nodes or 'Lynx natural' not in mat.name:continue
 nt=mat.node_tree;bs=nt.nodes.get('Principled BSDF');bs.inputs['Roughness'].default_value=.86;nt.links.remove(bs.inputs['Base Color'].links[0]);v=nt.nodes.new('ShaderNodeVertexColor');v.layer_name='LynxCoat'
 atlas=next(n for n in nt.nodes if n.type=='TEX_IMAGE' and n.image and n.image.name.endswith('coat_atlas'));m=nt.nodes.new('ShaderNodeMixRGB');m.blend_type='MULTIPLY';m.inputs[0].default_value=.70;nt.links.new(v.outputs['Color'],m.inputs[1]);nt.links.new(atlas.outputs['Color'],m.inputs[2]);nt.links.new(m.outputs['Color'],bs.inputs['Base Color'])
bpy.ops.wm.save_as_mainfile(filepath=str(out/'Lynx_working.blend'),compress=True)
print('LYNX_COAT_OK',flush=True)
