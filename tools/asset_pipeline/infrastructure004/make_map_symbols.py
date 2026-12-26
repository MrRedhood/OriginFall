from pathlib import Path
from PIL import Image,ImageDraw
import sys
p=Path(sys.argv[1]);N=256;ink=(219,218,202,255);dark=(70,80,80,255);stone=(159,151,135,255);wood=(140,102,66,255);steel=(111,131,139,255);water=(61,101,117,255)
for n in (63,76,77,79,82,89,94,97,104,109):
 f=p/f'INF-{n:06}_map.png'
 if not f.exists():continue
 im=Image.open(f).convert('RGBA');im.save(p/f'INF-{n:06}_top_view.png')
 if n in (63,77,82,94,109):continue
 im=Image.new('RGBA',(N,N),(0,0,0,0));d=ImageDraw.Draw(im)
 def ln(points,fill=ink,w=10):d.line(points,fill=fill,width=w,joint='curve')
 def rect(box,fill):d.rounded_rectangle(box,radius=3,fill=fill)
 if n==76:
  d.pieslice((24,38,232,238),180,360,fill=steel);rect((24,138,232,222),steel);rect((47,138,209,213),dark)
 elif n==79:
  rect((94,82,162,225),stone);rect((70,42,186,97),steel);rect((79,51,177,83),dark);d.polygon([(66,42),(128,18),(190,42)],fill=ink)
 elif n==89:
  ln([(128,35),(128,225)],steel,17);d.ellipse((101,14,155,58),fill=ink);rect((84,215,172,235),stone);rect((151,170,204,216),steel)
 elif n==97:
  for x in (64,128,192):
   rect((x-25,77,x+25,216),steel);d.ellipse((x-25,53,x+25,100),fill=ink)
  rect((113,41,143,220),stone);rect((53,105,203,118),dark)
 elif n==104:
  rect((26,53,230,206),steel)
  for x in (78,178):rect((x-35,98,x+35,192),dark)
  rect((20,204,236,224),stone)
 im.resize((128,128),Image.Resampling.LANCZOS).save(f)
