extends RefCounted
## One research ledger, one payment per technology family. Grants actual
## construction and recipe prerequisites; age, stock, labor and site checks
## remain in the workshop. No automatic technology grants from age alone.
const Camp=preload("res://game/scripts/settler_camp.gd")
const STARTER_SCHOOL:="BLD-000031" # historical communal hearth, open-air learning circle
const SCHOOL_RATES:={"BLD-000031":1,"PBL-000045":3,"BLD-910001":4,"BLD-910011":4,"BLD-910015":6,"BLD-000928":5,"BLD-000929":5}
const SPECIAL:={"BLD-910003":"medicine_novice","BLD-000116":"medicine_novice","BLD-910009":"medicine_intermediate","PBL-000039":"medicine_advanced","PBL-000040":"medicine_advanced","PBL-000045":"education_school","BLD-910001":"education_advanced","BLD-910011":"education_advanced","BLD-910015":"education_university","BLD-000928":"education_university","BLD-000929":"education_university"}
const MAX_DAILY:=24
var nodes:Dictionary={}
var gates:Dictionary={}
var technology_names:Dictionary={}
var starter:Array=[]
var ages:Array=[]
var purchased:Dictionary={}
var legacy:Array=[]
var earned:=0
var spent:=0
var last_day:=0

func _family(name:String,role:String,tech:String="")->String:
	var s:=(name+" "+tech).to_lower()
	if role=="shelter" or s.contains("housing"):return "housing"
	if role=="water" or s.contains("water"):return "water"
	if role in ["road","path"] or s.contains("transport") or s.contains("road"):return "transport"
	if role=="storage" or s.contains("storage"):return "storage"
	for word in ["food","farm","fish","bread","crop","fruit","oil","grain","dairy","ferment","smok","agri"]:
		if s.contains(word):return "food"
	for word in ["medicine","medical","herbal","health","clinic","hospital","pharma"]: 
		if s.contains(word):return "medicine"
	for word in ["electric","energy","power","fuel","heat"]:
		if s.contains(word):return "energy"
	if role=="civic" or s.contains("school") or s.contains("research") or s.contains("science"):return "civic"
	return "industry"

func _node(id:String,title:String,rank:int,cost:int,prior:String="")->Dictionary:
	if not nodes.has(id):nodes[id]={"id":id,"name":title,"rank":rank,"cost":cost,"prior":prior,"grants":[],"buildings":[]}
	return nodes[id]
func _grant(node:Dictionary,tech:String,catalog)->void:
	if tech.is_empty() or tech in starter or tech in node.grants:return
	node.grants.append(tech)
	var info:Dictionary=catalog.technology(tech)
	technology_names[tech]=str(info.get("name",tech))

func bind(owner,catalog,base:Array)->void:
	nodes.clear();gates.clear();technology_names.clear();starter=base.duplicate();ages=owner.ERA_ORDER.duplicate()
	_node("medicine_novice","Novice Medicine",0,3)
	_node("medicine_intermediate","Intermediate Medicine",ages.find("Medieval"),8,"medicine_novice")
	_node("medicine_advanced","Advanced Medicine",ages.find("Industrial"),16,"medicine_intermediate")
	_node("education_school","Schooling & Education",ages.find("Classical"),6)
	_node("education_advanced","Advanced Education",ages.find("Classical"),10,"education_school")
	_node("education_university","University & Applied Research",ages.find("Industrial"),18,"education_advanced")
	for d in owner.definitions():
		var rank:=maxi(0,ages.find(Camp.required(d,ages,true)))
		var gate:String=SPECIAL.get(d.id,"")
		if gate.is_empty():
			var needed:=false
			for tech in d.techs:
				if tech not in starter:needed=true
			if rank==0 and not needed:continue
			var domain:=_family(str(d.name),str(d.role))
			gate="family_%d_%s"%[rank,domain]
			_node(gate,str(ages[rank])+" "+domain.capitalize(),rank,3+rank*2)
		var row:Dictionary=nodes[gate]
		gates[d.id]=gate;row.buildings.append({"id":d.id,"name":"Starter Clinic · Restoration Infirmary" if d.id=="BLD-910003" else d.name,"era":Camp.required(d,ages,true)})
		for tech in d.techs:_grant(row,str(tech),catalog)
	for rank in ages.size():
		for recipe in catalog.list_recipes(ages[rank]):
			var tech:String=str(recipe.tech)
			if tech in starter:continue
			var gate:String=str(gates.get(recipe.workstation,""))
			# Research the whole family, never one building at a time. A
			# later-era recipe still needs its genuine later-era branch.
			if gate.is_empty() or int(nodes[gate].rank)<rank:
				var domain:=_family(str(recipe.name),"",tech)
				gate="family_%d_%s"%[rank,domain]
				_node(gate,str(ages[rank])+" "+domain.capitalize(),rank,3+rank*2)
			_grant(nodes[gate],tech,catalog)
	if owner.has_method("set_research_gates"):owner.set_research_gates(gates)

