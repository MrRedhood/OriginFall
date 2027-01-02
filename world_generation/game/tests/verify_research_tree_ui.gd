extends "res://game/tests/verify_research_clock_ui.gd"
## Actual independent-world owner and physical graph navigation. The only
## artificial state is the existing explicit historical RP-balance migration
## fixture, used to reach one paid purchase without playing 250 game years.

func _body_bounds(hud,screen:Vector2i)->void:
	var bounds:=Rect2(Vector2.ZERO,Vector2(screen)).grow(1)
	var graph=hud._research_list
	ck(not hud._research_info.text.contains("receipt slots") and not hud._research_info.text.contains("distinct technology grants") and not hud._research_info.text.contains("catalog references"),"No internal ledger/catalog diagnostics in the default technology card")
	for control in [graph,graph._category_scroll,graph._graph_scroll,hud._research_info,hud._research_unlock,hud._research_filter,hud._research_branch_filter,hud._research_status_filter,hud._research_search,hud._research_details_button]:
		if control.is_visible_in_tree():
			ck(bounds.encloses(rect(control)),"Real visible panel inside viewport: "+str(control.name)+" "+str(screen))
	ck(rect(graph._graph_scroll).size.x>=60 and rect(graph._graph_scroll).size.y>=48,"Scrollable graph usable")
	ck(rect(graph._category_scroll).size.x>=48,"Readable side category rail")
	if hud._research_compact:
		ck(not hud._research_info.visible and graph.visible and rect(graph._graph_scroll).size.x>=400,"Compact graph gets the full workspace, not a cramped right panel")
		ck(graph._compact and graph._art_slots.values().all(func(art):return rect(art).size.x>=27.5 or not art.is_visible_in_tree()),"Compact graph medallions enlarge without losing original art")
		ck(rect(hud._research_details_button).size.x>=47.5 and rect(hud._research_details_button).size.y>=47.5,"Details drawer keeps 48px physical target")
	else:ck(hud._research_info.visible and rect(hud._research_info).size.x>=48 and not hud._research_details_button.visible,"Wide graph and details remain side by side")
	for node in graph._buttons.values():
		ck(rect(node).size.x>=47.5 and rect(node).size.y>=47.5,"Node retains physical 48px target")

func _graph_edges(hud,s)->void:
	var graph=hud._research_list
	ck(graph._active_art.size()<=graph.MAX_VISIBLE_ART,"Visible art bounded")
	for id in graph._active_art:
		ck(graph._graph_scroll.get_global_rect().intersects(graph._buttons[id].get_global_rect()) and graph._art_slots[id].texture is AtlasTexture,"Art remains local to the visible node")
		var matched:=false
		for row in graph._entry[id].get("buildings",[]):
			if row.get("id")==graph._active_art[id] and row.get("playability")=="playable":matched=true
		ck(matched,"Exact playable building art only")
	var owner_nodes:Dictionary=s.research.nodes
	var actual:Dictionary={}
	for edge in graph._edges:
		ck(owner_nodes.has(edge.child) and owner_nodes[edge.child].prior==edge.parent,"Exact witnessed predecessor only")
		ck(graph._canvas.node_bounds[edge.parent].end.y<graph._canvas.node_bounds[edge.child].position.y,"Directed parent above child")
		actual[edge.child]=edge.parent
	for row in hud._research_rows:
		var prior:=str(row.get("prior",""))
		ck(prior.is_empty() or actual.get(row.id,"")==prior,"Every current row has its exact incoming link")
		ck(graph._buttons[row.id].tooltip_text.contains(str(row.name)) and not graph._buttons[row.id].tooltip_text.contains(str(row.id)),"Player names; no raw family ID")
	# No intersecting cards, even across a branched family and other roots.
	var rects:Array=graph._canvas.node_bounds.values()
	for i in rects.size():
		for j in range(i+1,rects.size()):
			ck(not rects[i].intersects(rects[j]),"Distinct node rectangles")

