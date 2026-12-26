"""Original North American beaver rich brown fur, dark rhomboid-patterned paddle tail and naturally orange iron-enriched incisor color."""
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
 broad=.65*noise3(Q,.29,530261)+.35*noise3(P,.17,530262);mid=noise3(Q,.063,530263);fine=noise3(Q,.023,530264)
 # North American beaver: rich dense dark chocolate fur, grizzled reddish flank, lighter muzzle/undercoat.
 col=np.broadcast_to(np.array([.093,.048,.023]),(n,3)).copy()
 dorsal=smooth(.64,.95,z)*smooth(.39,.07,ax);col=mix(col,(.040,.026,.016),dorsal*.88)
 flank=smooth(.21,.39,ax)*smooth(.40,.65,z);col=mix(col,(.176,.092,.042),flank*.58)
 belly=smooth(.45,.22,z)*smooth(.37,.085,ax);col=mix(col,(.176,.119,.065),belly*.59)
 throat=np.exp(-((y+.68)/.27)**2-((z-.38)/.18)**2)*smooth(.22,.06,ax);col=mix(col,(.148,.085,.041),throat*.52)
 face=smooth(-.80,-1.27,y)*smooth(.45,.75,z);col=mix(col,(.087,.050,.029),face*.71)
 eye=np.exp(-((ax-.21)/.08)**2-((y+1.052)/.14)**2-((z-.760)/.08)**2);col=mix(col,(.047,.029,.018),eye*.68)
 muzzle=np.exp(-((y+1.25)/.145)**2-((z-.565)/.115)**2);col=mix(col,(.228,.151,.088),muzzle*.53)
 lip=np.exp(-((z-.499-.015*np.clip((y+1.27)/.25,0,1))/.012)**2)*smooth(-1.09,-1.23,y)*smooth(-1.38,-1.27,y)*smooth(.025,.088,ax);col=mix(col,(.015,.010,.007),lip*.79)
 leg=smooth(.32,.09,z);col=mix(col,(.052,.033,.021),leg*.78)
 ear=np.exp(-((ax-.17)/.066)**2-((y+.83)/.09)**2-((z-.925)/.075)**2);col=mix(col,(.056,.034,.021),ear*.77)
 mottle=.55*noise3(Q,.035,533111)+.45*noise3(P,.016,533112)
 col=mix(col,(.039,.024,.014),smooth(.51,.85,mottle)*.44)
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
 if im.name=='beaver_coat_atlas':
  im.pixels.foreach_set(albedo.reshape(-1));im.filepath_raw=str(out/'beaver_guardhair_atlas.png');im.file_format='PNG';im.save();im.pack()
 elif im.name=='beaver_coat_normal':
  im.pixels.foreach_set(normal.reshape(-1));im.filepath_raw=str(out/'beaver_guardhair_normal.png');im.file_format='PNG';im.save();im.pack()
for o in bpy.data.objects:
 if not o.name.startswith('FAU-000033_') or o.type!='MESH':continue
 v=np.empty(len(o.data.vertices)*3,dtype=np.float32);o.data.vertices.foreach_get('co',v);P=v.reshape(-1,3);C=colors(P)
 regions={g.index:g.name[len('_region_'):] for g in o.vertex_groups if g.name.startswith('_region_')}
 labels=[next((regions[g.group] for g in v.groups if g.group in regions),'body') for v in o.data.vertices]
 # Tail leathery nearly-black brown scale patches, rhomboid cross-hatched creases, random individual scale pigments.
 tail=np.asarray([a=='tail' for a in labels]);x,y,z=(P/.35).T
 if np.any(tail):
  u=(x+.46*y)/.037;w=(x-.46*y)/.037;du=np.abs(u-np.round(u));dv=np.abs(w-np.round(w));d=np.minimum(du,dv)
  seam=1-smooth(.04,.135,d);var=.18*(noise3(P/.35,.025,533113)-.5)+.12*(noise3(P/.35,.012,533114)-.5)
  skin=mix((.056,.040,.027),(.019,.014,.010),seam*.74)
  transition=smooth(.91,1.12,y);skin=mix((.103,.057,.029),skin,transition)
  C[tail,:3]=np.clip(skin[tail]*(1+var[tail,None]),.008,.20)
 for poly in o.data.polygons:
  for li in poly.loop_indices:
   ix=o.data.loops[li].vertex_index
   if labels[ix] in ('body','tail'):continue
   u,w=o.data.uv_layers.active.data[li].uv;tile=int(u>=.5)+2*int(w>=.5)
   C[ix]=[(.28,.17,.095,1),(.07,.046,.028,1),(.012,.010,.008,1),(.034,.020,.011,1)][tile]
   if labels[ix]=='whisker':C[ix]=(.19,.15,.11,1)
   elif labels[ix]=='tooth':
    # Orange enamel, darker root and paler worn lower edge (not white hare tooth).
    t=max(0,min(1,(.55-z[ix])/.11));C[ix]=(.48+.10*t,.178+.09*t,.034+.055*t,1)
   elif tile==2 and P[ix,1]/.35<-1.32:C[ix]=(.026,.022,.018,1)
 layer=o.data.color_attributes.new(name='BeaverCoat',type='FLOAT_COLOR',domain='POINT');layer.data.foreach_set('color',C.astype(np.float32).reshape(-1))
for mat in bpy.data.materials:
 if not mat.use_nodes or 'Beaver natural' not in mat.name:continue
 nt=mat.node_tree;bs=nt.nodes.get('Principled BSDF');bs.inputs['Roughness'].default_value=.86;nt.links.remove(bs.inputs['Base Color'].links[0]);v=nt.nodes.new('ShaderNodeVertexColor');v.layer_name='BeaverCoat'
 atlas=next(n for n in nt.nodes if n.type=='TEX_IMAGE' and n.image and n.image.name.endswith('coat_atlas'));m=nt.nodes.new('ShaderNodeMixRGB');m.blend_type='MULTIPLY';m.inputs[0].default_value=.70;nt.links.new(v.outputs['Color'],m.inputs[1]);nt.links.new(atlas.outputs['Color'],m.inputs[2]);nt.links.new(m.outputs['Color'],bs.inputs['Base Color'])
bpy.ops.wm.save_as_mainfile(filepath=str(out/'Beaver_working.blend'),compress=True)
print('BEAVER_COAT_OK',flush=True)
