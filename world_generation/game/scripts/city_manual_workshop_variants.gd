extends RefCounted
## Explicit existing historical paid shells with an exact manual production
## scope. No changes to immutable definitions, recipes or physical source art.
## The existing strategy proxy/gallery displays the original reserved site.
## The shared production owner remains responsible for escrow, worker
## assignment, work time, receipts and outputs.
const PlantPrep=preload("res://game/scripts/city_manual_plant_prep_variants.gd")
const OreConcentrate=preload("res://game/scripts/city_ore_concentrate_methods.gd")
const EarlyCraft=preload("res://game/scripts/city_early_hide_food_workshops.gd")
const WoodVariants=preload("res://game/scripts/city_manual_wood_variants.gd")
const AdvancedMasonry=preload("res://game/scripts/city_manual_advanced_masonry_variants.gd")
const MasonryMetal=preload("res://game/scripts/city_manual_masonry_metal_variants.gd")
const FoodProcessing=preload("res://game/scripts/city_manual_food_processing_variants.gd")
const TextileRecovery=preload("res://game/scripts/city_textile_recovery.gd")
const Metallurgy=preload("res://game/scripts/city_paid_metallurgy.gd")
const FeedVariants=preload("res://game/scripts/city_manual_feed_variants.gd")
const TextileVariants=preload("res://game/scripts/city_manual_textile_variants.gd")
const FoodVariants=preload("res://game/scripts/city_manual_food_variants.gd")
const IndustrialVariants=preload("res://game/scripts/city_manual_industrial_variants.gd")
const Exteriors=preload("res://game/scripts/city_exterior_plans.gd")
# name, era, original site metres, proxy style, historical family, canonical
# station, real craft display, exact recipes, truthful operational scope.
const ROWS:={
	"BLD-000151":["Primitive Woodworking Shelter","Neolithic",10,8,"hall","family_1_industry","BLD-000133","Manual woodworking craftsman",["split_oak_log_recover_bark","split_birch_log_recover_bark"],"Manual timber splitting and bark recovery from owned oak or birch logs, using unchanged canonical batch recipes. No finished furniture, mechanized sawmill or automatic wood production."],
	"PBL-000112":["Lumber seasoning yard","Neolithic",13,11,"yard","family_1_industry","BLD-000132","Fuelwood seasoning craftsman",["dry_firewood"],"Manual seasoning of owned green firewood, with the unchanged timed drying recipe. No structural lumber drying, accelerated drying or automatic stock production."],
	"BLD-000141":["Primitive Charcoal Pit","Industrial",13,11,"yard","family_7_industry","BLD-930003","Charcoal craftsman",["primitive_pit_charcoal_stock"],"Manual charcoal firing consumes owned dry firewood in the existing controlled batch. The original historical plan retains its Industrial construction gate; the earlier purpose-built primitive pit is the early-game alternative. No free charcoal, energy generation or extra efficiency."],
	"BLD-000142":["Earthen Charcoal Mound","Industrial",10,8,"hall","family_7_industry","BLD-930003","Charcoal craftsman",["primitive_pit_charcoal_stock"],"Manual earthen charcoal batch consumes owned dry firewood. Historical Industrial construction gate and exact recipe remain required. No bonus output or powered fuel processing."],
	"BLD-000143":["Clay Charcoal Kiln","Industrial",10,8,"hall","family_7_industry","BLD-930003","Charcoal craftsman",["primitive_pit_charcoal_stock"],"Manual clay kiln charcoal batch consumes owned dry firewood. The original recipe contract, labor and outputs apply unchanged; no bonus efficiency or electricity."],
	"BLD-000144":["Brick Charcoal Kiln","Industrial",10,8,"hall","family_7_industry","BLD-930003","Charcoal craftsman",["primitive_pit_charcoal_stock"],"Manual brick kiln charcoal batch consumes owned dry firewood. Existing batch time and quantities apply exactly; no industrial conversion or automatic fuel supply."],
	"BLD-000267":["Lime Kiln Complex","Copper Age",10,8,"hall","family_2_industry","BLD-000040","Lime kiln craftsman",["village_kiln_quicklime"],"Manual quicklime firing of owned limestone and dry fuel. The original site can be built in Copper Age, but its actual Classical recipe and mortar research are independently required. No slurry, concrete or free lime."],
	"BLD-005701":["Ceramic pipe works","Neolithic",10,8,"hall","family_1_industry","BLD-000262","Ceramic pipe craftsman",["ceramic_pipe"],"Manual fired ceramic pipe work consumes owned clay and fuel in an existing timed batch. No pipe network construction, pressure, or automatic supply."],
	"BLD-005861":["Canning factory exterior","Industrial",16,13,"compound","family_7_industry","PBL-000033","Food packing craftsman",["industrial_package_kidney_bean","industrial_package_chickpea_seed"],"Manual packaged-bean batches using the existing abstract packaging contract and exact owned beans and spring water. No separately manufactured metal cans, powered sterilizer, refrigeration or indefinite spoilage protection."],
	"BLD-005916":["Industrial bread factory","Industrial",16,13,"compound","family_7_food","BLD-000078","Industrial bakery craftsman",["leavened_bread","leavened_bread_river_water"],"Manual bread baking using the exact owned flour, sourdough, water and fuel in timed named work. No free stock, powered conveyor or factory-scale yield bonus."],
	"PBL-000015":["Sugar refinery exterior","Neolithic",10,8,"hall","family_1_industry","BLD-000120","Sugar refining craftsman",["sugar_sugarcane_stalk","sugar_sugar_beet_root","molasses","beet_molasses_finish"],"Manual industrial sugar and molasses batches made from the exact owned crop inputs and syrup intermediates; returns listed byproducts. Historical Neolithic site is inert until the selected Industrial method is available. No machinery, automatic crop output or powered throughput."],
	"PBL-000031":["Fermentation and pickle production house","Neolithic",10,8,"hall","family_1_food","BLD-000077","Fermentation craftsman",["sauerkraut_stock","kimchi_stock","fermented_cucumber_stock","vinegar_stock_rice","vinegar_stock_wild_apple","vinegar_stock_cultivated_apple","vinegar_stock_coconut","black_garlic_stock"],"Manual fermentation and preservation of exact owned vegetables and fruit, using existing salt/water and timed batch recipes. No automatic stock, sterile factory or powered processing."],
	"PBL-000175":["Brick drying and kiln yard","Classical",13,11,"yard","family_5_industry","BLD-000040","Brick kiln craftsman",["brick_from_clay"],"Manual brick kiln batch uses owned alluvial clay, dry fuel and the original timed firing recipe. No separate drying inventory, electricity, extra firing efficiency or powered production."]
}
const SPECS:={
	"dry_firewood":{"id":"dry_firewood","inputs":{"green_firewood":10.0},"outputs":{"dry_firewood":7.0},"loss_units":3.0,"era":"Stone Age","tech":"wood.drying","workstation":"BLD-000132","min_hours":24.0,"labor_hours":2.0,"max_workers":2.0},
	"split_oak_log_recover_bark":{"id":"split_oak_log_recover_bark","inputs":{"oak_log":10.0},"outputs":{"green_firewood":6.0,"oak_bark":2.0},"loss_units":2.0,"era":"Stone Age","tech":"wood.basic","workstation":"BLD-000133","min_hours":4.0,"labor_hours":6.0,"max_workers":2.0},
	"split_birch_log_recover_bark":{"id":"split_birch_log_recover_bark","inputs":{"birch_log":10.0},"outputs":{"green_firewood":6.0,"birch_bark":2.0},"loss_units":2.0,"era":"Stone Age","tech":"wood.basic","workstation":"BLD-000133","min_hours":4.0,"labor_hours":6.0,"max_workers":2.0},
	"beet_molasses_finish":{"id":"beet_molasses_finish","workstation":"BLD-000120","era":"Industrial","tech":"food.refined","inputs":{"sugar_beet_molasses":10.0},"outputs":{"molasses":9.0},"loss_units":1.0,"min_hours":3.0,"labor_hours":3.0,"max_workers":2.0},
	"black_garlic_stock":{"id":"black_garlic_stock","workstation":"BLD-000077","era":"Neolithic","tech":"food.preserve","inputs":{"garlic":10.0},"outputs":{"black_garlic":7.0},"loss_units":3.0,"min_hours":48.0,"labor_hours":4.0,"max_workers":2.0},
	"brick_from_clay":{"id":"brick_from_clay","workstation":"BLD-000040","era":"Neolithic","tech":"ceramic.basic","inputs":{"alluvial_clay":10.0,"dry_firewood":2.0},"outputs":{"fired_brick":8.0},"loss_units":4.0,"min_hours":12.0,"labor_hours":5.0,"max_workers":2.0},
	"ceramic_pipe":{"id":"ceramic_pipe","workstation":"BLD-000262","era":"Neolithic","tech":"ceramic.basic","inputs":{"alluvial_clay":10.0,"dry_firewood":2.0},"outputs":{"ceramic_pipe":8.0},"loss_units":4.0,"min_hours":12.0,"labor_hours":6.0,"max_workers":2.0},
	"fermented_cucumber_stock":{"id":"fermented_cucumber_stock","workstation":"BLD-000077","era":"Neolithic","tech":"food.ferment","inputs":{"cucumber":10.0,"halite":1.0,"spring_water":2.0},"outputs":{"lacto_fermented_cucumber":10.0},"loss_units":3.0,"min_hours":24.0,"labor_hours":4.0,"max_workers":2.0},
	"industrial_package_chickpea_seed":{"id":"industrial_package_chickpea_seed","workstation":"PBL-000033","era":"Industrial","tech":"food.refined","inputs":{"chickpea_seed":10.0,"spring_water":5.0},"outputs":{"canned_beans":13.0},"loss_units":2.0,"min_hours":4.0,"labor_hours":4.0,"max_workers":4.0},
	"industrial_package_kidney_bean":{"id":"industrial_package_kidney_bean","workstation":"PBL-000033","era":"Industrial","tech":"food.refined","inputs":{"kidney_bean":10.0,"spring_water":5.0},"outputs":{"canned_beans":13.0},"loss_units":2.0,"min_hours":4.0,"labor_hours":4.0,"max_workers":4.0},
	"kimchi_stock":{"id":"kimchi_stock","workstation":"BLD-000077","era":"Neolithic","tech":"food.ferment","inputs":{"cabbage":8.0,"halite":1.0,"radish":3.0},"outputs":{"kimchi":10.0},"loss_units":2.0,"min_hours":24.0,"labor_hours":4.0,"max_workers":2.0},
	"leavened_bread":{"id":"leavened_bread","workstation":"BLD-000078","era":"Neolithic","tech":"food.baking","inputs":{"dry_firewood":2.0,"sourdough_starter":1.0,"spring_water":3.0,"wheat_flour":8.0},"outputs":{"leavened_bread":10.0},"loss_units":4.0,"min_hours":5.0,"labor_hours":4.0,"max_workers":2.0},
	"leavened_bread_river_water":{"id":"leavened_bread_river_water","workstation":"BLD-000078","era":"Neolithic","tech":"food.baking","inputs":{"dry_firewood":2.0,"river_freshwater":3.0,"sourdough_starter":1.0,"wheat_flour":8.0},"outputs":{"leavened_bread":10.0},"loss_units":4.0,"min_hours":5.0,"labor_hours":4.0,"max_workers":2.0},
	"molasses":{"id":"molasses","workstation":"BLD-000120","era":"Industrial","tech":"food.refined","inputs":{"sugarcane_molasses":10.0},"outputs":{"molasses":9.0},"loss_units":1.0,"min_hours":2.0,"labor_hours":2.0,"max_workers":2.0},
	"primitive_pit_charcoal_stock":{"id":"primitive_pit_charcoal_stock","workstation":"BLD-930003","era":"Neolithic","tech":"fuel.charcoal","inputs":{"dry_firewood":10.0},"outputs":{"charcoal":4.0},"loss_units":6.0,"min_hours":12.0,"labor_hours":6.0,"max_workers":2.0},
	"sauerkraut_stock":{"id":"sauerkraut_stock","workstation":"BLD-000077","era":"Neolithic","tech":"food.ferment","inputs":{"cabbage":10.0,"halite":1.0},"outputs":{"sauerkraut":9.0},"loss_units":2.0,"min_hours":24.0,"labor_hours":4.0,"max_workers":2.0},
	"sugar_sugar_beet_root":{"id":"sugar_sugar_beet_root","workstation":"BLD-000120","era":"Industrial","tech":"food.refined","inputs":{"sugar_beet_root":12.0},"outputs":{"refined_sugar":5.0,"sugar_beet_pulp":6.0},"loss_units":1.0,"min_hours":8.0,"labor_hours":8.0,"max_workers":2.0},
	"sugar_sugarcane_stalk":{"id":"sugar_sugarcane_stalk","workstation":"BLD-000120","era":"Industrial","tech":"food.refined","inputs":{"sugarcane_stalk":12.0},"outputs":{"refined_sugar":5.0,"sugarcane_bagasse":6.0},"loss_units":1.0,"min_hours":8.0,"labor_hours":8.0,"max_workers":2.0},
	"village_kiln_quicklime":{"id":"village_kiln_quicklime","workstation":"BLD-000040","era":"Classical","tech":"masonry.mortar","inputs":{"dry_firewood":2.0,"limestone":10.0},"outputs":{"quicklime":8.0},"loss_units":4.0,"min_hours":12.0,"labor_hours":6.0,"max_workers":2.0},
	"vinegar_stock_coconut":{"id":"vinegar_stock_coconut","workstation":"BLD-000077","era":"Neolithic","tech":"food.ferment","inputs":{"coconut":10.0,"spring_water":2.0},"outputs":{"coconut_vinegar":8.0},"loss_units":4.0,"min_hours":48.0,"labor_hours":4.0,"max_workers":2.0},
	"vinegar_stock_cultivated_apple":{"id":"vinegar_stock_cultivated_apple","workstation":"BLD-000077","era":"Neolithic","tech":"food.ferment","inputs":{"cultivated_apple":10.0,"spring_water":2.0},"outputs":{"apple_cider_vinegar":8.0},"loss_units":4.0,"min_hours":48.0,"labor_hours":4.0,"max_workers":2.0},
	"vinegar_stock_rice":{"id":"vinegar_stock_rice","workstation":"BLD-000077","era":"Neolithic","tech":"food.ferment","inputs":{"rice":10.0,"spring_water":2.0},"outputs":{"rice_vinegar":8.0},"loss_units":4.0,"min_hours":48.0,"labor_hours":4.0,"max_workers":2.0},
	"vinegar_stock_wild_apple":{"id":"vinegar_stock_wild_apple","workstation":"BLD-000077","era":"Neolithic","tech":"food.ferment","inputs":{"spring_water":2.0,"wild_apple":10.0},"outputs":{"apple_cider_vinegar":8.0},"loss_units":4.0,"min_hours":48.0,"labor_hours":4.0,"max_workers":2.0}
}
static func _row(id:String)->Array:return PlantPrep.ROWS[id] if PlantPrep.ROWS.has(id) else EarlyCraft.ROWS[id] if EarlyCraft.ROWS.has(id) else ROWS.get(id,IndustrialVariants.ROWS.get(id,FoodVariants.ROWS.get(id,Metallurgy.ALIASES.get(id,FoodProcessing.ROWS.get(id,TextileRecovery.ROWS.get(id,TextileVariants.ROWS.get(id,FeedVariants.ROWS.get(id,MasonryMetal.ROWS.get(id,WoodVariants.ROWS.get(id,AdvancedMasonry.ROWS.get(id,[])))))))))))
static func _spec(id:String)->Dictionary:return PlantPrep.SPECS[id] if PlantPrep.SPECS.has(id) else EarlyCraft.SPECS[id] if EarlyCraft.SPECS.has(id) else SPECS.get(id,IndustrialVariants.SPECS.get(id,FoodVariants.SPECS.get(id,Metallurgy.SPECS.get(id,FoodProcessing.SPECS.get(id,TextileRecovery.SPECS.get(id,TextileVariants.SPECS.get(id,FeedVariants.SPECS.get(id,MasonryMetal.SPECS.get(id,WoodVariants.SPECS.get(id,AdvancedMasonry.SPECS.get(id,OreConcentrate.SPECS.get(id,{}))))))))))))
static func has(id:String)->bool:return PlantPrep.ROWS.has(id) or EarlyCraft.ROWS.has(id) or ROWS.has(id) or IndustrialVariants.ROWS.has(id) or FoodVariants.ROWS.has(id) or Metallurgy.ALIASES.has(id) or FoodProcessing.ROWS.has(id) or TextileRecovery.ROWS.has(id) or TextileVariants.ROWS.has(id) or FeedVariants.ROWS.has(id) or MasonryMetal.ROWS.has(id) or WoodVariants.ROWS.has(id) or AdvancedMasonry.ROWS.has(id)
static func ids()->Array:return PlantPrep.ROWS.keys()+EarlyCraft.ROWS.keys()+ROWS.keys()+IndustrialVariants.ROWS.keys()+FoodVariants.ROWS.keys()+Metallurgy.ALIASES.keys()+FoodProcessing.ROWS.keys()+TextileRecovery.ROWS.keys()+TextileVariants.ROWS.keys()+FeedVariants.ROWS.keys()+MasonryMetal.ROWS.keys()+WoodVariants.ROWS.keys()+AdvancedMasonry.ROWS.keys()
static func matches(d:Dictionary)->bool:
	var id:=str(d.get("id",""))
	if not has(id):return false
	var row:Array=_row(id)
	return d.get("name")==row[0] and d.get("role")=="exterior" and d.get("era")==row[1] and d.get("site_width_m")==row[2] and d.get("site_depth_m")==row[3] and d.get("exterior_style")==row[4] and d.get("site_rule")=="drained" and Exteriors.matches(d)
