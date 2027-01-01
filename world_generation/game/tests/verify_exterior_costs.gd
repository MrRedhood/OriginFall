extends SceneTree
const Session=preload("res://game/scripts/independent_session.gd")
const Browser=preload("res://game/ui/build_catalog.gd")
const Desk=preload("res://game/scripts/construction_panel.gd")
const World=preload("res://game/scripts/virtual_world.gd")
const Money=preload("res://game/scripts/city_citizen_money.gd")
const Presenter=preload("res://game/scripts/building_presenter.gd")
const Art=preload("res://game/ui/colony_art.gd")
const Plans=preload("res://game/scripts/city_exterior_plans.gd")
const Yard=preload("res://game/scripts/city_winnowing_yard.gd")
const Stores=preload("res://game/scripts/city_storage_catalog.gd")
const Trade=preload("res://game/scripts/city_player_material_trade.gd")
const Board=preload("res://game/scripts/city_public_notice_board.gd")
const Tailor=preload("res://game/scripts/city_tailor_workshop.gd")
const RawWater=preload("res://game/scripts/city_raw_water_catalog.gd")
var checks:=0
var failures:=0

func check(ok:bool,label:String)->void:
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL ",label)

func _init()->void:call_deferred("run")

func run()->void:
	var world=World.new()
	check(world.configure_virtual(777),"world")
	var s=Session.new()
	check(s.configure(world),"V2 session")
	var owner=s.construction
	var presenter=Presenter.new()
	root.add_child(presenter) # actual threaded mesh request must be allowed to finish
	check(presenter.bind(world,owner),"renderer binding")
	var count:=0
	for plan in owner.definitions():
		check(plan.stages.any(func(stage):return not stage.materials.is_empty()) and plan.stages.all(func(stage):return int(stage.labor_hours)>0),plan.id+" real material and labor costs")
		if not Plans.has(plan.id):continue
		count+=1
		var mesh:Mesh=presenter.preview_mesh(plan.id)
		if plan.id in [Yard.ID,Stores.CELLAR,Trade.ID,Board.ID,Tailor.ID] or Stores.aux_authored(plan.id) or RawWater.timber_supported(owner,plan):
			# Exact activated plans now load their original authored meshes,
			# rather than the legacy synchronous procedural exterior preview.
			var deadline:=Time.get_ticks_msec()+15000
			while mesh==null and Time.get_ticks_msec()<deadline:
				await process_frame
				mesh=presenter.preview_mesh(plan.id)
			var expected:int=352 if plan.id==Yard.ID else int(Stores.CELLAR_TRIANGLES.R0) if plan.id==Stores.CELLAR else int(Trade.TRIANGLES.R0) if plan.id==Trade.ID else int(Board.TRIANGLES.R0) if plan.id==Board.ID else int(Stores.AUX_AUTHORED_TRIANGLES[plan.id].R0) if Stores.aux_authored(plan.id) else int(Tailor.TRIANGLES.R0) if plan.id==Tailor.ID else int(RawWater.TIMBER_TRIANGLES.R0)
			check(mesh!=null and mesh.get_faces().size()/3==expected,"Exact authored R0 preview, not legacy fallback "+str(plan.id))
		check(mesh!=null,plan.id+" site model")
		check(Art.v1_picture(plan.id)!=null,plan.id+" menu picture")
	check(count==1610,"converted exterior count")
	presenter.free()
	var frame:=Control.new()
	root.add_child(frame)
	frame.size=Vector2(800,400)
	var desk:=Desk.new()
	frame.add_child(desk)
	desk.size=frame.size
	var geo:Array=world.from_global_meters(728000,780000)
	var context=func():return s.context(geo[0],geo[1])
	check(desk.bind(owner,s.production,context),"construction panel")
	var ui:=Browser.new()
	ui.configure(frame,desk)
	check(ui.set_v1_mode(true),"Android cards")
	ui.all_plans.button_pressed=true
	ui.open()
	var ids:Array=ui.matches.map(func(row):return row.id)
	check(ids.size()==(2364+2+int(preload("res://game/scripts/city_census_office.gd").enabled())+int(preload("res://game/scripts/city_grain_elevator.gd").enabled())+int(preload("res://game/scripts/city_manual_reserve_depot.gd").enabled())+int(preload("res://game/scripts/city_glass_workshop.gd").enabled())+int(preload("res://game/scripts/city_segmented_raw_tank.gd").enabled())+int(preload("res://game/scripts/city_seed_bank.gd").enabled())+int(preload("res://game/scripts/city_wood_tool_workshop.gd").enabled())+int(preload("res://game/scripts/city_wood_tub_workshop.gd").enabled())+int(preload("res://game/scripts/city_cobbler_workshop.gd").enabled())) and "BLD-930003" in ids and "BLD-930004" in ids and "BLD-930001" in ids and "BLD-930002" in ids and ui._v1_error.is_empty(),"all cards")
	var paved=preload("res://game/scripts/city_paved_road_variants.gd")
	for id in paved.IDS:
		check(ids.count(id)==1 and ids.count(paved.visual(id))==1,"Exact paid road and preserved original reference card "+id)
		check(Art.v1_picture(id)!=null and Art.v1_picture(paved.visual(id))!=null,"Exact original road art available on paid V1 card "+id)
	var water_owner=preload("res://game/scripts/city_raw_water_tanks.gd")
	var water_service=preload("res://game/scripts/local_water_service.gd")
	var tanks=preload("res://game/scripts/city_raw_water_catalog.gd")
	for id in [water_service.BASIN_TYPE]+tanks.IDS:
		var index:int=ids.find(id)
		check(index>=0,"Actual V2 water construction card "+str(id))
		if index<0:continue
		ui._select(index)
		check(ui.info.text.contains("%.0f m"%water_owner.manual_reach(id)) and ui.info.text.contains("Manual raw-water reach") and ui.info.text.contains("planned only") and ui.info.text.contains("Not potable water"),"Actual V2 owner-defined manual reach and honest build card "+str(id))
	ui._select(ids.find(Stores.CELLAR))
	check(ui.info.text.contains("Root storage capacity · 300 units (50 per lot)") and ui.info.text.contains("No temperature preservation") and not ui.info.text.contains("No production or service effects"),"Actual playable Root Cellar card specifies only finite supported custody")
	ui._select(ids.find("BLD-003971"))
	check(ui.preview.disabled and ui.info.text.contains("Concrete mix ×60") and ui.info.text.contains("Reference only"),"reference exterior still shows cost estimate without placement")
	ui._select(ids.find("LGT-000002"))
	check(ui.info.text.contains("Cobble ×3") and ui.info.text.contains("3 short") and ui.info.text.contains("Oak branch ×5"),"reference cost estimate retains exact material shortage")
	check(ui.preview.disabled and ui.preview.text=="View only" and not desk.select_building_definition("LGT-000002"),"reference cannot enter construction review through either menu")
	ui._preview()
	check(not desk._review_mode,"reference preview cannot place a site")
	ui._select(ids.find("BLD-000031"))
	check(not ui.preview.disabled,"operational starter hearth permits preview")
	ui._preview()
	check(desk._review_mode and not desk._review_card.current.get("bill",[]).is_empty(),"actual site bill from operational blueprint")
	check(desk._range_caption.contains("heating") and desk._range_caption.contains("planned only") and desk._site_label.text.contains("Construction does not grant service"),"Hearth quote distinguishes planned heating range from service")
	check(desk.select_building_definition("PBL-000104"),"pasture")
	desk._set_review_mode(true)
	check(desk.begin_plot_drag(geo),"begin resizing")
	var target:Array=world.from_global_meters(728030,780030)
	check(desk.update_plot_drag(target),"resize")
	var total:Dictionary=desk._review_card.current.total_materials
	check(total=={"common_reed_fiber":31,"oak_branch":62},"31 × 31 live materials")
	desk.finish_plot_drag(target)
	check(total==desk._review_card.current.total_materials,"release retains quote")
	var surveyed:Dictionary=desk._review_assessment.site_survey
	check(int(surveyed.tile_count)==961 and surveyed.area_m2==961.0 and surveyed.width_m==31.0 and surveyed.depth_m==31.0,"Exact 31 × 31 snapped tile area in released site survey")
	check(str(desk._review_card.current.survey_brief).contains("31×31 tiles") and str(desk._review_card.current.survey_water_note).contains("Freshwater estimate"),"Compact live resized pasture survey and original exact bill")
	frame.free()
	# Isolate staged construction compatibility from vegetation. This old
	# direct test-only plan is intentionally not a playable menu item. The
	# synthetic currency flag cannot grant stock, coins, or operation.
	s.money=Money.new(world,owner)
	s.money.stage_index=0
	s.money.public_balance=0
	owner.require_site_clearance(func(_a,_b,_c,_d,_e):return {"ok":true,"clear":true})
	var cmd:={"api":1,"action":"place","definition_id":"LGT-000002","lat":geo[0],"lon":geo[1],"accept_conditional":true}
	check(owner.list_instances().is_empty() and s.money.public_balance==0,"No previous plan or player coins")
	var result:Dictionary=s.command(cmd,0)
	check(result.ok and result.get("origincoin_paid",-1)==0 and s.money.public_balance==0,"Plan accepts zero player coins and charges no fee")
	check(not s.command(cmd,0).ok and s.money.public_balance==0,"Overlap rejected without any coins")
	owner.advance_budget(1,100)
	check(owner.get_instance(result.instance.id).stage_index==0,"cannot build without stock")
	s.production._add({"cobble":3,"oak_branch":5,"common_reed_fiber":2})
	owner.advance_budget(5,100)
	check(owner.get_instance(result.instance.id).status=="complete","built after supply")
	for id in ["cobble","oak_branch","common_reed_fiber"]:check(s.production.available(id)==0,id+" exact consumption")
	check(owner.restore(owner.snapshot()),"restore completed project")
	print("EXTERIOR_COSTS checks=",checks," failures=",failures)
	quit(1 if failures else 0)
