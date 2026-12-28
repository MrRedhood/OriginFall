extends RefCounted
## Read-only independent ledger overview. The original production owner
## remains authoritative; this builds a revision-tagged bounded projection
## only while requested. No credit, consume, reserve or save operation.
const MAX_PAGE:=8
const MAX_FLOWS:=64
const MAX_RECORDS_PER_CALL:=128
const PRESENTATION_BUDGET_USEC:=4000
const FLOW_RESOURCE_CAP:=8
const KINDS=["external","reservations","jobs"]
var _owner:WeakRef
var _identity:=""
var _index:Dictionary={}
var _kind:=0
var _cursor:=0
var _processed:=0
var _record_count:=0
var _restart_pending:=false
var _balances:Dictionary={}
var _flows:Array[Dictionary]=[]
var _flow_count:=0
var _recipe_cache:Dictionary={}
var _published:Dictionary={}
var _page_key:Array=[]
var _page_rows:Array=[]
var _page_matches:=0
var _page_offset:=0
var work_last_call:=0
var rebuild_count:=0

func clear()->void:
	_owner=null;_identity="";_published={};_page_key=[];_page_rows=[];_restart_pending=false;_discard_candidate()

func cancel_partial()->void:
	# Hidden window must not retain a large unfinished receipt-index copy.
	_discard_candidate()

func _discard_candidate()->void:
	_index={};_kind=0;_cursor=0;_processed=0;_record_count=0
	_balances={};_flows=[];_flow_count=0;_recipe_cache={}
	work_last_call=0

func _source(id:String)->String:
	if id.begins_with("gather:"):return "Plant gathering"
	if id.begins_with("loose:"):return "Loose natural source"
	if id.begins_with("carcass:"):return "Animal carcass collection"
	if id.begins_with("utility:rain:"):return "Rainwater catchment"
	if id.begins_with("cultivate:"):return "Cultivation"
	if id.begins_with("fixture:") or id.begins_with("qa:"):return "Development fixture receipt"
	return "External receipt"

func _reservation_type(id:String)->String:
	if id.begins_with("cache:"):return "Local basket storage"
	if id.begins_with("build:"):return "Construction / maintenance"
	if id.begins_with("cultivate:"):return "Cultivation"
	if id.begins_with("production:"):return "Crafting"
	return "Other input reservation"

func _add_balance(resource:String,field:String,units:int)->void:
	var record:Dictionary=_balances.get(resource,{"available":0,"reserved":0,"local":0})
	record[field]=int(record[field])+units
	_balances[resource]=record

func _begin(owner)->bool:
	_discard_candidate();_restart_pending=false
	_index=owner.economy_index_snapshot()
	if _index.is_empty():return false
	rebuild_count+=1
	for kind in KINDS:_record_count+=_index[kind].size()
	for id in _index.inventory:_add_balance(id,"available",int(_index.inventory[id]))
	return true

func _resource_lines(req:Dictionary)->Array[Dictionary]:
	# Bounded event card payload; full active reservations still contribute to
	# each exact resource balance. No summary of unlike physical units.
	var keys:Array=req.keys();keys.sort()
	var lines:Array[Dictionary]=[]
	for i in mini(keys.size(),FLOW_RESOURCE_CAP):
		var id:String=keys[i]
		lines.append({"id":id,"units":int(req[id])})
	return lines

func _newer(a:Dictionary,b:Dictionary)->bool:
	return int(a.hour)>int(b.hour) or (int(a.hour)==int(b.hour) and str(a.key)>str(b.key))

func _qualify(hour:int,key:String)->bool:
	_flow_count+=1
	return _flows.size()<MAX_FLOWS or _newer({"hour":hour,"key":key},_flows[-1])

func _offer(row:Dictionary)->void:
	if _flows.size()>=MAX_FLOWS and not _newer(row,_flows[-1]):return
	var left:=0;var right:=_flows.size()
	while left<right:
		var mid:=(left+right)/2
		if _newer(row,_flows[mid]):right=mid
		else:left=mid+1
	_flows.insert(left,row)
	if _flows.size()>MAX_FLOWS:_flows.pop_back()

