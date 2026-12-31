extends RefCounted
## Exact original wooden container workshop for one existing manual staved
## wooden wash-tub stock recipe. Original reference shell stays unchanged.
const ID:="BLD-930012"
const VISUAL:="BLD-000155"
const PACK:="Woodcraft_Manufacturing_016.glb"
const PACK_BYTES:=3013676
const PACK_SHA256:="47fd9e77c0d530cb98f472bf6f3d696a3b93772b3fe44cc00e933603a79f6b8d"
const GATE:="family_7_industry"
const TECH:="wood.beams"
const STATION:="BLD-000158"
const RECIPE:="prepare_civilian_stock_wooden_wash_tub"
const ROLES:={"complete":"R1","near":"R0","far":"R2","construction":"frame","damaged":"damaged"}
const TRIANGLES:={"R0":1512,"R1":768,"R2":237,"frame":276,"damaged":868}
const SOURCE_MIN_Y:={"R0":-0.0562133751809597,"R1":-0.05536365509033203,"R2":-0.056486647576093674,"frame":-0.011714168824255466,"damaged":-0.05536365509033203}
const NOTES:="Manual staved wooden wash-tub stock only: the existing Industrial recipe consumes 8 oak planks and 3 rawhide cords for one bound wooden container, with finite craftsmen and elapsed work. No hygiene, washing, bathing, water storage, hauling or automatic household equipment effect."
static func enabled()->bool:return ProjectSettings.get_setting("application/config/v1_content_tier","legacy") =="legacy"
static func has(id:String)->bool:return id==ID
static func definition(id:String)->Dictionary:
	if not has(id):return {}
	return {"id":ID,"name":"Industrial Wooden Container Workshop · Wash tub","era":"Industrial","role":"processing","gallery_group":"Craft","capacity":0,"width_m":8.183,"depth_m":5.702,"site_width_m":9.0,"site_depth_m":6.0,"max_slope_deg":8,"site_rule":"dry","wear_per_day":9,"techs":[TECH],"stages":[{"name":"Masonry footing","materials":{"limestone":12,"river_gravel":10},"labor_hours":30},{"name":"Timber covered container workshop","materials":{"oak_log":18,"oak_plank":24,"fired_brick":16,"lime_mortar":6},"labor_hours":60},{"name":"Fit manual staving benches","materials":{"oak_plank":8,"oak_branch":6},"labor_hours":30}],"maintenance":{"oak_plank":3,"lime_mortar":1},"workstation_tags":[],"notes":NOTES,"asset_path":"","pack_file":"","mesh_roles":{},"state_mesh_proxy":true,"has_foundation":false,"source":"assets/qa/woodcraft_manufacturing_016_manifest.json","commissioned_visual":VISUAL,"recipe_station":STATION,"recipe_ids":[RECIPE]}
static func matches(d:Dictionary)->bool:return enabled() and d.get("id")==ID and d==definition(ID)
static func _exact_amounts(raw:Variant,expected:Dictionary)->bool:
	if not raw is Dictionary or raw.size()!=expected.size():return false
	for id in expected:
		var value:Variant=raw.get(id)
		if typeof(value) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(float(value)) or float(value)!=float(expected[id]):return false
	return true
static func accepts(r:Dictionary)->bool:
	return enabled() and r.get("id")==RECIPE and r.get("workstation")==STATION and r.get("era")=="Industrial" and r.get("tech")==TECH and _exact_amounts(r.get("inputs"),{"oak_plank":8,"rawhide_cord":3}) and _exact_amounts(r.get("outputs"),{"civilian_stock_wooden_wash_tub":1}) and r.get("loss_units")==10 and r.get("min_hours")==8 and r.get("labor_hours")==7 and r.get("max_workers")==2
static func expand(base:Dictionary)->Dictionary:
	if not enabled():return base
	if not base.get("records") is Array:return {}
	for d in base.records:
		if d.id==ID:return {}
	var out:=base.duplicate(false)
	out.records=base.records.duplicate()
	out.compatible_prefix_counts=base.get("compatible_prefix_counts",[]).duplicate()
	out.compatible_prefix_counts.append(out.records.size())
	out.records.append(definition(ID))
	return out
static func profile(id:String)->Dictionary:
	var d:=definition(id)
	if d.is_empty():return {}
	return {"name":d.name,"category":"Industry","description":"Original BLD-000155 timber container workshop with covered modular barrel/crate loading area, measured 8.183 × 5.702 m ground envelope, 9 × 6 tiles reserved. Actual original five mesh roles.","use":NOTES,"find":"Craft category; Industrial era, dry suitable ground, actual paid site clearance.","acquire":"Research Industrial Industry; pay the three material stages totaling 120 crew-hours, then assign craftsmen and fund the exact existing manual recipe.","status":"Actual manual staved tub inventory production only, developer tier; no sanitation or extra effect.","era":d.era,"source":d.source,"visual_asset_id":VISUAL}
