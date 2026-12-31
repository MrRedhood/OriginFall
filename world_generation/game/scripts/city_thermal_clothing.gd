extends RefCounted
## Opt-in assignment of two exact previously crafted adult garment stocks.
## Not a second inventory: issued units are spent by the daily survival
## receipt, and this owner records only identity, resource and issue day.
const WINTER:="apparel_scraped_fur_winter_cloak"
const SUMMER:="apparel_breathable_summer_outfit"
const IDS:=[WINTER,SUMMER]
const MAX_ISSUES_DAY:=16
const MAX_HISTORY:=100000
const DAYS:={WINTER:365,SUMMER:180}
const DELTA:={WINTER:6.0,SUMMER:-3.0}
const ASSETS:={"WEA-000109":WINTER,"WEA-000134":SUMMER}
var enabled:=false
var policy_day:=-1
var history:Array=[]
var _equipped:Dictionary={}
var _by_day:Dictionary={}
var _stock

func _init(stock)->void:_stock=stock
static func use_text(resource:String,owner)->String:
	if resource not in IDS or owner==null or not owner.has_method("tile_placement_enabled") or not owner.tile_placement_enabled():return ""
	return "Optional adult thermal clothing: one exact crafted owned item for moderate "+("cold insulation" if resource==WINTER else "hot-weather comfort")+" during a "+str(DAYS[resource])+"-game-day service interval. Enable distribution in Needs. No child fitting, free item or cosmetic rigging."

func set_enabled(value:bool,day:int)->void:
	if enabled==value:return
	enabled=value;policy_day=day

func _whole(v:Variant,lo:int,hi:int)->bool:return typeof(v) in [TYPE_INT,TYPE_FLOAT] and is_finite(float(v)) and float(v)==floorf(float(v)) and int(v)>=lo and int(v)<=hi

func plan()->Dictionary:
	return {"issues":[],"requirements":{},"available":{WINTER:_stock.available(WINTER),SUMMER:_stock.available(SUMMER)}}

func _needed(temp:float)->String:
	return WINTER if temp<18.0 else (SUMMER if temp>27.0 else "")

func _active(id:String,resource:String,day:int)->bool:
	var issued:int=int(_equipped.get(id,{}).get(resource,-1))
	return issued>=0 and day>=issued and day<issued+int(DAYS[resource])

func perceived(ambient:float,resource:String)->float:
	if resource==WINTER:return minf(22.0,ambient+float(DELTA[WINTER]))
	if resource==SUMMER:return maxf(23.0,ambient+float(DELTA[SUMMER]))
	return ambient

# Every citizen is visited once in the existing stable exposure priority.
# This is a pure draft until the combined ration/heat/clothing stock commit.
func choose(id:String,day:int,ambient:float,adult:bool,draft:Dictionary)->String:
	var resource:=_needed(ambient)
	if not adult or resource.is_empty():return ""
	if _active(id,resource,day):return resource
	if not enabled or day<=policy_day or draft.issues.size()>=MAX_ISSUES_DAY or history.size()+draft.issues.size()>=MAX_HISTORY or int(draft.available[resource])<=0:return ""
	draft.issues.append({"entity_id":id,"resource":resource,"day":day})
	draft.available[resource]-=1;draft.requirements[resource]=int(draft.requirements.get(resource,0))+1
	return resource

func worn(id:String,day:int,ambient:float,adult:bool)->String:
	var resource:=_needed(ambient)
	return resource if adult and not resource.is_empty() and _active(id,resource,day) else ""

func count_on_day(day:int)->Dictionary:return _by_day.get(day,{}).duplicate(true)

func _record(row:Dictionary)->void:
	var id:String=row.entity_id;var resource:String=row.resource;var day:int=row.day
	if not _equipped.has(id):_equipped[id]={}
	_equipped[id][resource]=day
	if not _by_day.has(day):_by_day[day]={}
	_by_day[day][resource]=int(_by_day[day].get(resource,0))+1
	history.append(row)

