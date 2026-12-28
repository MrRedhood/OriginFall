#!/usr/bin/env python3
"""Regenerate read-only PLT/CRP profile presentation from canonical metadata.
No gameplay state, resource IDs, spawn rules, age/capacity values or artwork change.
Supply the approved botany markdown (plain or gzip); no network or package imports.
"""
import argparse, gzip, hashlib, json, pathlib, re
parser=argparse.ArgumentParser()
parser.add_argument('--project',type=pathlib.Path,default=pathlib.Path(__file__).resolve().parents[1])
parser.add_argument('--botany',type=pathlib.Path,required=True)
parser.add_argument('--check',action='store_true')
args=parser.parse_args()
root=args.project
# This historical generator only has semantics through revision2 and
# would silently erase later manually verified habitat/action descriptions.
# The current audit and Godot profile-truth test are read-only validation.
if 'const FLORA_REGIONAL_TREES' in (root/'planet_world.gd').read_text():
    parser.error("Legacy revision-2 profile generator cannot overwrite current versioned flora. Use tools/audit_flora_habitats.py and game/tests/verify_flora_profile_truth.gd; preserve exact revision-specific profiles.")
load=lambda path:json.loads((root/path).read_text())
botany=args.botany.read_bytes()
if args.botany.suffix=='.gz':botany=gzip.decompress(botany)
assert hashlib.sha256(botany).hexdigest()=='ce1f1b4683ad0aa5630e3479a32a76faeb23a5b8caab0cc025fb12af5292f601','review revised canonical botany source before regeneration'
blocks=dict(re.findall(r'^### (PLT-\d{6}) — [^\n]+\n(.*?)(?=^### PLT-|\Z)',botany.decode(),re.M|re.S))
assert len(blocks)==293
def field(block,label):
    match=re.search(r'^- \*\*'+re.escape(label)+r':\*\* (.+)$',block,re.M)
    assert match,label
    return match.group(1)
