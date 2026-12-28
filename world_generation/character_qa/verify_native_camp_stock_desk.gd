extends SceneTree
const Geometry=preload("res://game/scripts/physical_screen_geometry.gd")
const Guide=preload("res://game/scripts/native_recipe_guide.gd")
var checks:=0
var failures:=0
func ck(v:bool,label:String)->void:
	checks+=1
	if not v:failures+=1;push_error(label)
func _initialize()->void:call_deferred("run")
func frames(n:int=6)->void:
	for i in n:await process_frame
func step(s,budget:int=32)->bool:
	var r:Dictionary=s.step(1,budget)
	while r.ok and r.pending_days>0:r=s.step(0,budget)
	return r.ok
func click(scene,button:Control,changed:Callable)->void:
	var point:=Geometry.point(button,button.size*.5)
	var prior:Vector3=scene._camera_focus
	for pressed in [true,false]:
		var e:=InputEventScreenTouch.new();e.position=point;e.index=0;e.pressed=pressed;root.push_input(e,false)
	await frames(4)
	if not changed.call():
		for pressed in [true,false]:
			var e:=InputEventMouseButton.new();e.position=point;e.global_position=point;e.button_index=MOUSE_BUTTON_LEFT;e.pressed=pressed;root.push_input(e,false)
		await frames(4)
	ck(scene._camera_focus==prior,"Modal control did not pan camera")
func physical_height(c:Control)->float:
	return Geometry.point(c,c.size).y-Geometry.point(c,Vector2.ZERO).y
func physical_width(c:Control)->float:return Geometry.point(c,c.size).x-Geometry.point(c,Vector2.ZERO).x
func within(c:Control)->bool:
	var first:=Geometry.point(c,Vector2.ZERO);var last:=Geometry.point(c,c.size)
	return first.x>=-1 and first.y>=-1 and last.x<=root.size.x+1 and last.y<=root.size.y+1
func open_stock(scene)->void:
	scene.management_panel.open_drawer()
	scene.management_panel.show_page(1)
	await frames(4)
	scene.management_panel.scroll.ensure_control_visible(scene._camp_stock_button);await frames(5)
	await click(scene,scene._camp_stock_button,func():return scene.native_camp_stock_desk.visible)
func recipe_link(desk,id:int)->Button:
	for b in desk.recipe_buttons:
		if b.name=="NativeStockRecipe_"+str(id):return b
	return null
func labels(node:Node)->String:
	var out:=""
	if node is Label:out+=node.text+"\n"
	for child in node.get_children():out+=labels(child)
	return out
func capture(name:String)->void:
	if OS.get_environment("NATIVE_STOCK_CAPTURE").is_empty():return
	var image:=root.get_texture().get_image()
	if image!=null:image.save_png(OS.get_environment("NATIVE_STOCK_CAPTURE")+"/"+name+"_%dx%d.png"%[root.size.x,root.size.y])
