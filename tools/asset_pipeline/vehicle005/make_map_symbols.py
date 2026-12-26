from pathlib import Path
from PIL import Image
import sys
p=Path(sys.argv[1])
for n in (42,43,44,45,46,49,50,52,53,54):
 f=p/f"VEH-{n:06}_map.png"
 if f.exists():
  im=Image.open(f).convert("RGBA");assert im.size==(128,128) and im.getchannel("A").getbbox()