func commit(draft:Dictionary)->void:
	for row in draft.issues:_record(row)

func view(day:int,adult_ids:Array[String])->Dictionary:
	var winter:=0;var summer:=0;var cloaks_due:=0;var outfits_due:=0
	for id in adult_ids:
		if _active(id,WINTER,day):
			winter+=1
			if int(_equipped[id][WINTER])+DAYS[WINTER]<=day+30:cloaks_due+=1
		if _active(id,SUMMER,day):
			summer+=1
			if int(_equipped[id][SUMMER])+DAYS[SUMMER]<=day+30:outfits_due+=1
	return {"enabled":enabled,"adults":adult_ids.size(),"cloaks_due":cloaks_due,"outfits_due":outfits_due,"winter_owned":winter,"summer_owned":summer,"winter_stock":_stock.available(WINTER),"summer_stock":_stock.available(SUMMER),"issued_today":count_on_day(day),"history_full":history.size()>=MAX_HISTORY}

func snapshot()->Dictionary:
	if not enabled and history.is_empty():return {}
	return {"schema":1,"enabled":enabled,"policy_day":policy_day,"history":history.duplicate(true)}

func restore(raw:Variant,first:int,day:int,people:Dictionary,states:Dictionary,production:Dictionary,seed:int)->bool:
	if not raw is Dictionary or raw.size()!=4 or raw.get("schema")!=1 or not raw.get("enabled") is bool or not _whole(raw.get("policy_day"),first,day) or not raw.get("history") is Array or raw.history.size()>MAX_HISTORY or (not raw.enabled and raw.history.is_empty()):return false
	var checked:=[];var prior_day:=first;var counts:Dictionary={};var equipped:Dictionary={};var daily_ids:Dictionary={}
	for r in raw.history:
		if not r is Dictionary or r.size()!=3 or not r.get("entity_id") is String or not people.has(r.entity_id) or r.get("resource") not in IDS or not _whole(r.get("day"),first+1,day):return false
		var id:String=r.entity_id;var resource:String=r.resource;var issue_day:int=int(r.day)
		var person:Dictionary=people[id];var state:Dictionary=states[id]
		if issue_day<prior_day or int(person.joined_day)>=issue_day or issue_day-int(person.birth_day)<18*365 or (int(state.death_day)>=0 and int(state.death_day)<issue_day):return false
		if issue_day!=prior_day:daily_ids.clear()
		if daily_ids.has(id):return false
		daily_ids[id]=true
		if not equipped.has(id):equipped[id]={}
		var previous:int=int(equipped[id].get(resource,-1))
		if previous>=0 and issue_day<previous+int(DAYS[resource]):return false
		equipped[id][resource]=issue_day
		if not counts.has(issue_day):counts[issue_day]={}
		counts[issue_day][resource]=int(counts[issue_day].get(resource,0))+1
		if int(counts[issue_day].get(WINTER,0))+int(counts[issue_day].get(SUMMER,0))>MAX_ISSUES_DAY:return false
		checked.append({"entity_id":id,"resource":resource,"day":issue_day});prior_day=issue_day
	for issue_day in counts:
		var receipt:Variant=production.reservations.get("survival:%s:%d"%[str(seed),issue_day],{})
		if not receipt is Dictionary or receipt.get("status")!="consumed" or not receipt.get("requirements") is Dictionary or not _whole(receipt.get("hour"),issue_day*24,issue_day*24):return false
		for resource in IDS:
			if not _whole(receipt.requirements.get(resource,0),int(counts[issue_day].get(resource,0)),int(counts[issue_day].get(resource,0))):return false
	if not raw.enabled and not checked.is_empty() and int(raw.policy_day)<prior_day:return false
	enabled=raw.enabled;policy_day=int(raw.policy_day);history=checked;_equipped=equipped;_by_day=counts;return true
