extends SceneTree
## Synthetic economy stress only. No generated terrain, 3D residents or
## real device performance claims. These are explicitly registered stocks.
const Ledger=preload("res://game/scripts/virtual_region_state.gd")
var checks:=0
var failures:=0
func ck(ok:bool,label:String)->void:
 checks+=1
 if not ok:failures+=1;printerr("FAIL "+label)
func _initialize()->void:call_deferred("run")
func build(n:int,lanes:int)->RefCounted:
 var l=Ledger.new();l.configure(20261230)
 for i in n:
  var region:=Vector2i(i%150,i/150)
  ck(l.register_region(region,10,[800,1100,1300,600]),"Registered synthetic regional population")
  for j in lanes:
   ck(l.register_stock(region,"material_%d"%j,20,1000,6,2,1,1),"Registered finite synthetic stock")
 for i in mini(n-1,100):
  ck(l.register_route("r_%d"%i,Vector2i(i%150,i/150),Vector2i((i+1)%150,(i+1)/150),"material_0",4,1,10),"Registered local finite route")
 return l
func total(s:Dictionary)->int:
 var amount:=0
 for region in s.regions.values():
  for stock in region.stocks.values():amount+=int(stock.available)+int(stock.reserve)+int(stock.treasury)+int(stock.consumed)
 for route in s.routes.values():amount+=int(route.lost)
 return amount
func run_budget(l,target:int,budget:int)->Dictionary:
 var samples:Array[int]=[];var start:=Time.get_ticks_usec();var calls:=0;var processed:=0;var first:=0
 while l.day<target:
  var report:Dictionary=l.advance_budgeted(target,budget)
  if not report.ok or int(report.work_used)<1 or int(report.work_used)>budget:
   ck(false,"Bounded work never discards or exceeds budget");break
  calls+=1;processed+=int(report.work_used);samples.append(int(l.last_tick_usec))
  if calls==1:first=int(l.last_tick_usec)
  if calls>1000000:
   ck(false,"Scheduler did not terminate");break
 samples.sort()
 var duration:=Time.get_ticks_usec()-start
 return {"calls":calls,"first_usec":first,"work":processed,"wall_usec":duration,"p50_usec":samples[samples.size()/2],"p95_usec":samples[mini(samples.size()-1,ceili(samples.size()*.95)-1)],"p99_usec":samples[mini(samples.size()-1,ceili(samples.size()*.99)-1)],"max_usec":samples.back()}
func run()->void:
 var summaries:Array=[]
 for scenario in [[100,3,30],[1000,3,30],[22500,1,2]]:
  var n:int=scenario[0];var lanes:int=scenario[1];var target:int=scenario[2]
  var setup_start:=Time.get_ticks_usec();var a=build(n,lanes);var setup_usec:=Time.get_ticks_usec()-setup_start;var initial:Dictionary=a.snapshot();var b=Ledger.new();ck(b.restore(initial),"Exact synthetic initial checkpoint")
  var expected:=total(initial);var run_a:=run_budget(a,target,128);var run_b:=run_budget(b,target,2048)
  var snapshot:Dictionary=a.snapshot();var hash_a:=JSON.stringify(snapshot,"",true,true).sha256_text();var hash_b:=JSON.stringify(b.snapshot(),"",true,true).sha256_text()
  ck(a.day==target and b.day==target and hash_a==hash_b,"Identical elapsed state across true budget chunk sizes")
  ck(total(snapshot)==expected and a.metrics().population==n*10,"Finite total and population conserved")
  ck(a.metrics().addressable_regions==22500 and a.metrics().regions==n and a.metrics().active_owned_regions==0,"No hidden active inhabitants or region allocation")
  var encoded:=JSON.stringify(snapshot,"",true,true);var c=Ledger.new();ck(c.restore(JSON.parse_string(encoded)) and c.snapshot()==snapshot,"Real serializable state roundtrip")
  summaries.append({"scenario_regions":n,"setup_usec":setup_usec,"synthetic_population":n*10,"stock_records":n*lanes,"days":target,"frame_budget_128":run_a,"budget_2048":run_b,"save_bytes":encoded.to_utf8_buffer().size(),"state_hash":hash_a})
 print("VIRTUAL_REGION_SCALE_QA checks=%d failures=%d %s"%[checks,failures,JSON.stringify(summaries)])
 quit(1 if failures else 0)
