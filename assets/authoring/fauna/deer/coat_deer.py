"""Original red deer stag reddish-brown summer/autumn coat, dark rut neck, cream rump and natural bony antler pigments."""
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
 P=P/.70;x,y,z=P.T;n=len(x);ax=np.abs(x)
 R=np.array([[.813,-.469,.342],[.544,.782,-.305],[-.122,.411,.903]])
 Q=P@R;broad=.67*noise3(Q,.32,44824)+.33*noise3(P,.21,75324)
 mid=.58*noise3(Q,.092,4539)+.42*noise3(P,.059,44116);fine=noise3(Q,.025,4960)
 # Natural red deer warm reddish brown coat, darker russet rut neck, pale cream rump and chin.
 col=np.broadcast_to(np.array([.205,.097,.045]),(n,3)).copy()
 dorsal=smooth(1.53,1.97,z)*smooth(.37,.09,ax);col=mix(col,(.101,.047,.023),dorsal*.82)
 flank=smooth(.22,.37,ax)*smooth(1.18,1.52,z);col=mix(col,(.302,.153,.071),flank*.62)
 ventral=smooth(1.40,1.04,z)*smooth(.35,.09,ax);col=mix(col,(.274,.154,.087),ventral*.72)
 neck=smooth(-.55,-.94,y)*smooth(1.29,1.75,z)*smooth(-1.26,-1.16,y)
 col=mix(col,(.091,.046,.024),neck*.91)
 mane=np.exp(-((y+.96)/.18)**2-((z-1.69)/.30)**2)*smooth(.26,.04,ax);col=mix(col,(.054,.029,.017),mane*.72)
 face=smooth(-1.13,-1.42,y);col=mix(col,(.146,.076,.040),face*.77)
 muzzle=smooth(-1.39,-1.57,y);col=mix(col,(.077,.048,.031),muzzle*.91)
 nose=np.exp(-((y+1.60)/.083)**4-((z-2.00)/.075)**4);col=mix(col,(.022,.018,.015),nose*.97)
 eye=np.exp(-((ax-.13)/.059)**2-((y+1.26)/.11)**2-((z-2.235)/.075)**2);col=mix(col,(.051,.031,.019),eye*.70)
 cheek=np.exp(-((ax-.10)/.09)**2-((y+1.27)/.14)**2-((z-2.10)/.11)**2);col=mix(col,(.215,.126,.066),cheek*.63)
 ear=np.exp(-((y+.96)/.15)**2-((z-2.27)/.10)**2)*smooth(.11,.29,ax);col=mix(col,(.20,.105,.046),ear*.52)
 rump=smooth(.66,1.05,y)*smooth(1.19,1.50,z);col=mix(col,(.564,.465,.322),rump*.90)
 leg=smooth(1.20,.52,z);col=mix(col,(.082,.045,.023),leg*.78)
 inner=smooth(.29,.14,ax)*smooth(1.40,.72,z);col=mix(col,(.270,.153,.079),inner*.35)
 hoof=smooth(.15,.075,z);col=mix(col,(.018,.015,.012),hoof*.97)
 tail=smooth(1.02,1.13,y);col=mix(col,(.314,.173,.082),tail*.91)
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
 if im.name=='deer_coat_atlas':
  im.pixels.foreach_set(albedo.reshape(-1));im.filepath_raw=str(out/'deer_guardhair_atlas.png');im.file_format='PNG';im.save();im.pack()
 elif im.name=='deer_coat_normal':
  im.pixels.foreach_set(normal.reshape(-1));im.filepath_raw=str(out/'deer_guardhair_normal.png');im.file_format='PNG';im.save();im.pack()
for o in bpy.data.objects:
 if not o.name.startswith('FAU-000030_') or o.type!='MESH':continue
 v=np.empty(len(o.data.vertices)*3,dtype=np.float32);o.data.vertices.foreach_get('co',v);P=v.reshape(-1,3);C=colors(P)
 regions={g.index:g.name[len('_region_'):] for g in o.vertex_groups if g.name.startswith('_region_')}
 labels=[next((regions[g.group] for g in v.groups if g.group in regions),'body') for v in o.data.vertices]
 mask=np.asarray([a=='horn' for a in labels]);x,y,z=(P/.70).T
 if np.any(mask):
  root=smooth(2.35,2.87,z);keratin=mix((.082,.048,.024),(.235,.163,.088),root*.86)
  tips=smooth(2.97,3.32,z);keratin=mix(keratin,(.406,.330,.221),tips*.87)
  q=P/.70;var=.23*(noise3(q,.043,24830)-.5)+.11*(noise3(q,.012,24831)-.5)
  C[mask,:3]=np.clip(keratin[mask]*(1+var[mask,None]),.012,.65)
 for poly in o.data.polygons:
  for li in poly.loop_indices:
   ix=o.data.loops[li].vertex_index
   if labels[ix]!='head':continue
   u,w=o.data.uv_layers.active.data[li].uv;tile=int(u>=.5)+2*int(w>=.5)
   C[ix]=[(.205,.145,.083,1),(.098,.061,.030,1),(.008,.006,.004,1),(.061,.032,.012,1)][tile]
 layer=o.data.color_attributes.new(name='DeerCoat',type='FLOAT_COLOR',domain='POINT');layer.data.foreach_set('color',C.astype(np.float32).reshape(-1))
for mat in bpy.data.materials:
 if not mat.use_nodes or 'Deer natural' not in mat.name:continue
 nt=mat.node_tree;bs=nt.nodes.get('Principled BSDF');bs.inputs['Roughness'].default_value=.86;nt.links.remove(bs.inputs['Base Color'].links[0]);v=nt.nodes.new('ShaderNodeVertexColor');v.layer_name='DeerCoat'
 atlas=next(n for n in nt.nodes if n.type=='TEX_IMAGE' and n.image and n.image.name.endswith('coat_atlas'));m=nt.nodes.new('ShaderNodeMixRGB');m.blend_type='MULTIPLY';m.inputs[0].default_value=.70;nt.links.new(v.outputs['Color'],m.inputs[1]);nt.links.new(atlas.outputs['Color'],m.inputs[2]);nt.links.new(m.outputs['Color'],bs.inputs['Base Color'])
bpy.ops.wm.save_as_mainfile(filepath=str(out/'Deer_working.blend'),compress=True)
print('DEER_COAT_OK',flush=True)
