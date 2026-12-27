import bpy, math, os, sys, json, hashlib, collections, bmesh, numpy as np
from mathutils import Vector
from pathlib import Path
SCRIPT=Path(__file__).resolve().parent
# Set these for clean, repeatable Blender builds outside this authoring workspace.
ROOT=Path(os.environ.get('ORIGINFALL_JUV_OUTPUT_DIR',str(SCRIPT))).resolve()
_default=SCRIPT.parent/'life_animals/project/animal_assets'
if not _default.exists() and len(SCRIPT.parents)>=4:_default=SCRIPT.parents[3]/'assets/runtime/fauna'
SOURCE=Path(os.environ.get('ORIGINFALL_ADULT_FAUNA_DIR',str(_default))).resolve()
specs=[
 ('African_Elephant','FAU-000001','African elephant calf','elephant',.43, .88,.90,.83,1.16),
 ('Asian_Elephant','FAU-000002','Asian elephant calf','elephant',.44,.89,.90,.84,1.17),
 ('African_Lion','FAU-000003','African lion cub','lion',.45,.82,.86,.80,1.23),
 ('Bengal_Tiger','FAU-000004','Bengal tiger cub','cat',.44,.84,.87,.80,1.22),
 ('Grey_Wolf','FAU-000006','Grey wolf pup','dog',.45,.84,.87,.79,1.25),
 ('Red_Fox','FAU-000007','Red fox kit','dog',.43,.82,.87,.77,1.24),
 ('Brown_Bear','FAU-000008','Brown bear cub','bear',.43,.83,.92,.79,1.25),
 ('Giraffe','FAU-000014','Giraffe calf','giraffe',.53,.82,.82,.96,1.15),
 ('Zebra','FAU-000015','Zebra foal','foal',.56,.83,.78,1.02,1.13),
 ('Reindeer','FAU-000028','Reindeer calf','deer',.48,.83,.78,1.02,1.17),
 ('Deer','FAU-000030','Red deer fawn','deer',.47,.83,.78,1.02,1.17),
]
def smooth(a,b,x):
 t=max(0,min(1,(x-a)/(b-a)));return t*t*(3-2*t)
def sha(p):
 return hashlib.sha256(p.read_bytes()).hexdigest()
def islands(o):
 v=o.data.vertices;seams=collections.defaultdict(list);edges=collections.defaultdict(set)
 for a in v:seams[tuple(round(x,4) for x in a.co)].append(a.index)
 for e in o.data.edges:
  a,b=e.vertices;edges[a].add(b);edges[b].add(a)
 for group in seams.values():
  for a in group[1:]:edges[group[0]].add(a);edges[a].add(group[0])
 seen=set();parts=[]
 for a in v:
  if a.index in seen:continue
  stack=[a.index];seen.add(a.index);part=[]
  while stack:
   k=stack.pop();part.append(k)
   for j in edges[k]-seen:seen.add(j);stack.append(j)
  coords=[v[k].co for k in part]
  parts.append((part,[min(c[i] for c in coords) for i in range(3)],[max(c[i] for c in coords) for i in range(3)]))
 return sorted(parts,key=lambda a:len(a[0]),reverse=True)
def strip_mature_features(o,kind,head,sh):
 parts=islands(o);delete=set();removed=[]
 for ids,lo,hi in parts[1:]:
  if kind=='deer' and lo[2]>head.z+.035 and hi[2]-lo[2]>.25 and len(ids)>30:remove=True
  elif kind=='lion' and len(ids)>100 and lo[1]>head.y*1.35 and hi[1]<head.y*.20 and hi[2]-lo[2]>.50:remove=True
  elif kind=='elephant' and len(ids)>15 and hi[1]<-abs(head.y)*2.0 and hi[2]<head.z*1.02 and lo[2]>sh*.72 and (hi[0]<-.05 or lo[0]>.05) and hi[1]-lo[1]>.40:remove=True
  else:remove=False
  if remove:delete.update(ids);removed.append({'vertices':len(ids),'min':lo,'max':hi})
 if delete:
  bm=bmesh.new();bm.from_mesh(o.data);bm.verts.ensure_lookup_table();bmesh.ops.delete(bm,geom=[bm.verts[i] for i in delete],context='VERTS');bm.to_mesh(o.data);bm.free();o.data.update()
 return removed
