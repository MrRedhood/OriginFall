extends RefCounted
## One local high-voltage feeder and low-voltage service area per settlement.
## The grid survey supplies active identities and weather, never stored energy.
## Requests are full-duty equipment runs. A partial service cannot run a job.
const Grid=preload("res://game/scripts/city_renewable_grid.gd")
const RESERVE_CAP:=8
const CHARGE_LIMIT:=4
const HISTORY_LIMIT:=2048
var _world
var _owner
var _hub:String
var _day:int
var _reserve:=0
var _records:Array=[]

func _init(world,construction,transformer:String,first_day:int)->void:
	_world=world
	_owner=construction
	_hub=transformer
	_day=first_day-1

func _distance(a:Dictionary,b:Dictionary)->float:
	return _world.distance_m(a.lat,a.lon,b.lat,b.lon)

func settle(day:int,techs:Array,requests:Array)->Dictionary:
	if day!=_day+1 or day<0 or _records.size()>=HISTORY_LIMIT or requests.size()>Grid.MAX_NODES:return {}
	var hub:Dictionary=_owner.get_instance(_hub)
	if hub.get("definition_id")!=Grid.TRANSFORMER:return {}
	var survey:=Grid.read(_world,_owner,_hub,day,techs)
	if not survey.get("ok",false):return {}
	var online:=false
	var sources:Array=[]
	var loads:Dictionary={}
	var generation:=0
	for row in survey.nodes:
		if row.id==_hub:online=row.active
		var site:Dictionary=_owner.get_instance(row.id)
		var distance:=_distance(site,hub)
		if not is_finite(distance) or distance<0:return {}
		if row.role=="generator" and row.active and distance<=Grid.SOURCE_LINK_M:
			generation+=int(row.capacity)
			sources.append({"id":row.id,"gross":row.capacity,"loss":mini(1,row.capacity)})
		if row.role=="load":
			loads[row.id]={"demand":Grid.demand(row.definition_id),"reachable":row.active and distance<=Grid.LOAD_LINK_M}
	var order:Array=[]
	for id in requests:
		if not id is String or not loads.has(id) or id in order:return {}
		order.append(id)
	order.sort()
	var opening:=_reserve
	var feeder_loss:=0
	for source in sources:feeder_loss+=int(source.loss)
	var incoming:=mini(Grid.RELAY_CAP,generation-feeder_loss) if online else 0
	var available:=mini(Grid.RELAY_CAP,incoming+mini(CHARGE_LIMIT,opening)) if online else 0
	var consumed:=0
	var wire_loss:=0
	var deliveries:Dictionary={}
	for id in order:
		var demand:int=loads[id].demand
		var served:bool=online and loads[id].reachable and demand+1<=available and demand+1<=Grid.RELAY_LINK_CAP
		deliveries[id]=demand if served else 0
		if served:
			available-=demand+1
			consumed+=demand
			wire_loss+=1
	var balance:=incoming-consumed-wire_loss
	var delta:=mini(balance,mini(CHARGE_LIMIT,RESERVE_CAP-opening))
	var closing:=opening+delta
	var curtailed:=generation-feeder_loss-incoming+balance-delta
	if closing<0 or curtailed<0 or opening+generation!=closing+consumed+wire_loss+feeder_loss+curtailed:return {}
	var record:={"day":day,"hub":_hub,"online":online,"sources":sources,"opening":opening,"generation":generation,"feeder_loss":feeder_loss,"wire_loss":wire_loss,"curtailed":curtailed,"consumed":consumed,"closing":closing,"deliveries":deliveries}
	_records.append(record)
	_reserve=closing
	_day=day
	return record.duplicate(true)

func snapshot()->Array:
	return _records.duplicate(true)

## Call on a scratch owner at each historical day with authoritative inputs.
## No reserve or consumption is imported from the candidate record.
func replay(raw:Variant,day:int,techs:Array,requests:Array)->bool:
	if not raw is Dictionary:return false
	var before:=_reserve
	var row:=settle(day,techs,requests)
	if row.is_empty():return false
	if JSON.stringify(raw,"",true,true)==JSON.stringify(JSON.parse_string(JSON.stringify(row)),"",true,true):return true
	_records.pop_back()
	_day-=1
	_reserve=before
	return false
