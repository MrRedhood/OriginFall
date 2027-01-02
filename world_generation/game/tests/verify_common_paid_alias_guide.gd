extends SceneTree
const Profiles=preload("res://game/scripts/asset_profiles.gd")
const Guide=preload("res://game/scripts/recipe_book_panel.gd")
const Desk=preload("res://game/scripts/construction_panel.gd")
const ProfileText=preload("res://game/scripts/asset_profile_panel.gd")
const Session=preload("res://game/scripts/independent_session.gd")
const World=preload("res://game/scripts/virtual_world.gd")
const Camp=preload("res://game/scripts/settler_camp.gd")
const Menu=preload("res://game/ui/build_catalog.gd")
const Classifier=preload("res://game/scripts/city_playability.gd")
const Market=preload("res://game/scripts/city_starter_market.gd")
const Metals=preload("res://game/scripts/city_commissioned_metal_stock.gd")
const Geo=preload("res://game/scripts/physical_screen_geometry.gd")
const Variants=preload("res://game/scripts/city_manual_workshop_variants.gd")
const OwnedStores=preload("res://game/scripts/city_owned_storage_variants.gd")
const LINKS:=[[Metals.BLOOM_VISUAL,Metals.BLOOM,"family_4_industry"]]
var checks:=0
var failures:=0
func ck(ok:bool,label:String)->bool:
	checks+=1
	if not ok:failures+=1;printerr("FAIL "+label)
	return ok
func _initialize()->void:call_deferred("run")
func _safe_camp(w)->Array:
	for z in range(50000,1450000,50000):
		for x in range(50000,1450000,50000):
			var point:Array=w.from_global_meters(float(x),float(z))
			if Camp.site(w,point[0],point[1]).is_empty():return point
	return []
func _state(s)->String:return JSON.stringify([s.construction.snapshot(),s.production.snapshot(),s.research.snapshot()],"",true,true)
func _click(control:Control)->void:
	var point:=Geo.point(control,control.size*.5)
	ck(Rect2(Vector2.ZERO,Vector2(root.size)).has_point(point),"Physical compact asset review button in viewport")
	for down in [true,false]:
		var event:=InputEventMouseButton.new();event.button_index=MOUSE_BUTTON_LEFT;event.pressed=down;event.position=point;event.global_position=point
		root.push_input(event,false);await process_frame