func _consume_entry(owner,e:Dictionary)->void:
	match e.kind:
		"external":
			if not _qualify(e.hour,"E:"+e.id):return
			_offer({"key":"E:"+e.id,"kind":"external","id":e.id,"hour":e.hour,"title":_source(e.id),"status":"Credited","inputs":[],"outputs":[{"id":e.resource,"units":e.units}],"input_more":0,"output_more":0,"recipe":"","station":"","time_basis":"credit hour"})
		"reservation":
			var local:bool=str(e.id).begins_with("cache:")
			if e.status=="reserved":
				for resource in e.requirements:_add_balance(str(resource),"local" if local else "reserved",int(e.requirements[resource]))
			# Ordinary production jobs below carry their exact recipe and
			# actual completion/cancellation hour; do not display their
			# underlying reservation as a second economic event.
			if str(e.id).begins_with("production:"):return
			if not _qualify(e.hour,"R:"+e.id):return
			var held:bool=e.status=="reserved"
			var title:=_reservation_type(e.id)
			var status:="Stored locally" if local and held else "Retrieved (original lot released)" if local and e.status=="released" else "Inputs held" if held else "Consumed" if e.status=="consumed" else "Released"
			_offer({"key":"R:"+e.id,"kind":"reservation","id":e.id,"hour":e.hour,"title":title,"status":status,"inputs":_resource_lines(e.requirements),"outputs":[],"input_more":maxi(0,e.requirements.size()-FLOW_RESOURCE_CAP),"output_more":0,"recipe":"","station":"","time_basis":"original reservation hour; current receipt outcome"})
		"job":
			var completed:bool=e.status=="completed";var ended:bool=completed or e.status=="cancelled"
			if not _qualify(e.completed_at if ended else e.started_at,"J:"+e.id):return
			var id:String=e.recipe_id
			if not _recipe_cache.has(id):
				var recipe:Dictionary=owner.recipe(id)
				_recipe_cache[id]={"name":str(recipe.get("name",id)),"inputs":recipe.get("inputs",{}),"outputs":recipe.get("outputs",{})}
			var r:Dictionary=_recipe_cache[id]
			var outcome:="Inputs consumed; outputs credited" if completed else "Cancelled; inputs released" if e.status=="cancelled" else "Blocked output; inputs held, outputs not owned" if e.status=="blocked_output" else "No crew; inputs held, outputs not owned" if int(e.workers)==0 else "Inputs held; no outputs credited"
			_offer({"key":"J:"+e.id,"kind":"job","id":e.id,"hour":e.completed_at if ended else e.started_at,"title":r.name,"status":outcome,"inputs":_resource_lines(r.inputs),"outputs":_resource_lines(r.outputs) if completed else [],"input_more":maxi(0,r.inputs.size()-FLOW_RESOURCE_CAP),"output_more":maxi(0,r.outputs.size()-FLOW_RESOURCE_CAP) if completed else 0,"recipe":id,"station":e.station,"time_basis":"completion hour" if completed else "cancellation hour" if ended else "start hour"})
func _publish(owner,day:int)->void:
	var keys:Array=_balances.keys();keys.sort()
	var rows:Array[Dictionary]=[]
	for id in keys:
		var b:Dictionary=_balances[id]
		rows.append({"id":id,"name":owner.catalog.resource_name(id),"available":int(b.available),"reserved":int(b.reserved),"local":int(b.local),"owned":int(b.available)+int(b.reserved)+int(b.local)})
	# Names for only the bounded recent event window, not every historical row.
	for flow in _flows:
		for k in ["inputs","outputs"]:
			for line in flow[k]:line["name"]=owner.catalog.resource_name(line.id)
	_page_key=[];_published={"identity":_identity,"revision":_index.revision,"day":day,"hour":int(owner.clock),"stock":rows,"flows":_flows,"flow_count":_flow_count,"record_count":_record_count}
	var completed_work:=work_last_call
	_discard_candidate();work_last_call=completed_work
