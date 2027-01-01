extends "res://tests/stub_world.gd"
var requested_difficulty:=""
var requested_climate:=""
var requested_site:Dictionary={}
var entered_site:Dictionary={}
var entered_difficulty:=""
var entered_climate:=""
func set_requested_difficulty(value:String)->bool:
	requested_difficulty=value;return not is_inside_tree()
func set_requested_climate(value:String)->bool:
	requested_climate=value;return not is_inside_tree()
func set_requested_start_site(value:Dictionary)->bool:
	requested_site=value.duplicate(true);return not is_inside_tree()
func _ready()->void:
	super._ready()
	entered_site=requested_site.duplicate(true);entered_difficulty=requested_difficulty;entered_climate=requested_climate
