extends RefCounted
## New-world tests use the actual placement control. Never use this on load.
const Geometry=preload("res://game/scripts/physical_screen_geometry.gd")

static func place(tree:SceneTree,scene,east_m:float=0.0)->bool:
	if scene==null or scene.camp_picker==null:return false
	var deadline:=Time.get_ticks_msec()+150000
	var button:Button=scene.camp_picker.confirm
	# A real tap cannot pass through the controller's loading surface,
	# even when the camp candidate briefly validates before chunks publish.
	var controller=scene.get_parent()
	while (button.disabled or (controller!=null and controller.has_method("is_loading_world") and controller.is_loading_world())) and Time.get_ticks_msec()<deadline:
		await tree.create_timer(.05).timeout
	if east_m!=0 and not button.disabled:
		# Keep the chosen camp away from the protected clearance test tree.
		var other:Array=scene.world.geodesic(scene.world.anchor_lat,scene.world.anchor_lon,east_m,0.0)
		scene._jump(other[0],other[1])
		await tree.process_frame
		await tree.process_frame
		while button.disabled and Time.get_ticks_msec()<deadline:
			await tree.create_timer(.05).timeout
	if button.disabled or not button.is_visible_in_tree() or scene.workshop.camp!=null:return false
	if scene.living.ecology.tick!=0 or not scene.workshop.production.inventory_snapshot().is_empty():return false
	var at:=Geometry.point(button,button.size*.5)
	for down in [true,false]:
		var event:=InputEventMouseButton.new()
		event.position=at
		event.global_position=at
		event.button_index=MOUSE_BUTTON_LEFT
		event.pressed=down
		tree.root.push_input(event,false)
	for i in 4:await tree.process_frame
	return scene.camp_picker==null and scene.workshop.camp!=null and scene.workshop.camp.residents.size()==30 and scene.workshop_button.is_visible_in_tree()
