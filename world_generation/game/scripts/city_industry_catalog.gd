extends RefCounted
## Append-only production extension. These existing art identities use small,
## deterministic V2 exteriors so cold authored GLBs do not enter Android RAM.
## Canonical recipe identities, escrow, work durations and station locks remain
## in the existing production engine. A specialized place is NOT a license to
## run every recipe of its legacy station: the allowlist defines exact scope.
const Winnowing=preload("res://game/scripts/city_winnowing_yard.gd")
const Tailor=preload("res://game/scripts/city_tailor_workshop.gd")
const PaidMetallurgy=preload("res://game/scripts/city_paid_metallurgy.gd")
const ManualWorkshops=preload("res://game/scripts/city_manual_workshop_variants.gd")
const Geometry=preload("res://game/scripts/city_safety_buildings.gd")
const BASE="res://game/data/building_definitions.json"
# id: [authored name, canonical workstation, earliest era, measured
# R0 width/depth/height (m), source QA manifest, visual form, recipe IDs].
# Dimensions rounded to three decimals from measured game_ready.R0 min/max.
const ROWS:={
	"BLD-000099":["Spinning Hut","BLD-000414","Neolithic",Vector3(3.920,3.969,2.855),"hide_textiles_010","fibre",["wool_yarn"]],
	"BLD-000115":["Oilseed Pressing Hut","BLD-000076","Bronze Age",Vector3(5.340,5.333,3.434),"plant_processing_012","press",["press_soybean_seed","press_groundnut_seed","press_sesame_seed","press_safflower_seed","press_rapeseed_seed","press_sunflower_seed","press_mustard_seed","press_flax_seed"]],
	"BLD-000146":["Firewood Cutting Yard","BLD-000133","Stone Age",Vector3(7.802,4.984,1.088),"fuel_biomass_015","wood",["split_oak_log","split_oak_branch","split_birch_log","split_beech_log","split_maple_log","split_ash_log","split_elm_log","split_willow_branch","split_pine_log","split_spruce_log","split_cedar_log","split_poplar_log","split_hazel_rod","split_bamboo_culm","split_willow_twig","split_fir_log","split_larch_log","split_breadfruit_tree_log","split_oak_log_recover_bark","split_birch_log_recover_bark"]],
	"BLD-000312":["Barley Grinding Mill","BLD-000075","Neolithic",Vector3(12.774,10.193,6.004),"crop_grinding_mills_032","mill",["mill_barley"]],
	"BLD-000320":["Cassava Grinding Mill","BLD-000120","Neolithic",Vector3(13.586,10.478,4.122),"crop_grinding_mills_032","mill",["starch_cassava_root"]],
	"BLD-000321":["Wheat Fermentation House","BLD-000077","Neolithic",Vector3(11.287,8.591,4.171),"fermentation_houses_033","ferment",["sourdough_starter_stock","malt_bread_wheat"]],
	"BLD-000322":["Barley Fermentation House","BLD-000077","Neolithic",Vector3(13.280,10.090,4.867),"fermentation_houses_033","ferment",["malt_barley"]],
	"BLD-000323":["Rye Fermentation House","BLD-000077","Neolithic",Vector3(10.888,9.797,4.626),"fermentation_houses_033","ferment",["malt_rye"]],
	"BLD-000325":["Rice Fermentation House","BLD-000077","Neolithic",Vector3(12.588,10.984,4.483),"fermentation_houses_033","ferment",["rice_koji_stock","vinegar_stock_rice"]],
	"BLD-000332":["Barley Baking House","BLD-000078","Neolithic",Vector3(12.168,9.791,4.138),"crop_baking_houses_034","bakery",["flatbread_barley_flour"]],
	"BLD-000333":["Rye Baking House","BLD-000078","Bronze Age",Vector3(10.698,9.263,5.570),"crop_baking_houses_034","bakery",["flatbread_rye_flour"]],
	"BLD-000337":["Millet Baking House","BLD-000078","Bronze Age",Vector3(9.789,8.490,3.117),"crop_baking_houses_034","bakery",["flatbread_pearl_millet_flour","flatbread_finger_millet_flour"]],
	"BLD-000339":["Buckwheat Baking House","BLD-000078","Bronze Age",Vector3(10.973,8.889,3.921),"crop_baking_houses_034","bakery",["flatbread_buckwheat_flour"]],
	"BLD-000365":["Deer Preservation House","BLD-000085","Neolithic",Vector3(9.882,9.680,5.352),"animal_preservation_houses_037","preserve",["preserve_deer_meat"]],
	"BLD-000366":["Poultry Preservation House","BLD-000085","Neolithic",Vector3(13.590,10.895,4.620),"animal_preservation_houses_037","preserve",["preserve_chicken_meat"]],
	"BLD-000367":["Fish Preservation House","BLD-000064","Neolithic",Vector3(14.380,11.682,4.848),"animal_preservation_houses_037","preserve",["dry_common_carp_meat","dry_rainbow_trout_meat","dry_atlantic_cod_meat","dry_atlantic_salmon_meat","dry_nile_tilapia_meat"]],
	"BLD-000369":["Rabbit Preservation House","BLD-000025","Stone Age",Vector3(9.584,9.091,3.901),"animal_preservation_houses_037","preserve",["camp_preserve_rabbit_meat"]],
	"BLD-000391":["Cattle Byproduct Workshop","BLD-000095","Bronze Age",Vector3(13.084,10.691,4.412),"animal_byproduct_workshops_040","hide",["cord_cattle_hide"]],
	"BLD-000392":["Sheep Byproduct Workshop","BLD-000095","Bronze Age",Vector3(11.892,10.681,4.590),"animal_byproduct_workshops_040","hide",["cord_sheepskin"]],
	"BLD-000393":["Goat Byproduct Workshop","BLD-000095","Bronze Age",Vector3(10.888,9.671,3.356),"animal_byproduct_workshops_040","hide",["cord_goat_hide"]],
	"BLD-000395":["Deer Byproduct Workshop","BLD-000095","Bronze Age",Vector3(10.288,9.989,3.675),"animal_byproduct_workshops_040","hide",["cord_deer_hide"]],
	"BLD-000401":["Flax Fiber Preparation House","BLD-000112","Neolithic",Vector3(12.073,9.992,3.849),"fiber_preparation_houses_041","fibre",["flax_fiber"]],
	"BLD-000406":["Jute Fiber Preparation House","BLD-000112","Neolithic",Vector3(13.282,10.795,5.009),"fiber_preparation_houses_041","fibre",["fiber_jute_stalk"]],
	"BLD-000407":["Ramie Fiber Preparation House","BLD-000112","Neolithic",Vector3(12.081,11.298,4.540),"fiber_preparation_houses_041","fibre",["fiber_ramie_stalk"]],
	"BLD-001663":["Wetland Reeds Plant Sorting Shelter","BLD-000118","Stone Age",Vector3(7.425,6.295,4.539),"plant_sorting_shelter_167","fibre",["basket_hut_sort_whole_reed"]],
	"BLD-001714":["River Gravel Material Grading Yard","BLD-000031","Stone Age",Vector3(7.160,5.570,3.970),"material_grading_yard_172","stone",["starter_hand_grade_river_gravel"]],
	"BLD-001720":["Volcanic Pumice Material Grading Yard","BLD-000031","Stone Age",Vector3(7.722,4.660,4.397),"material_grading_yard_172","stone",["hand_sort_pumice_rough_block","hand_sort_pumice_gravel"]],
	"BLD-000042":["Seed Sorting Hut","BLD-000075","Neolithic",Vector3(5.029,4.547,3.277),"early_agriculture_005","fibre",["city_seed_sort_elderberry","city_seed_sort_pigeon_pea_pod","city_seed_sort_adzuki_bean_pod","city_seed_sort_fava_bean_pod","city_seed_sort_cardamom_pod","city_seed_sort_paprika_pepper_fruit","city_seed_sort_cayenne_pepper_fruit","city_seed_sort_vanilla_orchid_pod","city_seed_sort_moringa_pod"],"BLD-000042"],
	"BLD-000063":["Fish Smoking Hut","BLD-000025","Neolithic",Vector3(5.000,4.694,3.642),"early_fishing_007","preserve",["city_63_smoke_common_carp_meat","city_63_smoke_rainbow_trout_meat","city_63_smoke_atlantic_cod_meat","city_63_smoke_atlantic_salmon_meat","city_63_smoke_nile_tilapia_meat"],"BLD-000063"],
	"BLD-000110":["Fish Smoking House","BLD-000085","Neolithic",Vector3(7.504,5.235,5.067),"dairy_food_011","preserve",["city_110_smoke_european_perch_meat","city_110_smoke_european_sardine_meat","city_110_smoke_european_eel_meat","city_110_smoke_channel_catfish_meat","city_110_smoke_silver_carp_meat"],"BLD-000110"],
	"BLD-000087":["Fat-Rendering Hut","BLD-000085","Neolithic",Vector3(5.500,4.312,2.811),"animal_processing_009","press",["city_boar_rendered_stock"],"BLD-000087"],
	"BLD-000107":["Honey Extraction Hut","BLD-000076","Neolithic",Vector3(4.533,4.559,3.254),"dairy_food_011","press",["city_107_sort_western_honey_bee_honey","city_107_sort_eastern_honey_bee_honey","city_107_sort_giant_honey_bee_honey","city_107_sort_stingless_bee_melipona_honey"],"BLD-000107"],
	"BLD-000108":["Beeswax Workshop","BLD-000076","Neolithic",Vector3(5.234,4.424,2.722),"dairy_food_011","press",["city_108_sort_western_honey_bee_wax","city_108_sort_eastern_honey_bee_wax","city_108_sort_giant_honey_bee_wax"],"BLD-000108"],
	"BLD-000134":["Hand-Sawing Workshop","BLD-000133","Industrial",Vector3(8.211,6.135,4.501),"timber_sawmills_014","woodhouse",["city_134_manual_oak_log","city_134_manual_pine_log","city_134_manual_english_oak_log","city_134_manual_scots_pine_log"],"BLD-000134"],
	"BLD-000135":["Pit-Sawing Station","BLD-000133","Industrial",Vector3(6.300,4.258,2.804),"timber_sawmills_014","wood",["city_135_manual_oak_log","city_135_manual_pine_log","city_135_manual_english_oak_log","city_135_manual_scots_pine_log"],"BLD-000135"],
	"BLD-000191":["Ore Sorting Shelter","BLD-000197","Industrial",Vector3(6.370,4.704,2.599),"mineral_workshops_020","stone",["city_sort_hematite","city_sort_magnetite","city_sort_goethite","city_sort_siderite","city_sort_chalcopyrite","city_sort_bornite","city_sort_chalcocite","city_sort_malachite","city_sort_azurite","city_sort_cassiterite","city_sort_sphalerite","city_sort_smithsonite","city_sort_gypsum","city_sort_kaolinite","city_sort_talc","city_sort_magnesite","city_sort_dolomite","city_sort_calcite","city_sort_barite","city_sort_celestine","city_sort_graphite"],"BLD-000191"],
	"BLD-001088":["Copper Ore Ore Preparation Works","BLD-000197","Industrial",Vector3(23.000,18.000,5.478),"ore_preparation_works_109","stone",["city_sort_chalcopyrite","city_sort_bornite","city_sort_chalcocite","city_sort_malachite","city_sort_azurite"],"BLD-000191"],
	"BLD-001089":["Iron Ore Ore Preparation Works","BLD-000197","Industrial",Vector3(24.000,19.000,6.457),"ore_preparation_works_109","stone",["city_sort_hematite","city_sort_magnetite","city_sort_goethite","city_sort_siderite"],"BLD-000191"],
	"BLD-000301":["Wheat Cleaning Mill","BLD-000075","Neolithic",Vector3(10.994,8.293,4.996),"grain_cleaning_mills_031","mill",["city_clean_einkorn_wheat","city_clean_emmer_wheat","city_clean_durum_wheat","city_clean_bread_wheat"],"BLD-000301"],
	"BLD-000303":["Rye Cleaning Mill","BLD-000075","Neolithic",Vector3(10.990,9.492,6.307),"grain_cleaning_mills_031","mill",["city_clean_rye"],"BLD-000303"],
	"BLD-000304":["Oat Cleaning Mill","BLD-000075","Neolithic",Vector3(13.888,10.195,5.001),"grain_cleaning_mills_031","mill",["city_clean_oats"],"BLD-000304"],
	"BLD-000308":["Sorghum Cleaning Mill","BLD-000075","Neolithic",Vector3(16.287,10.973,6.345),"grain_cleaning_mills_031","mill",["city_clean_sorghum"],"BLD-000308"],
	"BLD-000305":["Rice Cleaning Mill","BLD-000075","Neolithic",Vector3(12.489,10.867,4.580),"grain_cleaning_mills_031","mill",["prepare_basmati_rice_grain","prepare_jasmine_rice_grain"]],
	"BLD-000316":["Maize Grinding Mill","BLD-000120","Industrial",Vector3(15.696,11.982,5.740),"crop_grinding_mills_032","mill",["starch_maize"]],
	"BLD-000330":["Cassava Fermentation House","BLD-000077","Neolithic",Vector3(13.281,11.289,4.445),"fermentation_houses_033","ferment",["city_fermented_cassava_stock"],"BLD-000330"],
	"BLD-000334":["Oat Baking House","BLD-000078","Industrial",Vector3(13.282,9.572,4.757),"crop_baking_houses_034","bakery",["city_334_bake_oat_groats"],"BLD-000334"],
	"BLD-000335":["Rice Baking House","BLD-000078","Bronze Age",Vector3(12.980,10.789,4.794),"crop_baking_houses_034","bakery",["city_335_bake_wild_rice_flour","city_335_bake_black_rice_flour","city_335_bake_red_rice_flour"],"BLD-000335"],
	"BLD-000336":["Maize Baking House","BLD-000078","Neolithic",Vector3(11.295,10.072,3.757),"crop_baking_houses_034","bakery",["city_336_bake_maize"],"BLD-000336"],
	"BLD-000338":["Sorghum Baking House","BLD-000078","Bronze Age",Vector3(14.896,10.993,6.020),"crop_baking_houses_034","bakery",["city_338_bake_sorghum_flour"],"BLD-000338"],
	"BLD-000340":["Cassava Baking House","BLD-000078","Neolithic",Vector3(12.888,10.776,3.648),"crop_baking_houses_034","bakery",["city_340_bake_fermented_cassava_flour"],"BLD-000340"],
	"BLD-000362":["Sheep Preservation House","BLD-000085","Neolithic",Vector3(11.075,9.782,5.947),"animal_preservation_houses_037","preserve",["preserve_mutton"]],
	"BLD-000363":["Goat Preservation House","BLD-000085","Neolithic",Vector3(11.378,10.197,4.234),"animal_preservation_houses_037","preserve",["preserve_goat_meat"]],
	"BLD-000364":["Pig Preservation House","BLD-000085","Neolithic",Vector3(13.585,10.389,5.567),"animal_preservation_houses_037","preserve",["city_preserve_domestic_pig_stock"],"BLD-000364"],
	"BLD-000394":["Pig Byproduct Workshop","BLD-000095","Bronze Age",Vector3(13.783,11.888,5.094),"animal_byproduct_workshops_040","hide",["city_cord_domestic_pig_hide","city_cord_wild_boar_hide"],"BLD-000394"],
	"BLD-000399":["Rabbit Byproduct Workshop","BLD-000095","Bronze Age",Vector3(9.365,8.388,3.151),"animal_byproduct_workshops_040","hide",["city_cord_domestic_rabbit_hide","city_cord_angora_rabbit_hide"],"BLD-000399"],
	"BLD-000400":["Camel Byproduct Workshop","BLD-000095","Bronze Age",Vector3(14.186,11.681,4.077),"animal_byproduct_workshops_040","hide",["city_cord_bactrian_camel_hide","city_cord_dromedary_camel_hide"],"BLD-000400"],
	"BLD-000403":["Cotton Fiber Preparation House","BLD-000114","Industrial",Vector3(13.685,10.593,5.041),"fiber_preparation_houses_041","fibre",["cotton_lint"]],
	"BLD-000461":["Oak Drying House","BLD-000132","Neolithic",Vector3(15.089,12.378,5.233),"wood_drying_houses_047","woodhouse",["city_season_oak_log","city_season_english_oak_log","city_season_sessile_oak_log","city_season_white_oak_log","city_season_northern_red_oak_log"],"BLD-000461"],
	"BLD-000462":["Pine Drying House","BLD-000132","Neolithic",Vector3(20.292,12.572,5.088),"wood_drying_houses_047","woodhouse",["city_season_pine_log","city_season_scots_pine_log","city_season_eastern_white_pine_log","city_season_stone_pine_log","city_season_lodgepole_pine_log"],"BLD-000462"],
	"BLD-000463":["Birch Drying House","BLD-000132","Neolithic",Vector3(14.760,13.377,4.909),"wood_drying_houses_047","woodhouse",["city_season_birch_log","city_season_silver_birch_log","city_season_paper_birch_log"],"BLD-000463"],
	"BLD-000464":["Bamboo Drying House","BLD-000132","Neolithic",Vector3(16.997,13.681,4.569),"wood_drying_houses_047","woodhouse",["city_season_bamboo_culm","city_season_bamboo_moso_culm","city_season_giant_bamboo_culm"],"BLD-000464"],
	"BLD-000465":["Cedar Drying House","BLD-000132","Neolithic",Vector3(16.084,13.861,4.425),"wood_drying_houses_047","woodhouse",["city_season_cedar_log","city_season_western_red_cedar_log","city_season_atlas_cedar_log"],"BLD-000465"],
	"BLD-000466":["Teak Drying House","BLD-000132","Neolithic",Vector3(17.153,13.595,5.013),"wood_drying_houses_047","woodhouse",["city_season_teak_log"],"BLD-000466"],
	"BLD-000468":["Willow Drying House","BLD-000132","Neolithic",Vector3(14.187,12.784,3.298),"wood_drying_houses_047","woodhouse",["city_season_willow_branch","city_season_white_willow_branch","city_season_weeping_willow_branch"],"BLD-000468"],
	"BLD-000701":["Wood Fuel Preparation Yard","BLD-000133","Neolithic",Vector3(20.000,17.000,4.281),"fuel_preparation_yards_071","wood",["split_oak_log","split_oak_branch","split_birch_log","split_beech_log","split_maple_log","split_ash_log","split_elm_log","split_willow_branch","split_pine_log","split_spruce_log","split_cedar_log","split_poplar_log","split_hazel_rod","split_bamboo_culm","split_willow_twig","split_fir_log","split_larch_log","split_breadfruit_tree_log","split_oak_log_recover_bark","split_birch_log_recover_bark"]],
	"BLD-001024":["Reeds Sorting Station","BLD-000118","Neolithic",Vector3(15.000,12.000,3.632),"sorting_stations_103","fibre",["basket_hut_sort_whole_reed","basket_hut_prepare_reed_fiber","basket_hut_bundle_reed_thatch"]],
	"BLD-001028":["Loose Stone Sorting Station","BLD-000031","Neolithic",Vector3(15.000,12.000,3.313),"sorting_stations_103","stone",["hand_sort_andesite_rough_block","hand_sort_rhyolite_rough_block","hand_sort_pumice_rough_block","hand_sort_scoria_rough_block","hand_sort_tuff_rough_block","hand_sort_pumice_gravel","hand_sort_scoria_gravel"]],
	"BLD-001711":["Flint Nodules Material Grading Yard","BLD-000195","Classical",Vector3(7.440,4.850,4.300),"material_grading_yard_172","stone",["city_grade_flint_rough"],"BLD-001711"],
	"BLD-001712":["Chert Pebbles Material Grading Yard","BLD-000195","Classical",Vector3(7.980,4.755,4.551),"material_grading_yard_172","stone",["city_grade_chert_rough"],"BLD-001712"],
	"BLD-001786":["Wild Mushrooms Wild Product Drying Hut","BLD-000116","Neolithic",Vector3(9.310,5.475,5.751),"wild_product_drying_hut_179","preserve",["city_dry_stock_shiitake","city_dry_stock_oyster_mushroom","city_dry_stock_king_oyster_mushroom","city_dry_stock_enoki","city_dry_stock_maitake","city_dry_stock_lion_mane_mushroom","city_dry_stock_reishi","city_dry_stock_turkey_tail","city_dry_stock_chaga","city_dry_stock_porcini","city_dry_stock_chanterelle","city_dry_stock_black_trumpet","city_dry_stock_morel","city_dry_stock_black_truffle","city_dry_stock_white_truffle","city_dry_stock_matsutake","city_dry_stock_wood_ear","city_dry_stock_blewit","city_dry_stock_saffron_milk_cap","city_dry_stock_hedgehog_mushroom","city_dry_stock_chicken_of_the_woods","city_dry_stock_cauliflower_mushroom","city_dry_stock_shaggy_mane","city_dry_stock_paddy_straw_mushroom","city_dry_stock_nameko","city_dry_stock_pioppino","city_dry_stock_tremella"],"BLD-001786"]
}
const IDS:=["BLD-000099","BLD-000115","BLD-000146","BLD-000312","BLD-000320","BLD-000321","BLD-000322","BLD-000323","BLD-000325","BLD-000332","BLD-000333","BLD-000337","BLD-000339","BLD-000365","BLD-000366","BLD-000367","BLD-000369","BLD-000391","BLD-000392","BLD-000393","BLD-000395","BLD-000401","BLD-000406","BLD-000407","BLD-001663","BLD-001714","BLD-001720","BLD-000042","BLD-000063","BLD-000110","BLD-000087","BLD-000107","BLD-000108","BLD-000134","BLD-000135","BLD-000191","BLD-001088","BLD-001089","BLD-000301","BLD-000303","BLD-000304","BLD-000308","BLD-000305","BLD-000316","BLD-000330","BLD-000334","BLD-000335","BLD-000336","BLD-000338","BLD-000340","BLD-000362","BLD-000363","BLD-000364","BLD-000394","BLD-000399","BLD-000400","BLD-000403","BLD-000461","BLD-000462","BLD-000463","BLD-000464","BLD-000465","BLD-000466","BLD-000468","BLD-000701","BLD-001024","BLD-001028","BLD-001711","BLD-001712","BLD-001786"]
const ORIGINAL_COUNT:=27
const MAX_MESH_CACHE:=48
const MAX_PICTURE_CACHE:=48
const PROFESSION:={"mill":"Miller","ferment":"Fermentation worker","bakery":"Baker","fibre":"Textile worker","wood":"Woodworker","woodhouse":"Woodworker","press":"Oil press operator","preserve":"Food preservation worker","hide":"Leatherworker","stone":"Stone processor"}
static var _base:Dictionary={}
static var _definitions:Dictionary={}
static var _meshes:Dictionary={}
static var _pictures:Dictionary={}

