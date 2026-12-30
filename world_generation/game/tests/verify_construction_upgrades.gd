extends SceneTree
const Construction=preload("res://game/scripts/building_construction.gd")
const Production=preload("res://production_engine.gd")
const Catalog=preload("res://production_catalog.gd")
const Training=preload("res://game/scripts/city_training_buildings.gd")
const Policy=preload("res://game/scripts/city_construction_upgrades.gd")
class FixtureWorld:
	extends RefCounted
	var world_seed:=763
	var radius:=892062058.076
	func assess_site(_lat:float,_lon:float,_footprint:float,_day:int)->Dictionary:
		return {"result":"suitable","slope_degrees":0.0,"submerged":false,"soil":"loam","water_distance_m":100.0,"landform":"plain","hazards":[]}
	func sample(_lat:float,_lon:float,_day:int)->Dictionary:
		return {"height":10.0,"water":"none","soil_moisture":0.4,"biome":4,"climate":{}}
	func distance_m(a:float,b:float,c:float,d:float)->float:return sqrt(pow(a-c,2)+pow(b-d,2))*radius
var errors:=0
var checks:=0
func check(ok:bool,label:String)->void:
	checks+=1
	if not ok:errors+=1;printerr("FAIL "+label)
func advance(c,target:int,budget:int)->void:
	for i in 10000:
		var step:Dictionary=c.advance_budget(target,budget)
		if not step.ok:check(false,"advance valid");return
		if not step.pending:return
	check(false,"bounded advance completes")
