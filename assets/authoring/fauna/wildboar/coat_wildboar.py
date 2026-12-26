"""Original dark brown and black Eurasian wild boar bristle coat, leathery nasal disc, restrained highlights and ivory tusks."""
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
def colors(P):
 P=P/.55;x,y,z=P.T;n=len(x);ax=np.abs(x)
 R=np.array([[.813,-.469,.342],[.544,.782,-.305],[-.122,.411,.903]])
 Q=P@R;broad=.67*noise3(Q,.32,44824)+.33*noise3(P,.21,75324)
 mid=.58*noise3(Q,.092,4539)+.42*noise3(P,.059,44116);fine=noise3(Q,.025,4960)
 # Dark Eurasian wild boar coarse black-brown bristle coat with grizzled shoulders, brown flank and leathery muzzle.
 col=np.broadcast_to(np.array([.093,.062,.037]),(n,3)).copy()
 dorsal=smooth(1.21,1.60,z)*smooth(.42,.08,ax)
 col=mix(col,(.029,.021,.015),dorsal*.94)
 crest=smooth(1.44,1.72,z)*smooth(.18,.03,ax);col=mix(col,(.018,.014,.010),crest*.94)
 flank=smooth(.24,.48,ax)*smooth(.86,1.22,z);col=mix(col,(.137,.103,.072),flank*.72)
 shoulder=smooth(-.10,-.62,y)*smooth(.80,1.44,z);col=mix(col,(.121,.090,.055),shoulder*.45)
 ventral=smooth(.93,.58,z)*smooth(.44,.095,ax);col=mix(col,(.129,.087,.049),ventral*.50)
 face=smooth(-1.04,-1.62,y);col=mix(col,(.071,.050,.032),face*.80)
 nose=np.exp(-((y+1.80)/.117)**4-((z-.73)/.105)**4);col=mix(col,(.035,.027,.020),nose*.98)
 darkmask=np.exp(-((ax-.23)/.10)**2-((y+1.19)/.22)**2-((z-1.12)/.14)**2);col=mix(col,(.043,.030,.018),darkmask*.70)
 ear=np.exp(-((y+1.01)/.18)**2-((z-1.44)/.18)**2)*smooth(.15,.28,ax);col=mix(col,(.040,.027,.017),ear*.82)
 jaw=np.exp(-((y+1.40)/.27)**2)*smooth(.80,.65,z);col=mix(col,(.116,.081,.048),jaw*.63)
 lip=np.exp(-((z-.723+.11*np.clip((y+1.67)/.35,0,1))/.016)**2)*smooth(-1.22,-1.43,y)*smooth(-1.80,-1.64,y)*smooth(.04,.13,ax);col=mix(col,(.015,.010,.007),lip*.81)
 leg=smooth(.78,.35,z);col=mix(col,(.051,.036,.023),leg*.88)
 hoof=smooth(.145,.075,z);col=mix(col,(.017,.014,.011),hoof*.98)
 tail=smooth(1.06,1.31,y);col=mix(col,(.025,.017,.012),tail*.91)
 grain=.34*(broad-.5)+.24*(mid-.5)+.17*(fine-.5)
 return np.column_stack([np.clip(col*(1+grain[:,None]),.004,.62),np.ones(n)])
# Replace the seed atlas with irregular directional guard-hair strata, not a repeated sine grid.
N=1024;tile=512;rng=np.random.default_rng(53024013)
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
 if im.name=='wildboar_coat_atlas':
  im.pixels.foreach_set(albedo.reshape(-1));im.filepath_raw=str(out/'wildboar_guardhair_atlas.png');im.file_format='PNG';im.save();im.pack()
 elif im.name=='wildboar_coat_normal':
  im.pixels.foreach_set(normal.reshape(-1));im.filepath_raw=str(out/'wildboar_guardhair_normal.png');im.file_format='PNG';im.save();im.pack()
for o in bpy.data.objects:
 if not o.name.startswith('FAU-000029_') or o.type!='MESH':continue
 v=np.empty(len(o.data.vertices)*3,dtype=np.float32);o.data.vertices.foreach_get('co',v);P=v.reshape(-1,3);C=colors(P)
 regions={g.index:g.name[len('_region_'):] for g in o.vertex_groups if g.name.startswith('_region_')}
 labels=[next((regions[g.group] for g in v.groups if g.group in regions),'body') for v in o.data.vertices]
 mask=np.asarray([a=='horn' for a in labels]);x,y,z=(P/.55).T
 if np.any(mask):
  root=smooth(.136,.27,np.abs(x));keratin=mix((.265,.193,.108),(.49,.408,.29),root*.87)
  tips=smooth(.74,.92,z);keratin=mix(keratin,(.59,.523,.41),tips*.73)
  q=P/.55;var=.13*(noise3(q,.027,24829)-.5)+.08*(noise3(q,.012,24830)-.5)
  C[mask,:3]=np.clip(keratin[mask]*(1+var[mask,None]),.012,.65)
 for poly in o.data.polygons:
  for li in poly.loop_indices:
   ix=o.data.loops[li].vertex_index
   if labels[ix]!='head':continue
   u,w=o.data.uv_layers.active.data[li].uv;tile=int(u>=.5)+2*int(w>=.5)
   C[ix]=[(.205,.145,.083,1),(.098,.061,.030,1),(.008,.006,.004,1),(.092,.049,.020,1)][tile]
 layer=o.data.color_attributes.new(name='WildBoarCoat',type='FLOAT_COLOR',domain='POINT');layer.data.foreach_set('color',C.astype(np.float32).reshape(-1))
for mat in bpy.data.materials:
 if not mat.use_nodes or 'WildBoar natural' not in mat.name:continue
 nt=mat.node_tree;bs=nt.nodes.get('Principled BSDF');bs.inputs['Roughness'].default_value=.86;nt.links.remove(bs.inputs['Base Color'].links[0]);v=nt.nodes.new('ShaderNodeVertexColor');v.layer_name='WildBoarCoat'
 atlas=next(n for n in nt.nodes if n.type=='TEX_IMAGE' and n.image and n.image.name.endswith('coat_atlas'));m=nt.nodes.new('ShaderNodeMixRGB');m.blend_type='MULTIPLY';m.inputs[0].default_value=.70;nt.links.new(v.outputs['Color'],m.inputs[1]);nt.links.new(atlas.outputs['Color'],m.inputs[2]);nt.links.new(m.outputs['Color'],bs.inputs['Base Color'])
bpy.ops.wm.save_as_mainfile(filepath=str(out/'WildBoar_working.blend'),compress=True)
print('WILDBOAR_COAT_OK',flush=True)
