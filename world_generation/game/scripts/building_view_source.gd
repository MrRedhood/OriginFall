class_name OriginFallBuildingViewSource
extends RefCounted
## Local implementation of the version-1 read-only building view protocol.
## This is a projection, not a second simulation or resource ledger.
const API_VERSION:=1
const MAX_VISIBLE:=48
const MAX_DISTANCE_M:=2000.0
var _world_ref:WeakRef
var _owner_ref:WeakRef
var _owner_revision:=-1

func configure(world,authority)->bool:
	_world_ref=null;_owner_ref=null;_owner_revision=-1
	if world==null or authority==null or not world is RefCounted or not authority is RefCounted:return false
	if not world.has_method("local_xy") or not world.has_method("distance_m") or not authority.has_method("building_view_rows") or not authority.has_method("definitions") or not authority.has_method("matches_view_world") or not authority.has_method("view_binding_revision"):return false
	if not authority.matches_view_world(world):return false
	_world_ref=weakref(world);_owner_ref=weakref(authority);_owner_revision=int(authority.view_binding_revision())
	return true

func _binding_matches(world,owner)->bool:
	return world!=null and owner!=null and owner.matches_view_world(world) and int(owner.view_binding_revision())==_owner_revision

func visual_catalog()->Dictionary:
	var world=_world_ref.get_ref() if _world_ref!=null else null
	var owner=_owner_ref.get_ref() if _owner_ref!=null else null
	if not _binding_matches(world,owner):return {"ok":false}
	var defs:Array=[]
	for d in owner.definitions():
		var roles:Dictionary={}
		for k in ["complete","near","far","construction","damaged"]:
			roles[k]=str(d.mesh_roles.get(k,""))
		defs.append({"id":str(d.id),"pack_file":str(d.pack_file),"mesh_roles":roles,"state_mesh_proxy":bool(d.get("state_mesh_proxy",false))})
	return {"ok":true,"version":API_VERSION,"world_seed":str(world.world_seed),"definitions":defs}

func render_snapshot(lat:float,lon:float,max_distance_m:float,limit:int)->Dictionary:
	var world=_world_ref.get_ref() if _world_ref!=null else null
	var owner=_owner_ref.get_ref() if _owner_ref!=null else null
	if not _binding_matches(world,owner) or not is_finite(lat) or not is_finite(lon) or absf(lat)>PI/2 or absf(lon)>PI or not is_finite(max_distance_m) or max_distance_m<1 or max_distance_m>MAX_DISTANCE_M or limit<0 or limit>MAX_VISIBLE:return {"ok":false}
	var candidates:Array=[]
	for r in owner.building_view_rows():
		var dist:=float(world.distance_m(lat,lon,float(r.lat),float(r.lon)))
		if is_finite(dist) and dist<=max_distance_m:candidates.append({"row":r,"distance":dist})
	candidates.sort_custom(func(a,b):return a.distance<b.distance if a.distance!=b.distance else str(a.row.id)<str(b.row.id))
	var rows:Array=[]
	for i in mini(candidates.size(),limit):
		var r:Dictionary=candidates[i].row
		var xy:Array=world.local_xy(float(r.lat),float(r.lon))
		var row:={"id":str(r.id),"definition_id":str(r.definition_id),"status":str(r.status),"condition":int(r.condition),"orientation_deg":int(r.get("orientation_deg",0)),"distance_m":float(candidates[i].distance),"position":[float(xy[0]),float(r.height_m)-float(world.anchor_height),float(xy[1])]}
		# Optional scalar progress from the existing owner, selected local rows
		# only. No stage data, receipts, new state or data mutation crosses.
		if row.status in ["planned","building"] and owner.has_method("progress"):
			var progress=owner.progress(row.id)
			if progress is Dictionary and int(progress.get("labor_total",0))>0:
				row["labor_progress_bp"]=clampi(floori(10000.0*float(progress.labor_done)/float(progress.labor_total)),0,10000)
		rows.append(row)
	return {"ok":true,"version":API_VERSION,"world_seed":str(world.world_seed),"rows":rows}