const RecipeVariants=preload("res://game/scripts/city_recipe_variants.gd")
const Masonry=preload("res://game/scripts/city_masonry_workshop_catalog.gd")
const Glass=preload("res://game/scripts/city_glass_workshop.gd")
const WoodTool=preload("res://game/scripts/city_wood_tool_workshop.gd")
const WoodTub=preload("res://game/scripts/city_wood_tub_workshop.gd")
const Cobbler=preload("res://game/scripts/city_cobbler_workshop.gd")
static func has(id:String)->bool:return ROWS.has(id)
static func is_specialized(id:String)->bool:return PaidMetallurgy.has(id) or ManualWorkshops.has(id) or Tailor.has(id) or Cobbler.has(id) or WoodTub.has(id) or WoodTool.has(id) or Glass.has(id) or has(id) or RecipeVariants.has(id) or Masonry.has(id)
static func station(id:String)->String:return ManualWorkshops.station(id) if ManualWorkshops.has(id) else Tailor.STATION if Tailor.has(id) else Cobbler.STATION if Cobbler.has(id) else WoodTub.STATION if WoodTub.has(id) else WoodTool.STATION if WoodTool.has(id) else Glass.STATION if Glass.has(id) else Winnowing.STATION if id==Winnowing.ID else Masonry.station(id) if Masonry.has(id) else RecipeVariants.station(id) if RecipeVariants.has(id) else (str(ROWS[id][7] if ROWS[id].size()>7 else ROWS[id][1]) if has(id) else id)
static func recipe_ids(id:String)->Array:
	if PaidMetallurgy.has(id):return PaidMetallurgy.recipe_ids(id)
	if ManualWorkshops.has(id):return ManualWorkshops.recipe_ids(id)
	if Tailor.has(id):return Tailor.RECIPES.duplicate()
	if Cobbler.has(id):return [Cobbler.RECIPE] if Cobbler.enabled() else []
	if WoodTub.has(id):return [WoodTub.RECIPE] if WoodTub.enabled() else []
	if WoodTool.has(id):return [WoodTool.RECIPE] if WoodTool.enabled() else []
	if Glass.has(id):return [Glass.RECIPE] if Glass.enabled() else []
	if id==Winnowing.ID:return Winnowing.RECIPES.duplicate()
	var ids:Array=Masonry.recipe_ids(id) if Masonry.has(id) else RecipeVariants.recipe_ids(id) if RecipeVariants.has(id) else (ROWS[id][6].duplicate() if has(id) else [])
	# Additive runtime specialization does not rewrite historical construction
	# definitions or their persisted catalog fingerprint.
	if id=="BLD-000042":ids.append_array(["shell_almond_nut","shell_pistachio_nut","sort_owned_teff_grain","sort_owned_amaranth_grain_seed","recover_owned_coconut_husk"])
	if id=="BLD-000134":ids.append_array(["domestic_cut_oak_panel_stock","domestic_cut_pine_panel_stock"])
	return ids
