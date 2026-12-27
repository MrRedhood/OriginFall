"""Original American alligator dark chocolate fur and subtle pale throat."""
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
 P=P/.90;x,y,z=P.T;n=len(x);ax=np.abs(x)
 broad=noise3(P,.29,550361);fine=noise3(P,.042,550363);micro=noise3(P,.015,550364)
 # Natural gray olive to dark olive-black; American alligator often retained dark markings, with pale underside.
 col=np.broadcast_to(np.array([.095,.105,.052]),(n,3)).copy()
 dorsal=smooth(.43,.61,z);col=mix(col,(.042,.052,.028),dorsal*.82)
 flank=smooth(.18,.33,ax)*smooth(.24,.44,z);col=mix(col,(.147,.15,.071),flank*.57)
 belly=smooth(.30,.18,z)*smooth(.29,.06,ax);col=mix(col,(.39,.343,.19),belly*.80)
 face=smooth(-1.00,-1.62,y);col=mix(col,(.132,.130,.061),face*.48)
 throat=smooth(-1.00,-1.75,y)*smooth(.39,.30,z);col=mix(col,(.43,.371,.217),throat*.79)
 # Actual dorsal scute rows and small irregular flank scale seam pigment.
 U=(x+.012*np.sin(y*13))/.101;V=(y+.018*np.sin(x*15))/.148
 du=np.abs(U-np.round(U));dv=np.abs(V-np.round(V));seam=smooth(.36,.49,np.maximum(du,dv))
 mask=smooth(.43,.58,z)*smooth(-1.02,-.75,y)*smooth(1.04,.82,y)
 col=mix(col,(.022,.028,.018),seam*mask*.89)
 cell=noise3(P,.063,550366);small=smooth(.51,.85,cell)*.44
 col=mix(col,(.044,.049,.025),small)
 bars=smooth(.10,.82,np.cos((y+.031*np.sin(x*21))*14))*(1-smooth(.2,.31,z))*.15
 col=mix(col,(.025,.033,.019),bars)
 grain=.26*(broad-.5)+.18*(fine-.5)+.13*(micro-.5)
 return np.column_stack([np.clip(col*(1+grain[:,None]),.006,.82),np.ones(n)])
# Four UV tiles: dense irregular plate-grain and fine creases; true osteoderm relief remains on geometry.
N=1024;tile=512;rng=np.random.default_rng(55036013)
albedo=np.ones((N,N,4),dtype=np.float32);normal=np.ones_like(albedo);normal[:]=(.5,.5,1,1)
X,Y=np.meshgrid(np.arange(tile)/tile,np.arange(tile)/tile)
for idx in range(4):
 yy,xx=divmod(idx,2)
 raw=rng.normal(0,1,(tile,tile));u=X*24+.21*np.sin(Y*71)+.13*np.sin(X*63);v=Y*29+.22*np.sin(X*63)
 d=np.maximum(np.abs(u-np.round(u)),np.abs(v-np.round(v)));relief=np.clip((.48-d)/.17,0,1)
 grain=.12*raw+.35*relief if idx==0 else .045*raw
 rgb=np.clip(.88+.10*grain-.10*(1-relief)*(idx==0),.66,1.0)
 albedo[yy*tile:(yy+1)*tile,xx*tile:(xx+1)*tile,:3]=rgb[:,:,None]
 dy,dx=np.gradient(grain);nn=np.stack([-dx*.95,-dy*.95,np.ones_like(dx)],axis=-1);nn/=np.linalg.norm(nn,axis=-1,keepdims=True)
 normal[yy*tile:(yy+1)*tile,xx*tile:(xx+1)*tile,:3]=nn*.5+.5
for im in bpy.data.images:
 if im.name=='alligator_coat_atlas':
  im.pixels.foreach_set(albedo.reshape(-1));im.filepath_raw=str(out/'alligator_guardhair_atlas.png');im.file_format='PNG';im.save();im.pack()
 elif im.name=='alligator_coat_normal':
  im.pixels.foreach_set(normal.reshape(-1));im.filepath_raw=str(out/'alligator_guardhair_normal.png');im.file_format='PNG';im.save();im.pack()
for o in bpy.data.objects:
 if not o.name.startswith('FAU-000036_') or o.type!='MESH':continue
 v=np.empty(len(o.data.vertices)*3,dtype=np.float32);o.data.vertices.foreach_get('co',v);P=v.reshape(-1,3);C=colors(P)
 regions={g.index:g.name[len('_region_'):] for g in o.vertex_groups if g.name.startswith('_region_')}
 labels=[next((regions[g.group] for g in v.groups if g.group in regions),'body') for v in o.data.vertices]
 tail=np.asarray([a=='tail' for a in labels]);x,y,z=(P/.90).T
 if np.any(tail):
  bar=smooth(.05,.85,np.cos((y-.07*np.sin(x*18))*14));shade=mix((.120,.130,.060),(.050,.062,.029),bar*.70);shade=mix((.095,.105,.052),shade,smooth(.85,1.30,y))
  C[tail,:3]=shade[tail]*(1+.20*(noise3(P/.90,.039,553113)[tail,None]-.5))
 jaw=np.asarray([a=='jaw' for a in labels]);C[jaw,:3]*=1.16
 for poly in o.data.polygons:
  for li in poly.loop_indices:
   ix=o.data.loops[li].vertex_index
   label=labels[ix]
   if label in ('body','tail','jaw'):continue
   if label.startswith('tooth_'):C[ix]=(.71,.63,.42,1)
   elif label=='eye':C[ix]=(.50,.30,.065,1)
   else:C[ix]=(.010,.012,.007,1)
 layer=o.data.color_attributes.new(name='AlligatorCoat',type='FLOAT_COLOR',domain='POINT');layer.data.foreach_set('color',C.astype(np.float32).reshape(-1))
for mat in bpy.data.materials:
 if not mat.use_nodes or 'Alligator natural' not in mat.name:continue
 nt=mat.node_tree;bs=nt.nodes.get('Principled BSDF');bs.inputs['Roughness'].default_value=.90;nt.links.remove(bs.inputs['Base Color'].links[0]);v=nt.nodes.new('ShaderNodeVertexColor');v.layer_name='AlligatorCoat'
 atlas=next(n for n in nt.nodes if n.type=='TEX_IMAGE' and n.image and n.image.name.endswith('coat_atlas'));m=nt.nodes.new('ShaderNodeMixRGB');m.blend_type='MULTIPLY';m.inputs[0].default_value=.90;nt.links.new(v.outputs['Color'],m.inputs[1]);nt.links.new(atlas.outputs['Color'],m.inputs[2]);nt.links.new(m.outputs['Color'],bs.inputs['Base Color'])
bpy.ops.wm.save_as_mainfile(filepath=str(out/'Alligator_working.blend'),compress=True)
print('BEAVER_COAT_OK',flush=True)

