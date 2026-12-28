"""Original exterior garment styles for exact existing non-founder render archetypes."""
from pathlib import Path
import os
# Repo-native output paths; temporary renders/candidates are isolated and may
# be explicitly redirected by authoring/CI without changing canonical paths.
OUT=Path(__file__).resolve().parents[4]
QA=Path(os.environ.get("ORIGINFALL_PRACTICAL_QA_DIR",str(OUT/"qa/practical_garments"))).resolve()
QA.mkdir(parents=True,exist_ok=True)
BASE_COMMIT='f49028e3a350750c6c8eaf2e11d22bc92e618d4f'
SPECS={
 'adult-male-02': {
   'baseline_runtime_sha256':'8f3b8eb0d8baf8f3c61e52cf1431e49826a0b34e09eacf58d1890f51841f81d0',
   'baseline_source_sha256':'b2ec954faf8a83b9006b3f366a0bd71196dcdd32392576f69cf6356343d0cbf2',
   'style':'Fitted open-front work-ready overvest', 'weave':'twill','seed':81743,
   'outer_color':(.146,.122,.082),'binding_color':(.084,.075,.057),
   'design':'vest'
 },
 'elder-male-01': {
   'baseline_runtime_sha256':'1aa6d7bef667171f0ce2eaa7c7339db818e90b4d92364329eda3228dd5148441',
   'baseline_source_sha256':'bdbc76092d0c2132c92919c60f9a3c0b16f62cb9473285a3a0ba6fc27d6dd0d7',
   'style':'Short woven shoulder mantle', 'weave':'herringbone','seed':82129,
   'outer_color':(.168,.142,.100),'binding_color':(.082,.091,.066),
   'design':'mantle'
 },
 'elder-female-01': {
   'baseline_runtime_sha256':'08d999f88e6c24f11c1bc55274054c89e9bef967ed1c268bdd2e12403b660c09',
   'baseline_source_sha256':'bdbc76092d0c2132c92919c60f9a3c0b16f62cb9473285a3a0ba6fc27d6dd0d7',
   'style':'Asymmetric layered woven wrap', 'weave':'basket','seed':82237,
   'outer_color':(.100,.132,.083),'binding_color':(.145,.121,.079),
   'design':'wrap'
 },
}
