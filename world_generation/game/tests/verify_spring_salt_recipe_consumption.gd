extends SceneTree
## Real source receipts feed two existing paid construction/recipe owners.
## Only the unrelated building materials and crop/fuel inputs are explicitly
## labeled finite QA scenario stock; spring water and halite are never seeded.
const World=preload("res://game/scripts/virtual_world.gd")
const Loose=preload("res://game/scripts/loose_sources.gd")
const Session=preload("res://game/scripts/independent_session.gd")
const Ecology=preload("res://game/scripts/animal_ecology.gd")
const Plants=preload("res://plant_ecology.gd")
const Binding=preload("res://game/scripts/gather_binding_catalog.gd")
const Construction=preload("res://game/scripts/building_construction.gd")
var checks:=0
var failures:=0
func ck(ok:bool,label:String)->bool:
	checks+=1
	if not ok:failures+=1;printerr("FAIL: ",label)
	return ok
func _initialize()->void:call_deferred("run")

func _place(w,owner,definition:String,anchor:Dictionary,techs:Array,workers:int)->String:
	for ring in range(20,161,12):
		for i in 16:
			var angle:=float(i)*TAU/16.0
			var p:Array=w.geodesic(anchor.lat,anchor.lon,float(ring)*cos(angle),float(ring)*sin(angle))
			var q:Dictionary=owner.assess(definition,p[0],p[1],0,techs,"Neolithic")
			if not q.get("ok",false) or q.get("result")=="prohibited":continue
			var built:Dictionary=owner.place(definition,p[0],p[1],0,techs,true,"Neolithic")
			if not built.ok:continue
			if not owner.set_crew(built.instance.id,workers).ok:return ""
			return built.instance.id
	return ""

func run()->void:
	var w:=World.new();var e:=Ecology.new();var s:=Session.new()
	if not ck(w.configure_virtual(20261230,1500000,7,Binding.LATEST_REVISION) and s.configure(w) and e.initialize(w,Plants.new(w.world_seed),null,false) and s.ensure_gathering(e),"Actual seeded independent source authority"):quit(1);return
	var spring:=Loose.geographic_source(w,43806182,87563906)
	var salt:=Loose.geographic_source(w,43785556,87574333)
	if not ck(spring.get("resource_id")=="spring_water" and salt.get("resource_id")=="halite" and s.production.available("spring_water")==0 and s.production.available("halite")==0,"Exact genuine source identities; no initial stock"):quit(1);return
	var water_receipt:=s.gather_loose(spring.id,spring.lat,spring.lon,0)
	var salt_receipt:=s.gather_loose(salt.id,salt.lat,salt.lon,0)
	if not ck(water_receipt.ok and water_receipt.units==10 and salt_receipt.ok and salt_receipt.units==3,"Real stock collection through independent session"):quit(1);return
	var stock=s.production
	var owner:=Construction.new()
	if not ck(owner.configure(w,stock,s.definitions,0,16),"Actual independent construction definitions; same finite stock ledger"):quit(1);return
	var techs:Array=Session.TECHS.duplicate()
	for token in ["stone_tools","fired_ceramics","food.hearth","food.ferment"]:
		if token not in techs:techs.append(token)
	for id in ["BLD-000031","BLD-000077"]:
		var d:Dictionary=owner.definition(id)
		if not ck(not d.is_empty(),"Exact playable existing station "+id):quit(1);return
		for stage in d.stages:
			for input in stage.materials:
				if not ck(stock.credit_external(input,int(stage.materials[input]),"fixture:source-chain-build:"+id+":"+str(checks)+":"+input),"Finite explicitly labeled unrelated construction material"):quit(1);return
	for id in ["bread_wheat","dry_firewood","cabbage"]:
		var quantity:int={"bread_wheat":6,"dry_firewood":2,"cabbage":8}[id]
		ck(stock.credit_external(id,quantity,"fixture:source-chain-input:"+id),"Finite explicitly labeled non-source recipe input "+id)
	var hearth:=_place(w,owner,"BLD-000031",spring,techs,8)
	var ferment:=_place(w,owner,"BLD-000077",spring,techs,8)
	if not ck(not hearth.is_empty() and not ferment.is_empty(),"Actual paid distinct site footprints"):quit(1);return
	ck(not owner.start_recipe(hearth,"porridge_bread_wheat",techs,"Neolithic",1).ok and not owner.start_recipe(ferment,"preserve_cabbage",techs,"Neolithic",1).ok,"Incomplete construction cannot consume or produce")
	var built_day:=0
	for day in range(1,8):
		for i in 1000:
			var r:Dictionary=owner.advance_budget(day,64)
			if not r.ok:printerr("Construction advance ",r);quit(1);return
			if not r.pending:break
		if owner.is_operational(hearth) and owner.is_operational(ferment):built_day=day;break
	if not ck(built_day>0,"Both existing structures really paid and complete"):quit(1);return
	ck(stock.available("spring_water")==10 and stock.available("halite")==3,"Same exact genuine gathered roots still owned")
	ck(not owner.start_recipe(hearth,"preserve_cabbage",techs,"Neolithic",1).ok,"Wrong station does not spend real inputs")
	ck(not owner.start_recipe(ferment,"preserve_cabbage",techs,"Neolithic",1).ok and stock.available("spring_water")==10 and stock.available("halite")==3,"Missing actual preserve technology still blocks genuine materials")
	techs.append("food.preserve")
	var porridge:Dictionary=owner.start_recipe(hearth,"porridge_bread_wheat",techs,"Neolithic",1)
	var preserve:Dictionary=owner.start_recipe(ferment,"preserve_cabbage",techs,"Neolithic",1)
	if not ck(porridge.ok and preserve.ok,"Actual recipe owner accepts exact spring and salt chain with finite verified inputs"):printerr(porridge,preserve);quit(1);return
	ck(stock.available("spring_water")==3 and stock.available("halite")==2 and stock.available("grain_porridge")==0 and stock.available("pickled_vegetables")==0,"Actual escrow: 7 spring units and 1 halite consumed, no instant outputs")
	var complete:=false
	var target:int=stock.clock+72
	for i in 10000:
		var r:Dictionary=stock.advance_budget(target,64)
		if r.complete:complete=true;break
	ck(complete and stock.job(porridge.job_id).status=="completed" and stock.job(preserve.job_id).status=="completed","Actual elapsed production completes both jobs")
	ck(stock.available("grain_porridge")==10 and stock.available("pickled_vegetables")==9 and stock.audit().valid,"Exact actual outputs: 10 porridge and 9 preserved vegetables")
	var external:Dictionary=stock.snapshot().external
	var witnessed:=0
	for receipt in external:
		if external[receipt].resource in ["spring_water","halite"]:
			ck(str(receipt).begins_with("loose:"),"Only actual loose source receipt owns root input")
			witnessed+=1
	ck(witnessed==2,"Exactly two genuine root acquisition receipts")
	print("SPRING_SALT_RECIPE_QA checks=",checks," failures=",failures," porridge=",stock.available("grain_porridge")," pickled_vegetables=",stock.available("pickled_vegetables")," spring_spent=7 halite_spent=1 buildings_completed_day=",built_day," tier=",ProjectSettings.get_setting("application/config/v1_content_tier","legacy"))
	s.close_site_clearance();quit(1 if failures else 0)
