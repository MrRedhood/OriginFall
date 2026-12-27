"""Original domestic pig sparse skin grain, natural subtle pink/rose mottling, restrained snout and ear coloration."""
import bpy,math,sys,numpy as np
from pathlib import Path
out=Path(sys.argv[sys.argv.index('--')+1]);out.mkdir(parents=True,exist_ok=True)
# Apply measured mobile triangle cap before actual UV rebake. Keep original full
# sculpt intact, reduce copied runtime tiers only.
for lod,target in [('R0',1445),('R1',475)]:
 ob=bpy.data.objects['PAN-000053_'+lod];ob.hide_set(False);ob.hide_render=False;ob.data.calc_loop_triangles();n=len(ob.data.loop_triangles)
 if n>target:
  bpy.ops.object.select_all(action='DESELECT');ob.select_set(True);bpy.context.view_layer.objects.active=ob;mod=ob.modifiers.new('Measured Android budget','DECIMATE');mod.ratio=.995*target/n;bpy.ops.object.modifier_apply(modifier=mod.name)
 ob.data.validate(verbose=False,clean_customdata=False);ob.data.update();ob.data.calc_loop_triangles();print('CLEAN_PIG_MEASURED_TRIANGLES',lod,n,len(ob.data.loop_triangles),flush=True);ob.hide_set(True);ob.hide_render=True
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
 x,y,z=(P/.55).T;n=len(x);col=np.broadcast_to(np.array([.58,.315,.255]),(n,3)).copy()
 blotch=smooth(.10,.50,np.sin(x*5.9+y*7+z*4)*np.cos(y*5.4-z*4.2));col=mix(col,(.44,.19,.145),blotch*.16)
 belly=smooth(1.10,.65,z);col=mix(col,(.67,.40,.33),belly*.36)
 col=mix(col,(.32,.12,.095),smooth(-1.38,-1.62,y)*.65)
 col=mix(col,(.22,.16,.12),smooth(.16,.075,z))
 grain=.022*np.sin(x*231+y*193+z*311)+.011*np.cos(x*273-z*217+y*171)
 return np.column_stack([np.clip(col*(1+grain[:,None]),.003,.95),np.ones(n)])
for o in bpy.data.objects:
 if not o.name.startswith('PAN-000053_') or o.type!='MESH':continue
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
 layer=o.data.color_attributes.new(name='PigCoat',type='FLOAT_COLOR',domain='POINT');layer.data.foreach_set('color',C.astype(np.float32).reshape(-1))
for mat in bpy.data.materials:
 if not mat.use_nodes or 'Pig natural' not in mat.name:continue
 nt=mat.node_tree;bs=nt.nodes.get('Principled BSDF');bs.inputs['Roughness'].default_value=.86;nt.links.remove(bs.inputs['Base Color'].links[0]);v=nt.nodes.new('ShaderNodeVertexColor');v.layer_name='PigCoat'
 atlas=next(n for n in nt.nodes if n.type=='TEX_IMAGE' and n.image and n.image.name.endswith('coat_atlas'));m=nt.nodes.new('ShaderNodeMixRGB');m.blend_type='MULTIPLY';m.inputs[0].default_value=.70;nt.links.new(v.outputs['Color'],m.inputs[1]);nt.links.new(atlas.outputs['Color'],m.inputs[2]);nt.links.new(m.outputs['Color'],bs.inputs['Base Color'])
bpy.ops.wm.save_as_mainfile(filepath=str(out/'Pig_working.blend'),compress=True)
print('WILDBOAR_COAT_OK',flush=True)

