from pathlib import Path
p=Path(__file__).resolve().parent/"render_refinement.py"
s=p.read_text().replace('"reference_renders"','"npc_grid_renders"').replace('scene.cycles.samples=32','scene.cycles.samples=12').replace('for typ in ["full","face"]','for typ in ["full"]').replace('resolution_x=600;scene.render.resolution_y=900','resolution_x=300;scene.render.resolution_y=450')
__file__=str(p);exec(compile(s,str(p),"exec"),globals())
