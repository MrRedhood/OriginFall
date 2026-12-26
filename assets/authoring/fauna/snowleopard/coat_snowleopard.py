"""Adult snow leopard pale gray-cream rosette coat, natural warm ivory dense short guard hair and darker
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
 if not ring:return 1-smooth(.63,1.02,best),np.zeros(len(u))
 outer=1-smooth(.96,1.09,best);inner=smooth(.34+.17*r2,.49+.17*r2,best)
 broken=.48+.52*smooth(-.61,-.13,np.sin(theta*3+r1*6.28)+.31*np.sin(theta*5+r2*6.28))
 solid=smooth(.80,.94,r1);return np.maximum(outer*inner*broken,outer*solid*.90),(1-smooth(.40,.57,best))*.65*(1-solid)
def colors(P):
 P=P/.68;x,y,z=P.T;n=len(x);ax=np.abs(x)
 R=np.array([[.813,-.469,.342],[.544,.782,-.305],[-.122,.411,.903]]);Q=P@R
 broad=.65*noise3(Q,.29,530251)+.35*noise3(P,.17,530252);mid=noise3(Q,.063,530253);fine=noise3(Q,.023,530254)
 # Pale silver-gray with slight warm buff accents, creamy pale undersides, black charcoal rosettes.
 base=np.broadcast_to(np.array([.438,.426,.397]),(n,3)).copy()
 dorsal=smooth(.91,1.20,z)*smooth(.26,.06,ax)
 base=mix(base,(.235,.228,.213),dorsal*.72)
 belly=smooth(.76,.44,z)*smooth(.32,.11,ax)
 throat=np.exp(-((y+.89)/.27)**2-((z-.77)/.16)**2)*smooth(.27,.06,ax)
 inner=smooth(.235,.10,ax)*smooth(.56,.15,z)
 muzzle=np.exp(-((y+1.294)/.16)**2-((z-1.022)/.11)**2)
 eye=np.exp(-((ax-.153)/.070)**2-((y+1.21)/.105)**2-((z-1.148)/.055)**2)
 pale=np.maximum.reduce([belly,throat,inner*.72,muzzle*.89,eye*.70])
 base=mix(base,(.774,.735,.647),pale*.82)
 # Large irregular open rosettes wrap around body rather than repeating flat dots.
 angle=np.arctan2(x,(z-.824)*.94);u=y+.016*np.sin(angle*3+y*16);v=angle*.272
 pattern,center=spots(u,v,.263,.242,37,True)
 # Small solid spots on head and lower limbs, larger rings on haunches/shoulders.
 leg=(z<.57)&(ax>.125)&(((y>-.86)&(y<-.33))|((y>.42)&(y<1.02)))
 front=y<0
 cy=np.where(front,np.interp(z,[.06,.105,.22,.44,.665,.91],[-.73,-.65,-.56,-.565,-.65,-.59]),np.interp(z,[.06,.17,.305,.46,.67,.89],[.705,.785,.735,.55,.58,.67]))
 cx=np.where(front,.247,.254)*np.sign(x)
 theta=np.arctan2(x-cx,y-cy)
 sl,sc=spots(z+.019*np.sin(theta*2),theta*.073,.115,.101,41,False)
 pattern[leg]=sl[leg];center[leg]=0
 # Anatomically separate neck, forehead and cheek spot maps avoid stretched vertical makeup-like marks.
 neck=(y<-.73)&(y>-.99)&(z>.68)
 sn,cn=spots(y,z+ax*.10,.104,.091,54,False);blendneck=smooth(-.73,-.99,y)
 pattern[neck]=((1-blendneck)*pattern+blendneck*sn*.88)[neck];center[neck]*=(1-blendneck[neck])
 head=(y<-.97)&(z>.87)
 side,cs=spots(y,z+ax*.09,.071,.073,53,False);front,cf=spots(y,x,.070,.066,57,False)
 f=smooth(1.10,1.20,z)*smooth(.19,.09,ax)
 sh=(1-f)*side+f*front
 sh*=1-.99*muzzle;sh*=1-.70*eye
 sh*=.72+.28*smooth(1.04,1.16,z)
 pattern[head]=sh[head];center[head]=0
 # Nose cheeks deliberately clean with small whisker pore marks, dark lip and natural ear backing.
 for k in range(4):
  dot=np.exp(-((ax-(.041+.017*k))/.008)**2-((y+1.315-.008*k)/.028)**2-((z-(1.012-.008*(k%2)))/.008)**2)
  pattern=np.maximum(pattern,dot*.85)
 lip=np.exp(-((z-.970-.013*np.clip((y+1.30)/.21,0,1))/.009)**2)*smooth(-1.16,-1.24,y)*smooth(-1.39,-1.28,y)*smooth(.018,.055,ax)
 pattern=np.maximum(pattern,lip*.95)
 # Small rounded ears: dark dorsal edge with paler central patch, softly shaded front cup.
 ear=np.exp(-((ax-.166)/.075)**4-((y+1.025)/.066)**4-((z-1.253)/.074)**4)
 cup=np.exp(-((ax-.168)/.041)**2-((z-1.257)/.043)**2-((y+1.056)/.034)**2)
 backspot=np.exp(-((ax-.168)/.034)**2-((z-1.257)/.029)**2-((y+.996)/.029)**2)
 pattern*=1-ear
 base=mix(base,(.150,.139,.128),ear*.67);base=mix(base,(.38,.33,.31),cup*.69);base=mix(base,(.72,.68,.61),backspot*.80)
 # Thick balancing tail carries irregular dark gray ring fragments and a darker rounded end.
 tail=y>1.015
 cyx=np.interp(y,[.97,1.16,1.38,1.61,1.86,2.10,2.34,2.55,2.68],[0,0,.018,.050,.095,.159,.229,.300,.342])
 cyz=np.interp(y,[.97,1.16,1.38,1.61,1.86,2.10,2.34,2.55,2.68],[.81,.76,.66,.53,.43,.40,.44,.51,.58])
 th=np.arctan2(x-cyx,z-cyz)
 band=np.sin((y-1.02)*24.8+1.12*np.sin(th*2.2+y*4.3)+.62*np.sin(y*11)+.28*np.sin(th*5-y*6))
 tp=smooth(.11,.58,band)
 tp*=.48+.52*smooth(-.6,.20,np.cos(th*3+y*5))
 tp=np.maximum(tp,smooth(2.56,2.70,y)*.93)
 pattern[tail]=tp[tail];center[tail]=0
 base[tail]=mix(base[tail],(.593,.574,.522),np.full(np.count_nonzero(tail),.36))
 col=mix(base,(.297,.279,.247),center*(1-pale*.55))
 col=mix(col,(.015,.014,.016),np.clip(pattern,0,.96))
 grain=.16*(broad-.5)+.13*(mid-.5)+.10*(fine-.5)
 return np.column_stack([np.clip(col*(1+grain[:,None]),.005,.88),np.ones(n)])
# Replace the seed atlas with irregular directional guard-hair strata, not a repeated sine grid.
N=1024;tile=512;rng=np.random.default_rng(53025013)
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
 if im.name=='snowleopard_coat_atlas':
  im.pixels.foreach_set(albedo.reshape(-1));im.filepath_raw=str(out/'snowleopard_guardhair_atlas.png');im.file_format='PNG';im.save();im.pack()
 elif im.name=='snowleopard_coat_normal':
  im.pixels.foreach_set(normal.reshape(-1));im.filepath_raw=str(out/'snowleopard_guardhair_normal.png');im.file_format='PNG';im.save();im.pack()
for o in bpy.data.objects:
 if not o.name.startswith('FAU-000025_') or o.type!='MESH':continue
 v=np.empty(len(o.data.vertices)*3,dtype=np.float32);o.data.vertices.foreach_get('co',v);P=v.reshape(-1,3);C=colors(P)
 regions={g.index:g.name[len('_region_'):] for g in o.vertex_groups if g.name.startswith('_region_')}
 labels=[next((regions[g.group] for g in v.groups if g.group in regions),'body') for v in o.data.vertices]
 for poly in o.data.polygons:
  for li in poly.loop_indices:
   ix=o.data.loops[li].vertex_index
   if labels[ix]=='body':continue
   u,w=o.data.uv_layers.active.data[li].uv;tile=int(u>=.5)+2*int(w>=.5)
   C[ix]=[(.58,.55,.50,1),(.10,.09,.08,1),(.022,.019,.018,1),(.090,.125,.115,1)][tile]
   if labels[ix]=='whisker':C[ix]=(.80,.79,.75,1)
   elif tile==2 and P[ix,1]/.68<-1.34 and abs(P[ix,0]/.68)<.081:C[ix]=(.035,.030,.028,1)
 layer=o.data.color_attributes.new(name='SnowLeopardCoat',type='FLOAT_COLOR',domain='POINT');layer.data.foreach_set('color',C.astype(np.float32).reshape(-1))
for mat in bpy.data.materials:
 if not mat.use_nodes or 'SnowLeopard natural' not in mat.name:continue
 nt=mat.node_tree;bs=nt.nodes.get('Principled BSDF');bs.inputs['Roughness'].default_value=.86;nt.links.remove(bs.inputs['Base Color'].links[0]);v=nt.nodes.new('ShaderNodeVertexColor');v.layer_name='SnowLeopardCoat'
 atlas=next(n for n in nt.nodes if n.type=='TEX_IMAGE' and n.image and n.image.name.endswith('coat_atlas'));m=nt.nodes.new('ShaderNodeMixRGB');m.blend_type='MULTIPLY';m.inputs[0].default_value=.70;nt.links.new(v.outputs['Color'],m.inputs[1]);nt.links.new(atlas.outputs['Color'],m.inputs[2]);nt.links.new(m.outputs['Color'],bs.inputs['Base Color'])
bpy.ops.wm.save_as_mainfile(filepath=str(out/'SnowLeopard_working.blend'),compress=True)
print('SNOWLEOPARD_COAT_OK',flush=True)