assets={x['id']:x for x in load('data/natural_asset_bindings.json')}
plants=load('data/plant_ecology_profiles.json')
gather=load('data/gather_bindings.json')['profiles']
production=load('data/production_catalog.json')
resources=production['resources']
env=load('data/environment_profiles.json')
habitats=(root/'habitats.gd').read_text()
primary=habitats.split('const FLORA_RULES=',1)[1].split('func flora_eligible',1)[0]
rule_ids={int(n) for row in re.findall(r'\[\[([\d,]+)\]',primary) for n in row.split(',')}
supplement=habitats.split('const SUPPLEMENTAL_FLORA_RULES=',1)[1].split('const SUPPLEMENTAL_DENSITY',1)[0]
supp={int(n):[int(x) for x in provinces.split(',')] for n,provinces in re.findall(r'\[(\d+),\[([\d,]+)\]',supplement)}
woodland=habitats.split("const SUPPLEMENTAL_FLORA_RULES_REV2=",1)[1].split("static func supplemental_contract",1)[0]
supp2={int(n):[int(x) for x in provinces.split(',')] for n,provinces in re.findall(r'\[(\d+),\[([\d,]+)\]',woodland)}
assert not set(supp2)&set(supp)
pools={i:[p['name'] for p in env if i in p['flora']] for i in {n for p in env for n in p['flora']}}
province_names={p['id']:p['name'] for p in env}
assert not set(supp2)&set(pools)
# Historical fallback pools must be a subset of the current primary candidates.
world=(root/'planet_world.gd').read_text()
fallback=world.split('const POOLS := {',1)[1].split('}',1)[0]
assert {int(n) for row in re.findall(r'\[([\d,]+)\]',fallback) for n in row.split(',')} <= set(pools)&rule_ids
marine={int(x) for x in re.search(r'if id in \[([\d,]+)\]:marine\.append',(root/'planet_world.gd').read_text()).group(1).split(',')}
loose_source=(root/'game/scripts/loose_sources.gd').read_text().split('static func plant_resource_ids',1)[1].split('func _plant_litter_resources',1)[0]
loose={aid:json.loads('['+ids+']') for aid,ids in re.findall(r'"(PLT-\d{6})":return \[([^\]]+)\]',loose_source)}
assert len(loose)==4
source_path='docs/ecology/botany/originfall_plants_trees_crops_ecology_master_catalog_001_PLT_000001_000293.md.gz'
counts={}
for group in ['PLT','CRP']:
    path=root/'game/data/asset_profiles'/f'{group}.json'
    doc=json.loads(path.read_text())
    for aid, row in doc['records'].items():
        num=int(aid[4:]); spec=plants[aid]; is_crop=group=='CRP'
        assert assets[aid]['name']==row['name'] and row['plant']=={'growth_days':spec['growth_ticks'],'germination_days':spec['germination_days'],'lifespan_days':spec['lifespan_days'],'edible':spec['edible_capacity'],'wood':spec['wood_capacity'],'nectar':spec['nectar_capacity']}
        gen=('crop_catalog' if is_crop else 'supplemental_revision_1' if num in supp else 'supplemental_revision_2' if num in supp2 else 'terrestrial_legacy' if num in pools and num in rule_ids else 'marine_candidate_only' if num in marine else 'catalog_only')
        counts[gen]=counts.get(gen,0)+1
        source_ids=set(gather.get(aid,{}).get('lanes',{}).values())|set(loose.get(aid,[]))
        catalog_res=resources.get(row.get('resource_id',''),{})
        if not catalog_res and is_crop:
            # Exact explicit mapped resource only, never infer by similar name.
            crop_lanes=gather.get(aid,{}).get('lanes',{})
            mapped_id=crop_lanes.get('edible',crop_lanes.get('seed',''))
            catalog_res=resources.get(mapped_id,{})
        form={'tree_wide':'wide-spreading tree','tree_column':'columnar tree','tree_multi':'multi-stemmed tree','tree_oak':'oak tree','cane_arch':'arched cane','cane_upright':'upright cane','bush_round':'rounded bush','bush_thorn':'thorny bush','bush_vase':'vase-shaped bush','bush_prostrate':'low spreading bush','rosette':'leaf rosette'}.get(spec['form'],spec['form'].replace('_',' '))
        # Exact in-game mesh archetype and simulated schedule, not taxonomic calibration.
        row['description']=f"{row['name']} — {form} model form; {'annual' if spec['annual'] else 'perennial'} growth profile with {spec['growth_ticks']:,} suitable in-game days to maturity."
        if not is_crop:
            block=blocks[aid]
            intent=field(block,'Gives / harvested resources').split(' **Prior resource IDs:**')[0].strip().rstrip('.')
            row['source']='docs/assets/flora_status.md'
            row['botany_source']=source_path
        else:
            intent=catalog_res.get('name',row['name'])
        # Canonical potential clearly separated from actual player access; no real-world harvesting instructions.
        uses=f"Catalog potential: {intent}."
        if catalog_res.get('uses'):uses+=f" Catalog uses: {catalog_res['uses']}."
        row['use']=uses+' This is not a stock grant.'
        if gen=='terrestrial_legacy':
            row['find']="Candidate habitats: "+', '.join(pools[num])+". Natural placement depends on seed, climate, altitude, moisture and terrain; not guaranteed at every site. Existing legacy/reference and new generated worlds retain their primary flora."
        elif gen=='supplemental_revision_2':
            row['find']="Candidate habitats: "+', '.join(province_names[x] for x in supp2[num])+". Supplemental flora revision 2 in new generated worlds only. Historical and reference worlds, including published revision 1, keep their original flora. Seed, climate, elevation and nonsaline moisture rules apply."
        elif gen=='supplemental_revision_1':
            row['find']="Candidate habitats: "+', '.join(province_names[x] for x in supp[num])+". Supplemental flora revisions 1 and 2 in eligible generated worlds only. Historical revision 0 and reference worlds keep their original flora. Seed, climate, elevation and nonsaline moisture rules apply."
        elif gen=='marine_candidate_only':
            row['find']="Catalog aquatic candidate: "+', '.join(pools[num])+". Ocean depth lookup exists (0.2–30 m), but no actual underwater plant materialization or player gathering is connected."
        elif is_crop:
            row['find']="Cultivation catalog: "+catalog_res.get('source','suitable agricultural land and crop-specific climate')+". No natural crop spawn or player planting command is connected."
        else:
            habitat=catalog_res.get('source') or field(block,'Where found / viable environment').split('. Requires')[0].rstrip('.')
            row['find']="Catalog habitat: "+habitat+". No current terrestrial or aquatic spawn route for this asset."
        mapped=gather.get(aid,{}).get('lanes',{})
        natural=gen in ['terrestrial_legacy','supplemental_revision_1','supplemental_revision_2']
        current=[]; gated=[]
        for lane,rid in mapped.items():
            assert lane in ['edible','wood','seed'] and rid in resources
            meta=resources[rid]
            item={'kind':lane,'resource_id':rid,'era':meta['era']}
            if natural and (lane=='seed' or spec[lane+'_capacity']>0):
                (current if meta['era']=='Stone Age' else gated).append(item)
        for rid in loose.get(aid,[]):
            assert natural and rid in resources and resources[rid]['era']=='Stone Age'
            current.append({'kind':'loose','resource_id':rid,'era':'Stone Age'})
        def label(item):
            action={'edible':'Collect','seed':'Collect seed stock:','wood':'Fell for','loose':'Collect'}[item['kind']]
            return action+' '+resources[item['resource_id']]['name']
        if current:
            row["use"]+=" Player resource uses: "+ "; ".join(resources[i["resource_id"]]["name"]+": "+resources[i["resource_id"]]["uses"].rstrip(".") for i in current)+"."
            reason="Actual conditional actions: "+'; '.join(map(label,current))+". Requires a verified reachable seeded source, valid calendar, maturity/harvest conditions, finite stock and available destination capacity."
            if aid=='PLT-000163':reason+=" Mature bamboo culms: partial clump harvest; one unit may recover every 60 in-game days during healthy growth at the scheduled check, up to source capacity."
            elif aid=='PLT-000171':reason+=" Three reed products share one finite aboveground stock pool."
            if any(i['kind']=='wood' for i in current):reason+=" Whole-tree felling consumes the mapped wood stock."
            if not any(i['kind']=='wood' for i in current) and spec['wood_capacity']>0:reason+=" Biological wood capacity has no available wood collection lane."
        elif natural:reason="No enabled Stone Age player collection action for this plant. Its living/visual profile does not provide inventory."
        else:reason="No playable source for this asset. Art, catalog links and internal growth profile do not create harvestable player stock."
        if gated:reason+=" Later-era mapped action (locked in current workshop): "+'; '.join(label(i)+' ('+i['era']+')' for i in gated)+"."
        reason+=" No player planting command is connected."
        row['acquire']=reason
        row['status']={
            'terrestrial_legacy':'Natural terrestrial candidate; verified generation route, not guaranteed occurrence.',
            'supplemental_revision_1':'Natural supplemental candidate; generated revision 1 or 2 worlds only.',
            'supplemental_revision_2':'Natural supplemental woodland candidate; revision 2 new generated worlds only.',
            'marine_candidate_only':'Marine candidate lookup only; no materialized plant or collection route.',
            'crop_catalog':'Cultivated crop catalog and internal growth profile only; no player planting or natural spawn.',
            'catalog_only':'Asset and internal growth profile only; no current spawn or collection route.'
        }[gen]
        row['plant_access']={'generation':gen,'current_actions':current,'later_era_actions':gated}
        assert all(i['resource_id'] in source_ids for i in current+gated)
    serialized=json.dumps(doc,ensure_ascii=False,separators=(',',':'))+'\n'
    if args.check:assert path.read_text()==serialized,f'{group} stale flora presentation'
    else:path.write_text(serialized)
print(json.dumps(counts,sort_keys=True))
