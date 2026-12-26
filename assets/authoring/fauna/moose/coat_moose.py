"""Adult Alpine moose tawny short guard-hair coat, natural warm ivory dense short guard hair and darker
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
def colors(P):
 P=P/.94;x,y,z=P.T;n=len(x);ax=np.abs(x)
 R=np.array([[.813,-.469,.342],[.544,.782,-.305],[-.122,.411,.903]])
 Q=P@R;broad=.67*noise3(Q,.32,44824)+.33*noise3(P,.21,75324)
 mid=.58*noise3(Q,.092,4539)+.42*noise3(P,.059,44116);fine=noise3(Q,.025,4960)
 # Deep chocolate bull coat, weathered bronze shoulders, grizzled gray lower legs and black muzzle.
 col=np.broadcast_to(np.array([.071,.043,.025]),(n,3)).copy()
 dorsal=smooth(1.84,2.47,z)*smooth(.48,.12,ax)
 col=mix(col,(.030,.020,.013),dorsal*.84)
 shoulder=smooth(.0,-.65,y)*smooth(1.65,2.31,z)
 col=mix(col,(.088,.050,.026),shoulder*.51)
 flank=smooth(.27,.50,ax)*smooth(1.35,1.78,z)
 col=mix(col,(.106,.058,.031),flank*.42)
 ventral=smooth(1.67,1.32,z)*smooth(.40,.12,ax)
 col=mix(col,(.080,.050,.029),ventral*.78)
 leg=smooth(1.35,.60,z);col=mix(col,(.191,.173,.145),leg*.88)
 knee=np.exp(-((z-.85)/.14)**2)*smooth(.27,.37,ax);col=mix(col,(.079,.061,.042),knee*.49)
 hoof=smooth(.18,.085,z);col=mix(col,(.021,.018,.015),hoof*.98)
 # Wide moose nasal skin and muzzle, cheek and ear pigment from anatomical position.
 muzzle=smooth(-1.96,-2.20,y);col=mix(col,(.044,.032,.022),muzzle*.87)
 nose=np.exp(-((y+2.31)/.15)**4-((z-1.89)/.14)**4);col=mix(col,(.021,.019,.016),nose*.91)
 cheek=np.exp(-((ax-.16)/.11)**2-((y+1.79)/.19)**2-((z-1.94)/.17)**2);col=mix(col,(.112,.074,.043),cheek*.50)
 ear=np.exp(-((y+1.27)/.24)**2-((z-2.26)/.14)**2)*smooth(.17,.40,ax);col=mix(col,(.160,.123,.078),ear*.49)
 bell=np.exp(-((y+1.53)/.19)**2)*smooth(1.76,1.40,z)*smooth(.15,.035,ax);col=mix(col,(.023,.016,.010),bell*.88)
 lip=np.exp(-((z-1.757+.06*np.clip((y+2.2)/.3,0,1))/.018)**2)*smooth(-1.85,-1.94,y)*smooth(-2.37,-2.26,y)*smooth(.05,.13,ax);col=mix(col,(.013,.009,.007),lip*.78)
 tail=smooth(1.18,1.34,y);col=mix(col,(.039,.025,.014),tail*.8)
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
 if im.name=='moose_coat_atlas':
  im.pixels.foreach_set(albedo.reshape(-1));im.filepath_raw=str(out/'moose_guardhair_atlas.png');im.file_format='PNG';im.save();im.pack()
 elif im.name=='moose_coat_normal':
  im.pixels.foreach_set(normal.reshape(-1));im.filepath_raw=str(out/'moose_guardhair_normal.png');im.file_format='PNG';im.save();im.pack()
for o in bpy.data.objects:
 if not o.name.startswith('FAU-000027_') or o.type!='MESH':continue
 v=np.empty(len(o.data.vertices)*3,dtype=np.float32);o.data.vertices.foreach_get('co',v);P=v.reshape(-1,3);C=colors(P)
 regions={g.index:g.name[len('_region_'):] for g in o.vertex_groups if g.name.startswith('_region_')}
 labels=[next((regions[g.group] for g in v.groups if g.group in regions),'body') for v in o.data.vertices]
 mask=np.asarray([a=='horn' for a in labels]);x,y,z=(P/.94).T
 if np.any(mask):
  t=smooth(.16,1.43,np.abs(x));root=smooth(.17,.52,np.abs(x))
  keratin=mix((.095,.058,.032),(.25,.186,.113),root*.91)
  tips=smooth(2.61,3.10,z);keratin=mix(keratin,(.43,.35,.24),tips*.68)
  q=P/.94;var=.20*(noise3(q,.045,24827)-.5)+.10*(noise3(q,.012,24828)-.5)
  C[mask,:3]=np.clip(keratin[mask]*(1+var[mask,None]),.012,.65)
 for poly in o.data.polygons:
  for li in poly.loop_indices:
   ix=o.data.loops[li].vertex_index
   if labels[ix]!='head':continue
   u,w=o.data.uv_layers.active.data[li].uv;tile=int(u>=.5)+2*int(w>=.5)
   C[ix]=[(.205,.145,.083,1),(.098,.061,.030,1),(.008,.006,.004,1),(.051,.028,.011,1)][tile]
 layer=o.data.color_attributes.new(name='MooseCoat',type='FLOAT_COLOR',domain='POINT');layer.data.foreach_set('color',C.astype(np.float32).reshape(-1))
for mat in bpy.data.materials:
 if not mat.use_nodes or 'Moose natural' not in mat.name:continue
 nt=mat.node_tree;bs=nt.nodes.get('Principled BSDF');bs.inputs['Roughness'].default_value=.86;nt.links.remove(bs.inputs['Base Color'].links[0]);v=nt.nodes.new('ShaderNodeVertexColor');v.layer_name='MooseCoat'
 atlas=next(n for n in nt.nodes if n.type=='TEX_IMAGE' and n.image and n.image.name.endswith('coat_atlas'));m=nt.nodes.new('ShaderNodeMixRGB');m.blend_type='MULTIPLY';m.inputs[0].default_value=.70;nt.links.new(v.outputs['Color'],m.inputs[1]);nt.links.new(atlas.outputs['Color'],m.inputs[2]);nt.links.new(m.outputs['Color'],bs.inputs['Base Color'])
bpy.ops.wm.save_as_mainfile(filepath=str(out/'Moose_working.blend'),compress=True)
print('MOOSE_COAT_OK',flush=True)
