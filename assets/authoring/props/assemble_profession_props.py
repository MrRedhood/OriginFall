#!/usr/bin/env python3
"""Assemble source renders into exact reference-icon atlas and additive profile records."""
import json,hashlib
from pathlib import Path
from PIL import Image,ImageDraw,ImageFont
root=Path(__file__).resolve().parents[3]
m=json.loads((root/'docs/assets/profession_equipment_manifest.json').read_text())
queue=json.loads(Path(__file__).with_name('profession_equipment_queue.json').read_text())
def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
descriptions=[
("Flexible dark tubing, two earpieces and a round metal chestpiece.","Medical listening-equipment reference."),
("A folded woven cuff, rounded bulb silhouette, hose and dial.","Medical assessment equipment reference."),
("A handled molded case with contrasting dark front panel and inert controls.","Emergency medical equipment appearance."),
("A padded two-section blue examination surface on a supported frame.","Assessment-room furnishing reference."),
("A reclining padded chair with armrests, pedestal and overhead lamp silhouette.","Dental-care furnishing reference."),
("A wheeled equipment console with separate display, shelf and probe silhouette.","Sonography-equipment reference."),
("A wheeled upright cabinet with display, colored fascia and exterior tubing forms.","Specialist healthcare equipment reference."),
("Round trial-lens frame with brow bridge, side arms and small adjustment forms.","Vision-assessment equipment appearance."),
("A pair of parallel wood-grip handrails on metal supports and a narrow deck.","Rehabilitation-equipment reference."),
("A compact tabletop instrument with display and wired headphones.","Hearing-assessment equipment reference."),
("A freestanding circular imaging arch and padded patient platform silhouette.","Diagnostic imaging equipment reference."),
("A benchtop optical instrument with curved stand, eyepiece and sample stage.","Pathology laboratory equipment reference."),
("A compact closed benchtop instrument with round lid and front display.","Laboratory equipment reference."),
("A red reel assembly with dark coiled hose and short exterior hose form.","Fire-service exterior or inventory reference."),
("A red cylindrical portable canister with dark handle and hose silhouette.","Fire-service safety equipment appearance."),
("An optical instrument with adjustment block atop a three-leg survey stand.","Outdoor land-survey equipment appearance."),
("A standalone three-leg survey stand with mounting plate; no instrument attached.","Survey support equipment appearance."),
("A green framed freestanding teaching board with chalk tray.","Teaching-equipment reference."),
("A wooden mallet with contrasting metal bands and circular sound block.","Courtroom or administrative reference."),
("A compact countertop till with display, keypad, receipt form and drawer.","Retail checkout-equipment reference."),
("A handheld scanner silhouette supported by a small cradle.","Retail inventory equipment reference."),
("A low-profile metal weighing platform with side-mounted display.","Mail-sorting reference equipment."),
("A padded canvas shoulder bag with flap, straps and buckles.","Postal transport-equipment appearance."),
("A desktop stand supporting a metal-grille broadcast microphone.","Broadcasting-equipment reference."),
("A compact sloped control surface with rows of colored knobs and sliders.","Audio-production reference."),
("A long optical tube on a three-leg stand with eyepiece and objective silhouette.","Outdoor astronomy reference equipment."),
("A rounded pale atmospheric balloon with tether and small payload-box silhouette.","Meteorology field-equipment appearance."),
("A small dark-handled electrical workshop tool with metal tip form and coiled cable.","Electronics workshop tool reference."),
("A box-shaped benchtop instrument with dark display, knobs and handle.","Electrical laboratory equipment reference."),
("A round potter's wheel with low wooden stand and unfinished clay-vessel form.","Ceramic workshop equipment appearance."),
("A wheeled blue seat with footrest, outer paired wheels and supporting frame.","Accessibility-equipment appearance."),
("A vintage camera body with twin reel housings, lens and platform.","Film-production equipment reference."),
("A carved warm-wood violin silhouette with fingerboard, bridge, fine string detailing and separate bow form.","Music and cultural equipment reference."),
("A desk with two dark displays, adjustable supports and control surfaces.","Dispatch-workstation reference."),
("",""),
("A padded stretcher surface with folding support silhouette, four wheels and side guards.","Emergency-transport equipment appearance."),
]
atlas=Image.new('RGBA',(7*160,5*160),(0,0,0,0));gallery=Image.new('RGB',(7*240,5*270),(34,39,43));d=ImageDraw.Draw(gallery)
font=ImageFont.truetype('DejaVuSans.ttf',14);slug_font=ImageFont.truetype('DejaVuSans.ttf',12)
profiles={};icons={};records=[]
refs={r['queue_id']:r for r in queue}
for index,r in enumerate(m['records']):
 aid=r['id'];i=int(r['queue_id'][-3:]);path=root/'qa/renders'/f'{aid}.png';im=Image.open(path).convert('RGBA');assert im.getbbox()
 col,row=index%7,index//7
 # Actual source pixels, crop transparent margin to fill the cell.
 crop=im.crop(im.getbbox());crop.thumbnail((146,146),Image.Resampling.LANCZOS)
 thumbnail=Image.new('RGBA',(160,160));thumbnail.alpha_composite(crop,((160-crop.width)//2,(160-crop.height)//2))
 atlas.alpha_composite(thumbnail,(col*160,row*160));icons[aid]={'pack':'profession_equipment_icons.png','rect':[col*160,row*160,160,160],'asset_id':aid}
 g=im.copy();g.thumbnail((226,226),Image.Resampling.LANCZOS);gallery.paste(g,(col*240+7,row*270+5),g)
 d.text((col*240+8,row*270+231),r['name'],font=font,fill=(235,239,243));d.text((col*240+8,row*270+250),aid+' · '+r['queue_id'],font=slug_font,fill=(155,196,213))
 desc,use=descriptions[i-1]
 if i in {14,15,16,17,26,27,31,36}:context="Portable or outdoor-visible reference; deployment is not implemented."
 else:context="Inventory/encyclopedia reference only; no building interior or automatic world placement."
 profiles[aid]={'name':r['name'],'category':'Civilian profession equipment reference','description':desc,'use':use+' Inert art only; no diagnosis, treatment, safety, production, or job functionality.','find':r['profession_reference']+'; intended facility reference '+r['station_reference']+'. '+context,'acquire':'No separately verified acquisition, recipe, operational station binding or inventory transaction. Reference visual only; equipment does not award stock or grant professional capability.','status':'verified visual; gameplay support not implemented','source':'docs/assets/profession_equipment_status.md','queue_id':r['queue_id'],'profession_reference':r['profession_reference'],'facility_reference':r['station_reference'],'appearance_role':'portable_reference' if i in {14,15,16,17,26,27,31,36} else 'inventory_reference'}
 r['runtime_sha256']=sha(root/r['pack']);r['source_sha256']=sha(root/r['source']);r['icon']=icons[aid];r['placement_policy']=profiles[aid]['appearance_role']
 records.append(r)
icon_path=root/'assets/icons/machinery/profession_equipment_icons.png';atlas.save(icon_path,optimize=True)
gallery.save(root/'assets/qa/props/profession_equipment_gallery.jpg',quality=91)
m['records']=records
m['reuse']=[{'id':'WEA-000151','queue_id':'JOB-EQ-035','name':'Welding mask','disposition':'reuse','canonical_name':'Welding face shield','pack':'assets/runtime/wearables/Legacy_Priority_Wearables_148_157.glb','lod_nodes':{'R0':['WEA-000151_R0_MAIN'],'R1':['WEA-000151_R1_MAIN'],'R2':['WEA-000151_R2_MAIN']},'runtime_sha256':sha((root/'assets/runtime/wearables/Legacy_Priority_Wearables_148_157.glb') if (root/'assets/runtime/wearables/Legacy_Priority_Wearables_148_157.glb').exists() else (root/'qa/reuse_welding_shield.glb')),'reason':'Existing face shield visual; no second mask model, no new primary or safety guarantee.'}]
m['icon_pack']={'repository_path':str(icon_path.relative_to(root)),'sha256':sha(icon_path)}
(root/'docs/assets/profession_equipment_manifest.json').write_text(json.dumps(m,indent=2)+'\n')
(root/'docs/assets/profession_equipment_profile_additions.json').write_text(json.dumps({'schema':1,'records':profiles},indent=2)+'\n')
(root/'docs/assets/profession_equipment_icon_additions.json').write_text(json.dumps({'schema':1,'packs':{'profession_equipment_icons.png':m['icon_pack']},'assets':icons},indent=2)+'\n')
