extends "res://game/tests/verify_manual_workshop_variants.gd"
## Six exact historic early workplaces, shared named/paid ledger, actual
## upstream batches (never fixture-credit intermediate outputs), adult
## thermal distribution in a declared controlled cold-weather fixture.
const Clothing=preload("res://game/scripts/city_thermal_clothing.gd")
class ColdTestWorld extends WaterAccessWorld:
 var test_temperature:=18.0
 func sample(lat:float,lon:float,day:int=0)->Dictionary:
  var row:Dictionary=super.sample(lat,lon,day)
  row.climate.temperature_c=test_temperature
  return row
func make_world():return ColdTestWorld.new()
func variant_ids()->Array:return ["BLD-000081","BLD-000086","BLD-000091","BLD-000092","BLD-000093","BLD-000096"]
func legacy_test_id(ids:Array)->String:return str(ids[0])
func result_marker()->String:return "EARLY_HIDE_FOOD_QA"
func test_era()->String:return "Bronze Age"
func era_day()->int:return 20
func build_deadline()->int:return 55
func fund_job_input(site_id:String,recipe_id:String,resource:String,amount:int)->bool:
 if resource in ["trimmed_deer_meat","trimmed_boar_meat","trimmed_rabbit_meat","cured_deer_hide_stock"]:
  # Must come only from the history of real prerequisite named jobs.
  return s.production.available(resource)==amount
 return super.fund_job_input(site_id,recipe_id,resource,amount)
func finish_batch_checks(outputs:Dictionary)->bool:
 check(outputs.get("trimmed_deer_meat",0)==8 and outputs.get("trimmed_boar_meat",0)==8 and outputs.get("trimmed_rabbit_meat",0)==8 and outputs.get("smoked_meat",0)==18,"Actual three separate trimmed meat inputs fed three real smoke-drying jobs")
 check(s.production.available("trimmed_deer_meat")==0 and s.production.available("trimmed_boar_meat")==0 and s.production.available("trimmed_rabbit_meat")==0 and s.production.available("cured_deer_hide_stock")==0 and outputs.get("cured_deer_hide_stock",0)==5 and s.production.available("tanned_leather")==4,"Real cured stock fully consumed in actual tanning batch; no external intermediate")
 check(s.production.available(Clothing.WINTER)==1 and outputs.get(Clothing.WINTER,0)==1,"One actual completed paid pelt/cord garment, not free equipment")
 check(s.command({"api":1,"action":"set_thermal_clothing_distribution","enabled":true},day).ok,"Real optional garment issue policy")
 # Explicit controlled temperature fixture, not a change to the game's weather.
 w.test_temperature=6.0
 if not step_with_ecology(day+1):return false
 var thermal:Dictionary=s.survival.thermal_clothing_view()
 check(s.production.available(Clothing.WINTER)==0 and int(thermal.get("winter_owned",0))==1 and int(thermal.get("issued_today",{}).get(Clothing.WINTER,0))==1,"Real paid winter cloak spent on one cold adult, no duplication")
 var rows:Array=s.survival.thermal.clothing.history
 check(rows.size()==1 and int(rows[0].day)==day and rows[0].resource==Clothing.WINTER and s.survival.thermal.clothing.perceived(6.0,Clothing.WINTER)==12.0 and int(Clothing.DAYS[Clothing.WINTER])==365,"Exact adult issue receipt and finite +6°C / 365-day service")
 if not step_with_ecology(day+1):return false
 check(s.survival.thermal.clothing.history.size()==1 and s.production.available(Clothing.WINTER)==0,"No second manufactured or automatically issued garment")
 return true
