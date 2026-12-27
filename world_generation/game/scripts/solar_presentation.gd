class_name OriginFallSolarPresentation
extends RefCounted
## Render-only solar direction from world latitude/longitude and elapsed game
## calendar. Greenwich is at noon on tick 0; camera movement samples one world.
const DAY_TICKS:=21600
static func state(latitude:float,longitude:float,tick:int,climate:Dictionary={}) -> Dictionary:
	var day:=180+tick/DAY_TICKS
	var time:=fposmod(float(tick%DAY_TICKS)/DAY_TICKS+.5+longitude/TAU,1.0)
	var angle:=TAU*(time-.5)
	var decl:=.4091*sin(TAU*(posmod(day,365)-80)/365.0)
	var up:=sin(latitude)*sin(decl)+cos(latitude)*cos(decl)*cos(angle)
	var east:=-cos(decl)*sin(angle)
	var north:=sin(decl)*cos(latitude)-cos(decl)*sin(latitude)*cos(angle)
	var direction:=Vector3(east,up,-north).normalized()
	var daylight:=smoothstep(-.14,.18,up)
	var solar:=maxf(0.0,up)
	var storm:=0.55 if bool(climate.get("storm",false)) else 1.0
	var haze:=clampf(float(climate.get("humidity",.4)),0,1)
	return {"day":day,"local_hour":time*24.0,"altitude_degrees":rad_to_deg(asin(clampf(up,-1,1))),"direction":direction,"sun_energy":pow(solar,.42)*1.35*storm,"ambient_energy":lerpf(.24,.75,daylight)*lerpf(1.0,.86,haze),"sky":Color("#132239").lerp(Color("#a1c3d1"),daylight),"sun_color":Color("#ffad78").lerp(Color("#fff4db"),smoothstep(0.0,.35,solar))}
