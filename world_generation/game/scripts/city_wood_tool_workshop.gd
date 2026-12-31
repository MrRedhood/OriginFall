extends RefCounted
## Exact already-authored manual wooden tool workshop with only one existing
## Industrial flax-tool stock recipe. Historical generic shell stays reference.
const ID:="BLD-930011"
const VISUAL:="BLD-000153"
const PACK:="Woodcraft_Manufacturing_016.glb"
const PACK_BYTES:=3013676
const PACK_SHA256:="47fd9e77c0d530cb98f472bf6f3d696a3b93772b3fe44cc00e933603a79f6b8d"
const GATE:="family_7_industry"
const TECH:="wood.beams"
const STATION:="BLD-000158"
const RECIPE:="prepare_civilian_stock_flax_breaking_tool"
const ROLES:={"complete":"R1","near":"R0","far":"R2","construction":"frame","damaged":"damaged"}
const TRIANGLES:={"R0":1156,"R1":628,"R2":239,"frame":252,"damaged":628}
const SOURCE_MIN_Y:=-0.018824398517608643
const NOTES:="Manual wooden flax-breaking-tool stock only: the existing Industrial recipe consumes 5 oak planks, 2 oak branches and 1 flax fiber for one tool, with finite skilled work and time. No equipment assignment, productivity bonus, joinery, automatic flax processing or new recipes."
static func enabled()->bool:return ProjectSettings.get_setting("application/config/v1_content_tier","legacy") =="legacy"
static func has(id:String)->bool:return id==ID
static func definition(id:String)->Dictionary:
	if not has(id):return {}
	return {"id":ID,"name":"Industrial Wooden Tool Workshop · Flax breaker","era":"Industrial","role":"processing","gallery_group":"Craft","capacity":0,"width_m":6.721,"depth_m":5.217,"site_width_m":7.0,"site_depth_m":6.0,"max_slope_deg":8,"site_rule":"dry","wear_per_day":9,"techs":[TECH],"stages":[{"name":"Masonry footing","materials":{"limestone":8,"river_gravel":8},"labor_hours":24},{"name":"Timber tool workshop shell","materials":{"oak_log":12,"oak_plank":18,"fired_brick":12,"lime_mortar":4},"labor_hours":48},{"name":"Fit manual working benches","materials":{"oak_plank":6,"oak_branch":4},"labor_hours":24}],"maintenance":{"oak_plank":2,"lime_mortar":1},"workstation_tags":[],"notes":NOTES,"asset_path":"","pack_file":"","mesh_roles":{},"state_mesh_proxy":true,"has_foundation":false,"source":"assets/qa/woodcraft_manufacturing_016_manifest.json","commissioned_visual":VISUAL,"recipe_station":STATION,"recipe_ids":[RECIPE]}
static func matches(d:Dictionary)->bool:return enabled() and d.get("id")==ID and d==definition(ID)
static func _exact_amounts(raw:Variant,expected:Dictionary)->bool:
	if not raw is Dictionary or raw.size()!=expected.size():return false
	for id in expected:
		var value:Variant=raw.get(id)
		if typeof(value) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(float(value)) or float(value)!=float(expected[id]):return false
	return true
static func accepts(r:Dictionary)->bool:
	return enabled() and r.get("id")==RECIPE and r.get("workstation")==STATION and r.get("era")=="Industrial" and r.get("tech")==TECH and _exact_amounts(r.get("inputs"),{"oak_plank":5,"oak_branch":2,"flax_fiber":1}) and _exact_amounts(r.get("outputs"),{"civilian_stock_flax_breaking_tool":1}) and r.get("loss_units")==7 and r.get("min_hours")==5 and r.get("labor_hours")==4 and r.get("max_workers")==2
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
	return {"name":d.name,"category":"Industry","description":"Original BLD-000153 compact timber tool workshop, measured 6.721 × 5.217 m ground envelope, 7 × 6 tiles reserved. Original R0/R1/R2 and construction/damaged meshes.","use":NOTES,"find":"Craft category; Industrial era, dry suitable ground, paid site clearance.","acquire":"Research Industrial Industry, pay the three material stages totaling 96 crew-hours, then assign actual craftsmen and fund the existing recipe.","status":"Actual manual tool-stock production only, developer tier; no automatic tool use or extra effect.","era":d.era,"source":d.source,"visual_asset_id":VISUAL}
