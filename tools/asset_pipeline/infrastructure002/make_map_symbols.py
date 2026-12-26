"""Original transparent cartographic bridge-type symbols. Keep top views for QA."""
from pathlib import Path
from PIL import Image, ImageDraw
import sys
p=Path(sys.argv[1]);N=256;ink=(219,218,202,255);dark=(80,86,83,255);stone=(157,149,130,255);wood=(140,102,66,255);steel=(113,128,133,255);water=(61,101,117,255)
for n in (24,25,26,27,28,30,31,32,33,36):
 f=p/f'INF-{n:06}_map.png'
 if not f.exists():continue
 im=Image.open(f).convert('RGBA');im.save(p/f'INF-{n:06}_top_view.png')
 if n==36:continue # actual top-down track symbol is clearest
 im=Image.new('RGBA',(N,N),(0,0,0,0));d=ImageDraw.Draw(im)
 def ln(points,fill=ink,w=10):d.line(points,fill=fill,width=w,joint='curve')
 def rect(box,fill):d.rounded_rectangle(box,radius=3,fill=fill)
 if n==24:
  rect((25,75,231,136),stone);d.ellipse((72,111,184,223),fill=(0,0,0,0));d.rectangle((72,168,184,229),fill=(0,0,0,0));ln([(24,74),(232,74)],ink,12)
 elif n==25:
  rect((38,90,218,191),wood);d.polygon([(26,99),(128,35),(230,99)],fill=ink);rect((92,114,164,191),dark);ln([(23,202),(233,202)],wood,12)
 elif n==26:
  ln([(24,111),(232,111)],wood,28)
  for x in (46,101,156,211):d.ellipse((x-21,126,x+21,185),fill=steel)
  ln([(26,195),(72,186),(118,195),(164,186),(210,195),(232,189)],water,6)
 elif n==27:
  ln([(25,178),(231,178)],steel,16);ln([(44,175),(44,65),(94,65),(128,65),(162,65),(212,65),(212,175)],steel,11)
  ln([(44,175),(94,65),(128,175),(162,65),(212,175)],ink,9)
 elif n==28:
  rect((24,91,232,118),ink);rect((29,123,227,159),steel);rect((45,159,75,211),stone);rect((181,159,211,211),stone)
 elif n==30:
  ln([(24,184),(232,184)],ink,15);ln([(128,184),(128,35)],steel,14)
  for x in (35,79,177,221):ln([(128,46),(x,178)],ink,6)
 elif n==31:
  ln([(22,180),(234,180)],ink,15)
  for x in (68,188):ln([(x,35),(x,205)],steel,14)
  ln([(22,170),(68,37),(88,99),(128,139),(168,99),(188,37),(234,170)],ink,7)
  for x,y in ((88,99),(128,139),(168,99)):ln([(x,y),(x,174)],steel,5)
 elif n==32:
  rect((18,76,238,158),stone)
  for x in (62,128,194):
   d.ellipse((x-25,106,x+25,177),fill=(0,0,0,0));d.rectangle((x-25,138,x+25,190),fill=(0,0,0,0))
  ln([(18,69),(238,69)],steel,8)
 elif n==33:
  rect((25,161,75,208),stone);rect((181,161,231,208),stone)
  ln([(42,160),(117,74)],ink,20);ln([(139,74),(214,160)],ink,20);ln([(25,216),(231,216)],water,6)
 im.resize((128,128),Image.Resampling.LANCZOS).save(f)