static func supports_recipe(id:String,recipe_id:String)->bool:return recipe_id in PaidMetallurgy.recipe_ids(id) if PaidMetallurgy.has(id) else recipe_id in ManualWorkshops.recipe_ids(id) if ManualWorkshops.has(id) else recipe_id in Tailor.RECIPES if Tailor.has(id) else Cobbler.enabled() and recipe_id==Cobbler.RECIPE if Cobbler.has(id) else WoodTub.enabled() and recipe_id==WoodTub.RECIPE if WoodTub.has(id) else WoodTool.enabled() and recipe_id==WoodTool.RECIPE if WoodTool.has(id) else Glass.enabled() and recipe_id==Glass.RECIPE if Glass.has(id) else recipe_id in Winnowing.RECIPES if id==Winnowing.ID else Masonry.supports_recipe(id,recipe_id) if Masonry.has(id) else RecipeVariants.supports_recipe(id,recipe_id) if RecipeVariants.has(id) else (not has(id) or recipe_id in recipe_ids(id))
static func profession(id:String)->String:return PaidMetallurgy.profession(id) if PaidMetallurgy.has(id) else ManualWorkshops.profession(id) if ManualWorkshops.has(id) else "Tailor craftsman" if Tailor.has(id) else "Cobbler craftsman" if Cobbler.has(id) and Cobbler.enabled() else "Wooden container craftsman" if WoodTub.has(id) and WoodTub.enabled() else "Wooden tool craftsman" if WoodTool.has(id) and WoodTool.enabled() else "Glass workshop craftsman" if Glass.has(id) and Glass.enabled() else Masonry.profession(id) if Masonry.has(id) else RecipeVariants.profession(id) if RecipeVariants.has(id) else (str(PROFESSION[ROWS[id][5]]) if has(id) else "")
static func _exact_concentrate_recipe(recipe:Dictionary)->bool:
	var expected:Dictionary=ManualWorkshops.OreConcentrate.SPECS.get(str(recipe.get("id","")),{})
	if expected.is_empty():return false
	for key in expected:
		if recipe.get(key)!=expected[key]:return false
	return true
