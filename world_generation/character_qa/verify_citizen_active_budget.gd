extends SceneTree
const Resolver=preload("res://game/scripts/citizen_appearance_resolver.gd")
const Presenter=preload("res://game/scripts/citizen_visual_presenter.gd")
var checks:=0
var failures:=0
func ck(ok:bool,name:String)->void:
	checks+=1
	if not ok:failures+=1;push_error(name)
func _initialize()->void:call_deferred("_run")
func _ready_pack(p:Presenter,recipe:Dictionary)->bool:
	if not p.request(recipe).ok:return false
	while not p.pending.is_empty():
		await process_frame
		if not p.poll().ok:return false
	return true
func _run()->void:
	var r:=Resolver.new()
	ck(r.load_catalog(),"checked actual catalog")
	var s:Dictionary={"entity_id":"budget-test","species_id":"SPC-000001","visual_stage":"adult","sex":"male","founder_key":"om","display_name":"Om","appearance_seed":"1"}
	var close:=r.resolve(s,"actual-budget-world","R0")
	var normal:=r.resolve(s,"actual-budget-world","R1")
	ck(close.ok and normal.ok,"actual checked founder tiers")
	var p:=Presenter.new()
	if not await _ready_pack(p,close):
		ck(false,"actual GLB loaded");quit(1);return
	var actors:Array[Node3D]=[]
	for n in Presenter.MAX_ACTIVE_CLOSE:
		var recipe:=close.duplicate(true);recipe.entity_id="budget-%d"%n
		var result:=p.instantiate_ready(recipe)
		ck(result.ok,"close actor in checked budget")
		if result.ok:actors.append(result.actor)
	ck(p.active_budget().close==Presenter.MAX_ACTIVE_CLOSE,"close active budget tracked")
	ck(not p.instantiate_ready(close).ok,"ninth close actor refused")
	p.clear_cache()
	ck(p.active_budget().close==Presenter.MAX_ACTIVE_CLOSE,"cache clear does not erase live actors")
	ck(await _ready_pack(p,close),"reload verified pack")
	ck(not p.instantiate_ready(close).ok,"cannot bypass close budget via cache clear")
	if not actors.is_empty():actors.pop_back().free()
	ck(p.active_budget().close==Presenter.MAX_ACTIVE_CLOSE-1,"freed actor releases budget")
	var ok:=p.instantiate_ready(close)
	ck(ok.ok,"close actor allowed after actual free")
	if ok.ok:actors.append(ok.actor)
	ck(await _ready_pack(p,normal),"normal pack available")
	var wrong:=normal.duplicate(true)
	wrong.lod.triangles=1
	ck(not p.instantiate_ready(wrong).ok,"forged triangle count rejected against actual mesh")
	var small:=p.instantiate_ready(normal)
	ck(small.ok,"normal tier still allowed at close cap")
	if small.ok:actors.append(small.actor)
	for actor in actors:actor.free()
	ck(p.active_budget().actors==0,"all weak actor budgets released")
	print("CITIZEN ACTIVE RENDER BUDGET checks=",checks," failures=",failures)
	quit(1 if failures else 0)
