class_name OriginFallProductionViewSource
extends RefCounted
## Read-only version 1 workshop display. The owner is weakly held; no second
## inventory, grant, reservation, progress or simulation authority.
const API_VERSION:=1
const MAX_STOCK:=30
const MAX_JOBS:=24
var _owner_ref:WeakRef

func configure(owner)->bool:
	_owner_ref=null
	if owner==null or not owner is RefCounted or not owner.has_method("workshop_stock_view") or not owner.has_method("workshop_jobs_view") or not owner.has_method("workshop_job_view"):return false
	_owner_ref=weakref(owner)
	return true

## Optional local identity predicate; copy-only external providers need not
## expose an owner or implement this method.
func matches_local_production_owner(owner)->bool:
	return owner!=null and _owner_ref!=null and _owner_ref.get_ref()==owner

func stock_snapshot(query:String,limit:int=MAX_STOCK)->Dictionary:
	var owner=_owner_ref.get_ref() if _owner_ref!=null else null
	if owner==null or limit<0 or limit>MAX_STOCK:return {"ok":false}
	return owner.workshop_stock_view(query,limit)

func jobs_snapshot(limit:int=MAX_JOBS)->Dictionary:
	var owner=_owner_ref.get_ref() if _owner_ref!=null else null
	if owner==null or limit<0 or limit>MAX_JOBS:return {"ok":false}
	return owner.workshop_jobs_view(limit)

func job_snapshot(id:String)->Dictionary:
	var owner=_owner_ref.get_ref() if _owner_ref!=null else null
	if owner==null or id.length()>140 or not id.begins_with("BUILDJOB-"):return {"ok":false}
	return owner.workshop_job_view(id)

## Protocol consumers accept only finite scalar rows, including if supplied
## by a future non-local provider. Unsupported versions fail closed.
static func valid_stock(view:Variant)->bool:
	if not _valid_page(view,MAX_STOCK):return false
	var seen:Dictionary={}
	for row in view.rows:
		if not row is Dictionary or row.size()!=3 or not _id(row.get("id"),160) or not _id(row.get("name"),512) or not row.get("units") is int or int(row.units)<1 or int(row.units)>1000000000 or seen.has(row.id):return false
		seen[row.id]=true
	return true

static func valid_jobs(view:Variant)->bool:
	if not _valid_page(view,MAX_JOBS):return false
	var seen:Dictionary={}
	for row in view.rows:
		if not _valid_job_row(row) or seen.has(row.id):return false
		seen[row.id]=true
	return true

static func valid_job(view:Variant,id:String)->bool:
	return _valid_header(view) and _valid_job_row(view.get("row")) and view.row.id==id

static func _id(value:Variant,cap:int)->bool:
	return value is String and not value.is_empty() and value.length()<=cap

static func _valid_header(value:Variant)->bool:
	return value is Dictionary and value.get("ok")==true and value.get("version")==API_VERSION

static func _valid_page(value:Variant,cap:int)->bool:
	return _valid_header(value) and value.get("rows") is Array and value.rows.size()<=cap and value.get("matches") is int and int(value.matches)>=value.rows.size()

static func _valid_job_row(row:Variant)->bool:
	if not row is Dictionary or row.size()!=6 or not _id(row.get("id"),140) or not row.id.begins_with("BUILDJOB-") or not _id(row.get("recipe_id"),160) or row.get("status") not in ["running","blocked_output","completed","cancelled"]:return false
	for field in ["elapsed_hours","labor_done","workers"]:
		if not row.get(field) is int or int(row[field])<0:return false
	return true
