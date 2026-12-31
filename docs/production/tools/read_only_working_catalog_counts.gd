extends SceneTree
const W=preload("res://game/scripts/virtual_world.gd")
const S=preload("res://game/scripts/independent_session.gd")
const P=preload("res://game/scripts/city_playability.gd")
const Art=preload("res://game/ui/colony_art.gd")
func _initialize()->void:call_deferred("run")
func run()->void:
	var result:Dictionary={}
	for tier in ["legacy","v1"]:
		ProjectSettings.set_setting("application/config/v1_content_tier",tier)
		var w:=W.new();var s:=S.new()
		if not w.configure_virtual(20261230,1500000,0,9) or not s.configure(w):
			printerr("Cannot configure exact catalog");quit(1);return
		var categories:Dictionary={};var status:Dictionary={"playable":0,"reference_only":0};var roles:Dictionary={}
		for d in s.construction.definitions():
			var row:Dictionary=P.building(d,s.catalog,s.construction)
			var category:=Art.category(d)
			var role:=str(d.get("role","unknown"))
			if not categories.has(category):categories[category]={"playable":0,"reference_only":0}
			if not roles.has(role):roles[role]={"playable":0,"reference_only":0}
			categories[category][row.status]+=1;roles[role][row.status]+=1;status[row.status]+=1
		result[tier]={"categories":categories,"roles":roles,"counts":status}
		s.close_site_clearance()
	if result.legacy.counts!={"playable":869,"reference_only":1504} or result.v1.counts!={"playable":861,"reference_only":1505}:
		printerr("Catalog count unexpected ",result);quit(1);return
	print("EXACT_CATEGORY_COUNTS ",JSON.stringify(result,"",true,true))
	quit(0)
