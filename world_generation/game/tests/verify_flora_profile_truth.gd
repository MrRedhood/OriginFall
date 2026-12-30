extends SceneTree
## Every exact PLT/CRP reference distinguishes static catalog from actual plant
## generation, player action mappings, era access and observed biology.
const Profiles=preload("res://game/scripts/asset_profiles.gd")
const ProfilePanel=preload("res://game/scripts/asset_profile_panel.gd")
const Catalog=preload("res://production_catalog.gd")
const Habitat=preload("res://habitats.gd")
const Loose=preload("res://game/scripts/loose_sources.gd")
const Session=preload("res://game/scripts/independent_session.gd")
const Orchards=preload("res://game/scripts/city_orchards.gd")
const Farms=preload("res://game/scripts/city_crop_farms.gd")
const BindingCatalog=preload("res://game/scripts/gather_binding_catalog.gd")
var checks:=0
var failures:=0
func ck(ok:bool,label:String)->void:
	checks+=1
	if not ok:failures+=1;push_error(label)
func _initialize()->void:call_deferred("run")
func j(path:String)->Variant:return JSON.parse_string(FileAccess.get_file_as_string(path))
func run()->void:
	var catalog=Catalog.new();var profiles=Profiles.new(catalog)
	ck(catalog.valid,"Actual production compatibility catalog")
	var env:Array=j("res://data/environment_profiles.json")
	var models:Dictionary=j("res://data/plant_ecology_profiles.json")
	var gathered:Dictionary=BindingCatalog.for_revision(BindingCatalog.LATEST_REVISION)
	ck(not gathered.is_empty(),"Exact current additive gather binding catalog")
	if gathered.is_empty():quit(1);return
	var gather:Dictionary=gathered.profiles
	var legacy:Dictionary={};var supplemental:Dictionary={};var woodland:Dictionary={};var regional:Dictionary={};var wild:Dictionary={};var forest:Dictionary={};var raw_stock:Dictionary={};var aquatic:Dictionary={};var expansion:Dictionary={};var botanical:Dictionary={};var pool:Dictionary={}
	for row in env:
		for n in row.flora:pool[int(n)]=true
	for rule in Habitat.FLORA_RULES:
		for n in rule[0]:
			if pool.has(int(n)):legacy[int(n)]=true
	for rule in Habitat.SUPPLEMENTAL_FLORA_RULES:supplemental[int(rule[0])]=true
	for rule in Habitat.SUPPLEMENTAL_FLORA_RULES_REV2:woodland[int(rule[0])]=true
	for rule in Habitat.REGIONAL_TREE_RULES_REV3:regional[int(rule[0])]=true
	for rule in Habitat.WILD_STOCK_RULES_REV4:wild[int(rule[0])]=true
	for rule in Habitat.FOREST_STOCK_RULES_REV5:forest[int(rule[0])]=true
	for rule in Habitat.RAW_STOCK_RULES_REV6:raw_stock[int(rule[0])]=true
	for rule in Habitat.FLOATING_STOCK_RULES_REV7:aquatic[int(rule[0])]=true
	for rule in Habitat.EXPANSION_RULES_REV9:expansion[int(rule[0])]=true
	for rule in Habitat.BOTANICAL_RULES_REV10:botanical[int(rule[0])]=true
	var totals:Dictionary={};var accessible_plants:=0;var active_actions:=0;var locked_actions:=0
	for group in ["PLT","CRP"]:
		var raw:Dictionary=j("res://game/data/asset_profiles/"+group+".json").records
		for aid in raw:
			var p:Dictionary=profiles.inspect(aid);var s:Dictionary=models[aid];var n:=int(aid.substr(4))
			var generation:="crop_catalog" if group=="CRP" else ("supplemental_revision_1" if supplemental.has(n) else ("supplemental_revision_2" if woodland.has(n) else ("supplemental_revision_3" if regional.has(n) else ("supplemental_revision_4" if wild.has(n) else ("supplemental_revision_5" if forest.has(n) else ("supplemental_revision_6" if raw_stock.has(n) else ("terrestrial_legacy" if legacy.has(n) else ("marine_candidate_only" if n in [256,288] else "catalog_only"))))))))
			if group=="PLT" and aquatic.has(n):generation="supplemental_revision_7_aquatic"
			if group=="PLT" and expansion.has(n):generation="supplemental_revision_9"
			if group=="PLT" and botanical.has(n):generation="supplemental_revision_10"
			totals[generation]=int(totals.get(generation,0))+1
			ck(p.name==raw[aid].name and p.plant_access.generation==generation,"Exact asset and generation classification "+aid)
			ck(p.plant=={"growth_days":s.growth_ticks,"germination_days":s.germination_days,"lifespan_days":s.lifespan_days,"edible":s.edible_capacity,"wood":s.wood_capacity,"nectar":s.nectar_capacity},"Biological timing/capacity unchanged "+aid)
			var orchard_crop:bool=Orchards.is_orchard_asset(aid)
			var field_crop:bool=aid in (Farms.VEGETABLE_CROPS+Farms.FIELD12_CROPS+Farms.FIELD15_CROPS).map(func(seed):return Farms.CROP_ASSETS[seed])
			var natural:bool=generation in ["terrestrial_legacy","supplemental_revision_1","supplemental_revision_2","supplemental_revision_3","supplemental_revision_4","supplemental_revision_5","supplemental_revision_6","supplemental_revision_7_aquatic","supplemental_revision_9","supplemental_revision_10"]
			var current:Array=[];var later:Array=[]
			if natural:
				for lane in gather.get(aid,{}).get("lanes",{}):
					var rid:String=gather[aid].lanes[lane]
					var resource:Dictionary=catalog.resource(rid)
					if lane!="seed" and int(s.get(lane+"_capacity",0))==0:continue
					var entry={"kind":lane,"resource_id":rid,"era":resource.era}
					if catalog.era_allows(Session.ERA,resource.era):current.append(entry)
					else:later.append(entry)
				for rid in Loose.plant_resource_ids(aid):
					var meta:Dictionary=catalog.resource(rid)
					current.append({"kind":"loose","resource_id":rid,"era":meta.era})
			ck(current==p.plant_access.current_actions and later==p.plant_access.later_era_actions,"Exact mapped and era-locked player action projections "+aid)
			if not current.is_empty():accessible_plants+=1
			active_actions+=current.size();locked_actions+=later.size()
			var panel_text:=ProfilePanel.profile_text(p)
			ck(panel_text.contains("Biological capacity (not player inventory)") and p.observed.is_empty() and (p.acquire.contains("Perennial Orchard") if orchard_crop else p.acquire.contains("Field Cultivation") if field_crop else p.acquire.contains("Local Cultivation") if aid in ["PLT-000005","PLT-000008","PLT-000027","PLT-000042","PLT-000061"] else p.acquire.contains("No player planting command")),"Static profile truthful about owned stock and exact planting routes "+aid)
			if not p.linked_resources.is_empty():ck(panel_text.contains("Catalog-linked resources (not availability or inventory)"),"Catalog links do not imply access "+aid)
			if not natural:ck((p.acquire.contains("No direct wild plant collection") if (field_crop or orchard_crop) else p.acquire.contains("No playable source")) and current.is_empty(),"Unspawnable plant has no action claim "+aid)
			if generation=="supplemental_revision_1":ck(p.find.contains("revisions 1 and 2") and p.find.contains("Historical revision 0 and reference worlds"),"Exact conditional revision "+aid)
			if generation=="supplemental_revision_2":ck(p.find.contains("revision 2") and p.find.contains("published revision 1"),"Exact conditional rev2 only "+aid)
			if generation=="supplemental_revision_3":ck(p.find.contains("revision 3") and p.find.contains("Published revisions 0, 1 and 2 and reference worlds"),"Exact conditional rev3 onward "+aid)
			if generation=="supplemental_revision_4":ck(p.find.contains("revision 4") and p.find.contains("Published revisions 0, 1, 2 and 3 and reference worlds"),"Exact conditional rev4 onward "+aid)
			if generation=="supplemental_revision_5":ck(p.find.contains("revision 5") and p.find.contains("Published revisions 0, 1, 2, 3 and 4 and reference worlds"),"Exact conditional rev5 onward "+aid)
			if generation=="supplemental_revision_6":ck(p.find.contains("revision 6") and p.find.contains("Published revisions 0, 1, 2, 3, 4 and 5") and p.acquire.contains("raw game stock") and p.use.contains("No real-world consumption"),"Raw stock rev6 only, no ingestion claim "+aid)
			if generation=="supplemental_revision_10":ck(p.find.contains("revision 10 only") and p.find.contains("revisions 0–9") and p.acquire.contains("raw game material") and p.acquire.contains("No root harvesting"),"Exact nonfood V2 revision10 restriction "+aid)
			if generation=="supplemental_revision_9":ck(p.find.contains("revision 9 only") and p.find.contains("revisions 0–8") and p.acquire.contains("finite raw game stock") and p.use.contains("No real-world"),"Exact V2 revision 9 restriction "+aid)
			if generation=="supplemental_revision_7_aquatic":ck(p.find.contains("Revision 7") and p.acquire.contains("dry bank within 4 m") and p.use.contains("no real-world consumption"),"Exact shallow raw collection "+aid)
			if not later.is_empty():ck(p.acquire.contains("locked in current workshop"),"Later-era action explicit "+aid)
			if natural and current.is_empty():ck(p.acquire.contains("No enabled Stone Age"),"Visible but not collectible "+aid)
			ck(not p.description.is_empty() and p.use.contains("Catalog potential") and p.find.length()>15 and p.status.length()>15,"Readable source-backed reference "+aid)
			var observed={"Current growth stage":"mature","Remaining edible units":3,"Remaining wood units":0}
			var live:Dictionary=profiles.inspect(aid,"QA_OBSERVED",observed)
			var live_text:=ProfilePanel.profile_text(live)
			ck(live.observed==observed and live_text.contains("Remaining edible units (observed biology, not inventory)\n3") and profiles.inspect(aid).observed.is_empty(),"Observed scalar provenance preserved, not static capacity substituted "+aid)
			ck(profiles.cache_count()<=3,"Bounded three-shard lazy profile cache "+aid)
	ck(totals=={"terrestrial_legacy":50,"supplemental_revision_1":8,"marine_candidate_only":2,"supplemental_revision_2":4,"supplemental_revision_3":3,"supplemental_revision_4":10,"supplemental_revision_5":7,"supplemental_revision_6":8,"supplemental_revision_7_aquatic":2,"catalog_only":157,"crop_catalog":22,"supplemental_revision_9":10,"supplemental_revision_10":10},"All exact 271 PLT +22 CRP coverage")
	ck(accessible_plants==79 and active_actions==90 and locked_actions==2,"Actual mapped action counts")
	var oak:Dictionary=profiles.inspect("PLT-000026")
	ck(oak.acquire.contains("Fell for Oak log") and not oak.acquire.contains("Collect Acorn"),"Acorn-named oak art does not promise unmapped acorn stock")
	ck(profiles.inspect("PLT-000163").acquire.contains("60 in-game days") and profiles.inspect("PLT-000163").acquire.contains("healthy growth at the scheduled check") and profiles.inspect("PLT-000171").acquire.contains("share one finite"),"Finite bamboo and reed owner specifics retained")
	ck(profiles.inspect("PLT-000025").acquire.contains("No enabled Stone Age"),"Natural prickly pear art cannot produce invented fruit")
	ck(profiles.inspect("PLT-000256").find.contains("no actual underwater plant materialization"),"Marine lookup is not an instantiated source")
	ck(profiles.inspect("PLT-000283").acquire.contains("Far Future") and profiles.inspect("PLT-000123").acquire.contains("Neolithic"),"Actual era locks distinguished")
	ck(profiles.inspect("PLT-000042").acquire.contains("revision 8") and profiles.inspect("PLT-000061").acquire.contains("revision 8") and not profiles.inspect("PLT-000007").acquire.contains("Collect Elderberry seed"),"Exact seed lane, no duplicate fruit seed")
	print("FLORA_PROFILE_TRUTH checks=",checks," failures=",failures," totals=",totals," actionable=",accessible_plants," actions=",active_actions," later=",locked_actions)
	quit(1 if failures else 0)