func run()->void:
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_EXPAND
	root.content_scale_factor=.75
	Input.use_accumulated_input=false
	var w:=W.new();var e:=E.new();var s:=Session.new()
	if not ck(w.configure_virtual(20261230,1500000,0,9) and e.initialize(w,Plants.new(w.world_seed),null,false) and s.configure(w) and s.ensure_gathering(e),"Actual independent research owner"):quit(1);return
	var camp:=temperate_camp(w)
	if not ck(not camp.is_empty() and s.found_camp(camp[0],camp[1]),"Actual 30 founders"):quit(1);return
	var dispatches:Array=[];var hud:=actual_hud(s,dispatches);await frames(15)
	for screen in [Vector2i(640,320),Vector2i(1600,720)]:
		root.size=screen;await frames(15)
		var initial:Dictionary=s.research.snapshot()
		hud._open_research();await frames(15)
		ck(hud._research_list.item_count==s.research.nodes.size(),"All current canonical families included in a bounded graph page")
		_graph_edges(hud,s);_body_bounds(hud,screen)
		if hud._research_compact:
			var selected:String=hud._research_selection
			await click(hud._research_details_button);await frames()
			ck(hud._research_info.visible and not hud._research_list.visible and hud._research_details_button.text=="Tree","Physical Details opens full-width independent selected-family drawer")
			ck(rect(hud._research_info).size.x>=500 and rect(hud._research_info).size.y>=100 and Rect2(Vector2.ZERO,Vector2(screen)).grow(1).encloses(rect(hud._research_info)),"Details are readable, bounded and scrollable at 640x320")
			ck(hud._research_selection==selected and s.research.snapshot()==initial and dispatches.is_empty(),"Opening details is read only and preserves exact selection")
			await click(hud._research_details_button);await frames()
			ck(hud._research_list.visible and not hud._research_info.visible and hud._research_selection==selected,"Physical Tree returns to original selected graph")
		# A real graph filter changes the existing query, not the owner.
		hud._research_category="Medical";hud._research_branch="medicine";hud._research_status="all";hud._research_exact_target="";hud._research_search.text="";hud._research_offset=0;hud._permit_research_default();hud._refresh_research()
		await frames(10)
		var graph=hud._research_list
		var advanced:Button=graph._buttons.get("medicine_advanced",null)
		if not ck(is_instance_valid(advanced),"Actual advanced medicine graph node"):quit(1);return
		graph._graph_scroll.ensure_control_visible(advanced);await frames()
		await click(advanced)
		ck(hud._research_selection=="medicine_advanced" and hud._research_unlock.disabled and dispatches.is_empty(),"Physical locked graph node only selects")
		ck(hud.open_research_family("medicine_advanced"),"Actual exact-deep-link opens filtered graph")
		await frames()
		ck(hud._research_search.text.is_empty() and hud._research_query_text()=="id:medicine_advanced","Exact deep link stored privately, no raw IDs in search")
		ck(graph._context_ids.has("medicine_intermediate") and graph._edges.size()==1,"Off-page prerequisite has exact navigation link")
		var prior:Button=graph._buttons["medicine_intermediate"]
		graph._graph_scroll.ensure_control_visible(prior);await frames()
		await click(prior)
		ck(hud._research_selection=="medicine_intermediate" and hud._research_search.text.is_empty() and hud._research_unlock.disabled,"Physical contextual prior navigation")
		ck(s.research.snapshot()==initial and dispatches.is_empty(),"Tree selection, filter and context never spend")
		hud._research_dialog.hide();hud._research_category="All";hud._research_branch="";hud._research_exact_target="";hud._research_signature=""
		await frames();ck(graph._active_art.is_empty(),"Closing the graph releases its art references")
	# Actual completed day plus explicit legacy-earned balance fixture.
	if not ck(day_to(e,s,1) and s.research.restore({"schema":1,"earned":24,"spent":0,"last_day":1,"purchased":{},"legacy":[]},1,s.camp.rank,s.research.starter),"Actual history and explicit earned-balance fixture"):quit(1);return
	ck(hud.open_research_family("medicine_novice") and not hud._research_unlock.disabled,"Owner authorizes eligible family")
	await frames()
	await click(hud._research_unlock)
	ck(dispatches==["medicine_novice"] and s.research.purchased.has("medicine_novice"),"One physical purchase through actual dispatcher")
	ck(hud._research_list.get_item_text(0).contains("Researched") and hud._research_unlock.disabled,"Purchased status updates in real graph")
	print("RESEARCH_TREE_UI_QA checks=",checks," failures=",failures," actual_families=",s.research.nodes.size())
	hud._root.queue_free();s.close_site_clearance();await frames();quit(int(failures>0))
