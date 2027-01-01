extends RefCounted
## Three existing canonical hand-fired game recipes explicitly account for
## finite fuel, feedstock, loss, time and labor. No generic heat capability
## or new kiln engineering claim; other blocked routes remain.
const Metallurgy=preload("res://game/scripts/city_paid_metallurgy.gd")
const BLOCKER:="Process fuel and kiln operation are not yet simulated"
const SPECS:={"BLD-000262":["ceramic_pipe","ceramic_pipe",6],"BLD-000282":["roof_tile","roof_tile",5]}

static func accepts(definition:Dictionary,recipe:Dictionary,enabled:bool)->bool:
	if Metallurgy.accepts(definition,recipe,enabled):return true
	var id:=str(definition.get("id",""))
	if not enabled or not SPECS.has(id) or definition.get("role")!="processing" or definition.get("operation_blockers",[])!=[BLOCKER]:return false
	var spec:Array=SPECS[id]
	var clay:="alluvial_clay"
	if id=="BLD-000262" and recipe.get("id")=="brick_from_ball_clay":
		spec=["brick_from_ball_clay","fired_brick",5]
		clay="ball_clay"
	var inputs:Dictionary=recipe.get("inputs",{})
	var outputs:Dictionary=recipe.get("outputs",{})
	return recipe.get("id")==spec[0] and recipe.get("workstation")==id and inputs.size()==2 and inputs.get(clay,0)==10 and inputs.get("dry_firewood",0)==2 and outputs.size()==1 and outputs.get(spec[1],0)==8 and int(recipe.get("loss_units",0))==4 and recipe.get("era")=="Neolithic" and recipe.get("tech")=="ceramic.basic" and int(recipe.get("min_hours",0))==12 and int(recipe.get("labor_hours",0))==int(spec[2]) and int(recipe.get("max_workers",0))==2