static func recipes(id:String,catalog,era:String="")->Array[Dictionary]:
	var result:Array[Dictionary]=[]
	for recipe in catalog.list_recipes(era,station(id)):
		if supports_recipe(id,str(recipe.id)) and (not ManualWorkshops.OreConcentrate.SPECS.has(str(recipe.id)) or _exact_concentrate_recipe(recipe)) and (not Cobbler.has(id) or Cobbler.accepts(recipe)) and (not WoodTub.has(id) or WoodTub.accepts(recipe)) and (not WoodTool.has(id) or WoodTool.accepts(recipe)) and (not Glass.has(id) or Glass.accepts(recipe)) and (id!=Winnowing.ID or Winnowing.accepts_recipe(recipe)) and (not Tailor.has(id) or Tailor.accepts(recipe)) and (not ManualWorkshops.has(id) or ManualWorkshops.accepts(id,recipe)) and (not PaidMetallurgy.has(id) or PaidMetallurgy.spec_matches(recipe)):result.append(recipe)
	return result

static func _load_base()->void:
	if not _base.is_empty():return
	var raw=JSON.parse_string(FileAccess.get_file_as_string(BASE))
	if not raw is Dictionary or not raw.get("records") is Array:return
	for d in raw.records:_base[d.id]=d

static func definition(id:String)->Dictionary:
	if not has(id):return {}
	if _definitions.has(id):return _definitions[id].duplicate(true)
	_load_base()
	var r:Array=ROWS[id];var original:Dictionary=_base.get(r[1],{})
	if original.is_empty():return {}
	var d:=original.duplicate(true)
	var dims:Vector3=r[3]
	d.id=id;d.name=r[0];d.era=r[2];d.role="processing"
	d.width_m=snappedf(dims.x,.001);d.depth_m=snappedf(dims.y,.001)
	# Round site outwards, not inwards, to preserve measured footprint and
	# integer tile snapping despite float32 Vector3 representation.
	d.site_width_m=ceilf(dims.x*100)/100.0;d.site_depth_m=ceilf(dims.y*100)/100.0
	d.site_width_m=maxf(d.site_width_m,d.width_m);d.site_depth_m=maxf(d.site_depth_m,d.depth_m)
	var multiplier:=clampf((d.width_m*d.depth_m)/(float(original.site_width_m)*float(original.site_depth_m)),1.0,3.0)
	for stage in d.stages:
		stage.labor_hours=ceili(float(stage.labor_hours)*multiplier)
		for material in stage.materials:stage.materials[material]=ceili(float(stage.materials[material])*multiplier)
	for material in d.maintenance:d.maintenance[material]=ceili(float(d.maintenance[material])*multiplier)
	# Preserve exact recipe station kind, source terrain prerequisites,
	# construction technologies and operational services from original.
	d["recipe_station"]=station(id)
	d["recipe_ids"]=r[6].duplicate()
	d["procedural_industry"]=true
	d["industry_profession"]=profession(id)
	d["source"]="assets/qa/"+str(r[4])+"_manifest.json"
	d.asset_path="";d.pack_file="";d.mesh_roles={};d["state_mesh_proxy"]=true
	d.notes="Specialized "+str(profession(id)).to_lower()+" workplace. Uses owned inputs, exact original recipe time/labor and existing finite production ledger. Only the listed recipes are permitted. Compact exterior based on original authored site; archived Blender/GLB art is not loaded."
	_definitions[id]=d
	return d.duplicate(true)

