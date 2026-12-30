extends RefCounted
## Opt-in exact existing earthen wall plans. Standard costs, footprints,
## construction labor and all non-wall stages remain byte-for-byte unchanged.
const POLICY:="construction_material_plans_adobe_v2"
const REQUIRED_TECH:="masonry.adobe"
const PLANS={
	"BLD-000012":{"id":"adobe_brick_house_walls","name":"Prepared adobe brick walls","detail":"Use 60 owned unfired adobe bricks for the earthen wall stage. All other costs and labor remain unchanged.","era":"Neolithic","role":"shelter","stage_index":1,"stage_name":"Earthen masonry","labor_hours":330,"original":{"alluvial_clay":48,"river_sand":14},"chosen":{"adobe_brick":60},"required_tech":REQUIRED_TECH},
	"BLD-000015":{"id":"adobe_courtyard_walls","name":"Prepared adobe courtyard walls","detail":"Use 120 owned unfired adobe bricks for the earthen wall stage. All other costs and labor remain unchanged.","era":"Bronze Age","role":"shelter","stage_index":1,"stage_name":"Earthen walls","labor_hours":630,"original":{"alluvial_clay":95,"river_sand":30},"chosen":{"adobe_brick":120},"required_tech":REQUIRED_TECH}
}
static func is_plan(id:String)->bool:
	for row in PLANS.values():
		if row.id==id:return true
	return false
static func choice_for(definition:Dictionary)->Dictionary:
	var plan:Dictionary=PLANS.get(definition.get("id",""),{})
	if plan.is_empty() or definition.get("era")!=plan.era or definition.get("role")!=plan.role or not definition.get("stages") is Array or definition.stages.size()<=int(plan.stage_index):return {}
	var stage:Variant=definition.stages[int(plan.stage_index)]
	if not stage is Dictionary or stage.get("name")!=plan.stage_name or stage.get("labor_hours")!=plan.labor_hours or not stage.get("materials") is Dictionary or stage.materials.size()!=plan.original.size():return {}
	for res in plan.original:
		var value:Variant=stage.materials.get(res)
		if typeof(value) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(float(value)) or float(value)!=float(plan.original[res]):return {}
	return plan.duplicate(true)
