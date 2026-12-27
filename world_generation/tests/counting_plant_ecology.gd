extends "res://plant_ecology.gd"
var stage_reads:int=0
var scale_reads:int=0
func visual_stage(id:String)->String:
	stage_reads+=1
	return super.visual_stage(id)
func visual_scale(id:String)->float:
	scale_reads+=1
	return super.visual_scale(id)
