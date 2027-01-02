extends SceneTree
const Construction=preload("res://game/scripts/building_construction.gd")
const Production=preload("res://production_engine.gd")
const Catalog=preload("res://production_catalog.gd")
const Storage=preload("res://game/scripts/local_basket_storage.gd")
const Buildings=preload("res://game/scripts/city_storage_catalog.gd")

class FixtureWorld:
	extends RefCounted
	var world_seed:=2201
	var radius:=892062058.076
	func assess_site(_lat:float,_lon:float,_footprint:float,_day:int)->Dictionary:
		return {"result":"suitable","slope_degrees":0.0,"submerged":false,"soil":"loam","water_distance_m":100.0,"landform":"plain","hazards":[]}
	func sample(_lat:float,_lon:float,_day:int)->Dictionary:
		return {"height":10.0,"water":"none","soil_moisture":0.4,"biome":4,"climate":{}}
	func distance_m(a:float,b:float,c:float,d:float)->float:return sqrt(pow(a-c,2)+pow(b-d,2))*radius
	func local_xy(lat:float,lon:float)->Array:return [lon*radius,-lat*radius]

var checks:=0
var errors:=0
func ck(ok:bool,label:String)->void:
	checks+=1
	if not ok:errors+=1;printerr("FAIL "+label)
func _initialize()->void:call_deferred("run")
func step(owner,target:int,budget:int)->bool:
	for i in range(100000):
		var r:Dictionary=owner.advance_calendar(target,budget)
		if not r.ok:return false
		if not r.pending:return true
	return false
func deposit(owner,id:String,res:String,n:int,lat:float,serial:int)->Dictionary:
	return owner.transfer_local_cache({"api":1,"action":"cache_deposit","instance_id":id,"resource_id":res,"units":n,"serial":serial},lat,0,owner.current_day())
func retrieve(owner,id:String,lot:String,lat:float)->Dictionary:
	return owner.transfer_local_cache({"api":1,"action":"cache_retrieve","instance_id":id,"lot_id":lot},lat,0,owner.current_day())
