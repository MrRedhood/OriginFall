"""Original, individually addressable planting-stock art for exact resource IDs.
Representative stock quantities are not gameplay inventory; approved seed
gathering and cultivation remain in the existing separate simulation.
"""
import bpy,math,json,random,sys
from math import pi,sin,cos,sqrt
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parent));from botanical_seed_specs import OUT,QA,SPECS
def material(aid,spec):
 m=bpy.data.materials.new(aid+' original botanical stock PBR');m.use_nodes=True;nd=m.node_tree.nodes;lk=m.node_tree.links;bs=nd['Principled BSDF'];bs.inputs['Metallic'].default_value=0
 for kind,y,non in [('albedo',240,False),('normal',-60,True),('roughness',-360,True)]:
  im=bpy.data.images.load(str(QA/'atlas'/aid/(kind+'.png')),check_existing=False);im.name=spec['base']+'_'+kind;im.colorspace_settings.name='Non-Color' if non else 'sRGB';im.pack()
  tex=nd.new('ShaderNodeTexImage');tex.image=im;tex.name='Original '+kind;tex.location=(-400,y);tex.extension='EXTEND'
  if kind=='albedo':lk.new(tex.outputs['Color'],bs.inputs['Base Color'])
  elif kind=='normal':
   n=nd.new('ShaderNodeNormalMap');n.inputs['Strength'].default_value=.82;lk.new(tex.outputs['Color'],n.inputs['Color']);lk.new(n.outputs['Normal'],bs.inputs['Normal'])
  else:
   c=nd.new('ShaderNodeSeparateColor');c.mode='RGB';lk.new(tex.outputs['Color'],c.inputs['Color']);lk.new(c.outputs['Green'],bs.inputs['Roughness'])
 return m
