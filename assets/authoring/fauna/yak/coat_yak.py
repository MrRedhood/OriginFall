"""Adult Tibetan yak long straight guard-hair coat, original natural dark brown/black long guard hair and darker
restrained nape ridge, muzzle, knee callosities and tail brush. No woolly fleece style."""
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
 x,y,z=P.T;n=len(x);ax=np.abs(x)
 R=np.array([[.813,-.469,.342],[.544,.782,-.305],[-.122,.411,.903]])
 Q=P@R;broad=.67*noise3(Q,.35,44822)+.33*noise3(P,.21,75322)
 mid=.58*noise3(Q,.092,4537)+.42*noise3(P,.059,44114);fine=noise3(Q,.025,4958)
 col=np.broadcast_to(np.array([.031,.021,.014]),(n,3)).copy()
 # Black-brown adult yak with sun-weathered warm long coat ends, no pale fleece or cartoon fur.
 dorsal=smooth(1.31,1.89,z)*smooth(.46,.10,ax)
 col=mix(col,(.012,.010,.008),dorsal*.62)
 underside=smooth(1.28,.55,z)*smooth(.28,.44,ax)
 col=mix(col,(.053,.034,.019),underside*.75)
 flanks=smooth(.22,.46,ax)*smooth(1.15,1.62,z)
 col=mix(col,(.060,.038,.018),flanks*mid*.55)
 dust=smooth(.63,.16,z)
 col=mix(col,(.061,.042,.026),dust*.44)
 # Weathered gray-black bare muzzle and dark eyelid.
 nose=smooth(-1.54,-1.77,y)*smooth(1.38,1.20,z)
 col=mix(col,(.071,.059,.047),nose*.84)
 eye=np.exp(-((ax-.18)/.060)**2-((y+1.30)/.12)**2-((z-1.45)/.065)**2)
 col=mix(col,(.011,.008,.007),eye*.64)
 lip=np.exp(-((z-1.137)/.014)**2)*smooth(-1.58,-1.69,y)*smooth(.16,.075,ax)
 col=mix(col,(.009,.007,.006),lip*.62)
 # Separate pale weathered keratin horns, dark roots and warm tan-gray shaft striations.
 hx=[.158,.29,.42,.54,.68,.78,.83,.845]
 hy=np.interp(ax,hx,[-1.265,-1.285,-1.30,-1.31,-1.305,-1.295,-1.275,-1.24])
 hz=np.interp(ax,hx,[1.59,1.625,1.66,1.72,1.77,1.85,1.96,2.02])
 hr=np.interp(ax,hx,[.099,.088,.074,.060,.046,.032,.019,.006])
 d=np.hypot(y-hy,z-hz)
 horn=smooth(.145,.22,ax)*smooth(hr*1.7,hr*.83,d)
 # Outer horn tip bends slightly inward. Capture all isolated horn material beyond the ear.
 horn=np.maximum(horn,smooth(.40,.50,ax)*smooth(1.57,1.67,z)*smooth(-1.07,-1.18,y))
 keratin=mix((.058,.038,.022),(.238,.180,.104),smooth(.20,.80,ax))
 hornrings=.10*np.sin(ax*101+z*17)*smooth(.62,.21,ax)+.045*(fine-.5)
 keratin*=1+hornrings[:,None]
 col=mix(col,keratin,horn)
 hoof=smooth(.155,.080,z);col=mix(col,(.018,.015,.012),hoof*.93)
 tail=smooth(1.10,1.28,y)*smooth(.98,.40,z);col=mix(col,(.016,.011,.007),tail*.74)
 grain=.48*(broad-.5)+.35*(mid-.5)+.24*(fine-.5)
 return np.column_stack([np.clip(col*(1+grain[:,None]),.003,.35),np.ones(n)])
# Replace the seed atlas with irregular directional guard-hair strata, not a repeated sine grid.
N=1024;tile=512;rng=np.random.default_rng(53022013)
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
 if im.name=='yak_coat_atlas':
  im.pixels.foreach_set(albedo.reshape(-1));im.filepath_raw=str(out/'yak_guardhair_atlas.png');im.file_format='PNG';im.save();im.pack()
 elif im.name=='yak_coat_normal':
  im.pixels.foreach_set(normal.reshape(-1));im.filepath_raw=str(out/'yak_guardhair_normal.png');im.file_format='PNG';im.save();im.pack()
for o in bpy.data.objects:
 if not o.name.startswith('FAU-000022_') or o.type!='MESH':continue
 v=np.empty(len(o.data.vertices)*3,dtype=np.float32);o.data.vertices.foreach_get('co',v);P=v.reshape(-1,3);C=colors(P)
 regions={g.index:g.name[len('_region_'):] for g in o.vertex_groups if g.name.startswith('_region_')}
 labels=[next((regions[g.group] for g in v.groups if g.group in regions),'body') for v in o.data.vertices]
 mask=np.asarray([a=='skirt' for a in labels]);x,y,z=P.T
 if np.any(mask):
  # Position-specific long coat strands, multiple irregular wavelengths, not fleece curls.
  rr=np.random.default_rng(54122);scoord=y+.018*np.sin(z*8+y*14)
  rnd1=np.interp(scoord,np.linspace(-1.5,1.6,110),rr.uniform(-1,1,110));rnd2=np.interp(scoord,np.linspace(-1.5,1.6,270),rr.uniform(-1,1,270))
  strand=.14*rnd1+.08*rnd2
  tips=smooth(1.1,.48,z)
  colors2=np.column_stack([.031+.011*tips,.021+.007*tips,.013+.004*tips])
  factor=smooth(1.40,.85,z)*smooth(.12,.35,np.abs(x))
  C[mask,:3]=np.clip(C[mask,:3]*(1-factor[mask,None])+colors2[mask]*(1+strand[mask,None])*factor[mask,None],.004,.15)
 for poly in o.data.polygons:
  for li in poly.loop_indices:
   ix=o.data.loops[li].vertex_index
   if labels[ix]!='head':continue
   u,w=o.data.uv_layers.active.data[li].uv;tile=int(u>=.5)+2*int(w>=.5)
   C[ix]=[(.10,.057,.031,1),(.13,.075,.045,1),(.005,.003,.002,1),(.017,.008,.003,1)][tile]
 layer=o.data.color_attributes.new(name='YakCoat',type='FLOAT_COLOR',domain='POINT');layer.data.foreach_set('color',C.astype(np.float32).reshape(-1))
for mat in bpy.data.materials:
 if not mat.use_nodes or 'Yak natural' not in mat.name:continue
 nt=mat.node_tree;bs=nt.nodes.get('Principled BSDF');bs.inputs['Roughness'].default_value=.86;nt.links.remove(bs.inputs['Base Color'].links[0]);v=nt.nodes.new('ShaderNodeVertexColor');v.layer_name='YakCoat'
 atlas=next(n for n in nt.nodes if n.type=='TEX_IMAGE' and n.image and n.image.name.endswith('coat_atlas'));m=nt.nodes.new('ShaderNodeMixRGB');m.blend_type='MULTIPLY';m.inputs[0].default_value=.70;nt.links.new(v.outputs['Color'],m.inputs[1]);nt.links.new(atlas.outputs['Color'],m.inputs[2]);nt.links.new(m.outputs['Color'],bs.inputs['Base Color'])
bpy.ops.wm.save_as_mainfile(filepath=str(out/'Yak_working.blend'),compress=True)
print('YAK_COAT_OK',flush=True)