func run()->void:
	var base:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://game/data/building_definitions.json"))
	var definitions:=Buildings.expand(base)
	ck(definitions.records.size()==base.records.size()+1 and definitions.compatible_prefix_counts.back()==base.records.size(),"append-only warehouse catalog")
	var catalog=Catalog.new()
	var stock=Production.new(catalog);var world:=FixtureWorld.new();var owner=Construction.new()
	ck(owner.configure(world,stock,definitions,0,16),"actual storage definitions configure")
	if not catalog.valid or owner.definition(Buildings.ID).is_empty():quit(1);return
	var altered:=definitions.duplicate(true);altered.records[-1].capacity=123456
	var bogus=Construction.new();ck(not bogus.configure(world,stock,altered,0,16),"warehouse definition forgery rejected")
	var techs:Array=["stone_tools","wood.basic","masonry","fired_ceramics","woven_fiber"]
	var ids:Array=[];var points:Array=[]
	for index in Buildings.IDS.size():
		var id:String=Buildings.IDS[index]
		var def:Dictionary=owner.definition(id)
		for stage in def.stages:
			for res in stage.materials:
				ck(stock.credit_external(res,int(stage.materials[res]),"fixture:build:"+str(checks)+":"+res),"owned construction resource")
		var point:=.0001*index
		var result:Dictionary=owner.place(id,point,0,0,techs,false,"Classical")
		ck(result.ok,"placed "+id+" "+str(result.get("reason")))
		if not result.ok:quit(1);return
		ids.append(result.instance.id);points.append(point)
		ck(not deposit(owner,result.instance.id,"acorn",1,point,1).ok,"unfinished store blocked")
		ck(owner.set_crew(result.instance.id,3).ok,"finite workforce assigned")
	ck(step(owner,110,400),"paid calendar construction")
	for index in ids.size():
		ck(owner.is_operational(ids[index]),"complete store "+str(index))
		var view:Dictionary=owner.local_cache_view(ids[index],points[index],0,110)
		ck(view.ready and view.capacity==Storage.capacity_for(Buildings.IDS[index]),"matching actual capacity")
	ck(stock.credit_external("acorn",10000,"fixture:food"),"owned dry food")
	ck(stock.credit_external("river_pebble",6000,"fixture:stone"),"owned stone")
	ck(stock.credit_external("deer_meat",10,"fixture:perishables"),"owned fresh food")
	ck(stock.credit_external("crude_oil",1,"fixture:oil"),"owned liquid fuel")
	ck(stock.credit_external("einkorn_wheat_grain",10000,"fixture:grain"),"owned grains")
	var results:Array=[]
	var seq:=1
	for index in range(ids.size()):
		var rid:String="river_pebble" if index==4 else "acorn" if index<2 else "einkorn_wheat_grain"
		var qty:int=Storage.lot_limit_for(Buildings.IDS[index]);var n:int=stock.available(rid)
		var res:=deposit(owner,ids[index],rid,qty,points[index],seq);results.append(res)
		ck(res.ok and stock.available(rid)==n-qty,"actual single ledger debit "+str(index))
		if not res.ok:quit(1);return
		ck(stock.reservation(res.receipt).status=="reserved","owned lot in escrow")
		ck(not deposit(owner,ids[index],rid,1,points[index],seq).ok,"stale deposit rejected")
		seq+=1
	ck(not deposit(owner,ids[2],"river_pebble",1,points[2],seq).ok,"granary rejects stone")
	ck(not deposit(owner,ids[4],"deer_meat",1,points[4],seq).ok,"warehouse rejects perishable meat")
	ck(not deposit(owner,ids[4],"crude_oil",1,points[4],seq).ok,"warehouse rejects liquid fuel")
	ck(not deposit(owner,ids[3],"acorn",1,points[2],seq).ok,"distance guard")
	ck(not deposit(owner,ids[3],"acorn",251,points[3],seq).ok,"tier lot limit")
	for i in range(5):
		var view:Dictionary=owner.local_cache_view(ids[i],points[i],0,110)
		ck(view.lots.size()==1 and view.used==Storage.lot_limit_for(Buildings.IDS[i]),"local lot visible and exact")
		ck(owner.open_storage_groups(ids[i]).is_empty(),"Closed store custody does not project exterior pallets")
	# Fill remaining basket and jar exactly, then reject overfill.
	for units in [10,5]:
		ck(deposit(owner,ids[0],"acorn",units,points[0],seq).ok,"fill small cache");seq+=1
	ck(not deposit(owner,ids[0],"acorn",1,points[0],seq).ok,"basket overfill prevented")
	for n in 3:
		ck(deposit(owner,ids[1],"acorn",50,points[1],seq).ok,"fill jar store");seq+=1
	ck(not deposit(owner,ids[1],"acorn",1,points[1],seq).ok,"storehouse overfill prevented")
	var needs:Dictionary=owner.settlement_needs_snapshot()
	ck(needs.ok and needs.cache_count==5 and needs.cache_full==2,"all real storage shown in settlement needs")
	var inventory:Dictionary=stock.snapshot()
	var state:Dictionary=owner.snapshot()
	var newstock=Production.new(catalog);var restored=Construction.new()
	ck(newstock.restore(JSON.parse_string(JSON.stringify(inventory))) and restored.configure(world,newstock,definitions,0,16) and restored.restore(JSON.parse_string(JSON.stringify(state))),"all storage restored from single ledger")
	if restored.local_cache_view(ids[4],points[4],0,110).is_empty():quit(1);return
	ck(restored.local_cache_view(ids[4],points[4],0,110).used==500,"warehouse lot restored")
	ck(not retrieve(restored,ids[4],results[2].receipt,points[4]).ok,"cannot retrieve foreign lot")
	var before:int=newstock.available("river_pebble")
	ck(retrieve(restored,ids[4],results[4].receipt,points[4]).ok and newstock.available("river_pebble")==before+500,"retrieve exact warehouse lot")
	ck(not retrieve(restored,ids[4],results[4].receipt,points[4]).ok,"double retrieval blocked")
	ck(not restored.demolish(ids[4],[]).ok,"stateful storage cannot be demolished")
	ck(newstock.audit().valid and stock.audit().valid,"actual production conservation")
	var mesh:=Buildings.mesh(Buildings.ID)
	ck(mesh!=null and mesh.get_aabb().size.x<=15.01 and mesh.get_aabb().size.z<=13.11,"bounded procedural exterior")
	print("CITY_STORAGE_QA checks=%d failures=%d sites=%d"%[checks,errors,ids.size()]);quit(1 if errors else 0)
