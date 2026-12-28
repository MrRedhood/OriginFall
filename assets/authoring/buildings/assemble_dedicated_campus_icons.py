"""Compose 15 exact transparent source-render tiles and contact sheet; PIL development-only."""
import json,hashlib,sys
from pathlib import Path
from PIL import Image,ImageDraw,ImageFont
root=Path(sys.argv[1]).resolve();m=json.loads((root/'docs/assets/dedicated_campus_exteriors_manifest.json').read_text());out=root/'assets/icons/buildings/dedicated_campus_exteriors_001.png'
atlas=Image.new('RGBA',(800,480),(0,0,0,0));sheet=Image.new('RGB',(2200,1530),(27,36,43));draw=ImageDraw.Draw(sheet)
font='/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf'
def f(s):return ImageFont.truetype(font,s)
draw.text((26,20),'ORIGINFALL  /  DEDICATED MAGIC & SCIENCE EXTERIORS',font=f(32),fill=(232,236,235))
draw.text((26,63),'15 independently placeable original Blender models  •  actual exterior R0 renders  •  inherited gameplay footprints',font=f(20),fill=(165,191,199))
rows=[]
for i,r in enumerate(m['records']):
 path=root/'qa/campus_renders'/f"{r['id']}.png";im=Image.open(path).convert('RGBA');bbox=im.getbbox();assert bbox and min(bbox[0],bbox[1])>=0
 im=im.crop(im.getbbox());tile=im.copy();tile.thumbnail((148,148),Image.Resampling.LANCZOS)
 cell=Image.new('RGBA',(160,160),(0,0,0,0));cell.alpha_composite(tile,((160-tile.width)//2,(160-tile.height)//2))
 x=i%5*160;y=i//5*160;atlas.alpha_composite(cell,(x,y))
 raw=bytearray(cell.tobytes())
 for j in range(0,len(raw),4):
  if raw[j+3]<255:raw[j:j+3]=b'\0\0\0'
 rows.append({'id':r['id'],'name':r['name'],'rect':[x,y,160,160],'coverage_and_opaque_rgba_sha256':hashlib.sha256(raw).hexdigest(),'source_render_sha256':hashlib.sha256(path.read_bytes()).hexdigest()})
 # readable actual mesh preview with no extra artificial concept art
 sx=22+(i%5)*435;sy=112+(i//5)*460
 draw.text((sx,sy),r['id'],font=f(17),fill=(151,181,194));draw.text((sx,sy+27),r['name'],font=f(19),fill=(231,235,232))
 img=im.copy();img.thumbnail((406,375),Image.Resampling.LANCZOS)
 sheet.paste(img,(sx+(410-img.width)//2,sy+64+(375-img.height)//2),img)
atlas.save(out,optimize=True);sheet.save(root/'assets/qa/buildings/dedicated_campus_exteriors_contact_sheet.jpg',quality=92,optimize=True)
sha=hashlib.sha256(out.read_bytes()).hexdigest()
icon={'schema':1,'kind':'dedicated_campus_exterior_icons','repository_path':str(out.relative_to(root)),'atlas_sha256':sha,'atlas_size':[800,480],'records':rows}
(root/'docs/assets/dedicated_campus_exteriors_icon_manifest.json').write_text(json.dumps(icon,indent=2)+'\n')
patch={'schema':1,'operation':'append_exact_bindings_without_changing_existing_rows','packs':{out.name:{'repository_path':str(out.relative_to(root)),'sha256':sha}},'assets':{r['id']:{'pack':out.name,'rect':r['rect'],'asset_id':r['id']} for r in rows}}
(root/'patches/dedicated_campus_icon_bindings_append.json').write_text(json.dumps(patch,indent=2)+'\n')
print('CAMPUS_ICON_ATLAS_OK',len(rows),out.stat().st_size,sha)
# Optional state/LOD review from the dedicated source-role rendering mode.
role_root=root/'qa/campus_roles';role_ids=['BLD-910001','BLD-910012','BLD-910013'];roles=['R0','R1','R2','frame','damaged'];labels=['Near R0','Medium R1','Far R2','Construction frame','Damaged exterior']
if all((role_root/(i+'_'+r+'.png')).is_file() for i in role_ids for r in roles):
 review=Image.new('RGB',(1800,1160),(27,36,43));dr=ImageDraw.Draw(review)
 dr.text((24,18),'ORIGINFALL  /  CAMPUS MESH ROLE REVIEW',font=f(28),fill=(235,238,234))
 dr.text((24,55),'Actual Blender source meshes: near, medium, far, construction and weathered exterior state',font=f(17),fill=(153,182,190))
 for j,id in enumerate(role_ids):
  for i,role in enumerate(roles):
   x=18+i*355;y=100+j*350;dr.text((x,y),id+' · '+labels[i],font=f(16),fill=(230,235,231))
   im=Image.open(role_root/(id+'_'+role+'.png')).convert('RGBA');im=im.crop(im.getbbox());im.thumbnail((320,297),Image.Resampling.LANCZOS)
   review.paste(im,(x+(337-im.width)//2,y+36+(300-im.height)//2),im)
 review.save(root/'assets/qa/buildings/dedicated_campus_roles_review.jpg',quality=90,optimize=True)