static func expand(base:Dictionary)->Dictionary:
	if not base.get("records") is Array or base.records.is_empty():return {}
	var result:=base.duplicate(true);var present:Dictionary={}
	for row in result.records:present[str(row.id)]=true
	var prefixes:Array=result.get("compatible_prefix_counts",[])
	prefixes.append(result.records.size());result.compatible_prefix_counts=prefixes
	for index in IDS.size():
		if index==ORIGINAL_COUNT:prefixes.append(result.records.size())
		var id:String=IDS[index]
		if present.has(id) or not present.has(str(ROWS[id][1])) or (station(id)!=id and not present.has(station(id))):return {}
		var row:=definition(id)
		if row.is_empty():return {}
		result.records.append(row);present[id]=true
	return result

static func profile(id:String)->Dictionary:
	var d:=definition(id)
	if d.is_empty():return {}
	var r:Array=ROWS[id]
	return {"name":d.name,"category":"Industry","description":"%s · %.2f × %.2f m measured original model footprint."%[d.name,d.width_m,d.depth_m],"use":d.notes,"find":"Build only on an eligible "+str(d.site_rule).replace("_"," ")+" site; collect or deliver the required owned materials.","acquire":"Meet era and shared research prerequisites; provide actual construction materials and workers. Supported recipe IDs: "+", ".join(recipe_ids(id))+".","status":"Playable production building with compact strategy exterior; original archive artwork preserved.","era":d.era,"source":d.source}