func techs()->Array:
	var result:=starter.duplicate()
	for tech in legacy:
		if tech not in result:result.append(tech)
	for id in purchased:
		result.append("research."+str(id))
		for tech in nodes[id].grants:
			if tech not in result:result.append(tech)
	return result
func points()->int:return earned-spent
func locked_building(id:String)->String:
	var gate:String=gates.get(id,"")
	return "" if gate.is_empty() or purchased.has(gate) else str(nodes[gate].name)
func daily_rate(owner,population:int)->int:
	var rate:=0
	for record in owner.list_instances():
		if SCHOOL_RATES.has(record.definition_id) and owner.is_operational(record.id):rate+=int(SCHOOL_RATES[record.definition_id])
	return mini(MAX_DAILY,mini(rate,maxi(0,population)))
func advance_day(day:int,owner,population:int)->void:
	if day!=last_day+1:return
	earned+=daily_rate(owner,population);last_day=day
func buy(id:String,rank:int,day:int)->Dictionary:
	if not nodes.has(id) or purchased.has(id):return {"ok":false,"reason":"Unknown or already researched family"}
	var row:Dictionary=nodes[id]
	if day!=last_day or rank<int(row.rank):return {"ok":false,"reason":"Requires "+str(ages[row.rank])+" and a completed day"}
	if not str(row.prior).is_empty() and not purchased.has(row.prior):return {"ok":false,"reason":"Requires "+str(nodes[row.prior].name)}
	if points()<int(row.cost):return {"ok":false,"reason":"Not enough research points"}
	spent+=int(row.cost);purchased[id]=day
	return {"ok":true,"reason":str(row.name)+" researched","buildings":row.buildings.size(),"grants":row.grants.size()}
func view(owner,rank:int,population:int)->Dictionary:
	var rows:Array=[]
	for id in nodes:
		var n:Dictionary=nodes[id].duplicate(true)
		n["era"]=ages[n.rank];n["unlocked"]=purchased.has(id)
		n["ready"]=not n.unlocked and rank>=int(n.rank) and points()>=int(n.cost) and (str(n.prior).is_empty() or purchased.has(n.prior))
		n["prerequisite"]=str(nodes[n.prior].name) if not str(n.prior).is_empty() else ""
		rows.append(n)
	rows.sort_custom(func(a,b):return int(a.rank)<int(b.rank) if a.rank!=b.rank else str(a.name)<str(b.name))
	return {"points":points(),"earned":earned,"spent":spent,"rate":daily_rate(owner,population),"nodes":rows,"starter_school":STARTER_SCHOOL}
func snapshot()->Dictionary:return {"schema":1,"earned":earned,"spent":spent,"last_day":last_day,"purchased":purchased.duplicate(true),"legacy":legacy.duplicate()}
func _integer(value:Variant,low:int,high:int)->bool:
	return (value is int or value is float) and is_finite(float(value)) and float(value)==floorf(float(value)) and int(value)>=low and int(value)<=high
func restore(raw:Variant,day:int,rank:int,old_skills:Array)->bool:
	if raw==null:
		# Preserve skills already obtained before research existed; no retroactive points.
		last_day=day
		for tech in old_skills:
			if tech not in starter and tech not in legacy:legacy.append(tech)
		return true
	if not raw is Dictionary or raw.size()!=6 or raw.get("schema")!=1 or not _integer(raw.get("last_day"),day,day) or not _integer(raw.get("earned"),0,day*MAX_DAILY) or not _integer(raw.get("spent"),0,int(raw.earned)) or not raw.get("purchased") is Dictionary or not raw.get("legacy") is Array:return false
	var sum:=0
	for id in raw.purchased:
		if not nodes.has(id) or not _integer(raw.purchased[id],0,day) or int(nodes[id].rank)>rank:return false
		var prior:String=nodes[id].prior
		if not prior.is_empty() and (not raw.purchased.has(prior) or int(raw.purchased[prior])>int(raw.purchased[id])):return false
		sum+=int(nodes[id].cost)
	if sum!=int(raw.spent) or raw.legacy.size()>256:return false
	for tech in raw.legacy:
		if not tech is String or tech not in old_skills or tech in starter or tech in legacy:return false
		legacy.append(tech)
	earned=int(raw.earned);spent=sum;last_day=day;purchased.clear()
	for id in raw.purchased:purchased[id]=int(raw.purchased[id])
	return true
