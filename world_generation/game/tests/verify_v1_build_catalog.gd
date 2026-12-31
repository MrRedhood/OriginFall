extends "res://game/tests/verify_construction.gd"
const Session=preload("res://game/scripts/independent_session.gd")
const VariantCatalog=preload("res://game/scripts/v1_variant_catalog.gd")
const Menu=preload("res://game/ui/build_catalog.gd")
const Art=preload("res://game/ui/colony_art.gd")
const Footprint=preload("res://game/scripts/site_footprint_preview.gd")
const Geometry=preload("res://game/scripts/physical_screen_geometry.gd")
const Target:="BLD-001301"

class Ground extends FixtureWorld:
	func geodesic(lat:float,lon:float,east:float,north:float)->Array:
		return [lat+north/radius,lon+east/radius]

class VirtualGround extends Ground:
	func virtual_contract()->String:return "originfall.virtual_square.v1"

func frames()->void:
	for i in 6:await process_frame

func touch_strip(start:Vector2,finish:Vector2)->void:
	var press:=InputEventScreenTouch.new()
	press.position=start;press.pressed=true
	root.push_input(press,false);await process_frame
	for i in range(1,7):
		var drag:=InputEventScreenDrag.new()
		drag.position=start.lerp(finish,float(i)/6.0)
		drag.relative=(finish-start)/6.0
		root.push_input(drag,false);await process_frame
	var release:=InputEventScreenTouch.new()
	release.position=finish;release.pressed=false
	root.push_input(release,false);await frames()