static func _palette(form:String)->Array:
	match form:
		"wood","woodhouse":return [Color("#9d794b"),Color("#614a36"),Color("#c8a66d")]
		"stone":return [Color("#b5a68e"),Color("#626c70"),Color("#8c8982")]
		"fibre":return [Color("#a89166"),Color("#6b7d64"),Color("#dbbc8c")]
		"hide":return [Color("#ad8762"),Color("#785b42"),Color("#9b573a")]
		"bakery":return [Color("#b57b5b"),Color("#8d4b32"),Color("#e2b488")]
		"ferment":return [Color("#a49373"),Color("#66554b"),Color("#916841")]
		"press":return [Color("#b5a585"),Color("#758052"),Color("#cb9c54")]
		"preserve":return [Color("#9b9d85"),Color("#556d66"),Color("#bd8a65")]
		_:return [Color("#bbaa89"),Color("#4d6565"),Color("#a47e51")]

static func _roof(st:SurfaceTool,x:float,z:float,wall:float,ridge:float,color:Color)->void:
	var a:=Vector3(-x,wall,-z);var b:=Vector3(x,wall,-z);var c:=Vector3(x,wall,z);var d:=Vector3(-x,wall,z)
	var e:=Vector3(0,ridge,-z);var f:=Vector3(0,ridge,z)
	st.set_color(color)
	for v in [a,e,b,d,c,f,a,d,f,a,f,e,b,e,f,b,f,c]:st.add_vertex(v)

