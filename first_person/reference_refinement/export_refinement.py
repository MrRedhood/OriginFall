"""Reuse the verified original export gates and exact ID/LOD names in isolated output."""
from pathlib import Path
base=Path(__file__).resolve().parent.parent/"authoring"
path=base/"export_story_character.py"
src=path.read_text().replace('out=root/"runtime"','out=root/"reference_runtime"').replace('root/"characters/textures/story_skin_micro_normal.png"','root/"reference_characters/textures/story_skin_micro_normal.png"')
__file__=str(path)
exec(compile(src,str(path),"exec"),globals())
