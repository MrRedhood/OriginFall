extends SceneTree
const W=preload("res://planet_world.gd")
const E=preload("res://game/scripts/animal_ecology.gd")
const P=preload("res://plant_ecology.gd")
const S=preload("res://game/scripts/independent_session.gd")
const ID="PLANT:20261227:50718072:40507738"
const AS="PLT-000149"
const B="BLD-000001"
var checks:=0
var failures:=0
func ck(x:bool,label:String)->void:
	checks+=1
	if not x:failures+=1;push_error(label)
func _initialize()->void:call_deferred("run")
func advance(e,s,day:int)->bool:
	while int(e.tick)/E.DAY_TICKS<day or e.fast_day>0:
		var a:Dictionary=e.advance_days(day,10000)
		if a.work==0:return false
	while not s.synchronized(day):
		var a:Dictionary=s.advance(day,10000)
		if not a.ok:return false
	return true
func _plant(w,s,e)->Dictionary:
	ck(s.configure(w) and e.initialize(w,P.new(w.world_seed),null,false) and s.ensure_gathering(e),"exact independent owner")
	var view=w.render_snapshot();view.set_anchor(-0.66111840295553,-2.22110600508106)
	var item:Dictionary={}
	for z in range(-1,1):
		for x in range(-1,1):
			for p in view.natural_instances(Vector2i(x,z),180):
				if p.id==ID:item=p
	ck(not item.is_empty(),"actual source identity")
	var r:Dictionary=s.clear_site_obstruction(e,B,item.lat,item.lon,ID,item.lat,item.lon,0)
	ck(r.ok and r.units==240 and e.plants.view(ID).stage=="felled","finite 240 actual tree logs")
	return item
func place(s,item,day:int)->Dictionary:
	return s.command({"api":1,"action":"place","definition_id":B,"lat":item.lat,"lon":item.lon,"accept_conditional":true},day)
func run():
	var w:=W.new();ck(w.load_atlas(),"real seed atlas")
	var s:=S.new();var e:=E.new();var item:=_plant(w,s,e)
	var b:=place(s,item,0);ck(b.ok,"place planned on exact felled source")
	var id:String=b.instance.id
	var seeds:int=e.plants.view(ID).seeds
	ck(e.plants.growth_occupation(ID,AS)==id,"exact blocking occupied site")
	var far=w.geodesic(item.lat,item.lon,1000.0,0.0)
	ck(s.construction.vegetation_occupation(far[0],far[1],10.0).is_empty(),"nonoverlapping real nearby position not blocked")
	ck(advance(e,s,35),"actual 35 day ecological and construction progression")
	var p:Dictionary=e.plants.view(ID)
	ck(p.stage=="felled" and p.seeds==seeds and p.wood==0 and p.generation==0,"occupied site blocks natural regeneration; seed bank retained")
	ck(not e.plants.seed_or_replant(ID) and e.plants.view(ID)==p,"explicit regeneration refused without seed consumption")
	var saved:=s.snapshot(e);var restored:=s.load_snapshot(JSON.parse_string(JSON.stringify(saved,"",true,true)))
	ck(not restored.is_empty(),"save/load exact occupied construction and ecology")
	if restored.is_empty():quit(1);return
	e=restored.ecology
	ck(e.plants.growth_occupation(ID,AS)==id and e.plants.view(ID).seeds==seeds,"derived footprint rebuilt after real restore")
	var day:=40
	while day<=366:
		if not advance(e,s,day):break
		if e.plants.view(ID).habitat.growth_active:break
		day+=1
	ck(day<=366 and e.plants.view(ID).habitat.growth_active and e.plants.view(ID).stage=="felled" and e.plants.view(ID).seeds==seeds,"regrowth remains suppressed after restore on actual growing day")
	ck(s.construction.cancel(id).ok and e.plants.growth_occupation(ID,AS).is_empty(),"cancel unindexes footprint")
	while day<=400 and e.plants.view(ID).stage=="felled":
		day+=1
		if not advance(e,s,day):break
	ck(day<=400 and e.plants.view(ID).stage in ["seed","seedling"] and e.plants.view(ID).seeds==seeds-1,"normal natural regeneration resumes after cancel")
	ck(s.production.available("maple_log")==240 and s.production.audit().valid,"no duplicate wood; conservation unchanged")
	# A preexisting buried seed remains dormant rather than being erased or growing into future construction.
	var new_s:=S.new();var new_e:=E.new();item=_plant(w,new_s,new_e)
	day=30
	while day<=366:
		if not advance(new_e,new_s,day):break
		if new_e.plants.view(ID).stage=="seed":break
		day+=1
	ck(day<=366 and new_e.plants.view(ID).stage=="seed","actual seed established before construction")
	var seed_state:Dictionary=new_e.plants.view(ID)
	b=place(new_s,item,day);ck(b.ok,"buried seed permits suitable site without silent erasure")
	id=b.instance.id
	ck(advance(new_e,new_s,day+5),"growth simulation progresses occupied seed daily")
	p=new_e.plants.view(ID)
	ck(p.stage==seed_state.stage and p.growth==seed_state.growth and p.age==seed_state.age and p.seeds==seed_state.seeds and p.wood==0,"buried seed dormancy retains life state and no biomass growth")
	ck(new_s.construction.cancel(id).ok,"cancel seeded footprint")
	day+=5
	while day<=400 and new_e.plants.view(ID).growth==p.growth:
		day+=1
		if not advance(new_e,new_s,day):break
	ck(day<=400 and new_e.plants.view(ID).growth>p.growth,"seed resumes actual growth after cancellation")
	new_s.close_site_clearance();s.close_site_clearance()
	print("OCCUPIED_VEGETATION checks=",checks," failures=",failures," actual_seed=",ID," seed_bank=",seeds," growth_after_release=",new_e.plants.view(ID).growth)
	quit(1 if failures else 0)