func _tier(tier:String)->void:
	ProjectSettings.set_setting("application/config/v1_content_tier",tier)
	var w:=World.new();var s:=Session.new()
	if not ck(w.configure_virtual(20261230) and s.configure(w),"Actual V2 owner "+tier):return
	var pos:=_safe_camp(w)
	if not ck(not pos.is_empty() and s.found_camp(pos[0],pos[1]),"Ordinary starter city "+tier):return
	var before:=_state(s)
	var profiles:=Profiles.new(s.catalog)
	var static_profiles:Dictionary={}
	for link in LINKS:
		static_profiles[link[0]]=profiles.definition(link[0])
		ck(not static_profiles[link[0]].is_empty() and not profiles.inspect(link[0]).has("related_blueprint_id"),"Unbound static reference has no related action "+str(link[0]))
	var guide:=Guide.new();root.add_child(guide)
	guide.asset_catalog=profiles;guide.bind(s.catalog);guide.set_mobile_touch_style(64,14)
	guide.position=Vector2.ZERO;guide.size=root.get_visible_rect().size
	profiles.construction_catalog=s.construction;profiles.bind_gameplay_scope(w,null,s.production)
	guide.bind_workshop(s.construction,s.production,func():return s.context(pos[0],pos[1]))
	var desk:=Desk.new();root.add_child(desk)
	if not ck(desk.bind(s.construction,s.production,func():return s.context(pos[0],pos[1])),"Actual read-only construction review owner"):return
	desk.hide()
	var requests:Array[String]=[]
	guide.asset_build_requested.connect(func(id:String):
		requests.append(id)
		if desk.select_building_definition(id):desk.show())
	for link in LINKS:
		var original:String=link[0];var target:String=link[1];var gate:String=link[2]
		var p:=profiles.inspect(original)
		ck(p.get("related_blueprint_id","")==target and p.get("related_blueprint_scope","")=="current_city" and p.get("construction_reference_only",false) and p.gameplay_connection.kind=="reference","Exact old reference and bound current-city paid alias "+original)
		ck(profiles.definition(original)==static_profiles[original] and s.construction.research_family(target)==gate and Classifier.building(s.construction.definition(target),s.catalog,s.construction).status==Classifier.PLAYABLE,"Immutable original and exact live target/gate "+target)
		var description:=ProfileText.profile_text(p)
		ck(description.contains("Related paid blueprint") and description.contains("this city's content tier") and not description.contains("separate developer/V2 paid plan") and description.contains("reference estimate — no placement"),"Correct common content scope and historical reference "+original)
		ck(not desk.select_building_definition(original),"Original cannot enter paid site directly "+original)
		desk.hide()
		if not ck(guide.open_asset_reference(original) and guide.selected_id==original and guide._asset_build_button.visible and guide._asset_build_button.text=="Review related blueprint" and guide.detail.text.contains(p.related_blueprint_name) and not guide.detail.text.contains(target),"Actual review action "+original):continue
		await process_frame
		guide.browser_scroll.ensure_control_visible(guide._asset_build_button);await process_frame
		ck((Geo.point(guide._asset_build_button,guide._asset_build_button.size)-Geo.point(guide._asset_build_button,Vector2.ZERO)).y>=48 and guide.wants_fullscreen_guide(320),"48px mobile target "+original)
		await _click(guide._asset_build_button)
		ck(requests.size()>0 and requests.back()==target and desk.visible and desk._current_def==target,"Physical guide selects exact paid blueprint "+target)
		if not gate.is_empty():ck(desk._place.disabled,"Normal research/era still locks site "+target)
		else:ck(not s.context(pos[0],pos[1]).research_gates.has(target),"No invented market gate")
		desk.hide()
	# The historical charcoal pit exterior is now an exact paid Industrial
	# manual workshop. Keep the Neolithic commissioned alternative separate.
	var charcoal:=profiles.inspect(Metals.PIT_VISUAL)
	var charcoal_def:Dictionary=s.construction.definition(Metals.PIT_VISUAL)
	ck(Variants.matches(charcoal_def) and charcoal_def.era=="Industrial" and s.construction.research_family(Metals.PIT_VISUAL)=="family_7_industry" and Variants.recipe_ids(Metals.PIT_VISUAL)==["primitive_pit_charcoal_stock"],"Exact activated charcoal workshop and ordinary gate "+tier)
	ck(Classifier.building(charcoal_def,s.catalog,s.construction).status==Classifier.PLAYABLE and not charcoal.get("construction_reference_only",false) and not charcoal.has("related_blueprint_id"),"Activated original no longer reference-only "+tier)
	ck(s.construction.definition(Metals.PIT).era=="Neolithic" and s.construction.research_family(Metals.PIT)=="family_1_energy" and Classifier.building(s.construction.definition(Metals.PIT),s.catalog,s.construction).status==Classifier.PLAYABLE,"Distinct earlier paid charcoal pit still available "+tier)
	var alias:=profiles.related_blueprint_id(Metals.PIT_VISUAL,s.construction)
	var opened:=guide.open_asset_reference(Metals.PIT_VISUAL)
	ck(alias.is_empty() and opened and guide._asset_build_button.visible and guide._asset_build_button.text=="Review blueprint","Actual active workshop review not an alias "+tier)
	await process_frame
	guide.browser_scroll.ensure_control_visible(guide._asset_build_button);await process_frame
	ck((Geo.point(guide._asset_build_button,guide._asset_build_button.size)-Geo.point(guide._asset_build_button,Vector2.ZERO)).y>=48 and guide.wants_fullscreen_guide(320),"48px active charcoal review target "+tier)
	await _click(guide._asset_build_button)
	ck(requests==[Metals.BLOOM,Metals.PIT_VISUAL] and desk.visible and desk._current_def==Metals.PIT_VISUAL and desk._place.disabled,"Only exact two paid requests; Industrial gate remains locked "+tier)
	desk.hide()
	# The original market visual now owns a different Copper Age paid
	# general store. Do not send a direct store review to starter market.
	var store:=profiles.inspect(Market.VISUAL)
	var store_def:Dictionary=s.construction.definition(Market.VISUAL)
	ck(OwnedStores.has(Market.VISUAL) and OwnedStores.gate(Market.VISUAL)=="family_2_industry" and s.construction.research_family(Market.VISUAL)==OwnedStores.gate(Market.VISUAL) and Classifier.building(store_def,s.catalog,s.construction).effects==["owned_storage","local_cargo_transfer"],"Exact direct paid general store/cargo owner "+tier)
	ck(store.gameplay_connection.kind=="build" and not store.get("construction_reference_only",false) and not store.has("related_blueprint_id") and profiles.related_blueprint_id(Market.VISUAL,s.construction).is_empty(),"Active general store never aliases starter market "+tier)
	ck(s.construction.definition(Market.ID)==Market.definition(Market.ID) and s.construction.research_family(Market.ID).is_empty() and Classifier.building(s.construction.definition(Market.ID),s.catalog,s.construction).effects.has("owned_market_distribution"),"Separate unlocked starter market owner "+tier)
	if ck(guide.open_asset_reference(Market.VISUAL) and guide._asset_build_button.visible and guide._asset_build_button.text=="Review blueprint","Actual direct store review "+tier):
		await process_frame
		guide.browser_scroll.ensure_control_visible(guide._asset_build_button);await process_frame
		await _click(guide._asset_build_button)
		ck(requests==[Metals.BLOOM,Metals.PIT_VISUAL,Market.VISUAL] and desk.visible and desk._current_def==Market.VISUAL and desk._place.disabled,"Physical direct store remains normal locked gate "+tier)
	desk.hide()
	ck(desk.select_building_definition(Market.ID) and desk._current_def==Market.ID and not s.context(pos[0],pos[1]).research_gates.has(Market.ID),"Separate starter market direct plan selection, not a guide redirect "+tier)
	desk.hide()
	# End on a real alias so the stale owner test below still exercises it.
	ck(guide.open_asset_reference(Metals.BLOOM_VISUAL),"Restore genuine alias for stale owner test")
	await process_frame
	var owner_alt:=Session.new();ck(owner_alt.configure(w),"Fresh independent alternate owner")
	profiles.construction_catalog=owner_alt.construction;profiles.bind_gameplay_scope(w,null,owner_alt.production)
	# The old visible button is deliberately stale, before the guide rebind.
	guide._asset_build_button.pressed.emit()
	ck(requests.size()==3 and profiles.related_blueprint_id(Metals.BLOOM_VISUAL,s.construction).is_empty(),"Mismatched owner stale click cannot emit")
	# Tampered test-only owner gate cannot borrow the real relation.
	for link in LINKS:
		owner_alt.construction._research_gates[link[1]]="family_1_food"
		ck(profiles.related_blueprint_id(link[0],owner_alt.construction).is_empty(),"Wrong exact gate cannot link "+str(link[0]))
	profiles.construction_catalog=s.construction;profiles.bind_gameplay_scope(w,null,s.production)
	guide.bind_workshop(s.construction,s.production,func():return s.context(pos[0],pos[1]))
	ck(guide.open_asset_reference("BLD-003971") and not guide._asset_build_button.visible,"Unrelated historical shell has no inferred action")
	guide._asset_build_button.pressed.emit()
	ck(requests.size()==3,"Unrelated reference cannot emit")
	guide.hide()
	var parent:=Control.new();root.add_child(parent);parent.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var menu:=Menu.new();menu.configure(parent,desk);desk.catalog=menu
	ck(menu.set_v1_mode(tier=="v1"),"Actual build catalog tier")
	menu.open();await process_frame
	menu.search.text=Market.VISUAL;menu._populate()
	ck(menu.matches.size()==1 and menu.matches[0].id==Market.ID and menu.selection.id==Market.ID and not menu.preview.disabled,"Exact historical market ID reveals active starter blueprint, no All plans required")
	menu.all_plans.button_pressed=true;menu._refresh_access(true)
	menu.search.text=Market.VISUAL;menu._populate()
	var store_hits:Array=menu.matches.map(func(d):return d.id)
	ck(Market.VISUAL in store_hits and Market.ID in store_hits,"Both distinct paid store and starter market remain searchable "+tier)
	for d in menu.matches:
		if d.id==Market.VISUAL:ck(d.get("playability")==Classifier.PLAYABLE and menu.locked.has(d.id),"Store card playable but correctly locked "+tier)
		if d.id==Market.ID:ck(d.get("playability")==Classifier.PLAYABLE and not menu.locked.has(d.id),"Starter market remains separately unlocked "+tier)
	for link in LINKS:
		menu.search.text=link[0];menu._populate()
		var hits:Array=menu.matches.map(func(d):return d.id)
		ck(link[0] in hits and link[1] in hits,"All plans search preserves original and exact paid alias "+str(link[0]))
		for d in menu.matches:
			if d.id==link[0]:ck(d.get("playability")==Classifier.REFERENCE,"Original search card stays reference only")
			if d.id==link[1] and not str(link[2]).is_empty():ck(menu.locked.has(d.id),"Search result retains normal locked gate "+d.id)
	menu.search.text=Metals.PIT_VISUAL;menu._populate()
	var charcoal_hits:Array=menu.matches.map(func(d):return d.id)
	ck(Metals.PIT_VISUAL in charcoal_hits and Metals.PIT in charcoal_hits,"Both paid charcoal plans retain search identity")
	for d in menu.matches:
		if d.id in [Metals.PIT_VISUAL,Metals.PIT]:ck(d.get("playability")==Classifier.PLAYABLE and menu.locked.has(d.id),"Distinct paid charcoal plan remains correctly locked "+str(d.id))
	ck(_state(s)==before,"No placement, research, stock or owner mutation across related clicks and search "+tier)
	parent.queue_free();guide.queue_free();desk.queue_free();await process_frame
func run()->void:
	root.size=Vector2i(640,320);root.content_scale_size=Vector2i(640,320);Input.use_accumulated_input=false
	await process_frame
	var prior:Variant=ProjectSettings.get_setting("application/config/v1_content_tier","legacy")
	var tiers:Array=["v1"] if prior=="v1" else ["legacy","v1"]
	for tier in tiers:await _tier(tier)
	ProjectSettings.set_setting("application/config/v1_content_tier",prior)
	print("COMMON_PAID_ALIAS_GUIDE_QA checks=",checks," failures=",failures," aliases=1 activated_workshops=1 activated_stores=1 tiers=",tiers.size())
	quit(1 if failures else 0)
