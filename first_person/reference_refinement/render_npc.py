from pathlib import Path
p=Path(__file__).resolve().parent/"render_refinement.py"
s=p.read_text().replace('"reference_renders"','"npc_renders"')
__file__=str(p);exec(compile(s,str(p),"exec"),globals())
