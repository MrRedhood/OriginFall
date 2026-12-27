extends SceneTree
const World=preload("res://planet_world.gd")
const Ecology=preload("res://game/scripts/animal_ecology.gd")
const Plants=preload("res://plant_ecology.gd")
const Catalog=preload("res://production_catalog.gd")
const Stock=preload("res://production_engine.gd")
const Gather=preload("res://game/scripts/natural_gathering.gd")
const Loose=preload("res://game/scripts/loose_sources.gd")
var failures:=0
func ck(v:bool,msg:String)->void:
	if not v:failures+=1;push_error(msg)
func _initialize()->void:call_deferred("run")
func get_real_plant(w,row:int,col:int)->Dictionary:
	var d:float=16.0/w.RADIUS_M
	var center_lat:float=-PI/2+(row+.5)*d
	var columns:=maxi(1,roundi(TAU*w.RADIUS_M*cos(center_lat)/16.0))
	var lat:float=-PI/2+(row+.15+.7*w.plant_noise(row,col,0,31))*d
	var lon:float=(col+.15+.7*w.plant_noise(row,col,0,32))*TAU/columns-PI
	var view=w.render_snapshot();view.set_anchor(lat,lon)
	var target:="PLANT:%s:%d:%d"%[w.world_seed,row,col]
	for z in range(-1,1):
		for x in range(-1,1):
			for item in view.natural_instances(Vector2i(x,z),180):
				if item.id==target:return item
	return {}
func make_owner(w,catalog,apple,oak)->Dictionary:
	var p=Plants.new(w.world_seed);var e=Ecology.new();e.initialize(w,p,null,true)
	var s=Stock.new(catalog);var g=Gather.new(e,s);var l=Loose.new(e,s)
	ck(g.register_candidate(apple,apple.lat,apple.lon,true) and g.register_candidate(oak,oak.lat,oak.lon,true),"Actual initial sources")
	return {"ecology":e,"plants":p,"production":s,"gather":g,"loose":l}
func copy_owner(w,catalog,old:Dictionary)->Dictionary:
	var p=Plants.new(w.world_seed);var e=Ecology.new();e.initialize(w,p,null,true)
	var s=Stock.new(catalog)
	ck(e.restore(JSON.parse_string(JSON.stringify(old.ecology.snapshot(),"",true,true))) and s.restore(JSON.parse_string(JSON.stringify(old.production.snapshot(),"",true,true))),"Calendar save owners")
	var g=Gather.new(e,s);var l=Loose.new(e,s)
	ck(g.restore(JSON.parse_string(JSON.stringify(old.gather.snapshot(),"",true,true))) and l.restore(JSON.parse_string(JSON.stringify(old.loose.snapshot(),"",true,true))),"Calendar save receipts")
	return {"ecology":e,"plants":p,"production":s,"gather":g,"loose":l}
func advance(owner:Dictionary,day:int,budget:int)->void:
	while int(owner.ecology.tick)/int(owner.ecology.DAY_TICKS)<day:owner.ecology.advance_days(day,budget)
	while not owner.loose.advance_budget(day,budget).complete:pass
	while not owner.production.advance_budget(day*24,budget).complete:pass
func gather_plant(owner:Dictionary,source:Dictionary,kind:String,key:String)->void:
	var q:Dictionary=owner.gather.quote(source.id,kind,source.lat,source.lon,"Stone Age",true)
	if q.ready:
		var count:int=q.available if q.whole else mini(5,int(q.available))
		var r:Dictionary=owner.gather.gather({"api":1,"action":"gather_plant","source_id":source.id,"kind":kind,"quantity":count,"request_id":key},source.lat,source.lon,"Stone Age",true)
		ck(r.ok and int(r.units)==count,"Calendar actual plant receipt "+key)
func gather_surface(owner:Dictionary,source:Dictionary,key:String)->void:
	var q:Dictionary=owner.loose.quote(source.id,source.lat,source.lon,"Stone Age",true)
	if q.ready:
		var count:=mini(4,int(q.available))
		var r:Dictionary=owner.loose.gather({"api":1,"action":"gather_loose","source_id":source.id,"quantity":count,"request_id":key},source.lat,source.lon,"Stone Age",true)
		ck(r.ok and r.units==count,"Calendar actual loose receipt "+key)
