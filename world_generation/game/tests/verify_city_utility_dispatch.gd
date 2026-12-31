extends SceneTree
# Exercise the actual Plan allowlist, substituting only the workshop sink.
class Probe extends "res://planet_preview.gd":
	var received:Array=[]
	var settled:=true
	func _economy_settled()->bool:return settled
	func _current_game_day()->int:return 8
	func _workshop_command(cmd:Dictionary)->Dictionary:
		received.append(cmd.duplicate(true))
		return {"ok":true}

func _initialize()->void:
	var scene:=Probe.new()
	var failures:=0
	for action in ["paste_blueprint","install_sewer","disconnect_sewer"]:
		var order:={"api":1,"action":action}
		if not scene._planning_dispatch(order,8).ok or scene.received.back()!=order:failures+=1
		if scene._planning_dispatch(order,7).ok:failures+=1
		scene.map_open=true
		if scene._planning_dispatch(order,8).ok:failures+=1
		scene.map_open=false
		scene.settled=false
		if scene._planning_dispatch(order,8).ok:failures+=1
		scene.settled=true
	if scene._planning_dispatch({"api":1,"action":"demolish"},8).ok:failures+=1
	if scene.received.size()!=3:failures+=1
	scene.free()
	print("CITY_UTILITY_DISPATCH_QA checks=14 failures=",failures)
	quit(1 if failures else 0)
