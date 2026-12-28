"""Generate compact publication contact sheets from exact matched Blender renders."""
import pathlib
from PIL import Image, ImageDraw, ImageFont, ImageOps
root=pathlib.Path(__file__).resolve().parents[4]
source=root/'qa/renders'; dest=root/'docs/assets/previews'
dest.mkdir(exist_ok=True,parents=True)
names=['om','mira','ananya','kavya','ishita']
bg='#17232c'; fg='#e8eced'; muted='#b4c1c6'
def font(size):
    return ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf',size)
def paste(canvas,path,box):
    im=Image.open(path).convert('RGB'); im.thumbnail((box[2],box[3]),Image.Resampling.LANCZOS)
    canvas.paste(im,(box[0]+(box[2]-im.width)//2,box[1]+(box[3]-im.height)//2))
def title(draw,text,sub):
    draw.text((18,12),text,font=font(23),fill=fg);draw.text((18,44),sub,font=font(15),fill=muted)
w=1400; tile_w=684; tile_h=390
c=Image.new('RGB',(w,916),bg);d=ImageDraw.Draw(c)
title(d,'OriginFall | Founders: clothed silhouette refinement','Actual Blender renders at shared metre scale • same identities and camera • no primary additions')
for j,view in enumerate(('front','threequarter')):
    for i,tier in enumerate(('before','after')):
        x=8+i*694;y=76+j*418
        d.text((x+6,y),f'{tier.title()} • {view.replace("threequarter","three-quarter")}',font=font(17),fill=fg)
        paste(c,source/f'lineup_{tier}_{view}.png',(x,y+26,tile_w,tile_h))
c.save(dest/'founder_body_lineup.jpg',quality=91,optimize=True)
for view in ('side','garment'):
    tw=260;th=335;w=1320
    c=Image.new('RGB',(w,830),bg);d=ImageDraw.Draw(c)
    title(d,'OriginFall | Founder '+('profile comparison' if view=='side' else 'woven garment close comparison'),'Five individual adults • matched actual render lighting and camera • original art')
    for i,name in enumerate(names):
        x=8+i*262;d.text((x+8,75),name.title(),font=font(18),fill=fg)
        for j,tier in enumerate(('before','after')):
            y=105+j*357;paste(c,source/f'{name}_{tier}_{view}.png',(x,y,tw,th))
            d.text((x+8,y+th+2),tier.title(),font=font(14),fill=muted)
    c.save(dest/f'founder_body_{view}_comparison.jpg',quality=91,optimize=True)
