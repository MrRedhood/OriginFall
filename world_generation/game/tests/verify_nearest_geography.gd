extends SceneTree
const Planet=preload("res://planet_world.gd")
const Snapshot=preload("res://game/scripts/native_source_planet_snapshot.gd")
const Overview=preload("res://game/scripts/native_source_planet_overview.gd")
var failed:=0
var checks:=0
func check(ok:bool,label:String)->void:
	checks+=1
	if not ok:
		failed+=1
		printerr("FAIL ",label)

func _initialize()->void:call_deferred("run")

func run()->void:
	var world:=Planet.new()
	if not world.load_atlas():quit(1);return
	var digest:=world.atlas_hash()
	var receipt:={"atlas_sha256":digest,"environment_sha256":world.environment_hash(),"planet_seed":world.world_seed,"latitude_prad":230000000000,"longitude_prad":3141590000000,"schema":1}
	var result:=Snapshot.enrich(func():return {"ok":true,"planet":world,"receipt":receipt,"digest":digest})
	var source:=Snapshot.new()
	if not source.bind_verified(result,digest):
		printerr(result.get("source_atlas_error","Bind failed"));quit(1);return
	var view:=Overview.new()
	view.configure(root)
	check(view.open_atlas(source,digest,"9.6"),"Open actual source geography")
	var anchor:=source.anchor()
	check(source.anchor_km(anchor[0],anchor[1])==0.0,"Zero distance")
	check(source.anchor_km(anchor[0],-PI)<3.0,"Short path across date line")
	view.category.select(view.category.item_count-1)
	view._begin_query()
	view._process(0)
	view.search.text="lake freshwater";view._begin_query()
	var bounded:=true
	for i in 1000:
		if not view._searching:break
		view._process(0)
		bounded=bounded and view.last_examined<=Snapshot.MAX_SCAN_PER_FRAME and view._matches.size()<=20
	check(bounded and not view._searching,"Bounded interrupted search")
	var actual:Array=[]
	for i in source.names.size():
		if source.groups[i]!=3 or not "Freshwater" in source.descriptions[i]:continue
		var km:=world.distance_m(anchor[0],anchor[1],source.coords[2*i],source.coords[2*i+1])/1000.0
		actual.append({"km":km,"index":i})
	actual.sort_custom(func(a,b):return a.km<b.km if a.km!=b.km else a.index<b.index)
	check(actual.size()==342,"All freshwater lakes")
	check(view.locations.item_count==20 and view.next.disabled and view.previous.disabled,"One nearest page")
	for i in mini(20,view._page_indices.size()):
		check(view._page_indices[i]==actual[i].index and absf(view._distances[i]-actual[i].km)<0.00001,"Distance rank "+str(i))
	view._feature_selected(0)
	check("km from anchor" in view.detail.text,"Distance in detail")
	view.category.select(0);view._begin_query()
	for i in 1000:
		if not view._searching:break
		view._process(0)
	check(view._matches.size()==342 and not view.next.disabled,"Regular paging preserved")
	view.close_atlas(false);view.queue_free()
	print("NEAREST_GEOGRAPHY_QA checks=",checks," failures=",failed)
	quit(int(failed>0))
