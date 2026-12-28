extends SceneTree
const World=preload("res://planet_world.gd")
const Construction=preload("res://game/scripts/building_construction.gd")
const Production=preload("res://production_engine.gd")
const Presenter=preload("res://game/scripts/building_presenter.gd")
var checks:=0
var failed:=0
func expect(ok:bool,message:String)->void:
	checks+=1
	if not ok:failed+=1;push_error(message)
func _initialize()->void:
	call_deferred("_test")
func wait_for_presenter(p)->void:
	var deadline:=Time.get_ticks_msec()+10000
	while p._pending_count()>0 and Time.get_ticks_msec()<deadline:
		p._process(0)
		await process_frame
	expect(p._pending_count()==0,"presenter pending work drained")
func _test()->void:
	var world=World.new()
	expect(world.load_atlas(),"actual reference world")
	var production=Production.new()
	expect(production.catalog.valid,"actual production registry valid")
	var authority=Construction.new()
	var data=JSON.parse_string(FileAccess.get_file_as_string("res://game/data/building_definitions.json"))
	expect(authority.configure(world,production,data),"actual 95 definition constructor")
	expect(authority.definitions().size()==95,"actual full definitions")
	var p:=Presenter.new()
	root.add_child(p);p.set_process(false)
	expect(p.bind(world,authority),"patched real building authority")
	expect(authority.get_signal_connection_list("campus_activity").size()==1,"one current campus activity subscriber")
	var packs:Array=p._allowed.keys();packs.sort()
	expect(packs.size()==30,"actual 30 approved building pack paths")
	var before=authority.snapshot()
	for i in range(8):
		var f:String=packs[i]
		var resource_path:="res://game/building_assets/"+f
		p._queue(f);p._process(0)
		expect(p._active_pack==f and p._pending_count()==1,"one owned actual request")
		p.clear_view()
		expect(p._active_pack==f and p._discard_active and p._pending_count()==1,"clear preserves active ownership")
		expect(p.bind(world,authority),"rebind retains outstanding ownership safely")
		expect(authority.get_signal_connection_list("campus_activity").size()==1,"replacement signal subscription, no stale subscriber")
		# Requeue same pack on new view while prior ticket is being discarded.
		p._queue(f)
		expect(p._pending_count()==2,"discarded request and new queued pack accounted")
		await wait_for_presenter(p)
		expect(p._cache.has(f) and p._cache[f].size()==p._allowed[f].size(),"real verified replacement pack mesh roles")
		expect(ResourceLoader.load_threaded_get_status(resource_path)==ResourceLoader.THREAD_LOAD_INVALID_RESOURCE,"both accepted tickets fully consumed")
		expect(p._cache.size()<=3,"bounded pack cache")
		p.clear_view()
		expect(p._cache.is_empty(),"clear removes only visual cache")
	expect(authority.snapshot()==before,"actual construction state unaffected")
	# Exit during an in-flight actual load: exactly owned ticket consumed.
	var f:String=packs[-1]
	p._queue(f);p._process(0)
	expect(p._active_pack==f,"actual pending exit load")
	p.free();await process_frame
	expect(authority.get_signal_connection_list("campus_activity").is_empty(),"teardown disconnects observer")
	expect(ResourceLoader.load_threaded_get_status("res://game/building_assets/"+f)==ResourceLoader.THREAD_LOAD_INVALID_RESOURCE,"teardown consumed actual owned ticket")
	print("BUILDING_TICKET_TESTS ",checks-failed,"/",checks," actual_packs=",packs.size()," repeated_discard_rebind=",8)
	quit(1 if failed else 0)
