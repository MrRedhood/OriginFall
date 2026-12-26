"""Adult Arabian dromedary short desert coat, original natural sandy-tawny short guard hair and darker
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
 # Evaluate original anatomical pigment locations through inverse neck morph.
 Q=P.copy()
 for _ in range(16):
  a=smooth(0,1,(-Q[:,1]-1.05)/.60)*smooth(0,1,(Q[:,2]-1.55)/.60)
  Q=P-np.column_stack([np.zeros(len(P)),.025*a,.265*a])
 P=Q
 x,y,z=P.T;n=len(x);ax=np.abs(x)
 R=np.array([[.813,-.469,.342],[.544,.782,-.305],[-.122,.411,.903]])
 Q=P@R
 broad=.67*noise3(Q,.36,44821)+.33*noise3(P,.23,75321)
 mid=.58*noise3(Q,.081,4536)+.42*noise3(P,.061,44113)
 fine=noise3(Q,.023,4957)
 col=np.broadcast_to(np.array([.245,.150,.066]),(n,3)).copy()
 dorsal=smooth(1.70,2.52,z)*smooth(.42,.12,ax)
 col=mix(col,(.110,.057,.023),dorsal*.65)
 ventral=smooth(1.66,1.22,z)*smooth(.38,.09,ax)
 col=mix(col,(.345,.244,.126),ventral*.65)
 # Sun-faded lighter outer flank and dusty lower legs; mottling is natural coat variation.
 sun=np.clip((broad-.25)*1.3,0,.65)*smooth(.22,.44,ax)*smooth(1.23,1.72,z)
 col=mix(col,(.352,.238,.112),sun*.75)
 lower=smooth(1.05,.27,z)
 col=mix(col,(.280,.184,.084),lower*.40)
 # Longer darker natural throat mane and shaded front chest/neck edges.
 mane=np.exp(-((y+.79)/.40)**2)*smooth(1.66,2.05,z)*smooth(.31,.04,ax)
 col=mix(col,(.112,.059,.021),mane*.68)
 nape=smooth(1.88,2.44,z)*smooth(-1.91,-1.62,y)*smooth(-1.10,-1.42,y)*smooth(.19,.055,ax)
 col=mix(col,(.133,.064,.022),nape*.62)
 # Head/face darker near nostrils/lips; eyes subtly outlined, not cartoon markings.
 face=smooth(-1.82,-2.17,y)*smooth(2.54,2.27,z)
 col=mix(col,(.060,.039,.021),face*.74)
 # Narrow curved natural mouth line on sculpt skin; no disconnected overlay fragments.
 lip_z=2.235+.028*np.clip((y+2.17)/.35,0,1)+.010*np.sin((y+2.1)*7)
 lip=np.exp(-((z-lip_z)/.012)**2)*smooth(-1.83,-1.92,y)*smooth(-2.22,-2.14,y)*smooth(.040,.083,ax)
 col=mix(col,(.050,.029,.014),lip*.65)
 nose=smooth(-2.12,-2.23,y)
 col=mix(col,(.038,.027,.020),nose*.77)
 eye=np.exp(-((ax-.13)/.060)**2-((y+1.74)/.12)**2-((z-2.49)/.065)**2)
 col=mix(col,(.072,.041,.020),eye*.76)
 ears=smooth(2.55,2.75,z)*smooth(.105,.18,ax);col=mix(col,(.101,.063,.036),ears*.5)
 # Front knee oval callosity, chest contact callus, broad foot pads.
 knee=np.exp(-((ax-.283)/.062)**2-((y+.885)/.055)**2-((z-.779)/.092)**2)
 col=mix(col,(.071,.047,.027),knee*.73)
 chestpad=np.exp(-((x)/.20)**2-((y+.63)/.26)**2-((z-1.31)/.10)**2)
 col=mix(col,(.095,.059,.031),chestpad*.43)
 pad=smooth(.16,.065,z);col=mix(col,(.060,.042,.028),pad*.67)
 tail=smooth(1.20,1.38,y)*smooth(.96,.65,z);col=mix(col,(.044,.027,.016),tail)
 grain=.51*(broad-.5)+.35*(mid-.5)+.23*(fine-.5)
 return np.column_stack([np.clip(col*(1+grain[:,None]),.006,.68),np.ones(n)])
# Replace the seed atlas with irregular directional guard-hair strata, not a repeated sine grid.
N=1024;tile=512;rng=np.random.default_rng(53021013)
albedo=np.ones((N,N,4),dtype=np.float32);normal=np.ones_like(albedo);normal[:]=(.5,.5,1,1)
for idx in range(4):
 yy,xx=divmod(idx,2)
 raw=rng.normal(0,1,(tile,tile)).astype(np.float32)
 # Accumulate unequal-length vertical kernels; natural correlated short strands.
 hair=raw*.30
 for k,w in [(1,.19),(2,.14),(3,.11),(5,.08),(8,.05),(11,.025)]:
  hair+=w*np.roll(raw,k,axis=0)
 hair+=(rng.normal(0,1,(tile,tile)).astype(np.float32)*.10)
 amp=.075 if idx==0 else .028
 rgb=np.clip(.90+amp*hair,.76,1.0)
 albedo[yy*tile:(yy+1)*tile,xx*tile:(xx+1)*tile,:3]=rgb[:,:,None]
 dy,dx=np.gradient(hair);nn=np.stack([-dx*.34,-dy*.27,np.ones_like(dx)],axis=-1);nn/=np.linalg.norm(nn,axis=-1,keepdims=True)
 normal[yy*tile:(yy+1)*tile,xx*tile:(xx+1)*tile,:3]=nn*.5+.5
for im in bpy.data.images:
 if im.name=='dromedary_coat_atlas':
  im.pixels.foreach_set(albedo.reshape(-1));im.filepath_raw=str(out/'dromedary_guardhair_atlas.png');im.file_format='PNG';im.save();im.pack()
 elif im.name=='dromedary_coat_normal':
  im.pixels.foreach_set(normal.reshape(-1));im.filepath_raw=str(out/'dromedary_guardhair_normal.png');im.file_format='PNG';im.save();im.pack()
for o in bpy.data.objects:
 if not o.name.startswith('FAU-000021_') or o.type!='MESH':continue
 v=np.empty(len(o.data.vertices)*3,dtype=np.float32);o.data.vertices.foreach_get('co',v);P=v.reshape(-1,3);C=colors(P)
 regions={g.index:g.name[len('_region_'):] for g in o.vertex_groups if g.name.startswith('_region_')}
 labels=[next((regions[g.group] for g in v.groups if g.group in regions),'body') for v in o.data.vertices]
 for poly in o.data.polygons:
  for li in poly.loop_indices:
   ix=o.data.loops[li].vertex_index
   if labels[ix]!='head':continue
   u,w=o.data.uv_layers.active.data[li].uv;tile=int(u>=.5)+2*int(w>=.5)
   C[ix]=[(.10,.057,.031,1),(.13,.075,.045,1),(.005,.003,.002,1),(.012,.006,.003,1)][tile]
 layer=o.data.color_attributes.new(name='DromedaryCoat',type='FLOAT_COLOR',domain='POINT');layer.data.foreach_set('color',C.astype(np.float32).reshape(-1))
for mat in bpy.data.materials:
 if not mat.use_nodes or 'Dromedary natural' not in mat.name:continue
 nt=mat.node_tree;bs=nt.nodes.get('Principled BSDF');bs.inputs['Roughness'].default_value=.86;nt.links.remove(bs.inputs['Base Color'].links[0]);v=nt.nodes.new('ShaderNodeVertexColor');v.layer_name='DromedaryCoat'
 atlas=next(n for n in nt.nodes if n.type=='TEX_IMAGE' and n.image and n.image.name.endswith('coat_atlas'));m=nt.nodes.new('ShaderNodeMixRGB');m.blend_type='MULTIPLY';m.inputs[0].default_value=.70;nt.links.new(v.outputs['Color'],m.inputs[1]);nt.links.new(atlas.outputs['Color'],m.inputs[2]);nt.links.new(m.outputs['Color'],bs.inputs['Base Color'])
bpy.ops.wm.save_as_mainfile(filepath=str(out/'Dromedary_working.blend'),compress=True)
print('DROMEDARY_COAT_OK',flush=True)
