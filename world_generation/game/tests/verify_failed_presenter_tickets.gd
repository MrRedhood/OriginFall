extends SceneTree
const Preview=preload("res://planet_preview.gd")
const Animal=preload("res://game/scripts/animal_animation_presenter.gd")
const BAD="user://originfall_qa_broken_preview_scene.tscn"
const GOOD="user://originfall_qa_valid_preview_scene.tscn"
var checks:=0
var failed:=0
var baseline:=false
func ck(ok:bool,label:String)->void:
	checks+=1
	if not ok:failed+=1;push_error(label)
func _initialize()->void:call_deferred("run")
func _queue()->bool:
	ck(ResourceLoader.load_threaded_request(BAD,"PackedScene",false,ResourceLoader.CACHE_MODE_IGNORE)==OK,"actual fixture failed asset request successfully accepted")
	var deadline:=Time.get_ticks_msec()+3000
	var status:=ResourceLoader.load_threaded_get_status(BAD)
	while status==ResourceLoader.THREAD_LOAD_IN_PROGRESS and Time.get_ticks_msec()<deadline:
		await process_frame
		OS.delay_msec(3)
		status=ResourceLoader.load_threaded_get_status(BAD)
	ck(status==ResourceLoader.THREAD_LOAD_FAILED,"actual engine thread failure injected")
	return status==ResourceLoader.THREAD_LOAD_FAILED
func _assert_released(label:String)->void:
	var status:=ResourceLoader.load_threaded_get_status(BAD)
	if baseline:
		ck(status==ResourceLoader.THREAD_LOAD_FAILED,label+" prior loader really leaked failed ticket")
		ResourceLoader.load_threaded_get(BAD) # manually release after measuring original behavior
	else:
		ck(status==ResourceLoader.THREAD_LOAD_INVALID_RESOURCE,label+" failed request released")
	ck(ResourceLoader.load_threaded_get_status(BAD)==ResourceLoader.THREAD_LOAD_INVALID_RESOURCE,label+" cleanup complete")
func _queue_good()->bool:
	ck(ResourceLoader.load_threaded_request(GOOD,"PackedScene",false,ResourceLoader.CACHE_MODE_IGNORE)==OK,"valid packed scene request accepted")
	var deadline:=Time.get_ticks_msec()+3000
	var status:=ResourceLoader.load_threaded_get_status(GOOD)
	while status==ResourceLoader.THREAD_LOAD_IN_PROGRESS and Time.get_ticks_msec()<deadline:
		await process_frame
		OS.delay_msec(3)
		status=ResourceLoader.load_threaded_get_status(GOOD)
	ck(status==ResourceLoader.THREAD_LOAD_LOADED,"actual valid packed scene loaded")
	return status==ResourceLoader.THREAD_LOAD_LOADED
func run()->void:
	baseline="--baseline" in OS.get_cmdline_user_args()
	# Create intentionally broken resource only in test user data. Do not
	# include malformed fixtures in Godot editor resource discovery.
	var f:=FileAccess.open(BAD,FileAccess.WRITE)
	ck(f!=null,"test fixture created")
	if f==null:quit(1);return
	f.store_string("[gd_scene load_steps=2 format=3]\n[ext_resource type=\"PackedScene\" path=\"user://originfall_qa_intentionally_absent.tscn\" id=\"1_broken\"]\n[node name=\"Broken\" instance=ExtResource(\"1_broken\")]\n")
	f.close()
	f=FileAccess.open(GOOD,FileAccess.WRITE)
	ck(f!=null,"valid test fixture creates actual mesh")
	if f==null:quit(1);return
	f.store_string("[gd_scene load_steps=2 format=3]\n[sub_resource type=\"BoxMesh\" id=\"BoxMesh_fixture\"]\n[node name=\"Sample\" type=\"Node3D\"]\n[node name=\"PLT-000001_R1\" type=\"MeshInstance3D\" parent=\".\"]\nmesh = SubResource(\"BoxMesh_fixture\")\n")
	f.close()
	# Actual script methods are called on unmounted scene instances to isolate
	# the failure handling from unrelated geography and valid loaded art.
	var p=Preview.new()
	if not await _queue():p.free();quit(1);return
	p.pack_requests["broken.glb"]=BAD
	p._process_decorations()
	ck(p.pack_requests.is_empty() and p.pack_failures.has("broken.glb") and p.pack_cache.is_empty(),"natural poll marks failed asset and no cached object")
	_assert_released("natural poll")
	if not await _queue():p.free();quit(1);return
	p.pack_requests["broken.glb"]=BAD
	p._exit_tree()
	ck(p.pack_requests.is_empty(),"natural teardown clears pending table")
	_assert_released("natural teardown")
	if not await _queue_good():p.free();quit(1);return
	p.pack_requests["valid.glb"]=GOOD
	p._process_decorations()
	ck(p.pack_requests.is_empty() and p.pack_cache.has("valid.glb") and p.pack_cache["valid.glb"].has("PLT-000001_R1"),"valid natural mesh cached normally")
	ck(ResourceLoader.load_threaded_get_status(GOOD)==ResourceLoader.THREAD_LOAD_INVALID_RESOURCE,"valid natural token consumed")
	p.free()
	var a=Animal.new();a.async_pack_loading=true
	if not await _queue():a.free();quit(1);return
	a._pending_packs[BAD]=true
	a._process(0.0)
	ck(a._pending_packs.is_empty() and a._failed_packs.has(BAD) and a._cache.is_empty(),"animal poll marks failed asset and no cached object")
	_assert_released("animal poll")
	if not await _queue():a.free();quit(1);return
	a._pending_packs[BAD]=true
	a._exit_tree()
	ck(a._pending_packs.is_empty(),"animal teardown clears pending table")
	_assert_released("animal teardown")
	if not await _queue_good():a.free();quit(1);return
	a._pending_packs[GOOD]=true
	a._process(0.0)
	ck(a._pending_packs.is_empty() and a._cache.get(GOOD) is PackedScene,"valid animal scene cached normally")
	ck(ResourceLoader.load_threaded_get_status(GOOD)==ResourceLoader.THREAD_LOAD_INVALID_RESOURCE,"valid animal token consumed")
	a.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(BAD))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(GOOD))
	# The fixture is intentionally malformed; its engine errors are expected.
	# This is never included in application assets or production imports.
	print("FAILED_TICKET_TESTS ",checks-failed,"/",checks," mode=",("baseline_measured_leaks" if baseline else "patched")," genuine_loader_failures=4")
	quit(1 if failed else 0)
