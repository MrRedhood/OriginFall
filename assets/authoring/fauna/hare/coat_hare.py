"""Original European brown hare natural reddish agouti coat, black terminal ears and dorsal tail, pale underside and subtle ear interior."""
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
 P=P/.29;x,y,z=P.T;n=len(x);ax=np.abs(x)
 R=np.array([[.813,-.469,.342],[.544,.782,-.305],[-.122,.411,.903]]);Q=P@R
 broad=.65*noise3(Q,.29,530261)+.35*noise3(P,.17,530262);mid=noise3(Q,.063,530263);fine=noise3(Q,.023,530264)
 # European brown hare autumn/summer agouti: chestnut, black-peppered dorsal and flanks, creamy belly.
 col=np.broadcast_to(np.array([.230,.124,.064]),(n,3)).copy()
 dorsal=smooth(.89,1.12,z)*smooth(.24,.065,ax);col=mix(col,(.104,.063,.036),dorsal*.88)
 flank=smooth(.13,.25,ax)*smooth(.53,.82,z);col=mix(col,(.345,.201,.086),flank*.67)
 belly=smooth(.58,.29,z)*smooth(.25,.065,ax);col=mix(col,(.556,.478,.345),belly*.91)
 throat=np.exp(-((y+.65)/.24)**2-((z-.63)/.18)**2)*smooth(.17,.04,ax);col=mix(col,(.464,.342,.190),throat*.55)
 face=smooth(-.83,-1.25,y)*smooth(.72,1.05,z);col=mix(col,(.270,.136,.062),face*.72)
 eye=np.exp(-((ax-.137)/.075)**2-((y+1.029)/.12)**2-((z-1.04)/.080)**2);col=mix(col,(.374,.234,.108),eye*.61)
 muzzle=np.exp(-((y+1.27)/.105)**2-((z-.86)/.078)**2);col=mix(col,(.517,.428,.301),muzzle*.63)
 lip=np.exp(-((z-.818-.02*np.clip((y+1.25)/.17,0,1))/.010)**2)*smooth(-1.12,-1.24,y)*smooth(-1.32,-1.25,y)*smooth(.012,.040,ax);col=mix(col,(.047,.028,.014),lip*.78)
 leg=smooth(.46,.10,z);col=mix(col,(.235,.131,.064),leg*.70)
 # Hare tail is longer with black top and pale underside.
 tail=smooth(.87,1.11,y);tailtop=tail*smooth(.70,.78,z);col=mix(col,(.029,.022,.016),tailtop*.95)
 tailunder=tail*smooth(.74,.65,z);col=mix(col,(.64,.572,.441),tailunder*.96)
 # Broken elongated agouti guard hair pigmentation, black tip streaks mixed with warm underfur.
 mottle=.58*noise3(Q,.030,532111)+.42*noise3(P,.014,532112)
 dark=smooth(.46,.83,mottle)*.56
 dark*=.76+.24*smooth(.64,.99,z)
 col=mix(col,(.066,.041,.022),dark)
 t=np.clip((z-1.148)/.574,0,1);cx=.073+.123*t;cy=-.824+.150*t
 emask=smooth(1.15,1.24,z)*smooth(.20,.07,np.abs(ax-cx))
 ein=emask*smooth(cy+.005,cy-.029,y)*smooth(.074,.030,np.abs(ax-cx))*smooth(1.21,1.32,z)*smooth(1.65,1.54,z)
 col=mix(col,(.25,.147,.069),emask*.73);col=mix(col,(.321,.158,.097),ein*.82)
 # Distinct broad black terminal patch is characteristic of brown hare, painted on both actual ear sides.
 tip=smooth(1.54,1.64,z);col=mix(col,(.016,.013,.010),tip*.98)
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
 if im.name=='hare_coat_atlas':
  im.pixels.foreach_set(albedo.reshape(-1));im.filepath_raw=str(out/'hare_guardhair_atlas.png');im.file_format='PNG';im.save();im.pack()
 elif im.name=='hare_coat_normal':
  im.pixels.foreach_set(normal.reshape(-1));im.filepath_raw=str(out/'hare_guardhair_normal.png');im.file_format='PNG';im.save();im.pack()
for o in bpy.data.objects:
 if not o.name.startswith('FAU-000032_') or o.type!='MESH':continue
 v=np.empty(len(o.data.vertices)*3,dtype=np.float32);o.data.vertices.foreach_get('co',v);P=v.reshape(-1,3);C=colors(P)
 regions={g.index:g.name[len('_region_'):] for g in o.vertex_groups if g.name.startswith('_region_')}
 labels=[next((regions[g.group] for g in v.groups if g.group in regions),'body') for v in o.data.vertices]
 for poly in o.data.polygons:
  for li in poly.loop_indices:
   ix=o.data.loops[li].vertex_index
   if labels[ix]=='body' or labels[ix].startswith('ear'):continue
   u,w=o.data.uv_layers.active.data[li].uv;tile=int(u>=.5)+2*int(w>=.5)
   C[ix]=[(.38,.29,.20,1),(.13,.095,.066,1),(.018,.013,.009,1),(.072,.038,.012,1)][tile]
   if labels[ix]=='whisker':C[ix]=(.76,.73,.65,1)
   
   elif tile==2 and P[ix,1]/.29<-1.283 and abs(P[ix,0]/.29)<.055:C[ix]=(.080,.052,.044,1)
 layer=o.data.color_attributes.new(name='HareCoat',type='FLOAT_COLOR',domain='POINT');layer.data.foreach_set('color',C.astype(np.float32).reshape(-1))
for mat in bpy.data.materials:
 if not mat.use_nodes or 'Hare natural' not in mat.name:continue
 nt=mat.node_tree;bs=nt.nodes.get('Principled BSDF');bs.inputs['Roughness'].default_value=.86;nt.links.remove(bs.inputs['Base Color'].links[0]);v=nt.nodes.new('ShaderNodeVertexColor');v.layer_name='HareCoat'
 atlas=next(n for n in nt.nodes if n.type=='TEX_IMAGE' and n.image and n.image.name.endswith('coat_atlas'));m=nt.nodes.new('ShaderNodeMixRGB');m.blend_type='MULTIPLY';m.inputs[0].default_value=.70;nt.links.new(v.outputs['Color'],m.inputs[1]);nt.links.new(atlas.outputs['Color'],m.inputs[2]);nt.links.new(m.outputs['Color'],bs.inputs['Base Color'])
bpy.ops.wm.save_as_mainfile(filepath=str(out/'Hare_working.blend'),compress=True)
print('HARE_COAT_OK',flush=True)
