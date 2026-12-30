extends SceneTree
## Run only in exact fdfe0c78 source checkout. Developer fixture uses finite
## labelled supplies, but actual geometry, construction calendar, seeded
## discovery/admission and original Session.save serializer.
const V=preload("res://game/scripts/virtual_world.gd")
const C=preload("res://game/scripts/virtual_world_coordinates.gd")
const R=preload("res://game/scripts/virtual_region_state.gd")
const Session=preload("res://game/scripts/independent_session.gd")
const Ecology=preload("res://game/scripts/animal_ecology.gd")
const Plants=preload("res://plant_ecology.gd")
const Plot=preload("res://game/scripts/livestock_plot_catalog.gd")
func _initialize()->void:call_deferred("run")
func fail(message:String)->void:printerr("LEGACY_LIVESTOCK_FAILED ",message);quit(1)
func run()->void:
	var w=V.new();var s=Session.new(true);var e=Ecology.new()
	if not w.configure_virtual(20261230) or not s.configure(w) or not e.initialize(w,Plants.new(w.world_seed),null,false) or not s.ensure_gathering(e):fail("setup");return
	var p=s.production;var owner=s.construction
	var d:=Plot.definition("PBL-000099",10,10)
	var req:Dictionary={}
	for stage in d.stages:
		for id in stage.materials:req[id]=int(req.get(id,0))+int(stage.materials[id])
	for id in req:
		if not p.credit_external(id,int(req[id])+100,"fixture:legacy-livestock:"+id):fail("finite material fixture");return
	owner._site_clearance_required=false
	var pen:Dictionary={}
	for n in range(500):
		var point:Array=w.from_global_meters(15016+32*((n*3739+4*173)%46870),15016+32*((n*2903+4*797)%46871))
		var quote:Dictionary=owner.assess("PBL-000099",point[0],point[1],0,["wood.basic"],"Neolithic",0,"standard",10,10)
		if not quote.get("ok",false):continue
		var placed:Dictionary=owner.place("PBL-000099",point[0],point[1],0,["wood.basic"],false,"Neolithic",0,"standard",10,10)
		if placed.ok:pen=placed.instance;break
	if pen.is_empty() or not owner.set_crew(pen.id,2).ok:fail("pen/crew");return
	for day in range(1,31):
		while int(e.tick)/Ecology.DAY_TICKS<day:e.advance_days(day,128)
		var attempts:=0
		while not s.synchronized(day):
			attempts+=1
			if attempts>1000:fail("calendar cap");return
			var q:Dictionary=s.advance(day,1000)
			if not q.ok:fail(str(q));return
	if not owner.structurally_ready(pen.id):fail("pen incomplete");return
	pen=owner.get_instance(pen.id)
	var animal:Dictionary={}
	for n in range(24000):
		var point:Array=w.from_global_meters(16+32*((n*3739)%46870),16+32*((n*2903)%46871))
		var site:Dictionary=e.animal_discovery_site(point[0],point[1])
		if site.get("model") not in ["PAN-000001","PAN-000002"]:continue
		var ids:Array=e.admit_managed(site.receipt,site.model,pen.lat,pen.lon,1,0)
		if ids.size()==1:animal=e.entities[ids[0]];break
	if animal.is_empty() or not str(animal.owner).begins_with("stray:SEED:"):fail("seeded captured animal");return
	if not p.credit_external("barley",100,"fixture:legacy-livestock:feed") or not p.credit_external("river_freshwater",100,"fixture:legacy-livestock:water"):fail("finite provisions");return
	var ledger=R.new();ledger.configure(w.world_seed);ledger.advance_to(30)
	var m:Array=w.global_meters(pen.lat,pen.lon)
	var view:Dictionary={"lat":pen.lat,"lon":pen.lon,"zoom":100.0,"render_window_km":12,"virtual_position":C.from_meters(m[0],m[1]),"virtual_region_state":ledger.snapshot()}
	var path:=OS.get_cmdline_user_args()[0]
	if not s.save(e,path,view):fail(str(s.save_status));return
	print("LEGACY_LIVESTOCK_OK sha=",FileAccess.get_sha256(path)," id=",animal.id," model=",animal.model_id," receipt=",animal.owner," pen=",pen.id);quit(0)
