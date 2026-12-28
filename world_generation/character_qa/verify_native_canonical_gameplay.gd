extends SceneTree
const Session=preload("res://game/scripts/originai_canonical_session.gd")
const Preview=preload("res://game/scripts/native_canonical_preview.gd")
const NAMES=["Om","Mira","Ananya","Kavya","Ishita"]
const AGES=[18,28,23,25,30]
var checks:=0
var failures:=0
func ck(ok:bool,label:String):
	checks+=1
	if not ok:failures+=1;push_error(label)
func _initialize():call_deferred("run")
func request(raw:Object,text:String)->Dictionary:
	return JSON.parse_string(raw.call("request",text))
func wait_visual(scene:Node,id:String)->bool:
	var deadline:=Time.get_ticks_msec()+12000
	while Time.get_ticks_msec()<deadline:
		if scene.visual_nodes.has(id) and is_instance_valid(scene.visual_nodes[id]):return true
		await process_frame
	return false
func cleanup_dir(path:String):
	var dir:=DirAccess.open(path)
	if dir!=null:
		for file in dir.get_files():dir.remove(file)
func run():
	ck(Session.available(),"actual canonical GDExtension available")
	if failures:quit(1);return
	var raw:Object=ClassDB.instantiate("OriginAICanonicalWorld")
	for invalid in ["start -1","start 01","start 18446744073709551616","start 20261227 5","view -32 -32 64 64 0","step 1 1","start 0 "]:
		ck(not request(raw,invalid).ok,"invalid native request "+invalid)
	ck(request(raw,"start 20261227").ok,"actual C ABI canonical start")
	var before:=request(raw,"state")
	ck(before.day==0 and before.humans==5 and before.records==5 and before.scenario==0,"actual exactly canonical five")
	var page:=request(raw,"view -32 -32 64 64 0")
	ck(page.ok and page.rows.size()==5 and page.next=="0","actual bounded citizen ABI view")
	for row in page.rows:
		var i:=int(row.id)-1
		ck(i>=0 and i<5 and row.display_name==NAMES[i] and row.age==AGES[i] and row.founder==i+1,"canonical ID/name/age")
		var stock:=request(raw,"stats "+row.id)
		ck(stock.ok and stock.owner_id==row.id and stock.raw.size()==6 and stock.raw.all(func(v):return int(v)==0) and stock.goods.size()==15,"actual founder inventory")
	for cell in [[-1,-1],[0,-1],[-1,0],[0,0]]:
		var chunk:=request(raw,"chunk %d %d"%cell)
		ck(chunk.ok and chunk.capacity.size()==6 and chunk.available.size()==6,"actual native terrain and stocks")
	ck(request(raw,"state").hash==before.hash,"read-only snapshots preserve native state hash")
	ck(not request(raw,"view -32 -32 64 64 1").ok,"arbitrary cursor refused")
	ck(not request(raw,"step 2 1").ok and not request(raw,"step 1 513").ok,"bounded step request")
	var partial:=request(raw,"step 1 1")
	ck(partial.ok and partial.pending_days==1,"one work item leaves native day pending")
	ck(not request(raw,"step 1 1").ok and not request(raw,"view -32 -32 64 64 0").ok,"pending work cannot requeue or present partial day")
	var partial_dir:=ProjectSettings.globalize_path("user://canonical_partial_test")
	cleanup_dir(partial_dir);ck(DirAccess.make_dir_recursive_absolute(partial_dir)==OK,"private test directory")
	var partial_receipt:=request(raw,"save "+partial_dir)
	ck(partial_receipt.ok and partial_receipt.pending_days==1 and partial_receipt.day==0,"native checkpoint preserves pending day")
	var clone:Object=ClassDB.instantiate("OriginAICanonicalWorld")
	var clone_receipt:=request(clone,"load "+partial_dir)
	ck(clone_receipt.ok and request(clone,"state").hash==request(raw,"state").hash,"native pending checkpoint exact state")
	var clone_progress:=request(clone,"step 0 512")
	ck(clone_progress.ok and clone_progress.pending_days==0 and clone_progress.day==1,"native pending checkpoint resumed with larger budget")
	var calls:=0
	while partial.ok and partial.pending_days>0 and calls<100:
		partial=request(raw,"step 0 1");calls+=1
	ck(partial.ok and partial.day==1 and partial.pending_days==0,"actual budgeted native day completes")
	ck(request(raw,"state").hash==request(clone,"state").hash,"native partial save replay independent of budget")
	clone=null;cleanup_dir(partial_dir)
	raw=null
	var scene:Node=load("res://native_canonical_preview.tscn").instantiate();root.add_child(scene);await process_frame
	ck(scene.start_world("20261227").ok,"actual opt-in scene canonical native start")
	ck(scene.rows.size()==5 and scene.terrain_nodes.size()==4 and scene.session.last_state.humans==5,"actual native scene data")
	for id in scene.rows:
		ck(scene.rows[id].display_name==NAMES[int(id)-1],"real displayed name")
	var selected:String=scene.selected_id
	ck(await wait_visual(scene,selected),"actual staged citizen mesh instantiated")
	if scene.visual_nodes.has(selected):
		var actor:Node3D=scene.visual_nodes[selected]
		ck(actor.position==Preview.native_position(scene.rows[selected].native_cell) and actor.get_meta("citizen_entity_id")==selected and actor.get_meta("display_name")==NAMES[int(selected)-1],"exact native cell and authoritative render identity")
	for id in scene.rows.keys():
		ck(scene.select_citizen(id),"select actual founder "+id)
		ck(await wait_visual(scene,id),"real founder R1 visual "+id)
		if scene.visual_nodes.has(id):
			ck(scene.visual_nodes[id].position==Preview.native_position(scene.rows[id].native_cell),"no invented placement "+id)
	ck(scene.marker_nodes.size()<=scene.rows.size(),"shared-cell residents not duplicated")
	scene.inspect_close=true;scene.refresh_visuals()
	ck(await wait_visual(scene,scene.selected_id) and scene.visual_nodes.size()==1,"bounded selected close citizen R0")
	var old_state:Dictionary=scene.session.last_state.duplicate(true)
	var reply:Dictionary=scene.suggest_selected(Vector2i(1,0))
	ck(reply.ok and int(reply.reply)>0,"actual voluntary travel evaluation")
	ck(scene.session.last_state.day==old_state.day,"suggestion never advances time")
	var result:Dictionary=scene.advance_day(1)
	ck(result.ok and result.pending_days==1,"scene uses native budgeted step")
	var deadline:=Time.get_ticks_msec()+15000
	while scene.pending_step and Time.get_ticks_msec()<deadline:await process_frame
	ck(scene.session.last_state.day==1 and scene.session.last_state.pending_days==0,"scene uses completed native clock")
	ck(scene.session.last_state.hash!=old_state.hash,"native simulation state progressed")
	var checkpoint:=ProjectSettings.globalize_path("user://canonical_integration_test")
	cleanup_dir(checkpoint)
	var saved:Dictionary=scene.save_world(checkpoint)
	ck(saved.ok and saved.day==1 and saved.hash==scene.session.last_state.hash,"actual native durable checkpoint save")
	var old_key:String=scene.session.world_key
	var loaded:Dictionary=scene.load_world(checkpoint)
	ck(loaded.ok and scene.session.last_state.day==1 and scene.session.last_state.hash==saved.hash and scene.session.world_key!=old_key,"actual native restore exact hash, fresh render session")
	ck(scene.rows.size()>0,"actual render view restored")
	var hash_before_invalid:String=scene.session.last_state.hash
	var wrong_dir:=ProjectSettings.globalize_path("user://canonical_missing_checkpoint")
	ck(not scene.load_world(wrong_dir).ok and scene.session.last_state.hash==hash_before_invalid,"failed checkpoint leaves current authority unchanged")
	var native_stats:Dictionary=scene.session.entity_stats(str(scene.rows.keys()[0]))
	ck(native_stats.ok and native_stats.resources.ok and native_stats.resources.rows.size()==21 and not native_stats.resources.authoritative,"21 native read-only resource slots")
	cleanup_dir(checkpoint)
	scene.queue_free();await process_frame;await process_frame
	print("CANONICAL_NATIVE_GAMEPLAY checks=",checks," failures=",failures)
	quit(1 if failures else 0)