static func mesh(id:String)->ArrayMesh:
	if not has(id):return null
	if _meshes.has(id):return _meshes[id]
	var r:Array=ROWS[id];var dims:Vector3=r[3];var form:String=r[5]
	var x:=dims.x*.5;var z:=dims.y*.5;var h:=dims.z;var p:=_palette(form);var wall:Color=p[0];var roof:Color=p[1];var accent:Color=p[2]
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	Geometry._box(st,Vector3(-x,0,-z),Vector3(x,.12,z),Color("#9a9280"))
	if form=="wood":
		for i in 3:
			var y:=.18+i*.22
			for j in 3:
				var at:float=-x+float(j+1)*x*.5
				Geometry._box(st,Vector3(at-.15,y,-z*.65),Vector3(at+.15,y+.18,z*.55),accent)
		Geometry._box(st,Vector3(-x*.78,.12,-z*.15),Vector3(-x*.3,h,z*.28),wall.darkened(.25))
	else:
		var wall_h:=h*.68;var back:=z*.40
		Geometry._box(st,Vector3(-x*.89,.12,-z*.9),Vector3(x*.89,wall_h,back),wall)
		_roof(st,x*.97,z*.92,wall_h,h,roof)
		Geometry._box(st,Vector3(-x*.17,.12,back),Vector3(x*.17,wall_h*.78,back+.08),Color("#3b3027"))
		for f in [-.6,.6]:
			var at:=x*float(f)
			Geometry._box(st,Vector3(at-x*.1,h*.31,back),Vector3(at+x*.1,h*.51,back+.08),Color("#384e4f"))
		if form=="mill":
			for i in 6:
				var at:=-x*.73+i*x*.26
				Geometry._box(st,Vector3(at,.12,z*.48),Vector3(at+x*.18,h*.23,z*.86),accent)
		elif form in ["ferment","press","bakery"]:
			Geometry._box(st,Vector3(x*.58,.12,z*.46),Vector3(x*.87,h*.28,z*.84),accent)
			Geometry._box(st,Vector3(-x*.76,.12,z*.49),Vector3(-x*.22,h*.2,z*.79),accent)
			if form=="bakery":Geometry._box(st,Vector3(x*.48,wall_h,-z*.64),Vector3(x*.64,h,-z*.38),wall.darkened(.22))
		else:
			for i in 4:
				var at:=-x*.75+i*x*.43
				Geometry._box(st,Vector3(at,.14,z*.48),Vector3(at+x*.26,.14+h*.15,z*.85),accent)
				if form in ["fibre","hide","preserve","woodhouse"]:
					Geometry._box(st,Vector3(at,.12,z*.54),Vector3(at+.10,h*.43,z*.67),wall.darkened(.24))
					Geometry._box(st,Vector3(at,h*.4,z*.53),Vector3(at+x*.26,h*.44,z*.68),accent)
	st.generate_normals()
	var material:=StandardMaterial3D.new();material.vertex_color_use_as_albedo=true;material.roughness=.92
	st.set_material(material)
	var result:=st.commit()
	if _meshes.size()>=MAX_MESH_CACHE:_meshes.erase(_meshes.keys()[0])
	_meshes[id]=result;return result

