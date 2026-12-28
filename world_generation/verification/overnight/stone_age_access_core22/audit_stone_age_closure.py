#!/usr/bin/env python3
"""Static optimistic closure of current Stone Age stock/station paths.
Not a gameplay test, does not create stock, grants or technology. No quantity,
travel, terrain co-location, weather, crew, tool, time, or station capacity proof.
"""
import json, pathlib, re, hashlib, sys
root=pathlib.Path(sys.argv[1]); load=lambda rel:json.loads((root/rel).read_text())
cat=load('data/production_catalog.json'); defs=load('game/data/building_definitions.json')['records']; plants=load('game/data/asset_profiles/PLT.json')['records']; session=(root/'game/scripts/independent_session.gd').read_text(); loose=(root/'game/scripts/loose_sources.gd').read_text();water=(root/'game/scripts/local_water_service.gd').read_text()
techs=set(json.loads(re.search(r'const TECHS=(\[[^\n]+\])',session).group(1)));era=re.search(r'const ERA:="([^"]+)"',session).group(1);assert era=='Stone Age'
loose_ids=set(json.loads(re.search(r'for id in (\[[^\n]+\]):\n\t\tif not production.catalog.has_resource',loose).group(1)));assert len(loose_ids)==17
new_caldera=set(json.loads(re.search(r'const CALDERA_CHOICES=(\[[^\n]+\])',loose).group(1)));assert new_caldera=={'andesite','pumice','rhyolite','scoria','tuff'}
loose_ids|=new_caldera
water_id=re.search(r'const RESOURCE:="([^"]+)"',water).group(1);basin=re.search(r'const BASIN_TYPE:="([^"]+)"',water).group(1)
base_ids=set(loose_ids); routes=[]
for aid, record in plants.items():
 for a in record.get('plant_access',{}).get('current_actions',[]):
  assert a['era']==era and a['resource_id'] in cat['resources'];base_ids.add(a['resource_id']);routes.append({'model':aid,**a})
assert len(routes)==35 and len(set(x['model'] for x in routes))==29
# The four newly available exact routes are revision2-only; old revision
# files retain their original closure. Do not treat catalog rows as stock.
woodland={aid for aid,record in plants.items() if record.get('plant_access',{}).get('generation')=='supplemental_revision_2'}
assert woodland=={'PLT-000150','PLT-000151','PLT-000154','PLT-000158'}
assert {x['resource_id'] for x in routes if x['model'] in woodland}=={'ash_log','elm_log','poplar_log','cedar_log'}
stock=set(base_ids); buildable=set(); runnable=set(); allowed_defs={x['id']:x for x in defs if x['era']==era and set(x['techs'])<=techs}; stone=[r for r in cat['recipes'] if r['era']==era]; rounds=[]
for step in range(1,100):
 nb={i for i,b in allowed_defs.items() if set().union(*(set(s['materials']) for s in b['stages']))<=stock}-buildable
 buildable|=nb
 newstock={water_id} if basin in buildable else set(); nr=set()
 for r in stone:
  if r['workstation'] in buildable and r['tech'] in techs and not allowed_defs[r['workstation']].get('operation_blockers') and set(r['inputs'])<=stock:
   nr.add(r['id']);newstock.update(r['outputs'])
 nr-=runnable;newstock-=stock;runnable|=nr;stock|=newstock
 if not (nb or nr or newstock):break
 rounds.append({'round':step,'new_stations':sorted(nb),'new_recipes':sorted(nr),'new_potential_resources':sorted(newstock)})
blocked=[]
for r in stone:
 if r['id'] in runnable:continue
 reasons=[]
 if r['tech'] not in techs:reasons.append('technology_locked')
 if r['workstation'] not in allowed_defs:reasons.append('station_unavailable_or_technology_locked')
 elif r['workstation'] not in buildable:reasons.append('station_material_path_not_in_closure')
 elif allowed_defs[r['workstation']].get('operation_blockers'):reasons.append('station_operation_blocked')
 missing=sorted(set(r['inputs'])-stock)
 if missing:reasons.append('missing_input_source_path')
 blocked.append({'id':r['id'],'station':r['workstation'],'reasons':reasons,'missing_input_ids':missing})
assert len(runnable)+len(blocked)==len(stone)==96
result={'scope':'Optimistic static graph closure only; no actual gameplay availability, all permitted habitats may not coexist, quantities, exact sites, weather, prerequisites, access, time, skills, logistics and finite stock not proven','seed_scope':'new revision2 with prior woodland candidates and conditional finite caldera surface source sites; no proof any seed contains every accessible source','era':era,'current_techs':sorted(techs),'input_sha256':{rel:hashlib.sha256((root/rel).read_bytes()).hexdigest() for rel in ['data/production_catalog.json','game/data/building_definitions.json','game/data/asset_profiles/PLT.json','game/scripts/independent_session.gd','game/scripts/loose_sources.gd','game/scripts/local_water_service.gd']},'source_routes':routes,'base_potential_resource_ids':sorted(base_ids),'conditional_rainwater_id':water_id,'iterations':rounds,'potential_stock_ids':sorted(stock),'stone_age_building_count':sum(b['era']==era for b in defs),'potential_stations_or_buildings':sorted(buildable),'stone_age_recipe_count':len(stone),'optimistic_recipe_ids':sorted(runnable),'not_in_current_optimistic_closure':blocked}
print(json.dumps(result,indent=2))

