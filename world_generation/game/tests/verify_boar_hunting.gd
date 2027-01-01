extends "res://game/tests/verify_exact_source_area_workers.gd"
## Current world, real procedural cohort, actual independent calendar and
## named-career work, with no injected animal or stock.
const Hunt=preload("res://game/scripts/citizen_hunting.gd")
const Supply=preload("res://game/scripts/city_resource_supply_coverage.gd")

func _find_sites(w,e)->Array:
	var sites:Array=[]
	for iz in range(1,15):
		for ix in range(1,15):
			var p:Array=w.from_global_meters(ix*95000.0,iz*95000.0)
			if not e.native_candidates(p[0],p[1]).has(Hunt.BOAR_ASSET):continue
			var t:Vector2i=e.tile(p[0],p[1])
			for dx in range(-2,3):
				for dz in range(-2,3):
					var tile:=t+Vector2i(dx,dz)
					var cohort:Array=e._planned_native_cohort(tile,e.key(tile))
					for a in cohort:
						if a.species_id!=Hunt.BOAR_ASSET or a.life_stage!="adult" or int(a.represented_count)!=1:continue
						if cohort.any(func(r):return r.species_id in ["FAU-000030","FAU-000031"] and r.life_stage=="adult"):continue
						var roll:=int(("%s:%s:%d:hunt"%[w.world_seed,a.id,3]).sha256_text().substr(0,8).hex_to_int()%100)
						if roll>=Hunt._roll_limit(Hunt.BOAR_ASSET):continue
						for bearing in 8:
							var angle:=float(bearing)*TAU/8.0
							var camp:Array=w.geodesic(a.lat,a.lon,32.0*cos(angle),32.0*sin(angle))
							if not Camp.site(w,camp[0],camp[1]).is_empty() or not Hunt._reachable(w,camp,a,3):continue
							sites.append({"tile":tile,"id":a.id,"camp":camp})
							break
						if sites.size()>=8:return sites
	return sites

