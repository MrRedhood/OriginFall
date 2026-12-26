from pathlib import Path
from PIL import Image,ImageDraw
import sys
p=Path(sys.argv[1]);N=256;ink=(219,218,202,255);dark=(70,80,80,255);stone=(159,151,135,255);steel=(111,131,139,255);water=(61,101,117,255)
for n in (118,119,121,123):
 f=p/f'INF-{n:06}_map.png'
 if not f.exists():continue
 im=Image.open(f).convert('RGBA');im.save(p/f'INF-{n:06}_top_view.png')
 im=Image.new('RGBA',(N,N),(0,0,0,0));d=ImageDraw.Draw(im)
 def ln(points,fill=ink,w=10):d.line(points,fill=fill,width=w,joint='curve')
 def rect(box,fill):d.rounded_rectangle(box,radius=3,fill=fill)
 if n==118:
  rect((26,66,230,119),steel)
  for x in (66,190):d.ellipse((x-33,123,x+33,191),fill=ink)
  ln([(24,207),(72,198),(122,207),(172,198),(230,207)],water,7)
 elif n==119:
  rect((40,46,216,215),steel);d.ellipse((66,65,190,189),fill=ink);d.ellipse((84,83,172,171),fill=dark);rect((105,123,151,133),stone)
 elif n==121:
  d.ellipse((31,31,225,225),fill=ink);d.ellipse((75,75,181,181),fill=(0,0,0,0))
  for p0,p1 in (((128,14),(128,45)),((128,211),(128,242)),((14,128),(45,128)),((211,128),(242,128))):ln([p0,p1],steel,13)
 elif n==123:
  ln([(24,216),(232,216)],steel,16);ln([(43,216),(43,97),(81,43),(175,43),(213,97),(213,216)],ink,12)
  rect((25,177,91,218),steel);rect((165,177,231,218),steel)
 im.resize((128,128),Image.Resampling.LANCZOS).save(f)
