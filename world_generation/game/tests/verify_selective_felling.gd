extends SceneTree
const World=preload("res://game/scripts/virtual_world.gd")
const Session=preload("res://game/scripts/independent_session.gd")
const Ecology=preload("res://game/scripts/animal_ecology.gd")
const Plants=preload("res://plant_ecology.gd")
const Regions=preload("res://game/scripts/virtual_region_state.gd")
const Coordinates=preload("res://game/scripts/virtual_world_coordinates.gd")
const Binding=preload("res://game/scripts/gather_binding_catalog.gd")
const ProfilePanel=preload("res://game/scripts/asset_profile_panel.gd")
const Profiles=preload("res://game/scripts/asset_profiles.gd")
const Preview=preload("res://planet_preview.gd")
const Living=preload("res://game/scripts/living_world.gd")
var checks:=0
var failures:=0
func ck(ok:bool,msg:String)->bool:
	checks+=1
	if not ok:failures+=1;printerr("FAIL: ",msg)
	return ok
func _initialize()->void:call_deferred("run")

func _cluster(w,s)->Array:
	var anchors:Array=[[-0.000120, -0.000138],w.from_global_meters(750000,1000000)]
	for z in range(700000,1350000,70000):
		for x in range(200000,1300000,100000):anchors.append(w.from_global_meters(x,z))
	for anchor in anchors:
		if not w.valid_location(anchor[0],anchor[1]) or w.sample_base(anchor[0],anchor[1],180).water!="none":continue
		var view=w.render_snapshot();view.set_anchor(anchor[0],anchor[1])
		var rows:Array=[]
		for z in range(-1,2):
			for x in range(-1,2):
				for item in view.natural_instances(Vector2i(x,z),180):
					if s.gathering.bindings.get(item.asset,{}).get("lanes",{}).has("wood"):rows.append(item)
		for first in rows:
			var found:Array=[first]
			for other in rows:
				if other.id!=first.id and w.distance_m(first.lat,first.lon,other.lat,other.lon)<=96.0 and not found.any(func(r):return r.id==other.id):found.append(other)
				if found.size()==3:return found
	return []

