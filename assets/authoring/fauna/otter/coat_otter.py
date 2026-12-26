"""Original Eurasian otter dark chocolate fur and subtle pale throat."""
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
 P=P/.35;x,y,z=P.T;n=len(x);ax=np.abs(x)
 R=np.array([[.813,-.469,.342],[.544,.782,-.305],[-.122,.411,.903]]);Q=P@R
 broad=.65*noise3(Q,.29,540261)+.35*noise3(P,.17,540262);mid=noise3(Q,.063,540263);fine=noise3(Q,.023,540264)
 # Eurasian river otter: dark chocolate dorsal guard hairs, pale buff-gray throat,
 # pale lower cheek and chin blending irregularly into brown flanks.
 col=np.broadcast_to(np.array([.060,.033,.018]),(n,3)).copy()
 dorsal=smooth(.47,.73,z);col=mix(col,(.031,.020,.014),dorsal*.80)
 flank=smooth(.14,.25,ax)*smooth(.32,.52,z);col=mix(col,(.118,.065,.035),flank*.58)
 belly=smooth(.39,.23,z)*smooth(.25,.055,ax);col=mix(col,(.179,.119,.073),belly*.72)
 throat=smooth(-.52,-.90,y)*smooth(.47,.37,z)*smooth(.21,.10,ax);col=mix(col,(.50,.40,.28),throat*.91)
 cheek=smooth(-1.04,-1.37,y)*smooth(.53,.44,z);col=mix(col,(.52,.42,.32),cheek*.90)
 muzzle=np.exp(-((y+1.48)/.12)**2-((z-.435)/.047)**2);col=mix(col,(.53,.43,.32),muzzle*.55)
 eye=np.exp(-((ax-.18)/.08)**2-((y+1.262)/.12)**2-((z-.577)/.08)**2);col=mix(col,(.034,.020,.012),eye*.60)
 lip=np.exp(-((z-.400)/.010)**2)*smooth(-1.30,-1.49,y)*smooth(-1.58,-1.49,y);col=mix(col,(.012,.009,.007),lip*.83)
 paws=smooth(.16,.045,z);col=mix(col,(.049,.031,.022),paws*.80)
 ear=np.exp(-((ax-.152)/.057)**2-((y+1.03)/.07)**2-((z-.66)/.06)**2);col=mix(col,(.054,.031,.019),ear*.65)
 mottle=.55*noise3(Q,.035,543111)+.45*noise3(P,.016,543112)
 col=mix(col,(.035,.021,.014),smooth(.51,.87,mottle)*.31)
 grain=.19*(broad-.5)+.16*(mid-.5)+.11*(fine-.5)
 return np.column_stack([np.clip(col*(1+grain[:,None]),.006,.82),np.ones(n)])
# Replace the seed atlas with irregular directional guard-hair strata, not a repeated sine grid.
N=1024;tile=512;rng=np.random.default_rng(54026013)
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
 if im.name=='otter_coat_atlas':
  im.pixels.foreach_set(albedo.reshape(-1));im.filepath_raw=str(out/'otter_guardhair_atlas.png');im.file_format='PNG';im.save();im.pack()
 elif im.name=='otter_coat_normal':
  im.pixels.foreach_set(normal.reshape(-1));im.filepath_raw=str(out/'otter_guardhair_normal.png');im.file_format='PNG';im.save();im.pack()
for o in bpy.data.objects:
 if not o.name.startswith('FAU-000034_') or o.type!='MESH':continue
 v=np.empty(len(o.data.vertices)*3,dtype=np.float32);o.data.vertices.foreach_get('co',v);P=v.reshape(-1,3);C=colors(P)
 regions={g.index:g.name[len('_region_'):] for g in o.vertex_groups if g.name.startswith('_region_')}
 labels=[next((regions[g.group] for g in v.groups if g.group in regions),'body') for v in o.data.vertices]
 # Entire muscular tail is furred, no beaver-style scalation.
 tail=np.asarray([a=='tail' for a in labels]);x,y,z=(P/.35).T
 if np.any(tail):
  taper=smooth(.85,2.43,y);shade=mix((.071,.040,.022),(.040,.026,.016),taper)
  C[tail,:3]=shade[tail]*(1+.16*(noise3(P/.35,.027,543113)[tail,None]-.5))
 for poly in o.data.polygons:
  for li in poly.loop_indices:
   ix=o.data.loops[li].vertex_index
   if labels[ix] in ('body','tail'):continue
   u,w=o.data.uv_layers.active.data[li].uv;tile=int(u>=.5)+2*int(w>=.5)
   C[ix]=[(.28,.17,.095,1),(.07,.046,.028,1),(.010,.008,.006,1),(.036,.021,.012,1)][tile]
   if labels[ix]=='whisker':C[ix]=(.41,.35,.27,1)
   elif tile==2 and P[ix,1]/.35<-1.54:C[ix]=(.019,.015,.012,1)
 layer=o.data.color_attributes.new(name='OtterCoat',type='FLOAT_COLOR',domain='POINT');layer.data.foreach_set('color',C.astype(np.float32).reshape(-1))
for mat in bpy.data.materials:
 if not mat.use_nodes or 'Otter natural' not in mat.name:continue
 nt=mat.node_tree;bs=nt.nodes.get('Principled BSDF');bs.inputs['Roughness'].default_value=.86;nt.links.remove(bs.inputs['Base Color'].links[0]);v=nt.nodes.new('ShaderNodeVertexColor');v.layer_name='OtterCoat'
 atlas=next(n for n in nt.nodes if n.type=='TEX_IMAGE' and n.image and n.image.name.endswith('coat_atlas'));m=nt.nodes.new('ShaderNodeMixRGB');m.blend_type='MULTIPLY';m.inputs[0].default_value=.70;nt.links.new(v.outputs['Color'],m.inputs[1]);nt.links.new(atlas.outputs['Color'],m.inputs[2]);nt.links.new(m.outputs['Color'],bs.inputs['Base Color'])
bpy.ops.wm.save_as_mainfile(filepath=str(out/'Otter_working.blend'),compress=True)
print('BEAVER_COAT_OK',flush=True)
