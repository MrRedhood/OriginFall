extends RefCounted
## Exact abstract finite paid metal-stock contracts. Original blocked
## formulas remain blocked. Only the explicitly named fuel/accounted game
## batch is accepted; no engineering or general utilities are simulated.
const CivilianMaterials=preload("res://game/scripts/city_paid_civilian_materials.gd")
const BLOCKER:="Process energy and workshop utilities are not yet simulated"
const ALIASES:={
	"BLD-000201":["Copper Smelting Furnace","Iron Age",10,8,"hall","family_4_industry","BLD-000211","Copper stock craftsman",["domestic_native_copper_refined_stock"],"Paid manual native-copper stock batch with finite owned native copper, charcoal and fireclay. Existing Iron Age shell construction gate remains; earlier copper method still researched. No powered or industrial yield claims."],
	"BLD-000202":["Tin Smelting Furnace","Iron Age",10,8,"hall","family_4_industry","BLD-000212","Tin stock craftsman",["domestic_cassiterite_tin_stock"],"Paid manual cassiterite-to-tin stock batch with finite owned feedstock, charcoal and fireclay. Historical Iron Age shell gate retained. No powered smelter or extra throughput."],
	"BLD-000203":["Bronze Smelting Furnace","Iron Age",10,8,"hall","family_4_industry","BLD-000223","Bronze stock craftsman",["domestic_paid_bronze_ingot"],"Paid manual bronze alloy stock from exact owned copper and tin stock, charcoal and fireclay. Historical Iron Age construction research remains. No powered furnace or automatic production."],
	"BLD-000211":["Copper Refining Works","Copper Age",10,8,"hall","family_2_industry","BLD-000211","Copper stock craftsman",["domestic_native_copper_refined_stock"],"Paid manual native copper refining stock from actual owned native copper, charcoal and fireclay. Requires original Copper Age site, exact research and named labor; no deep ore or electricity."],
	"BLD-000212":["Tin Refining Works","Neolithic",10,8,"hall","family_1_industry","BLD-000212","Tin stock craftsman",["domestic_cassiterite_tin_stock"],"Paid manual cassiterite-to-tin stock from actual owned cassiterite, charcoal and fireclay. Original Neolithic site is inert until the Bronze Age recipe method is researched. No early ore conversion or powered output."],
}
const BASE:={
	"BLD-000221":{"name":"Copper Casting Foundry","era":"Copper Age","gate":"family_2_industry","width_m":12.8,"depth_m":10.5,"stages":[{"name":"Site base","labor_hours":85.0,"materials":{"limestone":32.0,"river_gravel":16.0}},{"name":"Masonry stock","labor_hours":170.0,"materials":{"fireclay":25.0,"fired_brick":38.0}},{"name":"Sheltered stock area","labor_hours":85.0,"materials":{"oak_log":25.0,"refined_copper":8.0}}],"recipes":["domestic_paid_copper_ingot"]},
	"BLD-000223":{"name":"Bronze Casting Foundry","era":"Bronze Age","gate":"family_3_industry","width_m":12.5,"depth_m":10.9,"stages":[{"name":"Site base","labor_hours":91.0,"materials":{"limestone":34.0,"river_gravel":19.0}},{"name":"Masonry stock","labor_hours":182.0,"materials":{"fireclay":29.0,"fired_brick":42.0}},{"name":"Sheltered stock area","labor_hours":91.0,"materials":{"oak_log":27.0,"copper_ingot":10.0}}],"recipes":["domestic_paid_bronze_ingot","domestic_paid_cast_bronze"]},
}
const SPECS:={
	"domestic_native_copper_refined_stock":{"id":"domestic_native_copper_refined_stock","inputs":{"native_copper":6.0,"charcoal":2.0,"fireclay":1.0},"outputs":{"refined_copper":4.0},"loss_units":5.0,"era":"Copper Age","tech":"metal.native_copper_refine","workstation":"BLD-000211","min_hours":16.0,"labor_hours":10.0,"max_workers":2.0},
	"domestic_cassiterite_tin_stock":{"id":"domestic_cassiterite_tin_stock","inputs":{"cassiterite":6.0,"charcoal":3.0,"fireclay":1.0},"outputs":{"tin_ingot":3.0},"loss_units":7.0,"era":"Bronze Age","tech":"metal.cassiterite_refine","workstation":"BLD-000212","min_hours":18.0,"labor_hours":11.0,"max_workers":2.0},
	"domestic_paid_copper_ingot":{"id":"domestic_paid_copper_ingot","inputs":{"refined_copper":6.0,"charcoal":2.0,"fireclay":1.0},"outputs":{"copper_ingot":5.0},"loss_units":4.0,"era":"Copper Age","tech":"metal.paid_copper_casting","workstation":"BLD-000221","min_hours":16.0,"labor_hours":10.0,"max_workers":2.0},
	"domestic_paid_bronze_ingot":{"id":"domestic_paid_bronze_ingot","inputs":{"copper_ingot":4.0,"tin_ingot":1.0,"charcoal":2.0,"fireclay":1.0},"outputs":{"bronze_ingot":4.0},"loss_units":4.0,"era":"Bronze Age","tech":"metal.paid_bronze_casting","workstation":"BLD-000223","min_hours":18.0,"labor_hours":11.0,"max_workers":2.0},
	"domestic_paid_cast_bronze":{"id":"domestic_paid_cast_bronze","inputs":{"bronze_ingot":4.0,"charcoal":1.0,"fireclay":1.0},"outputs":{"cast_bronze":3.0},"loss_units":3.0,"era":"Bronze Age","tech":"metal.paid_bronze_casting","workstation":"BLD-000223","min_hours":14.0,"labor_hours":8.0,"max_workers":2.0},
}
static func has(id:String)->bool:return BASE.has(id) or CivilianMaterials.has(id)
static func gate(id:String)->String:return CivilianMaterials.gate(id) if CivilianMaterials.has(id) else str(BASE[id].gate) if has(id) else ""
static func recipe_ids(id:String)->Array:return CivilianMaterials.recipe_ids(id) if CivilianMaterials.has(id) else BASE[id].recipes.duplicate() if has(id) else []
static func profession(id:String)->String:return CivilianMaterials.profession(id) if CivilianMaterials.has(id) else "Copper foundry craftsman" if id=="BLD-000221" else "Bronze foundry craftsman" if id=="BLD-000223" else ""
static func notes(id:String)->String:
 if CivilianMaterials.has(id):return CivilianMaterials.notes(id)
 return "Paid manual copper casting from owned refined copper, charcoal and fireclay; original complete Copper Age foundry and exact paid research required. No electricity, general workshop utilities or unaccounted legacy method." if id=="BLD-000221" else "Paid manual bronze alloy stock and cast stock from exact owned metals, charcoal and fireclay; complete Bronze Age foundry and exact paid research required. No electricity, general workshop utilities or unaccounted legacy method." if id=="BLD-000223" else ""
static func matches(d:Dictionary)->bool:
 var id:=str(d.get("id",""))
 if CivilianMaterials.has(id):return CivilianMaterials.matches(d)
 if not has(id):return false
 var row:Dictionary=BASE[id]
 return d.get("name")==row.name and d.get("role")=="processing" and d.get("era")==row.era and d.get("site_width_m")==row.width_m and d.get("site_depth_m")==row.depth_m and d.get("site_rule")=="dry" and d.get("pack_file")=="Casting_Foundries_023.glb" and d.get("operation_blockers",[])==[BLOCKER] and d.get("stages")==row.stages
static func spec_matches(recipe:Dictionary)->bool:
 var rid:=str(recipe.get("id",""))
 if CivilianMaterials.SPECS.has(rid):return CivilianMaterials.spec_matches(recipe)
 if not SPECS.has(rid):return false
 for key in SPECS[rid]:
  if recipe.get(key)!=SPECS[rid][key]:return false
 return true
static func accepts(d:Dictionary,recipe:Dictionary,enabled:bool)->bool:
 return enabled and matches(d) and str(recipe.get("id","")) in recipe_ids(str(d.id)) and spec_matches(recipe)