func run()->void:
	Input.use_accumulated_input=false
	root.size=Vector2i(640,320)
	var scene=load("res://native_canonical_preview.tscn").instantiate();root.add_child(scene);await frames()
	ck(scene.start_world("20261227",true).ok,"Actual native ABI20 founder world")
	if scene.session.last_state.is_empty():scene.queue_free();quit(1);return
	var s=scene.session;var desk=scene.native_camp_stock_desk
	ck(not desk.visible and desk.read_batches==0,"Closed native stock desk has no receipt reads")
	var original:String=s.last_state.hash
	await open_stock(scene)
	ck(desk.visible and desk.receipt.is_empty() and desk.rows.is_empty() and desk.summary.text.contains("No native camp"),"No fabricated initial camp or stock")
	ck(desk.read_batches==0 and s.refresh_state().hash==original,"No absent-camp native query or mutation")
	scene._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST);await frames()
	ck(not desk.visible and scene.management_panel.panel.visible and s.last_state.hash==original,"Back closes modal, preserves management/native hash")
	for i in 3:ck(step(s),"Actual native founder day")
	scene._refresh_complete()
	var sites:Dictionary=s.settlement_page()
	ck(sites.ok and sites.rows.size()==1 and int(sites.rows[0].founded_day)==3,"Actual voluntary camp founded")
	if sites.rows.is_empty():scene.queue_free();quit(1);return
	var site_id:String=sites.rows[0].id
	ck(scene.select_site(site_id) and scene.select_citizen("4"),"Actual camp/adult selected")
	var site:Dictionary=s.production_site(site_id)
	ck(site.ok and site.raw.all(func(v):return int(v)==0) and site.goods.all(func(v):return int(v)==0),"Actual new camp begins no communal stock")
	for screen in [Vector2i(640,320),Vector2i(1600,720)]:
		root.size=screen;await frames(8)
		var hash:String=s.last_state.hash
		await open_stock(scene)
		if desk._selected_bank!=0:await click(scene,desk.raw_button,func():return desk._selected_bank==0)
		ck(desk.visible and desk.receipt.raw==site.raw and desk.receipt.goods==site.goods,"Actual communal raw and crafted native receipt")
		ck(within(desk.card) and physical_height(desk.bank_scroll)>=100 and physical_height(desk.detail_scroll)>=100,"Readable within physical display "+str(screen))
		ck(physical_height(scene._camp_stock_button)>=44 and physical_height(desk.raw_button)>=44 and physical_height(desk.goods_button)>=44 and physical_height(desk.close_button)>=44 and physical_width(desk.close_button)>=44 and desk.close_button.text=="Close","Accessible physical targets "+str(screen))
		ck(desk.rows.size()==6 and desk.scope_label.text.contains(str(int(site.capacity))),"Six exact native raw stock categories and capacity")
		for r in desk.rows:ck(r.available==int(site.raw[r.index]),"Exact actual raw stock "+r.name)
		var old_reads:int=desk.read_batches
		for i in 10:desk.refresh()
		ck(desk.read_batches==old_reads and s.last_state.hash==hash,"Unchanged visible stock read does not requery ABI")
		# Actual raw resource button and supply preselection without posting.
		desk.bank_scroll.ensure_control_visible(desk.stock_buttons[2]);await frames()
		await click(scene,desk.stock_buttons[2],func():return desk._selected_index==2)
		ck(labels(desk.detail).contains("Wood · 0 available") and labels(desk.detail).contains("Basic shelter: 10 required") and labels(desk.detail).contains("Basic storage: 8 required"),"Actual raw shortage and existing construction requirements")
		ck(desk.supply_button!=null,"Actual raw supply navigation")
		desk.detail_scroll.ensure_control_visible(desk.supply_button);await frames()
		await click(scene,desk.supply_button,func():return not desk.visible)
		ck(not desk.visible and scene.management_panel.active_page==1 and scene.native_supply_desk.resource_choice.selected==2 and s.refresh_state().hash==hash,"Prefill existing raw selection, no native proposal")
		await open_stock(scene)
		await click(scene,desk.goods_button,func():return desk._selected_bank==1)
		ck(desk.rows.size()==15 and desk.rows[0].name=="Hand tool","All 15 native processed goods, no independent catalog")
		for r in desk.rows:ck(r.available==int(site.goods[r.index]),"Exact actual crafted stock "+r.name)
		desk.bank_scroll.ensure_control_visible(desk.stock_buttons[0]);await frames()
		await click(scene,desk.stock_buttons[0],func():return desk._selected_index==0)
		ck(labels(desk.detail).contains("Produces 1 fixed unit") and labels(desk.detail).contains("Required working hand tool"),"Producer and tool-use dependency from native ABI recipe arrays")
		ck(desk.held_goods[0]==0 and labels(desk.detail).contains("Partial recent window"),"Honest bounded recent native held-input scope")
		if OS.get_environment("NATIVE_STOCK_CAPTURE")!="":
			desk.detail_scroll.scroll_vertical=0;await frames();capture("tool_uses")
		var producer:=recipe_link(desk,0);ck(producer!=null,"Exact native producer action")
		if producer!=null:
			desk.detail_scroll.ensure_control_visible(producer);await frames()
			await click(scene,producer,func():return not desk.visible)
			ck(not desk.visible and scene.management_panel.active_page==3 and scene.native_recipe_guide._selected_recipe==0 and s.refresh_state().hash==hash,"Physical exact Craft navigation without order")
		# Hidden desk must perform no read batches after unrelated management use.
		old_reads=desk.read_batches;desk.refresh(true);ck(desk.read_batches==old_reads,"Hidden no ABI calls")
	# Voluntary native supplies, then actual processing request and exact reservation.
	scene.select_site(site_id);scene.select_citizen("4")
	for offer in [[2,4,80],[3,3,75],[4,3,70]]:
		ck(scene.post_supply_selected(offer[0],offer[1],offer[2]).ok,"Actual native voluntary supply proposal")
	for i in range(3,32):ck(step(s),"Actual native day to first usable stock")
	scene._refresh_complete();scene.select_site(site_id)
	var posted:=false;var proposer:=""
	for resident in ["4","1","2","3","5"]:
		if not scene.rows.has(resident):continue
		scene.select_citizen(resident);scene.management_panel.show_page(3)
		var guide=scene.native_recipe_guide;guide.review_recipe(0)
		if guide._offer.disabled:continue
		var before:Dictionary=s.processing_page()
		guide._offer.pressed.emit()
		var after:Dictionary=s.processing_page()
		if int(after.total)==int(before.total)+1:posted=true;proposer=resident;break
	ck(posted,"Existing Craft emits actual hand-tool proposal after native supplies")
	if not posted:scene.queue_free();quit(1);return
	var page:Dictionary=s.processing_page()
	var job:Dictionary=page.rows.back()
	ck(job.state==1 and job.worker=="0" and job.progress==0,"Actual open job holds stock without assigning worker")
	var stock_before:Dictionary=s.production_site(site_id)
	var hash_before:String=s.last_state.hash
	for screen in [Vector2i(640,320),Vector2i(1600,720)]:
		root.size=screen;await frames(8)
		await open_stock(scene)
		await click(scene,desk.raw_button,func():return desk._selected_bank==0)
		desk.bank_scroll.ensure_control_visible(desk.stock_buttons[2]);await frames()
		await click(scene,desk.stock_buttons[2],func():return desk._selected_index==2)
		ck(desk.rows[2].available==stock_before.raw[2] and desk.held_raw[2]==int(job.raw[2]) and desk.held_raw[2]==1,"Exact available and one actual craft-held wood unit")
		ck(labels(desk.detail).contains("1 held in this camp's open craft jobs") and labels(desk.detail).contains("not total reserved stock"),"Exact bounded receipt scope, no fabricated aggregate")
		if OS.get_environment("NATIVE_STOCK_CAPTURE")!="":
			desk.detail_scroll.scroll_vertical=0;await frames();capture("held_stock")
		var old_focus:Vector3=scene._camera_focus
		var point:=Geometry.point(desk.card,desk.card.size*.5)
		var touch:=InputEventScreenTouch.new();touch.index=0;touch.position=point;touch.pressed=true;root.push_input(touch,false)
		var drag:=InputEventScreenDrag.new();drag.index=0;drag.position=point+Vector2(35,20);drag.relative=Vector2(35,20);root.push_input(drag,false)
		touch=InputEventScreenTouch.new();touch.index=0;touch.position=point+Vector2(35,20);touch.pressed=false;root.push_input(touch,false);await frames()
		ck(scene._camera_focus==old_focus and s.refresh_state().hash==hash_before,"Modal drag cannot pan or mutate native world")
		await click(scene,desk.close_button,func():return not desk.visible)
		ck(not desk.visible and s.last_state.hash==hash_before,"Close preserves actual native hash")
	# A partial native day must not query or present current stock.
	await open_stock(scene)
	var reads_after:int=desk.read_batches
	var partial:Dictionary=s.step(1,1)
	ck(partial.ok and partial.pending_days>0,"Actual partial native day")
	var partial_hash:String=s.last_state.hash
	desk.refresh(true)
	ck(desk.receipt.is_empty() and desk.rows.is_empty() and not desk._display_ready and desk.read_batches==reads_after,"Pending day disallows native stock reads/actions")
	ck(s.refresh_state().hash==partial_hash,"Modal pending phase read-only")
	desk.close_desk()
	while partial.ok and partial.pending_days>0:partial=s.step(0,32)
	for i in 40:
		job=s.processing_page(int(job.id),1).rows[0]
		if int(job.state)==2:break
		ck(step(s),"Actual elapsed native craft work")
	ck(int(job.state)==2 and s.production_site(site_id).goods[0]==1,"Actual completed voluntary native hand tool")
	scene._refresh_complete();scene.select_site(site_id)
	root.size=Vector2i(960,600);await frames()
	await open_stock(scene)
	await click(scene,desk.goods_button,func():return desk._selected_bank==1)
	desk.bank_scroll.ensure_control_visible(desk.stock_buttons[0]);await frames()
	await click(scene,desk.stock_buttons[0],func():return desk._selected_index==0)
	ck(desk.receipt.goods[0]==1 and desk.rows[0].available==1 and desk.held_raw[2]==0,"Native credited hand tool and released consumed holds")
	var final_hash:String=s.last_state.hash
	desk.close_desk();ck(s.refresh_state().hash==final_hash,"Final stock inspection leaves exact native world unchanged")
	print("NATIVE_CAMP_STOCK checks=",checks," failures=",failures," final_day=",s.last_state.day," hash=",final_hash," proposer=",proposer)
	scene.queue_free();await frames();quit(1 if failures else 0)
