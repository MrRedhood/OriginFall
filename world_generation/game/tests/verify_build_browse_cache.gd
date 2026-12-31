extends SceneTree
const Session=preload("res://game/scripts/independent_session.gd")
const World=preload("res://game/scripts/virtual_world.gd")
const Art=preload("res://game/ui/colony_art.gd")
const Menu=preload("res://game/ui/build_catalog.gd")
const Desk=preload("res://game/scripts/construction_panel.gd")
const Playability=preload("res://game/scripts/city_playability.gd")
const Housing=preload("res://game/scripts/city_housing_expansion.gd")
const Camp=preload("res://game/scripts/settler_camp.gd")
var checks:=0
var failures:=0
func check(ok:bool,msg:String)->bool:
	checks+=1
	if not ok:failures+=1;printerr("FAIL "+msg)
	return ok
func _initialize()->void:call_deferred("run")
func count(c:Dictionary)->int:
	var total:=0
	for n in c.values():total+=int(n)
	return total
func digest(texture:Texture2D)->String:
	return texture.get_image().get_data().hex_encode().sha256_text() if texture!=null else ""
func run()->void:
	var compact:bool="--compact" in OS.get_cmdline_user_args()
	ProjectSettings.set_setting("application/config/v1_content_tier","v1" if compact else "legacy")
	var w:=World.new();var s:=Session.new()
	if not check(w.configure_virtual(20261230) and s.configure(w),"Actual developer authority"):quit(1);return
	var ctx_point:Array=[]
	for z in range(50000,1450000,50000):
		for x in range(50000,1450000,50000):
			var pos:Array=w.from_global_meters(float(x),float(z))
			if Camp.site(w,pos[0],pos[1]).is_empty():ctx_point=pos;break
		if not ctx_point.is_empty():break
	if not check(not ctx_point.is_empty() and s.found_camp(ctx_point[0],ctx_point[1]),"Actual starter settlement"):quit(1);return
	var owner_before:=JSON.stringify([s.construction.snapshot(),s.production.snapshot(),s.research.snapshot()],"",true,true)
	var num:=0
	for d in s.construction.definitions():
		if Playability.building(d,s.catalog,s.construction).status!=Playability.PLAYABLE:continue
		if (Art.v1_picture(d.id) if compact else Art.picture(d.id))!=null:num+=1
	var before:=Art.browse_cache_counts()
	check(num>800 and count(before)>Art.BROWSE_CACHE_TRIM_THRESHOLD,"Actual wide browse warms four owner caches")
	check(before.houses<=32 and before.industry<=48 and before.recipes<=24,"Original per-provider limits preserved")
	var p:=Control.new();root.add_child(p)
	var desk:=Desk.new();p.add_child(desk)
	if not check(desk.bind(s.construction,s.production,func():return s.context(ctx_point[0],ctx_point[1])),"Actual read-only presentation owner"):quit(1);return
	var view:=Menu.new();view.configure(p,desk);desk.catalog=view
	if compact and not check(view.set_v1_mode(true),"Actual compact V1 card roster"):quit(1);return
	view.open();await process_frame
	check(view.visible and view._valid_owner(),"Actual opened authoritative menu")
	before=Art.browse_cache_counts()
	var house_id:String=Housing._picture_lru[0] if not Housing._picture_lru.is_empty() else ""
	if not check(not house_id.is_empty(),"Actual oldest retained housing card"):quit(1);return
	var held:Texture2D=Housing._pictures[house_id]
	var pixels:=digest(held)
	var mesh:=Housing.mesh(house_id)
	var mesh_count:int=Housing.cache_stats().meshes
	check(is_instance_valid(view._browse_cache_timer) and view._browse_cache_timer.one_shot and is_equal_approx(view._browse_cache_timer.wait_time,20.0) and view._browse_cache_timer.process_mode==Node.PROCESS_MODE_ALWAYS,"Real idle timer, not a frame poll")
	view._browse_cache_timer.wait_time=.05
	view.hide();view.open();await process_frame
	await create_timer(.12,true).timeout
	check(view.visible and Art.browse_cache_counts()==before and view._browse_cache_timer.is_stopped(),"Immediate authoritative reopen cancels idle trim, keeps warm cards")
	view.hide()
	await create_timer(.12,true).timeout
	var after:=Art.browse_cache_counts()
	check(count(after)<count(before) and after.houses<=8 and after.industry<=12 and after.civic<=8 and after.recipes<=8,"Actual hidden panel idle trim releases cold card cache owners")
	check(not Housing._pictures.has(house_id),"Cold oldest asset removed from retained image cache")
	check(digest(held)==pixels and not pixels.is_empty(),"Other existing texture references retain valid previously drawn pixels")
	check(Housing.mesh(house_id)==mesh and Housing.cache_stats().meshes==mesh_count,"Placed mesh cache unaffected")
	check(Art.trim_cold_browse_cache()==0,"Warm subset is stable, repeated trim no work")
	var rebuilt:=Art.v1_picture(house_id) if compact else Art.picture(house_id)
	check(rebuilt!=null and digest(rebuilt)==pixels and rebuilt!=held,"Reopened cold card regenerates exact original pixels")
	check(Housing._pictures.size()<=32 and Housing._picture_lru.size()==Housing._pictures.size(),"Reopened LRU consistent and bounded")
	check(JSON.stringify([s.construction.snapshot(),s.production.snapshot(),s.research.snapshot()],"",true,true)==owner_before,"UI texture lifetime changes no game owner")
	print("BUILD_BROWSE_CACHE_QA checks=",checks," failures=",failures," compact=",compact," cards=",num," cached_before=",count(before)," cached_after=",count(after)," released_nominal_rgba_bytes=",65536*(count(before)-count(after)))
	p.queue_free();await process_frame;quit(1 if failures else 0)
