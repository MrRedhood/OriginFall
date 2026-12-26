from pathlib import Path
from PIL import Image,ImageDraw
import sys
p=Path(sys.argv[1]);N=256;ink=(219,218,202,255);dark=(70,80,80,255);stone=(159,151,135,255);wood=(140,102,66,255);steel=(111,131,139,255);water=(61,101,117,255)
for n in (37,44,45,46,49,52,59,60,61,62):
 f=p/f'INF-{n:06}_map.png'
 if not f.exists():continue
 im=Image.open(f).convert('RGBA');im.save(p/f'INF-{n:06}_top_view.png')
 if n in (37,52,59,60,62):continue
 im=Image.new('RGBA',(N,N),(0,0,0,0));d=ImageDraw.Draw(im)
 def ln(points,fill=ink,w=10):d.line(points,fill=fill,width=w,joint='curve')
 def rect(box,fill):d.rounded_rectangle(box,radius=3,fill=fill)
 if n==44:
  rect((57,93,199,211),stone);d.polygon([(43,95),(128,36),(213,95)],fill=wood)
  rect((52,105,204,153),wood)
  for x in (62,109,156):rect((x,113,x+37,146),dark)
  rect((100,162,153,211),dark)
 elif n==45:
  rect((39,143,61,224),steel);ln([(51,142),(207,79)],ink,20)
  for x,y in ((81,130),(134,109),(182,89)):ln([(x-10,y+4),(x+10,y-4)],wood,20)
  ln([(187,130),(235,175)],ink,11);ln([(235,130),(187,175)],ink,11)
 elif n==46:
  ln([(44,222),(44,38),(212,38),(212,222)],steel,12)
  for x in (95,161):ln([(x,38),(x,88)],ink,8)
  ln([(56,88),(95,100),(161,100),(200,88)],ink,7)
 elif n==49:
  rect((28,52,228,69),ink);ln([(42,70),(42,206),(214,206),(214,70)],steel,14)
  rect((65,88,191,174),steel);rect((70,172,186,190),wood)
 elif n==61:
  d.polygon([(84,227),(98,79),(158,79),(172,227)],fill=stone)
  rect((83,71,173,84),ink);rect((99,35,157,70),dark)
  d.polygon([(90,34),(128,6),(166,34)],fill=wood);rect((71,227,185,241),steel)
 im.resize((128,128),Image.Resampling.LANCZOS).save(f)