func run()->void:
	var legacy:=Session.new()
	var legacy_world:=Ground.new()
	check(legacy.configure(legacy_world) and legacy.construction.definitions().size()==118,"Legacy 118 definitions remain unchanged")
	var w:=VirtualGround.new()
	var session:=Session.new()
	check(session.configure(w),"Actual independent owner accepts verified V1 append")
	if not session.ready:quit(1);return
	var definitions:Array=session.construction.definitions()
	check(definitions.size()==153,"118 original +35 exact visual housing variants")
	var homes:=definitions.filter(func(row):return row.role=="shelter")
	check(homes.size()==50,"50 actual housing definitions, not view-only cards")
	var old_fingerprint:String=legacy.construction.catalog_fingerprint()
	check(session.construction._predecessor_definition_ids(old_fingerprint).size()==118,"Exact legacy catalog fingerprint remains valid")
	var forged_base:Dictionary=legacy.definitions.duplicate(true)
	for d in forged_base.records:
		if d.id=="BLD-000015":d.capacity+=1
	check(VariantCatalog.expand(forged_base).is_empty(),"Reject variant whose capacity differs from authoritative archetype")
	var doc:=VariantCatalog.read()
	check(doc.get("records",[]).size()==35 and doc.get("variant_packs",[]).size()==7,"Exact variant record and pack count")
	if doc.is_empty():quit(1);return
	for d in doc.records:
		var base:Dictionary=legacy.construction.definition(d.archetype_id)
		var actual:Dictionary=session.construction.definition(d.id)
		check(actual==d and not base.is_empty(),"Exact authoritative definition "+d.id)
		for field in ["stages","maintenance","capacity","era","role","techs","site_rule","max_slope_deg","wear_per_day","workstation_tags"]:
			check(actual[field]==base[field],"Shared mechanics "+d.id+" "+field)
		check(actual.site_width_m>=base.site_width_m and actual.site_depth_m>=base.site_depth_m and actual.site_width_m<=base.site_width_m*1.2 and actual.site_depth_m<=base.site_depth_m*1.2,"Conservative site footprint "+d.id)

	var index:=Art.v1_index()
	check(index.get("cards",{}).size()==153 and index.get("rendered_count")==152 and index.get("authored_building_render_count")==151 and index.get("procedural_reference_render_count")==1 and index.get("procedural_symbol_count")==1,"151 authored building renders, one dirt-road reference render, one path symbol")
	if index.is_empty():quit(1);return
	for d in definitions:
		var pic:=Art.v1_picture(d.id)
		check(pic!=null,"Actual compact card "+str(d.id))
		if pic is AtlasTexture:
			check(pic.atlas.get_size()==Vector2(1024,1024) and pic.region.size==Vector2(128,128) and pic.filter_clip,"Bounded atlas cell "+str(d.id))
	# Use actual owner and stock for all commands; this level ground fixture
	# excludes vegetation so we can isolate exact construction transactions.
	var stock=Production.new(session.catalog)
	var authority=Construction.new()
	check(authority.configure(w,stock,session.definitions),"Isolated actual construction authority")
	var selected:Dictionary=authority.definition(Target)
	add_materials(stock,selected,"v1-adobe")
	var before:Dictionary=authority.snapshot()
	var stock_before:Dictionary=stock.inventory_snapshot()
	var panel:=PanelScript.new()
	var parent:=Control.new()
	root.add_child(parent);parent.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	parent.add_child(panel)
	var view:=Menu.new()
	view.configure(parent,panel);panel.catalog=view
	check(view.set_v1_mode(true),"V1 roster and previews verified")
	var presenter:=PresenterScript.new()
	root.add_child(presenter)
	check(presenter.bind(w,authority),"Approved V1 variant pack allowlist bound to owner")
	var footprint:=Footprint.new();root.add_child(footprint);footprint.presenter=presenter
	panel.site_preview_changed.connect(func(q):
		if q.is_empty():footprint.clear()
		else:footprint.show_quote(w,q,0))
	ctx={"lat":0.0,"lon":0.0,"day":0,"techs":["stone_tools"],"era":"Stone Age","camp":true}
	check(panel.bind(authority,stock,func():return ctx),"Real build menu source/list/command bound")
	view.open();await frames()
	check(view.entries.size()==153 and view.matches.size()==153 and view.exteriors.is_empty(),"Only active roster, no cold gallery")
	check(view._v1_error.is_empty(),"No unavailable active definitions")
	var locked_seen:=false;var sorted:=true
	for d in view.entries:
		if view.locked.has(d.id) or d.survey_only:locked_seen=true
		elif locked_seen:sorted=false
	check(sorted and locked_seen,"Unlocked cards precede locked cards")
	view._filter("Homes");await frames()
	check(view.matches.size()==50,"50 actual Homes cards")
	for screen in [Vector2i(640,320),Vector2i(960,540),Vector2i(1600,720)]:
		root.size=screen;await frames()
		var bounds:=Rect2(Vector2.ZERO,root.get_visible_rect().size).grow(2)
		print("V1_LAYOUT ",screen," frame=",view.frame.get_global_rect()," scroll=",view.scroll.size," active=",view._active_tiles.size())
		check(bounds.encloses(view.frame.get_global_rect()) and bounds.encloses(view.preview.get_global_rect()),"Menu in phone viewport")
		check(view.scroll.size.y>=105 and view.info.size.y>45,"Readable card strip and info")
		check(view.grid.get_child_count()<48,"Visible-window card count bounded")
		check(view.preview.size.y*Geometry.screen_from_local(view.preview).y.length()>=47.5,"Preview action at least 48px touch height")
		check(view.close_button.size.y*Geometry.screen_from_local(view.close_button).y.length()>=47.5,"Close action at least 48px touch height")
		view.scroll.scroll_horizontal=0;await frames()
		var start:=Geometry.point(view.scroll,Vector2(view.scroll.size.x*.8,view.scroll.size.y*.35))
		var finish:=Geometry.point(view.scroll,Vector2(view.scroll.size.x*.22,view.scroll.size.y*.35))
		await touch_strip(start,finish)
		check(view.scroll.scroll_horizontal>0,"Real touch swipe scrolls horizontally without placement")
		view.scroll.scroll_horizontal=int(view.scroll.get_h_scroll_bar().max_value);await frames()
		check(view._active_tiles.has(49) and not view._active_tiles.has(0),"Swipe to final housing card, release early cards")
	view.search.text=Target;view._populate();await frames()
	check(view.matches.size()==1 and view.selection.id==Target and view.preview.disabled,"Actual Bronze Age housing variant locked in Stone Age")
	check(view._active_tiles.has(0) and view._active_tiles[0].stock_badge.is_empty(),"Locked card cannot advertise stock readiness")
	check("Bronze Age" in view.info.text and "Shared housing rules" in view.info.text and "alluvial" in view.info.text.to_lower(),"Variant displays actual shared prerequisites and costs")
	view.preview.pressed.emit()
	check(authority.snapshot()==before and stock.inventory_snapshot()==stock_before,"Locked card cannot mutate owner")
	view.search.text="BLD-000006";view._populate();await frames()
	check(view.matches.is_empty() and view.preview.disabled,"Archived Pit House omitted from V1 build menu")
	ctx.era="Bronze Age";ctx.techs=selected.techs
	view.open();view.search.text=Target;view._populate();await frames()
	check(view.selection.id==Target and not view.preview.disabled and view.hero.texture is AtlasTexture,"Unlocked real authored variant card")
	var tile=view._active_tiles.get(0)
	check(tile!=null and tile.stock_badge=="All stock" and "site and labor still need review" in tile.stock_tip,"Funded visible card distinguishes stock from site approval")
	var first_resource:String=str(selected.stages[0].materials.keys()[0])
	var first_qty:int=stock.available(first_resource)
	check(first_qty>0 and stock.reserve_inputs({first_resource:first_qty},"test:card-first-hold"),"Actual reserve removes first-stage available stock")
	view._refresh_access()
	check(tile.stock_badge=="Need stock" and not view.preview.disabled,"Live first-stage shortage badge; reviewing a site remains allowed")
	ctx["origincoin"]={"active":true,"public_balance":0};view._refresh_access(true)
	tile=view._active_tiles.get(0)
	check(tile!=null and tile.stock_badge=="Need stock" and not tile.stock_tip.contains("OriginCoin") and not view.preview.disabled,"Actual stock shortage alone; zero player funds are not a construction blocker")
	check(stock.release_reservation("test:card-first-hold"),"Release the actual reserved inventory")
	view._refresh_access()
	check(tile.stock_badge=="All stock" and not tile.stock_tip.contains("OriginCoin"),"Restored real stock covers the plan even at zero player funds")
	var material_tip:String=tile.stock_tip
	ctx.origincoin.public_balance=99999;view._refresh_access()
	check(tile.stock_badge=="All stock" and tile.stock_tip==material_tip,"Wallet wealth has no role in material-readiness card")
	var later_resource:="alluvial_clay"
	check(not selected.stages[0].materials.has(later_resource) and stock.reserve_inputs({later_resource:stock.available(later_resource)},"test:card-later-hold"),"Actual later-stage shortage kept separate")
	view._refresh_access()
	check(tile.stock_badge=="Stage 1 OK","Only first stage covered, no complete-project claim")
	check(stock.release_reservation("test:card-later-hold"),"Actual later-stage stock released")
	ctx.erase("origincoin");view._refresh_access(true)
	check(stock.inventory_snapshot()==stock_before and authority.snapshot()==before,"All stock badges read-only and preserve the authoritative plan")
	view.preview.pressed.emit();await frames()
	check(not view.visible and panel._review_mode and panel._current_def==Target,"Card opens exact variant site placement")
	check(authority.snapshot()==before and stock.inventory_snapshot()==stock_before,"Site preview has no construction/inventory side effect")
	for i in 600:
		if footprint.ghost.visible:break
		await create_timer(.01).timeout
	check(footprint.ghost.visible and footprint.ghost.mesh==presenter.preview_mesh(Target),"Actual variant mesh, not parent archetype or placeholder")
	panel._rotate_review()
	check(is_equal_approx(footprint.ghost.rotation.y,-PI/2),"Actual cardinal variant placement")
	panel._rotate_review();panel._rotate_review();panel._rotate_review()
	check(not panel._place.disabled,"Valid real reviewed site can plan")
	panel._place.pressed.emit()
	check(authority.instance_count()==1 and authority.list_instances()[0].definition_id==Target,"Placement preserves selected stable visual ID")
	var instances:Array=authority.list_instances()
	if not instances.is_empty():
		var instance_id:String=instances[0].id
		check(authority.set_crew(instance_id,2).ok and advance(authority,200,32) and authority.is_operational(instance_id),"Finite material staged variant construction")
		var saved:=authority.snapshot()
		var saved_stock:=stock.snapshot()
		var other_stock=Production.new(session.catalog)
		var other=Construction.new()
		check(other_stock.restore(saved_stock) and other.configure(w,other_stock,session.definitions) and other.restore(saved),"Paired authoritative variant save restores")
		check(other.list_instances()[0].definition_id==Target and stock.audit().valid,"Variant ID and material conservation persisted")
	for d in doc.records:
		var mesh:Mesh
		for i in 400:
			mesh=presenter.preview_mesh(d.id)
			if mesh!=null:break
			await create_timer(.01).timeout
		check(mesh!=null,"Actual approved GLB preview "+d.id)
		if mesh!=null:
			var bounds:=mesh.get_aabb()
			check(absf(bounds.position.x)<=d.site_width_m*.5+.01 and absf(bounds.end.x)<=d.site_width_m*.5+.01 and absf(bounds.position.z)<=d.site_depth_m*.5+.01 and absf(bounds.end.z)<=d.site_depth_m*.5+.01,"Imported footprint containment "+d.id)
	view.set_v1_mode(false)
	panel.bind(legacy.construction,legacy.production,func():return ctx)
	panel.show()
	view.open();view.search.clear();view._filter("All");await frames()
	if Art.legacy_gallery_available():
		check(view.entries.size()==118 and view.exteriors.size()==2044 and view.matches.size()==2162,"Legacy full art browser remains available")
	else:
		check(view.entries.size()==118 and view.exteriors.is_empty() and view.matches.size()==118,"V1-only stage retains all legacy gameplay cards without cold art")
		for d in view.entries:check(Art.picture(d.id)!=null,"Compact fallback for legacy blueprint "+d.id)
	parent.queue_free();footprint.queue_free();presenter.queue_free()
	await frames()
	print("V1_BUILD_CATALOG_QA checks=%d failures=%d"%[tested,failed])
	quit(1 if failed else 0)
