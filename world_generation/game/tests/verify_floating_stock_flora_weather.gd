extends SceneTree
const W=preload("res://planet_world.gd")
const E=preload("res://game/scripts/animal_ecology.gd")
const P=preload("res://plant_ecology.gd")
func _initialize()->void:call_deferred("run")
func run()->void:
 var w=W.new();w.new_world(1234567,7)
 var e=E.new();e.initialize(w,P.new(w.world_seed))
 var checks:=0;var blocks:=0;var errors:=0
 for a in [[.606538431124074,-.329926227145767,.606538434215469,-.329926230908300],[-.471305902531030,-2.78657516376663,-.471305902531030,-2.786575158859770]]:
  for day in range(365):
   var f:Dictionary=w.sample(a[0],a[1],180+day)
   if not f.climate.get("freeze",false) and not f.climate.get("storm",false):continue
   if w.aquatic_shore_access(a[0],a[1],a[2],a[3],day):errors+=1
   blocks+=1
   checks+=1
 for asset in ["PLT-000185","PLT-000186"]:
  var f:Dictionary=w.sample(.606538431124074,-.329926227145767,180)
  f.climate.merge({"temperature_c":-4.0,"freeze":true,"daylight_hours":4.0},true)
  var cold:Dictionary=e.plant_habitat_for_weather(asset,f)
  if cold.growth_active or (asset=="PLT-000185" and not cold.dormant_survival) or (asset=="PLT-000186" and cold.suitable):errors+=1
  checks+=1
  f.climate.merge({"temperature_c":18.0,"freeze":false,"drought":false,"daylight_hours":12.0},true)
  if not e.plant_habitat_for_weather(asset,f).growth_active:errors+=1
  checks+=1
 print("FLOATING7_WEATHER checks=",checks," failures=",errors," actual_weather_blocks=",blocks)
 quit(1 if errors>0 or blocks==0 else 0)