func daily(owner:Dictionary,apple:Dictionary,oak:Dictionary,litter:Dictionary,water:Dictionary,day:int,budget:int)->void:
	advance(owner,day,budget)
	if day%30==0:gather_plant(owner,apple,"edible","fruit:"+str(day))
	if day%7==0:gather_surface(owner,litter,"litter:"+str(day))
	if day%11==0:gather_surface(owner,water,"water:"+str(day))
	if day==30:gather_plant(owner,oak,"wood","oak:cut")
	if day==31:
		ck(owner.production.start("split_oak_log","fuel:split","BLD-000133",["wood.basic"],2,"Stone Age","fixture:wood-shelter"),"Calendar fuel conversion")
	if day==33:
		ck(owner.production.start("split_oak_log","fuel:split2","BLD-000133",["wood.basic"],2,"Stone Age","fixture:wood-shelter"),"Calendar second log conversion")
	if day==35:
		ck(owner.production.start("dry_firewood","fuel:dry","BLD-000132",["wood.drying"],2,"Stone Age","fixture:dry-shelter"),"Calendar material chain")
	ck(owner.production.audit().valid,"Calendar stock reconciliation at day "+str(day))
func run()->void:
	var w=World.new();print("LONG_CALENDAR atlas")
	if not w.load_atlas():quit(1);return
	var c=Catalog.new();var apple=get_real_plant(w,50718072,40507731);var oak=get_real_plant(w,50718072,40507732)
	if apple.is_empty() or oak.is_empty():quit(1);return
	var a=make_owner(w,c,apple,oak);var b=make_owner(w,c,apple,oak)
	var litter:Dictionary=a.loose._branch_definition(oak.id,"oak_branch",a.ecology.plant_locations)
	var water:Dictionary={}
	for river in w.features.rivers:
		for cell in river.path:
			var pt:Array=w.center(Vector2i(cell%World.WIDTH,cell/World.WIDTH));var ix:Array=a.loose._site_indices(pt[0],pt[1]);var d:Dictionary=a.loose._site_definition(ix[0],ix[1])
			if d.get("kind","")=="water" and a.loose._water_open(d,0):water=d;break
		if not water.is_empty():break
	if litter.is_empty() or water.is_empty():quit(1);return
	var begin:=Time.get_ticks_usec()
	for day in range(1,366):
		daily(a,apple,oak,litter,water,day,1);daily(b,apple,oak,litter,water,day,64)
		if day in [30,180,365]:
			var same_ecology:bool=a.ecology.state_hash()==b.ecology.state_hash()
			var same_prod:bool=a.production.snapshot()==b.production.snapshot()
			var same_loose:bool=a.loose.snapshot()==b.loose.snapshot()
			var same_gather:bool=a.gather.snapshot()==b.gather.snapshot()
			if not (same_ecology and same_prod and same_loose and same_gather):
				print("day ",day," same ecology ",same_ecology," prod ",same_prod," loose ",same_loose," gather ",same_gather)
				for source in a.plants.plants:
					if a.plants.view(source)!=b.plants.view(source):print("plant difference ",source," left ",a.plants.view(source)," right ",b.plants.view(source))
				if not same_ecology:
					var sa:Dictionary=a.ecology.snapshot();var sb:Dictionary=b.ecology.snapshot()
					for k in sa:
						if sa[k]!=sb[k]:print("ecology field difference ",k)
				if not same_loose:print("loose definition comparison ",a.loose.sites," / ",b.loose.sites)
			ck(same_ecology and same_prod and same_loose and same_gather,"Calendar deterministic equality day "+str(day))
		if day in [90,180,270]:b=copy_owner(w,c,b)
	ck(a.production.available("oak_log")==220 and a.production.available("dry_firewood")==7 and a.production.available("green_firewood")==6,"Exact oak to fuel ledger")
	ck(a.plants.view(oak.id).stage in ["seed","seedling"] and a.plants.view(oak.id).wood==0,"Felled oak does not regain mature wood in year")
	ck(a.loose.validate_snapshot(a.loose.snapshot(),a.production.snapshot(),a.ecology.snapshot()),"Final loose source receipts conserved")
	ck(a.gather.validate_snapshot(a.gather.snapshot(),a.production.snapshot(),a.ecology.snapshot()),"Final living-source receipts conserved")
	print(JSON.stringify({"scenario":"Actual reference-world sources, explicitly synthetic no-animal test owner","simulated_days":365,"budget_left":1,"budget_right":64,"midyear_save_reloads":3,"duration_ms":(Time.get_ticks_usec()-begin)/1000.0,"ecology_hash":a.ecology.state_hash(),"production_hash":JSON.stringify(a.production.snapshot()).sha256_text(),"inventory":a.production.inventory_snapshot(),"plant_receipts":a.gather.receipts.size(),"loose_receipts":a.loose.receipts.size(),"failures":failures}))
	quit(1 if failures else 0)