func run()->void:
	var w:=World.new();var e:=Ecology.new();var s:=Session.new()
	if not ck(w.configure_virtual(20261230,1500000,7,Binding.LATEST_REVISION) and s.configure(w) and e.initialize(w,Plants.new(w.world_seed),null,false) and s.ensure_gathering(e),"Actual V2 seeded ecology and workshop"):quit(1);return
	var trees:=_cluster(w,s)
	if not ck(trees.size()==3,"Three distinct genuine procedurally placed timber trees within the local reserve"):quit(1);return
	var first:Dictionary=trees[0]
	var empty:Dictionary=s.production.snapshot()
	var blocked:=s.gather_plant(e,first,"wood_reserve",first.lat,first.lon)
	ck(not blocked.ok and str(blocked.error).contains("two other") and s.production.snapshot()==empty and e.plants.view(first.id).stage=="mature","Unobserved reserve cannot be invented to grant stock")
	for tree in trees.slice(1):
		ck(s.gathering.register_candidate(tree,first.lat,first.lon,true),"Actual exact eligible neighboring tree registered")
	var witness:Array=s.gathering.woodland_reserve(first.id)
	if not ck(witness.size()==2 and witness.all(func(r):return r.source_id!=first.id and e.plants.view(r.source_id).stage=="mature"),"Read-only reserve contains two real distinct mature timber witnesses"):quit(1);return
	ck(s.production.snapshot()==empty,"Reserve inspection changes no inventory")
	# Real selected-plant action factory and profile button dispatcher.
	# The full scene render tree is not needed for deterministic stock QA.
	var scene:=Preview.new();scene.workshop=s;scene.world=w;scene.living=Living.new()
	scene.profile_panel=ProfilePanel.new();root.add_child(scene.profile_panel)
	scene.selected_natural_id=first.id;scene.plant_chunks[first.id]=Vector2i.ZERO;scene.chunk_natural[Vector2i.ZERO]=trees
	var profiles:=Profiles.new(s.catalog);profiles.construction_catalog=s.construction
	var profile:Dictionary=profiles.inspect(first.asset,first.id)
	var actions:Array=scene._gather_actions(profile)
	ck(actions.any(func(a):return a.kind=="wood") and actions.any(func(a):return a.kind=="wood_reserve"),"Selected plant exposes ordinary and selective felling separately")
	ck(scene.profile_panel.open_profile(profile,actions,scene._queue_selected_gather),"Actual profile panel bound to selected action")
	var button:Button
	for child in scene.profile_panel.action_bar.get_children():
		if child is Button and child.text.begins_with("Fell selectively"):button=child;break
	if not ck(button!=null,"Actual selectable forestry UI button"):scene.profile_panel.free();scene.living.free();scene.free();quit(1);return
	button.pressed.emit();button.pressed.emit()
	ck(scene.pending_gather.get("kind")=="wood_reserve" and scene.pending_gather.item.id==first.id and scene.profile_panel.action_pending,"Real button queues exact selective action once")
	var request:Dictionary=scene.pending_gather.duplicate(true);scene.pending_gather={}
	var transfer:=s.gather_plant(e,request.item,request.kind,first.lat,first.lon)
	if not ck(transfer.ok and transfer.kind=="wood" and transfer.woodland_reserve==witness and transfer.units>0,"Actual selected action uses the existing canonical whole-tree receipt"):scene.profile_panel.free();scene.living.free();scene.free();quit(1);return
	ck(e.plants.view(first.id).stage=="felled" and int(e.plants.view(first.id).wood)==0 and s.production.available(transfer.resource_id)==transfer.units and s.production.audit().valid,"Actual harvested finite tree and stock ledger conserved")
	ck(witness.all(func(r):return e.plants.view(r.source_id).stage=="mature" and int(e.plants.view(r.source_id).wood)>0),"Both reserve trees remain living with their stock")
	var replay_command:Dictionary={"api":1,"action":"gather_plant","request_id":transfer.request_id,"source_id":first.id,"quantity":transfer.units,"kind":"wood","retain_mature":true}
	var replay:Dictionary=s.gathering.gather(replay_command,first.lat,first.lon,"Stone Age",true)
	ck(replay.ok and replay.replayed and replay.woodland_reserve==witness and s.production.available(transfer.resource_id)==transfer.units,"Exact selective replay returns same receipt, never wood twice")
	replay_command.erase("retain_mature")
	ck(not s.gathering.gather(replay_command,first.lat,first.lon,"Stone Age",true).ok,"Conflicting plain/selective receipt replay denied")
	var second:Dictionary=trees[1]
	var before:Dictionary=s.production.snapshot()
	ck(not s.gather_plant(e,second,"wood_reserve",second.lat,second.lon).ok and s.production.snapshot()==before and e.plants.view(second.id).stage=="mature","Refuse second selective harvest when reserve would be breached")
	var saved:=s.snapshot(e);var region:=Regions.new();region.configure(w.world_seed)
	var m:Array=w.global_meters(first.lat,first.lon)
	saved.view={"lat":first.lat,"lon":first.lon,"zoom":100.0,"render_window_km":12,"virtual_position":Coordinates.from_meters(m[0],m[1],w.side_length_m),"virtual_region_state":region.snapshot()}
	var forged:=saved.duplicate(true);var rec:Dictionary=forged.gathering.receipts[transfer.request_id]
	rec.woodland_reserve[0].source_id=first.id
	ck(s.load_snapshot(forged).is_empty(),"Reject harvested target masquerading as its own reserve")
	forged=saved.duplicate(true);forged.gathering.receipts[transfer.request_id].woodland_reserve[1]=forged.gathering.receipts[transfer.request_id].woodland_reserve[0].duplicate(true)
	ck(s.load_snapshot(forged).is_empty(),"Reject duplicate reserve witness")
	forged=saved.duplicate(true);forged.gathering.receipts[transfer.request_id].woodland_reserve[0].generation+=100
	ck(s.load_snapshot(forged).is_empty(),"Reject impossible future reserve tree generation")
	var restored:=s.load_snapshot(JSON.parse_string(JSON.stringify(saved,"",true,true)))
	if not ck(not restored.is_empty() and s.production.available(transfer.resource_id)==transfer.units and s.gathering.receipts[transfer.request_id].woodland_reserve==witness,"Actual combined save and source reserve provenance survive"):scene.profile_panel.free();scene.living.free();scene.free();quit(1);return
	e=restored.ecology
	var ordinary:=s.gather_plant(e,second,"wood",second.lat,second.lon)
	ck(ordinary.ok and ordinary.kind=="wood" and not ordinary.has("woodland_reserve") and s.production.audit().valid,"Ordinary manual felling remains explicitly available and conserves stock")
	print("SELECTIVE_FELLING_QA checks=",checks," failures=",failures," selected_units=",transfer.units," retained=",witness.size()," ordinary_units=",ordinary.get("units",0)," tier=",ProjectSettings.get_setting("application/config/v1_content_tier","legacy"))
	scene.profile_panel.free();scene.living.free();scene.free();s.close_site_clearance();quit(1 if failures else 0)
