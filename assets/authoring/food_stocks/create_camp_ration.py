"""Independent camp fruit-and-nut ration visual (PFS-000104), original Blender source.
No recipe or gameplay authority; canonical resource is camp_fruit_nut_ration.
"""
import bpy,pathlib,json,math,random
from mathutils import Vector
from math import pi,sin,cos,sqrt
ROOT=pathlib.Path(__file__).resolve().parents[3];rng=random.Random(104619)
ID='PFS-000104'
def material():
 m=bpy.data.materials.new('Camp ration original PBR atlas');m.use_nodes=True;nd=m.node_tree.nodes;lk=m.node_tree.links;p=nd['Principled BSDF'];p.inputs['Metallic'].default_value=0;p.inputs['Roughness'].default_value=.82
 for kind,y,non in [('albedo',240,False),('normal',-60,True),('roughness',-360,True)]:
  im=bpy.data.images.load(str(ROOT/'qa/atlas'/('camp_ration_'+kind+'.png')),check_existing=False);im.name='camp_ration_'+kind;im.colorspace_settings.name='Non-Color' if non else 'sRGB';im.pack()
  tex=nd.new('ShaderNodeTexImage');tex.image=im;tex.location=(-400,y);tex.extension='EXTEND'
  if kind=='albedo':lk.new(tex.outputs['Color'],p.inputs['Base Color'])
  elif kind=='normal':
   n=nd.new('ShaderNodeNormalMap');n.location=(-120,-50);n.inputs['Strength'].default_value=.85;lk.new(tex.outputs['Color'],n.inputs['Color']);lk.new(n.outputs['Normal'],p.inputs['Normal'])
  else:
   g=nd.new('ShaderNodeSeparateColor');g.mode='RGB';g.location=(-120,-340);lk.new(tex.outputs['Color'],g.inputs['Color']);lk.new(g.outputs['Green'],p.inputs['Roughness'])
 return m
