extends SceneTree
const Visuals=preload("res://game/scripts/resource_visuals.gd")
func _initialize()->void:
	var v=Visuals.new()
	var n:=0;var fail:=0
	for id in v.index.resources:
		var t:Texture2D=v.resource_icon(id)
		if t==null or t.get_size()!=Vector2(128,128):fail+=1
		n+=1
	for id in v.index.assets:
		if v.asset_icon(id)==null:fail+=1
		n+=1
	var aluminum:=v.resource_visual("aluminum_ingot")
	var steel:=v.resource_visual("carbon_steel")
	# Resource IDs match actual canonical metadata. Never silently use copper for
	# an unknown resource or for an identified alternate material.
	if v.resource_icon("unmapped")!=null:fail+=1
	if aluminum.get("variant","")!="ALUMINUM" or steel.get("variant","")!="CARBON_STEEL":fail+=1
	print("RESOURCE ICON QA references=",n," failures=",fail," cache=",v.order.size())
	quit(1 if fail or v.order.size()>2 else 0)