func _initialize()->void:call_deferred("run")
func run()->void:
	var defs:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://game/data/building_definitions.json"))
	var world:=FixtureWorld.new()
	var catalog=Catalog.new()
	var stock=Production.new(catalog)
	var c=Construction.new()
	check(c.configure(world,stock,defs,0,3),"configured")
	var id:="BLD-000132"
	var techs:Array=["stone_tools","wood.basic","wood.drying",Policy.ORGANIZATION,Policy.MECHANIZATION,Policy.ADVANCED_EFFICIENCY]
	var base:Dictionary=c.definition(id)
	var effective:Dictionary=c.upgraded_placement_definition(id,0,0,techs,"cobble_timber_stand")
	check(effective.construction_efficiency.speed_pct==20 and effective.construction_efficiency.material_pct==10,"bounded speed / 10% material")
	check(c.construction_upgrade_effects([Policy.ORGANIZATION]).speed_pct==0,"no training building no specialist")
	check(Policy.speed([Policy.ORGANIZATION,Policy.MECHANIZATION],true)==20,"cap including qualified professional")
	check(effective.stages[0].materials.oak_log==18 and effective.stages[0].materials.cobble==6,"real alternative material, rounded up")
	for stage in effective.stages:
		for r in stage.materials:
			check(stock.credit_external(r,int(stage.materials[r])*2,"fixture:"+str(checks)+":"+r),"fixture stock")
	var a:Dictionary=c.place(id,0.0,0.0,0,techs,false,"Stone Age",0,"cobble_timber_stand")
	check(a.ok,"research-enabled placement "+str(a))
	if not a.ok:quit(1);return
	var placed:String=a.instance.id
	advance(c,1,1)
	check(c.get_instance(placed).stage_labor==9 and c.get_instance(placed).labor_remainder==60,"exact fractional 20% rate")
	check(stock.reservation("build:"+placed+":stage:0").requirements.oak_log==18,"actual material reservation discounted")
	var replay=Production.new(catalog)
	check(replay.restore(JSON.parse_string(JSON.stringify(stock.snapshot()))),"paired stock restored")
	var c2=Construction.new()
	check(c2.configure(world,replay,defs,0,3),"replay configured")
	check(c2.restore(JSON.parse_string(JSON.stringify(c.snapshot()))),"upgraded stage plus remainder roundtrip")
	advance(c,2,1);advance(c2,2,1000)
	check(c.get_instance(placed).stage_labor==19 and c.get_instance(placed).labor_remainder==20,"fractional accumulation real")
	check(c.get_instance(placed)==c2.get_instance(placed),"budget-independent progression")
	advance(c,40,100)
	check(c.is_operational(placed),"actual construction complete")
	var zero:Dictionary=c.demolition_quote(placed,[])
	check(zero.ok and zero.resources.is_empty(),"starter no refund")
	for pair in [[Policy.SALVAGE,20],[Policy.RECOVERY,35],[Policy.RECYCLING,50]]:
		var quote:Dictionary=c.demolition_quote(placed,[pair[0]])
		check(quote.ok and quote.refund_pct==pair[1],"researched salvage rate %s"%pair[1])
	var before:Dictionary=stock.inventory_snapshot()
	var q:Dictionary=c.demolition_quote(placed,[Policy.RECYCLING])
	var demolished:Dictionary=c.demolish(placed,[Policy.RECYCLING])
	check(demolished.ok and not c.is_operational(placed) and c.instance_count()==0,"demolition removes functional footprint")
	for res in q.resources:check(stock.available(res)==int(before.get(res,0))+int(q.resources[res]),"exact credited salvage "+res)
	check(not c.demolish(placed,[Policy.RECYCLING]).ok and stock.audit().valid,"duplicate blocked and audited")
	check(c.expected_demolition_external_ids().size()==q.resources.size(),"cross-owner exact receipt IDs")
	var re=Production.new(catalog)
	check(re.restore(JSON.parse_string(JSON.stringify(stock.snapshot()))),"demolition stock restore")
	var c3=Construction.new();check(c3.configure(world,re,defs,0,3),"demolition reconfigure")
	check(c3.restore(JSON.parse_string(JSON.stringify(c.snapshot()))),"demolition state restore")
	var bad:Dictionary=c.snapshot()
	bad.buildings[0].demolition.resources.clear()
	check(not c3.restore(bad),"tampered refund rejected")
	var next:Dictionary=c.place(id,0,0,40,["stone_tools"])
	check(next.ok,"demolished footprint reusable")
	if next.ok:
		for stage in base.stages:
			for res in stage.materials:check(stock.credit_external(res,int(stage.materials[res]),"fixture:"+str(checks)+":"+res),"second fixture stock")
		advance(c,90,100)
		var no_refund_before:Dictionary=stock.inventory_snapshot()
		check(c.demolish(next.instance.id,[]).ok and stock.inventory_snapshot()==no_refund_before,"actual zero-refund starter demolition")
		check(stock.audit().valid,"zero-refund conservation")
	var ts=Production.new(catalog)
	var training=Construction.new()
	var expanded:=Training.expand(defs)
	check(training.configure(world,ts,expanded,0,3),"actual training catalog validated")
	var professional:Array=["stone_tools","wood.basic",Policy.ORGANIZATION]
	var tr:Dictionary=training.definition("BLD-000864")
	for stage in tr.stages:
		for r in stage.materials:check(ts.credit_external(r,int(stage.materials[r]),"fixture:"+str(checks)+":"+r),"training finite inputs")
	var site:Dictionary=training.place(tr.id,0,0,0,professional,false,"Neolithic")
	check(site.ok,"actual carpentry training project")
	if site.ok:
		check(training.construction_upgrade_effects(professional).speed_pct==0,"unfinished training grants no bonus")
		advance(training,30,100)
		check(training.is_operational(site.instance.id),"training completed with paid work")
		check(training.construction_upgrade_effects(professional).speed_pct==5,"operational school grants specialist bonus")
		check(not training.demolish(site.instance.id,professional).ok,"training cannot be demolished while history relies on it")
		var other:Dictionary=training.place("BLD-000001",.0001,0,30,professional)
		check(other.ok and other.instance.construction_upgrade.speed_pct==5 and other.instance.construction_upgrade.training_source==site.instance.id,"new project's specialist origin proven")
		var saved_training:Dictionary=training.snapshot()
		var tc=Construction.new()
		check(tc.configure(world,ts,expanded,0,3) and tc.restore(JSON.parse_string(JSON.stringify(saved_training))),"training source roundtrip")
		if other.ok:
			saved_training.buildings[1].construction_upgrade.training_source="BUILD-00999999"
			check(not tc.restore(saved_training),"nonexistent training source rejected")
	print("CONSTRUCTION_UPGRADES_QA checks=%d failures=%d"%[checks,errors])
	quit(1 if errors else 0)
