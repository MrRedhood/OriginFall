extends RefCounted
## Seven explicitly authored alternative footing recipes. No global
## material-equivalence table, substitution or new canonical building ID.
## All quantities are abstract game stock. Existing art and labor unchanged.
const STANDARD="standard"
const POLICY="early_cobble_anchors_v1"
const Adobe=preload("res://game/scripts/city_adobe_material_plans.gd")
const ADOBE_POLICY=Adobe.POLICY
const PLANS={
	"BLD-000001":{
		"id":"cobble_lean_to_weights","name":"Lean-to weights • cobble",
		"detail":"Use 8 cobble units instead of 6 river pebbles for the first stage.",
		"era":"Stone Age","role":"shelter","stage_name":"Ground anchors","labor_hours":6,
		"original":{"river_pebble":6},
		"chosen":{"cobble":8}
	},
	"BLD-000004":{
		"id":"cobble_dome_base","name":"Dome base • cobble",
		"detail":"Use 5 cobble units instead of 4 river pebbles for the first stage.",
		"era":"Stone Age","role":"shelter","stage_name":"Site","labor_hours":8,
		"original":{"river_pebble":4},
		"chosen":{"cobble":5}
	},
	"BLD-000116":{
		"id":"cobble_herb_footing","name":"Drying house footing • cobble",
		"detail":"Use 4 cobble units instead of 3 river pebbles for the first stage.",
		"era":"Stone Age","role":"processing","stage_name":"Foundation","labor_hours":20,
		"original":{"river_pebble":3},
		"chosen":{"cobble":4}
	},
	"BLD-000132":{
		"id":"cobble_timber_stand","name":"Timber stand • cobble",
		"detail":"Use 6 cobble units instead of 5 river pebbles for the first stage. Keep all 20 oak logs for the stand.",
		"era":"Stone Age","role":"processing","stage_name":"Stand","labor_hours":40,
		"original":{"oak_log":20,"river_pebble":5},
		"chosen":{"oak_log":20,"cobble":6}
	},
	"BLD-000133":{
		"id":"cobble_yard_base","name":"Splitting yard base • cobble",
		"detail":"Use 4 cobble units instead of 3 river pebbles for the first stage.",
		"era":"Stone Age","role":"processing","stage_name":"Ground","labor_hours":20,
		"original":{"river_pebble":3},
		"chosen":{"cobble":4}
	},
	"BLD-000021":{
		"id":"cobble_anchors","name":"Local cobble anchors",
		"detail":"Use three owned cobble units for anchor weights, instead of two river-pebble units. The same eight structural branches and remaining woven stages are required.",
		"era":"Stone Age","role":"storage","stage_name":"Stand and anchors","labor_hours":16,
		"original":{"oak_branch":8,"river_pebble":2},
		"chosen":{"oak_branch":8,"cobble":3}
	},
	"BLD-000118":{
		"id":"cobble_foundation","name":"Local cobble foundation",
		"detail":"Use five owned cobble units for this foundation instead of four river-pebble units. The same frame and roof stages are required.",
		"era":"Stone Age","role":"processing","stage_name":"Foundation","labor_hours":30,
		"original":{"river_pebble":4},
		"chosen":{"cobble":5}
	}
}
static func _matches_materials(actual:Variant,expected:Dictionary)->bool:
	if not actual is Dictionary or actual.size()!=expected.size():return false
	for id in expected:
		var value:Variant=actual.get(id)
		if not (value is int or value is float) or not is_finite(float(value)) or float(value)!=float(expected[id]):return false
	return true

static func choice_for(definition:Dictionary)->Dictionary:
	var plan:Dictionary=PLANS.get(definition.get("id",""),{})
	if plan.is_empty():return Adobe.choice_for(definition)
	if definition.get("era")!=plan.era or definition.get("role")!=plan.role or not definition.get("stages") is Array or definition.stages.is_empty():return {}
	var stage:Variant=definition.stages[0]
	if not stage is Dictionary or stage.get("name")!=plan.stage_name or stage.get("labor_hours")!=plan.labor_hours or not _matches_materials(stage.get("materials"),plan.original):return {}
	return plan

static func is_adobe(plan_id:String)->bool:return Adobe.is_plan(plan_id)
static func required_tech(definition:Dictionary,plan_id:String)->String:return str(choice_for(definition).get("required_tech","")) if Adobe.is_plan(plan_id) else ""
static func valid(definition:Dictionary,plan_id:String)->bool:
	return not definition.is_empty() and (plan_id==STANDARD or (not plan_id.is_empty() and choice_for(definition).get("id","")==plan_id))

static func requirements(definition:Dictionary,plan_id:String,index:int)->Dictionary:
	if not valid(definition,plan_id) or index<0 or index>=definition.stages.size():return {}
	if plan_id!=STANDARD:
		var choice:=choice_for(definition)
		if index==int(choice.get("stage_index",0)):return choice.chosen
	return definition.stages[index].materials

static func details(definition:Dictionary,plan_id:String)->Dictionary:
	if not valid(definition,plan_id):return {}
	var stages:Array=[]
	for i in definition.stages.size():
		var stage:Dictionary=definition.stages[i].duplicate(true)
		stage["materials"]=requirements(definition,plan_id,i).duplicate(true)
		stages.append(stage)
	var plan:Dictionary=choice_for(definition) if plan_id!=STANDARD else {}
	var detail:={"id":plan_id,"name":str(plan.get("name","Original materials")),"detail":str(plan.get("detail","Use the original authored material requirements.")),"stages":stages}
	if plan.has("required_tech"):detail["required_tech"]=plan.required_tech
	return detail

static func options(definition:Dictionary)->Array[Dictionary]:
	if definition.is_empty():return []
	var rows:Array[Dictionary]=[details(definition,STANDARD)]
	var plan:=choice_for(definition)
	if not plan.is_empty():rows.append(details(definition,str(plan.id)))
	return rows
