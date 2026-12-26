"""Adult Alpine ibex tawny short guard-hair coat, natural warm ivory dense short guard hair and darker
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
 P=P/.68;x,y,z=P.T;n=len(x);ax=np.abs(x)
 R=np.array([[.813,-.469,.342],[.544,.782,-.305],[-.122,.411,.903]])
 Q=P@R;broad=.67*noise3(Q,.32,44824)+.33*noise3(P,.21,75324)
 mid=.58*noise3(Q,.092,4539)+.42*noise3(P,.059,44116);fine=noise3(Q,.025,4960)
 # Natural tawny gray-brown Alpine ibex male summer coat, deeper dorsal stripe and flank, light ventrum.
 col=np.broadcast_to(np.array([.174,.115,.066]),(n,3)).copy()
 dorsal=smooth(1.34,1.80,z)*smooth(.36,.09,ax)
 col=mix(col,(.052,.035,.020),dorsal*.91)
 ventral=smooth(1.31,.93,z)*smooth(.43,.13,ax)
 col=mix(col,(.492,.383,.250),ventral*.70)
 flank=smooth(.23,.43,ax)*smooth(1.21,1.60,z)
 col=mix(col,(.268,.187,.112),flank*.54)
 shoulder=smooth(-.15,-.58,y)*smooth(1.06,1.44,z)
 col=mix(col,(.087,.057,.030),shoulder*.63)
 # Contrasting dark foreleg fronts and hock, pale inside legs, black split hooves.
 darkleg=smooth(1.08,.42,z)*smooth(.18,.34,ax)*(smooth(-.52,-.72,y)+.60*smooth(.65,.91,y))
 col=mix(col,(.062,.043,.028),np.clip(darkleg,0,.87))
 inner=smooth(.25,.095,ax)*smooth(1.04,.54,z)
 col=mix(col,(.382,.282,.166),inner*.41)
 muzzle=np.exp(-((y+1.655)/.091)**4-((z-1.442)/.082)**4)*smooth(-1.54,-1.58,y)
 col=mix(col,(.035,.027,.022),muzzle*.94)
 brow=np.exp(-((ax-.13)/.068)**2-((y+1.29)/.12)**2-((z-1.68)/.072)**2)
 col=mix(col,(.080,.054,.031),brow*.62)
 beard=np.exp(-((y+1.412)/.15)**2)*smooth(1.44,1.26,z)*smooth(.12,.035,ax)
 col=mix(col,(.047,.030,.018),beard*.91)
 lip=np.exp(-((z-1.409-.015*np.clip((y+1.59)/.25,0,1))/.011)**2)*smooth(-1.39,-1.46,y)*smooth(-1.68,-1.60,y)*smooth(.025,.067,ax)
 col=mix(col,(.042,.026,.016),lip*.62)
 root=np.exp(-((ax-.084)/.090)**4-((y+1.258)/.10)**4-((z-1.778)/.105)**4)
 col=mix(col,(.058,.042,.028),root*.78)
 hoof=smooth(.148,.080,z);col=mix(col,(.023,.019,.015),hoof*.97)
 tail=smooth(1.02,1.17,y)*smooth(1.24,1.38,z);col=mix(col,(.055,.038,.025),tail*.80)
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
 if im.name=='ibex_coat_atlas':
  im.pixels.foreach_set(albedo.reshape(-1));im.filepath_raw=str(out/'ibex_guardhair_atlas.png');im.file_format='PNG';im.save();im.pack()
 elif im.name=='ibex_coat_normal':
  im.pixels.foreach_set(normal.reshape(-1));im.filepath_raw=str(out/'ibex_guardhair_normal.png');im.file_format='PNG';im.save();im.pack()
for o in bpy.data.objects:
 if not o.name.startswith('FAU-000024_') or o.type!='MESH':continue
 v=np.empty(len(o.data.vertices)*3,dtype=np.float32);o.data.vertices.foreach_get('co',v);P=v.reshape(-1,3);C=colors(P)
 regions={g.index:g.name[len('_region_'):] for g in o.vertex_groups if g.name.startswith('_region_')}
 labels=[next((regions[g.group] for g in v.groups if g.group in regions),'body') for v in o.data.vertices]
 mask=np.asarray([a=='horn' for a in labels]);x,y,z=(P/.68).T
 if np.any(mask):
  t=smooth(-1.27,-.19,y);root=smooth(1.78,1.99,z)*smooth(-1.265,-1.08,y)
  keratin=mix((.065,.046,.031),(.255,.207,.143),root*.90)
  keratin=mix(keratin,(.078,.057,.039),smooth(-.48,-.16,y)*smooth(2.35,2.04,z)*.70)
  q=P/.68;var=.15*(noise3(q,.035,24824)-.5)+.09*(noise3(q,.012,24825)-.5)
  C[mask,:3]=np.clip(keratin[mask]*(1+var[mask,None]),.012,.40)
 for poly in o.data.polygons:
  for li in poly.loop_indices:
   ix=o.data.loops[li].vertex_index
   if labels[ix]!='head':continue
   u,w=o.data.uv_layers.active.data[li].uv;tile=int(u>=.5)+2*int(w>=.5)
   C[ix]=[(.205,.145,.083,1),(.098,.061,.030,1),(.008,.006,.004,1),(.064,.031,.008,1)][tile]
 layer=o.data.color_attributes.new(name='IbexCoat',type='FLOAT_COLOR',domain='POINT');layer.data.foreach_set('color',C.astype(np.float32).reshape(-1))
for mat in bpy.data.materials:
 if not mat.use_nodes or 'Ibex natural' not in mat.name:continue
 nt=mat.node_tree;bs=nt.nodes.get('Principled BSDF');bs.inputs['Roughness'].default_value=.86;nt.links.remove(bs.inputs['Base Color'].links[0]);v=nt.nodes.new('ShaderNodeVertexColor');v.layer_name='IbexCoat'
 atlas=next(n for n in nt.nodes if n.type=='TEX_IMAGE' and n.image and n.image.name.endswith('coat_atlas'));m=nt.nodes.new('ShaderNodeMixRGB');m.blend_type='MULTIPLY';m.inputs[0].default_value=.70;nt.links.new(v.outputs['Color'],m.inputs[1]);nt.links.new(atlas.outputs['Color'],m.inputs[2]);nt.links.new(m.outputs['Color'],bs.inputs['Base Color'])
bpy.ops.wm.save_as_mainfile(filepath=str(out/'Ibex_working.blend'),compress=True)
print('IBEX_COAT_OK',flush=True)
