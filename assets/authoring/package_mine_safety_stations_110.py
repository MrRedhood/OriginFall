from pathlib import Path
import json,gzip,csv,io,shutil,re
from PIL import Image,ImageDraw
p=Path('result2');o=Path('payload');pack='Mine_Safety_Stations_110';slug='mine_safety_stations_110'
for f in ('assets/blender/buildings','assets/runtime/buildings','assets/runtime/map_icons','assets/qa','assets/authoring'):(o/f).mkdir(parents=True,exist_ok=True)
m=json.loads((p/'manifest_validated.json').read_text());records=m['records'];ids=[int(x['id'][4:]) for x in records];assert ids==list(range(1091,1101))
for r in records:
 g=r['game_ready'];assert g['R0']['triangles']<=2500 and g['R1']['triangles']<=800 and g['R2']['triangles']<=250
def sheet(path,prefixes,w,h,cols):
 rows=(len(ids)+cols-1)//cols;out=Image.new('RGB',(w*cols,(h+22)*rows*len(prefixes)),(39,46,47));d=ImageDraw.Draw(out)
 for j,(label,call) in enumerate(prefixes):
  for i,n in enumerate(ids):
   im=Image.open(p/call(n)).convert('RGB').resize((w,h));x=i%cols*w;y=(j*rows+i//cols)*(h+22);out.paste(im,(x,y));d.text((x+5,y+h+3),f'{n} {label}',fill='white')
 out.save(o/'assets/qa'/path,quality=88)
sheet(slug+'_contact.jpg',[('MASTER',lambda n:f'preview_{n:02}.png'),('R0',lambda n:f'R0_{n:02}.png')],320,320,5)
sheet(slug+'_states.jpg',[(t,lambda n,t=t:f'state_{n:02}_{t}.png') for t in ('frame','damaged','ruined')],180,180,10)
sheet(slug+'_lods.jpg',[(t,lambda n,t=t:f'state_{n:02}_{t}.png') for t in ('R1','R2')],180,180,10)
atlas=Image.new('RGBA',(640,256));rects={}
for i,n in enumerate(ids):
 im=Image.open(p/f'map_{n:02}.png');assert im.mode=='RGBA' and im.getchannel('A').getextrema()[0]==0 and im.getchannel('A').getextrema()[1]>0
 x,y=i%5*128,i//5*128;atlas.paste(im,(x,y));rects[f'BLD-{n:06}']=[x,y,128,128]
atlas.save(o/'assets/runtime/map_icons'/f'{pack}_map.png',optimize=True)
m['catalog_verification']={'repository_commit':'ced0181a2e76b6bf4728c3f28f64658d50cdbcaa','source_blob_sha':'a795e02402f0109983d16be901ce701018cc1dab','source_path':'docs/buildings/originfall_buildings_mega_batch_006_030.md.gz','source_ids':'BLD-001091–001100','design_scope':'Exterior only; Technology-dependent mine safety station exterior architecture, material-differentiated inert exterior check-in/shelter architecture, generic courtyard markers and site context only; no functional mine safety engineering, operational machinery, interior, or safety procedure instruction.'}
m['map_atlas']={'file':pack+'_map.png','width':640,'height':256,'rects_pixels':rects,'source':'actual rendered R0 transparent exterior'}
m['asset_validation']['state_visual_review']='Actual intact, condition and distance LOD renders reviewed.'
m['asset_validation']['reopen']=(Path('reopen2.log').read_text().splitlines()[0])
assert Path('gallery2.log').read_text().startswith('GALLERY_NON_OVERLAP 10')
m['asset_validation']['master_gallery']='Actual reopened source MASTER AABB check: 10 independent footprints, no pair overlapping; max 20 x 16 m, gallery spacing 39 m.'
(o/'assets/qa'/f'{slug}_manifest.json').write_text(json.dumps(m,indent=2))
for suf,loc in [('blend','assets/blender/buildings'),('glb','assets/runtime/buildings')]:shutil.copyfile(p/f'{pack}.{suf}',o/loc/f'{pack}.{suf}')
for src,dst in [('build_mine_safety_stations.py',slug+'.py'),('render_states.py','render_'+slug+'_states.py'),('render_lod.py','render_'+slug+'_lods.py'),('package.py','package_'+slug+'.py')]:shutil.copyfile(Path('.')/src,o/'assets/authoring'/dst)
