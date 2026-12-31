extends RefCounted
## Exact Industrial variant of an already-implemented paid manual glass
## recipe. Original PBL-000137 remains a Classical reference shell because
## its old reservation does not contain the original geometry.
const ID:="BLD-930008"
const VISUAL:="PBL-000137"
const PACK:="Priority_Utilities_007.glb"
const PACK_BYTES:=1412944
const PACK_SHA256:="afb9a4784e578a579aa3bf17c64298307fd7923fb8d4a72daf1395808b0ce60b"
const GATE:="family_7_industry"
const TECH:="material.civilian_hand_glass"
const STATION:="BLD-000040"
const RECIPE:="civilian_kiln_small_glass_pane"
const ROLES:={"complete":"R1","near":"R0","far":"R2","construction":"R2","damaged":"R1"}
const TRIANGLES:={"R0":352,"R1":168,"R2":96}
const NOTES:="Paid manual small glass pane workshop only. The existing abstract Industrial hand-worked pane recipe consumes its original finite stock, fuel, labor and time. No separate annealing simulation, temperature engineering, float glass, automatic production, electricity or additional pottery/flux recipes."
static func enabled()->bool:return ProjectSettings.get_setting("application/config/v1_content_tier","legacy") in ["legacy","v1"]
static func has(id:String)->bool:return id==ID
static func definition(id:String)->Dictionary:
	if not has(id):return {}
	return {"id":ID,"name":"Industrial Glass Workshop · Small Pane Production","era":"Industrial","role":"processing","gallery_group":"Craft","capacity":0,"width_m":10.05,"depth_m":7.65,"site_width_m":12.0,"site_depth_m":9.0,"max_slope_deg":8,"site_rule":"drained","wear_per_day":9,"techs":[TECH],"stages":[{"name":"Masonry foundation","materials":{"cut_limestone_block":24,"river_gravel":16},"labor_hours":30},{"name":"Brick and workshop shell","materials":{"fired_brick":48,"lime_mortar":16,"fireclay":12},"labor_hours":78},{"name":"Roof and reinforced framing","materials":{"structural_steel_beam":4,"roof_tile":12},"labor_hours":36}],"maintenance":{"fired_brick":4,"fireclay":2},"workstation_tags":[],"notes":NOTES,"asset_path":"","pack_file":"","mesh_roles":{},"state_mesh_proxy":true,"has_foundation":false,"source":"assets/qa/priority_utilities_007_manifest.json","commissioned_visual":VISUAL,"recipe_station":STATION,"recipe_ids":[RECIPE]}
static func matches(d:Dictionary)->bool:return enabled() and d.get("id")==ID and d==definition(ID)
static func _exact_amounts(raw:Variant,expected:Dictionary)->bool:
	if not raw is Dictionary or raw.size()!=expected.size():return false
	for id in expected:
		var value:Variant=raw.get(id)
		if typeof(value) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(float(value)) or float(value)!=float(expected[id]):return false
	return true
static func accepts(r:Dictionary)->bool:
	return enabled() and r.get("id")==RECIPE and r.get("workstation")==STATION and r.get("era")=="Industrial" and r.get("tech")==TECH and _exact_amounts(r.get("inputs"),{"river_sand":6,"quicklime":2,"wood_ash_potash":2,"charcoal":3,"fireclay":2}) and _exact_amounts(r.get("outputs"),{"glass_pane":4}) and r.get("loss_units")==11 and r.get("min_hours")==24 and r.get("labor_hours")==18 and r.get("max_workers")==2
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
	return {"name":d.name,"category":"Industry","description":"Original PBL-000137 industrial workshop exterior, 10.05 × 7.65 m ground envelope, 12 × 9 tiles reserved; original R0/R1/R2 meshes.","use":NOTES,"find":"Craft category; Industrial era, drained ground and actual construction clearance.","acquire":"Research Industrial Industry; pay the three material stages and 144 crew-hours; assign actual manual craftsmen and fund the exact existing pane recipe.","status":"Actual manual small-pane production using canonical recipe and finite inputs in both active content tiers.","era":d.era,"source":d.source,"visual_asset_id":VISUAL}
