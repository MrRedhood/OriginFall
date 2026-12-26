"""Adult Alpine reindeer tawny short guard-hair coat, natural warm ivory dense short guard hair and darker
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
 P=P/.72;x,y,z=P.T;n=len(x);ax=np.abs(x)
 R=np.array([[.813,-.469,.342],[.544,.782,-.305],[-.122,.411,.903]])
 Q=P@R;broad=.67*noise3(Q,.32,44824)+.33*noise3(P,.21,75324)
 mid=.58*noise3(Q,.092,4539)+.42*noise3(P,.059,44116);fine=noise3(Q,.025,4960)
 # Winter reindeer: coarse silver-taupe flank, pale long neck and chest, dusky facial mask and legs.
 col=np.broadcast_to(np.array([.160,.138,.106]),(n,3)).copy()
 dorsal=smooth(1.53,1.96,z)*smooth(.38,.10,ax)
 col=mix(col,(.055,.048,.038),dorsal*.87)
 flank=smooth(.22,.37,ax)*smooth(1.20,1.48,z)
 col=mix(col,(.255,.229,.182),flank*.53)
 ventral=smooth(1.37,1.06,z)*smooth(.36,.09,ax)
 col=mix(col,(.37,.335,.276),ventral*.78)
 neck=smooth(-.62,-1.02,y)*smooth(1.23,1.66,z)*smooth(-1.40,-1.29,y)
 col=mix(col,(.440,.413,.345),neck*.90)
 ruff=np.exp(-((y+1.02)/.20)**2-((z-1.50)/.28)**2)*smooth(.27,.05,ax)
 col=mix(col,(.53,.50,.421),ruff*.70)
 face=smooth(-1.23,-1.53,y);col=mix(col,(.085,.066,.043),face*.86)
 muzzle=smooth(-1.58,-1.73,y);col=mix(col,(.037,.030,.023),muzzle*.92)
 nose=np.exp(-((y+1.74)/.092)**4-((z-1.81)/.072)**4);col=mix(col,(.022,.019,.017),nose*.96)
 eye=np.exp(-((ax-.138)/.060)**2-((y+1.39)/.1)**2-((z-2.04)/.08)**2);col=mix(col,(.039,.031,.021),eye*.69)
 cheek=np.exp(-((ax-.11)/.11)**2-((y+1.40)/.14)**2-((z-1.91)/.12)**2);col=mix(col,(.184,.158,.115),cheek*.51)
 ear=np.exp(-((y+1.035)/.17)**2-((z-2.08)/.08)**2)*smooth(.13,.27,ax);col=mix(col,(.251,.225,.175),ear*.69)
 # Pale rump, characteristic dark lower limbs and white upper leg-inside.
 rump=smooth(.72,1.11,y)*smooth(1.24,1.59,z);col=mix(col,(.429,.393,.330),rump*.68)
 leg=smooth(1.20,.57,z);col=mix(col,(.066,.050,.035),leg*.86)
 inner=smooth(.29,.17,ax)*smooth(1.36,.72,z);col=mix(col,(.261,.229,.179),inner*.35)
 hoof=smooth(.158,.08,z);col=mix(col,(.018,.016,.013),hoof*.96)
 tail=smooth(1.03,1.20,y);col=mix(col,(.273,.246,.194),tail*.92)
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
 if im.name=='reindeer_coat_atlas':
  im.pixels.foreach_set(albedo.reshape(-1));im.filepath_raw=str(out/'reindeer_guardhair_atlas.png');im.file_format='PNG';im.save();im.pack()
 elif im.name=='reindeer_coat_normal':
  im.pixels.foreach_set(normal.reshape(-1));im.filepath_raw=str(out/'reindeer_guardhair_normal.png');im.file_format='PNG';im.save();im.pack()
for o in bpy.data.objects:
 if not o.name.startswith('FAU-000028_') or o.type!='MESH':continue
 v=np.empty(len(o.data.vertices)*3,dtype=np.float32);o.data.vertices.foreach_get('co',v);P=v.reshape(-1,3);C=colors(P)
 regions={g.index:g.name[len('_region_'):] for g in o.vertex_groups if g.name.startswith('_region_')}
 labels=[next((regions[g.group] for g in v.groups if g.group in regions),'body') for v in o.data.vertices]
 mask=np.asarray([a=='horn' for a in labels]);x,y,z=(P/.72).T
 if np.any(mask):
  root=smooth(2.15,2.55,z);keratin=mix((.095,.063,.035),(.31,.245,.156),root*.88)
  tips=smooth(2.65,3.15,z);keratin=mix(keratin,(.46,.386,.27),tips*.72)
  q=P/.72;var=.21*(noise3(q,.045,24828)-.5)+.10*(noise3(q,.012,24829)-.5)
  C[mask,:3]=np.clip(keratin[mask]*(1+var[mask,None]),.012,.65)
 for poly in o.data.polygons:
  for li in poly.loop_indices:
   ix=o.data.loops[li].vertex_index
   if labels[ix]!='head':continue
   u,w=o.data.uv_layers.active.data[li].uv;tile=int(u>=.5)+2*int(w>=.5)
   C[ix]=[(.205,.145,.083,1),(.098,.061,.030,1),(.008,.006,.004,1),(.07,.039,.015,1)][tile]
 layer=o.data.color_attributes.new(name='ReindeerCoat',type='FLOAT_COLOR',domain='POINT');layer.data.foreach_set('color',C.astype(np.float32).reshape(-1))
for mat in bpy.data.materials:
 if not mat.use_nodes or 'Reindeer natural' not in mat.name:continue
 nt=mat.node_tree;bs=nt.nodes.get('Principled BSDF');bs.inputs['Roughness'].default_value=.86;nt.links.remove(bs.inputs['Base Color'].links[0]);v=nt.nodes.new('ShaderNodeVertexColor');v.layer_name='ReindeerCoat'
 atlas=next(n for n in nt.nodes if n.type=='TEX_IMAGE' and n.image and n.image.name.endswith('coat_atlas'));m=nt.nodes.new('ShaderNodeMixRGB');m.blend_type='MULTIPLY';m.inputs[0].default_value=.70;nt.links.new(v.outputs['Color'],m.inputs[1]);nt.links.new(atlas.outputs['Color'],m.inputs[2]);nt.links.new(m.outputs['Color'],bs.inputs['Base Color'])
bpy.ops.wm.save_as_mainfile(filepath=str(out/'Reindeer_working.blend'),compress=True)
print('REINDEER_COAT_OK',flush=True)
