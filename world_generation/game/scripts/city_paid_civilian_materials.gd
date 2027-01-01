extends RefCounted
## Exact historical blocked original sites: only these paid manual material recipes, never generic utilities.
const BASE:={
	"BLD-000298":{"name":"Gypsum Masonry Works","era":"Classical","gate":"family_5_industry","site_width_m":17.6,"site_depth_m":12.5,"site_rule":"dry","pack_file":"Masonry_Works_030.glb","operation_blockers":["Industrial process equipment and heat requirements are not yet simulated"],"stages":[{"name":"Site footing","labor_hours":168.0,"materials":{"limestone":47.0,"river_gravel":36.0}},{"name":"Masonry enclosure","labor_hours":336.0,"materials":{"fired_brick":62.0,"oak_log":39.0}},{"name":"Material stock fittings","labor_hours":168.0,"materials":{"gypsum_rock":21.0,"fireclay":13.0}}],"recipes":["domestic_form_gypsum_wall_panel"],"profession":"Gypsum panel craftsman","notes":"Actual paid manual panel material from owned gypsum block/plaster and water. No industrial equipment, heat network or automatic wall effect."},
	"BLD-000299":{"name":"Concrete Masonry Works","era":"Industrial","gate":"family_7_industry","site_width_m":20.4,"site_depth_m":14.5,"site_rule":"drained","pack_file":"Masonry_Works_030.glb","operation_blockers":["Industrial equipment and process water are not yet simulated"],"stages":[{"name":"Aggregate base","labor_hours":171.0,"materials":{"river_gravel":104.0,"limestone":70.0}},{"name":"Industrial enclosure","labor_hours":342.0,"materials":{"fired_brick":146.0,"lime_mortar":42.0}},{"name":"Stock and workshop fixtures","labor_hours":171.0,"materials":{"oak_log":84.0,"carbon_steel":28.0}}],"recipes":["concrete","reinforced_concrete_beam","domestic_mix_graded_concrete","domestic_mix_reclaimed_concrete"],"profession":"Concrete masonry craftsman","notes":"Manual finite concrete mixing and reinforced section stock using actual owned cement, aggregates, water and steel. No powered batch plant, machine/conveyor, utility supply or automatic structure."},
	"BLD-000241":{"name":"Copper Metal Finishing Works","era":"Industrial","gate":"family_7_industry","site_width_m":11.0,"site_depth_m":9.4,"site_rule":"dry","pack_file":"Metal_Finishing_025.glb","operation_blockers":["Metal finishing process utilities and waste services are not yet simulated"],"stages":[{"name":"Site base","labor_hours":140.0,"materials":{"concrete_mix":27.0}},{"name":"Industrial enclosure","labor_hours":280.0,"materials":{"fired_brick":39.0,"structural_steel_beam":15.0}},{"name":"Workshop stock","labor_hours":140.0,"materials":{"wrought_iron":10.0,"glass_pane":6.0}}],"recipes":["copper_wire"],"profession":"Copper wire craftsman","notes":"Manual exact existing wire stock from owned refined copper and named labor. No automated metal-finishing utilities or waste service."}
}
const SPECS:={
	"domestic_form_gypsum_wall_panel":{"id":"domestic_form_gypsum_wall_panel","inputs":{"gypsum_block_stock":4.0,"gypsum_plaster_stock":2.0,"river_freshwater":1.0},"outputs":{"gypsum_wall_panel_stock":3.0},"loss_units":4.0,"era":"Classical","tech":"masonry.gypsum_panel","workstation":"BLD-000298","min_hours":16.0,"labor_hours":8.0,"max_workers":2.0},
	"domestic_mix_graded_concrete":{"id":"domestic_mix_graded_concrete","inputs":{"portland_cement":4.0,"graded_concrete_aggregate":12.0,"river_freshwater":2.0},"outputs":{"concrete_mix":16.0},"loss_units":2.0,"era":"Modern","tech":"masonry.aggregate_grade","workstation":"BLD-000299","min_hours":8.0,"labor_hours":8.0,"max_workers":2.0},
	"domestic_mix_reclaimed_concrete":{"id":"domestic_mix_reclaimed_concrete","inputs":{"portland_cement":4.0,"reclaimed_concrete_aggregate":10.0,"river_sand":3.0,"river_freshwater":2.0},"outputs":{"recycled_concrete_component_stock":16.0},"loss_units":3.0,"era":"Modern","tech":"masonry.concrete_recovery","workstation":"BLD-000299","min_hours":10.0,"labor_hours":9.0,"max_workers":2.0},
	"concrete":{"id":"concrete","inputs":{"portland_cement":4.0,"river_sand":6.0,"river_gravel":8.0,"river_freshwater":2.0},"outputs":{"concrete_mix":18.0},"loss_units":2.0,"era":"Industrial","tech":"masonry.concrete","workstation":"BLD-000299","min_hours":4.0,"labor_hours":6.0,"max_workers":2.0},
	"reinforced_concrete_beam":{"id":"reinforced_concrete_beam","inputs":{"concrete_mix":16.0,"steel_rebar":4.0},"outputs":{"reinforced_concrete_beam":18.0},"loss_units":2.0,"era":"Industrial","tech":"masonry.concrete","workstation":"BLD-000299","min_hours":10.0,"labor_hours":9.0,"max_workers":2.0},
	"copper_wire":{"id":"copper_wire","inputs":{"refined_copper":10.0},"outputs":{"copper_wire":9.0},"loss_units":1.0,"era":"Modern","tech":"electric.civilian_parts","workstation":"BLD-000241","min_hours":4.0,"labor_hours":6.0,"max_workers":2.0}
}
static func has(id:String)->bool:return BASE.has(id)
static func gate(id:String)->String:return str(BASE[id].gate) if has(id) else ""
static func recipe_ids(id:String)->Array:return BASE[id].recipes.duplicate() if has(id) else []
static func profession(id:String)->String:return str(BASE[id].profession) if has(id) else ""
static func notes(id:String)->String:return str(BASE[id].notes) if has(id) else ""
static func matches(d:Dictionary)->bool:
 var id:=str(d.get("id",""))
 if not has(id):return false
 var r:Dictionary=BASE[id]
 return d.get("name")==r.name and d.get("era")==r.era and d.get("role")=="processing" and d.get("site_width_m")==r.site_width_m and d.get("site_depth_m")==r.site_depth_m and d.get("site_rule")==r.site_rule and d.get("pack_file")==r.pack_file and d.get("operation_blockers",[])==r.operation_blockers and d.get("stages")==r.stages
static func spec_matches(recipe:Dictionary)->bool:
 var rid:=str(recipe.get("id",""))
 if not SPECS.has(rid):return false
 for k in SPECS[rid]:
  if recipe.get(k)!=SPECS[rid][k]:return false
 return true
static func accepts(d:Dictionary,recipe:Dictionary,enabled:bool)->bool:
 return enabled and matches(d) and str(recipe.get("id","")) in recipe_ids(str(d.id)) and spec_matches(recipe)
