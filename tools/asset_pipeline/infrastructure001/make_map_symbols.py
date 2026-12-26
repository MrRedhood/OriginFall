"""Transparent map symbol for the facade; top view would show an unreadable narrow strip."""
from pathlib import Path
from PIL import Image,ImageDraw
import sys
p=Path(sys.argv[1]);f=p/'INF-000019_map.png'
if f.exists():
    im=Image.open(f).convert('RGBA');im.save(p/'INF-000019_top_view.png')
n=256;im=Image.new('RGBA',(n,n),(0,0,0,0));d=ImageDraw.Draw(im)
d.rounded_rectangle((54,124,202,232),radius=12,fill=(67,73,76,255),outline=(188,184,168,255),width=8)
d.ellipse((34,18,222,205),fill=(170,165,149,255),outline=(92,96,91,255),width=8)
d.rectangle((34,110,222,169),fill=(170,165,149,255))
d.ellipse((68,54,188,177),fill=(36,42,45,255))
d.rectangle((68,114,188,170),fill=(36,42,45,255))
d.line((128,183,128,226),fill=(211,210,191,255),width=6)
im.resize((128,128),Image.Resampling.LANCZOS).save(f)
