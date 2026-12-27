extends SceneTree
const S=preload("res://game/scripts/solar_presentation.gd")
func _initialize()->void:
	var noon:=S.state(0,0,0)
	var night:=S.state(0,0,S.DAY_TICKS/2)
	var opposite:=S.state(0,PI,0)
	var storm:=S.state(0,0,0,{"storm":true,"humidity":.9})
	var ok:bool=noon.sun_energy>0.9 and night.sun_energy==0 and opposite.sun_energy==0 and storm.sun_energy<noon.sun_energy and absf(noon.direction.length()-1)<.0001 and noon.day==180 and S.state(0,0,S.DAY_TICKS).day==181
	print("SOLAR QA daylight=",noon.sun_energy," night=",night.sun_energy," opposite longitude=",opposite.sun_energy," storm=",storm.sun_energy," result=",ok)
	quit(0 if ok else 1)
