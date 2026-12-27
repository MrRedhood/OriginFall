class_name OriginFallSolarPresentation
extends RefCounted
## Render-only solar and weather appearance from actual sampled climate.
## Greenwich is at noon on tick 0; no simulation state or clock is owned here.
const DAY_TICKS:=21600
const CLEAR_AMBIENT:=Color("#bfc8c1")

static func _finite_number(v:Variant,default_value:float,lo:float,hi:float)->float:
	return clampf(float(v),lo,hi) if (v is float or v is int) and is_finite(float(v)) else default_value

static func weather(climate:Dictionary={}) -> Dictionary:
	var humidity:=_finite_number(climate.get("humidity",.4),.4,0,1)
	var precipitation:=_finite_number(climate.get("precipitation_mm_day",0),0,0,1000)
	var temperature:=_finite_number(climate.get("temperature_c",15),15,-100,100)
	var wind:=_finite_number(climate.get("wind_m_s",0),0,0,100)
	var cover:=_finite_number(climate.get("snow_cover_m",0),0,0,20)
	var storm:bool=climate.get("storm",false)==true
	var freezing:bool=temperature<0 or climate.get("freeze",false)==true
	var drought:bool=climate.get("drought",false)==true
	# No independent meteorology: cloudiness is a visual approximation from
	# already generated humidity, daily precipitation, and actual storm flag.
	var humid_cloud:=smoothstep(.72,.95,humidity)*.42
	var rain_cloud:=smoothstep(.1,12.0,precipitation)*.78
	var cloud:=.92 if storm else maxf(humid_cloud,rain_cloud)
	var precipitating:=precipitation>=.1
	# A low inferred cloud amount without modeled precipitation is still
	# clear in presentation and therefore keeps the previous sky exactly.
	if not storm and not precipitating and cloud<=.15:cloud=0.0
	var snowy:=precipitating and freezing
	var kind:="clear"
	var caption:="Clear"
	if storm:
		kind="snowstorm" if snowy else "storm"
		caption="Snowstorm" if snowy else "Storm"
	elif precipitating:
		kind="snow" if snowy else "rain"
		caption="Snowy day" if snowy else "Rainy day"
	elif cloud>.15:
		kind="overcast"
		caption="Humid/overcast"
	elif drought:
		kind="drought";caption="Drought"
	elif cover>=.05:
		kind="snow_cover";caption="Snow cover %.1f m"%cover
	elif freezing:
		kind="frost";caption="Freezing"
	if climate.is_empty():
		kind="unknown";caption="Weather unavailable"
	elif precipitating:
		# Actual climate rate is per game day, not measured real-time droplets.
		caption+=" %.1f mm/day"%precipitation
	if not climate.is_empty():
		caption+=" • wind %.0f m/s"%wind
		if cover>=.05 and kind!="snow_cover":caption+=" • snow cover %.1f m"%cover
	return {"kind":kind,"caption":caption,"cloud":cloud,"snowy":snowy,"storm":storm,"humidity":humidity,"precipitation_mm_day":precipitation,"wind_m_s":wind}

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
	var weather_state:=weather(climate)
	var cloud:float=weather_state.cloud
	# Clear weather retains the previous values exactly. Weather changes only
	# environment and light scalars, even in Performance graphics mode. No
	# fog, texture, extra geometry, particle system or postprocess is created.
	var direct:=.55 if weather_state.storm else lerpf(1.0,.58,cloud)
	var ambient:=lerpf(.24,.75,daylight)*lerpf(1.0,.86,float(weather_state.humidity))
	var sky:=Color("#132239").lerp(Color("#a1c3d1"),daylight)
	var wet_day:=Color("#b8c0c6") if weather_state.snowy else Color("#7c919f")
	if weather_state.storm:wet_day=Color("#8796a5") if weather_state.snowy else Color("#647682")
	var wet_night:=Color("#151e2b")
	sky=sky.lerp(wet_night.lerp(wet_day,daylight),cloud)
	var ambient_color:=CLEAR_AMBIENT.lerp(Color("#becbd4") if weather_state.snowy else Color("#a2b1bc"),cloud*.7)
	ambient*=lerpf(1.0,.78,cloud*lerpf(.40,1.0,daylight))
	return {"day":day,"local_hour":time*24.0,"altitude_degrees":rad_to_deg(asin(clampf(up,-1,1))),"direction":direction,"sun_energy":pow(solar,.42)*1.35*direct,"ambient_energy":ambient,"ambient_color":ambient_color,"sky":sky,"sun_color":Color("#ffad78").lerp(Color("#fff4db"),smoothstep(0.0,.35,solar)),"weather":weather_state}
