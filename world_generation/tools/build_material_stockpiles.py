#!/usr/bin/env python3
"""Append-only audit for authored stockpile/storage portions of existing art.

Reuses the measured-storage generator. No new resource IDs, no drying, no
spoilage or preservation effect, no extraction benefit.
"""
import sys
from pathlib import Path
import build_specialized_storage_catalog as common

PROJECT=Path(__file__).resolve().parents[1]
common.SOURCES={
    "storage_preservation_003":[28],
    "early_agriculture_005":[43],
    "preservation_depots_104":list(range(1034,1040)),
    "drying_and_stockpile_shelter_174":list(range(1731,1741)),
}
SEEDS=["bread_wheat","einkorn_wheat","emmer_wheat","durum_wheat","spelt_wheat_grain","rye","oats","barley","rice","maize","millet","sorghum","teff","amaranth_grain","pearl_millet_grain","finger_millet_grain","quinoa_seed","buckwheat_seed","chickpea_seed","lentil_seed","soybean_seed","pea","fava_bean","kidney_bean","black_bean","mung_bean","cowpea","pigeon_pea","peanut","urad_bean_seed","adzuki_bean_seed","cotton_seed","flax_seed","sunflower_seed","mustard_seed","rapeseed_seed","sesame_seed","safflower_seed","carrot_seed","turnip_seed","beetroot_seed","radish_seed","onion_seed","cabbage_seed","lettuce_seed","cucumber_seed","pumpkin_seed","tomato_seed","eggplant_seed","spinach_seed"]
REEDS=["common_reed","common_reed_culm","common_reed_fiber","common_reed_thatch","river_reed_stems"]
RESIN=["pine_resin","spruce_resin","scots_pine_resin","eastern_white_pine_resin","lodgepole_pine_resin","norway_spruce_resin","blue_spruce_resin","european_larch_resin","frankincense_tree_resin","myrrh_tree_resin","scots_pine_resin_lumps"]
HONEY=["honey","western_honey_bee_honey","eastern_honey_bee_honey","giant_honey_bee_honey","stingless_bee_melipona_honey"]
STONE=["river_pebble","river_gravel","river_quartz_pebble","river_chert_pebble","river_basalt_pebble","river_sandstone_cobble","river_rounded_limestone","flint","river_flint_nodule","chert","obsidian","limestone","sandstone","basalt","pumice","pumice_gravel"]
CLAY=["alluvial_clay","cave_clay","river_clay_silt","kaolin_clay","kaolinitic_clay","ball_clay","bentonite_clay","bentonitic_clay","fireclay"]
# Format shared with original measured storage parser; exact categories.
# Stone Age storage archetype used for open timber canopy; minimum era raised
# to Neolithic (storage practice, not an invented material extraction benefit).
common.ROWS={
    43:(24,"Neolithic","drained",SEEDS,"seed_bin"),
    1034:(24,"Neolithic","drained",REEDS,"wood"),
    1035:(24,"Neolithic","drained",["wild_rice_grain","wild_rice_aquatic_grain"],"crop"),
    1036:(23,"Neolithic","drained",RESIN,"jar"),
    1037:(23,"Neolithic","drained",HONEY,"jar"),
    1038:(27,"Classical","drained",STONE,"mineral"),
    1039:(23,"Neolithic","drained",CLAY,"jar"),
    1731:(21,"Neolithic","drained",["flint","river_flint_nodule","cave_flint_nodule"],"stockpile"),
    1732:(21,"Neolithic","drained",["chert","river_chert_pebble","cave_chert_fragments"],"stockpile"),
    1733:(21,"Neolithic","drained",["obsidian"],"stockpile"),
    1734:(21,"Neolithic","drained",["river_gravel"],"stockpile"),
    1736:(21,"Neolithic","drained",["alluvial_clay","cave_clay","river_clay_silt"],"stockpile"),
    1737:(21,"Neolithic","drained",["kaolin_clay","kaolinitic_clay"],"stockpile"),
    1738:(21,"Neolithic","drained",["river_sand","quartz_river_sand","river_coarse_sand","river_fine_sand","dune_sand","basaltic_sand","coral_sand","cave_silica_sand"],"stockpile"),
    1739:(21,"Neolithic","drained",["limestone","cave_limestone_rubble","river_rounded_limestone"],"stockpile"),
    1740:(21,"Neolithic","drained",["pumice","pumice_gravel"],"stockpile"),
}
common.BLOCKS={
    28:"No exact salted food resource identity. Smoked or dried food is not salted stock; do not pretend salt curing.",
    1735:"No exact beach pebble resource. River pebbles are not substituted for coastal stock.",
}
if __name__=="__main__":
    if "--output" not in sys.argv:
        sys.argv.extend(["--output",str(PROJECT/"game/data/city_material_stockpiles.json")])
    common.main()