def uv(k,u,v):
 ox=(k%2)*.5;oy=(1-k//2)*.5;pad=.011
 return (ox+pad+(.5-2*pad)*max(0,min(1,u)),oy+pad+(.5-2*pad)*max(0,min(1,v)))
class Builder:
 def __init__(self):self.v=[];self.f=[];self.uv=[];self.pieces=[]
 def vert(self,p):self.v.append(tuple(p));return len(self.v)-1
 def face(self,indices,coords,k):
  self.f.append(tuple(indices));self.uv.append([uv(k,u,v) for u,v in coords])
 def mesh(self,name,m,aid,spec):
  zmin=min(v[2] for v in self.v);self.v=[(x,y,z-zmin) for x,y,z in self.v]
  data=bpy.data.meshes.new(name);data.from_pydata(self.v,[],self.f);data.update()
  layer=data.uv_layers.new(name='Original compact atlas')
  for p,coords in zip(data.polygons,self.uv):
   for li,co in zip(p.loop_indices,coords):layer.data[li].uv=co
   p.use_smooth=True
  assert not data.validate(verbose=False,clean_customdata=False)
  obj=bpy.data.objects.new(name,data);bpy.context.collection.objects.link(obj);data.materials.append(m)
  obj['asset_id']=aid;obj['resource_id']=spec['resource_id'];obj['source_plant_id']=spec['plant_id'];obj['visual_only']=True
  data.calc_loop_triangles();return obj,len(data.loop_triangles)
def bowl(b,n):
 rings=[(.036,.032,.001),(.046,.040,.004),(.065,.058,.022),(.064,.057,.025),(.060,.053,.024),(.043,.037,.010)]
 ids=[]
 for k,(rx,ry,z) in enumerate(rings):
  row=[]
  for i in range(n):
   a=2*pi*i/n;w=1+.015*sin(a*3+.6)+.010*cos(a*5-.3)
   row.append(b.vert((rx*cos(a)*w,ry*sin(a)*w,z+.0006*sin(a*4+k*.4))))
  ids.append(row)
 for k in range(len(ids)-1):
  for i in range(n):
   j=(i+1)%n;u=i/n;v=(i+1)/n
   b.face((ids[k][i],ids[k][j],ids[k+1][j],ids[k+1][i]),[(u,k/6),(v,k/6),(v,(k+1)/6),(u,(k+1)/6)],0)
 for row,z,reverse in [(ids[0],.001,True),(ids[-1],.010,False)]:
  c=b.vert((0,0,z))
  for i in range(n):
   j=(i+1)%n;a=i*2*pi/n;aa=j*2*pi/n
   f=[c,row[i],row[j]];q=[(.5,.5),(.5+.48*cos(a),.5+.48*sin(a)),(.5+.48*cos(aa),.5+.48*sin(aa))]
   if reverse:f.reverse();q.reverse()
   b.face(f,q,0)
def cloth(b,n):
 # Actual low folded exterior cloth, not a modern printed container. Rounded
 # corners and slightly asymmetric upturned sides frame the stock.
 ids=[];U={}
 for j in range(n):
  row=[]
  for i in range(n):
   u=i/(n-1);v=j/(n-1);x=(u-.5)*.149;y=(v-.5)*.113
   x+=.004*sin(3*pi*v+.5)*(abs(u-.5)*2)**2;y+=.003*cos(4*pi*u)*(abs(v-.5)*2)**2
   edge=max(abs(u-.5),abs(v-.5))*2
   z=.002+.0065*edge**5+.0035*sin(u*2*pi+v*3)*edge**3+.0017*cos(v*4*pi+u*1.5)
   vi=b.vert((x,y,z));row.append(vi);U[vi]=(u,v)
  ids.append(row)
 for j in range(n-1):
  for i in range(n-1):
   f=(ids[j][i],ids[j][i+1],ids[j+1][i+1],ids[j+1][i]);b.face(f,[U[i] for i in f],0)
 boundary=ids[0][:]+[row[-1] for row in ids[1:]]+ids[-1][-2::-1]+[row[0] for row in ids[-2:0:-1]]
 inner={}
 for i in boundary:
  x,y,z=b.v[i];inner[i]=b.vert((x,y,z-.0015))
 for i,a in enumerate(boundary):
  c=boundary[(i+1)%len(boundary)];b.face((a,inner[a],inner[c],c),[U[a],U[a],U[c],U[c]],0)
 center=b.vert((0,0,-.0002))
 for i,a in enumerate(boundary):
  c=boundary[(i+1)%len(boundary)];b.face((center,inner[c],inner[a]),[(.5,.5),U[c],U[a]],0)
def mound_shape(style,r):
 return (.011+.015*max(0,1-r*r)**.77) if style=='nettle' else (.004+.017*max(0,1-r*r)**.77)
def mound(b,style,n,rows):
 rx,ry=(.048,.042) if style=='nettle' else (.057,.036)
 ids=[];U={}
 for j in range(rows):
  r=1-j/rows;row=[]
  for i in range(n):
   a=2*pi*i/n;wiggle=1+.035*sin(3*a+.6)+.016*cos(7*a-.2)
   x=rx*r*cos(a)*wiggle;y=ry*r*sin(a)*wiggle;z=mound_shape(style,r)+.0008*sin(a*5+j*.7)*r
   vi=b.vert((x,y,z));row.append(vi);U[vi]=(.5+.5*x/(rx*1.06),.5+.5*y/(ry*1.06))
  ids.append(row)
 for j in range(rows-1):
  for i in range(n):
   ii=(i+1)%n;f=(ids[j][i],ids[j][ii],ids[j+1][ii],ids[j+1][i]);b.face(f,[U[k] for k in f],1)
 c=b.vert((0,0,mound_shape(style,0)+.0004));U[c]=(.5,.5)
 for i in range(n):
  j=(i+1)%n;f=(ids[-1][i],ids[-1][j],c);b.face(f,[U[k] for k in f],1)
def raised_seed(b,style,center,scale,angle,seg,rings,seed,alt):
 # Nettle: very small flattened oval achene-like silhouette. Herb Plantain:
 # narrower elongated reddish-brown form, shallow real longitudinal relief.
 rng=random.Random(seed);sx,sy,sz=scale;ox,oy,oz=center;ca=cos(angle);sa=sin(angle);phase=rng.random()*2*pi
 rows=[]
 for j in range(1,rings+1):
  theta=pi*j/(rings+1);r=sin(theta);zz=cos(theta);row=[]
  for i in range(seg):
   a=2*pi*i/seg;rad=r*(1+.04*cos(3*a+phase)+.03*sin(5*a+j))
   x=sx*rad*cos(a);y=sy*rad*sin(a);z=sz*zz
   if style=='plantain':
    y*=.83+.17*(1-abs(x)/max(sx,1e-6));x*=1+.085*cos(a)
    if zz>0:z-=sz*.32*math.exp(-((y/(sy*.32))**2))*abs(sin(theta))*(1-min(1,abs(x/sx)))
   else:y*=1-.14*max(0,cos(a))
   row.append(b.vert((ox+ca*x-sa*y,oy+sa*x+ca*y,oz+z)))
  rows.append(row)
 top=b.vert((ox,oy,oz+sz));bottom=b.vert((ox,oy,oz-sz));kind=3 if alt else 2
 for i in range(seg):
  j=(i+1)%seg;u=i/seg;v=(i+1)/seg
  b.face((top,rows[0][i],rows[0][j]),[((u+v)*.5,1),(u,1-1/(rings+1)),(v,1-1/(rings+1))],kind)
  for k in range(rings-1):
   y0=1-(k+1)/(rings+1);y1=1-(k+2)/(rings+1)
   b.face((rows[k][i],rows[k+1][i],rows[k+1][j],rows[k][j]),[(u,y0),(u,y1),(v,y1),(v,y0)],kind)
  b.face((bottom,rows[-1][j],rows[-1][i]),[((u+v)*.5,0),(v,1/(rings+1)),(u,1/(rings+1))],kind)
def seed_placements(spec):
 style=spec['style'];rng=random.Random(spec['seed']);n=36 if style=='nettle' else 34;placements=[]
 rx,ry=(.045,.039) if style=='nettle' else (.054,.032)
 for i in range(n):
  r=.91*sqrt((i+.4)/n);theta=i*pi*(3-sqrt(5))+rng.uniform(-.09,.09)
  x=rx*r*cos(theta);y=ry*r*sin(theta)
  if style=='nettle':s=(rng.uniform(.0015,.0023),rng.uniform(.0010,.00165),rng.uniform(.00055,.00088))
  else:s=(rng.uniform(.0021,.0032),rng.uniform(.00085,.00135),rng.uniform(.00075,.00115))
  rr=sqrt((x/(rx/0.94))**2+(y/(ry/0.94))**2);z=mound_shape(style,rr)+s[2]*.65+.0007
  placements.append(((x,y,z),s,rng.uniform(0,2*pi),rng.randrange(2**31),i%4==0))
 return placements
def main():
 records=[]
 for aid,spec in SPECS.items():
  bpy.ops.wm.read_factory_settings(use_empty=True)
  m=material(aid,spec);style=spec['style'];placements=seed_placements(spec);models=[];lods={}
  for t in range(3):
   b=Builder()
   if style=='nettle':bowl(b,[24,12,8][t])
   else:cloth(b,[7,5,3][t])
   mound(b,style,[22,12,6][t],[4,3,2][t])
   n=[len(placements),9,3][t];indices=[int(i*len(placements)/n) for i in range(n)]
   for i in indices:
    c,s,a,seed,alt=placements[i];factor=[1,1.13,1.35][t];scaled=tuple(x*factor for x in s);cc=(c[0],c[1],c[2]+(scaled[2]-s[2])*.5)
    raised_seed(b,style,cc,scaled,a,[6,5,4][t],[2,1,1][t],seed,alt)
   ob,tri=b.mesh(aid+'_R'+str(t),m,aid,spec);models.append(ob)
   lods['R'+str(t)]={'mesh':ob.name,'triangles':tri,'vertices':len(ob.data.vertices),'individually_shaped_surface_seeds':n,'dimensions_m':[round(v,6) for v in ob.dimensions]}
   assert tri<=[1500,450,160][t],(aid,t,tri)
   print('BOTANICAL_SEED_LOD',aid,t,tri,len(ob.data.vertices),flush=True)
  bpy.ops.object.select_all(action='DESELECT')
  for ob in models:ob.select_set(True)
  pack=OUT/'assets/runtime/resources'/(spec['base']+'.glb')
  bpy.ops.export_scene.gltf(filepath=str(pack),export_format='GLB',use_selection=True,export_animations=False,export_apply=True)
  for i,ob in enumerate(models):ob.location=(i*.2,0,0);ob.hide_render=i>0;ob.hide_set(i>0)
  bpy.ops.file.pack_all();src=OUT/'assets/blender/resources'/(spec['base']+'.blend')
  bpy.ops.wm.save_as_mainfile(filepath=str(src),compress=True)
  records.append({'id':aid,'name':spec['name'],'resource_id':spec['resource_id'],'source_plant_id':spec['plant_id'],'source':str(src.relative_to(OUT)),'pack':str(pack.relative_to(OUT)),'lods':lods,'visual_policy':'Exact inventory/reference seed stock; representative seed count; no novel medical, recipe, natural-scatter or simulated stock authority.'})
 (OUT/'docs/assets/botanical_seed_stocks_manifest.json').write_text(json.dumps({'schema':1,'records':records},indent=2)+'\n')
if __name__=='__main__':main()