def uv(k,u,v):
 # Atlas row 0 at top; Blender UV v originates bottom.
 ox=(k%2)*.5;oy=(1-k//2)*.5;pad=.012
 return (ox+pad+(.5-2*pad)*u,oy+pad+(.5-2*pad)*v)
class Builder:
 def __init__(self):self.v=[];self.f=[];self.uv=[]
 def vert(self,p):self.v.append(tuple(p));return len(self.v)-1
 def face(self,indices,coords,k):
  self.f.append(tuple(indices));self.uv.append([uv(k,u,v) for u,v in coords])
 def mesh(self,name,m):
  zmin=min(v[2] for v in self.v);self.v=[(x,y,z-zmin) for x,y,z in self.v]
  data=bpy.data.meshes.new(name);data.from_pydata(self.v,[],self.f);data.update()
  layer=data.uv_layers.new(name='Atlas')
  for poly,coords in zip(data.polygons,self.uv):
   for loop,co in zip(poly.loop_indices,coords):layer.data[loop].uv=co
   poly.use_smooth=True
  assert not data.validate(verbose=False,clean_customdata=False)
  ob=bpy.data.objects.new(name,data);bpy.context.collection.objects.link(ob);data.materials.append(m)
  ob['asset_id']=ID;ob['resource_id']='camp_fruit_nut_ration';ob['visual_only']=True
  data.calc_loop_triangles();return ob,len(data.loop_triangles)
def tray(b,N,detail):
 # Hand-woven shallow gathering tray. Outer/inner faces are visible as stock
 # support, not a building interior. Slightly irregular rim geometry.
 rings=[(.12,.087,.006),(.145,.108,.011),(.191,.143,.052),(.189,.140,.060),(.181,.133,.055),(.133,.096,.018)]
 ids=[]
 for k,(rx,ry,z) in enumerate(rings):
  row=[]
  for i in range(N):
   a=2*pi*i/N;w=1+.012*sin(a*5+.4)+.009*cos(a*7+.3)
   row.append(b.vert((rx*cos(a)*w,ry*sin(a)*w,z+.001*sin(a*4+k*.3))))
  ids.append(row)
 for k in range(len(ids)-1):
  for i in range(N):
   j=(i+1)%N;U=i/N;V=(i+1)/N
   b.face([ids[k][i],ids[k][j],ids[k+1][j],ids[k+1][i]],[(U,k/6),(V,k/6),(V,(k+1)/6),(U,(k+1)/6)],0)
 # Solid floor and low exterior base.
 for ring,z,rev in [(ids[0],.006,True),(ids[-1],.018,False)]:
  c=b.vert((0,0,z))
  for i in range(N):
   j=(i+1)%N;A=i*2*pi/N;B=(i+1)*2*pi/N
   pts=[c,ring[i],ring[j]];coords=[(.5,.5),(.5+.49*cos(A),.5+.49*sin(A)),(.5+.49*cos(B),.5+.49*sin(B))]
   if rev:pts=pts[::-1];coords=coords[::-1]
   b.face(pts,coords,0)
 # Braided rim, compact sweep geometry. One/two bands by quality.
 bands=2 if detail==0 else 1 if detail==1 else 0
 for band in range(bands):
  rows=[];segments=N;cross=4 if detail else 5
  for i in range(segments):
   a=2*pi*i/segments;phase=a*11+band*pi;radius=.0042 if detail==0 else .0046
   x=(.185+.003*cos(phase))*cos(a);y=(.137+.003*cos(phase))*sin(a);z=.058+.003*sin(phase)
   row=[]
   for j in range(cross):
    t=2*pi*j/cross;row.append(b.vert((x+radius*cos(t)*cos(a),y+radius*cos(t)*sin(a),z+radius*sin(t))))
   rows.append(row)
  for i in range(segments):
   ii=(i+1)%segments
   for j in range(cross):
    jj=(j+1)%cross
    b.face([rows[i][j],rows[ii][j],rows[ii][jj],rows[i][jj]],[(i/segments,j/cross),((i+1)/segments,j/cross),((i+1)/segments,(j+1)/cross),(i/segments,(j+1)/cross)],0)
def piece(b,kind,center,scale,angle,seg,rings,seed):
 # Compact organic volume, distinct ingredient silhouette per kind.
 rr=random.Random(seed);sx,sy,sz=scale;ox,oy,oz=center;ca=cos(angle);sa=sin(angle);rows=[]
 phase=rr.random()*2*pi
 for j in range(1,rings+1):
  theta=pi*j/(rings+1);r=sin(theta);zz=cos(theta)
  row=[]
  for i in range(seg):
   a=2*pi*i/seg
   if kind==1: # pointed hazelnut kernel; longitudinal ridges, not a sphere.
    rad=r*(.86+.14*sin(theta))*(1+.09*cos(3*a+phase));xx=sx*rad*cos(a);yy=sy*rad*sin(a);z=sz*(zz+.12*zz*abs(zz))
   elif kind==2: # irregular flattened fruit wedge/piece.
    rad=r*(1+.14*cos(3*a+phase)+.08*sin(5*a+j*.9));xx=sx*rad*cos(a);yy=sy*rad*sin(a);z=sz*(zz+.09*cos(a*4+phase)*r)
   else: # dark shrivelled berry aggregate silhouette, few broad lobes.
    rad=r*(1+.14*sin(4*a+j*.6+phase)+.06*cos(3*a));xx=sx*rad*cos(a);yy=sy*rad*sin(a);z=sz*(zz+.10*cos(3*a+phase)*r)
   row.append(b.vert((ox+ca*xx-sa*yy,oy+sa*xx+ca*yy,oz+z)))
  rows.append(row)
 top=b.vert((ox,oy,oz+sz*(1.10 if kind==1 else 1)));bot=b.vert((ox,oy,oz-sz*(1.10 if kind==1 else 1)))
 for i in range(seg):
  j=(i+1)%seg;u0=i/seg;u1=(i+1)/seg
  b.face([top,rows[0][i],rows[0][j]],[((u0+u1)*.5,1),(u0,1-1/(rings+1)),(u1,1-1/(rings+1))],kind)
  for k in range(rings-1):
   y0=1-(k+1)/(rings+1);y1=1-(k+2)/(rings+1)
   b.face([rows[k][i],rows[k+1][i],rows[k+1][j],rows[k][j]],[(u0,y0),(u0,y1),(u1,y1),(u1,y0)],kind)
  b.face([bot,rows[-1][j],rows[-1][i]],[((u0+u1)*.5,0),(u1,1/(rings+1)),(u0,1/(rings+1))],kind)
def placements():
 # Golden-angle spread creates a heterogeneous quantity without a
 # food/weight claim. Deliberate mix of three visual families.
 out=[]
 kinds=[1,3,2,1,3,2,3,1,2,3,1,1,3,2,1,3,2,1,3,1,2,3,1,2,3,1,2,3,1,3,1,2,3,2,1,3,1]
 for i,k in enumerate(kinds):
  r=sqrt((i+.5)/len(kinds));t=i*pi*(3-sqrt(5))
  x=.131*r*cos(t);y=.094*r*sin(t)
  if k==1:s=(rng.uniform(.012,.017),rng.uniform(.008,.013),rng.uniform(.008,.012))
  elif k==2:s=(rng.uniform(.015,.024),rng.uniform(.009,.016),rng.uniform(.006,.010))
  else:s=(rng.uniform(.010,.016),rng.uniform(.008,.013),rng.uniform(.009,.014))
  z=.019+s[2]+rng.uniform(0,.003)+.010*r*r
  out.append((k,(x,y,z),s,rng.uniform(0,2*pi),rng.randrange(2**31)))
 return out
def main():
 bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
 m=material();pl=placements();models=[];rec={}
 for t in range(3):
  b=Builder();n=[28,14,8][t];tray(b,n,t)
  idx=list(range(len(pl))) if t==0 else [0,1,2,4,6,8,10,13,15,17,19,21,23,25,29,31,35] if t==1 else [0,2,4,7,13,19,24,26,31,35]
  for i in idx:
   k,c,s,a,seed=pl[i];factor=[1.13,1.53,1.98][t]
   ss=tuple(v*factor for v in s);cc=(c[0],c[1],c[2]+ss[2]-s[2]);piece(b,k,cc,ss,a,[8,6,5][t],[3,2,1][t],seed)
  label='R'+str(t);name=ID+'_'+label;ob,num=b.mesh(name,m);models.append(ob);rec[label]={'mesh':name,'triangles':num,'vertices':len(ob.data.vertices),'piece_count':len(idx),'dimensions_m':[round(v,5) for v in ob.dimensions]}
  assert num<=[2800,700,200][t],(label,num)
  print(label,num,flush=True)
 bpy.ops.object.select_all(action='DESELECT')
 for ob in models:ob.select_set(True)
 bpy.ops.export_scene.gltf(filepath=str(ROOT/'assets/runtime/food_stocks/Camp_Fruit_Nut_Ration.glb'),export_format='GLB',use_selection=True,export_animations=False,export_apply=True)
 # Editable gallery source, only R0 visible by default; each mesh is at
 # independent export ground pivot. Source layout purely authoring.
 for j,ob in enumerate(models):ob.location=(j*.55,0,0);ob.hide_render=(j>0);ob.hide_set(j>0)
 bpy.ops.file.pack_all();bpy.ops.wm.save_as_mainfile(filepath=str(ROOT/'assets/blender/food_stocks/Camp_Fruit_Nut_Ration.blend'),compress=True)
 (ROOT/'docs/assets/camp_fruit_nut_ration_manifest.json').write_text(json.dumps({'schema':1,'id':ID,'resource_id':'camp_fruit_nut_ration','name':'Camp fruit-and-nut ration','source':'assets/blender/food_stocks/Camp_Fruit_Nut_Ration.blend','pack':'assets/runtime/food_stocks/Camp_Fruit_Nut_Ration.glb','lods':rec,'visual_policy':'Inventory/reference stock serving; no recipe authority, physiology or nutrition claim'},indent=2)+'\n')
if __name__=='__main__':main()