static func gate(id:String)->String:return str(_row(id)[5]) if has(id) else ""
static func station(id:String)->String:return str(_row(id)[6]) if has(id) else ""
static func profession(id:String)->String:return str(_row(id)[7]) if has(id) else ""
static func recipe_ids(id:String)->Array:
	if not has(id):return []
	return _row(id)[8].duplicate()+WoodVariants.EXTRA_RECIPES.get(id,[])+AdvancedMasonry.EXTRA_RECIPES.get(id,[])+OreConcentrate.EXTRA_RECIPES.get(id,[])
static func notes(id:String)->String:
	if not has(id):return ""
	var result:=str(_row(id)[9])
	if WoodVariants.EXTRA_RECIPES.has(id):result+=" Also performs the matching thin-stock cutting method for panel pressing."
	if AdvancedMasonry.EXTRA_RECIPES.has(id):result+=" Also accepts the matching paid prepared-clay batch using less fuel."
	if OreConcentrate.NOTES.has(id):result+=str(OreConcentrate.NOTES[id])
	return result
static func accepts(id:String,recipe:Dictionary)->bool:
	var rid:=str(recipe.get("id",""))
	if not has(id) or rid not in recipe_ids(id) or _spec(rid).is_empty():return false
	var expected:Dictionary=_spec(rid)
	for key in expected:
		if recipe.get(key)!=expected[key]:return false
	return true