def coat_variant(o,kind,adult,sh,head):
 # Repaint actual UV texels using interpolated rest positions; no new procedural shader.
 if adult not in ('FAU-000003','FAU-000030','FAU-000002','FAU-000001','FAU-000007','FAU-000028'):return
 mat=o.data.materials[0];node=next(n for n in mat.node_tree.nodes if n.type=='TEX_IMAGE' and n.image.colorspace_settings.name!='Non-Color')
 im=node.image;w,h=im.size[:];pixels=np.empty(w*h*4,dtype=np.float32);im.pixels.foreach_get(pixels);pixels=pixels.reshape((h,w,4));uv=o.data.uv_layers.active.data
 o.data.calc_loop_triangles()
 for tri in o.data.loop_triangles:
  tx=np.array([[uv[i].uv.x*(w-1),uv[i].uv.y*(h-1)] for i in tri.loops]);points=np.array([o.data.vertices[i].co[:] for i in tri.vertices]);lo=np.maximum(0,np.floor(tx.min(axis=0)).astype(int));hi=np.minimum([w-1,h-1],np.ceil(tx.max(axis=0)).astype(int))
  if (hi<lo).any():continue
  xx,yy=np.meshgrid(np.arange(lo[0],hi[0]+1),np.arange(lo[1],hi[1]+1));p=tx[0];u=tx[1]-p;v=tx[2]-p;den=u[0]*v[1]-u[1]*v[0]
  if abs(den)<1e-6:continue
  t=((xx-p[0])*v[1]-(yy-p[1])*v[0])/den;r=(u[0]*(yy-p[1])-u[1]*(xx-p[0]))/den;mask=(t>=-.01)&(r>=-.01)&(t+r<=1.01)
  if not mask.any():continue
  xyz=points[0]+t[mask,None]*(points[1]-points[0])+r[mask,None]*(points[2]-points[0]);x,y,z=xyz.T;rr=yy[mask];cc=xx[mask];clr=pixels[rr,cc,:3]
  if adult=='FAU-000030':
   def ss(a,b,t):
    k=np.clip((t-a)/(b-a),0,1);return k*k*(3-2*k)
   blend=ss(sh*.40,sh*.67,z)*(1-ss(sh*1.15,sh*1.43,z))*ss(-.57,-.28,y)*(1-ss(.58,.81,y))*ss(.035,.13,abs(x))
   torso=blend>.55;tint=np.clip(clr*[1.13,.99,.78]+[.040,.018,.008],0,1);clr=clr*(1-blend[:,None])+tint*blend[:,None]
   # Pale discrete spot clusters in lateral body coat, not full-body whitewash.
   dot=np.zeros(len(x),dtype=bool)
   for row,zz in enumerate((sh*.83,sh*.99,sh*1.12)):
    for j,cy in enumerate((-.29,-.13,.04,.21,.38,.55)):
     cy+=.027*(row%2)+.018*math.sin(row*11+j*19);zz1=zz+.025*math.cos(row*7+j*17);radius=.025+.010*((j+row)%3)
     dot|=((y-cy)/radius)**2+((z-zz1)/(radius*.76))**2<1
   dot&=torso;clr[dot]=clr[dot]*.30+np.array([.65,.55,.39])*.70
  elif adult=='FAU-000003':
   torso=(z>sh*.49)&(y>-.86)&(y<.75)
   clr[torso]=np.clip(clr[torso]*[1.1,1.08,1.1]+[.052,.035,.018],0,1)
   dot=(np.sin(y*52+z*11)*np.cos(z*52-y*16)>.77)&torso
   clr[dot]*=.73
  elif kind=='elephant':
   skin=(clr.mean(axis=1)<.22);clr[skin]=np.clip(clr[skin]*1.30+[.038,.027,.017],0,1)
   # Remove residual ivory tusk-root stain baked into adult main-body atlas.
   stain=(y < head.y*1.9)&(z>sh*.82)&(z<sh*1.31)&(abs(x)>sh*.08)&(abs(x)<sh*.35)&(clr[:,0]>.22)&(clr[:,1]>.18)
   clr[stain]=clr[stain]*.20+[.065,.050,.037]
  elif adult in ('FAU-000007','FAU-000028'):
   body=(z>sh*.30)&(y>head.y*.95)
   clr[body]=np.clip(clr[body]*([.82,.86,.93] if adult=='FAU-000007' else [1.05,.92,.79])+[.02,.01,.005],0,1)
  pixels[rr,cc,:3]=clr
 im.pixels.foreach_set(pixels.reshape(-1));im.update();im.pack()
 node.select=True;mat.node_tree.nodes.active=node

