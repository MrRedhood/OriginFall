extends "res://game/tests/verify_research_clock_ui.gd"
## Exact research/stock ownership with a real independent session and
## actual HUD controls. Positive storage fixture is explicitly a UI-only
## render snapshot; the separate paid storage overview verifies that owner.
func run()->void:
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_EXPAND
	root.content_scale_factor=.75
	root.size=Vector2i(640,320)
	var w:=W.new();var e:=E.new();var s:=Session.new()
	if not ck(w.configure_virtual(20261230,1500000,0,9) and e.initialize(w,Plants.new(w.world_seed),null,false) and s.configure(w) and s.ensure_gathering(e),"Actual independent session"):quit(1);return
	var camp:=temperate_camp(w)
	if not ck(not camp.is_empty() and s.found_camp(camp[0],camp[1]),"Actual founders"):quit(1);return
	var dispatches:Array=[];var hud:=actual_hud(s,dispatches);await frames(15)
	hud._city_reserved_provider=func():return s.production.reserved_stock_snapshot()
	hud.configure_city_stock_guide(func(_id):return true)
	# The actual owner has real starting supplies; no direct stock mutation.
	var timber:=int(hud._stock_groups.totals(s.production.inventory_snapshot()).Timber)
	hud._open_stock_inventory("Timber");await frames()
	ck(hud._stock_detail.bbcode_enabled and hud._stock_detail.get_parsed_text().contains(str(s.catalog.resource("oak_branch").category)),"Actual catalog grouping of timber resource classes")
	ck(hud._stock_metric.text==str(timber) and not hud._stock_meter.visible,"Owner-derived available quantity, no fake capacity")
	var before_stock:Dictionary=s.production.snapshot()
	hud._stock_search.text="oak_branch";hud._refresh_city_stock_detail()
	ck(hud._stock_guide_picker.get_selected_metadata()=="oak_branch" and not hud._stock_guide_picker.get_item_text(0).contains("oak_branch"),"Human-facing resource name, exact retained guide identity")
	ck(s.production.snapshot()==before_stock and dispatches.is_empty(),"Inventory presentation is read only")
	# Actual empty storage report before any completed storage.
	hud.configure_city_storage(func(cursor,direction):return s.storage_logistics_view(camp[0],camp[1],0,cursor,direction))
	hud._toggle_storage_overview();await frames()
	ck(hud._stores_page.get("totals",{}).get("sites",-1)==0 and not hud._stock_meter.visible,"No invented occupied capacity before actual stores")
	# UI-only rendering fixture: exact presentation of known ratio, held
	# and reserved slots as separate quantities. Cannot create player stock.
	hud._stores_provider=func(_cursor,_direction):return {"day":0,"radius_m":1000,"rows":[{"name":"Storage yard","id":"BUILD-000004","distance_m":22,"held":5,"capacity":20,"free":12,"incoming_slots":3,"lots":1,"operational":true,"in_reach":true}],"totals":{"sites":1,"operational":1,"held":5,"capacity":20,"free":12,"incoming_slots":3,"lots":1},"has_previous":false,"has_next":false,"cargo":{"queued":[],"transit":[],"queued_units":0,"transit_units":0}}
	hud._stores_last_update=-100000;hud._refresh_storage_overview();await frames()
	ck(hud._stock_meter.visible and is_equal_approx(hud._stock_meter.ratio,.25) and hud._stock_metric.text=="5/20","Actual waterline-like meter reflects only held capacity (fixture)")
	var visible_text:String=hud._stock_detail.get_parsed_text()
	ck(visible_text.contains("3 reserved slots") and visible_text.contains("Storage yard · 22 m") and not visible_text.contains("BUILD-000004"),"Storage presentation separates incoming reservation and hides technical ID")
	ck(s.production.snapshot()==before_stock,"UI-only storage fixture cannot alter owner stock")
	hud.close_details_if_open();await frames()
	# Owner-projected exact locked family and count. UI cannot spend unless
	# the existing authority says ready and a fresh action ticket is captured.
	var before_research:Dictionary=s.research.snapshot()
	ck(hud.open_research_family("medicine_advanced"),"Exact locked family navigation")
	await frames()
	var owner:=s.research_view("All",0,1)
	ck(hud._research_meter.visible and int(hud._research_meter.max_value)==int(owner.playable_node_count) and int(hud._research_meter.value)==int(owner.purchased_playable_count),"Playable completion meter excludes reference-only catalog count")
	ck(hud._research_metric.text=="%d/%d"%[owner.purchased_playable_count,owner.playable_node_count],"Exact purchased/playable family caption")
	ck(hud._research_list.item_count==1 and hud._research_list.get_item_icon(0)!=null and hud._research_list.get_item_text(0).contains("Locked"),"Real technology row has clear locked icon and price")
	ck(hud._research_info.bbcode_enabled and hud._research_info.get_parsed_text().contains("Remaining research path:"),"Readable exact prerequisite path")
	ck(hud._research_unlock.disabled and hud._research_prerequisite.visible,"No visual status style bypasses authorization")
	ck(s.research.snapshot()==before_research and dispatches.is_empty(),"Research navigation is read only")
	if hud._research_compact:await click(hud._research_details_button);await frames()
	var bounds:=Rect2(Vector2.ZERO,Vector2(root.size)).grow(1)
	ck(hud._research_info.is_visible_in_tree() and bounds.encloses(rect(hud._modal_cards[hud._research_dialog])) and bounds.encloses(rect(hud._research_info)) and rect(hud._research_info).size.y>=48,"New header/scroll meter not clipping 640×320")
	root.size=Vector2i(1600,720);await frames(15)
	bounds=Rect2(Vector2.ZERO,Vector2(root.size)).grow(1)
	ck(hud._research_info.is_visible_in_tree() and bounds.encloses(rect(hud._modal_cards[hud._research_dialog])) and bounds.encloses(rect(hud._research_info)) and rect(hud._research_info).size.y>=48,"New header/scroll meter not clipping 1600×720")
	# Explicit historical earned-point QA fixture plus a real eligible
	# physical purchase verifies the meter advances only after authority.
	if not ck(day_to(e,s,1) and s.research.restore({"schema":1,"earned":24,"spent":0,"last_day":1,"purchased":{},"legacy":[]},1,s.camp.rank,s.research.starter),"Actual completed history and synthetic earned-balance fixture"):quit(1);return
	ck(hud.open_research_family("medicine_novice") and not hud._research_unlock.disabled,"Actual eligible research family on ready list")
	await frames()
	var completed_before:=int(hud._research_meter.value)
	await click(hud._research_unlock)
	var completed_after:int=s.research_view("All",0,1).purchased_playable_count
	ck(dispatches==["medicine_novice"] and s.research.purchased.has("medicine_novice") and completed_after==completed_before+1,"Exact physical action commits one actual purchase")
	ck(int(hud._research_meter.value)==completed_after,"Completed-family meter updates from real purchase")
	print("MANAGEMENT_VISUAL_PANELS_QA checks=",checks," failures=",failures)
	hud._root.queue_free();s.close_site_clearance();await frames();quit(int(failures>0))