func observe(owner,identity:String,settled:bool,day:int)->void:
	work_last_call=0
	if owner==null or not owner.has_method("economy_revision"):
		clear();return
	if _owner==null or _owner.get_ref()!=owner or identity!=_identity:
		clear();_owner=weakref(owner);_identity=identity
	if not settled or owner.is_tick_pending():
		# Never read partially committed state. Discard unfinished projection;
		# retain previous explicitly dated completed copy from the SAME owner.
		if not _index.is_empty():_discard_candidate()
		return
	var revision:int=owner.economy_revision()
	if _published.get("revision",-1)==revision:
		_published.day=day;_published.hour=int(owner.clock)
		return
	if not _index.is_empty() and _index.revision!=revision:
		# A changing ledger invalidates only the partial view. Yield the
		# snapshot allocation until the next normal (0.5 s UI) refresh, so
		# high-speed calendar changes cannot copy the receipt index each frame.
		_discard_candidate();_restart_pending=true;return
	if _index.is_empty():
		if not _begin(owner):return
	var slice_start:=Time.get_ticks_usec()
	while work_last_call<MAX_RECORDS_PER_CALL and _kind<KINDS.size():
		var kind:String=KINDS[_kind]
		var ids:Array=_index[kind]
		if _cursor>=ids.size():_kind+=1;_cursor=0;continue
		# Newest records usually appear last in owner insertion order. Reverse
		# traversal improves recent-window qualification; final ordering
		# explicitly sorts by recorded hour + stable identity.
		var entry:Dictionary=owner.economy_entry(kind,str(ids[ids.size()-1-_cursor]),revision)
		if entry.is_empty():_discard_candidate();return
		_consume_entry(owner,entry)
		_cursor+=1;_processed+=1;work_last_call+=1
		if work_last_call%8==0 and Time.get_ticks_usec()-slice_start>=PRESENTATION_BUDGET_USEC:break
	if _processed==_record_count:_publish(owner,day)

func page(owner,identity:String,settled:bool,day:int,mode:String,query:String,offset:int,quotas:Array=[])->Dictionary:
	observe(owner,identity,settled,day)
	if mode not in ["stock","flows","targets"] or offset<0:return {"ok":false,"reason":"Invalid economy page."}
	var view:Dictionary={"ok":not _published.is_empty(),"settled":settled and not _published.is_empty() and owner!=null and _published.revision==owner.economy_revision(),"building":not _index.is_empty(),"retry":_restart_pending,"processed":_processed,"record_count":_record_count,"build_total":_record_count,"rows":[],"matches":0,"offset":0,"mode":mode}
	if _published.is_empty():
		view["reason"]="Preparing verified receipt summary (%d/%d)"%[_processed,_record_count] if settled and not _index.is_empty() else "Ledger changed; refreshing completed state." if settled and _restart_pending else "Wait for a completed game-day boundary."
		return view
	view["identity"]=_identity;view["day"]=_published.day;view["hour"]=_published.hour
	view["flow_total"]=_published.flow_count;view["flow_window"]=_published.flows.size()
	view["record_count"]=_published.record_count
	var selected:Array=[]
	if mode=="stock":selected=_published.stock
	elif mode=="flows":selected=_published.flows
	elif view.settled:selected=quotas
	else:view["reason"]="Targets wait for the completed workshop day."
	var needle:=query.left(160).strip_edges().to_lower() if mode=="stock" else ""
	var key:Array=[_published.revision,mode,needle,offset,quotas if mode=="targets" and view.settled else [],view.settled if mode=="targets" else false]
	if key!=_page_key:
		_page_key=key.duplicate(true)
		var matching:Array=[]
		for row in selected:
			if needle.is_empty() or needle in str(row.get("id","")).to_lower() or needle in str(row.get("name","")).to_lower():matching.append(row)
		_page_matches=matching.size()
		_page_offset=mini(offset,maxi(0,((matching.size()-1)/MAX_PAGE)*MAX_PAGE))
		_page_rows=matching.slice(_page_offset,_page_offset+MAX_PAGE)
	view.matches=_page_matches
	view.offset=_page_offset
	view.rows=_page_rows.duplicate(true)
	return view
