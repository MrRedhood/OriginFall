from pathlib import Path
p=Path(__file__).resolve().parent/"smooth_cloth_weights.py"
s=p.read_text().replace('"_DrapedPallu"]','"_DrapedPallu","_WrapFold","_KneeLengthTunic"]')
__file__=str(p);exec(compile(s,str(p),"exec"),globals())