static func picture(id:String)->Texture2D:
	if not has(id):return null
	if _pictures.has(id):return _pictures[id]
	var r:Array=ROWS[id];var form:String=r[5];var p:=_palette(form)
	var a:String=p[0].to_html(false);var b:String=p[1].to_html(false);var c:String=p[2].to_html(false)
	# A small original isometric diagram, not a thumbnail of archived art.
	var dims:Vector3=r[3]
	var width_scale:=clampf((dims.x/maxf(dims.x,dims.y))*.85+.15,.72,1.0)
	var height_scale:=clampf((dims.z/maxf(dims.x,dims.y))*1.8,.62,1.0)
	var svg:='<svg xmlns="http://www.w3.org/2000/svg" width="128" height="128" viewBox="0 0 128 128"><rect width="128" height="128" rx="12" fill="#ddd8c8"/><g transform="translate(64 119) scale(%.4f %.4f) translate(-64 -119)"><path fill="#a5a28d" d="M8 88L66 57L121 87L61 119Z"/>'%[width_scale,height_scale]
	if form=="wood":svg+='<path fill="#'+c+'" stroke="#'+b+'" stroke-width="5" d="M28 83L62 61M39 94L73 73M52 104L87 82"/><rect x="91" y="68" width="14" height="19" fill="#'+a+'"/>'
	else:
		svg+='<path fill="#'+a+'" d="M24 50L63 70L63 101L24 81Z"/><path fill="#'+c+'" d="M63 70L100 48L100 80L63 101Z"/><path fill="#'+b+'" d="M18 51L43 23L68 37L106 47L64 74Z"/><path fill="#394748" d="M73 74L84 68L84 91L73 97Z"/>'
		for i in 3:
			var px:=28+i*15
			svg+='<rect x="%d" y="%d" width="10" height="8" fill="#%s"/>'%[px,87+i*5,c]
		if form=="bakery":svg+='<path fill="#'+a+'" d="M79 40V22L87 18V36Z"/>'
		elif form=="mill":svg+='<circle cx="34" cy="73" r="12" fill="#'+c+'" stroke="#'+b+'" stroke-width="3"/><path stroke="#'+b+'" stroke-width="2" d="M22 73H46M34 61V85"/>'
		elif form=="ferment":svg+='<ellipse cx="101" cy="91" rx="8" ry="6" fill="#'+b+'"/>'
		else:svg+='<path stroke="#'+b+'" stroke-width="3" d="M21 93L57 109"/>'
	svg+='</g><text x="64" y="14" fill="#374d43" text-anchor="middle" font-size="9" font-family="sans-serif">'+form.capitalize()+'</text></svg>'
	var image:=Image.new()
	if image.load_svg_from_string(svg)!=OK:return null
	var texture:=ImageTexture.create_from_image(image)
	if _pictures.size()>=MAX_PICTURE_CACHE:_pictures.erase(_pictures.keys()[0])
	_pictures[id]=texture;return texture


# Release only cold generated card textures, never placed geometry or data.
static func picture_cache_count()->int:return _pictures.size()
static func trim_pictures(keep:int)->void:
	while _pictures.size()>maxi(0,keep):
		_pictures.erase(_pictures.keys()[0])
