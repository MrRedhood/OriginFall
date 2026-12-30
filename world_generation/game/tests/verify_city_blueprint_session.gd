extends "res://game/tests/verify_city_communal_leisure_session.gd"
## Actual procedural terrain, authoritative vegetation clearance, existing
## settlement/stock/ecology owners, and full session save/replay. No
## fabricated household IDs, stock, research or completed structures.
const CAMP_POINT:=[0.000823929113298316,0.0000337050656067679]
func _select_site(w,s,id:String)->Dictionary:
	for distance in [20.,30.,40.,50.,65.]:
		for i in 16:
			var angle:=i*TAU/16.0
			var p:Array=w.geodesic(CAMP_POINT[0],CAMP_POINT[1],distance*cos(angle),distance*sin(angle))
			var a:Dictionary=s.construction.assess(id,p[0],p[1],0,s.current_techs(),s.current_era())
			if a.ok:return a
	return {}
func _find_paste(w,s,layout:Dictionary)->Dictionary:
	for distance in [55.,75.,95.,120.,150.,180.,220.]:
		for i in 12:
			var angle:=i*TAU/12.0
			var point:Array=w.geodesic(CAMP_POINT[0],CAMP_POINT[1],distance*cos(angle),distance*sin(angle))
			var request:Dictionary={"layout":layout,"anchor":point,"rotation":90}
			var q:Dictionary=s.blueprint_quote(request,0)
			if q.ok:return {"request":request,"quote":q}
	return {}
# Existing Godot JSON may normalize zero-valued ecology count floats and
# one ULP of sampled terrain height. Compare everything else exactly;
# actual replay below starts from identical persisted bytes on both arms.
func _normalized_hash(data:Dictionary)->String:
	var normalized:=data.duplicate(true)
	for row in normalized.construction.buildings:row.height_m=snappedf(float(row.height_m),.00000001)
	for key in normalized.ecology.events:normalized.ecology.events[key]=int(normalized.ecology.events[key])
	return JSON.stringify(normalized,"",true,true).sha256_text()
func run()->void:
	var w:=Virtual.new();ck(w.configure_virtual(20261230,1500000,0,9),"Exact seeded procedural 1500km world")
	var e:=Ecology.new();ck(e.initialize(w,Plants.new(w.world_seed)),"Actual plant and animal state")
	var s:=Session.new();ck(s.configure(w) and s.ensure_gathering(e) and s.found_camp(CAMP_POINT[0],CAMP_POINT[1]),"Actual original 30-person V2 settlement")
	if s.camp==null:quit(1);return
	s.set_site_async_generation(false)
	var sources:Array=[]
	for id in ["BLD-000001","BLD-000002"]:
		var a:=_select_site(w,s,id)
		ck(not a.is_empty(),"Actual terrain and vegetation permit source "+id)
		if a.is_empty():quit(1);return
		var placed:Dictionary=s.command({"api":1,"action":"place","definition_id":id,"lat":a.lat,"lon":a.lon,"accept_conditional":true},0)
		ck(placed.ok,"Ordinary construction command "+id)
		if not placed.ok:quit(1);return
		sources.append(placed.instance)
	var x:=mini(int(sources[0].tiles.x),int(sources[1].tiles.x));var z:=mini(int(sources[0].tiles.z),int(sources[1].tiles.z));var right:=maxi(int(sources[0].tiles.x+sources[0].tiles.width),int(sources[1].tiles.x+sources[1].tiles.width));var bottom:=maxi(int(sources[0].tiles.z+sources[0].tiles.depth),int(sources[1].tiles.z+sources[1].tiles.depth))
	var before:Dictionary=s.production.snapshot()
	var copied:Dictionary=s.blueprint_copy(w.from_global_meters(x+.1,z+.1),w.from_global_meters(right-.1,bottom-.1),0)
	ck(copied.ok and copied.count==2,"Exact copy of real surveyed tile rectangle")
	if not copied.ok:printerr(copied);quit(1);return
	var destination:=_find_paste(w,s,copied.layout)
	ck(not destination.is_empty(),"Actual clearance union + each new footprint pass")
	if destination.is_empty():quit(1);return
	var q:Dictionary=destination.quote
	ck(q.rows.all(func(r):return r.orientation_deg in [90,270] and r.status in ["suitable","conditional"]),"Exact rotated live terrain quote")
	var placed:Dictionary=s.command({"api":1,"action":"paste_blueprint","request":destination.request,"token":q.token,"accept_conditional":true},0)
	ck(placed.ok and placed.planned_ids.size()==2 and s.construction.instance_count()==4,"Actual district pasted through live owner and site survey")
	if not placed.ok:printerr(placed);quit(1);return
	ck(s.production.snapshot()==before and s.survival.living_count()==30,"No stock or population duplicated")
	var saved:Dictionary=_checkpoint(w,s,e)
	var pre_hash:=_normalized_hash(saved)
	var persisted:Dictionary=JSON.parse_string(JSON.stringify(saved,"",true,true))
	var restored:Dictionary=s.load_snapshot(persisted.duplicate(true))
	ck(not restored.is_empty(),"Full actual ecology/settlement/production/construction checkpoint restored")
	if restored.is_empty():quit(1);return
	e=restored.ecology;s.set_site_async_generation(false)
	ck(_normalized_hash(_checkpoint(w,s,e))==pre_hash,"Pasted tile records persist with no clipboard schema or phantom state")
	for id in placed.planned_ids:ck(s.construction.get_instance(id).status=="planned","Only ordinary planned construction persisted")
	var layer:Dictionary=s.planning_coverage(destination.request.anchor,"bottlenecks",0)
	ck(layer.ok and layer.sites.size()>0 and layer.cells.size()==81,"Coverage reads existing saved plans after restore")
	day_to(e,s,1)
	ck(s.synchronized(1),"Actual next ecology and working-day progression")
	var expected:Dictionary=_checkpoint(w,s,e)
	var replay:Dictionary=s.load_snapshot(persisted.duplicate(true))
	ck(not replay.is_empty(),"Full same prior checkpoint replay begins")
	if replay.is_empty():quit(1);return
	e=replay.ecology;day_to(e,s,1)
	var result:Dictionary=_checkpoint(w,s,e)
	ck(JSON.stringify(result,"",true,true)==JSON.stringify(expected,"",true,true),"Exact full authoritative deterministic next-day replay after district placement")
	ck(s.production.audit().valid and s.survival.living_count()==30,"Conserved construction materials and population")
	s.close_site_clearance()
	print("CITY_BLUEPRINT_SESSION_QA checks=%d failures=%d plans=%d saved_hash=%s replay_hash=%s"%[checks,failures,s.construction.instance_count(),pre_hash,JSON.stringify(result,"",true,true).sha256_text()])
	quit(1 if failures else 0)
