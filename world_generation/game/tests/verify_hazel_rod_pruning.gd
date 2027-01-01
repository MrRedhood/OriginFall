extends "res://game/tests/verify_v2_flora_revision10.gd"
const Supply=preload("res://game/scripts/city_resource_supply_coverage.gd")
const Profiles=preload("res://game/scripts/asset_profiles.gd")
const ProfilePanel=preload("res://game/scripts/asset_profile_panel.gd")
const Preview=preload("res://planet_preview.gd")
const Living=preload("res://game/scripts/living_world.gd")

func _hazel_sites(w)->Array:
	var found:Array=[]
	for iz in range(1,15):
		for ix in range(1,15):
			var p:Array=w.from_global_meters(ix*95000.0,iz*95000.0)
			var f:Dictionary=w.sample(p[0],p[1],180)
			if 27 not in w.habitat.supplemental_flora_eligible(f,p[0],2):continue
			for row in _window(w,p).values():
				if row.asset!=Botan.HAZEL_ASSET or bool(w.sample(row.lat,row.lon,180).climate.storm):continue
				found.append(row)
				if found.size()>=8:return found
	return found

func run()->void:
	if "--compact" in OS.get_cmdline_user_args():ProjectSettings.set_setting("application/config/v1_content_tier","v1")
	var w:=W.new()
	if not ck(w.configure_virtual(20261230,Coordinates.SIDE_M,7,Bind.LATEST_REVISION),"Current seeded V2 world"):quit(1);return
	var sites:=_hazel_sites(w)
	if not ck(not sites.is_empty(),"Actual exact existing wild hazel identities"):quit(1);return
	var s:=Session.new();var e:=Ecology.new()
	if not ck(s.configure(w) and e.initialize(w,Plants.new(w.world_seed),null,false) and s.ensure_gathering(e),"Actual independent stock and plant owner"):quit(1);return
	var source:Dictionary={}
	for row in sites:
		if s.gathering.register_candidate(row,row.lat,row.lon,true,true) and Botan.healthy(e.plants.view(row.id)):source=row;break
	if not ck(not source.is_empty(),"Actual healthy mature reachable hazel"):quit(1);return
	ck(Loose.plant_resource_ids(source.asset,14).is_empty() and Loose.plant_resource_ids(source.asset,15)==["hazel_rod"] and Bind.for_revision(14)==Bind.for_revision(15),"Separate current clipping lane, not a rewritten fruit binding")
	var prior:=W.new();prior.configure_virtual(w.world_seed,Coordinates.SIDE_M,7,14)
	ck(_window(prior,[source.lat,source.lon]).get(source.id)==source,"Historical natural placement unchanged")
	var old_s:=Session.new();var old_e:=Ecology.new()
	ck(old_s.configure(prior) and old_e.initialize(prior,Plants.new(prior.world_seed),null,false) and old_s.ensure_gathering(old_e) and not old_s.gather_selected_loose(old_e,source,"hazel_rod",source.lat,source.lon).ok,"Previous revision cannot claim new material")
	var far:Array=w.geodesic(source.lat,source.lon,500,0)
	ck(not s.gather_selected_loose(e,source,"hazel_rod",far[0],far[1]).ok and s.production.available("hazel_rod")==0,"Far source gives no stock")
	var before:Dictionary=e.plants.view(source.id).duplicate(true)
	ck(int(before.edible)>0 and int(before.wood)==0 and not s.gather_plant(e,source,"wood",source.lat,source.lon).ok,"Actual hazel bearing fruit, not a whole-trunk wood lane")
	s.loose.set_wild_seed_occupation_guard(func(_a:float,_b:float,_r:float)->String:return "occupied fixture")
	ck(not s.gather_selected_loose(e,source,"hazel_rod",source.lat,source.lon).ok,"Occupied living source rejected")
	s.loose.set_wild_seed_occupation_guard()
	var prof:=Profiles.new(s.catalog);prof.construction_catalog=s.construction;prof.bind_gameplay_scope(w,e,s.production)
	var profile:Dictionary=prof.inspect(source.asset,source.id)
	ck(profile.linked_resources.any(func(r):return r.contains("(hazel_rod)")),"Actual scoped profile links exact new raw stock")
	var scene:=Preview.new();scene.workshop=s;scene.world=w;scene.living=Living.new()
	scene.profile_panel=ProfilePanel.new();root.add_child(scene.profile_panel)
	scene.selected_natural_id=source.id;scene.plant_chunks[source.id]=Vector2i.ZERO;scene.chunk_natural[Vector2i.ZERO]=[source]
	var actions:=scene._gather_actions(profile)
	ck(actions.any(func(a):return a.kind=="edible") and actions.any(func(a):return a.kind=="loose:hazel_rod"),"Actual selected plant exposes fruit and distinct pruning action")
	ck(scene.profile_panel.open_profile(profile,actions,scene._queue_selected_gather),"Real UI profile")
	var button:Button
	for child in scene.profile_panel.action_bar.get_children():
		if child is Button and child.text=="Collect Hazel rod":button=child;break
	if not ck(button!=null,"Actual prune button"):scene.profile_panel.free();scene.living.free();scene.free();quit(1);return
	button.pressed.emit();button.pressed.emit()
	var request:Dictionary=scene.pending_gather.duplicate(true)
	ck(request.get("kind")=="loose:hazel_rod" and request.item.id==source.id and scene.profile_panel.action_pending,"Button queues exact pruning once")
	scene.profile_panel.free();scene.living.free();scene.free()
	var r:=s.gather_selected_loose(e,request.item,"hazel_rod",source.lat,source.lon)
	if not ck(r.ok and r.units>=3 and r.units<=5 and int(s.loose.sites[r.source_id].remaining)==0,"Real finite partial pruning receipt"):quit(1);return
	var initial:int=r.units
	var site_id:String=r.source_id
	var after:Dictionary=e.plants.view(source.id)
	ck(before.edible==after.edible and before.nectar==after.nectar and after.stage=="mature" and after.wood==0,"Fruit, nectar and living bush remain unchanged by partial shoot collection")
	ck(not s.gather_selected_loose(e,source,"hazel_rod",source.lat,source.lon).ok and int(s.production.available("hazel_rod"))==initial,"No repeated credit before recovery")
	var nuts:=s.gather_plant(e,source,"edible",source.lat,source.lon)
	ck(nuts.ok and nuts.resource_id=="hazelnut" and int(s.production.available("hazelnut"))==nuts.units,"Distinct real fruit harvest still available")
	var supply:=Supply.new(s.catalog)
	ck(supply.source_routes("hazel_rod",14,true).is_empty() and supply.source_routes("hazel_rod",15,true)[0].asset_id==Botan.HAZEL_ASSET and supply.describe("hazel_rod",s.construction,s.production,{"city_v2":true,"flora_revision":15}).source_chain_witness,"Exact current conditional source and unchanged old policy")
	for day in range(1,181):
		if not ck(_progress(s,e,day),"Actual completed day "+str(day)):quit(1);return
		var site:Dictionary=s.loose.sites[site_id]
		ck(site.regenerated<=day/90 and site.remaining<=site.definition.capacity and s.production.available("hazel_rod")==initial,"Slow bounded recovery, no automatic stock")
	var recovered:int=s.loose.sites[site_id].regenerated
	ck(recovered<=2 and s.production.audit().valid,"No more than two scheduled recoveries over 180 real days")
	var saved:=s.snapshot(e);saved.view=_view(w,source,180)
	var forged:=saved.duplicate(true);forged.loose.sites[site_id].remaining+=3;forged.loose.sites[site_id].regenerated+=3
	ck(s.load_snapshot(forged).is_empty(),"Forgery of recovery beyond actual chronological capacity rejected")
	var restored:=s.load_snapshot(JSON.parse_string(JSON.stringify(saved,"",true,true)))
	ck(not restored.is_empty() and s.loose.sites[site_id].regenerated==recovered,"Progressed full save exact")
	print("HAZEL_ROD_QA checks=%d failures=%d initial=%d recovered=%d nuts=%d tier=%s"%[checks,failures,initial,recovered,nuts.get("units",0),str(ProjectSettings.get_setting("application/config/v1_content_tier","legacy"))])
	quit(1 if failures else 0)
