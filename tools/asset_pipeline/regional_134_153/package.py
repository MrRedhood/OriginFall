from pathlib import Path
import json,shutil,sys
from PIL import Image, ImageDraw
root=Path('payload/assets')
for group in sys.argv[1:]:
 p=Path('jobs')/group
 assert 'PASS GALLERY 10' in (p/'renderlog').read_text()
 m=json.loads((p/'manifest_validated.json').read_text())
 pack=m['pack'];slug=pack.lower()
 records=m['records'];ids=[r['id'] for r in records]
 assert ids==['BLD-%06d'%i for i in range(int(group)*10-9,int(group)*10+1)]
 for r in records:
  for tier,limit in zip(['R0','R1','R2'],[2500,800,250]):
   assert r['game_ready'][tier]['triangles']<=limit
 for directory in ['qa','blender/buildings','runtime/buildings','runtime/map_icons']:(root/directory).mkdir(parents=True,exist_ok=True)
 for category,tiers,size,cols in [('contact',['MASTER','R0'],320,5),('lods',['R1','R2'],180,10),('states',['frame','damaged','ruined'],180,10)]:
  rows=10//cols
  out=Image.new('RGB',(cols*size,(size+22)*rows*len(tiers)),(39,46,47));draw=ImageDraw.Draw(out)
  for j,t in enumerate(tiers):
   img=Image.open(p/(t+'.png')).convert('RGB')
   assert img.size==(5*size,2*size)
   for i,aid in enumerate(ids):
    u,v=i%5*size,i//5*size;x,y=i%cols*size,(i//cols+j*rows)*(size+22)
    out.paste(img.crop((u,v,u+size,v+size)),(x,y));draw.text((x+5,y+size+3),aid+' '+t,fill='white')
  out.save(root/'qa'/(slug+'_'+category+'.jpg'),quality=91)
 atlas=Image.open(p/'map.png')
 assert atlas.size==(640,256) and atlas.mode=='RGBA'
 rects={}
 for i,aid in enumerate(ids):
  x,y=i%5*128,i//5*128
  a=atlas.crop((x,y,x+128,y+128)).getchannel('A')
  left,top,right,bottom=a.getbbox()
  assert 0<left<right<128 and 0<top<bottom<128,(aid,a.getbbox())
  rects[aid]=[x,y,128,128]
 atlas.save(root/'runtime/map_icons'/(pack+'_map.png'))
 m['map_atlas']={'file':pack+'_map.png','rects_pixels':rects,'width':640,'height':256,'source':'Rendered R0 silhouettes'}
 m['catalog_verification']={'repository_commit':'54fa0010377ac4ad576716a5d6e7081c26b67983','source_blob_sha':'b9c307fbc345de21a0924a80302bdeda3cdc21ec','source_path':records[0]['source'],'source_ids':[ids[0],ids[-1]],'design_scope':'Exterior visuals only. No terrain, navigation, flotation, anchors, colliders or gameplay.'}
 m['asset_validation']['reopen']='70 meshes, 10 independent gallery positions and packed images checked in Blender.'
 (root/'qa'/(slug+'_manifest.json')).write_text(json.dumps(m,indent=2))
 for ext,folder in [('blend','blender'),('glb','runtime')]:shutil.copyfile(p/(pack+'.'+ext),root/folder/'buildings'/(pack+'.'+ext))
 print(pack,flush=True)