func run()->void:
	if "--compact" in OS.get_cmdline_user_args():ProjectSettings.set_setting("application/config/v1_content_tier","v1")
	var tier:String=str(ProjectSettings.get_setting("application/config/v1_content_tier","legacy"))
	var w:=World.new()
	if not ck(w.configure_virtual(2026122947,1500000,7,Binding.LATEST_REVISION),"Actual seeded current V2 world"):quit(1);return
	var probe:=Ecology.new()
	if not ck(probe.initialize(w,Plants.new(w.world_seed),null,false),"Actual ecology with selected content policy"):quit(1);return
	ck(probe.profiles[Hunt.BOAR_ASSET].name.contains("Wild Boar") and probe.profiles[Hunt.BOAR_ASSET].management=="wild" and probe._v1_model_allowed(Hunt.BOAR_ASSET),"Exact existing wild boar, not domestic pig, fictional species or generic alias")
	var sites:=_find_sites(w,probe)
	if not ck(not sites.is_empty(),"Actual seeded legal camp near adult boar cohort"):quit(1);return
	var successful:Dictionary={}
	var chosen_session
	var chosen_ecology
	for candidate in sites:
		var e:=Ecology.new()
		var s:=Session.new()
		if not e.initialize(w,Plants.new(w.world_seed),null,false) or not s.configure(w) or not s.ensure_gathering(e) or not e._ensure_patch(candidate.tile,true):continue
		s.set_site_async_generation(false)
		if not s.found_camp(candidate.camp[0],candidate.camp[1]):continue
		# The real independent session, rather than a private direct hunt,
		# schedules two willing adult citizens after all base work.
		if not _advance(e,s,1) or not _advance(e,s,2) or not _advance(e,s,3):continue
		var rec:Dictionary=e.hunting_state.records.get(candidate.id,{})
		if rec.is_empty():continue
		var actor:Dictionary=e.entities.get(candidate.id,{})
		if actor.is_empty() or actor.species_id!=Hunt.BOAR_ASSET:continue
		successful={"record":rec,"candidate":candidate};chosen_session=s;chosen_ecology=e;break
	if not ck(not successful.is_empty(),"Actual day-three autonomous named-work boar outcome"):quit(1);return
	var s=chosen_session;var e=chosen_ecology
	var id:String=successful.candidate.id
	var rec:Dictionary=successful.record
	var boar:Dictionary=e.entities[id]
	ck(not boar.alive and boar.death_reason==Hunt.DEATH_REASON and int(boar.death_tick)==3*Ecology.DAY_TICKS and rec.day==3,"Actual finite adult wildlife mortality")
	ck(rec.crew==2 and rec.station=="" and rec.tool_receipt=="","Basic game hunting, no invented specialist work")
	var actual:Dictionary={}
	for key in rec.claim_ids:
		var claim:Dictionary=e.carcass_claims[key]
		actual[claim.resource_id]=int(claim.units)
		ck(s.production.snapshot().external[key].resource==claim.resource_id and int(s.production.snapshot().external[key].quantity)==int(claim.units),"Canonical exact receipt "+claim.resource_id)
	ck(actual=={"boar_meat":10,"boar_hide":3} and int(boar.carcass_player_units)==13 and int(boar.carcass_created)==int(boar.carcass_consumed)+int(boar.carcass_remaining),"Finite shared meat/hide pool, no unrelated product")
	ck(s.careers.view().current_counts.hunter==2 and s.production.audit().valid,"Two real named willing hunters and conserved stock")
	var data:=_checkpoint(w,s,e)
	var restored:Dictionary=s.load_snapshot(JSON.parse_string(JSON.stringify(data,"",true,true)))
	if not ck(not restored.is_empty(),"Actual combined boar and named work save/load"):quit(1);return
	e=restored.ecology;boar=e.entities[id]
	var claim_id:String=rec.claim_ids[0]
	var forged:=data.duplicate(true)
	forged.ecology.carcass_claims[claim_id].resource_id="deer_meat"
	forged.production.external[claim_id].resource="deer_meat"
	ck(s.load_snapshot(forged).is_empty(),"Reject forged species substitution even when both ledgers agree")
	forged=data.duplicate(true);forged.ecology.citizen_hunting.records.erase(id)
	ck(s.load_snapshot(forged).is_empty(),"Reject erased hunting provenance")
	forged=data.duplicate(true);forged.ecology.citizen_hunting.records[id].crew=1
	ck(s.load_snapshot(forged).is_empty(),"Reject forged hunting workforce")
	var before:=int(boar.carcass_remaining)
	var far:Array=w.geodesic(boar.lat,boar.lon,250.0,0.0)
	ck(not s.collect_carcass(e,id,far[0],far[1]).ok,"Real selected carcass rejects distant caller")
	var salvage:Dictionary=s.collect_carcass(e,id,boar.lat,boar.lon)
	ck(salvage.ok and salvage.resource_id=="boar_meat" and int(boar.carcass_remaining)==before-int(salvage.units),"Ordinary selected-carcase path uses same finite exact species pool")
	var supply:=Supply.new(s.catalog)
	var context:Dictionary={"flora_revision":Binding.LATEST_REVISION,"city_v2":true}
	var route:=supply.describe("boar_meat",s.construction,s.production,context)
	ck(route.source_chain_witness and supply.source_routes("boar_meat",Binding.LATEST_REVISION,true).size()==2 and supply.source_routes("boar_meat",0,false).is_empty(),"Exact V2 acquisition guide; old policy unchanged")
	ck(supply.describe("boar_hide",s.construction,s.production,context).source_chain_witness and s.production.audit().valid,"Exact hide route and two owner ledgers still conserved")
	var after:=_checkpoint(w,s,e)
	ck(not s.load_snapshot(JSON.parse_string(JSON.stringify(after,"",true,true))).is_empty(),"Combined salvage and hunt receipts survive repeated save/load")
	print("BOAR_HUNT_QA checks=%d failures=%d meat=%d hide=%d salvage=%d hunters=%d tier=%s source=%s"%[checks,failures,actual.boar_meat,actual.boar_hide,int(salvage.get("units",0)),rec.crew,tier,id])
	quit(1 if failures else 0)
