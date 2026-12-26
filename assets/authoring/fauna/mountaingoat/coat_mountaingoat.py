"""Adult American mountain goat cream guard-hair coat, natural warm ivory dense short guard hair and darker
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
 P=P/.65;x,y,z=P.T;n=len(x);ax=np.abs(x)
 R=np.array([[.813,-.469,.342],[.544,.782,-.305],[-.122,.411,.903]])
 Q=P@R;broad=.67*noise3(Q,.32,44823)+.33*noise3(P,.21,75323)
 mid=.58*noise3(Q,.092,4538)+.42*noise3(P,.059,44115);fine=noise3(Q,.025,4959)
 # Warm natural ivory, creamy shaded underside, subtle gray-brown dust on legs and muzzle.
 col=np.broadcast_to(np.array([.670,.633,.548]),(n,3)).copy()
 dorsal=smooth(1.36,1.96,z)*smooth(.44,.06,ax)
 col=mix(col,(.792,.752,.662),dorsal*.65)
 ventral=smooth(1.28,.60,z)*smooth(.38,.14,ax)
 col=mix(col,(.488,.436,.352),ventral*.67)
 flank=smooth(.21,.43,ax)*smooth(1.12,1.63,z)
 col=mix(col,(.736,.697,.601),flank*mid*.50)
 dust=smooth(.61,.15,z)
 col=mix(col,(.482,.414,.319),dust*.48)
 nose=np.exp(-((y+1.646)/.089)**4-((z-1.407)/.082)**4)*smooth(-1.55,-1.61,y)
 col=mix(col,(.035,.029,.025),nose*.97)
 eye=np.exp(-((ax-.131)/.043)**2-((y+1.27)/.074)**2-((z-1.64)/.043)**2)
 col=mix(col,(.075,.061,.043),eye*.57)
 # Natural mouth crease on the surface; no detached geometry.
 lip=np.exp(-((z-1.369-.018*np.clip((y+1.59)/.25,0,1))/.012)**2)*smooth(-1.39,-1.46,y)*smooth(-1.66,-1.60,y)*smooth(.035,.071,ax)
 col=mix(col,(.235,.195,.148),lip*.60)
 # Actual horns located by anatomical centerline along z, not imaginary head-wide darkness.
 hz=[1.738,1.85,1.95,2.045,2.125,2.172,2.18]
 hx=np.interp(z,hz,[.083,.098,.110,.116,.116,.108,.107]);hy=np.interp(z,hz,[-1.265,-1.242,-1.205,-1.166,-1.115,-1.070,-1.066])
 hr=np.interp(z,hz,[.045,.040,.034,.024,.015,.003,.002])
 horn=smooth(1.71,1.79,z)*smooth(hr*1.65,hr*.9,np.hypot(ax-hx,y-hy))
 horn=np.maximum(horn,smooth(1.83,1.89,z)*smooth(.18,.13,ax)*smooth(-.94,-1.04,y))
 keratin=mix((.045,.037,.030),(.013,.012,.011),smooth(1.77,2.15,z))
 keratin*=1+(.09*np.sin(z*105+ax*31)*smooth(2.08,1.75,z)+.03*(fine-.5))[:,None]
 col=mix(col,keratin,horn)
 hoof=smooth(.148,.083,z);col=mix(col,(.022,.019,.015),hoof*.98)
 grain=.23*(broad-.5)+.19*(mid-.5)+.13*(fine-.5)
 return np.column_stack([np.clip(col*(1+grain[:,None]),.003,.93),np.ones(n)])
# Replace the seed atlas with irregular directional guard-hair strata, not a repeated sine grid.
N=1024;tile=512;rng=np.random.default_rng(53023013)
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
 if im.name=='mountaingoat_coat_atlas':
  im.pixels.foreach_set(albedo.reshape(-1));im.filepath_raw=str(out/'mountaingoat_guardhair_atlas.png');im.file_format='PNG';im.save();im.pack()
 elif im.name=='mountaingoat_coat_normal':
  im.pixels.foreach_set(normal.reshape(-1));im.filepath_raw=str(out/'mountaingoat_guardhair_normal.png');im.file_format='PNG';im.save();im.pack()
for o in bpy.data.objects:
 if not o.name.startswith('FAU-000023_') or o.type!='MESH':continue
 v=np.empty(len(o.data.vertices)*3,dtype=np.float32);o.data.vertices.foreach_get('co',v);P=v.reshape(-1,3);C=colors(P)
 regions={g.index:g.name[len('_region_'):] for g in o.vertex_groups if g.name.startswith('_region_')}
 labels=[next((regions[g.group] for g in v.groups if g.group in regions),'body') for v in o.data.vertices]
 for poly in o.data.polygons:
  for li in poly.loop_indices:
   ix=o.data.loops[li].vertex_index
   if labels[ix]!='head':continue
   u,w=o.data.uv_layers.active.data[li].uv;tile=int(u>=.5)+2*int(w>=.5)
   C[ix]=[(.430,.396,.321,1),(.345,.310,.253,1),(.013,.011,.009,1),(.052,.027,.007,1)][tile]
 layer=o.data.color_attributes.new(name='MountainGoatCoat',type='FLOAT_COLOR',domain='POINT');layer.data.foreach_set('color',C.astype(np.float32).reshape(-1))
for mat in bpy.data.materials:
 if not mat.use_nodes or 'MountainGoat natural' not in mat.name:continue
 nt=mat.node_tree;bs=nt.nodes.get('Principled BSDF');bs.inputs['Roughness'].default_value=.86;nt.links.remove(bs.inputs['Base Color'].links[0]);v=nt.nodes.new('ShaderNodeVertexColor');v.layer_name='MountainGoatCoat'
 atlas=next(n for n in nt.nodes if n.type=='TEX_IMAGE' and n.image and n.image.name.endswith('coat_atlas'));m=nt.nodes.new('ShaderNodeMixRGB');m.blend_type='MULTIPLY';m.inputs[0].default_value=.70;nt.links.new(v.outputs['Color'],m.inputs[1]);nt.links.new(atlas.outputs['Color'],m.inputs[2]);nt.links.new(m.outputs['Color'],bs.inputs['Base Color'])
bpy.ops.wm.save_as_mainfile(filepath=str(out/'MountainGoat_working.blend'),compress=True)
print('MOUNTAINGOAT_COAT_OK',flush=True)
