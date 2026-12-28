extends SceneTree
const W=preload("res://planet_world.gd")
const E=preload("res://game/scripts/animal_ecology.gd")
const P=preload("res://plant_ecology.gd")
const S=preload("res://game/scripts/independent_session.gd")
const GatherPanel=preload("res://game/scripts/nearby_gather_panel.gd")
const EXPECTED=["andesite","pumice","rhyolite","scoria","tuff"]
var checks:=0
var failures:=0
func ck(v:bool,msg:String)->bool:
	checks+=1
	if not v:failures+=1;push_error(msg)
	return v
func _initialize()->void:call_deferred("run")
func advance(e,s,day:int,budget:int)->bool:
	for guard in range(10000):
		if int(e.tick)/int(E.DAY_TICKS)>=day and e.fast_day==0:break
		var result:Dictionary=e.advance_days(day,budget)
		if int(result.work)<=0:return false
	for guard in range(10000):
		if s.synchronized(day):return true
		if not s.advance(day,budget).ok:return false
	return false
func command(id:String,source:String,quantity:int)->Dictionary:
	return {"api":1,"action":"gather_loose","request_id":id,"source_id":source,"quantity":quantity}
func run()->void:
	var w:=W.new()
	# This is a real independently generated gameplay world, not a mocked atlas.
	if not ck(w.new_world(20261228),"actual seeded geography generated"):quit(1);return
	var s:=S.new();var e:=E.new()
	if not ck(s.configure(w) and e.initialize(w,P.new(w.world_seed),null,false) and s.ensure_gathering(e),"actual independent game owner initializes"):quit(1);return
	ck(s.production.inventory_snapshot().is_empty(),"no granted material")
	var found:Dictionary={}
	var examined:=0
	for i in range(w.environment.provinces.size()):
		if int(w.environment.provinces[i])!=17:continue
		var pt:Array=w.center(Vector2i(i%W.WIDTH,i/W.WIDTH))
		for z in range(-2,3):
			for x in range(-2,3):
				var pos:Array=w.geodesic(pt[0],pt[1],x*32,z*32)
				var ij:Array=s.loose._site_indices(pos[0],pos[1])
				var d:Dictionary=s.loose._site_definition(ij[0],ij[1]);examined+=1
				if d.get("kind","")!="surface_geology":continue
				if d.resource_id not in found:found[d.resource_id]=d
		if found.size()==EXPECTED.size() or examined>25000:break
	if not ck(found.size()==EXPECTED.size(),"all five canonical materials discoverable in real caldera"):quit(1);return
	var tested:Dictionary={}
	for resource in EXPECTED:
		var d:Dictionary=found[resource]
		var env:Dictionary=w.sample(d.lat,d.lon,180)
		ck(env.landform_id==17 and env.water=="none" and env.ocean==0,"actual caldera land "+resource)
		var nearby:Array=s.loose.discover(d.lat,d.lon,S.ERA,true)
		ck(nearby.any(func(q):return q.id==d.id and q.available==3),"read-only bounded nearby discovery "+resource)
		ck(not s.loose.sites.has(d.id),"discovery did not grant stock "+resource)
		ck(not s.loose.quote(d.id,d.lat,d.lon,S.ERA,false).ready,"explicit permission required "+resource)
		ck(not s.loose.quote(d.id,d.lat,d.lon,"unavailable era",true).ready,"invalid era rejected "+resource)
		var far:Array=w.geodesic(d.lat,d.lon,500,0)
		ck(not s.loose.quote(d.id,far[0],far[1],S.ERA,true).ready,"reach validated "+resource)
		var forged:String=d.id.get_slice(":",0)+":"+d.id.get_slice(":",1)+":"+d.id.get_slice(":",2)+":"+d.id.get_slice(":",3)+":limestone"
		ck(not s.loose.quote(forged,d.lat,d.lon,S.ERA,true).ready,"no second material identity for cell "+resource)
		ck(not s.loose.gather(command("oversize_"+resource,d.id,4),d.lat,d.lon,S.ERA,true).ok,"daily cap before source materialization "+resource)
		# Same action emitted by the existing Gather nearby UI and dispatched to
		# IndependentSession, rather than calling privileged stock credit.
		var panel:=GatherPanel.new()
		root.add_child(panel)
		var seen:Array[Dictionary]=[]
		panel.collect_requested.connect(func(id):seen.append(s.gather_loose(id,d.lat,d.lon,0)))
		panel.show_sources(nearby,s.catalog)
		var index:=-1
		for j in range(nearby.size()):
			if nearby[j].id==d.id:index=j;break
		panel._select(index)
		if ck(index>=0 and not panel.collect.disabled and panel.detail.text.contains("Maximum three units"),"visible source profile and collection action "+resource):
			panel.collect.pressed.emit()
		ck(seen.size()==1 and seen[0].ok and int(seen[0].units)==3 and s.production.available(resource)==3,"exact UI-originated material transfer "+resource)
		panel.queue_free()
		ck(not s.gather_loose(d.id,d.lat,d.lon,0).ok,"repeat same day blocked "+resource)
		var rec:Dictionary=s.loose.gather(command("manual:"+str(s.loose_serial),d.id,3),d.lat,d.lon,S.ERA,true)
		ck(rec.ok and rec.replayed and s.production.available(resource)==3,"idempotent replay "+resource)
		tested[resource]={"source":d.id,"lat":d.lat,"lon":d.lon,"capacity":d.capacity}
	var good:=s.snapshot(e)
	ck(s.production.audit().valid,"day zero inventory conservation")
	# Corrupted daily counter can't reset collection quota.
	var sample:Dictionary=found[EXPECTED[0]]
	var corrupt:=good.duplicate(true);corrupt.loose.sites[sample.id].daily_taken=1
	ck(s.load_snapshot(corrupt).is_empty() and s.snapshot(e)==good,"forged daily counter rejected atomically")
	var old:=good.duplicate(true);old.loose.schema=3
	ck(s.load_snapshot(old).is_empty(),"new geology cannot masquerade as legacy save")
	var save_path:="user://qa_caldera_"+str(OS.get_process_id())+".save"
	if not ck(s.save(e,save_path),"actual checksummed disk save"):quit(1);return
	var restored:Dictionary=s.restore_file(save_path)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))
	if not ck(not restored.is_empty(),"actual combined game snapshot round trip"):quit(1);return
	e=restored.ecology
	var after:=s.snapshot(e)
	ck(after.loose==good.loose and after.production==good.production and s.production.audit().valid,"exact loose and production stock/receipt state after restoring")
	for resource in EXPECTED:
		var d:Dictionary=found[resource]
		ck(not s.gather_loose(d.id,d.lat,d.lon,0).ok,"no extra same-day stock after restore "+resource)
	for day in range(1,10):
		if not ck(advance(e,s,day,128),"calendar advanced day "+str(day)):quit(1);return
		for resource in EXPECTED:
			var d:Dictionary=found[resource]
			var remaining:int=int(s.loose.sites[d.id].remaining)
			if remaining<=0:
				ck(not s.gather_loose(d.id,d.lat,d.lon,day).ok,"depleted site remains depleted "+resource)
				continue
			var got:Dictionary=s.gather_loose(d.id,d.lat,d.lon,day)
			ck(got.ok and int(got.units)==mini(3,remaining),"next-day time budget "+resource)
			ck(not s.gather_loose(d.id,d.lat,d.lon,day).ok,"daily limit or exhaustion "+resource)
		if day==2:
			# Preserve aggregate stock and latest daily counter but forge an
			# impossible older collection day. The loose owner itself must
			# reject the historical six-unit collection, not rely solely on
			# the enclosing session's clock consistency check.
			var history:Dictionary=s.loose.snapshot()
			var conflict:=false
			for receipt in history.receipts.values():
				if receipt.source_id==sample.id and int(receipt.day)==1:
					receipt.day=0;conflict=true;break
			ck(conflict and not s.loose.validate_snapshot(history,s.production.snapshot(),e.snapshot()),"historical daily quota cannot be bypassed by balanced receipt ledger")
	for resource in EXPECTED:
		var d:Dictionary=found[resource]
		ck(int(s.loose.sites[d.id].remaining)==0 and int(s.loose.sites[d.id].regenerated)==0 and int(s.production.available(resource))==int(d.capacity),"finite exhausted exact conservation "+resource)
	ck(s.production.audit().valid,"all five materials conserved")
	# Verify the pre-v4 save reader still accepts an unchanged exact legacy
	# snapshot without geological rows.
	var legacy:=S.new();var old_life:=E.new()
	ck(legacy.configure(w) and old_life.initialize(w,P.new(w.world_seed),null,false) and legacy.ensure_gathering(old_life),"old fixture owner")
	var old_state:=legacy.snapshot(old_life);old_state.loose.schema=3
	ck(not legacy.load_snapshot(old_state).is_empty(),"historical schema 3 remains accepted")
	legacy.close_site_clearance();s.close_site_clearance()
	print("CALDERA_QA ",JSON.stringify(tested)," checks=",checks," failures=",failures)
	quit(1 if failures else 0)
