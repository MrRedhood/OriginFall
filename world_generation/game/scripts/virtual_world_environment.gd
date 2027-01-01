extends "res://planet_environment.gd"
## Profiles are original game data; virtual weather is a separate deterministic
## flat-world contract rather than latitude on the retired sphere.
const C = preload("res://game/scripts/virtual_world_coordinates.gd")
# Scenario v1 modifies existing seasonal weather once, never reclassifies
# geography or adds a second weather/seed owner.
const CLIMATE_IDS := ["mild","temperate","harsh"]
const SCENARIOS := {
	"mild":{"temperature_offset":3.0,"amplitude":0.70,"humidity_offset":0.04,"rain":1.15},
	"temperate":{"temperature_offset":0.0,"amplitude":1.0,"humidity_offset":0.0,"rain":1.0},
	"harsh":{"temperature_offset":-4.5,"amplitude":1.45,"humidity_offset":-0.07,"rain":0.65}
}
var climate_id: String = "temperate"

static func valid_climate(id:Variant)->bool:
	return id is String and id in CLIMATE_IDS

static func climate_name(id:String)->String:
	return {"mild":"Mild","temperate":"Temperate","harsh":"Harsh"}.get(id,"Invalid")

static func climate_summary(id:String)->String:
	return {"mild":"Milder winters, more rain","temperate":"Original seeded climate","harsh":"Colder winters, drier conditions"}.get(id,"Invalid climate")

func configure_virtual(world_seed: int, scenario:String="temperate") -> bool:
	if not valid_climate(scenario):return false
	seed = world_seed
	climate_id=scenario
	profile_source_bytes = FileAccess.get_file_as_bytes("res://data/environment_profiles.json")
	var records: Variant = JSON.parse_string(profile_source_bytes.get_string_from_utf8())
	if not records is Array:
		return false
	profiles.clear()
	for record in records:
		var flora: Array[int] = []
		for id in record.flora:
			flora.append(int(id))
		record.flora = flora
		profiles[int(record.id)] = record
	return profiles.has(1)

func climate(world, lat: float, lon: float, day: int, base: Dictionary) -> Dictionary:
	var coords: Array = world.global_meters(lat, lon)
	var side_m: float = world.side_length_m
	var yday := posmod(day, 365)
	var seasonal := -cos(TAU * float(yday) / 365.0)
	var age := floori(float(day) / 4.0)
	var x: float = coords[0]
	var z: float = coords[1]
	var weather := lerpf(world.noise_at(lat, lon, 20000.0, 901 + posmod(age, 100003)), world.noise_at(lat, lon, 20000.0, 901 + posmod(age + 1, 100003)), fposmod(float(day),4.0)/4.0)
	var amplitude := 5.0 + 15.0 * (1.0 - z / side_m)
	var t := clampf(float(base.temp) + seasonal * amplitude + (weather - 0.5) * 6.0, -45.0, 52.0)
	var humidity := clampf(float(base.moisture) + (weather - 0.5) * 0.24 + seasonal * 0.08, 0.0, 1.0)
	var annual_temperature := float(base.temp)
	var rain_multiplier:=1.0
	# Do not change even floating-point evaluation order for historical saves.
	if climate_id!="temperate":
		var profile:Dictionary=SCENARIOS[climate_id]
		annual_temperature+=float(profile.temperature_offset)
		t=clampf(annual_temperature+seasonal*amplitude*float(profile.amplitude)+(weather-0.5)*6.0,-55.0,55.0)
		humidity=clampf(float(base.moisture)+(weather-0.5)*0.24+seasonal*0.08+float(profile.humidity_offset),0.0,1.0)
		rain_multiplier=float(profile.rain)
	var precipitation := maxf(0.0, (humidity - 0.3) * 35.0 * maxf(0.0, (weather - 0.3) * 2.0))*rain_multiplier
	var season_index: int = [3, 0, 1, 2][posmod(floori((yday+45.0)/91.25),4)]
	return {"season": world.features.seasons[season_index], "season_slot": season_index, "local_year_day": yday, "temperature_c": t, "annual_temperature_c": annual_temperature, "humidity": humidity, "precipitation_mm_day": precipitation, "snow_cover_m": clampf((-t/12.0)*humidity*2.0,0.0,2.0) if t < 0.0 else 0.0, "daylight_hours": 12.0 + seasonal * clampf((1.0-z/side_m)*5.0,0.0,5.0), "wind_m_s": 2.0 + weather * 9.0, "wind_bearing_rad": fposmod(x/25000.0 + TAU*weather,TAU), "storm": weather>.90 and humidity>.68, "drought": humidity<.2 and t>20.0, "freeze": t<0.0}
