extends "res://game/tests/verify_construction.gd"
const Session=preload("res://game/scripts/independent_session.gd")
const CatalogView=preload("res://game/ui/build_catalog.gd")
const Footprint=preload("res://game/scripts/site_footprint_preview.gd")
const Art=preload("res://game/ui/colony_art.gd")
class Ground extends FixtureWorld:
	func geodesic(lat:float,lon:float,east:float,north:float)->Array:
		return [lat+north/radius,lon+east/radius]
func frames()->void:
	for i in 6:await process_frame
func run()->void:
	var w:=Ground.new()
	var s:=Session.new()
	check(s.configure(w),"Actual expanded owner")
	if not s.ready:quit(1);return
	var panel:=PanelScript.new()
	var parent:=Control.new()
	root.add_child(parent);parent.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	parent.add_child(panel)
	var view:=CatalogView.new()
	view.configure(parent,panel);panel.catalog=view
	var presenter:=PresenterScript.new();root.add_child(presenter)
	var footprint:=Footprint.new();root.add_child(footprint);footprint.presenter=presenter
	check(presenter.bind(w,s.construction),"Verified exterior source")
	ctx={"lat":0.0,"lon":0.0,"day":0,"techs":["stone_tools"],"era":"Stone Age"}
	panel.site_preview_changed.connect(func(q):
		if q.is_empty():footprint.clear()
		else:footprint.show_quote(w,q,0))
	check(panel.bind(s.construction,s.production,func():return ctx),"Workshop binding")
	var before:Dictionary=s.construction.snapshot()
	view.open()
	check(view.grid.get_child_count()==118,"115 blueprints and three surveys")
	for d in view.entries:check(Art.picture(d.id)!=null,d.name)
	for screen in [Vector2i(640,320),Vector2i(960,540),Vector2i(1600,720)]:
		root.size=screen;await frames()
		var bounds:=Rect2(Vector2.ZERO,root.get_visible_rect().size).grow(2)
		print("LAYOUT ",screen," frame=",view.frame.get_global_rect()," grid=",view.scroll.size," info=",view.info.size)
		check(bounds.encloses(view.frame.get_global_rect()) and bounds.encloses(view.preview.get_global_rect()),"Frame and preview in bounds")
		check(view.scroll.size.y>=105 and view.info.size.y>45,"Grid and details usable")
	for tab in view.tabs:
		tab.pressed.emit();check(view.grid.get_child_count()>0,"Category "+tab.tooltip_text)
	view._filter("All");view.search.text="hospital";view._populate()
	check(view.selection.id=="PBL-000039" and "200 m" in view.info.text,"Dedicated general hospital")
	view.preview.pressed.emit();await frames()
	check(footprint.ghost.mesh==Art.SURVEY_MESH["PBL-000039"] and footprint.ring.visible,"Actual hospital exterior survey")
	panel._place_selected()
	check(before==s.construction.snapshot(),"Survey cannot construct")
	panel._survey_box.get_child(1).get_child(0).pressed.emit()
	check(footprint.current.width_m==17 and footprint.current.orientation_deg==90,"Survey rotates footprint")
	panel._survey_box.get_child(1).get_child(1).pressed.emit()
	view.search.text="infirmary";view._populate()
	check(view.selection.id=="BLD-910003" and "180 m" in view.info.text,"Infirmary found by name")
	view.preview.pressed.emit();await frames()
	check(panel._review_mode and not view.visible,"Site review")
	check(footprint.ring.visible and footprint.grid.visible,"Range and grid")
	for i in 500:
		if footprint.ghost.visible:break
		await create_timer(.01).timeout
	check(footprint.ghost.visible and footprint.ghost.mesh!=null,"Async actual exterior loaded")
	panel._rotate_review()
	check(is_equal_approx(footprint.ghost.rotation.y,-PI/2),"Cardinal rotation")
	panel._toggle_site_preview()
	check(not footprint.ring.visible and not footprint.ghost.visible and not footprint.grid.visible,"Cancel removes overlays")
	check(s.construction.snapshot()==before and s.production.inventory_snapshot().is_empty(),"Preview no simulation mutations")
	panel.hide()
	var local=Construction.new()
	var ledger=Production.new(s.catalog)
	check(local.configure(w,ledger,s.definitions),"Isolated coverage fixture")
	var house:Dictionary=local.definition("BLD-000001")
	var placed:Dictionary=local.place(house.id,0.0,0.0,0,[],true)
	check(placed.ok and local.homes_in_radius(0.0,0.0,200)==0,"No unbuilt homes counted")
	add_materials(ledger,house,"survey")
	check(advance(local,4,8),"Complete home")
	check(local.homes_in_radius(199.9/w.radius,0.0,200)==1,"Operational home just inside")
	check(local.homes_in_radius(200.1/w.radius,0.0,200)==0,"Home outside excluded")
	parent.queue_free();footprint.queue_free();presenter.queue_free()
	await frames()
	print("COLONY_BUILD_QA checks=",tested," failures=",failed)
	quit(int(failed>0))
